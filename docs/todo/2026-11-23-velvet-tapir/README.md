priority: later
after: 2026-12-29-leafy-quail

# velvet-tapir — Named test runs in parallel checkouts share one user data directory · filed 2026-11-23

**It is about the old game** (how the old game's suites run beside each other), which gets no more work: it closes when that code goes (leafy-quail), unless the game in Rust has the same.

**What is wrong.** A checkout that has no `override.cfg` uses the player's `user://` folder, so two named
runs of `test_save_wiring` from two such checkouts fail together (13 and 3 failures were seen, and it passes
when the two run one after the other; pull request 1666's review). That is still true of: the main checkout;
a worktree not made by `tools/agent-setup.sh` (the harness's own isolation), and one made before the
`override.cfg` change until `tools/agent-setup.sh --user-dir <name>` gives it one; and two runs inside one
checkout, which share that checkout's folder. `tools/test.sh` refuses a second full run while another test
run is alive (exit 3), but never refuses a named run. A filing from a review, not from the player's words;
the band, `later`, is the filer's proposal.

**Fix, the builder picks and says why:**

- **A per-run user data directory for `tools/test.sh`**, so no two runs share `user://` whatever the
  checkout: `tools/test.sh` points Godot at a directory of its own for the run (and removes it after),
  through the engine's own means of relocating user data, in every mode.
- **A refusal**: a named run that includes a suite touching `user://` refuses to start while another run is
  alive, as a full run does, with the same `TEST_ALLOW_PARALLEL_RUN=1` escape.

**Shown fixed.** Two named runs of `test_save_wiring.gd` started at once, one from the main checkout and one
from a worktree without an `override.cfg`, both pass; `tools/test.sh --help` says which way holds, and
`tools/test_cli_help.sh` still passes. (Two worktrees made by `agent-setup.sh` already have folders of their
own; the record velvet-tapir says what was built.)
