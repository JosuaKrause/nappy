# leafy-stork: the mother's walk with a foot that stays put

Evidence for the question of the queue entry leafy-stork: whether the standing foot of the mother pushing the stroller can
stay where it was put down. Nothing here is in the game, in `art/` or on an atlas page.

**Why.** The player asked whether the earlier clip of three step rates slides (inbox #2502), and it does: her walk has 8
pictures a cycle of two steps, she moves on while a picture is held, and the foot goes with her and then jumps back. The player also proposed
to shrink every speed up and down the screen by what the camera shortens, so that one step rate serves every direction.

**Claim.** At the step rate that fits her stride, 8 pictures leave the standing foot moving over 5.8 px going east, 16 over
2.9 and 32 over 1.4. With 32 and her drawn where the picture belongs, it stays within half a pixel of the game, less than one
pixel of the screen. Going north the same step rate keeps it there at 59 px a second in two ways: with her pictures seen from the
street's 40 degrees (M), or with a longer stride (N). **Limits.** The clips are put together from the pictures and not captured from a run. The walk alone is shown, the
mother's alone, going east and north; the view does not follow her, as the game's camera does. The builder judged still frames and
the numbers, and the motion is the player's to judge.

## What is in the folder

- `planted-walk-east.webp`, `planted-walk-north.webp`: the walks below at the size on screen, over the game's paving in three of
  its colors. Two files, since one would be over 1 MB.
- `planted-walk-feet-east.webp`, `planted-walk-feet-north.webp`: the same walks three times as large, cut to the feet and the wheels.
- `planted-walk-north-m-n.webp`: going north, K, M and N, at the size on screen and three times as large.
- `figures-in-the-street.png`: today's figure, M and N in the same moment of a step, beside a modelled pedestrian of the crowd walking
  the same way, whose pictures are seen from 40 degrees; before a house, with one of the game's cars on the road. The street is a piece of
  `street.png` in `docs/evidence/azure-lynx-all-the-fronts-2026-12-19/`, which is laid together and not a capture.
- `measured.json`, `measured-m-n.json`: the table below, with every frame of one standing of each walk (frame, picture, the foot's place).
- `foot-check.png`: frames read back out of the finished clip, for the walks going east. Blue is where the heel came down,
  yellow is the end of the sole that the model says she stands on: the heel, then the ball, then the toe.
- `north.py`: M and N, from the same model. `tries.py`: their clip, their still and their numbers.
- `feet.py`: where each sole is in each picture, from the model. `planted.py`: the clips and the numbers. `check.py`: the
  picture above, and the shoe's own pixels beside the model's numbers.

**60 frames a second**; the game ticks 30 times a second and draws her in between: the files are animated WebP, whose frames are shown for 17, 17 and 16 ms in turn. A GIF
cannot hold that; its frames last 20 ms at the shortest.

## Measured in every frame

In pixels of the game; one is two pixels on the screen. "Foot moves over" is how far apart the two furthest places of the
foot are while it stands once, "in one frame" the most it moves between two frames, and "she moves" the least and the most
she is moved on in one frame. Each is the worst of all the standings of the foot in the clip, with her place rounded to the
screen's pixels as it is drawn.

| | Pictures | Cycles a second | Px a second | Foot moves over | In one frame | She moves |
|---|---|---|---|---|---|---|
| A, east, the game today | 8 | 1.70 | 92 | 10.5 | 4.4 | 1.5 to 2 |
| B, east | 8 | 1.96 | 92 | 5.8 | 4.4 | 1.5 to 2 |
| C, east | 16 | 1.96 | 92 | 2.9 | 2.0 | 1.5 to 2 |
| D, east | 32 | 1.96 | 92 | 1.4 | 1.4 | 1.5 to 2 |
| E, east, held | 32 | 1.96 | 92 | 0.5 | 0.5 | 1 to 3 |
| F, north, the game today | 8 | 1.70 | 92 | 24.1 | 2.0 | 1.5 to 2 |
| G, north, the rate of going east | 32 | 1.96 | 59 | 6.1 | 0.4 | 0.5 to 1 |
| H, north | 8 | 2.97 | 59 | 2.6 | 2.0 | 0.5 to 1 |
| I, north | 16 | 2.97 | 59 | 1.5 | 1.0 | 0.5 to 1 |
| J, north | 32 | 2.97 | 59 | 1.0 | 0.7 | 0.5 to 1 |
| K, north, held | 32 | 2.97 | 59 | 0.5 | 0.4 | 0.5 to 1.5 |
| L, north, the rate of going east | 32 | 1.96 | 39 | 1.0 | 0.7 | 0.5 to 1 |
| M, north, held, seen from 40 degrees | 32 | 1.96 | 59 | 0.5 | 0.4 | 0.5 to 2 |
| N, north, held, a long stride | 32 | 1.96 | 59 | 0.5 | 0.4 | 0.5 to 2 |

**"Held"** draws her on the ground where the picture shown belongs, up to half a picture (0.7 px) from the ground she has
covered. What is left of the drag then goes into her body, which moves on less evenly. It needs no more pictures.

**One step rate does not plant her foot at 0.643 of the speed in the pictures the game has.** The camera of her pictures looks down 25 degrees (`PITCH`
in `mother.py`), so a step up the screen is seen at 0.423 of its length: a cycle covers 47.0 px going east and 19.9 going
north. The 0.643 belongs to the camera at 40 degrees of the crowd, the cars and the street. At 59 px a second she needs 2.97 cycles a
second (H to K), and at the rate of going east she slides 6 px (G); one rate for both plants her at 39 px a second (L).

**The measure against the frames.** `check.py` reads the finished clips back. In A, B, D and E the end of the sole that is said
to be down is under the shoe in every cell of `foot-check.png`; in A and B the shoe's own pixels go 1.5 px or so with her in every
frame a picture is held and jump back at the next one, as the numbers say, and in E the shoe stays where it is. In D and E
the shoe's edges still flicker by a pixel or two, since each picture catches the shoe at another part of a pixel. That is not in the table.

## Going north at the step rate of going east: M and N

**M** is the same model seen from 40 degrees, as the crowd's pedestrians are, her stroller with her. A cycle of the same walk then shows
as 30.2 px up the screen, which is 59 px a second at 1.96 cycles a second. She is as high as today, her hips move by 0.8 px, and more of
the hood shows over her head. Her stroller stands 19 px up the screen from her where today's stands 13. Every way she faces would have to
be rendered from 40 degrees, or the camera would change as she turns.

**M matches the crowd and the street, and parts her from those who chase her.** The policeman, the guard and the robber are modelled from 25
degrees, as she is today. What is recorded for that camera: the policeman stayed at 25 since from 40 the peak of his cap hides his eyes (the
record quiet-puffin), and the doors are sized by figures seen from it (`docs/todo/2026-12-14-sandy-penguin/plan.md`, 3.6). With M he either
stays at 25 beside her or is rendered again with a cap whose peak leaves the eyes free. Her own face read in one quick render of M going south.

**N** is seen from today's 25 degrees and covers the same 30.2 px with a stride half as long again. **A walk with a foot always down does
not reach that**: today's walk made longer moves her hips up and down by 2.0 px at a cycle of 21.4 px, 2.7 at 23.4, 3.6 at 25.3 and
6.5 at 30.2, against 1.4 today, so past about 23 px she sinks into every step. N therefore has both feet off the ground for a fifth of
the time, which is a slow run; her hips move by 1.8 px. From behind little of it shows. From the side it is a lunge whose front shoe
covers the stroller's rear wheel, so the other ways she faces could not take it.

## What still looks wrong

- **The wheels slide.** The stroller's three pictures turn them a quarter of a turn in 24 px of ground (`RollingWheels`), where the
  wheel's own size asks for about a whole turn. Going north they have one picture and do not turn.
- **The hands are right**: 0.0 px off the bar in each of the 32 pictures, by the model's own check.
- Going north at 2.97 cycles a second she takes six steps a second and hurries.
- The shoe's edges flicker, as above.

## The price of the sheets

Her walk's pictures are 34, 28, 14 and 28 px wide by the way she faces, twice round, and 50 high (`art/illustrated/mother/`). Each
takes 2 px more both ways on the page. In thousands of pixels of the page, for one parent, and in MB in memory at 4 bytes a pixel:

| Pictures a cycle | Eight ways | Sixteen ways |
|---|---|---|
| 8 | 93 (0.37 MB) | 186 (0.75 MB) |
| 16 | 186 (0.75 MB) | 373 (1.49 MB) |
| 32 | 373 (1.49 MB) | 745 (2.98 MB) |

The eight ways between today's are taken to be as wide as the mean of their neighbors, and the space that packing leaves over is not in
it. The mother's whole page is 542 by 418 today, 227 thousand pixels, with the run and the pictures of carrying the baby. A page may be
2048 by 2048, 4194 thousand.

## Making it again

Source revision: `6e14eb6887a38895e7d7ad603a37ae1aa04199ed` for the game's pictures and the older folders' scripts; the scripts are the ones beside this
file. Blender 5.2.5 LTS, with no window. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/leafy-stork-planted-walk-2026-12-21
MODEL=docs/evidence/amber-tapir-her-torso-upright-2026-12-15/upright.py
BLENDER="blender --background --factory-startup --python-exit-code 1 --python"
$BLENDER $MODEL -- --out "$SCRATCH/walk-32" --gait walk --frames 32 --view side --view back
$BLENDER $HERE/feet.py -- --out "$SCRATCH/feet.json"
uv run python $HERE/planted.py --renders "$SCRATCH/walk-32" --feet "$SCRATCH/feet.json" --out "$SCRATCH/clips"
uv run python $HERE/check.py --feet "$SCRATCH/feet.json" --clips "$SCRATCH/clips" --out "$SCRATCH/clips/foot-check.png"
for WALK in M N; do
    $BLENDER $HERE/north.py -- --walk $WALK --out "$SCRATCH/$WALK" --gait walk --frames 32 --view back
    $BLENDER $HERE/feet.py -- --walk $WALK --out "$SCRATCH/feet-$WALK.json"
done
$BLENDER $HERE/north.py -- --walk M --stroller --out "$SCRATCH/M-stroller" --view back
$BLENDER $HERE/north.py -- --lengths
uv run python $HERE/tries.py --renders "$SCRATCH/walk-32" --feet "$SCRATCH/feet.json" --tries "$SCRATCH" \
  --street docs/evidence/azure-lynx-all-the-fronts-2026-12-19/street.png --out "$SCRATCH/clips"
```

The model is the one whose pictures the game has: `planted.py` stops unless the game's 8 pictures of each way are every fourth of the 32,
pixel for pixel. The 8 and the 16 are taken out of the 32.
