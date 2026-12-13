# feathery-sparrow: the first dog walker stops to look at the pram (2026-12-12)

## Where
Built code: commit 14a323d7e46ccfbdcb3aa440d6d09cb0762453e9 (`refs/pull/2150/head`), branch `game-feathery-sparrow-tutorial-dog-stop`, from main `2eb15ad53`.
The "main" column is the design's recorded outputs of main `2b9ce6ace`; `src/`, `tests/` and `tools/` are identical between that commit and `2eb15ad53` (`git diff` is empty), so they stand for main.

The gate and the seed-6 bursts ran on that commit. The later runs came from later commits, each of which also carries what `main` changed under `src/` when it was merged in:
- the instant walkers (seeds 1 to 30), day 2, the twelve windowed runs and the first seed-1 and seed-1108 bursts: commit 5211173a3ace6fca3e5b9bdd378fa1ae0fb718e9, against main `2eb15ad538a814e707a544c14596e083aa573479` (a detached checkout);
- the retaken seed-1108 burst and the seed-5152 runs (the trace's `src/` edits were made on this commit's tree and undone each time): commit 69edfbfd9c20fc392ec5961d447eae0059cd0c2b;
- the whole-walk noise (`WHOLEPEAK`): the tree of 69edfbfd9c20fc392ec5961d447eae0059cd0c2b with the probe edit committed as 4ccd567fbc69d1a86f8efd0ecb8fdcafa120563a, against main `2eb15ad538a814e707a544c14596e083aa573479` with that probe file copied in. Of the commits between that one and the runs above, two change how a walk behaves, and neither reaches the gate's walks: 3f7ea63a426f26ae2b713a036ac1cd6aad3e87f9 (a walk that has not stood saves nothing, instead of a zero; the gate's walks never save) and 5211173a3ace6fca3e5b9bdd378fa1ae0fb718e9 (an advance of zero seconds no longer starts a stand; the probe steps 0.1 s a tick and restores no plan, the one place the game advances by zero, so the gate's walks never advance by zero). The rest are tests, the probe's printing, docs, this README and merges of main, whose only change under `src/` is the wrong-way thought's words.

## Why
Day 1's lesson (3) dog walker walks toward her at 32 px/s with a noise reaching 105 px. A player who reads his thought (the "That dog is barking. I'll cross the street." bubble) and crosses has his noise on her above the walking decay (6.0 a second) on main: a line follower on 446 of 446 landed walks, a player who stands two seconds on 224 of 450. The built change makes him stand 2.5 s to look at the pram (a third of his drawn box in her view, on a sidewalk, once, ended the moment she is inside his noise) and sends him on time (six seeds were sent 3 s late because a silent scaffolding within the 64 px start spacing refused his one send). The two ship together: the stop alone fails the six late sends.

## How
Probe `tests/probes/walk_thoughts_by_seed.gd`, day 1, `WALK_MODES=HIS`, ranges `1:150`, `1000:1149`, `1150:1299`:
- line follower, follows the drawn line 1.5 s: `WALK_REACT=1.5` (`gate/*/*his1.5-*`);
- standing reader, stands 2 s where his thought finds her: `WALK_STAND=1 WALK_REACT=2.0` (`gate/*/*stand2.0-*`).
Run as `tools/test.sh probes/walk_thoughts_by_seed.gd` with those variables. `gate/tally-and-compare.txt` is the output of the design's `tally.py` and `compare.py` (the design's tools, run with `python3 -I`) over both columns, and the six late seeds' `DOGSENT` lines of the built code.
Windowed game runs: the twelve walks of the earlier entry's `game-runs-send-in-view.txt`, days 1 and 2, each as `tools/shot.sh out.png <seconds> --seed S --day D --walk W --player-view --no-save` then the run log's thought and dog walker lines, on main (`extra/game-runs-main.txt`, a detached checkout of `2eb15ad53`) and on this head (`extra/game-runs-head.txt`).
Bursts, seed 1108: `bursts/s1108-line` (`command.txt`: the line walk the probe printed, `--press snapshot_burst 5.0`) was timed from the game's own send, which the run log gives at 4.8 s (`dog_walker comes at her`); 36 frames over about 3.0 s. From about frame 25 to the end he stands whole at the top edge of the view beside the scaffolding tower; in frame 30 (`frame-0030-he-beside-the-scaffolding.png`) a crowd walker in brown stands in front of the dog and covers it, so the man is seen and the dog is not (the probe puts his created place at tile (61, 78) and the scaffolding at (62, 79)); the earlier burst pressed at 4.6 s is not kept. `bursts/s1-line` (seed 1, pressed at 5.0 s) shows no frame of him.
Bursts: `bursts/s6-hold` and `bursts/s6-follow` are the earlier entry's two seed-6 captures (`command.txt` in each: `tools/shot.sh` with `--seed 6 --day 1 --player-view --no-save`, a `--walk` script, `--press snapshot_burst 5.0`, pressed at 5.0 s into the run), taken on this commit, 36 frames each over about 3.0 s (about 0.083 s apart, `burst.json`); the sheet is every third frame at 400x225, `burst.json` has the frame times, and one full frame shows the top edge where he stands.

