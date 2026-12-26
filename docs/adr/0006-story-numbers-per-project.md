# ADR 0006: Story numbers belong to their project

Status: accepted on 2026-12-15; numbers built the same day, aliases with moving between projects on 2026-12-16. It changes the word **Story**, rules 10, 30 and 37, the tables
and the privacy of addresses in the [spec](../SPEC.md), and the line of [ADR 0005](0005-agents.md) that says the number of a
story of another project opens nothing.

## Context

A story's number was its id: unique across the app and never reused, as in Pivotal Tracker. With tokens limited to one
space or one project (N7), that number leaks. A token of one project sees its numbers jump (#1, then #4) and learns that
other projects are moving, even if it never sees what. The owner also prefers numbers that start at 1 in each project.

## Decision

**A story has a number that is unique within its project and never reused there.** Its id stays as it is, inside the app.

- **Look.** Inside a project a story is `#12`. Where projects mix (My work, search, the summary and its copy), the project
  goes in a narrow, aligned column of its own and the number in tabular figures, not "unpivotal #12" on every row. Two
  visible projects with the same name show their space too.
- **Id and number.** `stories.id` does not change and events keep `story_id`, so history is not rewritten (N3). The number
  is a new column, unique per project. The id stops leaving through `/mcp`: today it does in the lessons of `context` and
  in the answers of `unblock` and `undo`, which change to the number.
- **Counter.** Each project keeps `next_number`, taken under a row lock in the same transaction that creates the story. A
  failure leaves a gap, never a duplicate. Archiving, moving or purging never frees a number. A purge deletes the aliases
  of what it removes; the gap that it leaves in the counter is the only trace, and it says nothing of what was there.
- **Moving (rule 10).** The story takes the next number of its new project. Its old number stays reserved as an alias,
  `(project_id, number, story_id)`, which search and links resolve, and the move event keeps both. A move locks both
  projects in the order of their ids. Undoing it (rule 5) gives the story back its old number and deletes that alias; the
  number it took in the other project becomes an alias in turn, so a link copied meanwhile still reaches it.
- **References.** "After #142" in a move, and any number an agent sends, is read in the project named, never through an
  alias.
- **Search (rule 30).** A number finds every match within the scope searched, each with its project. Scope is applied before
  anything is listed, so outside a token's scope an alias or a number answers exactly as one that does not exist.
- **The project's id** may leave through `/mcp`, inside the address of a story that `my_work` gives. The owner accepted it on
  2026-12-24. The id of the story still does not. On 2026-12-25 the owner asked for the same address in the answer of every
  tool that reads or changes one story. It is only of a project that the token reaches.
- **Existing stories** keep their id as their number. The owner chose this on 2026-12-15 over numbering them again by
  creation date: every `#N` already written in a note still points to its story. Every project that existed then counts
  on from the last id ever given, not from its own largest story, because a purged story left no trace of its project and
  its number must not come back. The cost is a gap in each project once. Events are not touched.
- **Aliases arrive with moving.** Moving between projects (rule 10) was not built when the numbers were, so nothing had an
  old number yet. `story_aliases` and what this record says of moves come with rule 10.
- **Addresses** of a story's page are `/projects/:project_id/stories/:number` since December 2026, so the address and the
  number shown agree. They first stayed `/stories/:id`, which still opens the page with a redirect, as does a number the
  story left in a project it moved from. No redirect is permanent: an undo moves the story back, and a browser would
  keep the old way. Everything else the page sends, as its changes, still names the id.
  A number that no story of the project has, nor left, answers 404, as an id that does not exist.

## Consequences

- The [panel](../EXPERTS.md) backed it three to one. `elena` approved numbers per project but asked to keep the addresses and to
  leave aliases until moving between projects exists: "El lunes quiero encontrar la historia correcta, abrir mis enlaces y
  copiar el resumen sin ambigüedades." Addresses were left as she asked; aliases were not, because moving is already part
  of V1.
- Numbers per project do not isolate a token by themselves: `/mcp` still shows ids of events, notes and blockers. That is
  separate work, and N7 is not promised beyond what its check covers.
- A number no longer protects an agent that names the wrong project. With global numbers, a number of another project
  opened nothing; now `#12` exists in almost every project, so an agent that reads "#12" meant for another one acts on the
  `#12` of its own. The project it names, and the title that each answer returns, are the only checks.
- `#12` quoted outside the app (a commit, a message) needs its project to be unambiguous.

## Look again if

A `#N` in a note or a copied summary opens a story other than the one meant, a number repeats or comes back in one project,
or a limited token gets anything but "does not exist" for a story outside its scope. Going back shows the id again and drops
the number; stories created since then show a different number, and addresses go back to the id, which every saved link by number
would then have to reach through a redirect.
