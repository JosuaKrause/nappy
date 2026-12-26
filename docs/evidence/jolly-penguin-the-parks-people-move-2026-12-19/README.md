# The people of a park, each with a small motion

Who sits on a bench, who stands on the grass and a child on the sand, modelled in Blender in the poses a small motion
needs, and shown moving, for the queue entry jolly-penguin, every person who stands in one place has some motion. The
pictures here are put together to look at and are no capture of the game; `people.py` also installs the game's own
(below), and what the game shows is in `docs/evidence/jolly-penguin-park-people-in-the-game-2026-12-19/`.

**Claim.** A blink, a breath, a turn of the head and now and then another way of sitting or standing can all be seen at
the size on screen, and no two of the people shown move in step.

**Limits.** The clips are put together from pictures and are no capture of the game. The ground, the trees and where
everybody is are picked by hand. No phone was measured: the cost below is counted from the clock the people move by.

## The pictures

| Picture | What it shows |
|---|---|
| `1-a-park-2.webp` | Four people on benches, three on the grass and two children, 15 seconds, at the size on screen. The mother walks past once each way |
| `2-a-park-larger-2.webp` | The same, twice as large |
| `3-each-motion-alone-2.webp` | Every motion alone, twice as large as on screen |
| `4-who-they-are-2.png` | The four grown-ups and the two children, then every head: from the front, facing right, from behind |
| `5-sitting-2.png`, `6-standing.png`, `7-playing.png` | Every pose by its name, from four sides |
| `8-today.png` | The same park with the people of today, who stand still. They and their benches are only drawn from the front |

## What moves

| Motion | Who | How often | How much of the picture changes, from the front and from the side |
|---|---|---|---|
| Blink | everybody | every 2.5 to 5.5 seconds, shut for 0.17 | 10 and 4 pixels; a child's 10 and 3 |
| Breath | who sits or stands | in and out in 3 to 4.4 seconds; the chest and the head rise by one pixel | 119 and 98; sitting 140 and 95 |
| Head turned by 32 degrees to one side | everybody | every 4 to 8 seconds or a little more, held for 1.2 to 2.8 | 28 and 42 |
| Weight on the other leg | who stands | every 3 to 6 seconds, over a picture with the weight on both | 325 and 213 |
| Another way of sitting | who sits | every 5 to 10 seconds, over three pictures of 0.15 seconds each | not counted |
| Digs, or smooths a heap of sand | a child | two to four strokes, then a rest of 0.8 to 2.6 seconds | 123 and 109; 55 and 19 |

A pixel is one of the picture, two by two on screen. Nothing had to be made larger to be seen.

Everybody has a clock of their own: each wait above is drawn by chance between its two ends, from a seed of the person's
own. The clock is never told where the mother is. No motion lifts a hand over the elbow, and none flashes. In the clip
two people of a kind are in the same picture for at most 34% of the time, because both happen to look ahead and breathe
out in the same pose.

In the clip the breaths are stretched a little, so that a whole number of them fills the 15 seconds, and everybody is
back in the first pose at the end.

## How a person is put together

Three pictures, the coat, then the hands and legs, then the head:

- **The coat** is in greys, for the game to tint as today, and the same for everybody. Breathing in changes only this one.
- **The hands, legs and shoes** are one person's own.
- **The head** is a picture of its own with its place written beside each coat. One set of them serves who sits and who
  stands. A blink or a turn of the head changes only this one, and a breath moves it up by a pixel.

The hands stay where they are while the chest rises; in the model, arms that hang nearly straight go up with it. So the two
were compared with a picture rendered whole. In 14 of the 36 poses and sides, one to six pixels differ. Four of these were
looked at enlarged, and no gap shows between a sleeve and its hand.

The grown-ups are the crowd's modelled pedestrian (`docs/evidence/speckled-magpie-blender-walker-2026-12-13/`), in the
seat of `docs/evidence/dappled-gecko-bench-from-the-side-2026-12-19/`. That pedestrian wears dark glasses, behind which no
blink shows, so nobody here does. The child is a model of its own, 1.06 m tall, with a head nearly as large as a
grown-up's and short limbs. A child who faces left is left-handed: with the pail on the far side, the face would hide it.

