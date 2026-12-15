# ADR 0006: Story numbers belong to their project

Status: accepted on 2026-12-15, not built yet. It changes the word **Story** and the table `stories` in the
[spec](../SPEC.md).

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
  is a new column, unique per project. The id never leaves through `/mcp`.
- **Counter.** Each project keeps `next_number`, taken under a row lock in the same transaction that creates the story. A
  failure leaves a gap, never a duplicate. Archiving, moving or purging never frees a number.
- **Moving (rule 10).** The story takes the next number of its new project. Its old number stays reserved as an alias,
  `(project_id, number, story_id)`, which search and links resolve, and the move event keeps both.
- **Search (rule 30).** A number finds every match within the scope searched, each with its project. Scope is applied before
  anything is listed, so outside a token's scope an alias or a number answers exactly as one that does not exist.
- **Existing stories.** They are numbered once, by creation date and then id, before the real import (story #6). The
  migration can run twice with the same result and keeps each old id as an alias. `#N` already written in notes is reviewed
  with the owner; events are not touched.
- **Addresses** stay `/historias/:id` for now. Changing them gives no daily benefit yet and brings redirects that must
  respect scope.

## Consequences

- The [panel](../EXPERTS.md) backed it three to one. `elena` approved numbers per project but asked to keep the addresses and to
  leave aliases until moving between projects exists: "El lunes quiero encontrar la historia correcta, abrir mis enlaces y
  copiar el resumen sin ambigüedades." Addresses were left as she asked; aliases were not, because moving is already part
  of V1.
- The address and the visible number differ until the addresses change.
- Numbers per project do not isolate a token by themselves: `/mcp` still shows ids of events, notes and blockers. That is
  separate work, and N7 is not promised beyond what its check covers.
- `#12` quoted outside the app (a commit, a message) needs its project to be unambiguous.

## Look again if

A `#N` in a note or a copied summary opens a story other than the one meant, a number repeats or comes back in one project,
or a limited token gets anything but "does not exist" for a story outside its scope. Going back restores the old mapping from
the aliases and shows the id again; since the addresses did not change, no link breaks.
