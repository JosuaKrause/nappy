# The turn-back bubble waits until she is pressed against a barrier (woolly-owl)

**Claim.** The turn-back bubble no longer shows while she walks day 1's route, and shows once she is
stopped against a barrier that shuts its street. Three bursts, seed 4242, windowed, `--invincible`:

- `route_walk/` (day 1): she walks east from her door and stands in the junction box at tile
  (100,88), three to five tiles from the sealed side street east of it (an orange skip on its north sidewalk and scaffolding on its south one,
  at tiles (105,85) and (105,88)). The only bubble up is the way to the park; the run log has no
  `turn_back` line. The earlier look-ahead fired from here (it looked four tiles along her heading and
  found the soft-sealed tiles; `probe-woolly_owl_turn_back.txt` counts how often over generated cities).
- `sealed_mouth/` (day 1): the same walk continued east into the mouth. Frame 1 is the way to the park
  at tile (102,88); frames 12, 24 and 36 are the turn-back bubble with her stopped at (104,88) against
  the skip-and-scaffolding pair. Its log excerpt has the `turn_back (show 1)` line after the burst started.
- `closure/` (day 2): she walks east along the home street, then south down the street with the
  roadworks (closed street v(8,6)) and stands against its fence at (113,89). Frame 1 has the bubble up;
  the log has one `turn_back (show 1)` line.

**Limits.** The frames were taken at b6ae63246, before the geometry of "pressed against" was narrowed to the barrier's own shape and before the rule was set to day 1 only (`TurnBackWatcher.ON_EVERY_DAY` false): day 1's frames are of the rule as it stands, within the probe's counts (rerun on the final head, `probe-woolly_owl_turn_back.txt`), but `closure/` (day 2) shows the press rule on a day that keeps the four-tile look-ahead until the board question turn-back-later-days is answered; with the constant flipped it is what the game does. A rig's walks, so the run log's clock reads 0.0 and timing is read from each
`burst.json`. The route walk is the stretch of day 1's route from her door through junction (7,6),
not door to park: a timed script cannot hold a line over thirty seconds of crowd (a first attempt
was pushed off the sidewalk by a neighbor and by a market stall), so the whole route is held by the
probe instead, every tile middle facing four ways over 23 generated cities (zero asks). The bubbles
still carry today's pictures and arrows (the turn-back one is the closure barrier with an arrow; the
way to the park a tree and an arrow); those change in the cozy-finch pull requests. The closure burst
kept 10 frames (a slow burst) and its bubble goes up before the burst starts and comes down inside
it. How close she stops to a closure's fence is read off the frames (the pram's front is about at the
fence's tile edge), not measured to the pixel.

**Source.** Branch `feature-woolly-owl-turn-back` at b6ae63246 (main at ca93d41d5 plus the watcher,
`EventManager.body_on()`, the order and the suites).

**Commands** (`tools/shot.sh out.png <seconds> ...`, one run at a time, 1280x720):

- `route_walk/`: `12 --seed 4242 --invincible --walk 1.5@160@6.5@90@ --press snapshot_burst 5.5`
- `sealed_mouth/`: `15 --seed 4242 --invincible --walk 1.5@160@12@90@ --press snapshot_burst 9`
- `closure/`: `20 --seed 4242 --day 2 --invincible --walk 1.5@160@11.1@90@10@180@ --press snapshot_burst 14.2`

**Kept.** Four frames of each of the first two bursts and three of the third, each burst's
`burst.json`, the `cue`, `start`, `closure` and `shot` lines of its run log
(`run-log-excerpt.txt`), and the probe's printed output (`tests/probes/woolly_owl_turn_back.gd`).
