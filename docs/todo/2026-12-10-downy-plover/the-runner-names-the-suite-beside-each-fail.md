# The test runner names the suite beside each FAIL line

**Proposed, not asked for** (the filer's, open to the player's overturn): the first audit run found that the sharded `tools/test.sh` prints its `FAIL` lines with no suite name and prints nothing until its shards end, so a whole-suite run with several failing mutations could not be attributed without a rerun of single suites.

`tools/test.sh` prints the suite's name beside each `FAIL` line, so a failure of the whole suite says which suite failed. A suite header line before a suite's output, or a prefix on the line, either serves; the tool's other callers (CI's log reading, the `REPLAY` line) still read what they read now.
