# Install it on a server

unpivotal runs on any Linux server with Docker. [Kamal](https://kamal-deploy.org) installs it there from GitHub
Actions, with its own PostgreSQL. It sends no mail, calls no other service and needs no account anywhere else.

## What the server must provide

This repository cannot do these for you. Have the first three before real data goes in.

1. **An identity check in front of the app.** It holds one person's notes behind one password. Put it behind something
   that asks who you are first, such as Cloudflare Access or a private network. Do not publish it with only its login.
2. **HTTPS that ends before the app.** The app and Kamal's proxy speak plain HTTP on port 80 and trust what is in front
   of them. Close ports 80 and 443 to the internet, or anybody can go around that check. Whatever is in front must not
   add scripts to the pages: the app refuses them.
3. **A copy of the database every night, encrypted and kept outside the server.** The database is the container
   `unpivotal-postgres`, and everything is in it: the app writes no other file worth keeping. Restore one copy before
   trusting it. A story deleted for good stays in the copies until they expire, so how long you keep them decides how
   long that is.
4. **A `deploy` user** that accepts your SSH key and may use Docker.

## What GitHub needs

Create the environment `production` in **Settings → Environments** and allow only the branch `production` to use it.

| Name | Kind | Value |
|---|---|---|
| `HOST_IP` | Secret | Address of the server. A secret because Kamal prints it, and the logs of a public repository are public |
| `SSH_PRIVATE_KEY` | Secret | Private half of the key that `deploy` accepts |
| `SECRET_KEY_BASE` | Secret | `openssl rand -hex 64` |
| `POSTGRES_PASSWORD` | Secret | `openssl rand -hex 32`. PostgreSQL reads it only when the database is created |
| `APP_HOST` | Variable | The address without `https://`, as in `unpivotal.example.com`. The app answers to no other |
| `OWNER_TIME_ZONE` | Variable, optional | Decides when a day and a week begin. `America/Mexico_City` when missing |

## The first time

1. Point the branch at a commit of `main`. This already deploys, and fails because the server has nothing yet:
   `git push origin main:production`
2. **Actions → CD · Deploy → Run workflow**, on the branch `production`, with the action `setup`. It installs Kamal's
   proxy, the database and the app, which starts empty.
3. Create the owner from your computer. It asks for the password twice and shows nothing:
   `bin/kamal password`
4. Open the address. You should meet the identity check first and the login after it.

`bin/kamal` reads its values from your shell. For these commands, `GITHUB_REPOSITORY`, `HOST_IP` and `APP_HOST` are
enough.

## Every time after that

```bash
git fetch origin && git push origin origin/main:production
```

Only a commit that is already on `main` deploys. The new version takes the traffic when it answers; if it does not, the
old one stays.

| Command | Does |
|---|---|
| `bin/kamal app logs -f` | Follow the log |
| `bin/kamal password` | Change the password, which ends every session |
| `bin/kamal sign-out` | End every session |
| `bin/kamal app exec --reuse --interactive 'bin/rails purge:story STORY=142'` | Delete a story for good |
| `bin/kamal app versions`, `bin/kamal rollback VERSION` | Go back to an earlier version. It does not undo migrations |

## Bring your data from another installation

It moves the spaces, projects and stories with their history and numbers. The owner and the password stay behind. Both
installations must be on the same version, and the new one must be empty. It goes straight from one to the other,
without leaving a file:

```bash
docker exec OLD_CONTAINER bin/move-data out unpivotal_development \
  | ssh deploy@SERVER 'docker exec -i $(docker ps -q --filter label=service=unpivotal --filter label=role=web) bin/move-data in'
```

Each side prints how many rows it has, and they must match. If anything fails, nothing is saved.
