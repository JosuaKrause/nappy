# No ladder from the fire escape to the roof

Houses with a fire escape before and after the ladder from the top landing to the roof is gone (inbox #2747 on
GitHub). Before is the game at `a320a2a293bd5c65115185eeb01672963c6ae4d1`; now is that commit with this change. A
`refs/pull/N/head` of the pull request that adds this folder holds the commit that does.

- `two-floors.png`, `three-floors.png`, `two-escapes.png`: the same house before and now, at the game's size (the
  camera's zoom of 2 in a 1280x720 window, full daylight, day 1, seed 4242).
- `close.png`: the top landing and the roof's edge of the three-floor house, three times the game's size in hard pixels.

What they show: the ladder and its two hooks over the ledge are gone, the ledge runs unbroken, the top landing's rail
is whole all the way round, and between the two windows over it there is plain brick. The drawn-up ladder beside the
lowest landing stays. The pictures are three houses of one city with the crowd and the events away from them; they say
nothing of a burning house or of the game in motion.

The pictures of the fire escape that stay were rendered again from the model after the roof ladder's part left it
(`escape_a` and `escape_landing_a` with `--only`, Blender 4 threads): no pixel differs from the installed picture by
more than 4 of 255. `--only escape_roof` answers "no such part".

## How to make them again

In the tree to be photographed, then in the other one:

```sh
cp docs/evidence/sandy-penguin-no-ladder-to-the-roof-2026-12-23/ladder_shot.gd tests/test_zz_ladder_shot.gd
./tools/check.sh
LADDER_SHOTS=<folder> godot --path . res://tests/tests.tscn -- zz_ladder_shot   # opens a window
rm tests/test_zz_ladder_shot.gd*
```

and `compose.py BEFORE AFTER` puts them side by side (Pillow).
