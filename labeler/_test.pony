use "json"
use "net"
use "pony_test"
use "promises"
use gh = "github_rest_api"
use req = "github_rest_api/request"

primitive \nodoc\ _Tests is TestList
  fun tag tests(test: PonyTest) =>
    test(_TestTarget)
    test(_TestChanges)
    test(_TestResponses)

class \nodoc\ iso _TestTarget is UnitTest
  fun name(): String => "labeler/target"

  fun apply(h: TestHelper) ? =>
    let prefix = """{"repository":{"full_name":"ponylang/action-testing"},"""
    for key in ["issue"; "pull_request"].values() do
      let data: String = prefix + "\"" + key + "\":{\"number\":"
      let target = _Target.parse(data + "42}}")?
      h.assert_eq[String]("ponylang", target.owner)
      h.assert_eq[String]("action-testing", target.repo)
      h.assert_eq[I64](42, target.number)
      h.assert_eq[I64](1, _Target.parse(data + "1}}")?.number)
      let zero: String = data + "0}}"
      h.assert_error({()? => _Target.parse(zero)? })
      let negative: String = data + "-1}}"
      h.assert_error({()? => _Target.parse(negative)? })
    end
    let top_level: String = prefix + "\"number\":1}"
    h.assert_error({()? => _Target.parse(top_level)? })
    h.assert_error({()? => _Target.parse("garbage")? })
    for repo in ["/r"; "owner/"; "owner/repo/extra"; "owner"].values() do
      let invalid: String =
        "{\"repository\":{\"full_name\":\"" + repo +
          "\"},\"issue\":{\"number\":1}}"
      h.assert_error({()? => _Target.parse(invalid)? })
    end

class \nodoc\ iso _TestChanges is UnitTest
  fun name(): String => "labeler/changes"

  fun apply(h: TestHelper) ? =>
    let both = _Changes(" a, ,A, b, discuss during sync ", " B, c,c")?
    h.assert_array_eq[String](["a"; "discuss during sync"], both.additions)
    h.assert_array_eq[String](["B"; "c"], both.removals)
    h.assert_array_eq[String](
      ["status - new"],
      _Changes("status - new", "")?.additions)
    h.assert_array_eq[String](["a/b"], _Changes("", "a/b")?.removals)
    h.assert_error({()? => _Changes(", ", " ,")? })
    h.assert_error({()? => _Changes("a", "b, .")? })
    h.assert_error({()? => _Changes("", "..")? })

class \nodoc\ iso _TestResponses is UnitTest
  fun name(): String => "labeler/responses"

  fun apply(h: TestHelper) ? =>
    let missing = req.UnexpectedStatus(404, "")
    let denied = req.UnexpectedStatus(403, "")
    h.assert_true(_Write.added(missing) is missing)
    h.assert_true(_Write.removed(denied) is denied)
    h.assert_true(_Write.removed(missing) is _Verify)
    h.assert_true(_Verify("review", missing) is missing)
    let creds = req.Credentials(TCPConnectAuth(h.env.root))
    let convert = gh.PaginatedListJSONConverter[gh.Label](gh.LabelJSONConverter)
    let data =
      """
      [{"id":1,"node_id":"a","url":"https://api.github.com/labels/1",
        "name":"Docs","color":"abcdef","default":false,"description":null},
       {"id":2,"node_id":"b","url":"https://api.github.com/labels/2",
        "name":"Review","color":"abcdef","default":false,"description":null}]
      """
    let json = JSONNav(JSONParser.parse(data) as JSONValue)
    let page = convert(json, "", creds)?
    h.assert_true(_Verify("review", page) is _StillPresent)
    h.assert_true(_Verify("other", page) is None)
    h.assert_true(_Write.added(page.results) is None)
    h.assert_true(_Write.removed(page.results) is None)

    // A relative link tests the next request without opening a connection.
    let first = convert(json, "</next>; rel=\"next\"", creds)?
    let next = _Verify("other", first) as Promise[_Page]
    h.long_test(5_000_000_000)
    next.next[None]({(result: _Page) =>
      match result
      | let err: req.InvalidURL => h.complete(_Verify("other", err) is err)
      else h.complete(false)
      end
    })
