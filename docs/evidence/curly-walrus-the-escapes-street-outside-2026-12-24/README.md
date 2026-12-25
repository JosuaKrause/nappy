# What the war has left on the escape's street, modelled

For step 11 of the entry curly-walrus (`docs/todo/2026-12-23-curly-walrus/the-whole-escape.md`): the craters, the barricade and the collapsed
houses. The player: "I think you forgot the whole escape in your list of things to model" (inbox #2736 in amber-marten). Nothing in the game
changes here.

The craters and the barricade here are the second ones. Of the first the player said: "the craters are too deep (or to frame it better the
walls of the Crater wouldn't be vertical). The object barrier needs some work. It's too sparse and eg the chair is standing upside down
without falling over? The collapsed house looks good" (inbox #2800). The collapsed house is unchanged; the sheets `old-beside-new-...`
show the other two before and now.

**Claim.** The craters, the barricade and the collapsed house each fill their street from house wall to house wall, on the road and on both
sidewalks, and on a street running across they go on under the roof of the house below, to its wall. The bowl in one lane keeps to that lane.
**Limits.** The city is the escape's own on its night (seed 4242), with the light it has today; the new pictures are laid into it by a probe and
nothing collides with them. She is as the game draws her, standing still. The game's other seals and dangers, the things on the roofs and their
shadows, and the street's trees are taken off for the captures. The craters and the barricade stand on streets the escape shuts; the house is
shown where a red one two floors high stands, whether or not the escape shuts that street.

| Picture | What it shows |
|---|---|
| `craters-shut-the-street-{across,up}.webp` | The row of bowls, as large as on the screen |
| `crater-in-one-lane.webp` | What an explosion leaves: a bowl with a torn cable, and one with a torn pipe and its water |
| `barricade-street-{across,up}.webp` | The barricade of the last days |
| `collapsed-house-street-{across,up}.webp` | The house that came down |
| `...-close...` | The same captures three times as large |
| `old-beside-new-...webp` | The first craters and the first barricade beside these |

`pictures/` holds the pictures themselves, their shadows and `things.json` with the numbers.

## What each is

- **The row of craters.** Shells have hit from wall to wall and the bowls have run into each other: four on a street running across, three on
  one running up, each of another size, off to one side or the other. A bowl's side slopes at some 40 degrees and it is four times as wide as
  deep. The street's layers show only as its broken edge (asphalt on its bed, on the sidewalks slabs on sand), and in places the edge has
  crumbled down over the slope and hides them. Below it is earth, darker and wetter toward the foot, with a puddle in it, and on the slope
  lie stones and slabs that have slid down. Round the bowls earth is heaved up, with the road and the slabs broken up on it, tilted outward,
  and thrown stones past that. The torn water main comes out of one side of the slope and the cables in their pipes out of the other. What
  says that nobody walks through is the ring of broken slabs, the loose slope and the water, on the road and on both sidewalks to the houses.
- **The bowl in one lane.** 2 m wide and half a meter deep, in two forms, the same on both kinds of street, so that a truck still passes in the other lane.
- **The barricade.** What people of the street would have, thrown on a heap: 59 things on a street running up and 59 on one running
  across, two and three deep and higher than she is, but for one dip in each: to four fifths of her height beside the armchair
  on the street running across, and to just under it on the one running up. Below lie the heavy things that hold it: a car
  pushed over onto its side (two on a street running across), wardrobes and dressers, refrigerators, sofas, a dumpster, a stove, washing
  machines. On and between them lie tables, doors, mattresses, pallets, bed ends and a bicycle, and in the gaps chairs, tires, crates,
  drawers, garbage cans, suitcases, carpets and boards. There is no sandbag, wire or concrete in it, since those are the army's and the
  police's roadblocks.
- **How each thing of it rests** is worked out and not drawn. `settle.py` lets one thing after the other go just above the heap, turned as
  people throw it, with its own weight and made of the boxes it is built of, so that a chair's leg goes into a gap. Blender's rigid bodies
  bring it to rest; then the boards that held the heap while it grew are taken away and everything settles once more, until nothing moves.
  What has rolled off, or stands on its head, is taken away and the rest settles again. So the car, the dumpster and the sofas stand or lie on
  the street, the wardrobes lie on their faces, a refrigerator lies on its back or its side, a door or a mattress lies on what is below it or
  leans on it with one edge, and the chairs lie flat on their sides, their fronts or their backs, or tipped over against something. None stands on its head. `barricade_rest.json` has the place and the turn of each.
- **The collapsed house.** Three columns of windows of a front are gone from the street to the roof, and the front stands on at both sides. The
  upper floor hangs over the heap with its broken boards and joists, with a bed, a cupboard and a lamp still in the rooms; the ground floor is
  under bricks. The heap has the front in it (window heads, sashes, cornice, pieces of wall) and runs out to the house across. On a street
  running up it is the house on the right, seen from over its open roof.

## For putting them into the game

In pixels, from the middle of the street (of the lane for the hole): along the street, then from wall to wall.

| Thing | Ground it covers along the street | From wall to wall | High | Body today |
|---|---|---|---|---|
| Bowl in one lane | -40 to 40 | -23 to 24, its lane alone | 10 | `lane_crater`, a circle of 16 |
| Craters, street across | -143 to 123, thrown stones and all | -120 to 120 | 16 | `impact_crater`, circles of 32 side by side |
| Craters, street up | -92 to 78, thrown stones and all | -144 to 144 | 18 | the same |
| Barricade, street across | -73 to 74, the heap itself -36 to 36 | -120 to 120 | 68 | `barricade`, bands of 62 half length side by side |
| Barricade, street up | -45 to 49, the heap itself -23 to 23 | -144 to 144 | 66 | the same |
| Collapsed house, street across | -86 to 86 at the house, -42 to 42 at the one across; loose bricks to 140 | -120 to 120 | 75 | `collapsed_frontage`, one band |
| Collapsed house, street up | -55 to 55, loose bricks to 78 | -144 to 144 | 75 | the same |

- **Foot points** are in `things.json`: `foot` is the street's middle on the picture, `shadow` the same on the shadow, `roof` the same on the
  picture that lies over the roof, `sort` how far below the middle it is sorted among whoever walks.
- **Over her.** The craters are drawn on the ground, under everybody. The barricade and the heap are sorted like a wall, at the lower house on a
  street running across. The broken front is part of the heap's picture on a street running across; over a roof on one running up it is a
  picture of its own (`collapsed_up_roof.png`), a child of the building.
- **One picture for a whole street** takes the place of a row of small ones: a seal of the escape is one body from wall to wall then, and the
  four copies of a crater and the two or three of a barricade go.
- **The house it needs.** On a street running across a house two floors high, no power station and no front yard, whose front has five columns
  or more, the gap on the columns' own edges; for one or three floors the same script renders it (`down_across(scene, floors)`), which is not
  done here. On one running up a roof of 100 pixels to either side with nothing standing on its first 112. The bricks are red, so it is a red
  house, or one render for each color of brick. Where no house fits, the fallen front of `curly-walrus-what-shuts-a-whole-street-2026-12-23`
  stands in, which has a smaller heap and needs less.
- **Read the old ones:** `EventPictures.LANE_CRATER`, `IMPACT_CRATER`, `BARRICADE_PILE` and `COLLAPSED_FRONTAGE`
  (`src/events/simulation/views/event_pictures.gd`), `figure_look.gd` (`_draw_crater()`), `spread_look.gd` (the barricade and the frontage), the
  rows in `src/events/data/event_catalogue.gd` and `SealPlanner._build_escape_candidates()`. The barricade and the frontage are also seals of
  ordinary days, the barricade from act IV on.
- **Size.** Eight pictures, the roof's and eight shadows: about 0.5 MB as files.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
b765b286500f6cf9a077be2848990e48402fd2f8. The folders of the pull requests #2762,
#2770 and #2765 have to lie beside this one (`beside.py` names them). `DIR/old` holds the captures
of the first craters and the first barricade, made the same way from this folder at 1d952d9aa079e9c3a8bb3171f9658582b29c2559.

```bash
here=docs/evidence/curly-walrus-the-escapes-street-outside-2026-12-24
for runs in up across; do
    blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/settle.py -- --runs $runs --seed 3
done
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/render.py -- --out DIR/pictures --card --samples 12
cp $here/shots.gd tests/probes/shots.gd  # taken away again afterwards
export SHOTS=DIR/shots PICTURES=DIR/pictures
for what in "craters 2" "lane_crater_dry 1" "lane_crater_wet 1" "barricade 0" "collapsed 0"; do
    THING=${what% *} AT=${what#* } godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/shots.gd
done
uv run python $here/sheets.py --shots DIR/shots --old DIR/old --out $here
```
