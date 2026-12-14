# golden-magpie: the mother and her stroller modelled in Blender, beside today's

Evidence for the first item of the queue entry golden-magpie, a trial: the mother and her stroller
modelled in Blender, standing, walking and running in all eight directions beside today's drawings.
Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** One model gives every picture the game draws of the pair: the same woman and the same
stroller from every side, both hands on the bar in every picture, in today's colors, lines and few flat
steps of color. **Limits.** The clips are put together from the pictures and not captured from a run. The
father and the pictures of her carrying the baby are not modelled, though the father can be a second
`Dress` on the same figure.

## What is in the folder

- `head-and-arms.png`: her face, hair and arms. Today's and, under it, the new one are the game's pictures ten
  times as large, in hard pixels. The last row is the model's render, finer than anything the game draws.
- `head-angles.png`: her head at the game's size, turned down by 11, 18, 22, 26, 28 and 30 degrees, under
  today's. 28 is the one in every other picture here.
- `standing.png`: both pairs standing in the eight directions, in the same three rows five times as large, and
  at the size on screen.
- `walk-straight.webp`, `walk-diagonal.webp`, `run-straight.webp`, `run-diagonal.webp`: both pairs moving
  at the game's speed in all eight directions, enlarged twice with hard pixels. The view follows them.
  `walk-on-screen-*.webp` and `run-on-screen-*.webp` are the same at the size on screen.
- `turning.gif`: both pairs turning once round on the spot through the eight directions.
- `sheet-walk.png`, `sheet-run.png`, `sheet-stroller.png`: every picture, labelled, beside today's.
- `street.png`: both pairs among the crowd's pedestrians, with the modelled car on the road.
- `frames-mother.png`, `frames-stroller.png`: the pictures themselves at the game's size, a row a view.
  Hers has her standing, then eight of the walk and eight of the run.
- `proportions.json`: the numbers behind the table of proportions below.
- `figure.py`: her shapes and the marks on them. `mother.py`: how she stands, the stroller, the camera and
  the lines. `stand.json`, `walk.json`, `run.json`: the poses. `compose.py`: the reduction to the game's
  size, the sheets and the clips.

The clips are animated WebP, since a GIF of them, with the whole ground moving, is four times as large.
The paving in them is the game's in three of its colors, to keep them small. Each repeats without a jump
after whole tiles and whole cycles, for which today's pair is paced within 3 in 100 of the game's and the
new one within 1 in 100 of its own rate. Each clip has a palette of 151 to 162 colors taken from its own
frames. `compose.py` holds every pixel of every frame against the picture it came from and stops when one is
more than 14 of 255 off in a channel; the furthest is 13 in the WebP clips and 14 in `turning.gif`.

## Making it again

Source revision: today's pictures, the pedestrians and the paving are the ones at
`0094068b7ecba344832edbb54f8a546fa33e4be5`; the scripts are the ones beside this file, reachable through
`refs/pull/2208/head`. Blender 5.2.5 LTS, with no window. From the repository root, with `$SCRATCH` a fresh
folder:

```sh
HERE=docs/evidence/golden-magpie-blender-mother-2026-12-13
blender --background --factory-startup --python-exit-code 1 --python $HERE/mother.py -- --out "$SCRATCH/renders"
for DOWN in 11 18 22 26 30; do
    blender --background --factory-startup --python-exit-code 1 --python $HERE/mother.py -- --out "$SCRATCH/down-$DOWN" --gait stand --head-down $DOWN
done
uv run python $HERE/compose.py --renders "$SCRATCH/renders" --angles "$SCRATCH"/down-* --out "$SCRATCH/pictures"
```

Two runs into empty folders write the same bytes. `mother.py --blend FILE` also saves the
scene, which is over 4 MB and is not kept here; rendered from it a picture has no lines, which the script draws. `street.png` also reads the pictures of the modelled car
from their evidence folder (`--evidence` says where that is).

## What the player has said of these pictures, and how the model answers

- The arms of today's are too long, and the legs bend twice (PLAYTEST-42): her arm is 0.30 of her
  height long; each leg has one knee and each arm one elbow.
