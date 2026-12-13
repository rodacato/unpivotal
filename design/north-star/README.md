# unpivotal visual north star

The owner picked this direction on 2026-12-12 from three layouts, three brand colours and three
icons. It is for the next unpivotal, a personal tracker with its own data. The Rust prototype in this
repo does not follow it. Every new screen must look like it belongs with these twenty. All data in them
is invented.

| Flow | Moment | Reference |
|---|---|---|
| Start the day | Every space at once: what needs me, and how each project is going | [image](my-work.png), [markup](my-work.html) |
|  | Read a delivered story before deciding | [image](story-delivered.png), [markup](story-delivered.html) |
|  | Reject it and say what is missing | [image](story-reject.png), [markup](story-reject.html) |
|  | Accept it, see what that unblocked, and undo | [image](my-work-accepted.png), [markup](my-work-accepted.html) |
| Plan the week | One project: what is moving, what is next, whether it is late and why | [image](project.png), [markup](project.html) |
|  | Estimate an idea with one click | [image](project-estimate.png), [markup](project-estimate.html) |
|  | Move it into the Backlog and see what moved | [image](project-reorder.png), [markup](project-reorder.html) |
|  | Change several stories at once | [image](project-select.png), [markup](project-select.html) |
| See the direction | Each epic: how far along it is and when it would end | [image](epics.png), [markup](epics.html) |
|  | What was accepted, week by week | [image](project-done.png), [markup](project-done.html) |
|  | Several projects side by side | [image](side-by-side.png), [markup](side-by-side.html) |
| Resume | Everything about one story, with its dated notes and history | [image](story.png), [markup](story.html) |
|  | Finish with a task still open | [image](story-finish-pending.png), [markup](story-finish-pending.html) |
| Summary | What was done on one day, in one space | [image](summary-day.png), [markup](summary-day.html) |
|  | What was done in an earlier week, in every space | [image](summary-week.png), [markup](summary-week.html) |
| Capture and find | One line from any screen, with its destination in view | [image](capture.png), [markup](capture.html) |
|  | Search, or open a label | [image](search.png), [markup](search.html) |
|  | Every keyboard shortcut | [image](shortcuts.png), [markup](shortcuts.html) |
| When something is not normal | A new project | [image](project-empty.png), [markup](project-empty.html) |
|  | A save that failed, with the text kept | [image](story-save-error.png), [markup](story-save-error.html) |

## Visual decisions

- **One colour, one meaning.** Yellow is in progress, green is accepted, light blue is the Icebox,
  red is a problem. No other element borrows them.
- **The frame is graphite.** Top bar, panel headers and ordinary buttons share it, so colour only
  appears when it says something.
- **The pace bar is the signature.** One segment per point, grouped by story and coloured by state,
  on every iteration. An empty segment means there is room.
- **The list is the plan.** Rows are compact and in order; iterations cut the list where the velocity
  says. Estimated deliveries sit in the list and turn red when they will be late.
- **One next action per row.** Start, Finish and Deliver look the same. Accept is green because it is
  the owner's decision. Reject has an outline.
- **Panels are flat:** no shadows, no rounded cards, no boxes inside boxes.
- **State is never colour alone.** The row also says it in words.
- **An open story is white under its coloured row,** so writing never happens on a tint.

## Behaviour decisions

- **The title opens the story, the arrow expands it in place.** The same on every list. A project name
  always links to its project.
- **The top bar holds places, the strip holds tools.** My work and the spaces never move;
  the strip changes with the screen.
- **A forecast says it is a forecast.** "Llegaría el 27 dic" goes with its cause beside the label.
- **Points say both numbers:** accepted, and planned out of the velocity.
- **Every text field shows whether it saved,** and a failed save keeps the text.
- **Accept and moves can be undone. Reject asks for a reason,** which stays in the history.
- **Notes are dated and never overwritten.** The latest one says where the owner left off.
- **An estimate is one click on the list.**
- **A new idea shows where it will be stored** before it is saved.
- **The summary is read, not written.** It lives in My work, comes from the history, and can be copied.

## Directions set aside

| Direction | What it tested | Why it lost | What would bring it back |
|---|---|---|---|
| Time first | One list drawn against the calendar | The owner did not like it | Dates becoming harder to read than the list |
| Resume first | The last story open as the main view | The owner did not like it; "where I left off" became a link | Losing the thread between sessions anyway |
| Teal brand colour | A colour of its own in the frame | Accept was hard to tell from the other buttons | A frame that no longer holds buttons |
| Plum brand colour | The same, warmer | Too close to the red of problems | Nothing foreseen |

## Open

Phone and narrow layouts, long titles, many stories, loading, project settings and a dark version of the
rows. None of them is decided by these images.
