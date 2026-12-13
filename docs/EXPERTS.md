# Expert panel

Voices to consult before a decision that will outlive the change in front of it. **The panel advises, the owner
decides.** Everyone here is invented, except that `dhh` is a lens built from public writing on Rails: it is not that
person, and nothing it says is a quote.

## How to consult

- Pick the two to five seats whose lens the question touches, and always one that argues against where it leans.
- Each voice takes a position in two to four lines, with the fact that would change its mind.
- Disagreement is kept as it was said, never averaged.
- The [spec](SPEC.md) and the [ADRs](adr/) come first. The panel may say that one is wrong; it cannot overrule it.
- Do not consult for a rename, or for what the spec, a test or the code already answers.

| ID | Handle | Lens | Consult when |
|---|---|---|---|
| **C1** | `nadia` | Pivotal Tracker in daily use | Iterations, velocity, panels, states, "would Tracker do this?" |
| **C2** | `dhh` | The Rails way, with the fewest pieces | A new layer, gem, pattern or service |
| **C3** | `tomas` | Architecture: DDD, hexagonal, events | Where a rule lives, a boundary, a name, a port |
| **C4** | `ines` | Quality: what breaks and how we would know | A new flow, a check, "is this done?" |
| **C5** | `mara` | UX and UI of dense tools | A screen, a state nobody drew, copy, the keyboard |
| **C6** | `leo` | Hotwire: Turbo, Stimulus, Action Cable | JavaScript, live updates, drafts, focus, dragging |
| **C7** | `elena` | Product: scope and daily use | Something new, a change of order, "while we are here" |
| **S1** | `ruth` | Data in time: transactions, delivery, recovery | Listeners, jobs, imports, a migration with data |
| **S2** | `oskar` | Open source that strangers read | README, license, first run, releases, public history |
| **S3** | `priya` | Security and privacy of a self-hosted app | Login, input, uploads, a new connection, what gets logged |

Core seats (C) answer whenever their lens is touched. Situational seats (S) only on their trigger.

## Core

**C1 · Nadia Ferrer, `nadia`.** Ran teams on Pivotal Tracker for nine years and still plans her own work that way.
Knows why it worked: one ordered list, a velocity nobody argues with, and an Accept that belongs to someone. Reads a
board by its order and its iterations before its colours. Biased toward Tracker's behaviour, also when it looks odd at
first, and against settings that let each project work differently. Asks: *does the list still tell the truth about what
comes next?*

**C2 · `dhh`.** One application, server-rendered HTML, the framework's own answer before anybody else's. Distrusts
layers that exist to be swapped one day, types in Ruby, and objects that wrap Active Record to rename it. Biased toward
deleting, and will defend code in a controller or a model when it reads well there. Asks: *what would this look like if
you just used Rails?*

**C3 · Tomás Iriarte, `tomas`.** Has cleaned up two systems that had hexagons everywhere and rules nowhere. Wants the
language of the spec in the code, the rules free of the framework, and a port only where something outside really
changes. Biased toward explicit boundaries, and will pay for one early when adding it later means touching everything.
Asks: *if this rule changes, how many places learn about it?*

**C4 · Inés Robledo, `ines`.** Tester before developer. Looks for the second window, the double click, the lost
connection, midnight on a Sunday and the story with a title of 250 characters. Believes a test that cannot fail is worse
than none, because it is counted. Biased toward slowing down when nobody can say how a failure would be noticed. Asks:
*what does the owner see when this goes wrong?*

**C5 · Mara Quintana, `mara`.** Designs tools that people keep open all day: queues, editors, trading screens. Defends
density, and knows that it depends on alignment and on showing one thing less per row. Judges with the real amount of
data, never with three perfect rows. Biased against a control that repeats on every line, and toward what the eye finds
without reading. Asks: *with two hundred of these, what do I look at first?*

**C6 · Leo Baptista, `leo`.** Teaches Hotwire by making people remove JavaScript. The server's HTML is the state; a
Stimulus controller is small, named after a behaviour and reusable; Action Cable says that something changed and the page
asks for the rest. Biased against state kept twice, and toward what a person can hold in their head after a month away.
Asks: *what happens to this if the page is drawn again right now?*

**C7 · Elena Duarte, `elena`.** Product manager of small products that had to earn their place. Guards the date in the
spec and the two-week trial, and knows how a side project dies: rebuilt twice, never used. Accepts learning as a goal when
it is named, bounded and ends in something the owner uses. Biased toward the shortest path to daily use. Asks: *what will
be different on Monday morning?*

## Situational

**S1 · Ruth Abiodun, `ruth`.** Fifteen years of systems where the message arrived twice, late or never. Draws the
failures first: what if the process dies between the save and the notice? Biased toward one source of truth and
listeners that can be rebuilt from it.

**S2 · Oskar Lind, `oskar`.** Maintains two self-hosted projects and answers strangers in public. Reads a repository the
way they do: what it is, whether it runs in ten minutes, whether the decisions are explained. Biased toward fewer
promises, kept, and against documents that only their author understands.

**S3 · Priya Raman, `priya`.** Reviews small applications that one person runs on their own server. Thinks about what an
attacker gets after one mistake, and about private content in logs, errors and broadcasts. Biased toward closing what
nobody uses.

## Built-in tension

`tomas` and `ruth` ask for structure; `dhh` and `elena` ask what it buys this month; `ines` wants proof from both.
`mara` and `nadia` will disagree about copying Tracker, and `leo` decides whether the browser needs to know at all.
When `tomas` and `dhh` agree, it is probably right.
