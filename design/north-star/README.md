# unpivotal visual north star

The owner picked this direction on 2026-12-12 from three layouts, three brand colours and three
icons. It is for the next unpivotal, a personal tracker with its own data. Every new screen must look like it belongs with these twenty-seven. All data in them
is invented.

The structure follows Pivotal Tracker: a project switcher and search in the top bar, a sidebar that
opens panels, and stories added and edited inside their panel. The look and the texts are our own.

| Flow | Moment | Reference |
|---|---|---|
| The project | Current, Backlog and Icebox: what is moving, what is next, whether it is late and why | [image](project.png), [markup](project.html) |
|  | Change project, grouped by space | [image](project-switcher.png), [markup](project-switcher.html) |
|  | Add a story inside a panel | [image](project-add.png), [markup](project-add.html) |
|  | Estimate an idea with one click | [image](project-estimate.png), [markup](project-estimate.html) |
|  | Send it to the Backlog and see what moved | [image](project-reorder.png), [markup](project-reorder.html) |
|  | The rows: type, points, labels and epic, action and box at the end | [image](project-rows.png), [markup](project-rows.html) |
| The story | Open and edit it inside the panel | [image](story-panel.png), [markup](story-panel.html) |
|  | Open, by boxes and sections, as LiteTracker does | [image](story-open.png), [markup](story-open.html) |
|  | The same story with more room | [image](story.png), [markup](story.html) |
|  | Finish with a task still open | [image](story-finish-pending.png), [markup](story-finish-pending.html) |
|  | Read a delivered story before deciding | [image](story-delivered.png), [markup](story-delivered.html) |
|  | Reject it and say what is missing | [image](story-reject.png), [markup](story-reject.html) |
|  | See in the list that it came back | [image](story-rejected.png), [markup](story-rejected.html) |
| More panels | An epic, how far along it is, and its stories | [image](epics.png), [markup](epics.html) |
|  | A search or a label opens a panel | [image](search.png), [markup](search.html) |
|  | What was accepted, week by week | [image](project-done.png), [markup](project-done.html) |
|  | Change several stories at once | [image](project-select.png), [markup](project-select.html) |
|  | The sidebar folded to icons | [image](sidebar-folded.png), [markup](sidebar-folded.html) |
| My work | What needs me, and how each project is going | [image](my-work.png), [markup](my-work.html) |
|  | Accept, see what that unblocked, and undo | [image](my-work-accepted.png), [markup](my-work-accepted.html) |
|  | Several projects side by side | [image](side-by-side.png), [markup](side-by-side.html) |
|  | What was done on one day, in one space | [image](summary-day.png), [markup](summary-day.html) |
|  | What was done in an earlier week, in every space | [image](summary-week.png), [markup](summary-week.html) |
| Anywhere, and when something is not normal | One line from any screen, with its destination in view | [image](capture.png), [markup](capture.html) |
|  | Every keyboard shortcut | [image](shortcuts.png), [markup](shortcuts.html) |
|  | A new project | [image](project-empty.png), [markup](project-empty.html) |
|  | A save that failed, with the text kept | [image](story-save-error.png), [markup](story-save-error.html) |

## Visual decisions

- **One colour, one meaning.** Yellow is in progress, green is accepted, light blue is the Icebox,
  red is a problem, purple is the epic of a story. No other element borrows them. Pivotal Tracker also had green labels;
  here they stay grey, because green is accepted. The purple is only the words and the icon of the chip in a row: the
  Epics panel, the form and the sidebar already say that they are about epics.
- **The frame is graphite.** Top bar, sidebar, panel headers and ordinary buttons share it, so colour only
  appears when it says something.
- **A project has a mark, and its color stays inside it.** The square of a project (its logo, or its letters on a color) is the
  only place where a color does not mean a state. Its eight colors are dark and are none of those above, and nothing around it
  takes them. It is drawn at 16, 24
  or 64 px, always square. A logo goes on white, so it is also read on the dark bar. The images have none of this.
- **The pace bar is the signature.** On every iteration, one continuous bar coloured by state: accepted, in progress,
  planned, each as long as its points, and an outline for the room left. The images draw one segment per point; the bar
  is continuous now because a week of 139 points accepted with agents turned the segments into a barcode. An epic's bar is
  continuous too, with the same states and no room.
