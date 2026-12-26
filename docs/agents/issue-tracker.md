# Issue tracker: Jira (XPLAT)

Issues live in the Jira project `XPLAT`. Use the Atlassian CLI (`acli`) for all operations; run commands from anywhere, since there is no git remote to infer from.

## Conventions

- Create: `acli jira workitem create --project XPLAT --type Task --summary "..." --description "..." --label "needs-triage"`
- Read: `acli jira workitem view XPLAT-123`
- List/search: `acli jira workitem search --jql "project = XPLAT AND labels = needs-triage"`
- Comment: `acli jira workitem comment create --key XPLAT-123 --body "..."`
- Apply/remove labels: `acli jira workitem edit --key XPLAT-123 --labels "ready-for-agent"` (check `acli jira workitem edit --help` for add vs. replace semantics before relying on this, so existing labels aren't clobbered)
- Close / change status: `acli jira workitem transition --key XPLAT-123 --status "Done"`
- Link: `acli jira workitem link`

Run `acli jira workitem <command> --help` to confirm flags; they vary by acli version.

## When a skill says "publish to the issue tracker"

Create a work item in XPLAT. Use `Task` unless the skill specifies another type (e.g. `Bug`, `Epic`, `Story`).

## When a skill says "fetch the relevant ticket"

Run `acli jira workitem view <KEY>` (include comments if the skill needs discussion history).
