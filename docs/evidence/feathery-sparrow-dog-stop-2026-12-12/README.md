# feathery-sparrow: the first dog walker stops to look at the pram (2026-12-12)

## Where
Built code: commit 14a323d7e46ccfbdcb3aa440d6d09cb0762453e9 (`refs/pull/2150/head`), branch `game-feathery-sparrow-tutorial-dog-stop`, from main `2eb15ad53`.
The "main" column is the design's recorded outputs of main `2b9ce6ace`; `src/`, `tests/` and `tools/` are identical between that commit and `2eb15ad53` (`git diff` is empty), so they stand for main.

The gate and the bursts ran on that commit. Later commits on the branch change only what a walk that has not stood saves (nothing, instead of a zero), a doc line and this README, none of which a walk reads.

## Why
Day 1's lesson (3) dog walker walks toward her at 32 px/s with a noise reaching 105 px. A player who reads his thought (the "That dog is barking. I'll cross the street." bubble) and crosses has his noise on her above the walking decay (6.0 a second) on main: a line follower on 446 of 446 landed walks, a player who stands two seconds on 224 of 450. The built change makes him stand 2.5 s to look at the pram (a third of his drawn box in her view, on a sidewalk, once, ended the moment she is inside his noise) and sends him on time (six seeds were sent 3 s late because a silent scaffolding within the 64 px start spacing refused his one send). The two ship together: the stop alone fails the six late sends.

## How
Probe `tests/probes/walk_thoughts_by_seed.gd`, day 1, `WALK_MODES=HIS`, ranges `1:150`, `1000:1149`, `1150:1299`:
- line follower, follows the drawn line 1.5 s: `WALK_REACT=1.5` (`gate/*/*his1.5-*`);
- standing reader, stands 2 s where his thought finds her: `WALK_STAND=1 WALK_REACT=2.0` (`gate/*/*stand2.0-*`).
Run as `tools/test.sh probes/walk_thoughts_by_seed.gd` with those variables. `gate/tally-and-compare.txt` is the output of the design's `tally.py` and `compare.py` (the design's tools, run with `python3 -I`) over both columns, and the six late seeds' `DOGSENT` lines of the built code.
Bursts: `bursts/s6-hold` and `bursts/s6-follow` are the earlier entry's two seed-6 captures (`command.txt` in each: `tools/shot.sh` with `--seed 6 --day 1 --player-view --no-save`, a `--walk` script, `--press snapshot_burst 5.0`), taken on this commit, 36 frames each; the sheet is every third frame at 400x225, `burst.json` has the frame times, and one full frame shows the top edge where he stands.

## Results
| gate | main | built |
|---|---|---|
| line follower over the decay, of 450 walks (446 land) | 446 | 0 |
| standing reader over the decay, of 450 walks | 224 | 0 |
| sent more than 0.3 s after the mark (six late seeds 1108, 1142, 1179, 1197, 1210, 1252) | 6 | 0 |
| his thought moves | - | on the six late sends only (7.6 s to 5.3 s) |
| the stall thought ("we're fine") differs | - | on seeds 1179, 1197, 1210 only |
| stall thought at 4.0 s / 3.7 s / 1.2 to 1.6 s (of 439) | 334 / 102 / 3 | 331 / 105 / 3 |

The stall thought on main is at 4.0 s on 334 walks, 3.7 s on 102. On the built code three walks move from 4.0 s to 3.7 s (1179, 1197, 1210), a value 102 walks already have on main; none is moved below the least main has.

## Limits
- The gate walks two idealized readers on day 1 with the camera leading her as in play; a real player is neither.
- A still cannot show a man standing. The sheets show him at the edge of the view on the frames he is standing in and walking on later; the stand itself is held by the suites (`tests/test_event_route_walk.gd`, two replays of real walks in `tests/dog_walker_tracks.gd`). Whether it reads as a man pausing to look at the pram is for a person to judge.
- The touch-controls variant of the probe (`WALK_TOUCH=1`, the joystick scheme's covered corners) was run over the three ranges on the built code (`gate/touch/`, `gate/touch-tally.txt`): both readers over the decay on 0 of 450, none sent late. The stall's thought differs on 224 walks from the run without the cover (the cover moves when it is judged in view); main under the cover was not run, so gate 3a is not compared with main there.
- Day 1 only; the walk home, days 2 to 14 and the catalogue row are untouched and not measured here.

## Footprint
Footprint: 28 files.