- **The list is the plan.** Rows are compact and in order; iterations cut the list where the velocity
  says. Estimated deliveries sit in the list and turn red when they will be late.
- **One next action per row.** Start, Finish and Deliver look the same. Accept is green because it is
  the owner's decision. Reject has an outline.
- **Panels are flat:** no shadows, no rounded cards, no boxes inside boxes.
- **State is never colour alone.** The row also says it in words, on a second line with its blocker,
  its labels or why it was rejected.
- **An open story is white under its coloured row,** so writing never happens on a tint.

## Behaviour decisions

- **A story opens in its panel with a click on its row.** The open story keeps a link to
  its full page, and both can edit everything. A project name always links to its project.
- **The top bar changes place, the sidebar changes what is open.** In a project the sidebar toggles
  panels; in My work it picks the view and the space. A bar on the left marks what is open.
- **A panel opens and closes alone.** What the sidebar marks is what the board shows; without room, the board scrolls to
  the one just opened, a search included. Until Dec 2026 it took the place of the last one, which came back on closing
  any other: the owner unmarked one panel and saw another appear.
- **Only the title is needed to save an idea.** Enter saves and leaves another ready.
- **A forecast says it is a forecast.** "Llegaría el 27 dic" goes with its cause beside the label.
- **Points say both numbers:** accepted, and planned out of the velocity. Current says accepted, open and how many
  more fit, never what passes the velocity.
- **Every text field shows whether it saved,** and a failed save keeps the text.
- **Accept and moves can be undone. Reject asks for a reason,** which stays in the history.
- **Notes are dated and never overwritten.** The latest one says where the owner left off.
- **An estimate is one click on the list.**
- **A new idea shows where it will be stored** before it is saved.
- **A click is answered at once, and almost nothing moves.** The row of the story that will change darkens until the board is
  drawn again, with everything in its place. Only two things are animated: what an open story shows appears in 120 ms, by
  its opacity alone, and the outline of a story that changed place fades. Nothing else is, neither closing, dragging,
  the keyboard, Accept nor a refresh, and nothing at all for whoever asked their system for less motion (the panel's vote
  of 26 Dec). If it still feels slow, the wait is what to shorten.
- **The summary is read, not written.** It lives in My work, comes from the history, and can be copied.

## Intended differences in the app

What is built differs from the images on purpose in this:

- A panel, a field or a button appears in the phase that makes it work. Until then it is absent, not disabled.
- **Ajustes del proyecto** is a gear at the foot of the sidebar of a project, and only there. On every page a person at the
  far right of the top bar opens a menu with **Ajustes de la cuenta** and **Cerrar sesión**, and nothing else, so one icon
  in one place never opens two different pages. The gear was beside the switcher for a day, and the owner took it back
  down. The images placed neither.
- A place and a switch do not look alike. A bar on a tint marks where the owner is (a view of **Mi trabajo**, a space). A
  panel in view is white with a bar and no tint, as in Tracker, and keeps a check at its right, which says it is a switch;
  folded, the bar alone. In the images both have the same bar, and the owner took one for the other.
- Each panel header starts with the icon of its panel in the sidebar; a search has the magnifier, an epic's stories the epics
  icon. The Backlog's velocity is a gauge, the word "Velocidad" and the number: unlike Tracker the word stays
  visible, because a newcomer in a blind walk did not know what the number was. There is no
  ⋯ in a header, as Tracker has, until something needs it.
- The top bar always shows the two places, the brand, which is **Mi trabajo**, and the last project, so one click leaves
  either of them. The images have a link with that name beside the brand: two doors to one page, which the owner took out.
- A blocked row says what it waits for under its title, also in My work, because a sentence needs the width. In a panel it
  takes one line and is cut, so the list keeps its rhythm; the open story and My work have it whole.
- **Ajustes de la cuenta** has what is of the whole account: spaces, agents, weeks off, language, automatic refresh, export and import. The settings of a project lead there too, because a file holds whole spaces. The page of an agent says how to connect it, open until one of its tokens is used and each time that one is created. **+ Nuevo espacio** closes the list of
  spaces, which is shown also when there is only one.
