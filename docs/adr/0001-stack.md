# ADR 0001: Rails with a plain Ruby domain

Status: accepted on 2026-12-12.

## Context

One person uses the app. It is a dense, interactive list whose rules (iterations, velocity, forecast)
matter more than its storage. It should be easy to read and to change, and worth showing as a
portfolio. The owner knows Rails best, enjoys Sinatra, Sequel and dry-rb, and already runs a Rails,
Postgres and Kamal application that uses contexts, dry-rb contracts, monads and an event bus.

## Options

| | A. Rails, pure domain apart | B. Sinatra + Sequel + dry-rb API, separate frontend | C. Rails, own architecture in `lib` over models |
|---|---|---|---|
| Pieces to run | One | Two, with a contract between them | One |
| Login, uploads, CSRF, migrations, assets | Included | Chosen and wired by hand | Included |
| Planning rules | Once, in Ruby | In Ruby; again in JavaScript only if the list must answer before the server | Once, in Ruby |
| Dragging and instant feedback | Server answer after the drop | Best | Server answer after the drop |
| The V2 API | Added later over the same commands | Already there | Added later |
| Main risk | Rules leaking into models | Time spent on plumbing | Repositories that wrap Active Record and add nothing |

## Decision

Option A. It is close to C without the repositories: both keep the rules out of the models. It has fewer pieces than the owner's other application: Rails 8.1, Hotwire, PostgreSQL, RSpec,
Kamal. The domain uses `Data.define` and plain functions that return the new state and its event, so the
history needs no bus. No dry-rb, monads, repositories or event bus
in V1. dry-validation is reconsidered for the V2 API, where input comes from other programs.

## Consequences

- The plan is recalculated on the server after a drop, so the screen shows what moved, not what would
  move.
- A check loads `app/domain` without Rails, so a wrong dependency fails CI.
- We would revisit this if dragging feels slow in daily use, or if a second client needs the API
  before V2.
