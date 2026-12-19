# Contributing

Thanks for helping. This repository has one maintainer, so the process is short, and everything below is how the maintainer works too.

## Reporting a bug or asking for a feature

Open an issue in [GitHub Issues](https://github.com/sethbergman/gitlab-runner-platform/issues). For a bug, include what you ran (the command, or the Terraform, manifest or flag values), what you expected, what happened instead, and the versions involved: the autoscaler image tag, Terraform and provider versions, the Kubernetes version and the gitlab-runner chart version. Logs from the autoscaler (JSON lines on stderr) help most.

Issues are the public, searchable record of bugs and requests. Expect a first response within a week.

**Security problems do not go in issues.** Report them privately as described in [SECURITY.md](SECURITY.md).

## Proposing a change

1. Fork the repository and work on a branch.
2. Make the change, with tests (see below), and run the checks locally:

   ```bash
   make test       # gofmt, go vet, race-checked unit tests, coverage floor
   make validate   # actionlint, terraform fmt/validate/test, kubeconform, promtool (needs the tools and Docker)
   ```

3. Open a pull request against `main`. Say what the change does and why, and link the issue if there is one.

`main` accepts changes only through pull requests. A pull request can merge once all nine CI jobs pass and it adds no new CodeQL alert of error severity or of medium security severity or higher. Pull requests are squash-merged, so the pull request title becomes the commit message: write it as a sentence that says what changes. Workflow runs on a first-time contributor's pull request wait for the maintainer to approve them.

## What a change needs to be accepted

- **Tests for new behaviour.** New functionality comes with automated tests that exercise it, and a bug fix comes with a test that fails without the fix. Where that lives depends on what changes:
  - Go code under `autoscaler/`: unit tests next to the code (`*_test.go`). `make test` enforces a statement-coverage floor (`COVERAGE_FLOOR` in the [Makefile](Makefile)); raise it when coverage rises, never lower it to get a change through. Input parsing gets a fuzz target (`make fuzz`).
  - The Terraform module: a `terraform test` assertion under `terraform/modules/runner-fleet/tests/` for each guardrail it promises.
  - Manifests, alert rules and dashboards: they must pass kubeconform and promtool, and a new alert needs a promtool unit test that fires it.
- **No new warnings.** `gofmt` and `go vet` must be clean, actionlint (with shellcheck) must pass on every workflow, and Checkov must pass, with any skipped check justified inline.
- **Pinned dependencies.** Actions are pinned to a commit with the release in a comment, images by digest, and CI tools by version under `.github/versions/`. The autoscaler uses the Go standard library only; adding a third-party module needs a reason in the pull request.
- **No secrets.** Tokens and keys never go in Git, Terraform state or workflow files.
- **Docs kept true.** If the change alters behaviour that the README, `docs/` or a decision record under `docs/decisions/` describes, update it in the same pull request. A significant design choice gets a new decision record.

## Releases

Releases are annotated `v*` tags on `main`, cut by the maintainer. CI builds and signs the image and creates the GitHub Release. When a release fixes a publicly known vulnerability, its release notes name the advisory (CVE or GO-ID) under a **Security fixes** heading.

## License

By contributing you agree that your contribution is licensed under the [MIT License](LICENSE) of this repository.