- A row of the summary opens nothing in place, because the summary is read only: its title leads to the page of the story. A week also lists what
  moved and was not accepted. The days of an earlier week appear when it is open.
- A story in a search has its next action, and its title leads to its page. It can be in view in its own panel too, and
  the same text cannot be open twice.
- **Etiquetas** has no image: it lists the labels of the project by name, each with how many stories in the panels have it,
  and a name searches its stories as a label in a row does. A label with spaces is searched in quotes: `etiqueta:"necesita diseño"`.
- **Corregir** is beside the time of each note. The images had no way to correct one.
- **Ajustes del proyecto** lists the archived stories, to bring them back.
- [capture](capture.html) is not built. The project menu leads to a new story, but writes none.
- **Qué me toca** starts with a line that the image does not have: how many stories wait in each group, each count a link to
  it. With many projects, what is blocked was under dozens of rows. Setting apart what waits for a deploy lost: it still left
  the blocked ones far below. It comes back if the rows with Deliver are what gets in the way.
- A story under **Te toca decidir** says how long it waits, in the words of Cycle y Review, which the image does not have. They
  stay by project. The longest wait first lost, because each row would be of another project, and Cycle y Review already has
  that order. It comes back if the owner decides one by one and not by project.
- My work is the first page. The menu of projects also leads to a new project and to the import.
- Every story of the plan shows its next action at the right, always, in one tone: an outline, where the images
  have it solid. Only Accept is solid, because it is the owner's decision. The order says which one is next. An Icebox
  row has no button. A feature without points shows the five glyphs of 1 2 3 5 8 where its button goes, in every
  panel, so the Icebox is estimated by going down the list. They have no boxes: only the bars, in a darker blue.
  The images have a 0, which the scale no longer has. The one under the pointer fills. Once chosen,
  the points sit in the same column as in the other panels.
- A row has neither the arrow nor the number beside the bars that the images have, to leave the width to the title: a click
  anywhere on it that is not a control opens it, and the bars say their points on hover and to a screen reader.
- A story stays where it is dropped, and **Traer lo que cabe** fills the week when the owner asks
  ([ADR 0003](../../docs/adr/0003-current-is-chosen.md)). A row being dragged has the only shadow: it is off the page.
