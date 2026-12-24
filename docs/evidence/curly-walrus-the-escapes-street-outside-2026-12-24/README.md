# What the war has left on the escape's street, modelled

For step 11 of the entry curly-walrus (`docs/todo/2026-12-23-curly-walrus/the-whole-escape.md`): the craters, the barricade and the collapsed
houses. The player: "I think you forgot the whole escape in your list of things to model" (inbox #2736 in amber-marten). Nothing in the game
changes here.

**Claim.** The craters, the barricade and the collapsed house each fill their street from house wall to house wall, on the road and on both
sidewalks, and on a street running across they go on under the roof of the house below, to its wall. The hole in one lane keeps to that lane.
**Limits.** The city is the escape's own on its night (seed 4242), with the light it has today; the new pictures are laid into it by a probe and
nothing collides with them. She is a stand-in of her model with the baby in her arms (`carrying.py` of
`curly-walrus-escape-hallways-and-stairwell-2026-12-24`), standing still. The game's other seals and dangers, the things on the roofs and their
shadows, and the street's trees are taken off for the captures. The craters and the barricade stand on streets the escape shuts; the house is
shown where a red one two floors high stands, whether or not the escape shuts that street.

| Picture | What it shows |
|---|---|
| `craters-shut-the-street-{across,up}.webp` | The row of shell holes, as large as on the screen |
| `crater-in-one-lane.webp` | What an explosion leaves: a hole with a torn cable, and one with a torn pipe and its water |
| `barricade-street-{across,up}.webp` | The barricade of the last days |
| `collapsed-house-street-{across,up}.webp` | The house that came down |
| `...-close...` | The same captures three times as large |
| `pictures/` | Each at the game's size, its long shadow as a mask, and `things.json` |

No clip: nothing here moves. The craters in the game have no smoke, so these have none.

## What each is

- **The row of craters.** Shells have hit from wall to wall and the holes have run into each other. The cut shows what a street is made of:
  asphalt with its yellow line, concrete, gravel, sand and clay, on the sidewalks slabs on sand, each layer a step farther in and darker, down
  to water in the dark. The torn water main lies on one side of the road and the cables in their pipes on the other. The road and the slabs
  stand up in plates round it.
- **The hole in one lane.** 2 m wide, in two forms, the same on both kinds of street, so that a truck still passes in the other lane.
- **The barricade.** What people of the street would have: a car pushed over onto its side shuts the road, its roof to one side and its wheels up;
  a wardrobe, a dresser, mattresses, a sofa on its end, a refrigerator, shelves, doors and tables from the apartments shut the sidewalks; pallets
  and tires fill the gaps. There is no sandbag, wire or concrete in it, since those are the army's and the police's roadblocks.
- **The collapsed house.** Three columns of windows of a front are gone from the street to the roof, and the front stands on at both sides. The
  upper floor hangs over the heap with its broken boards and joists, with a bed, a cupboard and a lamp still in the rooms; the ground floor is
  under bricks. The heap has the front in it (window heads, sashes, cornice, pieces of wall) and runs out to the house across. On a street
  running up it is the house on the right, seen from over its open roof.

## For putting them into the game

In pixels, from the middle of the street (of the lane for the hole): along the street, then from wall to wall.

| Thing | Ground it covers along the street | From wall to wall | High | Body today |
|---|---|---|---|---|
| Hole in one lane | -40 to 34 | -23 to 24, its lane alone | 10 | `lane_crater`, a circle of 16 |
| Craters, street across | -104 to 97, the holes -75 to 67 | -120 to 120 | 16 | `impact_crater`, circles of 32 side by side |
| Craters, street up | -77 to 67, the holes -55 to 58 | -144 to 144 | 18 | the same |
| Barricade, street across | -43 to 36 | -120 to 120 | 60 | `barricade`, bands of 62 half length side by side |
| Barricade, street up | -23 to 28 | -144 to 144 | 60 | the same |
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
53db90f211aaffa6684be82e6751e2eae688d3bc. The folders of the pull requests #2762,
#2770 and #2765 have to lie beside this one (`beside.py` names them). `HER` holds three stills of `carrying.py` at the game's size, `her_side.png`,
`her_front.png` and `her_back.png`; without it she is as the game draws her.

```bash
here=docs/evidence/curly-walrus-the-escapes-street-outside-2026-12-24
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/render.py -- --out DIR/pictures --card --samples 12
cp $here/shots.gd tests/probes/shots.gd  # taken away again afterwards
export HER=DIR/her SHOTS=DIR/shots PICTURES=DIR/pictures
for what in "craters 2" "lane_crater_dry 1" "lane_crater_wet 1" "barricade 0" "collapsed 0"; do
    THING=${what% *} AT=${what#* } godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/shots.gd
done
uv run python $here/sheets.py --shots DIR/shots --out $here
```