On day 12 the police walk the park's people out. A kneeling child would slide out with its pail and its sand, so the same
child is also rendered on its feet, standing and in two steps, and its pail and sand once more without it, to stay.

## What it costs

Counted the entry's way, as how often a person is drawn anew. Ten minutes of the clock of six people of each kind:

| | Drawn anew a second | Of these the coat | Hands and legs | Head | The head only moved |
|---|---|---|---|---|---|
| Who sits | 1.5 | 1.0 | 0.5 | 0.5 | 0.8 |
| Who stands | 1.5 | 1.0 | 0.4 | 0.5 | 1.0 |
| A child | 2.5 | 2.0 | 2.0 | 0.5 | 0.4 |

The entry hoped for less than one a second. A breath is two of them, in and out. Somebody who changes the pose also gets
another shadow: about once in 8 seconds where one sits, and once in 2.4 seconds where one stands, which has three stances.

A park of one block has three grown-ups and two or three children today: 10 to 12 a second. The largest has 23 grown-ups:
42 a second, if all of them were on screen at once, which they never are. The crowd was measured at 434 a second
(`docs/evidence/teal-osprey-modelled-pedestrians-2026-12-13/`), on a desktop computer.

**Canvas items:** two for each person, as today, the person and the shadow. The three pictures can be drawn one over the
other on one canvas, so no split into a still and a moving layer is needed for the motion. What is needed is the split of
the pictures: with the head in the same picture as the hands and legs, every look would be needed for every pose. Giving the
head a canvas of its own costs one more item for each person. It saves drawing the coat again at a blink, and a head that
only moves is not drawn anew at all. Which of the two is cheaper on a phone has to be measured there.

**Pictures:** 506 for everybody from four sides, 44 shadows among them, and 3 pieces of the bench that stand before who sits
on it. Cut to what is on them they hold 152,000 pixels, a square of 390. Without the views from behind it is about a quarter
less.

## Make them again

`people.py` renders the parts with Blender 5.2 and no window, in about ten minutes; `park.py` puts them together and
prints the numbers above. The parts are not kept here. From the root of the repository, with `DIR` a folder outside it.
Made from main at 340571419da498a881af522b6e7bed20a48c045b. The game's own pictures come from there too.
Rendered in one run and in four, one for each `--only`, the pictures of the parts are the same byte for byte.

The parts `foot`, `bench` and the pictures of what a child leaves are the game's alone and are in no picture here.

```bash
here=docs/evidence/jolly-penguin-the-parks-people-move-2026-12-19
tools/svg-preview.sh --scale 1 --out DIR/today art/crowd/park_bench.svg \
    art/crowd/park_{sitter,stander,child}_{body,trim}.svg
blender --background --factory-startup --python-exit-code 1 --python $here/people.py -- --out DIR/people
uv run python $here/park.py --renders DIR/people --today DIR/today --out $here
```

## The pictures of the game

```bash
blender --background --factory-startup --python-exit-code 1 --python $here/people.py -- --out DIR/people \
    --game art/illustrated
```

After rendering, `--game` cuts each kind to the smallest canvas that holds all its pictures and writes those the game shows to
`art/illustrated/park-people/`, their shadows to `art/illustrated/long-shadows/park_*.png`, and to `places.json` beside the
pictures every canvas, its ground point and the place of the head in each pose. `--only --game art/illustrated`, with no part
named, installs from a folder already rendered. The game shows who sits from the front, who stands and who plays from the
front and both sides, and a child on foot from all four; the rest stays in `DIR`. The pictures are lines of
`assets/atlases/membership.json`, and the code's copies of the places (`src/city/park_person_look.gd`) are held to
`places.json` by `tests/test_park_person_look.gd`.

**The bench is 30 pixels long here, not the 48 of the pictures above**: the game's people keep 32 pixels clear for a bench,
and its two end legs stand where the legs of the game's old bench stood.
