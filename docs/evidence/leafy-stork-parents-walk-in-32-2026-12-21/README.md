# leafy-stork: the parents walk in 32 pictures, in the game

Evidence for the queue entry leafy-stork: the mother and the father pushing the stroller walk in 32 pictures to a cycle of two
steps where they had 8, in all eight directions, and both are drawn on the ground where the picture shown belongs.

**Why.** Of the clips of `docs/evidence/leafy-stork-planted-walk-2026-12-21/` the player found the feet planted only with
the 32 pictures going sideways, and up and down the screen a little sliding is fine (inbox #2515).

**Claim.** In the running game, walking east, the standing foot moves over 0.9 px of the game at most while it stands, where
it moved over 6.6 to 9.5 before; the screen's own pixel is 0.5. **Limits.** One street, one seed, full walking speed, the mother
both ways and the father going east. Going north the foot still slides, 14 px in a standing where it was 24, at the 92 px a second
she walks there now. No phone was measured. The clips are recordings, which the game draws once a tick.

## What is in the folder

- `walk-east.webp`, `walk-north.webp`, `walk-turn.webp`: the same walk before and after, side by side, at the size on
  screen and the game's speed; the turn goes once round and stops.
- `feet-east-quarter-speed.webp`: the first of them, the feet and the wheels three times as large at a quarter of the speed.
- `measured.json`: what `drift.py` found in each run.
- `walk_pictures.py`: makes the game's pictures from the renders. `his_feet.py`: where the father's shoes are in them, from the
  model. `every_frame.gd`: keeps every picture a running game draws. `drift.py`: finds the standing foot in them.
  `side_by_side.py`: the clips.

## The pictures

They are those of the models the game had: every fourth of the 32 is the game's picture before, pixel for pixel, in all
eight directions of both parents (`walk_pictures.py --before` stops where one is not). In every one of the 512 the model's own
check finds the hands 0.0 px off the bar. The run (8), standing and the stroller are unchanged.

The cycle is the ground each model's own legs cover, from the side: 47.02 px for her and 48.45 for him, so 1.96 and 1.90
cycles a second at 92 px a second. The camera looks down 25 degrees, so up and down the screen the pictures show 19.9 and 20.5 px
of it, and 2.37 times the step rate is what would hold the foot there (`--step-rate 1 2.37`).

## The foot, measured in the running game

`drift.py` finds in each picture of the screen which picture of the walk is drawn and where, and how far the street has moved;
the model says where in the picture the standing foot is. The game's tick is a thirtieth of a second, in which
she covers 3.1 px, two of the 32 pictures, and it draws her in between: 150 drawn pictures a run, at every place between two ticks.

| | Foot moves over, each standing, px | In one drawn picture, px, at most |
|---|---|---|
| Mother, east, before | 9.5, 9.0, 6.6, 6.6, 9.0 | 5.9 |
| Mother, east, after | 0.6, 0.8, 0.8, 0.8, 0.9 | 0.5 |
| Father, east, after | 0.5, 0.6, 0.7, 0.7 | 0.5 |
| Mother, north, before | 23.6, 23.6, 21.6 | 4.0 |
| Mother, north, after | 3.5 (cut short), 13.6, 14.1, 14.1 | 1.4 |

What the foot no longer does, the two of them do: they are drawn up to half a picture's ground, 0.73 px for her and 0.757 for him, off the even place, the
parent, the stroller and both shadows together, so in her view, which follows evenly, they move to and fro by at most 3
pixels of the screen.

## What it costs

| | Before | After |
|---|---|---|
| The mother's page | 542×418, 255,992 bytes, 0.91 MB in memory | 810×626, 543,036 bytes, 2.03 MB |
| The father's page | 444×574, 278,684 bytes, 1.02 MB | 750×730, 585,093 bytes, 2.19 MB |
| Pictures on a parent's page | 151 | 343 |
| Drawings of the two of them | once a tick, 30 a second | once a drawn picture while walking |
| One drawing, in microseconds | 101 to 242 | 74 to 113 |
| One tick of hers, in microseconds | 147 to 211 | 135 to 209 |

A page may be 2048 by 2048 (`AtlasLibrary.MAX_ATLAS_SIDE`), and a run loads its own parent's alone. Memory is 4 bytes a pixel. The
times are means of 300 ticks without a screen, taken in turn on a machine loaded with other work (a load of 28 on 24 cores), so
they say only that neither a drawing nor a tick got dearer by an amount that shows; the drawings are more, 0.1 ms each at most.
Sixteen ways to face would double the pictures again: about 4 MB in memory and 1.1 MB on disk for a parent, still on one page.

## Making it again

Before: `3ed0f4cb67f653cacf2ef8cfccd7d43ad00c227f`. After: `ca8e2d3f52dcbfc989ed4f2cf30141ac43193227`, reachable through the pull request's
`refs/pull/N/head`. Blender 5.2.5 LTS, Godot 4.7.2. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/leafy-stork-parents-walk-in-32-2026-12-21
FEET=docs/evidence/leafy-stork-planted-walk-2026-12-21/feet.py
BLENDER="blender --background --factory-startup --python-exit-code 1 --python"
$BLENDER docs/evidence/amber-tapir-her-torso-upright-2026-12-15/upright.py -- --out "$SCRATCH/her" --gait walk --frames 32
$BLENDER docs/evidence/golden-magpie-front-diagonals-2026-12-14/his.py -- --out "$SCRATCH/him" --gait walk --frames 32
$BLENDER $FEET -- --out "$SCRATCH/her-feet.json"
$BLENDER $HERE/his_feet.py -- --out "$SCRATCH/his-feet.json"
uv run python $HERE/walk_pictures.py --her "$SCRATCH/her" --him "$SCRATCH/him" --out art/illustrated
tools/bake-atlases.sh
```

A measured run, in a worktree of each revision: copy `every_frame.gd` into the git-ignored `build/`, add the two lines
`[autoload]` and `EveryFrame="*res://build/every_frame.gd"` to the worktree's own git-ignored `override.cfg`, run the game,
and take both away again. `FOOT_WAY=north` and `--parent father` give the others.

```sh
FOOT_WAY=east FOOT_COUNT=150 FOOT_SPEED=0.2 FOOT_OUT="$SCRATCH/after-east" $GODOT --path . --resolution 1280x720 --disable-vsync -- \
  --player-view --no-focus-pause --no-save --no-telemetry --seed 4242 --day 1 --invincible --parent mother --spawn arterial \
  --walk 0.4p2.1n3.5e2p --screenshot "$SCRATCH/last.png" --after 60
uv run --with numpy python $HERE/drift.py --frames "$SCRATCH/after-east" --art art/illustrated/mother --feet "$SCRATCH/her-feet.json" \
  --way east --from 5 --to 149 --pictures 32 --out "$SCRATCH/after-east.json"
```

The clips are from one recording of each revision, the same flags with `--smooth-walk`, `--after 11` in the place of the
last three, `--write-movie "$SCRATCH/after/frame.png" --fixed-fps 60` before the `--`, and the walk
`0.4p2.1n3e0.4@45@0.4n0.4@315@0.4w0.4@225@0.4s0.4@135@0.5e0.8p`:

```sh
S="uv run python $HERE/side_by_side.py --before $SCRATCH/before --after $SCRATCH/after"
$S --from 190 --to 340 --box 440,220,760,410 --out walk-east.webp
$S --from 190 --to 280 --box 500,320,660,400 --slower 4 --larger 3 --out feet-east-quarter-speed.webp
$S --from 62 --to 150 --box 520,220,760,440 --out walk-north.webp
$S --from 340 --to 610 --box 480,210,780,430 --quality 45 --out walk-turn.webp
```
