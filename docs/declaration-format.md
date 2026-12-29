# Declaration file format

A **Declaration** is one YAML file. It names a single `environment` and lists the `resources` a developer wants. See `GLOSSARY.md` for the terms and `docs/examples/` for complete files.

## Top level

| field | required | values |
|---|---|---|
| `environment` | yes | `dev`, `test` or `prod`. Applies to every resource in the file. |
| `resources` | yes | A non-empty list of resources. |

## Resource kinds

Every resource has `kind` and `id`. The other fields depend on the kind.

| kind | required fields | optional fields |
|---|---|---|
| `namespace` | `id` | none |
| `pod` | `id`, `namespace`, `image` | `uses` |
| `deployment` | `id`, `namespace`, `image` | `replicas` (default 1), `uses` |
| `service` | `id`, `namespace`, `target`, `port` | none |
| `database` | `id`, `namespace`, `version`, `size` | `engine` (default and only value `postgresql`) |

### Field notes

- `id`: the Resource ID. A valid Kubernetes name, at most 63 characters, and at most 40 for databases, which must also start with a letter (CloudNativePG limit of 50, plus margin; see `policies/database-id-length.yaml`). Unique across all kinds and environments (ADR 0005), so a deployment and its service need different IDs.
- `image`: a container image reference. A missing tag or the `latest` tag is a warning in dev and test and an error in prod.
- `replicas`: a positive integer. A deployment in prod needs at least 2.
- `version`: the PostgreSQL major version, written as a quoted string such as `"16"`.
- `size`: `small`, `medium` or `large`. The tool maps each size to the operator's resource settings.
- `port`: an integer from 1 to 65535.

## Links

Three fields link one resource to another by Resource ID:

| field | on | points to |
|---|---|---|
| `namespace` | every kind except `namespace` | a namespace |
| `uses` | pod, deployment (a list) | databases |
| `target` | service | a pod or deployment |

A link must satisfy all of these:

1. It points at the right kind.
2. It points at a resource in the same environment.
3. It points at a resource in the same declaration, or already on the main branch of the manifest repository. A resource that exists only in an open pull request cannot be linked to; the error names the pull request and says to wait for the merge.
4. A resource that belongs to a namespace may link only to resources in that same namespace, or to cluster-scoped resources. It may not link to a resource in a different namespace. Today the only cluster-scoped kind is `namespace`, which is why every `namespace` link is allowed.

## Errors and warnings

These are errors, in both modes:

- unknown or misspelled fields (the message suggests the nearest valid field)
- duplicate IDs in one file
- a link to the wrong kind, a different environment, or a different namespace
- an empty `resources` list
- a missing or invalid `environment`

`--allow-unknown-fields` turns unknown fields into a warning. The fields are dropped, never copied into a manifest, and are listed in the pull request body.

## Examples

- [`01-minimal-dev.yaml`](examples/01-minimal-dev.yaml): a namespace and a pod.
- [`02-app-with-database.yaml`](examples/02-app-with-database.yaml): an app that uses a database, with a service in front of it.
- [`03-prod-into-existing-namespace.yaml`](examples/03-prod-into-existing-namespace.yaml): a prod declaration that adds to a namespace already in the manifest repository.
