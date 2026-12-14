# golden-magpie: the father modelled in Blender, beside today's

Evidence for the queue entry golden-magpie, a trial: the father modelled in Blender, pushing the stroller of
the mother's trial, standing, walking and running in all eight directions beside today's drawings. Nothing
here is in the game, in `art/` or on an atlas page.

**Claim.** The mother's scene takes a second parent: his own body, face, hair and clothes before the same
stroller and the same camera, both hands on the same bar in every picture, with her steps and a face that is
made for the game's size. **Limits.** The clips are put together from the pictures and not captured from a
run. The pictures of him carrying the baby are not modelled, and the player has not judged his face.

## What is in the folder

- `head-and-arms.png`: his face, hair and arms. Today's and, under it, the new one are the game's pictures ten
  times as large, in hard pixels. The last row is the model's render, finer than anything the game draws.
- `head-angles.png`: his head turned down by 11, 18, 22, 26, 28 and 30 degrees, in the game's pictures only.
- `standing.png`: him and the stroller standing in the eight directions, in the same three rows, and at the
  size on screen.
- `both-parents.png`: the modelled mother and the modelled father with the one stroller, as the game would
  draw them, as the model renders them, and at the size on screen.
- `walk-straight.webp`, `walk-diagonal.webp`, `run-straight.webp`, `run-diagonal.webp`: today's and the
  new one moving at the game's speed in all eight directions, enlarged twice with hard pixels. The view
  follows them. `walk-on-screen-*.webp` and `run-on-screen-*.webp` are the same at the size on screen.
- `turning.gif`: both turning once round on the spot through the eight directions.
- `sheet-walk.png`, `sheet-run.png`: every picture, labelled, beside today's.
- `street.png`: both among the crowd's pedestrians, with the modelled car on the road.
- `frames-father.png`: the pictures themselves at the game's size, a row a view: standing, then eight of the
  walk and eight of the run.
- `proportions.json`: the numbers behind the table of proportions below.
- `father_figure.py`: his shapes and the marks on them. `father.py`: his measures, and the few numbers his
  steps add to hers. `show.py`: today's pictures of him, the sheets and the clips.

The stroller, the camera, the light, the lines, the poses, the checks and the reduction are the scripts and
tables in `docs/evidence/golden-magpie-blender-mother-2026-12-13/`, which these import and do not change. A
change there changes him too, and `father.py` stops when a name it replaces is gone. His renders keep her
script's file names.

## Making it again

Source revision: today's pictures, the pedestrians and the paving are the ones at
`ab654b62a7cbc0bae16d46036b1e0bc38e0e1ad0`; the scripts are the ones beside this file and in the mother's
folder, reachable through `refs/pull/2225/head`. Blender 5.2.5 LTS, with no window. From the repository root,
with `$SCRATCH` a fresh folder:

```sh
HERS=docs/evidence/golden-magpie-blender-mother-2026-12-13
HERE=docs/evidence/golden-magpie-blender-father-2026-12-14
blender --background --factory-startup --python-exit-code 1 --python $HERS/mother.py -- --out "$SCRATCH/her" --gait stand
blender --background --factory-startup --python-exit-code 1 --python $HERE/father.py -- --out "$SCRATCH/renders"
for ANGLE in 11 18 22 28 30; do
  blender --background --factory-startup --python-exit-code 1 --python $HERE/father.py -- --out "$SCRATCH/angles/$ANGLE" --gait stand --head-down $ANGLE
done
uv run python $HERE/show.py --renders "$SCRATCH/renders" --her "$SCRATCH/her" --angles "$SCRATCH"/angles/* --out "$SCRATCH/pictures"
```

Two runs into empty folders write the same bytes. `father.py` takes the options of `mother.py`.
`street.png` also reads the pictures of the modelled car from their evidence folder (`--evidence` says where that is).

## What the player has said of these pictures, and how the model answers

- The male graphics look good, and the final family of them was approved (PLAYTEST-79, PLAYTEST-104): he is
  that man. The open blue overshirt with its collar and turned-up sleeves, the pale shirt, the light jeans and
  the short brown hair swept to one side are from his pictures, and his outline shares 73 to 90 in 100 of
  today's.
