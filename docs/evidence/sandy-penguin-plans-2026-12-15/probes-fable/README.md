# The Fable planner's probes

Each probe and what it printed, for `../design-fable.md`. `<scratch>` is an export of main (at
94d9ef2d7) outside the repository, imported once; it is deleted when the design is written.
Nothing here is in the repository and nothing was written to it.

| Probe | Run as | What it measures | Output |
|---|---|---|---|
| `p1_sizes_today.py` | the repository's Python with `-I`, `--tree <scratch>` | the people's rendered pictures (the box of their opaque pixels) and the openings in the buildings' SVGs: person, door, window, storey, shop front, tiles | `p1_sizes_today.out.txt` |
| `p2_city_walk.gd` | copied to `<scratch>/tests/probes/`, `tools/test.sh probes/p2_city_walk.gd`, one run per lattice with `BLOCK_SIZE` and `CITY_BLOCKS` changed in the scratch `Tuning` | 12 generated cities, days 1, 3, 6, 9 and 12: whether the city is made, every route of the day's route tree from a calm area to the doorstep in px and seconds, the lots' widths and depths | `p2_block8_blocks11.out.txt` (today), `p2_block12_blocks11.out.txt`, `p2_block12_blocks9.out.txt`, `p2_block16_blocks11.out.txt`, `p2_block16_blocks9.out.txt` |
| `p3_numbers.py` | `python3 -I p3_numbers.py --tree <scratch> --routes ...` (the `--routes` texts are probe 2's summaries, printed beside each lattice) | arithmetic over the constants it names: what a real city's ratios make each part at her size; the footprint rule on sidewalks of 64 to 128 px; the lattice at blocks of 8, 12 and 16 on the signed streets (walking, the screen, the lights, the sections, the map); every row of `docs/COSTS.md` against the streets; crossing times; the atlas pages | `p3_numbers.out.txt` |
| `p4_kit_corner.py` | `blender --background --factory-startup --python-exit-code 1 --python p4_kit_corner.py -- --out <folder> --mother <scratch>/art/illustrated/mother/stand_south.png` (Blender 5.2, nothing installed into it) | a piece of street modelled at this design's scale and rendered by the vehicles' camera (40 degrees down, their shading): whether the building fills its lot, whether the paving repeats, where the shadows fall, the mother at the doors | `p4_kit_corner.png` (the game's pixels), `p4_kit_corner-x4.png` (enlarged in hard pixels), `p4_kit_corner.out.txt` |
| the city's suites on a block of 12 | in `<scratch>` with `BLOCK_SIZE` 12 and nothing else changed: `tools/test.sh --serial test_generator test_blocks test_route_tree test_reachability_grid test_routes_lattice test_home_block test_tuning_fairness test_regions` | how much of the city's tests rests on the number 8 | `p5_suites_block12.out.txt` |

What the probes do not show is listed in the design's section 7. Probe 2 runs on main's streets of
six tiles, since main has no street of seven. Probe 4 is boxes with real depth, with no line drawn
round the parts: it shows the camera, the lot, the tile and the shadow, not the style.

## For the critique of the other side's plan

Run for `../critique-of-opus-by-fable.md` on a scratch export of main at 0f0df04a2, deleted when
the critique was written. Each Godot run had a user-data folder of its own.

| Probe | Run as | What it measures | Output |
|---|---|---|---|
| `p6_city_at_block.gd` | copied to `<scratch>/tests/probes/`, `tools/test.sh probes/p6_city_at_block.gd`, one run per `BLOCK_SIZE` (8, 10, 12) changed in the scratch `Tuning` | over the other side's 40 seeds (4400 + 31 i): whether the city is made, the walk in tiles from her doorstep to each calm area, the day 1 route tree's shortest route, the lots by depth and width; over 8 of them, from every sidewalk tile of a street and both ways, whether a pacing beat of 8 tiles passes a junction box or a side route | `p6_block8.out.txt`, `p6_block10.out.txt`, `p6_block12.out.txt` |
| the city's suites on a block of 10 | in `<scratch>` with `BLOCK_SIZE` 10 and nothing else changed, the command of probe 5 | what the option the other side offers and did not generate does to the city's tests | `p7_suites_block10.out.txt` |
| `p8_people_and_doors.py` | the repository's Python with `-I`, `--tree <scratch> --out <folder>` | every standing figure's top above its ground point (the parents, the policeman on foot, the crowd's walker), and each at the other side's door (an opening of 40 px) and at this side's (54), in the doorway and 14 px out | `p8_people_and_doors.out.txt`, `p8_people_and_doors.png` (the game's pixels), `p8_people_and_doors-x4.png` |
| `p9_tower_on_a_roof.py` | `blender --background --factory-startup --python-exit-code 1 --python p9_tower_on_a_roof.py -- --lots p6_block12.out.txt --out p9_tower_on_a_roof.out.txt` | the picture a water tower makes through the vehicles' camera, from the front of its foot to the far rim of its top, for the other side's tower of 9 m and for this side's; which of probe 6's lots have a roof that holds it under the other side's height rule | `p9_tower_on_a_roof.out.txt` |
| `p10_numbers.py` | `python3 -I p10_numbers.py --tree <scratch>` | arithmetic over constants of main, each section under the sentence it checks: the street inside the crowd's box by lattice; the view's far corner against `Tuning.OUT_OF_SIGHT` at each asked look-ahead; the screen in periods; a joint's pixel rows at two, three and four slabs to a tile; what the buildings' atlas page holds; a street's three sections by block | `p10_numbers.out.txt` |

Probes 6 and 7 run on main's streets of six tiles. Probe 8's doors are flat rectangles: it shows
sizes, not the kit. Probe 10 is arithmetic; where a run of the game would measure the same thing
better, its section says so.
