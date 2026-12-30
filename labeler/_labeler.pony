use "promises"
use gh = "github_rest_api"
use req = "github_rest_api/request"

class val _Labeler
  let _env: Env
  let _target: _Target
  let _changes: _Changes
  let _creds: req.Credentials

  new val create(
    env: Env,
    target: _Target,
    changes: _Changes,
    creds: req.Credentials)
  =>
    _env = env
    _target = target
    _changes = changes
    _creds = creds

  fun val start() =>
    if _changes.additions.size() > 0 then
      gh.AddIssueLabels(
        _target.owner,
        _target.repo,
        _target.number,
        _changes.additions,
        _creds)
        .next[None](this~_added())
    else
      _remove(0)
    end

  fun val _added(result: gh.IssueLabelsOrError) =>
    match \exhaustive\ _Write.added(result)
    | None => _remove(0)
    | let err: req.RequestError => _failed("add labels", err)
    end

  fun val _remove(index: USize) =>
    try
      let name = _changes.removals(index)?
      gh.RemoveIssueLabel(
        _target.owner,
        _target.repo,
        _target.number,
        name,
        _creds)
        .next[None](this~_removed(index, name))
    else
      _env.out.print("Finished updating labels on #" + _target.number.string())
    end

  fun val _removed(index: USize, name: String, result: gh.IssueLabelsOrError) =>
    match \exhaustive\ _Write.removed(result)
    | None => _remove(index + 1)
    | _Verify =>
      gh.GetIssueLabels(_target.owner, _target.repo, _target.number, _creds)
        .next[None](this~_checked(index, name))
    | let err: req.RequestError => _failed("remove a label", err)
    end

  fun val _checked(index: USize, name: String, result: _Page) =>
    match \exhaustive\ _Verify(name, result)
    | None => _remove(index + 1)
    | let next: Promise[_Page] => next.next[None](this~_checked(index, name))
    | _StillPresent => _failed("remove a label", _StillPresent)
    | let err: req.RequestError => _failed("verify label removal", err)
    end

  fun val _failed(operation: String, err: (req.RequestError | _StillPresent)) =>
    let reason: String =
      match err
      | _StillPresent => "GitHub returned 404 but the label is still present"
      | let status: req.UnexpectedStatus => status.message()
      | let limit: req.RateLimited => "GitHub rate limit exceeded"
      else "GitHub request or response failed"
      end
    _Fail(
      _env,
      "Could not " + operation + ". " + reason +
        ". Check the labels before retrying. Changes may have taken effect.")

primitive _Write
  fun added(result: gh.IssueLabelsOrError): (None | req.RequestError) =>
    match \exhaustive\ result
    | let labels: Array[gh.Label] val => None
    | let err: req.RequestError => err
    end

  fun removed(result: gh.IssueLabelsOrError)
    : (None | _Verify | req.RequestError)
  =>
    match result
    | let err: req.UnexpectedStatus if err.status() == 404 => _Verify
    else added(result)
    end

type _Page is (gh.PaginatedList[gh.Label] | req.RequestError)

primitive _StillPresent

primitive _Verify
  // A missing label and an inaccessible issue can both give a 404.
  fun apply(name: String, result: _Page)
    : (None | _StillPresent | Promise[_Page] | req.RequestError)
  =>
    match \exhaustive\ result
    | let page: gh.PaginatedList[gh.Label] =>
      for label in page.results.values() do
        if label.name.lower() == name.lower() then return _StillPresent end
      end
      page.next_page()
    | let err: req.RequestError => err
    end
