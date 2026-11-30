# The main road's guardhouse: boom raised, a car at it

**Claim.** On day 9 a region line crosses the main road and stands a guardhouse there (two
gatehouses, a boom between them), two tiles in from the junction, with the boom up: the still
shows a car on the main road's carriageway at the boom line, the boom raised, a gatehouse guard
beside each hut. **Limits.** One frame; it does not show the car passing or never being held,
which `tests/test_checkpoints.gd` (no gate holds a car) and `tests/probes/main_road_open.gd`
(528 crossings, 0 gates holding a car) measure. It is dated runtime evidence of one build, not an
approved reference.

**Source revision.** Branch `feature-main-road-open-2`, working tree on head `ca3ca28d8` plus the
commit that adds this folder.

**Command.** `tools/shot.sh boom.png 14 --seed 260917 --day 9 --spawn door:0 --invincible`,
windowed, 1280x720, one run. `door:0` is the first hut of the day's doors, a main-road crossing on
this seed. Frames taken at 6 s and 10 s of the same run showed the boom raised with the car further
off; they are left out.
