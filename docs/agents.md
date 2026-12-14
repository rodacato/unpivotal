# Let your agents keep the board

Claude Code, Codex and agy can read the board and keep it true while they work. Why it is like this is in
[ADR 0005](adr/0005-agents.md).

## Once

1. In **Ajustes → Equipo**, add an agent: `claude`, for example. Its handle stays in the history and cannot change. If you
   want Claude to write and also to review, add two, as `claude` and `claude-revisor`.
2. Create a token for each computer. It is shown once. Keep it as a password, because it opens every space.
3. In **Ajustes** of each project, write its repository. That is how an agent finds the project where it works.

## In each computer

Put the token in the environment as `UNPIVOTAL_TOKEN`, from wherever you keep your passwords, and connect the agent:

```bash
claude mcp add --transport http --scope user unpivotal https://APP_HOST/mcp --header 'Authorization: Bearer ${UNPIVOTAL_TOKEN}'
codex mcp add unpivotal --url https://APP_HOST/mcp --bearer-token-env-var UNPIVOTAL_TOKEN
```

The single quotes matter: with them Claude Code keeps the name of the variable and not the token. Two agents in the same
computer need two variables, one for each token. agy takes the same address with
`agy mcp add --header "Authorization: Bearer TOKEN" unpivotal https://APP_HOST/mcp`, which does write the token in its
settings.

Then add this to the instructions that the agent reads in every session, such as `~/.claude/CLAUDE.md` or
`~/.codex/AGENTS.md`. Without it, Codex connects but does not think of the board by itself:

```
Before you start a task in a repository, call `context` of the unpivotal MCP server and follow its instructions.
```

The agent asks for your permission as its own settings say. To let it work without asking, allow the tools of `unpivotal` there.

## What to expect

| It does on its own | It leaves for you |
|---|---|
| Finds the story or creates it, estimates it, and takes it to Delivered with a note | Accept and Reject |
| Finishes a chore | Order, archive, change the points that you gave |
| Writes down what it learned, as a lesson of the project | Taking off the mark of a lesson that is not one |

The board, the notes and the summary name the agent. The model is in the history of each story, as declared, because only the
agent knows it and nobody can check it.

## If something goes wrong

| | |
|---|---|
| You lost a computer | **Ajustes → Equipo →** the agent **→ Revocar** |
| One agent makes a mess | **Apagar agente**. Its history stays |
| Close it to all of them | `bin/rails agents:revoke_tokens` |
| It answers 401 | The token was revoked, the agent is off, or the variable is empty |
| It says that no project has that repository | Write it in the settings of the project |
