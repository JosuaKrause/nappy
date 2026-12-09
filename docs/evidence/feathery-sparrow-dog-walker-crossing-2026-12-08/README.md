# feathery-sparrow: the dog walker no longer lands her at the market stall

Evidence of the record `docs/decisions/2026-12-08-feathery-sparrow.md`.

**It proves** the counts in the record: the probe `tests/probes/dotted_hare_glow_cross.gd` over 450 game seeds of day 1 (1 to 150 and 1000 to 1299, each range run apart, one Godot at a time) on this branch's final build, the plan's gates and gate 4b's readers; day 2's crash count against main; the game's twelve runs before and after; four bursts. **It does not prove** how often a player meets any of it: the probe's walkers go through bodies, have no crowd and no neighbor, and cross at the nearest crosswalk when his thought goes up; the game's twelve runs differ from the probe on day 1 (the record's departure 3). A frame proves the one moment it shows.

## Revisions

- This build: the branch `game-dog-walker-after-stall` at the head that carries part (i), the send in view (the director, route and test commits; the files under `gates/send-in-view/` and `game-runs-send-in-view.txt` are of it). Its "before" for the middle is the same branch without part (i), run on the same 450 seeds (`gates/send-in-view/before-mid-line-*`). Main: `23be7dbf5`, a detached checkout in which only the probe file is this branch's (for day 2's main count and the game runs "before").
- Option (a), the *not that way* rest only after a cross thought: `option-a-rest-only-after-a-cross.patch` (applied in the build after this revision), day 2 on 450 seeds in `gates/a-day2-*` (419) and `gates/b-day2-*` (419, with the sidewalk-is-blocked thought waiting its second), against main's 421; the day-1 gates it held are the probe's `LINE,CROSSING,HIS` and `GLOW_REACT=1.0` runs of the same build.
- **Runs of the send in view:** the headless probe's ranges ran four at a time (four Godot processes) for the wall and curb places and day 2, which breaks the one-Godot-at-a-time rule the brief names; the counts do not depend on timing, the probe having no clock but its own steps, and the middle's ranges ran one at a time. Gate 4b's runs and the twelve windowed game runs ran one at a time. Places: the middle (`GLOW_ASIDE` unset), the wall side (`GLOW_ASIDE=18`) and the curb side (`GLOW_ASIDE=-18`), each range `GLOW_SEEDS=1:150`, `1000:1149` and `1150:1299`. Walk-home and runner prints: `tests/probes/dotted_hare_glow_cross.gd` with its send prints, 24 suite seeds at the three places, walking and running (`gates/send-in-view/send-prints-c-*`).
- Probe: day 1 `GLOW_DAY=1 GLOW_SEEDS=<range> GLOW_MODES=LINE,CROSSING,HIS`, instant and `GLOW_REACT=1.0` for the two crossing walkers; day 2 `GLOW_DAY=2 GLOW_MODES=LINE`; gate 4b `GLOW_MODES=HIS GLOW_REACT=1.25`, `1.5`, `2.0` and `GLOW_STAND=1 GLOW_REACT=2.0`.
- Game runs: `tools/shot.sh out.png <seconds> --seed <seed> --day <day> --walk <script> --player-view`, windowed, the twelve walks of `docs/evidence/olive-yak-thought-bubble-audit-2026-12-08/game-runs-fable.txt`.
- Bursts: windowed, `--player-view --no-save`, no `--invincible`, the walk the probe's `WALKTRAIL` prints for the walker named (its bearings rounded to whole degrees), the burst pressed at the second in `command.txt`.

## What is kept, and why

- `plan/`: the joint plan, both planners' designs and the discussion rounds it was signed from. Evidence of what was built to, not code to ship.
- `gates/`: the probe's lines of each run that the counts come from (`SHOWS`, `SAID`, `BLOCKED`, `FIRSTASK`, `REACHPEAK`, `DOGSENT`, `TEXT`, the summaries): `day1-instant.txt`, `day1-react1.0.txt`, `day2-line.txt`, `his-react1.25.txt`, `his-react1.5.txt`, `his-react2.0.txt`, `his-stand2.0.txt`. The files are the three ranges end to end; a walk that landed is counted from its `REACHPEAK` line, so a seed with none is not a landing.
- `plan-send-in-view/`: the joint plan of the send in view, both planners' designs and their discussion, evidence of what was built to.
- `gates/send-in-view/`: the probe's lines for the head: `mid-instant-*` (three walkers), `mid-react1.0-*`, `before-mid-line-*` (the build before part (i), for gate M), `wall-instant-*`, `wall-react1.0-*`, `curb-react1.0-*`, `day2-line-*`, `mid-his-react1.25-*`, `mid-his-react1.5-*`, `mid-his-react2.0-*` and `mid-his-stand2.0-*` (gate 4b), `send-prints-c-*`; `curb-diag/seed-<seed>.txt` are the six curb seeds that say *keep away*, with the far-sidewalk guard's refusals (a temporary print in `FarSidewalk.is_a_way_across()`, reverted).
- `game-runs-send-in-view.txt`: the twelve windowed runs on the head, every thought bubble line and the dog walker's lines of the run log.
- `game-runs-before.txt`, `game-runs-after.txt`: every thought-bubble line of the run log of each of the twelve runs, on main and on this build.
- `sunny-tapir-dog-walker-after.txt`: `tests/probes/sunny_tapir_dog_walker.gd`'s lines on this build, where she stood and the stall stood at his first whole sight and the lead to his nearest approach.
- `bursts/s6-hold`, `bursts/s6-follow`, `bursts/s1-follow1.5`, `bursts/s2-hold`: each a sheet of every third frame of the burst's 36 (`sheet-every-third-frame.png`), `burst.json` (the frame times), `cues.txt` (the run log's thought, crossing and near lines that place it) and `command.txt`.
- `probe/`, `layout-options/`: the earlier builder's measurements the plan's main column and its refused layouts come from (main, the guard alone, the stall's slot, the send after the stall); their README lines are in the record's plan.

## Limits

- The probe's walkers hold no crowd or neighbor; the burst walks are the probe's trail as a `--walk` script, so the game's own timing differs from the probe's by a second or so (his thought goes up at 5.1 s in the game, 5.3 s in the probe, on seed 6).
- **`s6-hold`** (seed 6, the corner 137 px on, a walker who holds her heading): the stall's cloud finishes, his goes up, she crosses at the stripes straight ahead. **`s6-follow`**: the same street, a walker who follows the line for a second before crossing her own street; his noise reaches her on the far sidewalk (the glow line is up at 8.5 s). **`s1-follow1.5`** (the corner 73 px on): the walk that fails, 1.97 s from the thought to her step into the road, the dog walker in sight about 110 px away. **`s2-hold`** (seed 2): a *not that way* about cafe tables stands 0.2 s (4.9 to 5.1 s) before his thought replaces it at once.
- The seed-6 and seed-2 walks share a trail because both cities lay their first streets alike; the cafe tables show in seed 2 only.
- The twelve game runs are one run each, not rates. The four bursts and `sunny-tapir-dog-walker-after.txt` are of the build before part (i) and are not redone.

Footprint: about 10 MB, the largest files the four sheets (about 1 MB each) and the gate files (up to about 0.9 MB).
