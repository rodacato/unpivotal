# unpivotal

A private tracker for one person, in the manner of Pivotal Tracker: an ordered Backlog that velocity splits
into weeks, and an Accept or Reject that only the owner gives.

It is being built in phases. What it does and in which order is in [docs/SPEC.md](docs/SPEC.md); how it
looks is in [design/north-star](design/north-star/README.md).
What each version brings is in [CHANGELOG.md](CHANGELOG.md).

## Run it

1. Open the folder in VS Code and choose **Dev Containers: Reopen in Container**. It prepares the database.
   [.devcontainer/README.md](.devcontainer/README.md) has the details.
2. In a container terminal, run `bin/dev` and open <http://localhost:4300>.
3. Log in with the development password, which is in [db/seeds.rb](db/seeds.rb).

| Command | Does |
|---|---|
| `bin/ci` | Everything that must pass: style, security, tests and the checks below |
| `bin/check-domain` | Proves that the rules and the use cases need no Rails and no database |
| `bin/check-private-words` | Refuses a push that holds a word from your private list |
| `bin/backup`, `bin/backup-drill` | Write an encrypted copy; prove that one can be restored |
| `bin/check-image` | Builds the image for production and starts it from nothing. It needs Docker, so run it outside the container |
| `bin/move-data`, `bin/move-data-drill` | Move everything but the password to a new installation; prove that it arrives |
| `bin/rails purge:story PROJECT=Personal/unpivotal STORY=142`, `bin/rails purge:space SPACE=Personal` | Delete one for good, with its history, after asking for its name |
| `bin/rails owner:password` | Create the owner or change the password |
| `bin/rails owner:github ID=1234567` | Let one GitHub account in, when the [login with GitHub](docs/deploy.md#log-in-with-github) is on |
| `bin/rails owner:sign_out_everywhere` | End every session |
| `bin/rails agents:revoke_tokens` | Close the app to every agent |

## Install it on a server

[docs/deploy.md](docs/deploy.md) has what the server must provide, the values to fill in and the first deploy.

## Let your agents keep the board

[docs/agents.md](docs/agents.md) has how to connect Claude Code, Codex or agy, and what each one may do.

## Before the first push

Write in `.git/private-words` the names that must never be published, one per line: employer, clients,
people. Git does not track that file. Without it, every push is refused.

## Contribute

[CONTRIBUTING.md](CONTRIBUTING.md) has how to propose a change and how a version is released.

## License

[MIT](LICENSE)
