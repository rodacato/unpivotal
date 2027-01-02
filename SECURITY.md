# Security

## Supported versions

Only the latest release gets fixes, in a new version; `main` has them first. unpivotal is self-hosted: the version
that matters is the one on your own installation.

## Reporting a vulnerability

Report it privately: the repository's **Security** tab → **Report a vulnerability**. Please do not open a public
issue or pull request for it.

Say what is affected, how to reproduce it and what an attacker gains. The report stays private until a fix is
published, and the advisory is published with it.

In scope: getting past the login, reading or changing another installation's data, injection, cross-site scripting
or request forgery, and anything that makes the app contact an outside address other than
GitHub during a login. Out of scope: what needs access to
the host that the owner already controls.

## Never in this repository

- Credentials, keys or `.env` files. `.gitignore` covers them, gitleaks checks every pull request, and GitHub refuses
  a push that holds a known kind of secret.
- Real projects, people, employers or clients. `bin/check-private-words` refuses a push that names one from the
  owner's own list.
- Backups or exports.

The password in `db/seeds.rb` is invented and is not a secret. It works in development, and in an installation that was
created with `DEMO_DATA=1`, which is why that one must hold no real data.
