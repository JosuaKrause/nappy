# The cyclist's refused ask, doors first and the badge's ground one spot at a time

Evidence for the queue entry merry-walrus (the game is laggy again; speckled-elk #1811), item `name-the-events-spikes.md`:
the cyclist's siting (`EventDirector._sited()`), refused and asked again once a second, cost 4 to 19 ms an ask.

**Claim.** On this machine, headless, the cyclist's refused asks cost 0.2 to about 1.6 ms where they cost 4 to 19 ms, after the first refusal
of a stretch (the first refusal after a gap, day 14 seed 4242, is 8.6 to 8.9 ms on head against 10.2 to 12.2 on main), and nothing else about the walk differs: the run
log's contact, roll and ahead lines are equal in all ten pairs of runs. The director placement fingerprint is equal too, but it does
not reach this code (below). Where the ask is *answered* with a place (the cyclist is
sent), its cost is unchanged.

**What was cut.** A refused ask was one of three things, lapped on a throwaway checkout (`EventDirector.due()` at ticks 820 to 1055
of day 10 seed 67): the doors' and plans' clearance (`clear_to_send()`, under 0.5 ms) refusing a cyclist whose ground check had
first run to a yes (`_has_a_route_while_its_badge_is_up()`, 8.7 to 27.4 ms over 88 to 97 spots at about 0.1 ms a spot); that
ground check refusing at some spot after all of them were asked (8 to 12 ms); and `down_her_line()` finding no place (under
0.5 ms). The cut asks the cheap refusal first and the ground check one spot at a time, stopping at the first refusal, with the spot that refused last
asked first **only where it is among this ask's spots** (the spots are the tiles of one colour of a chessboard anchored to her tile: her tile
moved by an even sum of tiles, the spot still within the badge's reach). The share of the speed-up that the remembered spot gives is not
separated from the doors-first order and the early stop; no run was made with it removed. The answer is "every spot has a place and a route",
a conjunction of pure questions, so it does not depend on the order, and a placement is the same.

**Limits.**
- One machine (the same fanless MacBook Air, Apple M2, 8 cores, Godot 4.7.2-stable) and **never quiet by `tools/machine-quiet.py`'s
  line (0.25 load per core)**: the load before a run was 0.29 to 0.67, and the readings list the Godot processes seen (another
  agent's engine beside most runs). Main and head alternate in every pair, so the load is spread across both, not removed.
- **Headless**: what is measured is the ask itself (a lap of `_sited()` inside `due()`), not a rendered frame. A frame holding the ask
  is the ask plus the events' tick's ordinary 1.3 to 1.6 ms and whatever the renderer did; no windowed frame was recorded here.
- The first refusal by the ground check after a stretch with none still asks spots in the ring's order until it reaches the
  refusing one: day 14 seed 4242 tick 1163 is 8.6 to 8.9 ms on head (10.2 to 12.2 on main), and its next ask (tick 1200) is 1.1 ms.
- **The ask that sends the cyclist is unchanged**: day 11 seed 67's one ask (11.3 and 13.5 ms on main, 11.4 and 17.2 on head, tick 713
  and 714) finds a place at every spot, so every spot is asked; it is the frame of 19.8 and 21.8 ms the windowed walks have at tick 703.
- The laps cost something per call (one `Time.get_ticks_usec()` pair and a `print`), the same on both trees.
- The two trees' tick numbers differ by one in some rounds (the physics frame count at the start of a run); the sequence of asks is
  the same.

**Source revisions.** main `9c50c70c099492196fdab1221f05a7284c39b885` (#1913); head `416c50d75f1cdef61f0ca88997e89f32d63d3d34` (the branch
`feature-merry-walrus-cyclist-ask`, its first commit; the commit that adds the test, this evidence and the queue move changes nothing
under `src/`; the review's later commit changes comments in `src/` only). Both trees were detached, clean checkouts with `lap.patch` applied on top; the patch is a lap of one call and is never
committed to the game.

**Rerun.**

```sh
git fetch origin main
tools/agent-setup.sh --detach 9c50c70c099492196fdab1221f05a7284c39b885 cyclist-main
tools/agent-setup.sh --detach 416c50d75f1cdef61f0ca88997e89f32d63d3d34 cyclist-head
for w in cyclist-main cyclist-head; do (cd .claude/worktrees/$w && git apply <this folder>/lap.patch && GODOT=<godot> tools/check.sh); done
GODOT=<godot> <this folder>/measure.sh .claude/worktrees/cyclist-main .claude/worktrees/cyclist-head <new scratch dir>
```

`lap.patch` is the one lap (a `SpikeLap` class and four lines around `_sited()` in `due()`). `measure.sh` alternates which tree runs
first in each round; the order of the 20 runs is in `results.md`.

## Placement unchanged

- **The evidence is the run logs and the argument.** The siting holds only its map, navigator, view and region and writes nothing per spot,
  so the answer "every spot has a place and a route" is the same whatever the order and wherever the early stop falls.
- The run log's lines of kind `contact`, `roll` and `ahead` (the game clock and the text, wall-clock "ms" figures struck out), main against
  head, per day, seed and round (sha256 of the filtered lines, first 16 hexadecimal digits):

| day | seed | round | lines | main | head | |
|---:|---:|---:|---:|---|---|---|
| 10 | 67 | 1 | 14 | a5e851351b1f20fb | a5e851351b1f20fb | equal |
| 10 | 4242 | 1 | 16 | 51ba5bc049379a18 | 51ba5bc049379a18 | equal |
| 11 | 67 | 1 | 17 | 27092d381d506a8f | 27092d381d506a8f | equal |
| 14 | 4242 | 1 | 3 | 62144e4b4682c882 | 62144e4b4682c882 | equal |
| 12 | 4242 | 1 | 21 | c145e9f2b488ad90 | c145e9f2b488ad90 | equal |
| 10 | 67 | 2 | 14 | a5e851351b1f20fb | a5e851351b1f20fb | equal |
| 10 | 4242 | 2 | 16 | 51ba5bc049379a18 | 51ba5bc049379a18 | equal |
| 11 | 67 | 2 | 17 | 27092d381d506a8f | 27092d381d506a8f | equal |
| 14 | 4242 | 2 | 3 | 62144e4b4682c882 | 62144e4b4682c882 | equal |
| 12 | 4242 | 2 | 21 | c145e9f2b488ad90 | c145e9f2b488ad90 | equal |

- `tools/test.sh probes/director_placement_fingerprint.gd`, lines starting `DP `: 2359 lines on each tree, `diff` empty, sha256
  `400ff724406086aaa32a033536151c34bf9f95f45ac78b25e5a6044c200e9475` on both. **It holds nothing about this change**: the probe prints the
  cyclist's and the loose dog's place by calling `PendingWarning.down_her_line()` directly, which is unchanged, and never calls `due()`,
  `_sited()`, `clear_to_send()` or the ground check.

## Results

Refused cyclist asks (`due.sited`, the `cyclist` row, no path found), headless, sum and largest in ms, round 1 and round 2:

| day:seed | main, refused asks (sum ms; largest ms), rounds 1 and 2 | head, same |
|---|---|---|
| 10:67 | 79.3; 18.9 and 82.3; 19.4 | 1.9; 0.5 and 2.2; 0.6 |
| 10:4242 | 59.9; 8.7 and 66.2; 9.5 | 3.2; 0.6 and 3.5; 0.7 |
| 11:67 | 0.0; 0.0 and 0.0; 0.0 | 0.0; 0.0 and 0.0; 0.0 |
| 14:4242 | 24.3; 10.2 and 29.0; 12.2 | 11.2; 8.6 and 11.6; 8.9 |
| 12:4242 | 11.7; 3.8 and 11.6; 3.8 | 0.7; 0.3 and 0.7; 0.2 |

The per-run table (the asks counted, the load beside each run, the Godot processes the machine reading saw) is `results.md`.