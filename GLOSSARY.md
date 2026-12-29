# Declarative Deployer

Lets application developers request infrastructure resources by declaring what they need, without owning or understanding the infrastructure. The SRE team owns the policies requests are checked against.

## Language

**Declaration**:
A YAML file in which a developer states the **Resources** they want and the single **Environment** they all belong to.
_Avoid_: Config, request file, spec

**Resource**:
Something a developer asks for: a pod, deployment, namespace, service or database. Each has a **Resource ID**.
_Avoid_: Object, component, asset

**Resource ID**:
The globally unique name that identifies one **Resource**, across all **Environments** and all kinds of **Resource**: a database and a service cannot share an ID. Once its **Manifest** is in the **Manifest repository**, or in an open pull request against it, it cannot be requested again. If that pull request is closed without merging, the ID is free again.
_Avoid_: Name, key, identifier

**Uses**:
A declared link from one **Resource** to a database **Resource**, by its **Resource ID**. Both must be in the same **Environment** and the same namespace.
_Avoid_: Depends on, binds to, connection

**Namespace reference**:
A declared link from a pod, deployment, service or database **Resource** to the namespace **Resource** it lives in, by its **Resource ID**. The namespace must be in the same **Declaration** or already in the **Manifest repository**, and in the same **Environment**.
_Avoid_: Placement, parent, scope

**Target**:
A declared link from a service **Resource** to the pod or deployment **Resource** it exposes, by its **Resource ID**. Both must be in the same **Environment** and the same namespace.
_Avoid_: Selector, backend, points to

**Cluster-scoped resource**:
A **Resource** that belongs to no namespace, so any **Resource** may link to it; today only the namespace **Resource**. Every other **Resource** may link only within its own namespace.
_Avoid_: Global resource, unnamespaced resource

**Environment**:
The stage a **Resource** is for: dev, test or prod. A **Declaration** has exactly one **Environment**; a **Resource** takes the **Environment** of the **Declaration** it came from. Production is held to stricter **Policies**.
_Avoid_: Stage, tier, target

**Policy**:
An SRE-owned rule or document that a **Declaration** must satisfy before **Manifests** are generated.
_Avoid_: Rule, guardrail, constraint

**Severity**:
How a **Policy** treats a breach in a given **Environment**: off, warning (reported, never blocks) or error (blocks the request). A **Policy** is stricter for production when its **Severity** or limit is tighter there.
_Avoid_: Level, priority

**Manifest**:
A generated Kubernetes file that describes exactly one **Resource** and could later be used to create it.
_Avoid_: Output file, artifact, config

**Manifest repository**:
The Git repository where generated **Manifests** are delivered, and the single record of which **Resource IDs** exist.
_Avoid_: Registry, deployment repo, output folder

**Dry run**:
A mode that checks a **Declaration** against the **Manifest repository** and reports the changes, errors and potential issues, without delivering any **Manifest**.
_Avoid_: Preview, simulate, plan

**Apply**:
A mode that validates a **Declaration** and delivers all of its **Manifests** to the **Manifest repository** together. It succeeds completely or has no effect.
_Avoid_: Deploy, submit, run
