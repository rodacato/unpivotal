# ADR 0002: Modules, ports and results

Status: accepted on 2026-12-13. It replaces the part of [ADR 0001](0001-stack.md) that left dry-rb, repositories and an
event bus out of V1. Rails, Hotwire and PostgreSQL stay. Amended on 2026-12-25: a window asks for what changed, and
Action Cable waits (point 6).

## Context

The rules are plain Ruby and each command saves the story and its event together. That already is the inside of a
hexagon, but nothing names its edges, and everything lives in four flat folders.

The owner is the product owner, the project manager and the developer of unpivotal, and wants three things from its
structure: to change one part without knowing the others, to learn DDD, hexagonal architecture, dry-rb, events, Stimulus
and Action Cable one piece at a time, and to enjoy the work.

The [panel](../EXPERTS.md) advised a smaller change: all five seats would trim it, and `dhh` would leave out dry-monads
and the ports. The owner weighed that and chose structure, because learning and freedom to change are goals here. From
the panel it keeps the order: nothing is rewritten all at once, and phase 2 does not wait.

## Decision

**1. One module per part of the domain.**

| Module | Owns | First needed |
|---|---|---|
| `Stories` | States, types, estimates, order, notes | Exists |
| `Planning` | Iterations, velocity, the forecast | Exists |
| `Importing` | Reading another tool's export | Phase 2 |
| `Journal` | Where I left off, the summary, Done | Phase 2 |

A module uses another only through its use cases and queries, or by listening to its events. It is still one application
and one database.

**2. The same shape inside each one.**

```
app/modules/stories/
  domain/      rules and values: plain Ruby, no gems
  use_cases/   one per thing the owner can do
  ports/       what a use case needs from outside, named in the words of the domain
  adapters/    how that is done today: Active Record, a file
  queries/     what a screen reads
```

A folder appears when it has something to hold. Controllers and views stay where Rails puts them. The modules live in
`app` and not in `lib`, because they are the application and not something that could leave it; what keeps them apart is
`bin/check-domain`, not the folder.

**3. A port where there are two answers.** `Stories` has one, its store: find a story, change it and record the event, all
or nothing. Active Record is one adapter, and one in memory lets a use case be tested without a database. Reading goes
straight to Active Record, because a screen gains nothing from a port. The import has the second one: where the items
come from.

**4. Use cases answer with dry-monads.** `Success(event)` or `Failure(refusal)`, and a controller matches on it. The domain
keeps returning `Change` or `Refusal`.

**5. dry-validation checks what comes from outside,** starting with the import. The rules of the domain stay in the domain.
`Data.define` covers what dry-struct and dry-types would.

**6. Events are published after the commit** to listeners written in one file, in the same process. The table of events is the
truth: a listener may fail without undoing or hiding the change, and what it keeps can be rebuilt. None is built yet.

*Amended on 2026-12-25.* The first listener was going to tell the open windows of a project to ask for their page again,
over Action Cable and PostgreSQL. Instead, each window asks on its own every few seconds while it is in view (rule 40 of
the [spec](../SPEC.md)). For one owner that needs no socket that the proxy of each installation has to let through, no
process that publishes, and no recovery of lost messages. What is hard, not interrupting the owner, is the same
in both, so a message could later call the same refresh. It is worth it if waiting those seconds often
delays an Accept or a Reject, or if asking costs too much.

## Left out

Event sourcing, a message broker, repositories for reading, and separate services.

A use case receives what it needs as named arguments, with defaults. dry-container and dry-auto_inject wait for step 5,
when every use case needs the publisher and passing it by hand starts to get in the way. They inject by named argument
too, so the use cases hardly change.

## Order

One pull request each, always with the application working:

| | Step | What it teaches |
|---|---|---|
| 1 | Accept, from the button to the table, in the new shape | Use case, port, adapter, `Success` and `Failure` |
| 2 | The rest of the stories in the same shape, and their rules into `stories/domain` | The same, by reading and asking |
| 3 | The import, which opens phase 2 | A real edge, dry-validation |
| 4 | Where I left off and My work | A module that reads another one |
| 5 | Listeners, when one is needed. The board in two windows is done without them | Events, dry-container |
| 6 | Autosave in smaller pieces | Stimulus: values, targets, outlets |

Planning moves when its code is next touched. By 2026-12-25 there are no listeners, and the board refreshes by asking.

## Consequences

- Two gems, and more files to open when following one change. Step 1 is the test: if Accept is harder to follow than it is
  today, the shape changes before anything else moves.
- For a while both shapes live together: Planning stays in `app/domain`, and `Stories` uses its `Iteration` to know when a
  week closed. That is the one dependency between them, and it is settled when Planning becomes a module.
- `bin/check-domain` also covers ports and use cases. It grows to refuse a module that reaches into another one's domain
  or adapters when the second module arrives.
- A board that refreshes needs its own proofs: a failed request leaves it as it was and says so, and a redraw keeps
  what the owner was writing, carrying or selecting.
- The shape of the code in the [spec](../SPEC.md) and in `AGENTS.md` changes with step 1.