- Each leg is in front in turn (PLAYTEST-79, PLAYTEST-88): the second half of either cycle is the first with
  the legs exchanged.
- The legs read as legs and do not cross (PLAYTEST-90, PLAYTEST-99): each thigh comes down from its own side
  of the hips, and the feet keep two tracks.
- The mother's arms are not to be so long that they sag (inbox #2219 in sandy-ibis): his are 0.30 of his
  height long, as hers are, and run to the bar with the elbow bent 44 degrees standing, 46 to 59 walking and
  59 to 69 running.
- 1.7 walking cycles a second in every direction, and "she looks at the baby in the stroller -- use that for
  her head angle" (inbox #2214 in woolly-lemur): both said of her, and the same for him. His head is turned
  down 26 degrees, of the 34 to 35 to the baby's face; the rest is given up for his face.
- No ears from behind (inbox #2221 in sandy-ibis, said of the pedestrian): from straight behind he has hair and
  neck alone.
- A mirrored picture may not work for a model (inbox #2222 in sandy-ibis): his hair is swept to one side and
  the light on him comes from one side, so he has eight views and nothing of him is mirrored.

## What is his and what is hers

- **The stroller is hers, unchanged**, with its offsets, and the middle of each of his hands is 0.0 pixels
  off its bar in every picture. He holds it a little wider than she does.
- **He is as high as today's father**: standing, the opaque box of his picture is 45 pixels high in all eight
  views, as today's is and as the modelled mother's is.
- **He stands 1.1 pixels behind the middle of his ground**, where she stands 0.8 behind it. Nearer, his
  larger shoes come closer to the wheel than 2 pixels.
- **His body is his own**: broader shoulders, straight from the shoulder to the hem, hips and feet further
  apart, a higher forehead, brows, a longer nose, a stronger jaw and neck, larger hands and shoes.
- **He leans less**: 3.5 degrees walking and 8 running, where she leans 6 and 11. Today's stands straight.
- **His step has a little more weight**: the knee gives 3 degrees more as a foot takes it. Everything else in
  the two cycles is hers.

## A face at the game's size

It is made with the mother's means, which her README explains (her section "A face at the game's size"): his
head has the same turn in every picture and is held on whole pixels, and each feature is a mark that fills
pixels of the game's picture. `show.py` lays the heads of all 17 pictures of a view on each other: no pixel of
the hair, the eyes and the nose differs by more than 4 of 255, and it stops over that. His collar passes before
his jaw as he runs, so the jaw is left out. What is his own:

- **The hair is short and in two tones**, light where it is swept back over the crown and dark at the sides and
  the nape, and begins high, so that a row of forehead shows over the brows.
- **A brow lies over each eye**, a brown clearly lighter than the eye. Darker it grows together with the eye to
  one tall dark mark.
- **The nose stands out further in profile**, and from the front and the diagonals it has a pixel of shade. The
  mouth shows from the front alone, and the neck is darker than the jaw, which sets the chin off.

**His head is turned down 26 degrees**, the steepest of the six angles in `head-angles.png` at which his face
reads and he stays as high as today's father from every side. The baby's face is about 34 degrees under his
eyes; an eye of one pixel points nowhere, so the rest is given up for the face. The mother's head is turned down 28. At 11 he plainly looks over the stroller. At
18 and 22 everything reads, and he still looks ahead more than down. At 26 he looks into the stroller from the
side, the front and the diagonals, and eyes, brows and nose read in the walk and in the run. At 28 the face
still reads, but from the front he is a pixel lower than from behind, and hair that makes up for it gives him a
pointed head. At 30 the collar comes up to his nose in the diagonals. His hair and the height of his head are
fitted to 26, so at some of the other angles he is a pixel higher or lower in the sheet.

Tried and not kept: more hair standing up over the forehead, as today's has, which makes him a pixel higher
from behind than from the front; a nose shade two pixels high, which reads as a beard with the mouth under it; a
mouth in the diagonals, which the collar cuts; a small chin, which leaves a bowed face a wedge with the nose at
its point; and ears that stand out, which show from behind.

**What still does not read:** from the front nose and mouth are two tones and no shapes, and his hair has a
rounder and higher crown than today's, whose front stands up, because the camera looks down on a bowed head.

**His overshirt** has broad folds and worn patches two tones apart and a darker shaded side, after today's. Fine folds
are gone at the game's size.

## The walk and the run

| | Cycles a second | Ground a cycle | A standing foot slides, a step: east | diagonals | north, south |
|---|---|---|---|---|---|
| Walk, 92 pixels a second | 1.7 | 54 | 2.8 | 12.1 | 16.8 |
| Run, 168 pixels a second | 2.2 | 76 | 0.4 | 9.9 | 14.0 |

A cycle is two steps. Why no step closes the rest of the slide to the north and south is in the mother's
README.

**From the side the stroller's near wheels stand about 2 pixels under the row of his shoes**, as under the mother's:
they are nearer than his feet to a camera that looks down. The player asked for the two on the same height
(PLAYTEST-65).

**His feet stay clear of the wheels.** In the picture from the side at least 2.05 pixels of ground show
between his shoe and the stroller's rear wheel in every picture of both gaits, the lines taken off, and the
script stops under 2. To the south and north he walks between the wheels, with about 0.9 pixels beside each
shoe, where she has 1.6. In the pictures to the south-east and south-west the near wheel stands before his
front foot and covers part of it.

## What it would cost in the game

| | Today | New |
|---|---|---|
| His pictures, pushing | 15: three poses in five views | 136: standing, eight walking and eight running, in eight views |
| His canvas and the pixel his feet stand on: side | 26 by 46; 13, 46 | 36 by 46; 18, 44 |
| Diagonals | 26 by 46; 13, 46 | 30 by 50; 15, 44 |
| Front and back | 24 by 46; 12, 46 | 16 by 50; 8, 44 |
| His atlas page, with today's 15 carrying pictures | 168 by 242, 158 KiB in memory | 382 by 610, 910 KiB |

The pages are what the game's own packer (`AtlasLibrary.plan()`) makes of these sizes, at four bytes a pixel.
A run loads the page of one parent, so his is in place of hers. The stroller's page and what the game needs
to take the pictures are in the mother's README and are the same for him.

## His proportions, standing

Each as a share of his height, measured on today's picture / on this model's render.

| | Side | Front diagonal | Front | Back diagonal | Back |
|---|---|---|---|---|---|
| Head, down to the collar | 0.20 / 0.24 | 0.22 / 0.25 | 0.24 / 0.25 | 0.20 / 0.23 | 0.20 / 0.24 |
| Shoulders | behind the arm | 0.29 / 0.30 | 0.33 / 0.32 | 0.27 / 0.27 | 0.29 / 0.32 |
| Overshirt, collar to hem | 0.38 / 0.37 | 0.38 / 0.35 | 0.33 / 0.34 | 0.40 / 0.38 | 0.40 / 0.38 |
| Hem | 0.22 / 0.21 | 0.24 / 0.24 | 0.24 / 0.25 | 0.22 / 0.24 | 0.24 / 0.25 |
| Both legs at the knee | 0.11 / 0.11 | 0.16 / 0.17 | 0.16 / 0.19 | 0.13 / 0.17 | 0.18 / 0.19 |
| Both legs at the ankle | 0.11 / 0.15 | 0.16 / 0.17 | 0.16 / 0.17 | 0.13 / 0.16 | 0.16 / 0.18 |
| Of the two outlines, shared | 0.73 | 0.80 | 0.90 | 0.79 | 0.88 |

## Where the model leaves the drawing, and what was hard

- His head is turned down to the baby, 26 degrees in every picture. Today's looks ahead.
- He is close to the bar with bent arms, where today's stands back and reaches for it. The stroller and its
  distance are the mother's.
- His sleeves end below the elbow, so his bare forearms and hands are what shows on the bar.
- The overshirt hangs close, so it does not clear his thighs at the sides as the mother's wide coat does.
  A thigh moves the cloth that lies before or behind it, and less of it near the side seam.
- His ears are hidden from straight behind.
