# Let your agents keep the board

Claude Code, Codex and agy can read the board and keep it true while they work. Why it is like this is in
[ADR 0005](adr/0005-agents.md).

## Once

1. In **Ajustes de la cuenta → Equipo**, add an agent: `claude`, for example. Its handle stays in the history and cannot change. If you
   want Claude to write and also to review, add two, as `claude` and `claude-revisor`.
2. Create a token for each computer, and choose what it opens: the whole board, one space or one project. It is shown once.
   Keep it as a password. In a devcontainer, give it only its project: if it leaks, it opens that and nothing else. To change
   what a token opens, revoke it and create another. Then mark what it can do besides reading: **Trabajar historias** for one
   that does the work, which includes the rest. For an agent that only reviews, mark
   **Dejar notas** and **Reportar bugs**: it leaves its notes and reports bugs into the Icebox, and cannot move or accept anything,
   whatever it is told.
3. In **Ajustes del proyecto** of each one, write its repositories, one for each line. That is how an agent finds the project where it works.

## In each computer

Put the token in the environment as `UNPIVOTAL_TOKEN`, from wherever you keep your passwords, and connect the agent:

```bash
claude mcp add --transport http --scope user unpivotal https://APP_HOST/mcp --header 'Authorization: Bearer ${UNPIVOTAL_TOKEN}'
codex mcp add unpivotal --url https://APP_HOST/mcp --bearer-token-env-var UNPIVOTAL_TOKEN
```

The single quotes matter: with them Claude Code keeps the name of the variable and not the token. agy takes the same address with
`agy mcp add --header "Authorization: Bearer TOKEN" unpivotal https://APP_HOST/mcp`, which does write the token in its
settings.

Then add this to the instructions that the agent reads in the repositories whose work you plan here, and not in those of an
employer that has not allowed it: there the agent would send the address of the repository to your server. Without it, Codex
connects but does not think of the board by itself:

```
Before you start a task in a repository, call `context` of the unpivotal MCP server and follow its instructions.
```

The agent asks for your permission as its own settings say. To let it work without asking, allow the tools of `unpivotal` there.

The page of each agent, in **Ajustes de la cuenta → Equipo**, has these lines with the address of your installation, ready to copy.

## Two agents in one story

One session writes the code and another reviews it, and the history tells them apart because each one has its own token:

1. Add a second agent, such as `claude-qa`, and create its token in **its** page with **Dejar notas** and **Reportar bugs**. A token created in the
   page of the first agent signs as the first.
2. Keep each token in its own variable. The first line asks for the token without showing it, and lasts as long as that terminal.
   The connection is one, and each session gets the token that it enters with:

   ```bash
   printf 'Pega el token y da Enter: '; read -rs UNPIVOTAL_TOKEN_CLAUDE_QA; echo
   UNPIVOTAL_TOKEN="$UNPIVOTAL_TOKEN_CLAUDE_QA" claude
   ```

3. Ask it which agent it entered as. It has to say `claude-qa`.
4. The first agent takes the story to Finished: its pull request exists, open or merged, and its link is in the story
   (`link_pull_request`). You merge when it suits you, and when you deploy you deliver the Finished stories that go in that
   deploy, yourself or by asking an agent. The second one checks what is
   Delivered, however it got there, on its own computer with the merged code and invented data, never on production. It leaves a note
   in each story, with its result (`passes`, `fails` or `incomplete`), and reports each bug it found outside them into the Icebox.
   Cycle y Review lists what waits in Delivered with that result, and the row of each story says it too. You read the notes, and
   accept or reject.

What the second agent checks is in its own instructions, outside the app, so it can as well be a product owner that reads new stories. The
page of the agent has an example of both.

## A panel of your own

A status line, a terminal panel or any program can show your work without opening the browser. Give it an agent of its own and
a token with no box marked, which only reads, and ask for `my_work`: the stories in progress or blocked of every project that
the token reaches, each with its project and the address of its page. One request is enough, without starting a session:

