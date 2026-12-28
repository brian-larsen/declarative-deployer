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

## What happens when it is not set up

If `gh` is missing, not logged in, or the network is down, both modes stop with a plain-language message and a non-zero exit code. There is no offline mode and nothing is pushed.

## Checking it works

```bash
gh repo view "$DEPLOYER_MANIFEST_REPO" --json name
gh pr list --repo "$DEPLOYER_MANIFEST_REPO" --state open --json number,files
```

Both must succeed before running `deployer dry-run`.
