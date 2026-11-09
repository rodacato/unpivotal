# AGENTS.md

Instructions for any agent or contributor working in this repo.

## What this is

unpivotal brings Pivotal Tracker's model (Icebox, an ordered Backlog, Accept/Reject) back on top of
GitHub Projects v2, which is its only store. Read these first:

- [docs/BRIEF.md](docs/BRIEF.md): what the product is for, the demo, what it does not do yet. Its
  `Stage:` line says what kind of work is in scope right now.
- [docs/GLOSSARY.md](docs/GLOSSARY.md): the vocabulary. Code, CLI, UI and conversation use these
  words and no synonyms.
- [GATES.md](GATES.md): the properties that must always hold. A change that breaks one is not done,
  whatever else it achieves.

## Code is written to be learned from

This project is also how its owner learns Rust. Code must be easy to read, follow and maintain by
someone who is learning the language, not only by an agent.

- **Typed data, not JSON poking.** Deserialize GitHub responses into `#[derive(Deserialize)]`
  structs named after glossary terms. Don't navigate `serde_json::Value` by path.
- **One job per function**, with a name that says what the job is. If a function needs comments to
  separate its sections, split it.
- **Explicit over clever.**
  - Prefer a `for` loop to an iterator chain that hides the logic.
  - No custom macros.
  - No generics or traits until a second real implementation exists.
  - No lifetime annotations that an owned value would avoid. Optimize later, and only when
    measured.
- **Errors say what failed and what to do.** Add `anyhow::Context` to every `?` that crosses a
  boundary: GitHub, the filesystem, the CLI.
- **Modules follow the domain.** `github` is transport, `board` is items and fields, `status` is
  derivation, `cli` is commands. One concept per file.
- **Comments only for what the code cannot say:** a hidden constraint, an invariant, a workaround.
  Never narrate what the code does.
- **Explain the Rust in the PR, not in the code.** Every PR body ends with a short
  "Rust in this change" section. List 2–4 language concepts the change introduced or relies on, for
  example ownership and borrowing, `Result` and `?`, `async`, traits or pattern matching. Give each
  a `file:line` and one sentence on why it is there.

## Tests

- One test per behavior, named as a sentence (`agent_cannot_accept`).
- Use real data shapes. Mock only the boundary you don't own: the GitHub API, the clock.
- Every test must be able to fail for a real reason. A test written to move a coverage number is
  deleted.

## GitHub

- Talk to GitHub through `gh api graphql`. The code never reads, stores or passes a token.
- Never write to a board or repo the task did not name. Writes against real data happen only
  behind an explicit dry run and the owner's OK.
- A security item is never converted to an issue (see `GATES.md` → N1).

## Workflow

- Commits, PRs, code and docs are in English.
- No AI attribution anywhere: no co-author trailers, no "generated with".
- Never push to `main`. Every change reaches `main` through a PR whose body says what changed, why,
  and how it was verified.

## Local instructions

If a `CLAUDE.local.md` exists at the repo root, read it too. It holds the owner's personal setup
and is never committed.
