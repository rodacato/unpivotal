# unpivotal — visual identity

Chosen on 2026-12-12 for the next unpivotal. The screens that show it, and the decisions behind them,
are in the [visual north star](../north-star/README.md). This page holds the mark, the colours, the
voice, and what was learned from Pivotal Tracker.

**The idea.** The state of the work is readable from across the room, inside a frame with no colour
of its own. It is for someone who thinks by looking, not by reading tables.

## The mark

[icon.svg](icon.svg): a lowercase *u* that holds two rows of a list. It has two rows at every size,
one colour, and no effects. It was checked at 16, 32 and 180 px on light and on graphite.

- Beside the name it goes first, with "unpivotal" in lowercase IBM Plex Mono SemiBold.
- On graphite it is white. It never takes a state colour.
- It must not resemble Pivotal Tracker's logo.

## Findings: how Pivotal Tracker looked

Pivotal Tracker closed on 2025-04-30 and its site no longer resolves, so this comes from published
screenshots. How it behaved was checked later against a copy of its help center.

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
| Dark frame with a sidebar that toggles panels | **Keep** | It is how the owner knows the tool. It folds to icons when the list needs the width |
| Coloured type icons | **Keep** the types, **drop** the colour | Colour is reserved for state |
| One project at a time | **Keep**, plus one view of every project | The work is spread over many projects |
| Start, Finish, Deliver buttons | **Keep** the buttons, **change** their colours to one | The word already says which step it is |
| Accept and Reject on the row | **Keep**, Accept in green | It is the one decision only a person makes |
| Add and edit a story inside its panel | **Keep**, plus a full page for the story | The rest of the plan stays in view |
| Iterations, points, velocity | **Keep**, and draw them as the pace bar | They answer "are we late" and "is there room" |
| Logo, name treatment, original icon files | **Never copy** | They belong to someone else; unpivotal borrows the way of working and draws its own |

## Colour roles

The values are the variables at the top of [application.css](../../app/assets/stylesheets/application.css),
which wins if this table differs. "Lowest contrast" is the worst measured case.

| Role | Value | Lowest contrast |
|---|---|---|
| Frame, ordinary buttons, links, the mark | `#24292E` | 13.8 as a link |
| Sidebar, with `#C9CDD1` text | `#30363C` | 7.6 |
| Iteration and group bands | `#4D4D4D` | 8.5 with white |
| In progress | `#F6EFC4` | 5.8 with secondary text |
| Accepted | `#DCEBCC` | 5.4 with secondary text |
| Icebox | `#E2EDF6` | 5.6 with secondary text |
| Problem: late, blocked | `#B0262C` | 6.7 on white |
| Accept button | `#2E6B28` | 6.5 with white |
| Text, secondary text | `#212121`, `#5C5C5C` | 5.4 for secondary |
| Pace bar: accepted, planned | `#8CC46C`, `#B8B8B8` | 4.3 on its band |
| Field edge | `#8A8A8A` | 3.5 on white |

Text needs 4.5:1; icons, bars and field edges need 3:1.

Type is IBM Plex Sans for text and IBM Plex Mono for story numbers, points and the name.

## Voice

The interface speaks casual Mexican Spanish. Status and panel names stay in English, exactly as in
the [specification](../../docs/SPEC.md#words).

- **Direct, not bureaucratic:** "Necesita tu atención", not "Elementos pendientes de revisión".
- **Useful when empty, not decorative:** "Nada listo. Hay 12 ideas en el Icebox por preparar."
- **Honest, not reassuring:** "Datos de hace 14 min", never a current look over old data.

## Sources

- [Pivotal Tracker 101 for developers](https://code.tutsplus.com/pivotal-tracker-101-for-developers--cms-22588t), Tuts+, 2014
- [Tracking a ticket in Pivotal](https://insidegovuk.blog.gov.uk/2013/04/23/tracking-a-ticket-in-pivotal/), Inside GOV.UK, 2013
- PCMag UK's 2019 Pivotal Tracker review, its project screenshot as shown in image search
- [Tracker's help center](https://litetracker.com/help/), 165 articles kept by LiteTracker, a successor.
  Read on 2026-12-12 for behaviour; the successor may have edited them
- Closing date: a search result quoting a former user's write-up, not an official notice

The screenshots are linked, not copied here, because they are not ours to redistribute.
