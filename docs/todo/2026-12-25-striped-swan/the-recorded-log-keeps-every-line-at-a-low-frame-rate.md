# The recorded log keeps every line at a low frame rate

**What there is:** `test_observers` holds a day's run log against a recorded one, and loses exactly one line, line 82, "near neighbor at (96,109)", whenever several physics ticks share a drawn frame: with `--fixed-fps 20`, 15 and 10 it fails each time, at normal speed it passes, though it has failed there too: once on a "near neighbor" line in a run after `test_atlas_boot`, and passed twice after. The test pauses the tree on a physics tick and the log is written on a drawn frame, so a slow machine can skip the line (`wait_out_her_door()` and its neighbors in `tests/booted_main.gd`; the review of #2860).

**Built when:** the suite passes at 10 frames a second, without the recorded log losing the line.
