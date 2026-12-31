# unpivotal

A private tracker for one person and their coding agents, in the manner of Pivotal Tracker. The agents do the work and
keep the board true; only the owner accepts it.

![A project in unpivotal: this week's stories, one of them waiting for Accept or Reject, the backlog split into weeks, and the ideas in the Icebox](docs/images/board.png)

*The data is invented.*

## Why it exists

I grew up on Pivotal Tracker and never forgot how simple it was. Years later I had more projects than ever, agents that
get a lot done in a day, and nowhere good to keep it all in order.

GitHub Issues worked at first. But my repos are public, so I had to watch what I wrote: a security problem needs other
care, and some ideas are not ready for anyone to read. I added GitHub Projects, and keeping both turned into more
bureaucracy than fun. Jira is a juggernaut for one person. And on a tight budget, I would rather spend on servers and LLMs
than on a tracker.

So I built the one I remembered. It helps me organize ideas, plan what comes next and notice where the time goes. It also
feels natural to talk about with an agent. I gave up having somebody to call when it breaks. In exchange the code is
mine, and I can shape it around how I work.

It is very new: I use it for my own projects, and it still changes often.

## How it works

- **One ordered list for each project.** Position is the only priority. There are no priority fields to argue with.
- **Weeks come from what you really finish.** Your velocity splits the backlog into weeks, so you see when something
  would be ready without promising a date.
- **A story has a clear path:** Unstarted, Started, Finished, Delivered, Accepted. If something is missing, you reject it and
  say what.
- **Everything in one place.** My work shows what needs you across all your projects, and the summary tells what happened
  yesterday or this week.

## Working with agents

Claude Code, Codex and agy connect over MCP, each with its own name and token. The history says who did what.

| An agent | You |
|---|---|
| Takes a story, does the work and leaves a note of what changed and how it checked it | Decide the order of the plan, and what stays in it |
| Creates stories, reports bugs and says what is blocked | Read the note and try the work |
| Leaves lessons, so the next session does not repeat a mistake | **Accept it.** No agent can, not even if you ask |

An agent can reject, undo or reorder for you when you ask, and the history keeps the words it says you used. A chore has
nothing to deploy, so yours closes when you finish it, and one that an agent finishes still waits for you.

[docs/agents.md](docs/agents.md) has how to connect them and what each one may do.

## What it is not

It is not for teams: there is one owner, with no assignees and no accounts for other people. There is no hosted version
either, so you run your own.

## Run it

1. Open the folder in VS Code and choose **Dev Containers: Reopen in Container**. It prepares the database.
   [.devcontainer/README.md](.devcontainer/README.md) has the details.
2. In a container terminal, run `bin/dev` and open <http://localhost:4300>.
3. Log in with the development password, which is in [db/seeds.rb](db/seeds.rb).

The interface is in Mexican Spanish, and in English if you choose it in the settings of the account.

To install it on a server, [docs/deploy.md](docs/deploy.md) has what the server must provide, the values to fill in and the
first deploy.

## Commands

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

## Before the first push

Write in `.git/private-words` the names that must never be published, one per line: employer, clients,
people. Git does not track that file. Without it, every push is refused.

## Learn more

- [docs/SPEC.md](docs/SPEC.md): what it does, its words and its rules, and the phase in progress.
- [design/north-star](design/north-star/README.md): how it looks.
- [CHANGELOG.md](CHANGELOG.md): what each version brings.
- [CONTRIBUTING.md](CONTRIBUTING.md): how to propose a change and how a version is released.

## License

[MIT](LICENSE)
