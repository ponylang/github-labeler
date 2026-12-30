# GitHub Labeler

Add or remove labels on the issue or pull request that triggered a GitHub Actions workflow. The action leaves other labels in place.

## Use the action

This example adds `discuss during sync` when someone opens or reopens an issue or pull request. It removes the label when someone closes it. Use a published version or its full commit SHA in both `uses` lines.

```yaml
name: Label issues and pull requests
on:
  issues:
    types: [opened, reopened, closed]
  pull_request_target:
    types: [opened, reopened, closed]

permissions:
  issues: write
  pull-requests: write

jobs:
  label:
    runs-on: ubuntu-latest
    steps:
      - uses: ponylang/github-labeler@0.0.0
        if: github.event.action != 'closed'
        with:
          add-labels: discuss during sync
      - uses: ponylang/github-labeler@0.0.0
        if: github.event.action == 'closed'
        with:
          remove-labels: discuss during sync
```

Use a Linux x86-64 runner with Docker. The action reads `repository.full_name` and either `issue.number` or `pull_request.number` from the event. This includes `issue_comment` and `pull_request_review` events. The token must have write access to the target. A review from a fork can run with a read-only token and no repository secrets. Keep untrusted pull request code out of jobs with write access. This action needs no checkout.

## Inputs

| Input | Meaning |
| --- | --- |
| `repo-token` | GitHub token. Defaults to `github.token`. |
| `add-labels` | Comma-separated names to add, such as `documentation, help wanted`. |
| `remove-labels` | Comma-separated names to remove. You cannot remove `.` or `..`. |

Supply at least one name. Use existing repository labels. The action trims surrounding whitespace and skips empty entries. Names cannot contain commas. The action ignores ASCII case when it checks for duplicates. If both lists contain a name, the action only removes that label.

The action adds labels in one request, then removes each label in turn. You can repeat a request. If GitHub returns 404 on removal, the action checks that it can read all the label assignments and that the label is absent. A failed step can leave changes in place. Check the labels before you retry.

## Replace andymckay/labeler

For workflows that use only the inputs above, change the `uses` reference. Keep any explicit `repo-token` if you need the same permissions or event triggers. The old action compares names by exact spelling and writes the complete list of labels. GitHub Labeler changes only the requested assignments. It fails the step on an invalid event, an empty request or an API failure.

GitHub Labeler does not support project cards, `ignore-if-assigned` or `ignore-if-labeled`. Check for these before switching a workflow.

## Development

Run `make test-image` for the Pony tests and `make package-linux` to build the image and static Linux x86-64 archive. Run `make lint` with Corral and pony-lint in the builder from the Dockerfile. See [the release checklist](RELEASE_PROCESS.md).
