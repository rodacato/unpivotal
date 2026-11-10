# Standing gates

The product's non-negotiables (see [docs/BRIEF.md](docs/BRIEF.md)), one gate each. Every `CHECK:`
is a test CI runs. These gates hold for the life of the product, and every scope close
re-verifies them. Only the owner adds or loosens one.

The tests do not exist yet. Until the probe and the skeleton write them, every gate below fails.
A gate that fails is allowed; a non-negotiable with no gate is not.

- [x] N1: a security item is never converted to an issue; convert and claim refuse it
  CHECK: cargo test --test non_negotiables security_item_is_never_converted
  EXPECT: test result: ok. 1 passed
  EVIDENCE: automatic-evidence=v1; definition-sha256=fc2ddbeb2e30556b804c457125bef0248285420a5cc22a6dfe84e65c8b4f71b7; exit=0; EXPECT=matched; output-sha256=8d5addd5d495acea91ddb753e2479e0e4ff1c0f2f955a071d55bce8e2596fccd; output-bytes=319

- [ ] N2: deleting the local cache and resyncing yields the same projects, items and statuses
  CHECK: cargo test --test non_negotiables cache_is_disposable
  EXPECT: test result: ok. 1 passed
  EVIDENCE: pending

- [x] N3: an agent identity cannot move an item to Done; only the human accept path can
  CHECK: cargo test --test non_negotiables agent_cannot_accept
  EXPECT: test result: ok. 1 passed
  EVIDENCE: automatic-evidence=v1; definition-sha256=3a694037f71aa32fadf644e0d3bd5bc569869260955d1c731873737302de07fe; exit=0; EXPECT=matched; output-sha256=c19f102bd85b91feb046d617f42cf43aeadeff86f22be2dda1b4bd09f0c677c3; output-bytes=306

- [ ] N4: no tracked file or public build config points at a non-demo board or owner
  CHECK: cargo test --test non_negotiables public_build_uses_demo_board_only
  EXPECT: test result: ok. 1 passed
  EVIDENCE: pending

- [ ] N5: a status older than the sync threshold is rendered as stale, never as current
  CHECK: cargo test --test non_negotiables stale_status_is_marked
  EXPECT: test result: ok. 1 passed
  EVIDENCE: pending

- [x] N6: a status set by hand outside the flow survives the next sync, and its disagreement is reported as drift
  CHECK: cargo test --test non_negotiables manual_move_survives_sync
  EXPECT: test result: ok. 1 passed
  EVIDENCE: automatic-evidence=v1; definition-sha256=7e16ca9f880648e1b0e137295856af6de3a3a5c39c06b00e629b8e5a553e877d; exit=0; EXPECT=matched; output-sha256=0c93f0e8b3617d45f04e360055f4236e70c7ef36bf59e5023582de5ce746c52b; output-bytes=312
