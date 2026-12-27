# A rollup joined by hand gets no false "a change is lost" lines

**What there is.** On a rollup whose merges were made by hand, `tools/rollup.py check` says "a change is lost" where none is. Two kinds of it are known:

- **A file that a merge by hand added,** which no part and not `main` has (test files on the rollup #2957).
- **A part's file that a merge by hand edited,** though the part's change is still in it (on the rollup #2970, a renamed lesson, a new field and more tests in `routes`, `shell` and `the-game`).

The check refuses such a rollup all the same, so the lines are noise: they hide which difference a reviewer has to read.

**Built when:** `check` prints no "a change is lost" line for either kind, and a change that is lost still gets its line.
