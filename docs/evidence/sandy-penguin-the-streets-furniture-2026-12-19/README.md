# What stands on the streets and in the parks of the bigger city, modelled in full

Pictures for the first half of step M4, "furniture", of the plan `docs/todo/2026-12-14-sandy-penguin/plan.md` (section 5): trees, lamps,
traffic lights, the quay's rail, benches, a fountain, a statue, hedges, flower beds, a playground and the small things on a sidewalk, each
beside what the game draws today.

**What the player is shown:** `street.png`, one whole crossing, and `park.png`, one whole park, both as large as on the screen; then each
group beside today's.

**What the player is asked:**

1. Does anything look wrong, or like something else than it is? Any one thing can be turned down alone.
2. The tree on a sidewalk: the small one of 72 pixels, which the plan has, or the one of 5 meters beside it (`street-trees.png`)?
3. Which of the things the game does not have today are wanted at all: street lamps, park lamps, lights for people on foot, litter bins,
   flower beds, the slide, the sandbox and the seesaw? (Whether some parks get hedges is a question of its own, the entry feathery-hawk.)

The review items are `docs/review/2026-12-14-sandy-penguin-dusky-otter.md` and `2026-12-14-sandy-penguin-plucky-newt.md`.

**Claim.** Each thing is a model at the plan's 25 pixels a meter, seen by the game's camera in the light of the new fronts and roofs, and
each shadow is worked out from its model.

**Limits.** Nothing here is in the game, in `art/` or on an atlas page. The pictures are put together and not captured from a run, and where
things stand in them is picked by hand. Nothing moves: the fountain's water and the swings are one picture each, as today.

## The list

Everything the game draws today on a sidewalk, on a square, at the quay and in a park that is no event, no vehicle, no person and no ground.
Sizes are width by height in pixels of the game, today's without their soft oval shadow.

| Today | Size today | Here | Size here | Parts in `renders/` |
|---|---|---|---|---|
| Street tree, two kinds | 30 by 41, 24 by 49 | three kinds, newly planted, with an iron guard or two stakes | 50 by 79 | `street_linden`, `_acacia`, `_birch` |
| none | | the tree of 5 meters, beside them | 80 by 105 | `tall_linden` |
| The earth a tree stands in, with its grate | 32 by 32 | a cast grate in a stone rim | 28 by 22 | `pit` |
| The same where a tree fell | the same picture, the grate whole | the earth torn up, no grate | 28 by 22 | `pit_torn` |
| Tree in a park or the woods: the street's two, drawn 0.75 to 1.25 times as large | 18 to 38 wide | oak, maple and birch for parks; fir, beech and a low bush for the woods | 93 by 112, 58 by 98, 56 by 95; 64 by 111, 65 by 116, 44 by 29 | `park_*`, `wood_*`, `bush` |
| Traffic light: front, side, back, the lit lamp painted on | 10 by 42 | the same three views and the mirrored side, each lamp lit, and dark for a day with no power | 20 by 80 | `signal_<way>_<lamp>` |
| Lantern at the quay | 12 by 74 | dark and lit | 22 by 94 | `quay_lantern`, `_lit` |
| Rail at the quay | 32 by 17 | a piece of two tiles | 64 by 28 | `quay_rail` |
| Park bench, from the front | 30 by 21 | from all four sides | 52 by 34, 24 by 52 from the side | `bench_<way>` |
| Fountain on a quiet square | 54 by 69 | the same: basin, column, bowl, jet | 68 by 66 | `fountain` |
| Statue on a quiet square | 54 by 93 | the same woman of green bronze with a raised arm, now with a book, on square steps | 58 by 100 | `statue` |
| Post that shuts a street to cars, seen from straight above | 12 by 12 | seen as everything else is | 14 by 28 | `bollard` |
| Garbage sack, heap of sacks | 19 by 27, 37 by 21 | the same; the heap has five and a box | 23 by 26, 51 by 36 | `sack`, `sacks` |
| Litter: apple, bag, can, cup, newspaper | 6 to 9 wide | the same, twice their true size | 10 to 22 wide | `litter_*` |
| The playground's swing frame | 44 by 32 | swings | 84 by 62 | `swing` |
| none | | slide, sandbox, seesaw | 76 by 52, 60 by 43, 76 by 33 | `slide`, `sandbox`, `seesaw` |
| none | | street lamp facing four ways, dark and lit | 18 to 35 by 88 to 99 | `street_lamp_<way>`, `_lit` |
| none | | lamp for parks and squares, dark and lit | 20 by 85 | `park_lamp`, `_lit` |
| none | | light for people on foot: stop, walk, dark, from four sides | 16 by 63 | `walk_<way>_<state>` |
| none | | litter bin | 22 by 33 | `bin` |
| none | | hedge a whole tile deep, 1.2 meters high and 60 centimeters high, in pieces that join | a tile and what stands over it | `hedge_*`, `hedge_low_*` |
| none | | a round flower bed and a long one | 64 by 45, 70 by 29 | `round_bed`, `long_bed` |

