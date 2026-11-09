# Glossary

The product's vocabulary, one term per row. Conversation, tickets, code, GitHub fields and UI all
use these words the same way. When a term changes meaning, this file changes in the same PR as the
code, or the code is renamed to match. Two words for one thing is a defect.

Born in the grill of 2026-11-08. `In code` names are provisional until the probe.

| Term | Means | Not to confuse with | In code |
|---|---|---|---|
| **Project** | A product I work on: one or more repos, with one queue. Dojo is a project. | *GitHub Project*, which is a **board** | `Project` |
| **Board** | The GitHub Project v2 that stores a project's items. It is the database. | *Project*. One project has one board. | `Board` |
| **Repo** | A GitHub repository. A project can span several. | *Project* | `Repo` |
| **Item** | One unit of work on a board: a draft, an issue or a PR-backed issue. | *Issue*, which is only one kind of item | `Item` |
| **Short ID** | A stable, human ID such as `KNT-12`: the project's prefix plus a number. It is stored in a board field and survives draft → issue conversion. What I say to an agent. | The GitHub issue number (`#123`), and `PVTI_…` node IDs | `ShortId` |
| **Queue** | A project's ordered list of items that are not Done. One per project; queues are never merged. | A cross-project ranking, which does not exist | `Queue` |
| **Icebox** | Items not yet ready for an agent: ideas, findings, one-liners. Status `Icebox`. | *Backlog* | `Status::Icebox` |
| **Agent-ready** | An item an agent can take and finish without asking me: acceptance criteria, context and repo are all present. Status `Ready`. | "Prioritized", which is about order, not readiness | `Status::Ready` |
| **Backlog** | The panel that shows a project's Ready items in position order. Position is priority. | *Icebox*; the `Priority` field, which this replaces | panel |
| **Fuel** | How many agent-ready items a project has. The sidebar shows it, and below ~3 it is low. | Velocity | `fuel()` |
| **Claim** | An agent or I take an item: Status → `Started`, plus an assignee, so no other session takes it. Done through the CLI. | Assigning without starting | `claim` |
| **In flight** | The panel that shows a project's Started, Finished and Delivered items. | *Backlog*, which shows Ready items | panel |
| **Started** | Someone is working on the item. | — | `Status::Started` |
| **Finished** | A PR for the item is open. Derived from GitHub, never set by hand. | *Done* | `Status::Finished` |
| **Delivered** | A second agent session reviewed the PR and the original agent addressed its comments. Ready for my decision. | *Finished*; merged | `Status::Delivered` |
| **Accept** | My decision that the item is done: I merge the PR, and the item moves to `Done`. Only a human can accept. | Merging done by an automation, which never counts as Accept | `accept` |
| **Reject** | My decision that the work is not right: the item goes back to `Started` with the reason written on it. | Closing the PR without a reason | `reject` |
| **Done** | Accepted. Evidence is the merged PR, or a written reason for a draft. | Closed by `Closes #N` alone | `Status::Done` |
| **Recurring** | A check that runs on a schedule per project (code-vulns, code-factory, coverage), with its last-run date. Overdue ones show in the sidebar. | A one-off chore item | `Recurring` |
| **Finding** | Something a recurring check reports. It enters the Icebox as a private draft with a `Finding ID`, never as a public issue. | An issue | `Finding` |
| **Security item** | Any item with security impact. It stays a draft forever and is never converted. | — | `is_security` |
| **Stale** | A state whose last sync with GitHub is older than the threshold. The UI marks it and does not pretend it is current. | Wrong | `stale` |
