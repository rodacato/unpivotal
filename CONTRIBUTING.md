# Contributing

unpivotal is a tracker for one person, and its scope is closed: [docs/SPEC.md](docs/SPEC.md) says what V1 does and
what stays outside it. Open an issue before a pull request that adds a feature, so neither of us writes code that the
spec refuses. A fix for a bug can go straight to a pull request.

A vulnerability is never an issue: [SECURITY.md](SECURITY.md) says where to report it.

## Before the first change

1. Run the app as the [README](README.md#run-it) says.
2. Write the names that must never be published in `.git/private-words`, as the
   [README](README.md#before-the-first-push) says. Without that list, every push is refused.
3. Read [AGENTS.md](AGENTS.md). Its rules for code, tests, privacy and workflow are for people as well as agents.

## A pull request

- It starts from `main` and returns to it. Nothing is pushed to `main` or `production`.
- `bin/ci` passes in the devcontainer.
- A change that whoever uses or installs the app would notice adds its line under **Unreleased** in
  [CHANGELOG.md](CHANGELOG.md): Added, Changed, Removed, Fixed or Security, written for that reader and not as a commit message.
- A change that asks something of an installation, such as a new secret or a step before deploying, says so in bold in that line.
- The description says what changed, why, and how it was verified.

## Versions

Versions follow [Semantic Versioning](https://semver.org/spec/v2.0.0.html), and each one is an annotated tag `vX.Y.Z`
with its GitHub Release. Before 1.0.0:

| Bump | When |
|---|---|
| Minor, `0.2.0` | Something new, or anything that asks for a step in an installation |
| Patch, `0.1.1` | Only fixes |

1.0.0 comes when the two-week trial in the spec is read and V1 is kept.

A release is cut by the owner, or by an agent the owner asked:

1. **Name the version.** In a pull request, move what is under **Unreleased** into a new section
   `## [X.Y.Z] - YYYY-MM-DD`, and add its link at the end of the file. Merge it.
2. **Deploy it,** as [docs/deploy.md](docs/deploy.md#every-time-after-that) says, so the version that is published is
   the one in use. Check that the app opens.
3. **Tag the commit** that the pull request left in `main`:

   ```bash
   git fetch origin
   git tag -a vX.Y.Z -m "vX.Y.Z" origin/main
   git push origin vX.Y.Z
   ```

4. **Publish the release.** Its notes are the section of that version, with links to files made absolute
   (`https://github.com/rodacato/unpivotal/blob/vX.Y.Z/docs/...`), because relative ones break on the release page:

   ```bash
   gh release create vX.Y.Z --verify-tag --title vX.Y.Z --notes-file NOTES.md
   ```

A tag that points at the wrong commit is deleted and created again only before its release is published. Once
published, a mistake is fixed in the next version.