## Results
| gate | main | built |
|---|---|---|
| line follower over the decay, of 450 walks (446 land) | 446 | 0 |
| standing reader over the decay, of 450 walks | 224 | 0 |
| sent more than 0.3 s after the mark (six late seeds 1108, 1142, 1179, 1197, 1210, 1252) | 6 | 0 |
| his thought moves | - | on the six late sends only (7.6 s to 5.3 s) |
| the stall thought ("we're fine") differs | - | on seeds 1179, 1197, 1210 only |
| gate 3a: stall thought stands 3.7 s or more, of 439 | 436 (334 at 4.0 s, 102 at 3.7 s) | 436 (331 at 4.0 s, 105 at 3.7 s) |
| instant walkers, seeds 1 to 30, 90 walks (extra/instant-1-30-*) | - | the list of thoughts is the same on all 90; his thought comes down 0.4 to 0.5 s later on the 30 line walks (10.0 s to 10.5 s, 8.9 s to 9.3 s); the walker who crosses never hears him on 60 of 60, as on main; no keep away of his after his cross |
| whole-walk noise, instant walkers, seeds 1 to 30 (extra/whole-walk-noise-*) | LINE 33.0 a second on 30 of 30, CROSSING 33.0 on 30, HIS 0.0 on 30 | the same: LINE 33.0 on 30 of 30, CROSSING 33.0 on 30, HIS 0.0 on 30 |
| day 2, seeds 1 to 150, both walks, 300 walks (extra/day2-*) | - | every list of thoughts and every second equal to main on all 300 |

On main the stall's thought stands 4.0 s on 334 walks and 3.7 s on 102. On the built code three walks move from 4.0 s to 3.7 s (1179, 1197, 1210): on main those are late sends, his thought is held late and the stall's thought stays up until 5.6 s; built, his thought is on time at 5.3 s and takes the stall's thought down 0.3 s earlier, as it does on the 102 ordinary walks. The restated gate counts the walks at 3.7 s or more, the orchestrator's pick.

## Limits
- The gate walks two idealized readers on day 1 with the camera leading her as in play; a real player is neither.
- A still cannot show a man standing. Neither seed-6 burst shows him walking on: each ends while he still stands. He is at the top edge of the view with only his legs and the dog (the lower third of his box) on screen, motionless for about 2.5 s while her camera pans; in `s6-hold` his legs and the dog sit at the top edge from about frame 12 to frame 33 (the end), in `s6-follow` from frame 12 to 18, then her camera turns down toward the road. It does not read as a man looking at the pram; that is what the player judges the board's fork `dog-stop-scope` on. The stand itself is held by the suites (`tests/test_event_route_walk.gd`, two replays of real walks in `tests/dog_walker_tracks.gd`). Whether it reads as a man pausing to look at the pram is for a person to judge.
- The touch-controls variant of the probe (`WALK_TOUCH=1`, the joystick scheme's covered corners) was run over the three ranges on the built code (`gate/touch/`, `gate/touch-tally.txt`): both readers over the decay on 0 of 450, none sent late. The stall's thought differs on 224 walks from the run without the cover (the cover moves when it is judged in view); main under the cover was not run, so gate 3a is not compared with main there.
- The twelve windowed runs are one run each and the game's timing is not the probe's: ten of the twelve have the same lines on both builds or differ by 0.1 to 0.4 s in a thought's time. Day 1 seed 5152 has *cross the street* at 18.7 s on the built code and 21.2 s on main: `extra/seed-5152-trace.txt` traces it. It is the crowd, not the send. The thought goes up when she is back on the route's corridor beside a van she walked round; the same command on the built code gave 18.7, 18.1 and 21.2 s, on main 21.2 s four times, and with the send change reverted or the stop set to 0 the thought is at 18.1 s or absent. The stop changes when he meets her (13.2 s against 11.9 s on main), the crowd round the van lands differently and she is held there 3 s longer or not; nothing of the send or the stop is read by that thought. Run to run the built game is not repeatable to the second here, and main is on this seed.
- The whole-walk noise of the instant walkers is the probe's `WHOLEPEAK` (`extra/whole-walk-noise-1-30-*.txt.gz`): the peak only, not the seconds over the decay, which the design also reported. It is counted from his thought, not from his send.
- Day 1 only; the walk home, days 2 to 14 and the catalogue row are untouched and not measured here.

## Footprint
Footprint: 44 files.
