# The glow's line, at the dog walker and at the man shouting (sunny-tapir build 3)

**Claim.** The glow's line is on screen in the real game, in the teaching line's place, while the thing's rim is drawn and
its cloud fades or has gone: the dog walker's (two sentences, "That's why we cross." for a thing to cross for) and the man
shouting's (one sentence, for a thing to keep away from).

**Source revision.** Branch `game-sunny-tapir-lines`: the game code of the commit that adds this folder (nothing under `src/`
changed after the stills were taken); the merge of `origin/main` at `00932f24b`, docs only, came after them.

**With the halo's net fix.** The rim round the thing is the halo as it stands after the pull request bouncy-walrus (#2056): the decay it counts is what the bar took, so a rim from a calm bar rises with what lands. These two stills are retaken on that pull request's head; `docs/evidence/bouncy-walrus-halo-rim-2026-12-07/` holds the dog walker's rim before and after the fix at three waits.

**Commands** (day 1, `--player-view`, the route's line replayed from the probe's `WALKSCRIPT`, bearings rounded to whole degrees):

```sh
tools/shot.sh glow-line-at-the-dog-walker-seed-5152.png 7.6 --seed 5152 --day 1 --player-view --no-save --no-telemetry --walk <script>
tools/shot.sh glow-line-at-the-man-shouting-seed-4400.png 4.4 --seed 4400 --day 1 --player-view --no-save --no-telemetry --walk <script>
```

The scripts are the `WALKSCRIPT` lines of `tests/probes/sunny_tapir_sight_two.gd` for day 1 seed 5152 and seed 4400, "LINE".

## What each shows

- `glow-line-at-the-dog-walker-seed-5152.png`: the dog walker, close beside her with his rim drawn, the cloud still up above her and
  the line "A glow means its noise is reaching her. That's why we cross." on two lines where her words were.
- `glow-line-at-the-man-shouting-seed-4400.png`: the man shouting, across the street at the lower left, rim drawn,
  and the line "A glow means its noise is reaching her." The cloud has already faded.

## Limits

- **The probe's worlds are not the game's.** `SunnyTapirSightTwo._rng()` seeds day 1's events from a hash of its own (`noisewalk:<seed>:events`), while the
  game seeds them from the run's own streams, so a probe seed number names a different world from the game's with the same number: the
  things differ, not only their seconds, and "six of six" is six of the probe's worlds. In the game's seed 4400 a man shouting stands across
  her first street, beside the market stall, and his keep-away thought, with his rim drawn about 4 s in, takes the once-a-run glow's line
  before the dog walker's thought comes up; that run never hears "That's why we cross." The still of seed 4400 is of that man, not of the
  tutorial's own man shouting on lesson street 3 that the plan's table names (the probe meets him at 16.1 s). Nothing measured here names the row
  that placed him. The dog walker's version is shown from the game's seed 5152.
- **Timing.** The wait of `tools/shot.sh` is wall time from the start of the process, not game time, and the run's frame timing is not
  reproducible: I took a series of frames at 0.2 to 0.8 s steps and kept the one that shows the line.
- **The line covers the thing it names.** It stands in the lower middle of the screen, across the man shouting's feet and rim in the seed 4400
  still, so whether the faint rim is found under it is a question the stills raise (the review item's bullet says so), not one they answer.
- Both stills are of the first frames of a three-second line, with the halo's net fix. Whether the rim is found under the line is for the player, by eye. The man shouting's rim in the seed 4400 still is faint because the bar is low (6): he has landed little.
- Retained: these two frames, and `probe-output.txt`. The other frames of the series (words standing with the rim drawn but no line yet, the
  line's fade) stay in scratch space.

## The probe's output

`probe-output.txt` is the whole output of `tools/test.sh probes/sunny_tapir_sight_two.gd` on the head of the pull request that adds it (days 1 and 2, six seeds,
bare and with the crowd, three walks a seed on day 1): the lines `GLOWLINE`, `TEXT`, `RIM`, `HELD`, `WANTED`, `WALKSCRIPT`, `WALKTRAIL`, `BUBBLES` and `SHOWS`. The numbers
in the record `2026-12-06-sunny-tapir-downy-magpie` are read from it. Its seeds are the probe's worlds, not the game's.

**Rerun with the finished retired, found by the record tall-otter.** `probe-output.txt` is the output of the probe with `EventManager.step_the_repeats()` run first in its tick, as the game's tick does, so that no finished thing's ledger sits in the total a rim's net is shared over. The output it replaced kept finished things and read the rim high: the man shouting's rim share at the glow line's first frame is 0.20, the halo's faintest, in all six crossing walks (it read 0.27 to 0.92) and in four of the five far-side passes (0.86 on seed 4400; it read 0.56 to 1.00). The dog walker's lines and every other figure are unchanged. The stills were taken in the game and are not affected.