- The arms of the model before were too long, so that they seemed to sag (inbox #2219 in
  sandy-ibis): they were a quarter longer. Now they run to the bar with the elbow bent 52 degrees standing,
  53 to 66 walking and 68 to 76 running.
- The hands connect with the stroller (PLAYTEST-65): the middle of each hand is 0.0 pixels off the bar in
  every picture and direction, and `mother.py` stops at half a pixel.
- Feet and wheels at one height (PLAYTEST-65): from the side the near wheels stand about 2 pixels under the
  row of her shoes. They are nearer to a camera that looks down; only wheels as close together as her feet
  would stand in her row.
- Each leg in front in turn (PLAYTEST-65): the second half of either cycle is the first with the legs
  exchanged.
- The canopy is open toward the handle, and the wheels point the way she walks (PLAYTEST-65): the stroller is
  one solid thing that is turned as a whole.
- The handle hidden from the south (minty-hedgehog): not so here. The bar and her hands on it show above the
  hood, because the bar is one solid piece and the hands hold it. The player has seen it so in the turning
  clip of the model before and said that the turning looks good.
- She is the illustrated mother, with her grace (inbox #2214 in woolly-lemur): her outline shares 74 to 90 in
  100 of today's. Her hair is parted over her left eye and longer over her right cheek, and she has a nose. She wears jeans with worn thighs, a side seam and a turned-up cuff.
- She looks at the baby in the stroller, which sets the angle of her head (inbox #2214 in woolly-lemur): her
  head is turned down 28 degrees in every picture, and the baby's face is 33 or 34 under her eyes. The last
  5 or 6 are what the face costs, as the next section says.
- "okay I like the new face" (inbox #2224 in mossy-badger) was said of a close-up of the model's render, ten
  times as fine as the game's picture, in which most of that face was lost. The face here is made for the
  game's picture, as the next section says, and the player has not judged it.
- 1.7 walking cycles a second in every direction (inbox #2214 in woolly-lemur).
- A run of her own with the hands on the stroller (inbox #2204 in bouncy-hedgehog): below.

## A face at the game's size

In the game's picture her face is six pixels wide and five high. Reduced from a finely painted one, an eye
fell across two or four pixels, the brows and the nose were gone, and the pixels changed from picture to
picture as her head moved by parts of a pixel. What works instead, all of it in the model and the render:

- **Her head is held on the game's pixels.** Its turn is the same in every picture, 28 degrees down, and
  `steadied()` moves it by up to half a pixel each way, so that the eye nearer the camera is on the middle of
  a pixel. Her head then only moves by whole pixels. `compose.py` lays the heads of all 17 pictures of a view
  on each other: no pixel of her hair, her eyes and her nose differs by more than 3 of 255, and it stops over 4. Under
  them her face is bowed into the collar, which passes before the edge of her jaw as she moves.
- **Each feature is a `Mark` that fills whole pixels** and is laid flat to the camera at its place on the face,
  moved from there by under half a pixel: an eye is one dark pixel, with a tone over it for the
  lid of an eye that looks down; the shade beside the nose is one pixel under the eyes; the mouth is a faint two in the
  row below. Seen from the side or behind, a mark that is turned away is not drawn.
- **Her look is the turn of her head.** An eye of one pixel points nowhere. Bowed, she shows more of her crown,
  her face sits lower in her hair, and from the side the line of brow and nose points into the stroller. At 11
  and 18 degrees she looks ahead, over the hood. 28 is the steepest angle at which both eyes, the nose and the
  parting still read (`head-angles.png`): at 30 the parting over her left eye is down to one pixel and the hair
  comes to her eyes. How far a mark is turned from the camera is counted without the bow of her head, or the
  farther eye would be gone in the diagonals.
- **The nose stands out by a pixel in profile**, blunt, over a chin that comes forward: without one a bowed face
  is a wedge with the nose at its point. The line round the face is a light brown that lets the nose show.
- **The hair is drawn back a little** over her right eye, which it hid going east. The parting and the long
  side stay. It is longer at the nape, which would show over the collar as she looks down.

Tried and not kept: the painted features only made larger, which still fell between pixels from side to side;
a straight lash, or a thicker one over the lowered eyes, which frowns; a nose as a ball of skin, which looked stuck on; a nose shade two pixels wide,
which reads as a mouth; a redder or fuller mouth, which reads as painted lips; the eyes a pixel lower on the
face, which leaves a high bare forehead from the side.

**What still does not read:** from the diagonals the nose is a tone beside the mouth and hardly more, the lash
and the mouth are tones and no shapes, and from the north-east only hair shows.

## One scene, one camera

- **The stroller is one solid thing.** A direction is the whole of it turned by a multiple of 45 degrees.
  `mother.py` measures the handle and both side tubes in all eight directions and stops when a length differs.
- **She and the stroller stand in one scene before one camera** that looks down 25 degrees, and are written
  as two pictures, as the game draws them. Where a hand closes round the bar it is in front of it, so the
  stroller's picture has a gap there in the views where the game draws the stroller over her.
- **She has eight views and nothing of her is mirrored** (inbox #2222 in sandy-ibis), because her haircut is one-sided and the light on
  her comes from one side. The arm and the leg away from the camera are the darker ones.
- **The stroller has five views and is mirrored to the west.** It and the baby are the same on both sides and
  its light comes from the front. `mother.py` renders it to the west too: at the game's size it differs from
  the mirrored picture by at most 1.6 of 255.
- **She is as high as today's mother**: standing, the opaque box of her picture is 45 pixels high in all eight
  views, as today's is in every view. `HER_SIZE` in `mother.py` scales her as a whole, and the stroller and its
  bar keep their size. `SET_BACK` stands her 0.8 pixels further back, so that the smaller arms need not bend more.
- **The tub hangs low on plain wheels**, as today's does. It rests on a dark block over each axle, and the
  wheels stand 12.8 pixels apart under a tub 20.8 wide. Seen from the front a tire is a dark upright bar and reads
  as a post, so each wheel's rim stands a pixel out of its tire on the outer side, lighter, as today's has it, and
  the block is narrow enough that ground shows between it and the wheels.

## The walk and the run

| | Cycles a second | Ground a cycle | A standing foot slides, a step: east | diagonals | north, south |
|---|---|---|---|---|---|
| Walk, 92 pixels a second | 1.7 | 54 | 3.5 | 12.4 | 17.1 |
| Run, 168 pixels a second | 2.2 | 76 | 1.1 | 10.1 | 14.2 |

A cycle is two steps. Today's pictures take 1.3 cycles a second walking and 2.4 running. The camera sees a
step away from it at 0.42 of its length, while the game's ground is as long north as it is east, so no step
she can take closes the rest of the slide.

**Her feet stay clear of the wheels.** In the picture from the side at least 2.1 pixels of ground show
between her shoe and the stroller's rear wheel in every picture of both gaits, the lines taken off, and
`mother.py` stops under 2. So she reaches further behind than in front, and in the walk leaves over the
toe's tip. A longer stride would slide less to the east and put her shoe on the wheel. She and the stroller
are turned as one, so they are as far apart on the ground in every direction. In the pictures to the
south-east and south-west the near wheel stands before her front foot and covers up to 4 pixels of it, and
to the south and north she walks between the wheels, with 1.6 pixels beside each shoe.

The run is posed by hand. She leans 11 degrees, against 6 in the walk, her hands stay on the bar, and for 3
parts in 8 of every step neither foot is down; pictures 4 and 8 show that. The hem of her coat goes with her
thighs, and no leg comes through it. Her hair keeps its shape.

**The wheels** turn in four pictures for half a turn. At the size on screen this hardly reads from the side
and the diagonals and not at all from the front and the back. In the clips, which show fewer
pictures a second than the game, the spokes can seem to turn backwards.

## Where the stroller stands before her

It goes round her on a circle of 28 pixels on the ground, which the camera sees as an ellipse. The table has
the offset of the drawn stroller from her feet, x to the right and y down; west has the x reversed. Today's
are what `Stroller.pram_draw_offset()` gives in the middle of each direction, and place the bottom middle of
the stroller's picture. The new ones place the ground under the middle between its wheels.

| | East | South-east | South | North-east | North |
|---|---|---|---|---|---|
| Today | 24, 0 | 17, 4.5 | 0, 6.3 | 17, -6.4 | 0, -11.9 |
| This model | 28, 0 | 20, 8 | 0, 12 | 20, -8 | 0, -12 |

## What it would cost in the game

| | Today | New |
|---|---|---|
| Her pictures, pushing | 15: three poses in five views | 136: standing, eight walking and eight running, in eight views |
| Her canvas and the pixel her feet stand on: side | 26 by 46; 13, 46 | 34 by 46; 17, 44 |
| Diagonals | 26 by 46; 13, 46 | 28 by 49; 14, 44 |
| Front and back | 24 by 46; 12, 46 | 14 by 50; 7, 44 |
| Stroller's pictures | 5, drawn 7/6 as large | 5, or 20 with turning wheels, drawn as they are |
| Stroller's canvas and ground pixel: side | 36 by 30; 18, 30 | 34 by 36; 19, 32 |
| Front diagonal | 36 by 30; 18, 30 | 36 by 40; 20, 33 |
| Front | 30 by 30; 15, 30 | 24 by 39; 12, 34 |
| Back diagonal | 36 by 30; 18, 30 | 36 by 39; 20, 33 |
| Back | 30 by 30; 15, 30 | 24 by 38; 12, 32 |
| Her atlas page, with today's 15 carrying pictures | 168 by 242, 158 KiB in memory | 424 by 553, 915 KiB |
| The stroller's page | 104 by 66, 26 KiB | 78 by 123, 37 KiB; 142 by 206, 114 KiB with turning wheels |

The pages are what the game's own packer (`AtlasLibrary.plan()`) makes of these sizes, at four bytes a pixel.
A run loads the page of one parent.

**What the game needs to take them:** eight views of her in place of five and a mirror, the run's pictures
when she runs, and the stroller placed by the offset of the view that is drawn, in place of the formula that
follows her facing smoothly, or the bar leaves her hands between two directions. Only the drawing needs these
offsets: the stroller's body stands 14 pixels ahead of her and stays there.

## Her proportions, standing

Each as a share of her height, measured on today's pictures and on the model's render: today's / this model.

| | Side | Front diagonal | Front | Back diagonal | Back |
|---|---|---|---|---|---|
| Head | 0.20 / 0.25 | 0.22 / 0.25 | 0.22 / 0.23 | 0.20 / 0.25 | 0.20 / 0.25 |
| Shoulders | 0.22 / 0.24 | 0.29 / 0.26 | 0.31 / 0.27 | 0.22 / 0.25 | 0.29 / 0.27 |
| Waist | 0.16 / 0.18 | 0.22 / 0.22 | 0.24 / 0.24 | 0.20 / 0.16 | 0.20 / 0.20 |
| Hem | 0.22 / 0.24 | 0.27 / 0.27 | 0.29 / 0.29 | 0.27 / 0.27 | 0.29 / 0.28 |
| Coat length | 0.44 / 0.44 | 0.42 / 0.42 | 0.42 / 0.43 | 0.44 / 0.43 | 0.44 / 0.43 |
| Both legs at the knee | 0.11 / 0.11 | 0.16 / 0.15 | 0.16 / 0.16 | 0.16 / 0.15 | 0.16 / 0.16 |
| Both legs at the ankle | 0.11 / 0.10 | 0.13 / 0.14 | 0.16 / 0.15 | 0.16 / 0.13 | 0.16 / 0.16 |
| Hands above the ground | 0.55 / 0.55 | 0.54 / 0.52 | 0.54 / 0.49 | 0.55 / 0.59 | hidden |
| Of the two outlines, shared | 0.74 | 0.82 | 0.90 | 0.77 | 0.84 |

## Where the model leaves the drawing, and what was hard

- Her head is turned down to the baby, 28 degrees in every picture. Today's looks ahead.
- She holds a bar across, where today's stroller has a bent arm. The tub has a level rim, and the baby lies
  under the hood with its face to her.
- A one-sided haircut is what a mirrored picture cannot carry, and it is why she has eight views.
- The camera that shows the bar and her face from the front also draws the near wheels lower than her feet,
  and shortens every step to the north and south. Both are measured above and neither can be modelled away.
