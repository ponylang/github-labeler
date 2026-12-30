# Release GitHub Labeler

1. Check that the release commit is at the tip of main and that CI passed. Run `make test-image package-linux` on Linux x86-64.
2. In [action-testing](https://github.com/ponylang/action-testing), use the commit SHA in a test workflow. Add two labels to a test pull request. Remove one twice. Check that the other label remains. Repeat on a test issue. Close the test pull request without merging it.
3. Check the changelog and release notes. Verify that the release bot can push tags and changes to main with `RELEASE_TOKEN`. Check the Zulip announcement credentials and the repository's package write permissions.
4. From a clean checkout of main, replace `X.Y.Z` with the agreed version. Run `git tag release-X.Y.Z` and `git push origin release-X.Y.Z`.
5. Make the GHCR package public as soon as the first image appears. If the anonymous pull fails, check the package visibility and rerun the failed announcement jobs.
6. Watch **Prepare for a release**, **Release** and **Announce a release**. The first workflow updates the version and tags the action with a reference to its prebuilt image. It restores the Dockerfile reference on main. The next workflow publishes the image, Linux archive and SHA-512 checksum. The announcement workflow compares the packaged binary with the image before it publishes the notes.
7. Verify that a caller in action-testing can pull the versioned image and run the tagged action. Confirm that the package is public before switching other repositories.