- An open story in its panel is laid out as [story-open](story-open.html). Its row becomes its top: the
  title as a field in plain weight, and **Abrir en grande**. Then a tool line: the #N joined to the link icon, which copies
  the address of its page; the history; and the archive icon, which opens a menu with **Archivar** and "Pasar a …" for
  each other project of its space, one click apart because neither is harmless (the panel's vote of 17 Dec). **Cerrar**
  ends the line and folds the story, refusing to close over unsaved text. The images have the moves there too; the owner
  took them out, because on the board a story is dragged. The page, **Mi trabajo** and side by side keep them, as
  nothing is dragged there, and a touch screen does not drag: Current, Backlog and Icebox with its own list marked, then
  to the top, up and down, in fixed places, greyed where they do not apply. It has the same history and menu, without the #N, which is beside its title,
  and without Cerrar. A story in progress that leaves Current says in the notice that it stays unstarted.
- Under the tool line, a box says **Estado** with the next action and the state in words. While the story is open its
  next action lives there and not in the row, so a step has one button and Finish asks once about open tasks. A rejected
  story says "Rechazada: …" in red under its state, as its closed row does. In a panel among four, about 290 px, the
  groups of the tool line fill one line and only **Cerrar** goes under them, at the right. A second
  box has one line each for **Tipo**, **Puntos**, **Epic** when the project has epics, and **Entrega** for a release's
  date, and ends with "Actualizada: 18 dic, 15:20 · por Claude" from the newest event ("por ti" for the owner). The page
  says the state beside its title and keeps the facts in **Detalles**.
- An open story reads by sections, as in Tracker: **Bloqueos**, **Descripción**, **Etiquetas**, **Tareas** with how many
  are done ("Tareas (2/5)"), **Notas** and **Historial**; the page puts **Imágenes** after the description and keeps the
  history beside it, after Detalles. Each heading is small and in capitals. The description reads in a white box, and the
  labels are chips in one box with their field. **Agregar bloqueo** and **Agregar tarea** are light bars the width of the
  story that open their field and its button under them; the tasks' bar stays after the last task, and a field with
  text opens again before the story closes. The images place blockers and labels among the data, the notes first, and
  tasks before labels. The panel shows the last three events of the history, with a link to the page for all of them.
- Against story-open, on purpose: the open story is white under its row, where the image tints it with the colour of its
  state; the note form stays above the notes, as the
  latest note is where the owner left off; a feature without points shows its five points in the Puntos line, unpressed;
  and Bloqueos shows its blockers and the help on Start above its bar, which the image does not draw.
- A feature dropped on the plan without points asks for them in that place.
- The project menu opens only the space in view, and each other one is a line with its total in progress, where the
  image draws every project of every space. The spaces go at the edge and their projects a step in, so neither reads as
  the other. **Nuevo proyecto** names the space in view.
- The project menu starts with a field, which the image does not draw. Once something is written, only
  what matches stays, in the groups **Páginas**, **Acciones** and **Historias** after the
  projects, and the links at its foot go away because they are among the actions.
- In **Shortcuts**, a **Palabras** section, which the image does not draw, goes under the two columns: one line for
  each word a newcomer does not know (Espacio, Icebox, Current, Backlog, Velocidad inicial, Aprendizaje, Bloqueada,
  Traer lo que cabe, Archivar). The words are not renamed, as the spec allows no synonyms; they are explained here.
- In **Shortcuts**, there is no key for a story's step: Enter opens the story, and Tab reaches its Start or Finish there.
  The screen opens with `?` and closes with Esc or **Cerrar**; the search bar's own `?` still explains how to search.
  `x` marks the box of the row in focus, which starts a selection; while stories are selected, Espacio marks it too
  instead of taking the story. Selecting is no mode: every row shows its box at its end, after its button, and the
  bar takes the strip with the first box ticked. The box is no stop of Tab, so each story stays one.
- In **Epics**, an epic's name opens its stories in one more panel, the search `epic:<name>` titled with the epic's
  name. An arrow before the name opens it in place: what it is for, **Editar epic**, and **Subir** and **Bajar** to order
  it, then a field for a new story with **Agregar** and one with **Traer**, whose list offers the project's stories that
  could join it as "#N Título". The image shows none of these. **Ver historial** is left out: an epic keeps no history of its own. The **Epic** line
  of a story shows only when its project has epics, and so does **Elegir epic** in the selection.
- A form that could not be sent looks as `story-save-error` does: its field in red, its button says **Reintentar**, and
  "No se pudo guardar. Tu texto sigue aquí." goes at the end of the form, which for a note is under **Aprendizaje**. A
  button with no text, such as Start, only says in the notice that it could not be done.
- The strip says when the board waits to refresh, "Hay cambios. Se muestran cuando termines." with **Ver ahora**, or since
  when it is old, with **Reintentar**. It stays beside the selection bar. While all is well it shows nothing, not even an
  icon. The images have none of this.
- **Seleccionar** in the strip turns on the boxes, and the bar takes the strip until **Quitar selección**. The image
  shows no way in. Its buttons wait for a box. An accepted story has none. Sent to the Backlog, a feature without points
  stays in the Icebox and the notice names it, where the image asks for its points in place. **Etiquetar** opens a field
  and **Mover a otro proyecto** the other projects of the space, each under its button.
- An empty panel, and a search that finds nothing, says what lives there and nothing else. A box kept for a drawing, with
  three faint bars, lost: it looked like a page still loading. It comes back with the drawings, if they are made.
- The band says "6 en curso" when nothing in progress has points, because the pace bar would look empty.
- The description is a field while it is empty. Written, it reads as markdown; **Editar** puts the field in its place, and
  **Listo** or Esc show the markdown again once it is saved. An image in markdown becomes a link to it, so the page fetches
  nothing.
- Rejecting from a panel asks for the reason inside that panel, not on the full page.
- The project menu says how many stories are in progress until releases give it a date to show.
- A release in the plan has its number, its Accept, and "1 semana tarde" first under its title, where the images have the
  badge at the right. With the badge and the button on one line, a narrow panel broke the title mid-word.
- A row in **Done** says "Accepted" under its title, like the state of every other row.
- A column of **Lado a lado** has no **+**: a story is added from its project. One is added if real use asks for it.
- After a move, the notice keeps the list the story went to ("pasó al Backlog") and adds which others changed iteration.
  The rows mark both, and the board shows the iteration the story landed in.

**Cycle y Review** has no image. It is a view of My work, after the summary, so the sidebar picks its space; a list in
its header narrows it to one project. Panels in one column, each with its whole height, and the page scrolls: what
waits for the owner's decision in Delivered, the oldest first, with the result of its review; what is Finished and
waits for a deploy, only when there is some; the median of each stage for the last six weeks, with a bar measured
against the longest of its column; what each agent and declared model delivered, was rejected and passed at the
first try, ordered by name so it never reads as a ranking; and the slowest stories with their time in each stage and
their rejects. Bars are
SVG, like the pace, because the page allows no inline style.

The import has no image. It has two pages: one to choose the file, and one that says what would enter before saving it.

**Ajustes del proyecto** and the import have no image either. Both use a wide form panel, up to 930 px at the left: names in
a column at the left, fields with their help at the right, and one column under 900 px. The settings are one panel cut in
sections by a line, not a stack of panels. It does not fill a wide window on purpose, because a long field reads worse. A
new project keeps the compact panel. The last section archives the project; those archived are listed in **Ajustes de la
cuenta**, under the spaces, only while there is one.

## Directions set aside

| Direction | What it tested | Why it lost | What would bring it back |
|---|---|---|---|
| Time first | One list drawn against the calendar | The owner did not like it | Dates becoming harder to read than the list |
| Resume first | The last story open as the main view | The owner did not like it; "where I left off" became a link | Losing the thread between sessions anyway |
| Teal brand colour | A colour of its own in the frame | Accept was hard to tell from the other buttons | A frame that no longer holds buttons |
| Plum brand colour | The same, warmer | Too close to the red of problems | Nothing foreseen |
| Tabs in a narrow window | The full width for the panel, with tabs under the strip | Seven tabs do not fit 375 px, and Ajustes needed another place | A row that no longer fits 327 px with its button and its box |

## Replaced

The first version had the panel toggles in a strip under the top bar and no sidebar, to give the list
more width. After using a Pivotal successor, the owner preferred the sidebar; folding it returns the width.

On 2026-12-18 the owner compared the rows and the open story with LiteTracker and chose its structure, drawn in our
own tokens and icons: [project-rows](project-rows.html) replaces the row of [project](project.html) and
[story-open](story-open.html) replaces the open story of [story-panel](story-panel.html). In a row the type is always
visible, the points are a glyph with their number, an unestimated feature shows the picker, labels and the epic are
chips under the title, and the selection box sits at the end (this undoes the box in place of the type, from #43). A
panel ends in the band's grey under its last row, so the end of the list is plain. Type icons stay grey, because
yellow, green and red already mean a state.

## Open

Long titles, many stories, loading, search help and a dark version of the rows. None of them is
decided by these images.

## A narrow window

No image either. Under 900 px the sidebar is a rail of icons, and on the board each icon shows that panel alone, in place
of the one in view, without changing the panels kept for a wide window. A search or a story being added takes the place of
the panel in view; closing the search brings it back, and an icon of the rail closes it. The search gets a row of its own
under the top bar, the strip and the selection bar wrap, and a row's buttons go under its title when it would have less
than 120 px. The spaces of My work move to a row above the page. Checked at 375 and 800 px.

Under 1200 px the summary is one column, with the days under the stories and a link to them beside its title. It changes
before the rest of My work, at 1000 px, because the project and the state of each row leave its title no room.

On 2026-12-21 the title of the panel in view became a button with a chevron that opens the list of every panel, in the
style of the project switcher. A newcomer at 406 px did not see that the rail changes panels, and looked at the
panel's name instead. The rail stays as the one-tap way. Labels under the rail's icons lost: the rail would grow to
about 64 px and leave a panel of 311 px, under the 327 px that a row needs. They come back if a row fits 311 px.
