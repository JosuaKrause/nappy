# fluffy-raven — No building is one tile high · 2026-12-03 · not from an entry

## The rule

No building is one tile high on the screen: every piece has a row of wall and a row of roof at the
minimum, courtyards and every other cut included. The player said it in the chat on 2026-12-03 and
asked for it to be noted (inbox #1957 in minty-gecko). A piece is a `Building` over one lot rect, its depth is its
row count, `Building.wall_tiles()` always keeps one wall row and never the last row, so a lot two
rows deep shows one of each and a lot one row deep is a strip that is all wall. Width is free.

## What the generator made (measured)

`tests/probes/no_one_tile_buildings.gd` over 300 seeds (`1000 + i * 7919`, the generator suite's own
spread): 47,660 pieces, **666 one row deep, in 254 of the 300 cities**. Each stood beside a court:

- **313 above a court**: the band of building north of a
  courtyard's court is the whole lot wide and one row deep whenever the court's roll left one tile of
  building there (`_inset_rect()` keeps one tile at the north edge and two at the south).
- **353 beside an archway**: an archway on the court's west or east side cuts the side band, four rows
  deep, at the court's middle row, leaving two rows above and one below; a north archway through a one-row
  band cut it into two one-row pieces.

Nothing else stood a one-row piece: the alleys keep two tiles of building either side, the corner square
and the home notch leave bands two or more deep, a dead end's plug is two by six, a recipe's authored lots
had none, and no `Building` is stood anywhere but from `CityMap.building_lots()`.

## What it does now

- **`CityGenerator.MIN_BUILDING_ROWS` (2)**, the one number every cut keeps to.
- **`_court_rect()`** moves a court south when its roll left fewer than two rows of building north of it.
  The draw is unchanged (the clamp is applied after it), so no court that was fine moves. On the
  single-block lot, eight deep with a four-deep court, the court now always sits two rows from each edge.
- **`_without_one_row_pieces()`** runs once over every block's finished pieces when the lots are collected,
  joining a one-row piece to a neighbor above or below: the same columns merge whole, otherwise a neighbor that
  spans the row's columns and shares an edge with them gives it that strip of its rows. The tiles are the
  same and the archway stays where it was rolled.
- **`RecipeCityBuilder`** refuses an authored `stretch.buildings` lot one row deep.
- **`tests/test_generator.gd`** holds every piece of 64 cities to two rows and the tiles still covered exactly
  once; `tests/test_recipe_city_builder.gd` holds the authored-lot refusal.

## What it moves

The probe prints each seed's tile hash and lot hash before and after: **216 of the 300 cities change at
least one tile** (a court that sat one row from its lot's north edge moves a row south, and its archway with it),
254 change a lot, and 38 change lots only (a piece beside an archway joined to its neighbor). Which dead end,
which street's tree pits and which seal follow from the map, so the cities some suites pin by a seed moved with
it: two held a case by the city one seed lays (a dead end's wall over the station's yard in
`test_city_buildings.gd`, a street with one tree pit in `test_seals.gd`) and each now names a seed that holds
it again (24 and 8, found with a probe over seeds 1 to 300 and 1 to 160); both suites say a seed is read again
whenever the generator changes what a city is.

The same holds for the suites that pin a city seed or a recorded walk for a case, which CI's shards found: the three
golden walks of `test_route_rig.gd` (days 6, 8 and 12) are re-recorded; the burnt door's city
(`test_burnt_door.gd`, 3 became 6), the day-11 mast city (`test_resistance_placement_kinds.gd`, 4243), the day-13
guard's city (`test_day13_guard.gd`, 555), the repeatable day's (`test_repeatable_day.gd`, 4243), the posters' (4245)
and the checkpoints' base seed (771105) are each a neighboring seed that holds the case again; the tutorial walk's
second block of seeds starts at 5152, the sent rows' third city is 71, the day-9 neighbor's hut cities drop 3 (its
walk is stopped short by the day's own bodies there) and `test_event_manager_units.gd` asks for a row 1000 px
beyond the draw reach instead of 1500, since the day drawn whole holds no row 1500 beyond it in this city.

## Rejected

- **Dropping a one-row piece.** Its tiles stay `BUILDING` with no node over them: a wall she walks through unseen.
- **Moving the archway's row to the court's edge row** (zero above, three below). It leaves no one-row piece too,
  but it moves the archway tile of half the courts; the recut moves none.
- **Cutting every court vertical-first** (side bands the lot's full height). It leaves none either, but it re-cuts
  every courtyard's pieces, their roof seams and their shared tint for no gain over the one-row joins.
- **Re-rolling the court's offset from two** (`randi_range(2, ...)`). It shifts every roll through the modulus and
  moves every court; clamping after the draw moves only the one-row ones.
- **Drawing a one-row piece as a wall with a parapet** (`Building`'s all-wall case) and calling it a building. The
  player's words are a rule about the screen, not about the drawing's defence.

## Left standing

`Building` still draws the one-row case (the `roof_rows == 0` parapet, the `maxi(1, rows() - 1)` guard, the courtyard
seam that caps a covered piece with no roof of its own). No lot the city stands reaches it, so it is dead weight
the building's owner can delete when its drawing is next worked on; this change touched only its comments.