```bash
curl -s https://APP_HOST/mcp -H "Authorization: Bearer $UNPIVOTAL_TOKEN_PANEL" \
  -H 'Content-Type: application/json' -H 'Accept: application/json, text/event-stream' \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"my_work","arguments":{}}}'
```

The stories come as JSON inside `result.content[0].text`. A token with any box marked does not have this tool, so an
agent that writes code or reviews has to name each project.

For one project, the same token has `project_numbers`, with `{"repository":"https://github.com/you/your-repo"}` or
`{"project":"Name"}` as its arguments. It gives the velocity, the points accepted and open this week and how many more fit, since when
each delivered story waits for you, the address of the project, and its mark: the letters, the color and, with a logo, its
`logo_version`. Add `"logo":true` to receive the image too, as the first part of `content`; ask for it again only when that
version changes.

What else a panel needs to know:

- **The page of any story** is the `url` of its project followed by `/stories/` and its number, whatever its state or list.
  Opening it takes the owner's session in that browser.
- **`review`**, in each story of `waiting_for_the_owner`, is the latest result given after its last delivery: `passes`, `fails` or
  `incomplete`. Without one, the key is not there. It comes from any agent whose role is to review.
- **A whole list** comes from `list_stories`, 100 at a time. `context` gives only the next five of the Backlog, and how many more there are.
- **`label:` in `search`** takes the whole name of a label: `label:pay` does not find `payments`.

## What to expect

| It does on its own | Only when you ask | Never |
|---|---|---|
| Finds the story or creates it, estimates it, and takes it to Finished with a note | Deliver what a deploy ships, reject, undo (not a change of type) | Accept a story, delete for good, export, import |
| Finishes a chore, which waits in Delivered for you, labels, and puts a story in an epic that exists | Order, archive, restore, change the points that a story has | Spaces, tokens, the login |
| Writes down what it learned, as a short lesson of the project | Create an epic or a project, or add a repository to one | Take off the mark of a lesson |

To ask is to say it: "rechaza la 142, falta el recibo", "manda eso al Icebox". The agent copies your words, and the history of the story shows them.
They are what the agent says that you said, so read them if something looks odd. To be asked before each one, leave the tools `deliver`,
`reject`, `undo`, `move`, `archive`, `restore`, `create_epic`, `create_project` and `link_repository` out of those that your agent may use without permission.

An agent that edits a title or a description replaces it whole. The text that was there stays in the history of the story, where
**Restaurar** brings it back. So a password or a private text that an agent takes out of a story is still there, in the export and in
the copies: change the password, and purge the story if the text has to go.

An agent sees the images of a story too: `read_story` lists them, and `read_image` shows one when it asks. Like every text it
reads, an image reaches whoever runs its model, with what a photo carries inside, such as where it was taken. Keep out of
the board a picture that should not leave your computer. An image over 3.75 MB is too large for a model, and the agent is
told so.

An agent writes in the language that the settings of the project give, Spanish unless you change it there. Code, commands and
technical names stay as they are, and changing the language translates nothing that is already on the board.

Mark a project of your job as **Confidencial** in its settings, and `context` asks every agent to write no data of clients or people,
credentials, code, traces or internal addresses in it. It is a request that an agent can ignore, and one that never calls
`context` does not receive it. Whether your employer allows notes of your work here is still yours to know.

The board, the notes and the summary name the agent. The model is in the history of each story, as declared, because only the
agent knows it and nobody can check it.

## If something goes wrong

| | |
|---|---|
| You lost a computer | **Ajustes de la cuenta → Equipo →** the agent **→ Revocar** |
| One agent makes a mess | **Apagar agente**. Its history stays |
| Close it to all of them | `bin/rails agents:revoke_tokens` |
| It answers 401 | The token was revoked, the agent is off, or the variable is empty |
| It says that no project that this token reaches has that repository | The token opens another space or project. Give it one that reaches this one |
| It says that the project is archived | Restore it in **Ajustes de la cuenta**, or let the agent go on without the board |
| It says that no project has that repository | It offers to link it to a project, create one, import its GitHub Project or bring a list of pending work. Or write it yourself in the settings of the project |
