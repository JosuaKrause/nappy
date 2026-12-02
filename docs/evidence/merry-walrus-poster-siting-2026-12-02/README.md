# The poster crew's first siting: main against the change (merry-walrus, speckled-elk #1811)

Manifest of the evidence for the queue entry merry-walrus (the lag), item `name-the-events-spikes.md`, third bullet: the poster crew's first siting, `WalkSiting.lay_ahead()`. The claim and the numbers are in the pull request and in `docs/decisions/2026-11-28-merry-walrus-tall-bison.md`; this folder holds what they rest on.

**Source revision.** main `23d6b4d2f54cea5d1e9c4a5a0e1e541bb0c600fd` (#1931), a clean detached worktree; the change is that revision plus the branch's code at `8ae67814a` (later commits of the branch change docs and this folder only). The headless laps are of a disposable copy of each tree with a throwaway timing patch applied (`RoomAsk` per rule, `WalkSiting.lay_ahead()` split in its branch search and its judge, `read_the_walk_ahead()`); the patch is never committed.

| file | what it is |
|---|---|
| `headless-laps.md` | the laps' lines, main and change, per day and seed |
| `ahead-lines.md` | the run log's `ahead` lines of the same walks on both trees (every pair identical, each with the crew's siting) |
| `windowed/<n>-main|change/` | 12 windowed `--route` runs, taken in the order main, change, change, main; each run's frame record (`.record.json.gz`), its log, `tools/machine-quiet.py --record` before and after (`.machine-before.json`, `.machine-after.json`), `results.json` and `provenance.json` |
| `windowed-events-bucket.txt` | `analyze.py` over the windowed runs: the events' bucket and the frame at the crew's tick, the three largest events frames, the dawn's cost |
| `measure.py` | the harness of `../merry-walrus-what-is-left-2026-12-01/measure.py` with one added option, `--after` (seconds the rig plays before it quits; 75 here, the default 300 as before) |
| `analyze.py` | reads the frame records |

**Commands.** Windowed: `python3 measure.py --root <tree> --output <dir> --godot /Applications/Godot.app/Contents/MacOS/Godot --mode windowed --plan 8:4242 8:1234 12:4242 --repeats 1 --after 75` (each run: `--seed S --day D --route mark,task,calm,home --invincible --no-title --no-focus-pause --no-save --frame-record --player-view --after 75`, 1280x720, the project's VSync). Headless laps and logs: the same flags without a window, `--after` 40 to 85. Placement probe: `tools/test.sh probes/director_placement_fingerprint.gd` on each tree, the `DP ` lines compared (3164 lines, no difference).

**Limits.** One fanless MacBook Air (Apple M2, 8 cores, Godot 4.7.2-stable, OpenGL compatibility renderer over Metal); one other agent's headless engine ran beside some runs (`other_engines_seen` of each run); the machine was quiet by `machine-quiet.py` for one of twelve runs (load before a run 0.25 to 0.55 a core), and no other windowed engine was seen. One round per tree per order, so a swap wait of one refresh in a frame is not told apart from the game's. The route is the dev rig's walk (`--invincible`), not a person's play. A headless lap has no render and its timing costs something per call. The 75-second runs cover the crew's tick (736, 706 and 1169) and not the rest of the day, so frames over the line elsewhere in the day are not counted here.
