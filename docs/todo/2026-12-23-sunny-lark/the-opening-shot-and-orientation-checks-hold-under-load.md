# The checks of the opening shot and of the orientation hold under load

**Seen:** builders and reviewers report that checks about day 1's opening shot in `tests/test_main.gd`, and checks of `tests/test_orientation.gd`, fail when the machine is busy with other work, with the game right. Which checks fail was not recorded.

**What it takes:** first the failing checks are named, by running both suites several times with other work running. Then each asks what it is for without depending on how fast the machine draws.

**What is judged:** both suites pass several times over with other work running, and each mended check still fails when what it holds is broken.
