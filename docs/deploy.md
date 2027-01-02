# Install it on a server

unpivotal runs on any Linux server with Docker. [Kamal](https://kamal-deploy.org) installs it there from GitHub
Actions, with its own PostgreSQL. It sends no mail, and calls another service only if you turn on the login with GitHub.

## What the server must provide

This repository cannot do these for you. Have the first three before real data goes in.

1. **Something that asks who you are.** One of these two, or both:
   - *An identity check in front of the app,* such as Cloudflare Access or a private network. Nobody reaches the app
     without passing it, not even somebody who knows of a defect in it.
   - *The [login with GitHub](#log-in-with-github).* Anybody can open the login page, so keep the installation up to date
     and protect that GitHub account with two factors.

   Do not publish it with only its password.
2. **HTTPS that ends before the app.** The app and Kamal's proxy speak plain HTTP on port 80 and trust what is in front
   of them. Close ports 80 and 443 to the internet, or anybody can go around it; a tunnel such as `cloudflared` needs
   neither. Whatever is in front must not
   add scripts to the pages: the app refuses them.
3. **A copy of the database every night, encrypted and kept outside the server.** The database is the container
   `unpivotal-postgres`, and everything is in it, the images of the stories too: the app writes no other file worth
   keeping. Images make the copy grow, so watch how long it takes and how much it weighs. Restore one copy before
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
| `LOGIN_GITHUB_ID` | Variable, optional | Client ID of your OAuth app, for the login with GitHub |
| `LOGIN_GITHUB_SECRET` | Secret, optional | Its client secret. The two go together |
| `OWNER_TIME_ZONE` | Variable, optional | Decides when a day and a week begin. `America/Mexico_City` when missing |
| `DEMO_DATA` | Variable, optional | `1` fills a new installation with invented projects, [to look around](#look-around-with-invented-data) |

## The first time

1. Point the branch at a commit of `main`. This already deploys, and fails because the server has nothing yet:
   `git push origin main:production`
2. **Actions → CD · Deploy → Run workflow**, on the branch `production`, with the action `setup`. It installs Kamal's
   proxy, the database and the app, which starts empty.
3. Open the address right away. A new installation asks you to connect your GitHub account, or to choose a password if the
   [login with GitHub](#log-in-with-github) is off. Whoever does it first keeps the app, so without an identity check in
   front do not leave it for later, and do it before bringing data from another installation.

`bin/kamal` reads its values from your shell. For these commands, `GITHUB_REPOSITORY`, `HOST_IP` and `APP_HOST` are
enough.

## Look around with invented data

Set `DEMO_DATA` to `1` before the first deploy, and the app starts with a few projects and an owner instead of empty.

The password is the one for development, in [db/seeds.rb](../db/seeds.rb), and **anybody can read it there**. So keep no real
data in that installation, and put an identity check in front of it or turn on the login with GitHub
[before the first deploy](#what-the-server-must-provide): whoever gets in can also create tokens for agents.

Delete the variable once the app has started. It acts only when the database is created, but it would do it again on any new,
empty database, such as the one of a [new major version of PostgreSQL](#move-to-a-new-major-version-of-postgresql).

With the login with GitHub on, that password opens nothing: let your account in with
`bin/kamal app exec --reuse 'bin/rails owner:github ID=1234567'`.

If the first start was cut short, the app opens its first setup instead. Do not finish it: run
`bin/kamal app exec --reuse 'bin/rails db:seed'`.

To start for real, in this order, so that neither the public password nor a session of the demo survives:

1. On the server, stop the app and delete the invented database:
   ```bash
   docker stop $(docker ps -q --filter label=service=unpivotal --filter label=role=web)
   docker exec unpivotal-postgres dropdb -U unpivotal unpivotal_production
   ```
2. Make sure that the variable `DEMO_DATA` is gone, save a new `SECRET_KEY_BASE`, and run **Actions → CD · Deploy → Run workflow**, on the
   branch `production`, with the action `deploy`. It creates an empty database.
3. Open the address right away and finish the first setup, as in [the first time](#the-first-time). If it asks for a
   password instead of offering you one to choose, the variable was still there: start again.

## Log in with GitHub

It takes the place of the password: while it is on, or while an account is let in, the password opens nothing.

1. Create an OAuth app in **GitHub → Settings → Developer settings → OAuth Apps**. Its callback address is
   `https://APP_HOST/auth/github/callback`.
2. Save its two values in the environment `production`, and deploy. Set only one and the deploy stops.
3. In a new installation, open the app and connect your account. In one that already has an owner, let your account in from
   the server, as the next paragraph says.

One account enters, and no other. To name it on the server, the first time or to change it, use its number, which is the `id` in
`https://api.github.com/users/YOUR_NAME`, because a name can change hands. It ends every session:
`bin/kamal app exec --reuse 'bin/rails owner:github ID=1234567'`

The app asks GitHub only who you are: it gets no permission over your repositories, and keeps nothing but that number.

If you lose that account, let another one in with the same command. To go back to the password, delete the two values,
deploy, and then run `bin/kamal password`, which also forgets the account.

## Let your agents in

They enter by `https://APP_HOST/mcp`, each one with its own token, as [the guide for agents](agents.md) says. An identity check in
front of the app stops them, because they cannot answer it: let that one address pass, and no other. From then on the token
is its only lock.

## Every time after that

```bash
git fetch origin && git push origin origin/main:production
```

Only a commit that is already on `main` deploys. The new version takes the traffic when it answers; if it does not, the
old one stays.

| Command | Does |
|---|---|
| `bin/kamal app logs -f` | Follow the log |
| `bin/kamal password` | Change the password, which ends every session and forgets the GitHub account. Refused while the login with GitHub is on |
| `bin/kamal sign-out` | End every session |
| `bin/kamal app exec --reuse 'bin/rails agents:revoke_tokens'` | Close the app to every agent. If you think that somebody entered, run it too: ending the sessions does not close the tokens |
| `bin/kamal app exec --reuse --interactive 'bin/rails purge:story PROJECT=Personal/unpivotal STORY=142'` | Delete a story for good |
| `bin/kamal proxy details` | See Kamal's proxy on the server |
| `bin/kamal app versions`, `bin/kamal rollback VERSION` | Go back to an earlier version. It does not undo migrations |

If a deploy stops because kamal-proxy is too old, run **Actions → CD · Deploy → Run workflow**, on the branch `production`,
with the action `proxy`, and then `deploy`. It interrupts the app for a moment. `bin/kamal proxy reboot` does not work from your
shell: it logs in to the registry, and only the workflow has that password.

A rollback starts the app with the values of your shell, so it also needs the secrets and, if you use it, the two of the
login with GitHub. A version from before that login knows only the password: put an identity check in front first.

## Move to a new major version of PostgreSQL

A deploy never touches the database container. When `config/deploy.yml` names a new major version, move the data by hand.
The app is down meanwhile, and must stay down until the data is back: with an empty database, whoever opens it first keeps it.

1. Deploy the commit that names the new version. The app works with both.
2. On the server, stop the app and save a copy. The last line prints how much there is:
   ```bash
   umask 077
   docker stop $(docker ps -q --filter label=service=unpivotal --filter label=role=web)
   docker exec unpivotal-postgres pg_dump -U unpivotal --format=custom unpivotal_production > move.dump
   docker exec unpivotal-postgres psql -U unpivotal unpivotal_production -Atc "select (select count(*) from stories), (select count(*) from events), (select count(*) from owners)"
   ```
3. **Actions → CD · Deploy → Run workflow**, on the branch `production`, with the action `database`. It creates the new
   container on a new, empty folder. The old folder stays as it was.
4. On the server, bring the data in, and compare the numbers:
   ```bash
   docker exec -i unpivotal-postgres pg_restore -U unpivotal --exit-on-error --single-transaction -d unpivotal_production < move.dump
   docker exec unpivotal-postgres vacuumdb -U unpivotal --analyze-only unpivotal_production
   docker exec unpivotal-postgres psql -U unpivotal unpivotal_production -Atc "select (select count(*) from stories), (select count(*) from events), (select count(*) from owners)"
   ```
5. If they match, start the app:
   `docker start $(docker ps -aq --filter label=service=unpivotal --filter label=role=web | head -1)`
6. `move.dump` is not encrypted: delete it. Delete the old folder, inside `unpivotal-postgres`, after a nightly copy of the
   new database has been restored somewhere.

Do not deploy between steps 2 and 5: a deploy starts the app.

To go back before step 6, keep the app from ever starting on an empty database:

1. On the server, stop the app as in step 2, and then the database: `docker stop unpivotal-postgres`.
2. Revert the commit that names the new version and push it to `production`. This deploy fails, because there is no database.
3. Run the action `database`, and then `deploy`. It opens the old folder, without what you wrote since.

## Bring your data from another installation

It moves the spaces, projects and stories with their history and numbers. The owner, the password, the GitHub account and the agents with
their tokens stay behind. Add each agent again with the same handle. Both
installations must be on the same version, and the new one must be empty and already have its owner. It goes straight from one to the other,
without leaving a file:

```bash
docker exec OLD_CONTAINER bin/move-data out unpivotal_development \
  | ssh deploy@SERVER 'docker exec -i $(docker ps -q --filter label=service=unpivotal --filter label=role=web) bin/move-data in'
```

Each side prints how many rows it has, and they must match. If anything fails, nothing is saved.
