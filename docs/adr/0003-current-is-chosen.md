# ADR 0003: Current is chosen, not calculated

Status: accepted on 2026-12-13. It changes rules 5, 7, 14 to 16 and 29 of the [spec](../SPEC.md).

## Context

Current used to be calculated, as in Pivotal Tracker: what was in progress, and then as much of the Backlog as the velocity
allowed. In real use every project had room in its week and most ideas were bugs, which carry no points. So every story
dropped on the Backlog jumped to Current, one dragged from Current to the Backlog came straight back, and the Backlog was
always empty. Work in progress could not be dragged at all. To the owner, dragging looked broken.

## Decision

**A story stays in the panel and the place where the owner drops it.** Current is a third stored list, beside the Icebox and
the Backlog, and means "what I decided to do this week".

- Nothing enters Current by itself. **Traer lo que cabe** brings the top of the Backlog, up to the last story with points
  that fits in the room left. It is a button, and each story it brings can be dragged back.
- The Backlog starts next week and the velocity still cuts it into weeks. Points of Current above the velocity push it later.
- Start takes a story to Current. Work in progress can be reordered there, or sent back, which leaves it Unstarted. One undo
  returns both its place and its state.
- On Monday what was not accepted stays in Current.

## Consequences

- The [panel](../EXPERTS.md) was split, three to one. `nadia` kept the automatic plan with a clear notice: "Rechazo A y C
  porque rompen el orden único: A deja trabajo viejo en Current que ya no cuenta en la velocidad". The owner chose because
  Current is, to them, what they decided and not what fits.
- The points of unfinished work in Current do count in the forecast, so an overloaded week delays the dates in sight.
- Current can be empty on a Monday because nobody filled it. The room in its bar and the button are the reminder.
- The migration put in Current what the old calculation showed there, so nothing moved that day.

## Look again if

After two Mondays of use, the owner only presses **Traer lo que cabe** and changes nothing: then the automatic plan was
right. Going back puts the unstarted stories of Current at the start of the Backlog, in order. The history keeps events that
name Current, and the code must still read them.
