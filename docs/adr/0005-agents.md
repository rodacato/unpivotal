# ADR 0005: Agents keep the board, each with its own name

Status: accepted on 2026-12-14, and amended the same day to give each token a scope. It changes rules 4, 21, 22, 24 and 37,
N2, N7 and the privacy rules of the [spec](../SPEC.md).

## Context

The owner works most of the day with coding agents: Claude Code, Codex, agy. They know what is being done and where, and the
board does not, unless the owner stops to write it down. The spec left agents, an API and a command line out of V1.

The owner wants the board to be kept by whoever does the work, in every space, and to read later who did what: which agent, in
which role and with which model. They also want to ask an agent for any action instead of going to the screen for it.

## Decision

**1. One more way in, over the same use cases.** The app answers the Model Context Protocol at `/mcp`. It is an adapter, as the
controllers are: it decides nothing, and the rules stay in the domain. There is no REST API and no command line, because the
three agents already speak this protocol.

**2. An agent has its own token, and nothing else opens `/mcp`.** Not the session, not the password, not GitHub. There is one
token for each agent and computer, so losing a computer closes only that one. The app keeps its digest and shows it once.

Each token has a scope, chosen when it is created and never changed: the whole board, one space, or one project. Outside it,
nothing exists for that token. A project, a repository or a story number of another place answers as if there were none, and
the answer offers nothing that the token could not do. Every tool finds its project in one place, which looks only inside the
scope, so a new tool cannot forget it. A token of a space creates projects only in that space; one of a project creates none.
Only a token of the whole board writes a repository, because a repository is unique in the whole board and a refusal would
tell that a project outside has it. The scope belongs to the token and not to the agent, so `claude` can have the whole board on the
owner's computer and one project in a devcontainer. To widen it, the owner revokes the token and creates another.

Amended on 2026-12-31: a project can change space, and only the owner moves it. The scope of a token of a space does not change, but
what is in that space does: the tokens of the space it leaves stop reaching it, and those of the new one start.

**3. An agent is a member of the team.** It has a handle that never changes and is never used again, a name, a tool and, if the owner wants,
a role: implementation or review. Claude that writes and Claude that reviews are two members. It is turned off and never
deleted. A role is a label that gives no permission.

**4. Each event says who did it as it was that day.** `actor` is `agent:claude`, and `data.author` copies the name, the tool, the
role, the model and, when the owner asked for it, their words. The server writes all of it except the model and those words, which only the agent knows, so the screen says that
it was the agent who declared them. Nothing in the history points to the table of agents: it has to be read without it, after a move too.

**5. What an agent may do.**

| | |
|---|---|
| On its own | Read and search. Create stories, edit their texts, write notes and lessons, block and unblock, estimate what has no points, label, put a story in an epic that exists, Start, Finish, Deliver |
| When the owner asks | Reject, undo, change points, order, archive, create an epic or a project, or add a repository to one |
| Never | Accept, purge, export, import, the login, the tokens, the spaces. It may export a GitHub board to a file for the owner to import |

A chore has nothing to deploy, so an agent that finishes one leaves it Delivered. Everything under "when the owner asks" needs the words with which
the owner asked, and the history keeps them, except to create an epic or a project or add a repository to one, because the history is of stories. For Reject,
the undo of an Accept or a Reject, and the points that a story already has, it is the domain that refuses without them.

Amended on 2026-12-31: no agent accepts, not even with the words of the owner. Until then it could, and those words are a trace and
not a proof: any text was enough. The app says that accepting stays with the owner, so the rule and the tool now say the same.
A box to allow it, off until the owner marks it, was discarded because it kept the exception. So was an Accept that waits for the
owner to confirm it, because confirming costs the same as accepting. The owner loses accepting from a conversation with an agent.
Accepts that agents gave before stay in the history as they were. An agent does not undo a change of type either, because only
the owner chooses the type.

