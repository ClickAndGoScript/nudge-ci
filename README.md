# Build and test runner

Runs macOS builds and tests of a private repository on GitHub's standard runners for public
repositories. No source code, secrets or build output are stored here.

- `.github/workflows/check.yml`: the only workflow, started with a commit SHA.
- `bin/`: what runs on the runner. All build output goes to a file that leaves it encrypted.
- `local/`: `check.ps1` starts a run, `get-log.ps1` downloads and decrypts its log.

Secrets (environment `private-source`, limited to `main`): `SOURCE_REPO`, `SOURCE_READ_TOKEN`
(fine-grained token, Contents: read), `STATUS_TOKEN` (fine-grained token, Commit statuses: write).

Try the pipeline without any secret or private code: `gh workflow run check.yml -f selftest=true`.
