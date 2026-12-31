# AGENTS.md

Instructions for any agent or contributor working in this repo.

## What this is

unpivotal is a private tracker for one person, in the manner of Pivotal Tracker: an ordered Backlog that
velocity splits into weeks, and an Accept that only the owner gives, never an agent, whatever the type of the story or
who asks. Read these first:

- [docs/SPEC.md](docs/SPEC.md): what V1 does, its words, its rules, and the phase in progress. Code,
  screens and conversation use its words and no synonyms.
- Its [Always true](docs/SPEC.md#always-true) table: a change that breaks one of those is not done,
  whatever else it achieves.
- [design/north-star/](design/north-star/README.md): how every screen looks and behaves.
- [docs/adr/](docs/adr/): why the stack and the structure are what they are.

The earlier version, a Rust command line over GitHub Projects, is kept in the `rust-experiment` tag.

## Code

The shape is in the [spec](docs/SPEC.md#shape-of-the-code) and the reasons in [ADR 0002](docs/adr/0002-modules-ports-and-results.md).
`Stories::UseCases::Reject` is the example to follow, from its button to `Stories::Adapters::Database`.

- **The domain is plain Ruby.** It receives values and the current date, and returns a new state with its
  event, or a named refusal. It never loads Rails, reads the clock or touches the database.
- **One job per method,** with a name that says it. A method that needs comments to separate its parts
  is two methods.
- **Explicit over clever.** No metaprogramming, callbacks with business rules, or abstraction before its
  second real use.
- **A new gem needs a reason** that the standard library or Rails does not cover, written in the commit.
- **Comments only for what the code cannot say:** a hidden constraint, an invariant, a workaround.

## Tests

- One behaviour per example, named as a sentence.
- Domain specs run without Rails. Everything else uses the real database.
- Every example must be able to fail for a real reason. One written to move a coverage number is deleted.
- Dates are fixed in every test. Data is invented.

## Privacy

- **Agents never touch production,** its server, logs, backups or exports. The only exception is `/mcp`, with the token that the
  owner gave to that agent.
- No real project, employer, client or person appears in code, seeds, screenshots, issues or commits.
- The app makes no outbound request, except to GitHub when somebody logs in with it. Adding another changes the spec first.

## Workflow

- Commits, code and docs are in English. The interface is in Mexican Spanish by default and in English when the owner
  chooses it, with status and panel names in English in both. A new text goes into `es.yml` and `en.yml` together.
- Routes, URL parameters and code are in English; only text on screen changes with the language.
- No AI attribution anywhere: no co-author trailers, no "generated with".
- Never push to `main`. Every change reaches it through a PR that says what changed, why, and how it was
  verified.
- A screen is done when it matches its reference image, or the difference is written down as intended.
- A change that whoever uses or installs the app would notice adds its line under Unreleased in `CHANGELOG.md`. How a
  version is cut is in [CONTRIBUTING.md](CONTRIBUTING.md#versions).

## Local instructions

If a `CLAUDE.local.md` exists at the repo root, read it too. It holds the owner's personal setup and is
never committed.
