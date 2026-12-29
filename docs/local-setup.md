# Local setup: GitHub credentials

For the SRE developers building and testing the tool. Application developers' credentials are not decided yet (see `docs/PROJECT.md`, "Open questions").

The tool needs two separate credentials for the manifest repository:

| Credential | Used for | Mode |
|---|---|---|
| SSH key | pushing the branch, deleting it on cleanup | `apply` |
| `gh` login | reading open pull requests and their files, opening the pull request | `dry-run` and `apply` |

The tool stores no token. It runs `gh`, which uses the developer's own login.

## 1. SSH (branch push)

Use the SSH key already registered with your GitHub account. Check it with:

```bash
ssh -T git@github.com
```

## 2. `gh` login

Log in once, choosing SSH as the git protocol so `gh` never configures an HTTPS credential helper that competes with your SSH push path:

```bash
gh auth login --hostname github.com --git-protocol ssh
```

The default scopes (`repo`, `read:org`, `gist`) are enough. The token is kept in the macOS keychain.

Do not set `GH_TOKEN` for local testing; it overrides the keychain login and hides which account is in use.

## 3. Pick the right account

`gh` can hold several accounts, and the active one is the identity the tool uses. For local testing use the personal account `brian-larsen`, which owns the throwaway manifest repository.

```bash
gh auth status
gh auth switch --hostname github.com --user brian-larsen
```

`gh auth status` must show `brian-larsen` as the active account, with no "token is invalid" line.

## 4. Point the tool at the throwaway repository

```bash
export DEPLOYER_MANIFEST_REPO=brian-larsen/<throwaway-repo>
```

or pass `--repo owner/name`.

## 5. Create the throwaway manifest repository (one time)

Already done for this project; repeat only if the repository is deleted. It is private, with `main` as the default branch and one initial commit (README and `resources/.gitkeep`) so there is a `main` to branch from:

```bash
gh repo create brian-larsen/deployment-manifests-demo --private
```

Check that you can push and delete a branch over SSH:

```bash
git clone git@github.com:brian-larsen/deployment-manifests-demo.git && cd deployment-manifests-demo
git checkout -b smoke-test && git commit --allow-empty -m smoke && git push origin smoke-test
git push origin --delete smoke-test
```

## 6. Local test cluster (kind + CloudNativePG)

The cluster only checks that generated manifests are accepted. The deployer never applies to it. Docker must be running.

```bash
scripts/dev-cluster.sh up      # creates kind cluster "deployer-dev", installs pinned CloudNativePG, waits for ready
scripts/dev-cluster.sh status
scripts/dev-cluster.sh down    # deletes the cluster
```

Versions are pinned at the top of the script (Kubernetes node image and CloudNativePG release). `up` is safe to re-run.

Check that server-side validation works. The valid manifest must pass and the invalid one must be rejected:

```bash
kubectl --context kind-deployer-dev apply --dry-run=server -f dev-cluster/smoke/valid-cnpg-cluster.yaml
kubectl --context kind-deployer-dev apply --dry-run=server -f dev-cluster/smoke/invalid-cnpg-cluster.yaml
```

## What happens when it is not set up

If `gh` is missing, not logged in, or the network is down, both modes stop with a plain-language message and a non-zero exit code. There is no offline mode and nothing is pushed.

## Checking it works

```bash
gh repo view "$DEPLOYER_MANIFEST_REPO" --json name
gh pr list --repo "$DEPLOYER_MANIFEST_REPO" --state open --json number,files
```

Both must succeed before running `deployer dry-run`.
