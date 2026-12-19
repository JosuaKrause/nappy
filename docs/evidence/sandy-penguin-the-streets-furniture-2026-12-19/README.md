# What stands on the streets and in the parks of the bigger city, modelled in full

Pictures for the first half of step M4, "furniture", of the plan `docs/todo/2026-12-14-sandy-penguin/plan.md` (section 5): trees, lamps,
traffic lights, the quay's rail, benches, a fountain, a statue, hedges, flower beds, a playground and the small things on a sidewalk, each
beside what the game draws today.

**What the player is shown:** `street.png`, one whole crossing, and `park.png`, one whole park, both as large as on the screen; then each
group beside today's.

**What the player has said:**

- The new things are liked, the lights for people on foot "for the main road", with the remark to be careful about placing them
  (inbox #2445). So all that is new stays. The lights for people on
  foot stand at the main road's crossings only. Where each thing stands is planned apart before it goes into the game.
- The oak of the park is the tree they like most, since it looks most realistic; the other trees are to look like trees as well, and which
  stand where is decided after that (inbox #2444).
- The trees look mostly good, but the birch is to be turned so that it does not look as if branches were cut on the side the player sees; up
  there the trunk is to be mostly covered by leaves; and the large trees generally look better than the small ones (inbox #2451). The maple,
  the two birches, the beech, the linden and the acacia are modelled again for it: `street-trees.png` and `park-trees.png`.
- Hedges go in park by park, some with two ways in, some with four, some parks with none (inbox #2442).

**What is open:** which trees stand where, and which size the streets get. Two things the player has said pull apart here:

- "also, trees make it harder to spot events like yeller, dog walker, etc." (PLAYTEST-58), the man who shouts and the dog walker, "so we need to be
  careful about how many we are placing";
- "also the big versions of the trees generally look better than the small versions." (inbox #2451), which says nothing of what a tree hides.

**The larger ones, 5 meters high, are the orchestrating session's pick**, told to the player with what it costs: on a street running up, a
larger tree hides somebody who stands still on two to three and a half times as much ground as a smaller one, and half of somebody for a
little longer ("What a street tree hides"). The smaller ones, 4.2 meters high, are modelled and ready. `tree-sizes-upper.png` and
`tree-sizes-lower.png` show both on a whole screen.

**Claim.** Each thing is a model at the plan's 25 pixels a meter, seen by the game's camera in the light of the new fronts and roofs, and
each shadow is worked out from its model.

**Limits.** Nothing here is in the game, in `art/` or on an atlas page. The pictures are put together and not captured from a run, and where
things stand in them is picked by hand. Nothing moves: the fountain's water and the swings are one picture each, as today.

## The list

Everything the game draws today on a sidewalk, on a square, at the quay and in a park that is no event, no vehicle, no person and no ground.
Sizes are width by height in pixels of the game, today's without their soft oval shadow.

| Today | Size today | Here | Size here | Parts in `renders/` |
|---|---|---|---|---|
| Street tree, two kinds | 30 by 41, 24 by 49 | three kinds of young tree, with an iron guard or two stakes | 74 by 109, 76 by 110, 59 by 110 | `street_linden`, `_acacia`, `_birch` |
| none | | the same three smaller, not used | 61 by 95, 62 by 95, 52 by 95 | `less_linden`, `_acacia`, `_birch` |
| The earth a tree stands in, with its grate | 32 by 32 | a cast grate in a stone rim | 32 by 27 | `pit` |
| The same where a tree fell | the same picture, the grate whole | the earth torn up, no grate | 32 by 27 | `pit_torn` |
| Tree in a park or the woods: the street's two, drawn 0.75 to 1.25 times as large | 18 to 38 wide | oak, maple and birch for parks; fir, beech and a low bush for the woods | 93 by 112, 60 by 99, 58 by 96; 61 by 109, 68 by 117, 46 by 27 | `park_*`, `wood_*`, `bush` |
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
| none | | light for people on foot, for the main road's crossings: stop, walk, dark, from four sides | 16 by 63 | `walk_<way>_<state>` |
| none | | litter bin | 22 by 33 | `bin` |
| none | | hedge a whole tile deep, 1.2 meters high and 60 centimeters high, in pieces that join | a tile and what stands over it | `hedge_*`, `hedge_low_*` |
| none | | stone gatepost, 1.76 meters high with its cap, at the ends of the high hedge beside a way in | 20 by 44 | `gatepost` |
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
| `street.png`, `street-large.png` | A crossing on the main road with trees, lamps, traffic lights, lights for people on foot, a bin, her, walkers, cars and vans. Its streets are the ones the player has chosen: a sidewalk of 80 and a road of 128 running up (inbox #2427), 72 and 96 running across ("the cross looks good now", inbox #2434, said of a crossing of these sizes), with the vans of real size that stood in it |
| `street-dusk.png` | The same at dusk with the lamps lit |
| `park.png`, `park-large.png` | A park on a block of 320 by 320 with a hedge and a way in at each of its four paths, each between two gateposts |
| `street-trees.png`, `street-trees-large.png` | The street trees in both sizes in one row with the oak, named; the same before, with the linden of 5 meters there was; what is under a tree; today's |
| `tree-sizes-upper.png`, `tree-sizes-lower.png` | A whole game screen with the larger street trees and the same with the smaller ones, while she walks on the upper sidewalk and on the lower one of a street running across. The linden on the upper sidewalk stands where the parked van is in the ground's pictures, with somebody passing behind it |
| `park-trees.png`, `park-trees-large.png` | The trees of the parks and of the woods in one row with the oak, named; the same before; the woods; today's |
| `lamps.png` | The lamps by day and lit at dusk, the quay's rail |
| `signals.png`, `signals-large.png` | Traffic lights and lights for people on foot |
| `square.png`, `square-large.png` | Fountain, statue, benches, bin, sacks, posts, litter |
| `playground.png` | Swings, slide, sandbox, seesaw |
| `hedges.png` | The two hedges as rings with ways in, and the flower beds |

The large ones are three times as large as on the screen.

## Trees

- **What makes the oak read as real is in every tree:** a trunk that widens at its foot and parts into limbs, and leaves in uneven heaps, light
  on top and dark below, on the side toward the player as much as on the others, so that no fork and no end of a limb stands bare.
- **Changed for it** (`before/` keeps them as they were at a1ae1a77f34f730d997a63dcf8144785cd93f93a):
  - **The birches**, in the park and on the street: heaps of leaves hang before the trunk too. The white trunk shows below the crown and at
    one or two places among the leaves. The park's three trunks part inside the crown; before, they stood bare under it like a fork, and the
    middle one was seen up to the top.
  - **The maple and the beech**: the crown comes down over the fork.
  - **The linden and the acacia**: the fork is inside the crown.
- **Not changed, to the byte**: the oak, whose fork shows a little under its crown and which is the tree the player likes most; the fir and the bush, which
  have no bare fork.
- **Why the larger ones look better**, the old small linden beside the old one of 5 meters: the small one's crown was a third of the tree
  (24 rows of 71 from its lowest leaves to its top), the larger one's nearly half (46 of 98), and the oak's is more; and its leaves were
  squeezed into heaps of about 20 pixels where the larger one's have 45 and the oak's 150, so that no heap showed a light and a dark side. A
  small tree was the large one drawn small. The new linden has 30 to a heap, the smaller one 40.
- **The street trees now** have their own shapes at each size, with fewer heaps on the smaller. Both crowns begin over a
  walker's head (37 pixels; a crown begins at 49 or higher). The linden dense and broad; the acacia on a leaning trunk, flat
  sprays of yellowish leaves; the birch slender. The birch is the youngest and stands between two stakes; the other two have a guard of iron
  bars.
- **The parks' trees** are the oak; the maple, an upright dome, the lightest green; the birch, three white trunks from one foot. An oak's crown hides 87 by 59 pixels
  of what is behind it, more than anything does today. Their pictures are within a pixel of the size they had.
- **In the woods** the fir has boughs of uneven length that hang and lift at the tip, and the beech dark leaves on a smooth gray trunk.
  The bush is low and loose.
- The photographs looked at are `storefront-row-taco-bell-02.jpg` and `street-block-fronts-from-above-01.jpg` (street trees in leaf from above: the leaves
  hide the trunk but for its foot), `fire-trucks-from-above-02.jpg` (how a crown breaks into sprays), `courtyard-park-01.jpg` (bare trees that part into limbs, and firs) and `street-corner-crosswalk-02.jpg`
  in `docs/reference/`. **There is no photograph of a birch there**; these are made from knowledge of the tree.

### What a street tree hides

`sizes.py` measures it: somebody of the crowd, 37 pixels high, walks behind the tree on every line of the sidewalk, along it and up it. A tree stands 57
pixels from the wall on the upper sidewalk of a street running across. A step is 27 pixels. "Hidden" is nine tenths of somebody or more.

| | Crown | Somebody hidden, walking along a street across | Walking up a street | Her with the pram, at most | A car, at most |
|---|---|---|---|---|---|
| Before: linden, acacia, birch | 42 to 46 by 20 to 23 | for 3 pixels at most | for 4 at most | 58% | 25% |
| Smaller | 46 to 58 by 34 to 35 | for 25, 18 and 16 | for 16, 12 and 17 | 80% | 34% |
| **Larger, the pick** | 69, 70 and 54 by 43 to 45 | for 19, 21 and 18 | for 28, 30 and 28 | 89% | 32% |

That is somebody who walks past. **Somebody who stands still behind a crown is hidden for as long as they stand.** This is the ground on
which their feet can be with nine tenths of them or more hidden, in pixels; the pit a tree stands in covers 864:

| | Upper sidewalk of a street across: linden, acacia, birch | Sidewalk of a street running up: linden, acacia, birch |
|---|---|---|
| Before | 13, 5 and none | 11, 2 and none |
| Smaller | 170, 103 and 109 | 243, 163 and 205 |
| **Larger, the pick** | 98, 103 and 87 | 626, 564 and 479 |

- **Walking past, the larger one hides nobody whole for longer than a step** (1.1 at most), and along a wall for about as long as the
  smaller one, since its crown begins higher and the feet show under it. Half of somebody or more is hidden for 46 to 81 pixels, two to
  three steps; behind the smaller ones for 36 to 67.
- **Standing still, it depends on the street.** Before the wall of a street across the larger one is no worse, since the wall ends the
  ground behind it. On a street running up it hides somebody on 2.3 to 3.5 times as much ground, 42 to 71 pixels north of its foot: up to
  three quarters of the size of the pit, where the smaller one's is up to a quarter or a little more.
- **What it hides of doors, alleys and ways in, and how far it has to stand from them**, is under "What putting it into the game needs".
  Straight before a door on the upper sidewalk it would hide the lowest 47 rows of the wall, where the small one hid 18. In the pictures no
  tree stands before one.
- **Nothing on the other sidewalk is hidden**: from the lower sidewalk a crown ends 7 pixels or more short of the upper curb.
- **This departs from a number of the plan** (3.7), which has 72 pixels of height and a crown of 44 by 26 so that a whole person is never
  hidden. The player's words the plan quotes there, that trees make events harder to spot, still hold: the trees stay rare, and the smaller
  ones are the other choice.

## Does she see at a glance what she cannot walk through?

- **The high hedge reads as a wall**: its top is light, its side toward the street dark (about 103 and 71 of 255, as in the pictures of
  `feathery-hawk-the-hedges-picture-2026-12-19`, pull request #2438, whose light and dark and gateposts it takes), and it fills its tile from edge to edge. The
  low one has the same colors and half the height. Both fill the same ground, so they block the same.
- **This is the hedge picked for the game**, by the orchestrating session and open to the player. Beside a way in its last piece stops short of the tile's end, and a gatepost stands in what is left, so
  that the way in keeps its whole width. The low hedge has no posts.
- **A way in on the east or west side is three tiles deep**, 72 pixels: the pick made here, open to the player, in place of the two tiles (48) of feathery-hawk's plan, since two are hard to see: the hedge south of it stands up over 13 of them
  and the gatepost there over 30. On the north and south sides it is two tiles wide, 64.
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
  Where they stand there is picked by hand; the places are planned apart.
- **From the side and from behind, the light for people on foot tells little**, and the traffic light's lamp from the side is 3 pixels wide, as
  it is today. The green figure's legs merge at the game's size.
- **The bars of the guard round a young trunk** are a gray tangle at the game's size, and so is their shadow.
- **The street trees are a little higher than the parks' maple and birch**, and the linden's crown is wider than the maple's, so that a park no longer looks older than the street
  round it but for its oaks.
- **Two street trees close together hide much of a car between them**, as in `tree-sizes-upper.png`, where they stand 72 pixels apart. The game sets them much further apart.
- **The white of the birches' trunk is a thin line among the leaves**, one or two pixels wide.
- **The beech's crown narrows to a point** over its trunk.
- **The fir's boughs reach the ground**, so it hides more than a leaf tree.
- **The torn earth of a fallen tree** reads as a hole more than as earth.
- **A hedge's way in on its east or west side** still looks smaller than one on the north side, though it is deeper.
- **The lit lamps throw no light** on the ground round them.
- The playground's blue and red are the brightest things in a park after the flowers.

## What nobody asked for

- **Everything in the list with "none" under today**, but for the smaller street trees, the hedges (the entry feathery-hawk) and the
  flower beds and bins (the orchestrating session's list).
- **The kinds of trees**, the guard, the stakes, the grate, and that parks and woods have trees of their own.
- **Three tiles for a way in on the east and west sides**, and that the low hedge has no gateposts.
- **The street lamp's bent top** and that all lamps are dark green iron.
- **The light for people on foot is a red figure over a green one**, as in much of Europe, since the traffic light has those colors already. In the
  United States it is an orange hand and a white figure.
- **Square steps under the statue**, and the book. Today's round base is drawn as if seen from straight above.
- **The bench's sizes are those of `dappled-gecko-bench-from-the-side-2026-12-19`** to the unit, so that the people who sit on that one sit on
  this; its look is now that of the new fronts.
- **A hedge's tile is 32 wide and 24 deep.** The player said that tiles can be rectangular and liked what was shown (inbox #2425 and #2427); the
  depth of 24 is the orchestrating session's pick.
- **Litter at twice its true size**; at its true size a can is 3 pixels.

## What putting it into the game needs

- **Numbers that are worked out from a picture's size today must be set first, or they change with it:** how far an event keeps from a street
  tree (`TreePictures.widest_reach()`, 0.28 of the picture's width: from 11 to 21 pixels), how far apart a park's trees stand
  (`City._min_tree_spacing()`: from 50 to 116 pixels, so ten no longer fit a park), the size of the place under the swings where day 12's task is
  done (`Prop.swing_frame_base()`), and a post's body (`Prop.bollard_shape()`).
- **The trees**, each number in `renders/parts.json`:
  - **The foot**: the middle of the trunk's foot is at (37, 102) on the linden's picture, (38, 103) on the acacia's, (29, 104) on the birch's.
    The trunk and its guard cover 15 by 9 pixels of ground, the birch's stakes 19 by 6. Today's picture stands on its lower edge; these have 7, 7 and 6 rows under the foot's middle.
  - **The reach**: a number of its own in place of 0.28 of the width. The ground a tree takes is its pit, 32 by 27, so 11 pixels, as today, is still right; the crown takes none.
  - **What covers**: the crown is drawn over whoever is north of the foot, as today. **The mark over somebody in an event**, the man who
    shouts or the dog walker, is drawn by `EventLook._draw_mark()`, on the event's own canvas or, where `_mark_has_its_own_node()` says so,
    on a node of its look; `CrowdAgent._draw_mark()` draws the marks of cars alone. Both are drawn among what stands on the street, so
    leaves hide them as they hide the head. With crowns this size a mark should be drawn over the trees. **`DrawLayer`'s `WARNING` does
    that, but it lies over every building too**, so a mark there also shows through a house its owner stands behind. Trees and houses share
    one layer (`ENTITIES`) and are sorted in it by their feet, so there is no layer between the two today: whoever builds this finds a place
    over the crowns and under the houses, or accepts the mark over a house.
  - **Doors, alleys and ways in**: `StreetTrees` keeps one tile free round the tile before the door of her home (`_door_tile()`) and knows
    no other door, no alley and no way into a park. It counts that tile from the west end of her doorstep, which is two tiles wide, so that
    to the east a tree can stand with its foot 16 pixels from the doorstep, too near for these crowns. The rule these trees need, from the
    middle of the foot:
    - **On a street running across, on the upper sidewalk:** 38 pixels or more to the side of a door, an alley's mouth and a way in (the
      smaller ones 31). On the lower sidewalk the crown hangs over the road, and only the pit, 16 pixels to each side, must not lie before
      one.
    - **On a street running up, on both sidewalks:** 102 pixels or more south of the south edge of an alley's mouth or a way in (the smaller
      ones 88), or north of its north edge by the 14 pixels of the pit. A tree nearer to the south covers the sidewalk before it, from the
      curb to 28 pixels from the wall, since its leaves hang 51 to 102 pixels north of its foot. `town.py` asks for the whole height of the
      picture, 110, and stopped on a birch that stood 86 south of an alley's mouth; `sizes.py` sets it to 116.
  - **The shadow**: the outlines of `parts.json`, 84 pixels to the west and 66 to the south at most, in place of the oval.
- **A park tree is drawn 0.75 to 1.25 times its size today**, which would blur these. The three kinds take the place of that.
- **The fountain's and the statue's body** made to fit the new foot, and both drawn from its middle as today.
- **A street lamp, a light for people on foot, a bin, a flower bed and a hedge need a place**: no rule of the city puts one anywhere, and the player
  asks for care with it (inbox #2445), so where each stands, what it blocks, hides and crowds is planned apart first. The lights for people
  on foot stand at the main road's crossings only. A hedge also blocks, which the entry feathery-hawk designs.
- **A lit lamp drawn over the dusk.** The game's tint turns everything blue, the lamp's glass too; in the pictures the light is left out of it.
- **The traffic light drawn whole for each lamp** in place of a painted patch, or the lamp cut out of these.
- **Shadows from outlines**, as the roof things have them, in place of ovals.

## Make them again

The trees and the pages that show them were made at 450bd4317e5a73b337361af61d6dc9aa6aed7c2d of `refs/pull/2453/head`, the rest at
32a2bc68069924ae35a0bc10878a1a11e5f6b68d of `refs/pull/2433/head`, all with Blender 5.2.5 LTS, with no window. What was made at the first of
the two was made twice and came out the same. The streets and the vans are those of `golden-pelican-a-van-fills-its-sidewalk-2026-12-19` as
main has it at 90a8eaa0a77cfbdfb28dde8f205383820eb6e47f.

**The ground comes in two states.** `sizes.py` stands on the one main has, with the streets in the sizes the player chose. `sheets.py` needs
that of pull request 2410 at a09b67948439167e75b9d21fbd4bdd4375fd849f, an earlier state than main has: its streets are narrower, and these sheets
lay them by its script. **The `git archive` line must not be run in a checkout that is in use**, since it writes over the ground's folder there; so all
of it is made in a worktree of its own. From the root of the repository, `DIR` a folder outside it:

```bash
here=docs/evidence/sandy-penguin-the-streets-furniture-2026-12-19
git worktree add --detach DIR/made && cd DIR/made  # git worktree remove --force DIR/made, when done
tools/svg-preview.sh --scale 1 --out DIR art/props/{tree_a,tree_b,tree_pit,signal_head,signal_head_back,signal_head_side}.svg \
    art/props/{quay_lantern,quay_rail,bollard,statue,fountain,swing_frame,garbage_sack,garbage_sacks_pile}.svg art/crowd/park_bench.svg
tools/svg-preview.sh --scale 1 --scale 4 --out DIR art/buildings/*.svg art/events/posters/*.svg art/props/door.svg art/props/civic_portico.svg
blender --background --factory-startup --threads 8 --python-exit-code 1 --python $here/make.py -- --out $here/renders --card
uv run --with numpy python $here/sizes.py --today DIR
git fetch origin refs/pull/2410/head
git archive a09b67948439167e75b9d21fbd4bdd4375fd849f docs/evidence/sandy-penguin-the-ground-2026-12-19 | tar -x
uv run python $here/sheets.py --today DIR
```

`--card` renders on an NVIDIA card through CUDA; without it the processor does. `--only NAME ...` makes some things or pages alone.

- `make.py` renders every thing with its shadow; `trees.py`, `lights.py`, `square.py` and `garden.py` have the models.
- `before/` has the trees as they were, for the rows of the two sheets that show them; their scripts are in the commit named under "Trees".
- `sizes.py` puts the two sizes of the street trees on a whole screen and prints what each hides. It moves one birch of the ground's
  `town.py` from 518 to 548 down its street, since a crown of either size there stands before an alley's mouth and `town.py` stops on it.
  The ground's own pages, made with the trees before these, need the same when they are made again.
- `stand.py` names where the camera, the light, the lines and the shadows come from: the folders of the first shop and of the roofs, unchanged.
- `sheets.py` puts the pictures together. The people, the cars and the houses are those of the folders it names.
