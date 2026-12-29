# Development readiness checklist

Goal: the SRE team building the tool can test every in-scope piece locally on their own machine. This list is not about production readiness, other developers' use, or the future UI.

## Decisions to make first
All decided; the details are in `docs/PROJECT.md` ("Declaration format and rules") and ADR 0005.
- [x] Declaration file format: kinds, required fields, one `environment` per declaration, `id`, and the `uses`, `namespace` and `target` links.
- [x] How the tool opens a pull request: the `gh` CLI behind a thin wrapper, using the SRE developer's own `gh` login. Setup is in `docs/local-setup.md` (XPLAT-16).
- [x] Database ID length limit: 40 characters (63 for other kinds). To be confirmed on the local test cluster.
- [x] A minimal first set of policies: image tag rule (warning in dev and test, error in prod) and a prod minimum of 2 deployment replicas.
- [ ] Tooling for the Python project (language version, libraries, test runner). Deferred; decide in the project skeleton ticket.

## Environment setup
- [x] A throwaway GitHub repository to act as the manifest repository, with SSH access for the SRE developers.
- [x] A local test cluster using `kind` (already installed, with Docker) and the CloudNativePG operator installed, used only to check that generated manifests are accepted. The tool never applies them.

## Build, in dependency order
- [ ] Python project skeleton: package, terminal entry point (`deployer dry-run` and `deployer apply`, `--repo` flag and `DEPLOYER_MANIFEST_REPO`), test runner.
- [ ] Declaration intake: parse YAML and report malformed files clearly.
- [ ] Policy files loaded from this repo, with the two starter policies.
- [ ] Validator: policy checks, valid Kubernetes names and ID length limits, strictness rules (unknown fields with `--allow-unknown-fields`, duplicate IDs, wrong-kind links, empty list, bad environment), links in the same environment and resolved against the declaration or main only, and Resource ID uniqueness across kinds against the main branch and open pull requests. Fails closed when the repository cannot be read.
- [ ] Feedback reporter: plain-language errors and warnings with "did you mean" suggestions; non-zero exit on any error.
- [ ] Manifest generator: namespace, pod, deployment, service, and CloudNativePG database; one file per resource at `resources/<id>.yaml` with the environment and kind labels; no passwords in any file; `uses` wiring; operator note text for the pull request body.
- [ ] Dry run mode: read-only, summary only.
- [ ] Git delivery and apply: new branch `deployer/<environment>/<utc-timestamp>`, one commit with every manifest, push, open the pull request with the body described in PROJECT.md.
- [ ] Failure cleanup: the branch and local files are removed and the user is told that no pull request was created.

## Verify locally
- [ ] Unit tests for validation, generation and uniqueness logic.
- [ ] The seven Resource ID situations from `docs/overview.html` behave as described, including closing a pull request without merging to free an ID, and a link to a resource that exists only in an open pull request being rejected.
- [ ] Forced failures (push fails, pull request creation fails) leave nothing behind.
- [ ] Generated manifests pass `kubectl apply --dry-run=server` against the local test cluster, and the database comes up under the operator.
- [ ] One end-to-end run: example declaration, then dry run, then apply, then a reviewable pull request in the test repository.

## Not needed yet
Policy rules beyond the starter set, per-team policy, how app developers get GitHub credentials, hosting, and anything in the future-enhancements list.