The game has no street signs, so there are none here.

**Not here, and where each is made:**

- **All ground**, the gutters, covers and curbs among it: `sandy-penguin-the-ground-2026-12-19` (pull request #2410). It has no sand yet,
  so the playground's here is today's.
- **The power station, the bridge and the tunnel at the main road's two ends, and a public building's whole house:** the second half of M4.
- **What shuts a street or a park for a day:** the fallen tree, the barriers, the cordon, the roadworks, the rubble, the crane, the fence and
  the sign of a shut park, the checkpoints' huts and booms. They stand on what they block, so they come with the sizes of what stands on a
  sidewalk (the plan, 3.8, the entry velvet-magpie). **The fallen tree needs a thought first:** it shuts a whole street, and no street
  tree here is as long as a street is wide.
- **What the resistance leaves**, chalk marks and the bag of marbles: no step of the plan has them.

## The pictures

| Picture | What it shows |
|---|---|
| `street.png`, `street-large.png` | A crossing with trees, lamps, traffic lights, a bin, her, walkers, cars and vans. Its streets are the ones the player has chosen: a sidewalk 80 wide and a road of 128 running up, one of 72 and 96 running across |
| `street-dusk.png` | The same at dusk with the lamps lit |
| `park.png`, `park-large.png` | A park on a block of 320 by 320 with a hedge and a way in at each of its four paths |
| `street-trees.png`, `street-trees-large.png` | The street trees, what is under them, the tree of 5 meters |
| `park-trees.png` | The trees of the parks and of the woods |
| `lamps.png` | The lamps by day and lit at dusk, the quay's rail |
| `signals.png`, `signals-large.png` | Traffic lights and lights for people on foot |
| `square.png`, `square-large.png` | Fountain, statue, benches, bin, sacks, posts, litter |
| `playground.png` | Swings, slide, sandbox, seesaw |
| `hedges.png` | The two hedges as rings with ways in, and the flower beds |

The large ones are three times as large as on the screen.

## Trees

- **By the plan (3.7)** a street tree is 72 pixels high, its trunk bare up to 46 and its crown 44 by 26. These are that, with the dark line
  round them 46 by 28. The plan sized the crown so that it never hides a whole person.
- **The three kinds have crowns of one size**: round and dense, broad and flat with the sky between its boughs, small and loose on a white
  trunk. The last is the youngest and stands between two stakes; the other two have a guard of iron bars.
- **The tree of 5 meters hides far more**: its crown is about three times the area. It hides somebody who stands at the wall behind it whole.
- **The parks' trees are grown ones**, so that a park looks older than the street round it. An oak's crown hides 87 by 59 pixels of what is
  behind it, more than anything does today.

## Does she see at a glance what she cannot walk through?

- **The high hedge reads as a wall**: its top is light, its side toward the street dark, and it fills its tile from edge to edge. The low one
  has the same colors and half the height. Both fill the same ground, so they block the same.
- **The fountain and the statue stand on the four tiles that block today.** The fountain's foot is 64 by 41 pixels, the statue's 54 by 35,
  where the body she meets today is a round of 52. Both feet cover the middles of the four tiles.
- **A post's ring of pale paint** shows that a row of posts is there. Today's are seen from above and read as buttons on the ground.
- **Lamps, traffic lights, trees and bins are thin**, and in the game a tree and a traffic light stop nobody. She would walk through them.
- **Nothing here looks like a mark.** There is no yellow or orange but in a lit lamp and the traffic light. The reds are dull: the swings',
  the slide's and an apple's. The flowers are white, lilac, pink and blue.

## The shadows

A shadow falls west and south by half the height of what throws it, as the people's, the cars' and the roof things' do, worked out from the
model. `renders/parts.json` has each as outlines around the middle of the foot, with the gaps in them, beside the foot's place on the picture,
the ground it covers and the thing's height. Where two shadows meet it gets no darker. Today's things throw a small oval.

## What looks weak

- **A crossing with all of it is crowded.** Four traffic lights, two lights for walkers and two lamps stand round one junction in `street.png`.
- **From the side and from behind, the light for people on foot tells little**, and the traffic light's lamp from the side is 3 pixels wide, as
  it is today. The green figure's legs merge at the game's size.
- **The bars of the guard round a young trunk** are a gray tangle at the game's size, and so is their shadow.
- **The fir** is stiff, like a toy, and its boughs reach the ground, so it hides more than a leaf tree.
- **The torn earth of a fallen tree** reads as a hole more than as earth.
- **A hedge's way in on its east or west side looks smaller than it is**, since the hedge behind it stands up over it. Three tiles are open on those sides
  in `park.png` and two in `hedges.png`.
- **The lit lamps throw no light** on the ground round them.
- The playground's blue and red are the brightest things in a park after the flowers.

## What nobody asked for

- **Everything in the list with "none" under today**, but for the tree of 5 meters (the plan), the hedges (the entry feathery-hawk) and the
  flower beds and bins (the orchestrating session's list).
- **The kinds of trees**, the guard, the stakes, the grate, and that parks and woods have trees of their own.
- **The street lamp's bent top** and that all lamps are dark green iron.
- **The light for people on foot is a red figure over a green one**, as in much of Europe, since the traffic light has those colors already. In the
  United States it is an orange hand and a white figure.
- **Square steps under the statue**, and the book. Today's round base is drawn as if seen from straight above.
- **The bench's sizes are those of `dappled-gecko-bench-from-the-side-2026-12-19`** to the unit, so that the people who sit on that one sit on
  this; its look is now that of the new fronts.
- **A hedge's tile is 32 wide and 24 deep**, the player's tile of the streets (inbox #2425).
- **Litter at twice its true size**; at its true size a can is 3 pixels.

## What putting it into the game needs

- **Numbers that are worked out from a picture's size today must be set first, or they change with it:** how far an event keeps from a street
  tree (`TreePictures.widest_reach()`, 0.28 of the picture's width: from 8 to 14 pixels, or 22 with the tree of 5 meters), how far apart a park's trees stand
  (`City._min_tree_spacing()`: from 38 to 116 pixels, so ten no longer fit a park), the size of the place under the swings where day 12's task is
  done (`Prop.swing_frame_base()`), and a post's body (`Prop.bollard_shape()`).
- **A park tree is drawn 0.75 to 1.25 times its size today**, which would blur these. The three kinds take the place of that.
- **The fountain's and the statue's body** made to fit the new foot, and both drawn from its middle as today.
- **A street lamp, a light for people on foot, a bin, a flower bed and a hedge need a place**: no rule of the city puts one anywhere. A hedge also
  blocks, which the entry feathery-hawk designs.
- **A lit lamp drawn over the dusk.** The game's tint turns everything blue, the lamp's glass too; in the pictures the light is left out of it.
- **The traffic light drawn whole for each lamp** in place of a painted patch, or the lamp cut out of these.
- **Shadows from outlines**, as the roof things have them, in place of ovals.

## Make them again

Made at 55cdbd1f31f36f03d682d27d734b6955b32c5313 of `refs/pull/2433/head`, with Blender 5.2.5 LTS, with no window. The streets
and the ground are taken from two pull requests that are not merged yet: 2422 at ab0d38fa5f6105e46bf5da7299d5afd9c19568de and 2410
at a09b67948439167e75b9d21fbd4bdd4375fd849f. Once their folders are on main, the two `git archive` lines are not needed. From the
root of the repository, `DIR` a
folder outside it:

```bash
here=docs/evidence/sandy-penguin-the-streets-furniture-2026-12-19
git fetch origin refs/pull/2422/head refs/pull/2410/head
git archive ab0d38fa5f6105e46bf5da7299d5afd9c19568de docs/evidence/golden-pelican-a-van-fills-its-sidewalk-2026-12-19 | tar -x
git archive a09b67948439167e75b9d21fbd4bdd4375fd849f docs/evidence/sandy-penguin-the-ground-2026-12-19 | tar -x
tools/svg-preview.sh --scale 1 --out DIR art/props/{tree_a,tree_b,tree_pit,signal_head,signal_head_back,signal_head_side}.svg \
    art/props/{quay_lantern,quay_rail,bollard,statue,fountain,swing_frame,garbage_sack,garbage_sacks_pile}.svg art/crowd/park_bench.svg
blender --background --factory-startup --threads 8 --python-exit-code 1 --python $here/make.py -- --out $here/renders --card
uv run python $here/sheets.py --today DIR
```

`--card` renders on an NVIDIA card through CUDA; without it the processor does. `--only NAME ...` makes some things or pages alone.

- `make.py` renders every thing with its shadow; `trees.py`, `lights.py`, `square.py` and `garden.py` have the models.
- `stand.py` names where the camera, the light, the lines and the shadows come from: the folders of the first shop and of the roofs, unchanged.
- `sheets.py` puts the pictures together. The people, the cars and the houses are those of the folders it names.
