# Decisions

Calls the owner made after consulting the [panel](EXPERTS.md), too small for an ADR. Newest first.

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