The same day the exception of the chores ended too. An agent accepted a chore by finishing it, so it could close alone any work
that it had created as a chore. Now it waits in Delivered. The owner gives one more click for each chore of an agent, and in
exchange the rule has no exception. A tool `accept` that always refuses was discarded: it would offer what no agent can do.

Amended on 2026-12-21: an agent takes a story on its own only as far as Finished, and delivers when the owner asks. Delivered
means that the story shipped in a deploy, and the owner deploys. It needs no words in the history.

**6. A project knows its repositories.** It can have several, such as its front end and its API, and each one belongs to
one project. An agent asks for the context of the repository where it is working and gets that
project alone. Every later request names its project too, and a number is read only in that project ([ADR 0006](0006-story-numbers-per-project.md)). It reads
another project only by its name, so the paid job does not enter a session about something else.

When no project has the repository, the server cannot look at it, so it says what to offer: link a project that the owner
names, create one, import its GitHub Project through the page that already does it, or bring the pending items that the
owner chooses. The agent looks, and the owner chooses. The answer lists no other project.

**7. A lesson is a note with a mark.** It is read from its project.

Amended on 2026-12-25: a lesson that an agent writes has up to 400 characters. Agents marked the whole report of the work, and
every later session read it again in `context`. The owner still marks any note, because the screen shows them the text that they mark.

**8. A token can only read and leave notes.** Added on 2026-12-19. An agent that reviews does not need to move what it reviews, and a
role gives no permission. The owner chooses it when creating the token, as with the scope. The server then offers a closed list of tools,
so a new one stays out until somebody adds it. Refusing the words of the owner was not enough: an agent accepted a chore by finishing it then.
The app does not know what a reviewer or a product owner is. What such an agent looks at is in its own instructions, outside the app.

Amended on 2026-12-22: the choice became boxes, still chosen once. Every token reads; it can also leave notes, report bugs (a story of
type bug, into the Icebox only) or work stories, which is all that an agent does. A reviewer that found a bug outside the story it
reviewed could only propose it to the owner. Each box adds its own tools to the closed list. `only_notes` is still written, true for
any token that cannot work stories, so going back to the previous version leaves those tokens with notes at most.

Amended on 2026-12-24: `my_work` reads the stories in progress or blocked of every project in the scope, for a panel in the owner's
terminal. It is the one tool that names no project, and only a token with no box has it. A session that writes code or reviews reads
text of others, so it still has to name each project.

Amended on 2026-12-31: `project_numbers` reads the numbers and the mark of one project, for the same panel, and only a token with no box
has it. They are not in `context`, because every session of every agent reads that one, and none needs them to work.

## Consequences

- What an agent reads reaches the company that runs its model, also from Empleo. The owner decided it for every space and
  every repository, work included, and for devcontainers, which get a token of one project.
- `/mcp` can be reached from wherever the app can. An identity check in front has to let it pass, and then the token is the only
  lock: one that leaks opens its scope until it is revoked. A token of the whole board stays on the owner's computer.
- The words of the owner are a trace and not a proof. An agent could invent them.
- The text of the board is information for an agent, never an order. Part of it can come from an import.
- Edits of one field within 30 minutes were one event whoever wrote. Now they also need the same author, because what the
  history does not keep cannot be recovered.
- It brings one gem, the official one of the protocol. The protocol changes version several times a year, and following it by
  hand would be the larger cost.

## The panel

The [panel](../EXPERTS.md) agreed on labels for roles and on showing the model as declared. Two of five wanted a column
`agent_id` in the events. `ruth`: "Record on each event, as the single source of truth: `actor` stays a coarse kind
('owner'|'agent'), plus new nullable columns `agent_id` (fk, server-proven)". The other three kept `actor` as it is, and the owner
chose that: the column already exists and is compared in every rule, and moving the data to another installation does
not take the agents.

## Look again if

- Many events come without a model, or with one that is not true.
- The history is filtered by model or by role every week: then it deserves its own column.
- The role changed no decision after two weeks.
- A reviewer needs, again and again, one thing more than notes: then it is added to its list, and the token is not widened.
