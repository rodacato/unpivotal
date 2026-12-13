# unpivotal visual north star

The owner picked this direction on 2026-12-12 from three layouts, three brand colours and three
icons. It is for the next unpivotal, a personal tracker with its own data. The Rust prototype in this
repo does not follow it. Every new screen must look like it belongs with these four. All data in them
is invented.

| Screen | Job | Reference |
|---|---|---|
| Project | Plan one project: what is moving, what is next, whether it is late | [image](project.png), [markup](project.html) |
| My work | Every space at once: what needs me, and how each project is going | [image](my-work.png), [markup](my-work.html) |
| Story | Everything about one story, with its history | [image](story.png), [markup](story.html) |
| Standup | Yesterday, today and blockers for one space, ready to copy | [image](standup.png), [markup](standup.html) |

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

## Directions set aside

| Direction | What it tested | Why it lost | What would bring it back |
|---|---|---|---|
| Time first | One list drawn against the calendar | The owner did not like it | Dates becoming harder to read than the list |
| Resume first | The last story open as the main view | The owner did not like it; "where I left off" became a link | Losing the thread between sessions anyway |
| Teal brand colour | A colour of its own in the frame | Accept was hard to tell from the other buttons | A frame that no longer holds buttons |
| Plum brand colour | The same, warmer | Too close to the red of problems | Nothing foreseen |

## Open

Phone and narrow layouts, dragging, keyboard use, long titles, many stories, empty and error states,
and a dark version of the rows. None of them is decided by these images.
