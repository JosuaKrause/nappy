# The street lamps lit at dusk and dark in the blackout

**Claim.** A lamp at a crossing is drawn dark by day, lit once less than half the day's light is left, and dark in the blackout; it
comes on while she stands still, and nothing else about it changes. At full dusk and on a later act's day the lit glass is dimmed
with the rest of the city and reads faintly, most faintly on a lamp whose arm points away (north).

**Source.** Commit `7d37a2a90dba5496038999b75ae9845d281c261b` (kept by `refs/pull/2652/head`).

**Limits.** Seed 4242, days 3 and 9, one crossing (and a second for the arm pointing north), at the window's 1280 by 720, where the
world is drawn at twice its size. The light is brought to its moment with `--day-length`, which shortens the day's clock: the
share of the light is what the lamp reads, so the look is a full day's at the same share. The HUD clock in the runs shows the
short day's time. A walk is a script, not a person's. `--blackout` stands in for the last night's sabotage, on day 3, so the
blackout shown is not day 14's street. **B and C of the proposal are mock-ups painted over a capture, not a build**: B puts the
lit picture's glass back at its own color, C adds a soft warm ellipse on the ground to B.

## How each was made

Each still is `tools/shot.sh <file> 4 --seed 4242 --walk 1.05s1.72e --player-view` with the flags below; the pictures here are
crops of those stills, side by side, under a label.

| Panel | Flags |
|---|---|
| by day | `--day 3 --day-length 600` |
| at dusk, lit (and A of the proposal, and the east arm) | `--day 3 --day-length 4.6` |
| dusk, blackout | `--day 3 --day-length 4.6 --blackout` |
| day 9, full dusk | `--day 9 --day-length 4.6` |
| arm north | `tools/shot.sh <file> 5 --seed 4242 --day 3 --walk 1.0s1.8w --player-view --day-length 5.6` |
| `lights-up.gif` | `tools/shot.sh <file> 8 --seed 4242 --day 3 --walk 1.05s1.72e --player-view --day-length 10 --press snapshot_burst 3.8` |

`lights-up.gif` is the burst's thirty frames at its own spacing, cut to the 400 by 300 px round the lamp, the last held 0.6 s; the
lamp comes on at the seventeenth frame. She and the lamp do not move; the walkers do.

Footprint: 6 files, under 1 MB.
