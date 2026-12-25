# The air out of the leaf blower

For the queue entry jolly-wombat. The player on the man with no leaves (inbox #2825): "leaf blower we could add the air(?) coming out of the blower from before". Before, a
pale puff of dust stood at the mouth of his tube, over the leaves (`leaves.py` in `curly-walrus-the-shouting-man-and-the-leaf-blower-2026-12-24`).

**Claim.** The air comes back alone: no leaf, no heap, nothing on the ground. It begins at the tube's mouth, follows the sweep, widens and thins out within a tile.
**Limits.** The clip is the running game's on day 2 of seed 4242 with its crowd and its cars, and the day's other events taken off. It was looked at on a computer and not on a phone.

| Picture | What to compare |
|---|---|
| `leaf-blower-four-ways.webp` | Four seconds of the man with the leaf blower, two sweeps, a picture every 50 ms, facing each of the four ways she can see him: left on the upper sidewalk, right on the lower one, down on the left one, up on the right one |

## What it does, and so how it looks

| Part | What it does | So |
|---|---|---|
| The stream | the fan pushes it out of the tube | begins at the mouth, as narrow as the mouth, and goes the way the tube points at that moment, so it bends while he sweeps |
| Its far end | the air around slows and spreads it | five times as wide, nearly nothing left of it, 27 px from the mouth |
| Its swells | a stream that is even looks still | it swells by a third and strays by up to 7 degrees as it leaves, and one sees that go outward, from the mouth to nothing in 0.3 s |
| Its color | it carries the sidewalk's dust | the dust's color of before, hiding 42 percent of the ground at the mouth and 6 at the end, in six even steps |

It has a picture for each of the 40 steps of a sweep there and back and not the man's 21, since on the way back it would run into the tube. Facing up the screen he stands before
it, any other way it is drawn over him.

**Cost:** 160 pictures, 0.17 MB of files and 0.44 MB in memory (each cut to what is not empty). The leaves, what flew over them and their shadows took 0.34 MB of files. No node
and nothing that ticks came with it.

## Tried and left

- **Single puffs, one every 0.1 s**: a chain of bubbles, and none of them at the mouth.
- **Four steps of thinness**: the last one showed as a round disc at the end.

## Make it again

From the root of the repository, with Blender 5.2.5 as `blender`; `DIR` is a folder outside it. Made on 8e9c8fc9ed6e2d9a11f84bbd83d1c27db9d4b916 (`refs/pull/2823/head`) and what followed it.

```bash
here=docs/evidence/jolly-wombat-the-air-out-of-the-blower-2026-12-25
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/air.py -- --out DIR/air
SHOTS=DIR/stills PLACES=upper,lower,left,right MEN=leaf_blower CLIP=4 godot --path . --resolution 1280x720 --fixed-fps 60 \
        res://tests/tests.tscn -- probes/curly_walrus_two_men_shots.gd
uv run python $here/four_ways.py --stills DIR/stills --out $here
```

`tools/render-models.sh leaf-blower` renders and installs the man and the air together.
