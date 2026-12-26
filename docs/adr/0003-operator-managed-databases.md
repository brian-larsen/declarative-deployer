# Databases are operator-managed

A developer's database request is turned into a CloudNativePG `Cluster` custom resource (PostgreSQL only) for the operator running in the cluster, rather than a self-managed StatefulSet or a cloud-managed instance. Operators give backups, failover and upgrades without the tool or developers owning that logic. Because this version never checks the cluster, each `apply` that includes a database ships a note telling the SRE team the operator must already be installed. Later, the UI app is expected to check the cluster and either install the operator or open a PR for SRE review.

## Considered Options

- **Self-managed StatefulSet**: works on any cluster, but leaves backups, HA and upgrades to SRE.
- **Cloud-managed instance via a control plane (Crossplane, ACK)**: strongest for production, but needs cloud credentials and a control plane that is not set up.
