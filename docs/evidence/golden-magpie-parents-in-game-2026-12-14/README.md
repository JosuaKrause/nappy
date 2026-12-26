# golden-magpie: the parents pushing the stroller, in the game

Evidence for the queue entry golden-magpie and its record golden-magpie-leafy-llama: how the pictures under
`art/illustrated/mother/`, `father/` and `stroller/` are made, and the game before and after it draws them.

**Claim.** The run's parent pushes the stroller as the models show them, standing, walking and running in all eight
directions, with both hands on the bar through a turn as well, or on the hood going south, where there is no bar, and
nothing but the pictures changed: each pair of
runs puts the parent, the people and the cars in the same places. **Limits.** The clips are recordings of scripted
runs on one street, at a fixed 60 pictures a second, and say nothing about speed. No phone was measured. The parents
carrying the baby are not modelled. The player has not judged the run.

## What is in the folder

- `mother-walk.webp`, `mother-turn.webp`, `mother-run.webp`, and the same three of the father: one walk before and
  after, at the size on screen. First each of the eight directions for 0.9 seconds, then once round in a second and a
  stop, then each direction at a run.
- `wheels.webp`: the stroller's wheels going west, at a walk and then at a run, four times the size on screen.
- `sheet.png`: the game's pictures laid together as the game draws them, three times as large, a row each for standing,
  two pictures of the walk and two of the run, from east round by south. The mother's five rows, then the father's.
- `wheels-and-bar.png`: both parents before and new, from the side and going south, six times the pictures' size and at
  the size on screen. From the side the near wheels and the shoes end on one height (PLAYTEST-65), and going south no bar
  stands over the hood (minty-hedgehog #442). The old drawings are those of `1a42354d1931e942585a3f12267331239387a73b`.
- `pictures.json`: the canvas of each picture and the pixel of it that stands on the ground, the stroller's place before
  the parent in each direction. `pictures.py` writes it.
- `strollers.py`: renders the stroller in all eight directions. `pictures.py`: makes the game's pictures from the renders.
  `sheet.py`, `clips.py` and `compare.py`: the sheet, the clips and the picture above.

**The stroller is 7% smaller than its model**, scaled about the middle of its bar, so that the near wheels come level with
the shoes and the bar stays in the hands: the renders' lower edges are 1.69 pixels under the parent's ground for the
wheels, 1.62 for her shoes and 1.88 for his. Going south its bar is left out. `strollers.py` does both.

The models, the poses, the camera and the light are those of `docs/evidence/golden-magpie-front-diagonals-2026-12-14/`
(both heads) and of the folders it builds on, `docs/evidence/golden-magpie-blender-mother-2026-12-13/` and
`docs/evidence/golden-magpie-blender-father-2026-12-14/`. Nothing else of them is changed here.

**The mother's pictures in the game are those of the same model with her back upright**, made the same way from the renders
of `upright.py` in `docs/evidence/amber-tapir-her-torso-upright-2026-12-15/`, whose README has the commands. The sheet,
the clips and the commands here show and make her from `her.py`, as she was before.

## Making the pictures again

With Blender 5.2.5 LTS, from the repository root, with `$SCRATCH` a fresh folder:

```sh
HEADS=docs/evidence/golden-magpie-front-diagonals-2026-12-14
HERE=docs/evidence/golden-magpie-parents-in-game-2026-12-14
BLENDER="blender --background --factory-startup --python-exit-code 1 --python"
$BLENDER $HEADS/her.py -- --out "$SCRATCH/her"
$BLENDER $HEADS/his.py -- --out "$SCRATCH/him"
$BLENDER $HERE/strollers.py -- --out "$SCRATCH/strollers"
uv run python $HERE/pictures.py --her "$SCRATCH/her" --him "$SCRATCH/him" --strollers "$SCRATCH/strollers" --out art/illustrated
```

The last line also writes `pictures.json` into `art/illustrated/`; it belongs in this folder. A render is sixteen times
the game's size and each pixel of a picture is the mean of those it covers, with no sharpening and no change of color.

**The stroller going west is a render of its own.** `her.py` renders it and keeps only how far it differs from the
eastern picture turned over: at most 1.6 of 255 on average. `strollers.py` keeps the pictures.

**The canvases.** A figure's pictures are all equally high with the ground equally far from the lower edge, and the
ground is in the middle across, so that the game needs one number for each figure: 6 rows under a parent's ground and 7
under the stroller's.

## The runs

Before: `395a8934caab7ad8e96597db1a365c5a906f7f23`. After: `d5581e2b41ad00ee2cf901e15a0ea4e011797fcd`, reachable through
`refs/pull/2311/head`. On each, for `mother` and for `father`:

```sh
tools/record.sh --out street.mp4 -- --seed 4242 --day 1 --spawn arterial --parent mother --invincible \
  --walk "0.6p0.9e0.9@135@0.9s0.9@225@0.9w0.9@315@0.9n0.9@45@1p0.13e0.13@135@0.13s0.13@225@0.13w0.13@315@0.13n0.13@45@0.8p0.7e0.7@135@0.7s0.7@225@0.7w0.7@315@0.7n0.7@45@1p" \
  --press run 10.6 --after 17.5
uv run python clips.py --before before.mp4 --after after.mp4 --from 0.3 --to 8.6 --out mother-walk.webp
uv run python clips.py --before before.mp4 --after after.mp4 --from 8.6 --to 11 --out mother-turn.webp
uv run python clips.py --before before.mp4 --after after.mp4 --from 10.8 --to 17.4 --out mother-run.webp
```

`wheels.webp` is from the same run of the mother after:

```sh
ffmpeg -i street.mp4 -vf "select='between(t,4.45,5.1)+between(t,13.55,13.98)',setpts=N/60/TB,fps=30,crop=130:100:565:305,scale=520:400:flags=neighbor" \
  -c:v libwebp -loop 0 -quality 60 wheels.webp
```

The run logs of the two versions are the same line for line, but for the version, the times and the size of the pages: the number of draws in view is the same at every entry.

## What it costs

| | Before | After |
|---|---|---|
| Draws a frame | 2, the parent and the stroller | 2 |
| The mother's page | 30 pictures, 168×242, 67,029 bytes | 151, 542×418, 259,670 bytes |
| The father's page | 30 pictures, 168×242, 65,570 bytes | 151, 444×574, 278,684 bytes |
| The stroller's page | 5 pictures, 104×66, 9,653 bytes | 20, 212×174, 32,594 bytes |
| In memory, at 4 bytes a pixel, the mother's run | 0.19 MB | 1.05 MB |

A run loads the stroller's page and the page of the parent it draws, at startup. On a desktop busy with other work that
took 1 to 11 ms a page before and 2 to 6 after, so the times say only that neither shows.
