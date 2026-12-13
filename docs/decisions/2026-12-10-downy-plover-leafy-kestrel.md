# downy-plover — The runner names the suite beside each FAIL line · 2026-12-13

The test audit's first run found that the sharded `tools/test.sh` printed its `FAIL` lines with no suite name, together at the end of each shard, so a whole-suite run with several failing mutations could not be attributed without rerunning single suites. A failed check's `FAIL` line now starts with the file name of the suite that was running: `FAIL  test_x.gd: message`, after a `[pass K/N] ` tag in a repeated run.

**Built.**
- `tests/run_tests.gd`: `check()` and `close_to()` put the running suite's file name before the message through `_named()`; a check made by the runner itself outside a suite has no name to put. `tools/test.sh` is untouched: it copies the lines out of each shard log by the same `^FAIL ` pattern, and the `REPLAY` line and the cost readers (the `-- suite  N ms` lines) read what they read before.
- `tests/runner_fixtures/failing_check.gd`, a fixture that fails one check on purpose and runs only when named, and CI's step "A failed check must name its suite", which runs it, expects the gate to fail and the line to name `failing_check.gd`. The local run printed `FAIL  failing_check.gd: intentional failing_check.gd failure, not a real defect`.
- `verify` and its `references/runner.md` say what the line looks like.

**Chosen where the item left it open** (a header line before a suite's output, or a prefix on the line): a prefix. A sharded run lists the failures at the end, apart from the suites' output, so a header line before a suite's output would not name the suite there. Open to the player's overturn; the item was the filer's proposal, not the player's words.

**Not done.** The sharded run still prints nothing until its shards end; the item asked only for the name beside the `FAIL` line.
