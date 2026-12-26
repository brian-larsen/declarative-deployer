# Git is the source of truth for resource IDs and delivery

Generated manifests are delivered to a Git repository, and that repository is the only record of which resource IDs exist. Each ID can appear once, keyed by the ID alone so uniqueness holds across environments, and an `apply` delivers all of its manifests in a single commit on a new branch with a pull request, so it either lands whole or not at all. Nothing is pushed straight to main, so SRE reviews every change, and `apply` succeeds once the pull request is created. Validation checks both main and open pull requests, and two near-simultaneous requests for the same ID are caught as a merge conflict. A reservation database would duplicate what Git already enforces, add a service to host and secure, and leave two records that could disagree. It also delivers files by a path that fits GitOps tools such as Argo CD or Flux, which apply the repository to the cluster.

## Considered Options

- **Shared PostgreSQL registry with atomic reservations** (in Docker, then in the cluster): gave atomic reservation across several repos or clusters, and the commit worked as a completion signal. Dropped because the single manifest repository already gives uniqueness, and the registry needed hosting, credentials and a re-export path for a killed process.
- **Local Downloads folder output**: dropped because developers would have to carry the files to the repository by hand.
- **Terraform instead of Kubernetes manifests**: not chosen because the resources are Kubernetes objects the cluster already reconciles. It remains a possible second output for resources outside the cluster.

## Consequences

If resources must later be recorded across several repositories or clusters, the single repository no longer guarantees global uniqueness, and a registry would need to be reconsidered.
