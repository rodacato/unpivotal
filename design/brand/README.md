# unpivotal — visual identity

How unpivotal looks, and what it takes from Pivotal Tracker. Status: **provisional**, in daily trial
until 2026-12-26 (see [docs/BRIEF.md](../../docs/BRIEF.md)). There is no logo, and none is planned
while the only user is its owner.

**The idea.** The state of the work is readable from across the room: each row is coloured by its
status, inside a dark frame that stays out of the way. It is for someone who thinks by looking, not
by reading tables.

## Highlights

1. **Row colour is the status.** This is what made Pivotal scannable, and the first thing to keep.
2. **Panels, not a kanban.** Lists side by side, each with its own scroll, opened and closed from the
   sidebar. Order inside a list is priority.
3. **One next action per row.** The button says what the person can do now, not what state it is in.
4. **Dense rows.** Icon, title, one line of detail. Everything else is one click away.
5. **Calm by default.** Only what is moving or next is open. Icebox, Done and dependency PRs show a
   number until asked for.

## Findings: how Pivotal Tracker looked

Pivotal Tracker closed on 2025-04-30 and its site no longer resolves, so this comes from published
screenshots, not from the product or its documentation.

| Part | What the screenshots show | Seen in |
|---|---|---|
| Frame | Blue bar with the project name; near-black sidebar and panel headers | 2014, 2019 |
| Sidebar | Add Story, My Work, Current/Backlog, Icebox, Done, Epics; each opens a panel | 2014, 2019 |
| Panels | Current, Backlog and Icebox from left to right; each can be closed. By 2019 Current and Backlog were one panel | 2014, 2019 |
| Row colour | Pale yellow in progress, pale green accepted, light grey not started, pale blue in the Icebox | 2013, 2014, 2019 |
| Row content | Expand arrow, type icon, estimate, comment mark, title, labels in green and purple, owner initials, button, checkbox | 2014, 2019 |
| Type icons | Gold star for a feature, red bug, grey gear for a chore, flag for a release | 2014 |
| Buttons | Start grey, Finish navy, Deliver orange, Accept green, Reject red | 2014, 2019 |
| Iterations | Slate bands between rows with the number, the date and the points | 2014, 2019 |

Not confirmed: exact colour values (read by eye from compressed images), the typeface, hover and
keyboard behaviour, and anything about the last versions before the shutdown.

## What unpivotal does with it

| Pivotal | unpivotal | Why |
|---|---|---|
| Row colour by state | **Keep** | It carries most of the recognition |
| Dark frame, panels toggled from the sidebar | **Keep** | It is how the screen gets calmer without losing anything |
| Type icons | **Keep**, plus epic and decision | The boards hold both, and a decision is work for a person |
| One project at a time | **Change**: a view of all projects comes first | The work is spread over many projects |
| Start, Finish, Deliver buttons | **Change**: only the decision has a button, and it opens the PR | Those states come from GitHub; a button would lie |
| Accept and Reject on the row | **Later** | The page is read-only; accepting needs a person (`GATES.md` → N3) |
| Expand a row in place | **Later** | Worth it once the notes ask for it |
| Iterations, points, velocity | **Leave out** | On the brief's Not now list |
| Logo, name treatment, original icon files | **Never copy** | They belong to someone else; unpivotal borrows the way of working and draws its own |

## Colour roles

These values are the source until the page moves into the repo; from then on the stylesheet is the
source and this table links to it. Lowest contrast is the worst case among the backgrounds the
colour is used on.

| Role | Value | Lowest contrast |
|---|---|---|
| Top bar, selected project | `#23628c` | 6.6 with white |
| Sidebar | `#2f353b` | 7.2 with its links `#9ccbee` |
| Panel header | `#22262a` | 7.1 with its count `#a9b3bb` |
| Row: Started, Finished, Delivered | `#f5f2cf` | 13.1 with text |
| Row: Done | `#dcebc9` | 11.9 with text |
| Row: Ready | `#f2f3f4` | 13.4 with text |
| Row: Icebox | `#e2eef8` | 12.6 with text |
| Text, secondary text | `#23282c`, `#58626a` | 11.9, 5.0 |
| Area label | `#2c6338` | 5.7 |
| Action: decide | `#4b7a0b` | 5.1 with white |
| Action: CI failed | `#a3203a` | 7.4 with white |
| Action: needs care | `#8a4b00` | 6.8 with white |

Colour never speaks alone: a row in progress also says its status, and every icon has a name for
screen readers. Text needs 4.5:1 and icons 3:1.

Type is the system sans at 14px. Its job is density, not personality.

## Voice

The interface speaks casual Mexican Spanish. Status and panel names stay in English, exactly as in
the [glossary](../../docs/GLOSSARY.md).

- **Direct, not bureaucratic:** "Necesita tu atención", not "Elementos pendientes de revisión".
- **Useful when empty, not decorative:** "Nada listo. Hay 12 ideas en el Icebox por preparar."
- **Honest, not reassuring:** "Datos de hace 14 min", never a current look over old data.

## Open

- Finished and Delivered share one row colour. Does Delivered, the one waiting for a person, deserve
  its own?
- Does the page need a dark version of the rows, or is the dark frame enough?

## Sources

- [Pivotal Tracker 101 for developers](https://code.tutsplus.com/pivotal-tracker-101-for-developers--cms-22588t), Tuts+, 2014
- [Tracking a ticket in Pivotal](https://insidegovuk.blog.gov.uk/2013/04/23/tracking-a-ticket-in-pivotal/), Inside GOV.UK, 2013
- PCMag UK's 2019 Pivotal Tracker review, its project screenshot as shown in image search
- Closing date: a search result quoting a former user's write-up, not an official notice

The screenshots are linked, not copied here, because they are not ours to redistribute.
