# Declarative Deployer

## Problem
App development teams need to launch new resources in any environment (dev, test, prod), but they don't own the infrastructure and can't create resources directly. Declarative Deployer lets them state what they need, without worrying about implementation steps. The tool checks the request against SRE-owned policy and produces the Kubernetes manifests that would create the resources, delivered through Git.

## Success criteria
- Developers can request a resource without knowing or owning Kubernetes.
- Invalid requests are caught before they reach the SRE team.

## Users and actors
- **Application developers**: run the tool in their own terminals and author declaration files.
- **SRE team**: owns the infrastructure and maintains the validation policies and docs the tool checks against.

## Deliverable
A terminal application, backed by a set of Python functions and classes, that takes a YAML declaration file as input and delivers Kubernetes manifests to a Git repository.

Components:
- **Declaration intake**: reads a YAML declaration file of requested resources and their desired state.
- **Validator**: checks the request against policy and docs stored as files in this repo. Verifies that each resource ID is not already present in the manifest repository, and fails the request if it is.
- **Feedback reporter**: reports errors, warnings and changes in plain language so developers can fix their request quickly.
- **Manifest generator**: turns a valid declaration into Kubernetes manifest file(s).
- **Git delivery**: commits the generated manifests to a new branch of the manifest repository and opens a pull request against the main branch. Nothing is pushed directly to main.
- **Modes**:
  - `dry run`: summarizes the changes that would be made, plus any errors or potential issues. It reads the main branch and open pull requests of the manifest repository without changing anything.
  - `apply`: processes the declaration, commits all of its manifests together on a new branch, and opens a pull request. Success means the pull request was created without errors. It is all-or-nothing: if any step fails, including opening the pull request, a cleanup block deletes the branch (if it was pushed) and the local working files, and tells the user that no pull request was created. Resources themselves are only created later, when SRE merges the pull request and an orchestrator applies it.

Supported resource types: Pods, Deployments, namespaces, Services, and databases. Nodes are not supported. Databases are operator-managed with CloudNativePG, and PostgreSQL is the only supported engine. The tool generates the operator's custom resource from an abstract request (version, size). Manifests never contain real credentials; the operator generates them, and credentials are handled outside this service. A pod or deployment refers to its databases with a `uses` list of Resource IDs (see "Declaration format and rules"). The generated app gets the connection host and a reference to the operator-generated credentials secret. Every `apply` that includes a database delivers a note alongside the manifests telling the SRE team that the matching database operator must already exist in the target cluster. The tool does not check the cluster in this version.

Data flow: YAML declaration, then validation against repo-hosted policy files and the current manifest repository, then feedback (dry run) or a pull request with one commit of manifests in the manifest repository (apply). The target environment (dev, test, prod) is one `environment` field for the whole declaration, and production has stricter validation rules than the other environments. The manifest repository is the only external integration.

Idempotency: Git is the source of truth. Each Resource ID can exist only once in the manifest repository, across all environments and all kinds (ADR 0005). Resubmitting a request for an existing Resource ID, whether it is already on the main branch or in an open pull request, is an error that prompts the user to change the request. A Resource ID in a pull request that is closed without merging becomes free again. If two pull requests for the same new ID are opened at nearly the same time, both pass validation, but the second cannot be merged because it conflicts with the first, and SRE sees the conflict.

## Declaration format and rules
Decided for the local-development milestone (XPLAT-14). The standalone schema doc is [declaration-format.md](declaration-format.md), with examples in `docs/examples/`.

```yaml
environment: dev            # one per declaration: dev, test or prod
resources:
  - kind: namespace
    id: orders
  - kind: database
    id: orders-db
    namespace: orders
    version: "16"
    size: small             # small, medium or large
  - kind: deployment
    id: orders-api
    namespace: orders
    image: registry.example.com/orders-api:1.4.0
    replicas: 2
    uses: [orders-db]
  - kind: service
    id: orders-api-svc
    namespace: orders
    target: orders-api
    port: 8080
```

| kind | required fields | optional fields |
|---|---|---|
| namespace | `id` | none |
| pod | `id`, `namespace`, `image` | `uses` |
| deployment | `id`, `namespace`, `image` | `replicas` (default 1), `uses` |
| service | `id`, `namespace`, `target`, `port` | none |
| database | `id`, `namespace`, `version`, `size` | `engine` (default and only value `postgresql`) |

**Links.** `uses` (pod or deployment to databases, a list), `namespace` (every kind except namespace to a namespace) and `target` (service to a pod or deployment) each name a Resource ID. A link must point at the right kind, at a resource in the same environment, at a resource in the same namespace or a cluster-scoped one (today only a namespace), and at a resource that is in the same declaration or already on the main branch of the manifest repository. A resource that exists only in an open pull request cannot be linked to: the error names the pull request and says to wait for the merge. (The ID itself is still reserved by that pull request.)

