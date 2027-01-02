# unpivotal V1 — specification

Status: approved by the owner on 2026-12-12. Phase in progress: 5, which ends when the two-week trial is
read; phase 6 is already built. How it looks is in the
[visual north star](../design/north-star/README.md); why this stack is in
[ADR 0001](adr/0001-stack.md). Behaviour starts from Pivotal Tracker's, as its
[help center](https://litetracker.com/help/) describes it, without what only a team or a configurable tool
needs. Where this page differs, this page wins. The Rust experiment that came before is in the
`rust-experiment` tag.

## What it is

**Mission:** one person plans and directs their work while agents keep the board true, and the decision to
accept stays with that person.
**Vision:** directing several projects from one place, knowing where to step in.

One private place where one person plans and follows all their work: own products, paid job and
freelance. It answers five questions: what is this project and where is it going, are we late or is
there room, what is blocked and why, where did I leave off, and what did I do yesterday, this week and before.
A feature that helps none of them is not in V1.

## Words

The interface is in Mexican Spanish, or in English when the owner chooses it in the settings of the account; that choice
also sets the language of what the app answers to agents. Status and panel names stay in English in both.

| Word | Means |
|---|---|
| **Space** | A wall between kinds of work: Personal, Empleo, Freelance. It holds projects. Opening one shows My work for that space only. |
| **My work** | Four views over one space or all: what needs me, projects side by side, the summary, and Cycle y Review. |
| **Project** | One ordered list of stories with its own velocity. |
| **Story** | One unit of work: a *feature*, *bug*, *chore* or *release*. Its number is unique within its project and never reused there ([ADR 0006](adr/0006-story-numbers-per-project.md)). |
| **Icebox** | Stories with no place in the plan. |
| **Backlog** | What comes after this week, in order. Position is the only priority. |
| **Iteration** | A week from Monday to Sunday in the owner's time zone. Calculated, never stored. |
| **Current** | What the owner chose to do this week. With the Backlog after it, it is the plan. |
| **Done** | Accepted in an earlier iteration. Its panel says how many of this week are still in Current. |
| **Velocity** | Points a project gets accepted per iteration. |
| **Release** | A marker in the Backlog with a name and an optional date. The interface says "Entrega". |
| **Blocker** | Why a story cannot move: another story, or a sentence. |
| **Event** | A fact about a story that already happened. |
| **Agent** | A program that works for the owner and keeps the board: Claude, Codex, agy. Each one has its name, its tool and, if the owner wants, a role. |
| **Lesson** | A note that keeps a mistake from happening again in its project. The interface says "Aprendizaje". |
| **Progress** | A state change, a finished task, a saved note, or a blocker added or removed. The owner's and the agents' count alike. Creating, estimating, ordering, labelling and importing are not progress, nor is a blocker that ends because its project changed space. |

## Rules

### Stories and states
1. The path is Unstarted → Started → Finished → Delivered → Accepted.
2. A chore has nothing to deploy. The owner's Finish accepts it, and an agent's Finish leaves it Delivered, for the owner to accept. A release goes straight to Accepted.
3. Reject needs a reason and returns the story to Started. There is no Rejected state, but its row says
   "Rechazada" with the reason until the next Finish.
4. Only the owner accepts a story, and only on the screen: no agent can do it for them. Only the owner decides to reject one, or
   to undo either decision; an agent can do that for them with the words with which they asked, which stay in the history.
   This is what unpivotal is for, so it has no exception by type, by token or by request. Only the owner changes the type of a
   story or undoes that change.
5. The last state change or move can be undone, which puts back what was there before. An Accept can be undone
   only during its own iteration. The open story offers it for as long as the step is the last change, not only the
   notice that follows it.
6. A feature needs an estimate (1, 2, 3, 5, 8) to enter the Backlog or to start. There is
   no 0: work so small is a 1, or a task of another story. A story that got a 0 before keeps it. Bugs and chores carry
   no points. Starting a story from another list puts it at the top of the started stories in Current.
7. A story stays in the list and the place where the owner drops it, except that Current is ordered by state first, as
   in Tracker: Accepted, Delivered, Finished, Started (a rejected story is Started again) and Unstarted. Within each
   state the owner's order holds; a state change takes the story to the end of its new state, or to the top of Current's
   Started when it comes from another list, and a story is dropped only among those of its state. An Icebox story also goes to the end of the Backlog
   with one action. A feature dropped in the plan without points asks for them in that place, and undoing the move returns
   both. Any story that is not accepted can move. One in progress that leaves Current is Unstarted again, and undoing
   returns its state. Type and estimate are frozen once accepted.
8. Finish with open tasks asks once, and can go on.
9. Stories are archived and can be restored. Purging is separate (see Privacy).
10. A story can move to another project of the same space, and never goes to another space on its own. It takes the next number of its new
    project, and its old number still leads to it. It arrives Unstarted at the top of that Icebox, with its labels by
    name and without its epic, which belongs to the project it left. An accepted or archived story stays. Only the owner
    moves one, on the screen.
    A project can go to another space that exists, whole: its address, numbers, epics, labels, repositories, mark, velocity and
    history. Everything told by space, past summaries included, then counts it in the new one. It is refused, naming why, while an open
    story of it waits for one of another project or the other way around, or when the new space has a project with its name. A
    story blocker between them that is paused because one of the two is accepted or archived ends. Tokens of the space it leaves stop
    seeing it and those of the new one start, which its settings say before. An old number leads to its story from the project it left and
    from a search of all spaces, but not from a search of the space it left. Only the owner moves one, on the screen.

### Plan
11. Velocity is the mean of the closed iterations that count, the last three at most, rounded down, at least 1. Until
    the first one counts, it is the project's starting velocity, which the owner gives when creating it (5 by default),
    and the screen says so. Weeks that are missing are not filled with it, and while fewer than three count the screen
    says from how many it comes. The partial first week does not count.
12. A closed week with nothing accepted counts as zero. The owner can mark a week off in Ajustes de la cuenta, ahead or even
    afterwards, and it is skipped in every project: it does not count in the velocity, and a later one holds no points of
    the plan, so the Backlog shows it as "Semana libre" and the stories after it end a week later. Current stays as chosen.
    After three zeros the project says "Sin ritmo reciente" and shows no dates.
13. A paused project shows no dates and leaves My work. Weeks touched by the pause do not count. An archived project is
    paused and leaves every list: the menu, My work, the search of a space or of all, and where a story can be sent. Agents do not
    reach it. It keeps everything, the past summaries and the export still have it, and the owner restores it as it was.
14. Current holds what the owner put there, and nothing enters or leaves by itself: on Monday what was not accepted stays.
    The Backlog starts in the next iteration. Points are laid end to end, as many per iteration as the velocity: first what
    was accepted this week, then Current, then the Backlog in order. A Backlog story belongs to the iteration where its
    last point falls. So points left over in one week help finish the next story, a large story takes the weeks it needs,
    and nothing jumps ahead.
15. Current shows its accepted points and its open ones, and how many more fit while there is room under the velocity.
    It never counts what passes the velocity. Open points above it push the Backlog later; accepted points above it do
    not. With room left, one button brings the top of the Backlog that fits, up to the last story with points.
16. Iterations where no story ends are not shown; the next one shown names them and whose points fill them: Current
    above the velocity, or the stories that end in it. Any Backlog story can be started early. The bar of a later
    iteration shows the points laid in it, so a story split between two weeks paints part in each. Without
    dates (a paused project, or no recent rhythm) the Backlog is one list.
17. A release arrives with the last open story above it, at the end of that iteration. It is late when
    that iteration is after the one holding its date. The screen gives the estimated day and the
    cause, which names any blocked story above it. With nothing open above, it is ready to accept. The day is the Sunday
    of that iteration; the lateness counts calendar weeks; without a date it is never late, and without dates (rule 16)
    the row shows only its name and date. The date is set on the open release or its page, and each change is in its
    history.

### Blockers
18. A story blocker belongs to the same space, and is written where a sentence goes: the whole text "#14", or
    "Proyecto #14" for another project. It pauses while the blocking story is accepted or archived, alone or with its project, and returns if that
    is undone. A cycle is refused, paused blockers included. Purging the blocking story ends it as "Una historia purgada".
    The blocking story says "Bloquea #20" when open or on its page, not on its row, and there the blocked one names the
    story that it waits for with its title. Each leads to the other.
19. A sentence blocker ends when the owner removes it. It stays in the history, and one story can have several.
20. A blocked story offers no Start. If it had already started, the blocker only warns.

### What comes from history
21. **Where I left off** is the Started or Finished story with the latest progress, the owner's or an agent's: across all
    spaces in My work, and within the project on its page. Its latest note is shown,
    if it has one. My work names its project, and gives its title when it has no note. With nothing in progress, it is not shown.
22. **The summary** lists, for a day or a week, what was accepted, what had progress, with the
    notes of that day, and what was still blocked, in one space or all. It opens on the last day with progress before today, so Monday shows
    Friday or the weekend. Any earlier day or week can be opened. A week leaves the notes to its days. What was undone
    is not told, even when the undo came on another day. The page names the agents that worked on each story, and the copy
    does not.
23. The summary is read-only and can be copied as text. A copy of one space holds nothing from another.

### Writing
24. Notes are dated entries, newest first. They can be corrected but do not replace each other. One can be marked as a
    lesson, and the settings of its project list them all. An agent writes a lesson of up to 400 characters, in a note of
    its own, because every session of the project reads them all; the owner marks any note.
25. A description saves on its own and says so; a note is saved with its button. A failed save keeps the text on the page and offers a retry. If
    that field changed in another window, it says so and overwrites nothing. The same holds for tasks, a new story and every
    other form with text, without a connection or when the server fails. The text is kept nowhere but the page, and
    leaving it with text not sent asks first, except with the browser's Back and Forward. The settings of a project ask as soon as
    any of their fields is changed and not saved, also before an action of the same page, such as restoring a story.
    When an agent replaces a title or a description, the one that was there is kept, and the history shows it whole with a
    button that brings it back. Only the owner restores, on the screen, and what a restore replaces is kept too. Edits that
    the history tells as one keep the text from before the first. What the owner writes over is not kept.

### Panels
26. A project is a set of panels side by side: Current, Backlog, Icebox, Done, Bloqueadas, Epics and Etiquetas. The
    sidebar opens and closes them, can be folded to icons, and each project remembers its own set.
27. A story opens inside its panel with everything editable. The full page shows the same story with more room.
28. A search, a label or an epic opens its stories in one more panel. Opening or closing a panel changes no other: when
    they do not fit, the board scrolls to the one just opened.
29. Every panel of the plan can add a story. Only the title is required in the Icebox; a feature added to Current
    or the Backlog also needs its estimate. Enter in the title saves and leaves a new one ready; Esc cancels.
    It enters Current and the Icebox on top, and the Backlog at the end. A folded field adds it already blocked, as in rule
    18; a refused blocker adds nothing.

### Finding and grouping
30. Search covers titles, descriptions, notes, tasks and labels, in one project, one space or all, in plan
    order. Every word has to be there, whatever its capitals and accents, and a number finds every story that has it, each with its project. `etiqueta:` or `label:`
    narrows it to a label, and `epic:` to an epic, both by their name whatever its capitals and accents. When a project has two that differ only in an accent, the one written exactly so is found, or both if neither is. The name of an epic has no quotes so that it can always be written.
    A result that holds a word where its row does not show it says where, a task, a note, the description or a label left out of the row, with the piece that has it.
31. Epics have their own order, which does not move stories. An epic shows its accepted, in-progress and
    planned points, and would end with its last story in the Backlog. Ideas in the Icebox are counted
    apart. An epic belongs to one project, and a story is in one epic of its project or in none; changing it is in its
    history and can be undone. An open epic adds a new story, which enters the Icebox on top already in it, or brings one
    of its project by its title or its #N; an accepted story may join too, and only an archived one may not.
32. Several stories can be selected to label, put in an epic, send to the Backlog or the Icebox, move to another project or archive.
    Each one goes through what one story does, and they keep their order: at the end of the Backlog, on top of an Icebox.
    A feature without points stays in the Icebox, and the notice says which. One Deshacer takes all of them back,
    except a label, which comes off as on one story.
33. Pasting a list into tasks makes one task per line.

### Moving in
34. A board of GitHub enters as a new project, all of it or nothing, after showing what would enter and what would not.
    What was done stays out. A feature that was ready or in progress waits for its points on top of the Icebox, and a
    chore enters at most as Started. The history says that the import did it, so it counts as no progress.

### Agents
35. An agent uses the same rules as the screen. On its own it reads, creates stories, edits their texts, writes notes,
    blocks and unblocks, gives the first points, labels, puts a story in an epic that exists or takes it out, and takes a story as far as Finished.
    It delivers only when the owner asks, because Delivered means the story shipped in a deploy, and the owner deploys. It can deliver in one
    request every story of that deploy; one that cannot be delivered stays as it was and stops no other.
    An accepted or rejected story changes its epic only when the owner asks, because that change would keep them from undoing their decision (rule 5).
    When the owner asks, it also rejects, undoes (except a change of type), changes points, moves, archives, restores, creates an epic, creates a project and adds a repository to one.
    A token can be limited to reading, and to leaving notes and reporting bugs on top of it, for an agent that reviews. A bug it reports is a story of
    type bug in the Icebox, and nothing else. It then does nothing else, not even with the owner's words, and marks no lesson.
36. What an agent does carries its name, its role and the model that it declares. It is kept as it was that day, so changing an agent
    later changes nothing of what is told.
37. An agent always says in which project it works: that of the repository where it is, or one that it names. It reads and changes nothing of
    another one. A number is read in the project that the agent names, so a number meant for another project reaches the
    story that has it in this one. A project can have several repositories, and a repository belongs to one project at most. A token can be limited to
    one space or one project, and then nothing outside it exists for that token.
    Only a token that does nothing but read can ask for the stories in progress or blocked of all the projects it reaches at once, each with the address of
    its page, so that a panel outside the app can show them. A paused project is not in them, as in My work. The same token can
    ask for the numbers of one project, those that the board shows: velocity, points of the week and how many more fit, since when each
    delivered story waits for the owner, and the mark of the project with its logo.
    An agent that reads, creates or changes a story also receives the address of its page, to give it to the owner. The lists of stories do not carry it.
    Each project has preferences that an agent receives with its context and follows. The first is the language in which it writes titles,
    descriptions, notes and tasks; code, commands and technical names stay as they are. A new project starts in Spanish, and changing the language
    translates nothing that is already written. The second says that the project is confidential, off until the owner marks it: its agents are
    asked to write no data of clients or people, credentials, code, traces or internal addresses in it. It asks and does not prevent, because the
    app does not read what they write to refuse it. A preference is added only when a case asks for it.
38. Everything is done from the keyboard. Each story is one stop of Tab; Enter opens it in place, where Tab reaches its
    step, and Esc closes it; inside it, Esc first closes the form that was opened, also from its field, and keeps what
    was written there. Espacio takes a story, ↑ and ↓ carry it inside its panel, and Espacio lets it go. `a` adds a
    story, `/` searches, `p` opens the project menu, Shift and a letter go to My work or a panel, and `?` shows them all. A
    key never acts while something is being written, nor with Ctrl, Cmd or Alt, except Cmd+K, or Ctrl+K outside a Mac,
    which opens the project menu also from a field.
39. The project menu has a field that narrows it by project or space, whatever the capitals and accents, and never
    changes its order. The space in view, which is that of the open project or the one chosen in My work, is open in it,
    and each other one is a line with how many stories it has in progress, which opens it. With no space in view, or
    one without projects, all are open, and while something is written all are searched. Nothing is remembered once it
    closes. A new project goes to the space in view, which its link names. What is written there also finds the pages,
    the actions that only lead to a place, and the first stories of every project, those of the project in view before
    the others. Nothing chosen in it changes a story, because Enter opens the first match.
40. The board of a project brings what changed by itself, every 15, 30 or 60 seconds while its window is in view and on
    coming back to it, or never, as the owner chose for the account. It draws nothing while the owner writes, has the
    cursor in a field, carries or selects stories, or has a menu or a question open: it says that there are changes, and
    shows them when that ends or when asked. Asked or not, it never takes away a text that is not saved. When it cannot
    ask, the board stays as it was and says since when. A window that refreshes is not where the owner is.
41. Each project has a mark beside its name, so that it is told apart at a glance: in the bar, the project menu, My work,
    a search, the summary, Lado a lado, Cycle y Review and the tab of the browser. It is the logo that the owner uploads, square and
    from 128 to 1024 px on each side, or 2 to 4 letters on a color while there is none. It is drawn at 16, 24 and 64 px and at no other size. Until the owner chooses them, the letters come from its name and the color
    from its order of creation. A space has no mark.

## Data

Current state lives in ordinary tables. Every action also writes its event in the same transaction.
Events are the history, not the source of the state: nothing is rebuilt from them.

| Table | Holds | Phase |
|---|---|---|
| `owners`, `identities`, `sessions` | The only owner, with the language of the interface; the GitHub account that enters; what is open | 0 |
| `spaces`, `projects`, `project_pauses` | Names, starting velocity, the next story number, pauses, when a project was archived, the language of its agents, whether it is confidential, the letters and the color of its mark | 1 |
| `stories`, `notes` | Project, type, number in its project, title, description, estimate, state, list, position, release date, accepted on, link to its pull request; whether a note is a lesson, and the result of a review | 1 |
| `events` | The space and the project where it happened, story, kind, data, actor, time. Insert only | 1 |
| `story_aliases` | A number that a story had in a project, which still leads to it. Arrives with moving between projects (rule 10) | 2 |
| `project_repositories` | The address of each repository of a project | 5 |
| `agents`, `agent_tokens` | Handle, name, tool, role; the digest of each token, its computer, its scope, what it can do besides reading, and its last use | 2 |
| `blockers`, `weeks_off` | Blocking story or sentence; skipped weeks | 2, 3 |
| `tasks`, `labels`, `epics` | What hangs from a story | 4, 5 |
| `replaced_texts` | The title or the description that an edit replaced, with the event of that edit | 5 |
| `project_logos` | The bytes of the logo of a project | 5 |
| `images` | The bytes of each image of a story ([ADR 0007](adr/0007-images-in-the-database.md)) | 5 |

- `accepted on` is the owner's local date, so changing the time zone later moves nothing.
- A text event names the field that changed, not its contents. The text that rule 25 keeps is in `replaced_texts`.
  Saves of one field by the same author within 30 minutes are one event. Other events keep the old and new value
  (state, estimate, list), so V2's charts can start from the first day.
- Moving a story sends "after #142", not an index, read in that story's own project and never through an old number. An
  action locks its project, or both projects in the order of their ids when it moves a story between them, or every
  project of the space in that order when one story blocks another, and checks the state again before writing.
- Days of use are counted from events.

## Shape of the code

One Rails application, divided by the parts of its domain. The reasons are in
[ADR 0002](adr/0002-modules-ports-and-results.md).

| Place | Job | May use |
|---|---|---|
| `app/modules/*/domain` | The rules above as pure functions over plain values. They return the new state and its event, or a named refusal | Ruby only: no Rails, database or clock |
| `app/modules/*/use_cases` | One per thing the owner can do. Asks the domain, saves through a port, and answers `Success` or `Failure` | domain, ports |
| `app/modules/*/queries` | Answers that only read, straight from the models | Models, domain |
| `app/modules/*/ports`, `adapters` | What a use case needs from outside, and how that is done today | Only the adapters: models, files |
| `app/domain` | Planning, until its code is next touched and it becomes a module. Who acts, which every module asks | Ruby only |
| `app/mcp` | What an agent can ask for. Like a controller, it calls use cases and queries and decides nothing | use cases, queries |
| `app/queries` | One per screen. Loads rows, calls the domain, returns what the view shows | domain, models |
| `app/models` | Tables, relations, constraints. No business rules or callbacks | database |

Spaces and projects are ordinary Rails screens, and a screen reads without a port. CI fails when the domain, a port or a
use case needs Rails or a model, or when anything outside the adapters writes a story.

## Privacy and safety

- **Agents never touch production,** its server, logs, backups or exports. Development, screenshots and bug
  reports use invented seeds. Production access needs the owner present. The only exception is `/mcp`, with a token that
  the owner gave to that agent.
- An agent enters only through `/mcp` and only with its token. There is one for each computer, it is shown once, the app
  keeps its digest, and the owner can revoke it at any time. It opens the whole board, one space or one project, as the owner
  chose when creating it. It always reads, and the owner chooses then whether it also leaves notes, reports bugs or works
  stories, which is all that an agent does. What an agent reads reaches whoever runs its model. [ADR 0005](adr/0005-agents.md) says why.
- Nobody enters with only a password from the internet. Each installation puts an identity check in front of the app,
  turns on the login with GitHub, or both. With GitHub on, one account enters, and while it is let in the password
  opens nothing, even if GitHub is off. A new installation opens on a first setup, and whoever finishes it is the
  owner; it never opens again while there is one. One created with `DEMO_DATA=1` skips it: it has an owner with a public
  password and only invented data. [ADR 0004](adr/0004-login-with-github.md) says why. Sessions last 14
  days and one command ends them all. The server opens no port for it, and the database publishes none.
- It is opened only from computers that the owner uses.
- V1 makes one outbound request, and only if the installation turns it on: asking GitHub who is logging in. It asks for no
  permission and sends nothing of what the app holds. A story may keep the link to its pull request: the owner opens
  it in another tab, and the app never reads it. The page makes none. Fonts and scripts are served by the
  app, and the content security policy allows nothing else, except the form of that login. Importing reads a file that the owner
  exports with their own tools. It waits in a private folder, and is deleted on importing or on cancelling. After an
  hour it no longer works, and it is deleted the next time the import is used.
- Content is filtered from logs, which each installation keeps for a short time. Page titles use the
  project and the story number, and the address of a story's page its project's id and its number
  ([ADR 0006](adr/0006-story-numbers-per-project.md)), never its text. What is searched for is in neither.
- Markdown allows no raw HTML or remote images, and links are only `http(s)`. Images are PNG, JPEG,
  WebP or GIF up to 10 MB, served only to a logged-in session, or to an agent whose token reaches its story, one at a
  time when it asks with `read_image`. A logo is PNG or WebP up to 1 MB, served only to a logged-in session, or to
  a token that only reads and reaches its project.
- Every night the server makes an encrypted copy of the database and keeps it somewhere else. Each installation chooses
  with what and for how long, and [the guide](deploy.md) says what that copy must fulfil.
- One story or a whole space can be purged with a command on the server that asks for its name. It
  removes everything that belongs to it, history included, and leaves no trace. Inside that command the database lets go
  only of the history of what was named. Backups keep it until they expire.
- Export gives one `.tar`: `export.json`, and each image and logo beside it under the name that the JSON gives it. It holds only
  the spaces that the owner names each time, so Empleo is never included by default, and the weeks off, which belong to
  no space. The file is not encrypted, and the page says so.
- An image's kind is read from its first bytes, never from its name or what the browser says, so an SVG or a page is
  refused. It lives in the database with everything else ([ADR 0007](adr/0007-images-in-the-database.md)), is served
  with a policy that lets nothing in it run and that no cache keeps, and the logs never name it. A logo is the same, except
  that the browser of the owner keeps it for a week, because every page shows many.
- Empleo holds the owner's notes and links, never copied tickets, code or internal data. The app
  cannot check this; it is the owner's rule.
- A public demo is another installation with its own database and invented data. It is not part of V1.

## Always true

| | Property | Check | From |
|---|---|---|---|
| N1 | Nothing leaves the app on its own | Tests run with the network refused, and every page passes the security policy with no outside address but the form that goes to GitHub | 0 |
| N2 | Only the owner accepts | Every Accept, every Reject and the undo of either by another actor is refused and writes nothing, except a Reject or an undo by an agent with the owner's words, which its event keeps. No agent leaves a story of any type in Accepted, not even with those words, and none undoes a change of type | 1 |
| N3 | History is never rewritten | The database refuses to change, delete or truncate events outside a purge; also tested on a restored copy | 1 |
| N4 | State and history agree | For every use case, a failure writing the event leaves the state untouched | 1 |
| N5 | A copy can be restored | `bin/backup-drill` compares every table of a restored copy; each installation restores one of its own | 0, again in 2 and 5 |
| N6 | No job or client content in the repo | Seeds are invented; a local check before each push uses a list kept outside the repo | 0 |
| N7 | A token reaches only its scope | Every tool, called with a token of one space or one project about a project, repository or story outside it, answers as if it did not exist and writes nothing | 2 |

## Phases

Each phase ends deployed and used by the owner. The next one starts when the owner says so. Dates are
seeded and the clock is fixed in every check.

| Phase | The owner can | Done when |
|---|---|---|
| **0 Foundation** | Open an empty app from their computers | Login works; nothing but the login answers without passing it; N1, N5 and N6 pass |
| **1 The board** | Create spaces and projects and switch between them; open and close panels; add, edit, estimate, order and move stories through every state without leaving the panel; see the Backlog split into iterations by velocity | The project, its switcher, adding, editing in the panel, estimating, rejecting and the empty project work as drawn; the planner passes its reference cases; unpivotal is tracked in itself |
| **2 Moving in** | Import the boards' open items; use My work, Where I left off, the summary, sentence blockers, purge, export and search; let agents keep the board | The import's dry run matches the boards' counts; `my-work`, `summary-day` and `summary-week` work; an agent takes a story to Delivered with its note, and the summary shows it. **Daily use starts here** |
| **3 The plan** | Use releases, Done, weeks off, story blockers and projects side by side, and see what moved after a change | `project`, `project-reorder`, `project-done` and `side-by-side` show the same iterations and the same "1 semana tarde" |
| **4 The story** | Use markdown, tasks, labels, the search of both and several stories at once, in a narrow window too | `story`, `story-finish-pending`, `search`, `project-select` and `story-save-error` work; losing the connection loses no text |
| **5 The rest** | Use epics and images, and do everything from the keyboard | `epics` and `shortcuts` work, and the rest of `story`; the two-week trial is read |
| **6 Cycle and Review** | Open one page, over one project, one space or all, that shows how long stories take from Started to Delivered, how long each waits in Delivered for the owner's decision, and how long a rejected one takes to come back; with the slowest stories first, and who delivered and was rejected, by agent and model | Tables and bars in CSS, no chart library; one rule in the domain turns the history into stage durations, undo and archive included |

If phase 2 is not in daily use by 2027-01-16, the scope is cut instead of the date moved.

A panel appears in the sidebar in the phase that makes it work, never as an empty promise.

Outside V1: REST API and command line, GitHub connection beyond the login, login with Google, teams of people, assignees, charts (phase 6 shows tables), reminders, calling an LLM,
accounts for other people, phone app, public demo.

The screens load their fonts from Google only as references; the app serves its own.

## How we know it works

After two weeks of daily use: it was opened on most working days, the GitHub boards were not touched,
and what was said at standup came from the summary.
