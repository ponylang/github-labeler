# GitHub Labeler

GitHub Labeler adds or removes labels on the issue or pull request that triggered your workflow. It leaves all other labels in place.

## Label new issues for triage

Create a `needs triage` label in your repository. Save this workflow as `.github/workflows/triage.yml`.

```yaml
name: Triage issues

on:
  issues:
    types: [opened, reopened, closed]

permissions:
  issues: write

jobs:
  triage:
    runs-on: ubuntu-latest
    steps:
      - name: Add new and reopened issues to the triage queue
        if: github.event.action != 'closed'
        uses: docker://ghcr.io/ponylang/github-labeler:0.1.0
        env:
          LABELER_TOKEN: ${{ github.token }}
          LABELER_ADD: needs triage

      - name: Remove closed issues from the triage queue
        if: github.event.action == 'closed'
        uses: docker://ghcr.io/ponylang/github-labeler:0.1.0
        env:
          LABELER_TOKEN: ${{ github.token }}
          LABELER_REMOVE: needs triage
```

## Inputs

When you use the Docker image directly, set `LABELER_TOKEN` and at least one of the two label variables under `env`. When you use the repository action, supply inputs under `with`.

| Docker environment variable | Action input | What to supply |
| --- | --- | --- |
| `LABELER_ADD` | `add-labels` | One or more label names, separated by commas. |
| `LABELER_REMOVE` | `remove-labels` | One or more label names, separated by commas. You cannot remove `.` or `..`. |
| `LABELER_TOKEN` | `repo-token` | A GitHub token with permission to change labels. Only the repository action defaults to `github.token`. |

You can add and remove labels in the same step. For example, after triage you can mark an issue as ready for a contributor.

```yaml
- uses: docker://ghcr.io/ponylang/github-labeler:0.1.0
  env:
    LABELER_TOKEN: ${{ github.token }}
    LABELER_ADD: documentation, help wanted
    LABELER_REMOVE: needs triage
```

Supply at least one existing label name. GitHub Labeler trims spaces around names and skips empty entries. A comma always separates names. The action ignores ASCII case when it checks for duplicates. If a name appears in both lists, the action only removes that label.

## Events and permissions

Use a Linux x86-64 runner with Docker. The action reads the repository and issue or pull request number from the event. You do not need to check out the repository.

| Event | Target | Token permission |
| --- | --- | --- |
| `issues` | Issue | `issues: write` |
| `issue_comment` | Issue or pull request with the comment | `issues: write` or `pull-requests: write` for the target |
| `pull_request`, `pull_request_target`, `pull_request_review` | Pull request | `pull-requests: write` |

For pull requests from forks, GitHub can restrict the workflow token to read access and withhold repository secrets. If you use `pull_request_target`, keep untrusted pull request code out of the job that has write access.

## Retries

Adding a label that is already present or removing one that is absent succeeds. If GitHub returns 404 on removal, the action reads the label assignments to confirm that the label is absent.

The action adds labels in one request and then removes them one at a time. If a request fails, the step fails and earlier changes can remain. Check the labels before you retry.

## Development

Run `make test-image` for the Pony tests and `make package-linux` to build the image and static Linux x86-64 archive. Run `make lint` with Corral and pony-lint in the builder from the Dockerfile. See [the release checklist](RELEASE_PROCESS.md).
