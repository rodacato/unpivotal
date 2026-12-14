# unpivotal

A private tracker for one person, in the manner of Pivotal Tracker: an ordered Backlog that velocity splits
into weeks, and an Accept or Reject that only the owner gives.

It is being built in phases. What it does and in which order is in [docs/SPEC.md](docs/SPEC.md); how it
looks is in [design/north-star](design/north-star/README.md).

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
| `bin/rails purge:story STORY=142`, `bin/rails purge:space SPACE=Personal` | Delete one for good, with its history, after asking for its name |
| `bin/rails owner:password` | Create the owner or change the password |
| `bin/rails owner:sign_out_everywhere` | End every session |

## Before the first push

Write in `.git/private-words` the names that must never be published, one per line: employer, clients,
people. Git does not track that file. Without it, every push is refused.
