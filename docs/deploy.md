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
| `LOGIN_GITHUB_ID` | Variable, optional | Client ID of your OAuth app, for the login with GitHub |
| `LOGIN_GITHUB_SECRET` | Secret, optional | Its client secret. The two go together |
| `OWNER_TIME_ZONE` | Variable, optional | Decides when a day and a week begin. `America/Mexico_City` when missing |

## The first time

1. Point the branch at a commit of `main`. This already deploys, and fails because the server has nothing yet:
   `git push origin main:production`
2. **Actions → CD · Deploy → Run workflow**, on the branch `production`, with the action `setup`. It installs Kamal's
   proxy, the database and the app, which starts empty.
3. Open the address. After the identity check, if you have one, a new installation asks for a code that only its server
   knows. Get it from your computer:
   `bin/kamal setup-code`
4. With that code, connect your GitHub account, or choose a password if the [login with GitHub](#log-in-with-github) is
   off. The page closes once somebody can enter.

`bin/kamal` reads its values from your shell. For these commands, `GITHUB_REPOSITORY`, `HOST_IP` and `APP_HOST` are
enough.

## Log in with GitHub

It takes the place of the password: while it is on, or while an account is let in, the password opens nothing.

1. Create an OAuth app in **GitHub → Settings → Developer settings → OAuth Apps**. Its callback address is
   `https://APP_HOST/auth/github/callback`.
2. Save its two values in the environment `production`, and deploy. Set only one and the deploy stops.
3. Open the app. It asks for the code of `bin/kamal setup-code` and then for your account, also if you had a password or were
   already in.

One account enters, and no other. To change it, name another on the server by its number, which is the `id` in
`https://api.github.com/users/YOUR_NAME`, because a name can change hands. It ends every session:
`bin/kamal app exec --reuse 'bin/rails owner:github ID=1234567'`

The app asks GitHub only who you are: it gets no permission over your repositories, and keeps nothing but that number.

If you lose that account, let another one in with the same command. To go back to the password, delete the two values,
deploy, and then run `bin/kamal password`, which also forgets the account. Run it with GitHub still on and the first setup
opens again, with a new code.

## Every time after that

```bash
git fetch origin && git push origin origin/main:production
```

Only a commit that is already on `main` deploys. The new version takes the traffic when it answers; if it does not, the
old one stays.

| Command | Does |
|---|---|
| `bin/kamal app logs -f` | Follow the log |
| `bin/kamal setup-code` | Show the code that a new installation asks for |
| `bin/kamal password` | Change the password, which ends every session and forgets the GitHub account |
| `bin/kamal sign-out` | End every session |
| `bin/kamal app exec --reuse --interactive 'bin/rails purge:story STORY=142'` | Delete a story for good |
| `bin/kamal app versions`, `bin/kamal rollback VERSION` | Go back to an earlier version. It does not undo migrations |

A rollback starts the app with the values of your shell, so it also needs the secrets and, if you use it, the two of the
login with GitHub. A version from before that login knows only the password: put an identity check in front first.

## Bring your data from another installation

It moves the spaces, projects and stories with their history and numbers. The owner, the password and the GitHub account stay behind. Both
installations must be on the same version, and the new one must be empty. It goes straight from one to the other,
without leaving a file:

```bash
docker exec OLD_CONTAINER bin/move-data out unpivotal_development \
  | ssh deploy@SERVER 'docker exec -i $(docker ps -q --filter label=service=unpivotal --filter label=role=web) bin/move-data in'
```

Each side prints how many rows it has, and they must match. If anything fails, nothing is saved.
