# Changelog

All notable changes to this project are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to
[Semantic Versioning](https://semver.org/spec/v2.0.0.html). Entries are written by hand, for whoever uses or installs
the app. Before 1.0.0, a minor version may change how it is installed or what an agent can do.

## [Unreleased]

### Added

- A new installation can start with invented projects, to look around before using it: `DEMO_DATA=1`, as
  [docs/deploy.md](docs/deploy.md#look-around-with-invented-data) says. Without it, it starts empty as before.
- Each project has a mark beside its name and in the tab of the browser: a logo that the owner uploads in its settings, a square PNG or
  WebP of 128 to 1024 px and up to 1 MB, or 2 to 4 letters on a color, which come from its name until they are chosen. The export has the logos.
  The deploy runs a migration that adds them.
- A token with no box marked can ask for `project_numbers`: the velocity, the points of the week, since when each delivered
  story waits for the owner, the address and the mark of one project, with its logo. It is for a panel outside the app;
  [docs/agents.md](docs/agents.md#a-panel-of-your-own) says how.
- The interface can be in English: the owner chooses Español or English under Language, in the settings of the
  account. It is Spanish until then. The choice also covers the login page and what the app answers to agents, but not
  the language in which agents write, which each project keeps in its own settings.
- Each project says in its settings in which language agents write its titles, descriptions, notes and tasks, and
  `context` gives it in `preferences`. A new project starts in Spanish; one that exists takes the language that most of
  its stories use, and Spanish when that cannot be told.
- **Cycle y Review,** a view of My work over one project, one space or all: the median time of each stage in the last six
  weeks (Started to Delivered, Delivered to the owner's decision, Rejected to a new delivery), and the slowest stories
  with their rejects. What was undone does not count, nor the time a story was archived.
- Cycle y Review starts with what waits for the owner's decision in Delivered, since its last delivery and with what the
  review said after it, and lists what is Finished and waits for a deploy. An agent that reviews gives its note a result
  in `add_note`: `passes`, `fails` or `incomplete`. The deploy runs a migration that adds it to the notes.
- Cycle y Review shows, by agent and declared model, how many stories each one finished and were delivered in the last
  six weeks, how many were rejected and how many were accepted at the first try. It is ordered by name, not by result.
- A story keeps the link to its pull request, shown as «PR #49» in the open story and on its page, which opens it in
  another tab. An agent saves it with `link_pull_request`, and `read_story` gives it. The app never reads the link. The
  deploy runs a migration that adds it to the stories.
- A project can be marked **Confidencial** in its settings. `context` then asks its agents to write no data of clients or
  people, credentials, code, traces or internal addresses in it. The app does not check what they write. The deploy runs a
  migration that adds it to the projects, unmarked.
- The row of a story in Delivered, on the board and in My work, says the result of the review given after its last
  delivery, the same one as Cycle y Review, and leads to its note. Without one, the row is as before.
- The project menu opens with Cmd+K, or Ctrl+K outside a Mac, also while writing, and with `p`. What is written in it
  finds projects, pages, actions such as **Nueva historia**, and stories of every project.
- A token with no box marked, which only reads, can ask for `my_work`: the stories in progress or blocked of every
  project that it reaches, in one request, each with its project and the address of its page. It is for a panel outside
  the app; [docs/agents.md](docs/agents.md#a-panel-of-your-own) has an example.
- The board of a project refreshes by itself every 30 seconds while its window is in view, and on coming back to it, so
  what an agent or another window changed appears without reloading. It waits while something is being written, carried
  or selected, and says so; if it cannot refresh, it says since when. **Actualización automática**, in the settings of
  the account, changes it to 15 seconds, one minute or off. The deploy runs a migration that adds it to the account.
- An agent receives the address of a story when it reads, creates or changes it, as `url`, and gives it to you when it
  talks about it. The lists of stories do not carry it.
- When an agent replaces the title or the description of a story, its history shows the text that was there, with
  **Restaurar** to bring it back. It covers what agents write from this version on. The export holds these texts and a
  purge deletes them. The deploy runs a migration that adds their table.

- A project can go to another space, from **Espacio** in its settings, with all its history. Past summaries count it in the
  new space. It is refused while a blocker ties it to another project or when the new space has one with its name, and
  the settings say which agents stop or start seeing it. The deploy runs a migration that lets the history keep the space where each thing happened.

### Changed

- An agent no longer accepts a story, not even when the owner asks: the `accept` tool is gone, and the Accept is given on the screen.
  It can still reject and undo with the owner's words, except a change of type.
- A chore that an agent finishes waits in Delivered for the owner's Accept. Until now it was accepted at once. One that the owner
  finishes is still accepted at once. Chores that agents closed before stay as they were.
- `deliver` takes a list, `stories`, in place of `story`, so an agent delivers everything that a deploy shipped in one
  call. It says which ones could not be delivered and why. An agent session that was open during the update reconnects
  to see the change.
- A lesson that an agent writes has up to 400 characters and goes in a note of its own, because `context` gives every
  lesson of the project to each session. You can still mark any note as a lesson.
- The project menu opens the space in view and folds each other one into a line with how many stories it has in
  progress, which opens with a click or Enter. **Nuevo proyecto** says in which space it goes. What is written in the
  menu still finds everything, and with **Todos** chosen in My work every space is open.
- Kamal 2.13 deploys the app, and needs `kamal-proxy` v0.10.5 or later on the server. If the deploy stops because the
  proxy is too old, run **CD · Deploy** with the new action `proxy`, which leaves the app without answering for a moment,
  and deploy again.
- In a narrow window, the title of the panel in view opens the list of every panel, so the other panels can be found
  without knowing that the rail of icons changes them.
- What a token can do is chosen with boxes, besides reading: **Dejar notas**, **Reportar bugs** (a story of type bug,
  into the Icebox only) and **Trabajar historias**, which is all that an agent does. A token with no box only reads. An
  agent that reviews reports the bugs it finds outside its stories instead of proposing them. Tokens that exist keep
  exactly what they could do, also one that the previous version creates during the deploy. **Going back to the
  previous version gives a token that only reads, or only reports bugs, the right to leave notes; a token that reports
  bugs cannot report them there.**
- Current is ordered by state first, as in Pivotal Tracker: Delivered on top, then Finished, Started and Unstarted, with
  the owner's order within each. A story that changes state goes to the end of its new group, and dragging moves it only
  within its group. The deploy runs a migration that groups the Current of every project, keeping the order inside each
  state.
- An agent takes a story as far as Finished, and delivers only when the owner asks: Delivered means the story shipped in
  a deploy. The server's instructions, the spec and [docs/agents.md](docs/agents.md) say so.
- An agent that reviews checks everything in Delivered at once, on its own computer with the merged code, and proposes
  the bugs it found in one list. The page of an agent and
  [docs/agents.md](docs/agents.md#two-agents-in-one-story) say so.
- **Qué me toca** starts with how many stories each group has, and each count leads to its group, so what is blocked shows
  without going through everything else.
- Each story under **Te toca decidir** says how long it has waited since its last delivery. They stay in the order of their projects.
- The points and the box of a row are easier to hit: each choice of points is 24 px wide instead of 18, and a click beside the box ticks it.
- A space with no projects says so in My work and offers to create the first one there, instead of asking to open a project.
- A search says where it found a word that the row does not show, in a task, a note, the description or a label left out of the row, with the piece that has it.
- An empty panel shows only its sentence, without the three gray bars that looked like a page still loading.

### Fixed

- While Finish asks about the tasks that are left, Tab stays in the question instead of reaching the board behind it, and
  Esc answers **Seguir trabajando**. The focus then goes back to Finish.
- The summary can be read in a narrow window or with the page enlarged: the days go under the stories. Under 400 px the
  stories were not seen at all.
- Tab goes through the whole summary. It stayed on **Copiar resumen** and never reached the stories or the days.
- The settings of a project ask before something that was changed and not saved is lost, by a link or by another action of the
  page, such as restoring a story or pausing the project.
- A description or a note with markdown nested hundreds of times is shown as it was written, instead of failing every page
  that shows it. A note with hundreds of quotes or blocks of code in a row no longer fails the summary.
- A step given by mistake, such as a Deliver or an Accept, can be undone from the open story and from its page, and not
  only from the notice that follows it. An Accept of a closed week says that it stays.
- Opening, closing, moving or giving a step to a story darkens its row at once, instead of showing nothing until the server
  answers. What an open story shows appears softly. Whoever asked their system for less motion sees no animation.
- **Done** says how many stories accepted this week are still in Current, and leads to them.
- The reason of a reject that is being written, and a correction that waits because the text changed in another window,
  are no longer lost when another story is opened or closed or the accepted ones are shown or hidden.
- Following a link without a connection, or when the server fails, no longer replaces the page with an error and loses what
  was being written: the page stays as it was and says so. When what stops the link is a title or a description that could
  not be saved, the board goes on refreshing on its own.
- Searching from the board no longer loses a note, a task, a blocker or a new story that was being written.
- What is typed right after sending a new story, a task, a label or a note, before the answer arrives, is no longer erased.
- Opening another epic, or rejecting another story, no longer loses the epic, its new story or the reason that was being
  written: it says so, stops, and goes back to that text. **Cancelar** still discards it.
- A rejected story is again of the agent that worked on it, on the board and in `context`, and not of whoever delivered it.
- A week off in which only a release arrives says **Semana libre**, instead of looking like a week to work.
- **Bloquea** leaves out the stories of archived projects.
- `context` gives every lesson of a project. It gave the 30 newest and did not say that there were more.
- Importing a GitHub board takes a priority that is a number, instead of refusing the whole board, and keeps the number
  fields, the milestone and the iteration of each item under its description.
- A repository whose address has an escaped space, as those of Azure DevOps can, is taken as an address.
- Taking away the date of a release or the link to a pull request says so, instead of saying that there is a new one.
- What an import leaves out and what an undo of several stories gives back are told in the singular when they are one.
- Cycle y Review leaves the paused projects out of what waits for a decision or a deploy, as the rest of My work does.
  Choosing a paused project there still shows what waits in it.
- Finishing a story with open tasks asks once, also when the story is in its list and in the search at the same time.
- An image that was just removed can be chosen again.
- Esc closes the menus of the bar that appears when stories are selected.
- A week off that crosses New Year shows the year in which it ends.
- The points of a week and the stories that moved are told in the singular when they are one.
- Adding a label, a blocker or a story of an epic that was already there says so and empties the field.
- Closing a panel, adding in another one or choosing another in a narrow window no longer loses the new story or epic that
  was being written: it says so, stops, and goes back to that text. **Cancelar** and Esc still discard it.
- A long name of a project is no longer cut in **Proyectos**, on My work.
- A very long word in **Dónde me quedé** no longer makes an open story wider than its panel.
- In the settings of the account, the labels of the language and of the weeks off no longer touch the edge of the panel.
- Closing a panel or hiding the accepted stories no longer loses what was being written in an open story: it says so and
  stops, as Cerrar does.
- A new project that is refused no longer leaves its new space behind.
- `bin/rails owner:password` refuses an empty password, instead of saying that it was saved.
- Importing a board keeps the order of the stories that enter Current.
- A search with exactly 200 stories no longer says that there are more.
- Cycle y Review leaves out the stories of archived projects.
- The summary no longer tells a story as blocked on the day in which the one it waited for was archived in the evening.
- The summary and Cycle y Review no longer count a step that was undone after the link to its pull request was saved.
- An agent can tell which agent it entered as in any folder: `context` names it also when no project is found.
- A text that is not the address of a repository is refused, instead of being offered as one to create a project with.
- In a narrow window, a long title without spaces on Cycle y Review wraps instead of pushing columns out of view.
- In a narrow window, a long link to a pull request is cut and its field goes under it, instead of covering the label
  **PR**; "Dónde me quedé" wraps on the page of a story instead of widening it; and a panel chosen from the list with
  the keyboard keeps the focus on the title of that panel.
- A title has at most 250 characters, and a description or a note 20,000, from the page, from an agent and from an
  import. A longer one is refused with the limit, and nothing is saved. A text saved longer before stays as it was
  until it is edited. An import of a story past the limit is refused with that story's title.
- `epic:` and `etiqueta:` find an epic or a label whatever the accents, as the words of a search do.
- A search shows a story accepted this week under Current, where the board has it, and not under Done.
- **Dónde me quedé** names the project of the story in My work, and its title when it has no note.
- An open story that waits for another one says its title and leads to it, and not only its number.
- The notice of **Traer lo que cabe** has **Deshacer**, which puts every story back in its place of the Backlog.

### Security

- puma is updated to 8.2.1, because a client that sent its request in very small parts could keep a worker of the server busy
  (GHSA-g9rf-rjhq-wqqj).
- nokogiri is updated to 1.19.8, because markdown written to exhaust the memory of the server could do it
  (GHSA-gqcm-cgjr-rj43).
- Kamal is updated to 2.13.0, because the proxy that it installed could be exhausted by slow connections
  (GHSA-4php-9m4f-pxp7). A server with a proxy older than v0.10.5 needs the action `proxy`, as **Changed** says.

## [0.1.0] - 2026-12-20

The first version: a private tracker for one person, in the manner of Pivotal Tracker. It replaces an experiment in Rust,
kept in the `rust-experiment` tag, and shares no data with it.

### Added

#### The board

- Spaces and projects, each project with its Current, Backlog, Icebox, Done, Bloqueadas, Epics and Etiquetas panels side by side.
- Features, bugs, chores and releases, from Unstarted to Accepted. Accept and Reject belong to the owner, and a
  rejection needs a reason.
- Undo for the last state change or move of a story.
- Stories that open and are edited inside their panel, or on a page of their own.
- Markdown descriptions and notes, tasks, labels, epics and images.
- Blockers, as a sentence or as another story of the same space.
- Selecting several stories to label, put in an epic, move or archive at once.
- Projects that can be paused, or archived and restored.
- Everything from the keyboard, with `?` for the list of keys, and a layout for narrow windows.
- Text that stays on the page, with a retry, when the connection or the server fails.

#### The plan

- A Backlog split into weekly iterations by velocity, which comes from the last three closed weeks that count.
- Releases that say when they would arrive, whether they are late and what holds them.
- Weeks off, which the plan and the velocity skip.
- Which stories change iteration after a move or an estimate.
- The plans of several projects side by side.

#### Following the work

- Mi trabajo, which opens on what needs the owner, and where they left off.
- A summary of any day or week, ready to copy.
- Search in a project, a space or all of them, with `etiqueta:` and `epic:`.

#### Agents

- An MCP server at `/mcp`, so that Claude Code, Codex or agy can read the board and keep it true. See
  [docs/agents.md](docs/agents.md).
- Agents with their own name in the history, and a token for each computer, limited to the whole board, one space or one project.
- Tokens that can only read and leave notes, for an agent that reviews.
- Decisions of the owner that an agent carries out only with the owner's words, as the agent gives them. They stay in the
  history of the story; creating an epic or a project, or adding a repository, keeps none.
- A guide in the page of each agent, with the lines that connect it, how two agents work on one story, and examples of
  instructions.

#### Data and installation

- Import of a GitHub Projects board from a file, and export of the chosen spaces with their images.
- Purge of a story or a whole space, from the server.
- Installation with Kamal and PostgreSQL 19, and a move of the data to another installation. See
  [docs/deploy.md](docs/deploy.md).
- A script that writes an encrypted copy of the database. Nothing runs it for you: each installation schedules its own
  nightly copy and keeps it outside the server.

### Security

- Login with a password or with one GitHub account. While a GitHub account is let in, the password opens nothing.
  An installation must not face the internet with only its password.
- No outbound request, except to GitHub when its login is turned on.
- **Do not go back to code from before this version.** It may not work with this database, because going back does not undo
  the migrations, and it may ignore the limits of a token and open the whole board to it. If you must, first close
  the app to every agent with `bin/rails agents:revoke_tokens`.

[Unreleased]: https://github.com/rodacato/unpivotal/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/rodacato/unpivotal/releases/tag/v0.1.0
