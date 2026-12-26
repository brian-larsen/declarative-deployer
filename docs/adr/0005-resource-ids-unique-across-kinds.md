# Resource IDs are unique across all kinds

A Resource ID is unique across every environment and every kind of resource, and the manifest repository holds exactly one path per ID (`resources/<id>.yaml`). A deployment and its service therefore cannot share a name: the developer picks distinct IDs such as `orders-api` and `orders-api-svc`. This keeps the rule from ADR 0004 simple, because the ID alone is the key, so Git enforces uniqueness with no knowledge of kinds, and a path never needs to be parsed to know whether it is taken. The cost is that developers cannot use the common "same name for deployment and service" habit, and the tool must give a clear error when they try.

## Considered Options

- **Unique per kind and ID together**: lets a deployment and a service share a name, which matches Kubernetes and common habit. Dropped because the repository path would have to include the kind, so uniqueness is no longer the ID alone, the glossary term gets harder to state, and a later change of kind rules would move every path.

## Consequences

Changing this later means moving files in the manifest repository, so the rule should be treated as fixed. A naming convention (for example a `-svc` suffix) can be added as a policy without changing the rule.
