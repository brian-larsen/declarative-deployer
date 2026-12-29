# Policies

SRE-owned rules that a declaration must satisfy. One YAML file per policy; the validator loads every `*.yaml` here. These are starter values; SRE replaces them later (production and per-team rules are out of scope for XPLAT-17).

## Fields

| field | required | meaning |
|---|---|---|
| `id` | yes | Matches the file name. Also names the check function in the validator. |
| `description` | yes | Why the rule exists. |
| `applies_to` | yes | Resource kinds checked. |
| `severity` | yes | `dev`, `test`, `prod`, each `off`, `warning` or `error`. A stricter prod rule is a higher severity or tighter parameter there. |
| `params` | no | Values the check reads. A value may be a single value or a map per environment. |
| `message` | yes | Plain-language text shown to the developer; `{placeholders}` are filled by the check. |

## Adding a rule

1. Copy an existing file to `policies/<new-id>.yaml` and set the fields above.
2. Add a check function named for the `id` in the validator and a unit test for each environment.
3. Open a pull request for SRE review.

A rule that only changes a threshold or severity needs just the YAML edit.
