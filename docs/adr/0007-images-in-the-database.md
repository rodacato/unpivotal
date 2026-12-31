# ADR 0007: Images live in the database

Status: accepted on 2026-12-17, for story #34. It changes the privacy section of the [spec](../SPEC.md) and what
[the deploy guide](../deploy.md) says the nightly copy holds.

## Context

A story takes images: PNG, JPEG, WebP or GIF up to 10 MB, served only to a logged-in session, exported, and deleted by a
purge. Until now everything lives in PostgreSQL, and four tools rely on that: the encrypted nightly copy (`bin/backup`),
moving an installation (`bin/move-data`), purging a story or a space in one transaction, and both drills that check them.
The expected volume is one person's screenshots: tens to a few hundred images over years, most under 2 MB.

## Decision

**The bytes go in a table `images`, in a `bytea` column next to the story they belong to.** Nothing else on the server
holds them.

- The nightly copy, `bin/move-data` and both drills carry them with no new path. The drills' seeds have an image, and
  fail if none arrives.
- Adding or removing an image and its event commit together, and a purge deletes them in its transaction. A restore can
  never bring back a row whose file is missing.
- Only serving or exporting one image reads its bytes. Lists select every column but `data`.
- Export becomes a `.tar` (`export.json` and `images/<id>.<ext>`), written with the standard library, one image in memory at a time.
- The EXIF of a photo is kept as it came: the app is private, and screenshots have none.
- **Amended on 2026-12-17, story #36:** an agent whose token reaches a story can see its images with `read_image`, one at
  a time and up to 3.75 MB, the most a model takes. Those bytes reach whoever runs the agent's model, EXIF included, as
  [the guide for agents](../agents.md) warns. The image's address and the page's session rules are unchanged.

- **Amended on 2026-12-31, story #149:** the logo of a project is kept the same way, in a table of its own, `project_logos`. A
  story image belongs to a story and is told in its history, and a logo does neither. `projects.logo_version` says that there
  is one without reading the table, and is in its address, so the browser may keep it for a week. It is square, from 128 to
  1024 px on each side and up to 1 MB, because the app does not crop or resize it; its size is read from its first bytes.

## Rejected

- **Active Storage with files on a volume.** It loads a framework this app turned off, needs a second copy beside the
  database with its own drill, and deletes files outside the transaction of a purge, so a crash between the two leaves
  either rows without files or files nobody can see. Nothing fails out loud when that happens.
- **Plain files on a volume, named by their digest.** The same costs without the framework.

The panel chose the database 4 of 4: dhh (claude), ruth (codex), priya (agy), ines (claude). The owner chose it with the
export as a `.tar` and EXIF kept.

## Revisit if

The copy or its restore drill passes about 2 GB or about 15 minutes, or fills the disk or the memory of the server. Then
move to files named by their digest, never Active Storage: copy each `data` to a file, keep the row as metadata, add an
encrypted copy of the files with a drill that restores files and rows of the same moment, and sweep orphaned files after a purge.