**IDs.** Unique across all kinds and environments (ADR 0005). Valid Kubernetes names, at most 63 characters, and at most 40 for databases (the operator adds suffixes). The 40 is a starting value to confirm on the local test cluster.

**Strictness.** These are errors: unknown or misspelled fields, duplicate IDs in one file, a link to the wrong kind, an empty `resources` list, a missing or invalid `environment`. The message suggests the nearest valid field name. `--allow-unknown-fields` turns unknown fields into a warning in both modes; the fields are dropped, never copied into a manifest, and are listed in the pull request body.

**Errors and warnings.** Errors block both modes and give a non-zero exit code in dry run and apply. Warnings never block; apply also puts them in the pull request body.

**Starter policies** (XPLAT-17; placeholders for SRE to replace, one YAML file each in `policies/`, how to add one in `policies/README.md`):
1. `image-tag`: no tag or `latest` is a warning in dev and test and an error in prod.
2. `deployment-min-replicas`: a deployment in prod needs at least 2 replicas.
3. `image-registry`: images must start with `registry.example.com/`; warning in dev, error in test and prod.
4. `replica-ceiling`: at most 3 replicas in dev, 5 in test, 20 in prod.
5. `database-version`: PostgreSQL 15, 16 or 17; prod allows only 15 and 16.
6. `database-id-length`: database IDs at most 40 characters and starting with a letter.

The 40 is confirmed against CloudNativePG: the operator rejects Cluster names over 50 characters and requires a DNS-1035 label, so 40 leaves 10 characters of margin for derived names. A run on the local test cluster remains a checklist item.

**Manifest repository layout.** One file per Resource at `resources/<id>.yaml`, possibly holding several Kubernetes documents. Every object carries the labels `declarative-deployer/environment` and `declarative-deployer/kind`, so the validator can read an existing resource's environment and kind from main. The validator ignores everything else in the repository.

**Command line.** `deployer dry-run <file>` and `deployer apply <file>`. The repository comes from `--repo owner/name`, falling back to the `DEPLOYER_MANIFEST_REPO` environment variable; the base branch is `main`. Pull requests are opened with the `gh` CLI behind a thin wrapper module, so the GitHub API could replace it later (XPLAT-16). The CLI was chosen over the API because the developer's own `gh` login supplies the credentials, so the tool stores and handles no token, and API calls stay out of scope. Because the wrapper is one module, the choice is cheap to reverse, so it has no ADR. `gh` is used in both modes: dry run reads open pull requests and the files they touch, and apply opens the pull request. Branch push and branch cleanup use SSH, not `gh`. Credentials are set up as in [local-setup.md](local-setup.md). If the repository cannot be read (for example `gh` is not logged in or the network is down), both modes fail with a plain-language message and a non-zero exit code; there is no offline mode.

**Pull request.** Branch name `deployer/<environment>/<utc-timestamp>`. The body has an environment line, a table of resources, any warnings, and, when a database is included, the note that the CloudNativePG operator must already exist in the cluster. The note is not a file in the repository.

## Scope
### In scope
- Python functions and classes that take a YAML declaration, validate it against docs and org policies, report required changes or failures, and generate Kubernetes manifests.
- Delivering the generated manifests to a Git repository as a pull request.
- Creating new resources only. Editing or altering existing resources is not supported.
- Terminal application interface.
- Dry run and apply modes.

### Out of scope
- Web UI, HTTP requests and API calls.
- GitOps repository intake (reading declarations from a repository).
- Containerized artifacts.
- Applying the manifests to a cluster. Output ends at the manifests committed in the manifest repository, and an orchestrator takes them from there.
- Editing or altering existing resources.

## Potential future enhancements
- JSON declaration file input.
- Other output formats, such as Helm or Terraform (for example for cloud resources outside the cluster).
- Web UI with a form that submits HTTP requests and triggers API calls.
- GitOps repository intake.
- Containerized artifact generation.
- Once the full UI app exists: check the cluster for the required database operator, then either install it automatically or open a PR in a repo for SRE review before an orchestrator processes the generated files.

## Open questions
- Policies beyond the six starter rules, including production-specific and per-team differences, are not defined yet. The SRE team will define them.
- How application developers (not the SRE team building the tool) get `gh` credentials is not decided. The SRE team's local setup is decided (XPLAT-16): see [local-setup.md](local-setup.md).

## Notes for later
- Implementation language is Python.
- Policies and docs live as files in this repo.
- The manifest repository holds one path per Resource ID, keyed by the ID alone (not the environment), so Git enforces uniqueness across environments.
- Developers are given access to the manifest repository on GitHub and authenticate over SSH.
- The target cluster and the CloudNativePG operator are installed and owned by SRE before manifests are applied.
