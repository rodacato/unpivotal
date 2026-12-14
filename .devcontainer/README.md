# Devcontainer

How credentials reach this container, what survives a rebuild, and how to open it. For getting the app running, see the [README](../README.md#run-it).

## Host requirements

- **Docker** with Compose **2.24 or later** — the optional `env_file` entries need it.
- **VS Code** with the **Dev Containers** extension.
- **A GitHub token scoped to this repository** — optional, for `gh` inside the container: a
  fine-grained personal access token with only this repository selected and an expiry. The
  container never inherits the host's own `gh` login.
- **An SSH agent with your key loaded** — only to push over SSH. `ssh-add -l` on the host should list it.

## What the container inherits

| Credential | How it arrives | Survives a rebuild? |
|---|---|---|
| `git push` / `git pull` over SSH | VS Code forwards the host's SSH agent (`SSH_AUTH_SOCK`) | Yes |
| `gh` CLI | Not inherited. You log it in from the host with the scoped token (First open, step 3) | **No** — log in again after a rebuild |
| `GITHUB_REPOSITORY`, `GITHUB_REPOSITORY_OWNER`, `GITHUB_ACTOR` | `initialize.sh` derives them from the `origin` remote | Yes |
| Git author name and email | VS Code copies the host's `~/.gitconfig` | Yes |
| AI coding agents (Claude Code, Codex…) | Not part of this devcontainer: install and log in the one you use, from the host or inside | Only if its home is kept outside the container layer |
| Production secrets | Not inherited, by design | **No** |

`initializeCommand` runs `initialize.sh` **on the host** before every start. It writes
`.devcontainer/.host.env` (mode 600, gitignored) with no credential in it, and always exits 0,
so a host without `git` still opens the container. Compose loads it as an optional environment file.

Environment files are read when the container is **created**. Reopening an existing container
keeps the old values; **Dev Containers: Rebuild Container** picks up new ones.

## First open

1. On the host, optionally: `ssh-add` your key.
2. Open the folder in VS Code and run **Dev Containers: Reopen in Container**. `post-create.sh`
   installs the gems, prepares the databases and installs the pre-push check.
3. For `gh`, on the host, from this folder, with the scoped token in `$TOKEN`:
   ```bash
   printf '%s\n' "$TOKEN" | docker exec -i -u vscode \
     "$(docker ps -q --filter label=devcontainer.local_folder="$PWD")" \
     gh auth login -h github.com --with-token
   ```
   The token goes through stdin, never an argument or an environment variable. A rebuild drops the
   login; run it again.
4. Check, in a container terminal:
   ```bash
   gh auth status          # logged in, after step 3
   env | grep ^GITHUB_     # the three derived values
   ```

## Keep your data after a new major version of PostgreSQL

The rebuilt container starts on a new volume with invented data. What you had stays in the old volume, so do this before
deleting it or using `bin/move-data`. On the host, after the rebuild, from version 17 to 19:

```bash
docker run -d --name unpivotal-old-db -v unpivotal_devcontainer_postgres_data:/var/lib/postgresql/data postgres:17
until docker exec unpivotal-old-db pg_isready -h localhost -U postgres; do sleep 1; done
docker exec unpivotal-old-db pg_dump -U postgres --format=custom unpivotal_development \
  | docker exec -i unpivotal_devcontainer-db-1 pg_restore -U postgres --clean --if-exists --exit-on-error \
      --single-transaction -d unpivotal_development
docker rm -f unpivotal-old-db
```

It replaces what the new database has. Then run `bin/rails db:prepare` in the container.

## Deploy tooling from the container

This repo has no deploy tooling yet.

## Security model

- **The devcontainer's own files carry no credential.** `.host.env` holds only the three
  `GITHUB_*` values; nothing in `devcontainer.json` or Compose holds a token.
- **The SSH agent is the widest exposure.** While VS Code forwards it, any process in the container —
  extensions, AI agents, gem install scripts — can push to every repository your key reaches. They
  cannot copy the key. Load one only when you need to push from inside, or push from the host.
- **The token you log `gh` in with can be read.** `gh` stores it in plain text in
  `~/.config/gh/hosts.yml`, since the container has no keyring. Scoped to this one repository and with
  an expiry, a leaked token reaches nothing else.
- **Never pass it as `GH_TOKEN`** in the Compose environment: an environment
  variable beats the stored login, shows up in `docker inspect`, and survives in the container's
  configuration.
- **GitHub Projects owned by a user account are out of reach for fine-grained tokens.** If you
  work a board from here, use a separate classic token with only `project`, `read:org` and
  `read:discussion` for it, never a wider one.
- **In Codespaces**, Codespaces provides its own `GITHUB_TOKEN`; step 3 is not needed.

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `gh` asks you to log in | The container was rebuilt, or step 3 of First open never ran | Step 3, on the host |
| `gh` answers `Bad credentials`, or 403/404 on another repository | The token expired — or it is scoped to this repository, by design | A new token; another repository gets its own |
| `ssh-add -l` says it cannot connect to the agent, or SSH fails with `Permission denied (publickey)` | The agent is forwarded only to processes VS Code starts; `docker exec` and outside terminals have no `SSH_AUTH_SOCK`, and the host agent may hold no key | Use a VS Code terminal; on the host, `ssh-add` your key |
