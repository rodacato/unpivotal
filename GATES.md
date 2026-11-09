# Standing gates

The product's non-negotiables (see [docs/BRIEF.md](docs/BRIEF.md)), one gate each. Every `CHECK:`
is a test CI runs. These gates hold for the life of the product, and every scope close
re-verifies them. Only the owner adds or loosens one.

The tests do not exist yet. Until the probe and the skeleton write them, every gate below fails.
A gate that fails is allowed; a non-negotiable with no gate is not.

- [ ] N1: a security item is never converted to an issue; convert and claim refuse it
  CHECK: cargo test --test non_negotiables security_item_is_never_converted
  EXPECT: test result: ok. 1 passed
  EVIDENCE: pending

- [ ] N2: deleting the local cache and resyncing yields the same projects, items and statuses
  CHECK: cargo test --test non_negotiables cache_is_disposable
  EXPECT: test result: ok. 1 passed
  EVIDENCE: pending

- [ ] N3: an agent identity cannot move an item to Done; only the human accept path can
  CHECK: cargo test --test non_negotiables agent_cannot_accept
  EXPECT: test result: ok. 1 passed
  EVIDENCE: pending

- [ ] N4: no tracked file or public build config points at a non-demo board or owner
  CHECK: cargo test --test non_negotiables public_build_uses_demo_board_only
  EXPECT: test result: ok. 1 passed
  EVIDENCE: pending

- [ ] N5: a status older than the sync threshold is rendered as stale, never as current
  CHECK: cargo test --test non_negotiables stale_status_is_marked
  EXPECT: test result: ok. 1 passed
  EVIDENCE: pending

- [ ] N6: a status set by hand outside the flow survives the next sync, and its disagreement is reported as drift
  CHECK: cargo test --test non_negotiables manual_move_survives_sync
  EXPECT: test result: ok. 1 passed
  EVIDENCE: pending
