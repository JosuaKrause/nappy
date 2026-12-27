# A rollup joined by hand gets no false "a change is lost" lines

**What there is.** On a rollup whose merges were made by hand, `tools/rollup.py check` adds "a change is lost" lines for files that were only added in those merges. The rollups #2957 and #2970 show it. The check refuses such a rollup all the same, so the lines are noise: they hide which difference a reviewer has to read.

**Built when:** `check` prints no "a change is lost" line for a file that was only added in a merge made by hand.
