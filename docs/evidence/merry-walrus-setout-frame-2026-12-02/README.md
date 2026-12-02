# merry-walrus set-out frame, 2026-12-02

Evidence of the PR naming what day 12's park cordon set-out frame of 32 to 42 ms holds (decision record `docs/decisions/2026-11-28-merry-walrus-coral-lynx.md`; queue entry merry-walrus, the lag, item `place-the-task-in-pieces.md`, second bullet).

**Claim.** In the frame records of the park-cordon evidence (`docs/evidence/merry-walrus-park-cordon-2026-12-02/`, main `5afab8140` and the change of #1936) the set-out frame's `rig` bucket is 20.4 to 23.9 ms, the dev route rig beginning its next leg (the nearest calm area resolved, then planned to) in the tick after the swing's touch; without it the frame is 12 to 15 ms on both trees (19 to 20 on main, seed 4242). No game code is changed in this PR.

| file | what it is |
|---|---|
| `setout-buckets.md` | `setout_buckets.py` run over the twelve set-out frames of the cordon evidence: the frame, the rig's bucket, the frame without it, the resistance's bucket, every other bucket over 0.3 ms |
| `setout_buckets.py` | reads those records; `python3 -I setout_buckets.py ../merry-walrus-park-cordon-2026-12-02` |
| `laps/headless-rig-seed4242.txt`, `laps/headless-rig-seed1234.txt` | a throwaway timing (never committed) of `RouteRig._steer_the_walk()`, `_begin_leg()` and `_replan()` on headless `--route mark,task,calm,home --invincible --after 75` walks of day 12: each `[LAP]` line is a rig tick over 2 ms and each plan, with the physics tick (the headless count is 10 above the windowed record's) |
| `laps/headless-rig-resolve-seed4242.txt` | the same with `_planner.resolve()` timed too (a 30 s run): 17.8 ms at tick 624, the set-out |

**Limits.** The windowed records are those of the park-cordon folder (one fanless MacBook Air, load 0.26 to 0.50 a core on its runs), not new ones: no change of the game exists to set against main. The laps are headless, whose rig tick is slower than the windowed one (28.8 ms against 22 to 24) and whose tick count is offset by 10. Source revision: the PR's branch off main `4d663007e`; the timing patch was applied to `src/dev/route_rig.gd` in the working tree only and reverted before the commit. Command: `Godot --headless --path . -- --seed 4242 --day 12 --route mark,task,calm,home --invincible --no-title --no-focus-pause --no-save --frame-record --player-view --after 75`.
