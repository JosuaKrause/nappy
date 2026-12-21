# Blocks that hold a house: 10 tiles wide and 12 deep

For the player's words that her home on the blocks shown before "wouldn't fit a room and a hallway" (inbox #2506 in olive-hawk). They took E of
`her-home-deeper.png` (inbox #2523): a block is 10 tiles wide and 12 deep everywhere, and a roof goes 16 pixels over the sidewalk behind the
house. The entries it serves are `docs/todo/2026-12-19-curly-marmot/`, which gives the streets their sizes, and
`docs/todo/2026-12-21-downy-bunny/`, which builds the deeper blocks.

**Claim.** The generator makes such a city on every one of 40 seeds, and four houses in five are 5.5 m deep or more if a roof keeps three rows.
**Limits.** Nothing here is in the game. The pictures are put together and not captured from a run, and where a thing, a car or a person stands is
picked by hand. The counts are of the cities as laid: how a day plays, what it places and whether it is fair on this size is not measured.

| File | What it is |
|---|---|
| `her-home-deeper.png` | Her home with a roof of 64, 96, 128 and 160, and C with its roof going 16 (**E**, taken) and 32 (F) over the sidewalk behind |
| `four-blocks-10-by-12.webp` | Four blocks round a crossing, as large as on the screen, laid as the generator lays the city 5423 with houses of at least 4 rows |
| `deeper.py`, `lengths.py` | What draws them, and the arithmetic of the last table |
| `generator/` | The two probes and what they printed, and `depth.patch`, which gives a block a depth of its own |

## How deep a house is

The camera looks down 40 degrees and 25 pixels are a metre across, so a metre of ground takes 16.07 rows up the screen. A house is as deep as its
roof, **less the 7 rows its raised far edge takes** (`roof.py` of `quiet-gecko-roofs-and-water-tower-2026-12-19`). From outside to outside:

| Roof | 64 | 80 | 96 | 128 | 144 (E) | 160 |
|---|---|---|---|---|---|---|
| House | 3.5 m | 4.5 m | 5.5 m | 7.5 m | 8.5 m | 9.5 m |

A room and a hallway are taken to need 5.5 m, which is the assistant's reading. The labels in the picture that say what a house holds are
such readings too.

## The other houses at 10 by 12

40 cities each, seeds 4400 and every 31st after it. Houses are the lots of homes, shops and courtyard blocks, hers left out; about 5,700 in 40 cities.
Floors are the plan's, two rows each, as many as the game rolls (two or three), fewer where the roof would get too small.

| | 10 by 10, least 2 | 10 by 10, least 4 | **10 by 12, least 2** | **10 by 12, least 4** |
|---|---|---|---|---|
| Seeds that make a city themselves | 39 of 40 | 40 of 40 | 40 of 40 | 40 of 40 |
| Houses of 2 or 3 rows, too shallow for a floor and two rows of roof | 9.9% | 2.9% | 6.7% | none |
| Houses of 4 rows: one floor, 3.5 m | 13.1% | 25.5% | 12.8% | 20.0% |
| **5.5 m or deeper, a roof keeps at least 2 rows** (the plan's rule) | 63.6% | 63.5% | 68.5% | 66.5% |
| **5.5 m or deeper, a roof keeps at least 3 rows** | 77.0% | 71.6% | 80.6% | 80.0% |
| Rows north and south of a court inside a block | 2 to 4 | 3 and 3 | 2 to 6 | 4 and 4 |
| Rows north and south of an alley across a block | 2 to 6 | 4 and 4 | 2 to 8 | 4 and 6, or 6 and 4 |

- **What the generator refuses: nothing at 10 by 12**, at either least. The one seed refused at 10 by 10 had walkable ground cut off from her
  home; the game then takes the next seed.
- **The rule for the roof does more than the least rows.** A house of six rows with two floors has two rows of roof, 3.5 m. With one floor it has four, 7.5 m.
- **What the two added rows become**, of the 2,420 tiles they add to a city at a least of 4: 2,170 are houses (90%), 194 parks, forests and quiet
  squares, 48 alleys, 7 courtyards, 1 a playground. A court stays 4 by 4, a plaza 4 by 4, her two front yards 4 by 2 each.
- **The houses of 4 rows that are left** (1,137 in 40 cities): 433 beside an alley across a block, 314 beside a plaza, 262 beside a court, 128 the
  wall that shuts a dead end. Where the sidewalk is behind one, its roof goes 16 over it and it is 4.5 m deep.
- **Most houses are as deep as their block**, 3,518 of 5,693. With two or three floors they are 15.5 or 11.5 m deep, 16.5 or 12.5 with the 16 over
  the sidewalk: large bare roofs, as the one at the lower right of the picture.

## The pick, the assistant's: at least 4 rows, and a roof that keeps 3

- At 2, one house in fifteen cannot hold a floor and a roof of two rows. The share of 5.5 m and more is the same.
- 4 is the most a court of 4 leaves north and south of it in 12 rows, and the most both sides of an alley across a block can have with its cut on an
  even row, which the route's cells of two tiles ask for. More would need another court or another alley.
- **A least of 4 turns the two pieces beside her doorstep into front yards, and at this commit `City` stands no body on a yard**, so she would walk
  through them. A least of 5 or more is not measured: a run of it was stopped before it printed.

## What gives a block a depth apart from its width

`generator/depth.patch` does it in eight files. With it, 10 by 12 and a least of 4, days 1, 6 and 10 of the city 4242 were walked to a calm area and
won, with no engine error (`--route calm,home --invincible`). No suite was run on it.

| File | What changes |
|---|---|
| `src/city/street_lattice.gd` | Holds both numbers: the streets running across take the depth for their period, and so do a block's rectangle and the length of a street running up |
| `src/routes/route_cells.gd` | The rows of cells take the depth |
| `src/routes/road_closure.gd` | The crane's strip over the block north of a street is a block deep |
| `src/city/street_trees.gd` | Trees along a street running up count its own length, in two places |
| `src/city/city_generator.gd` | How near a park may be to her home takes the larger number |
| `src/city/city_map.gd` | So does the border outside the map |
| `src/city/city.gd`, `src/city/park_people.gd` | A block's area is width by depth |

**Not in the patch, and to do:**

- `src/autoload/tuning.gd`: a constant for the depth beside `BLOCK_SIZE` (10); `StreetLattice.of_the_game()` hands it on, and
  `tools/check_lattice_readers.py` lists it.
- `src/events/data/event_catalogue.gd`, two rows: the beat of the man who shouts and that of the chatting mother are a block's side, 10 tiles. On a
  street running up it has to be 12 to pass a junction from everywhere.
- `src/crowd/car_free_start.gd`: "a block away" is measured on the width for both directions.
- `src/city/city_generator.gd`: a court of an apartment complex is a block's side and two tiles each way, 12 by 12. It works, and is a choice.
- 24 suites under `tests/` (30 files) read a block's size.

What asks the lattice already follows: a street's thirds, the lights, the map's size. The front of the power station and the test for a
lot of one block want the width and stay.

## Lengths and times

Arithmetic (`lengths.py`), at her walk of 92 px a second. A run of the game takes the calm multiplier (16), the day's clock and the crowd's
count from `Tuning`, and none of them follows the block's size.

| Block, tiles | Map, tiles | Map, px | Tiles in all, to 10 by 10 | A block and street across | The same up | Up at 0.643 of the speed | Lights' cycle | Main road's green | Calm zone corner to corner, to the meter's fill |
|---|---|---|---|---|---|---|---|---|---|
| 10 by 10 | 194 by 182 | 6,976 by 6,400 | 1.00 | 6.6 s | 6.1 s | 9.5 s | 21.3 s | 11.5 s | 0.93 |
| **10 by 12** | **194 by 204** | **6,976 by 7,104** | **1.12** | **6.6 s** | **6.8 s** | **10.6 s** | **23.8 s** | **14.0 s** | **1.00** |
| 11 by 11 | 205 by 193 | 7,328 by 6,752 | 1.12 | 7.0 s | 6.4 s | 10.0 s | 22.6 s | 12.8 s | 1.00 |
| 12 by 12 | 216 by 204 | 7,680 by 7,104 | 1.25 | 7.3 s | 6.8 s | 10.6 s | 23.8 s | 14.0 s | 1.07 |
| 13 by 13 | 227 by 215 | 8,032 by 7,456 | 1.38 | 7.7 s | 7.1 s | 11.1 s | 25.0 s | 15.2 s | 1.13 |
| 14 by 14 | 238 by 226 | 8,384 by 7,808 | 1.52 | 8.0 s | 7.5 s | 11.6 s | 26.2 s | 16.4 s | 1.20 |

From her door to the nearest calm ground it is 53 tiles in the median at 10 by 12, as at 10 by 10.

**Square blocks of 10 to 14**, 100 seeds each, were measured before the player's pick, for a run with sizes that can be set. Each size makes a city of 99
or 100 of 100 seeds, and the only reason for a refusal is walkable ground cut off from her home. Houses of 5.5 m or more, where a roof keeps 3 rows:

| | 10 | 11 | 12 | 13 | 14 |
|---|---|---|---|---|---|
| Least 2 | 76.4% | 79.5% | 80.3% | 82.5% | 82.3% |
| Least 4 | 71.5% | 79.5% | 79.6% | 85.2% | 83.0% |

**The game today draws lower houses than the pictures here**: its floor is one row and not two, and her own wall is four rows high. So a
city played before the new fronts are in shows deeper roofs than these on the same block.

## Choices nobody asked for

- F, and that she walks behind the house in every case of the first picture.
- The four blocks: which seed; the colors; which windows, doors and shops; what stands on the roofs; the flower bed; and that a roof goes over a sidewalk
  only and not over an alley or a neighbor.
- The sidewalk's slabs, 20 deep, no longer lie the same on every street, since a street with its block is 624 and 20 does not divide it. It
  hardly shows.

## How it is made

The pictures come from the commit 3ed0f4cb67f653cacf2ef8cfccd7d43ad00c227f of `main`, with the parts of `sandy-penguin-the-ground-2026-12-19`, the folders its `town.py` names and
`curly-marmot-blocks-less-deep-2026-12-21`. A sparse worktree has to have those. From the repository's root:

```sh
tools/svg-preview.sh --scale 1 --scale 4 --out DIR art/buildings/*.svg art/events/posters/*.svg art/props/door.svg \
  art/props/civic_portico.svg art/props/chalk_mark.svg
uv run python docs/evidence/curly-marmot-blocks-that-hold-a-house-2026-12-21/deeper.py --today DIR
```

The generator's numbers come from the commit ecbf83e5875cbcbb6e7ba22146d3a0c1606d93dc, on the branch of pull request #2511 (`refs/pull/2511/head`), which
has the new streets. In a copy of it outside the repository, with a `user://` folder of its own:

```sh
patch -p1 < depth.patch
cp deeper_blocks.gd four_blocks.gd tests/probes/
tools/test.sh probes/deeper_blocks.gd
tools/test.sh probes/four_blocks.gd
```

`deeper-blocks.txt` holds the lines of two runs. The first ten cases were run before the probe printed the tiles inside the blocks and what stands beside
a shallow house, so those lines are missing there. For the three days, `of_the_game()` was also given the depth 12 and
`MIN_BUILDING_ROWS` was 4.
