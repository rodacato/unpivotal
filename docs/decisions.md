# Decisions

Calls the owner made after consulting the [panel](EXPERTS.md), too small for an ADR. Newest first.

## 2026-12-25 — The board of a project asks for its changes, before the trial

- **Decided:** the board asks every 30 seconds while its window is in view and on coming back to it, and waits while
  the owner is in the middle of something. The time is a setting of the account (15, 30, 60 seconds or off), and the
  board says something only when a change waits or it could not ask. It is built before the two-week trial, because the
  owner was already tired of reloading; if it is not ready by December 29, the trial starts without it.
- **Rejected:** Action Cable with PostgreSQL, which ADR 0002 had planned and now amends. Refreshing only on coming back,
  because a board in view beside the editor would not move. Five and ten minutes, because coming back already refreshes.
- **Dissent:** the panel preferred 3 of 5 to start the trial first. leo: "No escribiría polling para luego tirarlo."
  ines: "Un polling que falla en silencio me deja un tablero viejo que parece al día."
- **Revisit if:** waiting those seconds often delays an Accept or a Reject (Action Cable), or a text is lost or a row
  moves under the hand (turn it off).
- Council: leo (claude), elena (codex), ruth (agy), ines (claude), dhh (codex), debate.

## 2026-12-25 — The project menu folds the spaces that are not in view

- **Decided:** the menu opens the space of the project in view, or the one chosen in My work, and each other space is one
  line with its total in progress. With all of them chosen, all are open. "Nuevo proyecto" names its space, and Cmd+K
  searches everything. The owner asked for it to be "congruente, simple, facil de entender", and said that more projects
  and more spaces are coming.
- **Rejected:** the whole list with clearer headings only, which the panel preferred 3 of 4 with the number of projects
  of that day, before the owner said that it would grow. A mode for each space, as in Slack, because it has to be
  remembered and hides the view of all the work. References from a space to projects of another, which all four refused.
- **Dissent, which won:** dhh: "B, with no stored state: the current space is open, each other one is a single native
  `<details>` line, and in 'Todos' all are open, as today. Say 'New project in Personal', fix the headings, and let Cmd+K
  search everything. References: R0, a wall with links through it is not a wall."
- **Revisit if:** more than about one in five openings of the menu end in a project of another space (open them all), or
  the owner often shares the screen and Cmd+K finding everything gets in the way (a mode). References only with three or
  more real cases that Cmd+K did not solve.
- Council: mara (claude), elena (codex), nadia (agy), dhh (claude), full.

## 2026-12-22 — From LiteTracker, only the link to the pull request before the trial

- **Decided:** after a walk through LiteTracker, the link to the pull request of a story (#76) is built before the
  two-week trial (#32), one per story, kept and shown but never read by the app. The owner chose "Hacer la #76 antes"
  and "Uno solo".
- **Later, after #32:** cloning a story, a compact density of the board, reviews by type (extending the review note, not
  a second model) and description templates.
- **Rejected:** integrations (GitHub commits, Sentry, Slack), Analytics, settings that make each project plan
  differently (iteration length, point scale, priority field, auto-planning) and followers or mentions. They break the
  spec's one outbound request, the decision of 2026-12-21, or the one ordered list.
- **Dissent:** mara (UX): "Antes de #32 solo dos cosas, y ambas quitan texto de la fila en lugar de agregar controles:
  (2) el campo CODE (link a PR/rama) como un chip de una sola línea, y (4) clonar historia como acción de teclado, sin
  botón por fila."
- **Revisit if:** the trial shows stories retyped almost alike (cloning), more than 150 visible stories with cramped rows
  (density), or a link that is almost never filled (take it out of the story).
- Council: nadia (claude), elena (claude), mara (claude), full.

## 2026-12-21 — Current is ordered by state, as in Tracker

- **Decided:** in Current the state comes first (Accepted, Delivered, Finished, Started, Unstarted) and the owner's order
  holds within each state. The owner said: "esa regla es cuando se hace drag and drop pero el status de la tarea
  deberia tener prioridad en el ordenamiento como las dos apps que te menciono pivotal y lite tracker".
- **Rejected:** sorting only on screen, which would let Subir and Bajar swap a story with a neighbour that is not shown
  beside it. The stored order is grouped instead, and a migration groups the Current of every project once.
- **Revisit if:** a story has to stay above others of a more advanced state.

## 2026-12-21 — A Cycle and Review page of its own, built now

- **Decided:** a page of its own for cycle times and review, over one project, one space or all, as phase 6.
  Tables and CSS bars, no chart library. The owner said: "prefiero su propia pagina de cycle y review porque mi trabjo es en general de
  todos los proyectos que lo hace mas dificil de entender y revisar a detalle a diferencia de su propia pagina".
  The panel advised waiting for the two-week trial (#32); the owner put #109–#111 in Current the same day: "si voy
  a trabajar, de las que listas aparte de las que ya tenemos quiero meter la 108 a 111".
- **Rejected:** a copy of LiteTracker's Analytics section with seven tabs (cumulative flow, burnups, story activity and
  agents ranked against a team are noise for one person). Adding the numbers to My work and Epics instead, which the
  panel preferred 3 of 5, because the owner's work spans every project and is hard to read in detail there.
- **Dissent:** elena (product): "No abriría Analytics en V1. Después del ensayo #32, empezaría por enriquecer Epics y
  My work si la revisión resulta un problema recurrente." oskar (open source) agreed.
- **Revisit if:** the trial shows that Done and the summary are enough, or phase 2 is late; then build nothing. Per-agent
  numbers that start to read as a ranking also call for a second look.
- Also decided: a mission and a vision of one sentence each at the top of "What it is" in the spec, with no file of
  their own.
- Council: nadia (claude), elena (codex), mara (agy), tomas (claude), oskar (codex), full.

## 2026-12-15 — Keep whole weeks off; no single days off

- **Decided:** keep weeks off as built in story #12. The owner said: "sí, déjala así y acepta la #12".
- **Rejected:** single days off, which would need fractional velocity and dates for a case that putting fewer stories
  in Current already covers. Deleting the feature, the owner's first leaning, which would let a vacation week pull the
  velocity down for three weeks.
- **Dissent:** none; the panel agreed 4 of 4.
- **Revisit if:** no week off has been marked by 2027-01-16. Then delete it in one cleanup change.
- Council: nadia (codex), dhh (agy), elena (claude), mara (claude), full.
