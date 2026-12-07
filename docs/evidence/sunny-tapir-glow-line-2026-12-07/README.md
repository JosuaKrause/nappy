# The glow's line, at the dog walker and at the man shouting (sunny-tapir build 3)

**Claim.** The glow's line is on screen in the real game, in the teaching line's place, while the thing's rim is drawn and
its cloud fades or has gone: the dog walker's (two sentences, "That's why we cross." for a thing to cross for) and the man
shouting's (one sentence, for a thing to keep away from).

**Source revision.** Branch `game-sunny-tapir-lines`: the game code of the commit that adds this folder (nothing under `src/`
changed after the stills were taken); the merge of `origin/main` at `00932f24b`, docs only, came after them.

**Before the halo's net fix.** The rim round the thing is the halo as it stands: the walking decay is counted at its nominal
rate while the bar is empty, so a rim from a calm bar stays at its floor strength (the entry bouncy-walrus). These two stills are
the before-the-fix pictures the plan asks for; they are retaken with the fix's pull request.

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

- The wait of `tools/shot.sh` is wall time from the start of the process, not game time, and the run's frame timing is not
  reproducible: the same command can land a frame earlier or later, and I took a series of frames at 0.2 to 0.8 s steps and kept
  the one that shows the line. Seed 4400's glow went up at the man shouting, in the game, before the dog walker's thought, so the
  dog walker's version is shown on seed 5152. The headless probe's world differs from the game's (the game's day-1 events start
  from the run, the probe's from its own streams), so the probe's seconds are not the stills' seconds.
- Both stills are of the first frames of a three-second line. Whether a rim at its floor is found under it is for the player, by eye, once
  the halo's net is fixed.
- Retained: these two frames. The other frames of the series (words standing with the rim drawn but no line yet, the line's fade)
  stay in scratch space.
