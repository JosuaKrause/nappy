# misty-osprey — Nobody stands where a parked vehicle covers them · 2026-12-25

The finding was a review's and not the player's ask, and no recorded sentence of the player's speaks of somebody covered
by a parked vehicle (searched in the playtests, the queue and the records).

## Counted on main

Each day planned as the game plans it with every unit drawn, the seals, the region wall and its doors with it, over 30
cities (`SB_FROM=0`, `SB_TO=30`) and all fourteen days (`tests/probes/seen_behind_vehicles.gd`, run on `2f15e7daa`).
Day 2 is planned in these counts without the tutorial route it has in play (the probe gives it one now). The escape's
streets ask the rule too and are not counted. The share is of the pixels of
one person's own picture that a vehicle's picture lies over, drawn after him; for a place with several people (a
restaurant, a firefight) the most covered one counts.

| who | placed | covered at all | over 10% | over 50% | whole | street running up | street running across |
|---|---|---|---|---|---|---|---|
| man with the leaf blower | 7412 | 233 | 85 | 36 | 12 | 146 | 87 |
| restaurant (guests, waiter) | 16266 | 63 | 61 | 60 | 32 | 63 | 0 |
| market stall (seller) | 15610 | 42 | 33 | 9 | 0 | 36 | 6 |
| roadblock (guards) | 14501 | 25 | 16 | 16 | 8 | 3 | 22 |
| street musician | 2207 | 8 | 8 | 0 | 0 | 0 | 8 |
| food cart (vendor) | 707 | 5 | 4 | 3 | 0 | 5 | 0 |
| waiting robber | 547 | 4 | 4 | 0 | 0 | 0 | 4 |
| waiting dog | 1102 | 2 | 2 | 1 | 0 | 2 | 0 |
| firefight | 30 | 1 | 0 | 0 | 0 | 1 | 0 |
| dug-up sidewalk, checkpoint hut and boom, protest, closing roadblock, square poster crew | 18730 | 0 | 0 | 0 | 0 | 0 | 0 |

383 covered in 420 days of a city, 278 of them somebody who has to be seen: common, far over one a day in ten cities.
The vehicles that covered them: delivery vans 199, moving vans 117, ice cream vans 33, the backing truck 15, repair
vans 12, burnt-out cars 6, a crashed pair of cars 1. 292 of the vehicles were a seal's, 91 a row's.

Who is not in the table: the man who shouts walks his beat and never halts; the ice cream seller and the repair crews
are part of their vehicle's picture; there is no beggar and no bus in the game; the officers the resistance stands and
day 7's task van are put down while she walks; a fire's engine comes to a house put down on her way, so no plan knows
where it stops.

**Where the sizes come from:** a vehicle's box is what its picture holds where the look stands it, off the atlas's
trimmed rect (`EventVehicleLook.parked_picture_box()`, beside the drawing that uses it); a person's is the size he is
taken to be (`EventFootprints.box_of()`, a guard's `EventPictures.MODELLED_FIGURE_STANDS_AS` at his post); a filled
sidewalk's people's is what their own pictures show.

## Built

**`InViewRule`**, a rule of the day's placement, asked after the rules about the ground: a place with somebody who stands or sits there is refused where a
standing vehicle is drawn over him, and a vehicle's place is refused where it would be drawn over somebody already
standing. The candidate gives way, so the person looks past a seal's vans and nothing placed is moved. Whoever costs
or warns himself may not be covered at all; somebody who is only part of a place (seller, guests, waiter, workers) up to half.
Whoever walks is not judged. The model asks the boxes through `DrawnBoxes`, which the plan builder is handed
(`PlacementPictures` in the simulation). A plan's people are read only once a vehicle reaches the box they all lie in.
The suites of the judge, of the dawn and of what is sited while she walks fail when the rule is left out of the day
(tried by leaving it out), and the pictures' suite fails for a row whose look is named neither as somebody nor as
nobody.

## Counted again, and what it costs

15 of the same cities (`SB_FROM=0`, `SB_TO=15`, 210 days of a city), with the rule:

| | covered at all | over 10% | over 50% | whole | have to be seen | scenery over half |
|---|---|---|---|---|---|---|
| main | 183 | 98 | 60 | 26 | 128 | 36 |
| with the rule | 72 | 17 | 8 | 6 | 55 | 0 |

What is left of somebody who has to be seen: **roadblock guards of the region wall, covered by a seal's vehicle, 8
(6 of them whole)**, both fixed parts that their own planners place and no day rule judges. These guards are cold (the
wall takes the roadblock's row as it is, never its heated one): they never notice her, catch her or cost her anything,
so by the line above they do not have to be seen, and nothing is filed for them. The guards who can hunt her are of a
roadblock the day or the escape draws, and the rule judges those. The rest are edges of at most a tenth
of the picture, mostly the man with the leaf blower, where his picture reaches past the size he is taken to be.

Placements of 84730 on main, 84707 with the rule: 23 fewer, 22 of them the man with the leaf blower; 207 stand
elsewhere, about one a day of a city.

| row | main | with the rule | elsewhere |
|---|---|---|---|
| leaf_blower | 3800 | 3778 | 107 |
| cafe_tables | 8150 | 8150 | 18 |
| ice_cream_van | 827 | 827 | 13 |
| reversing_lorry | 417 | 417 | 12 |
| busker | 1103 | 1103 | 9 |
| food_cart | 348 | 348 | 9 |
| delivery_van | 6265 | 6263 | 7 |
| market_stall | 7707 | 7709 | 6 |
| every other row | 56113 | 56112 | 26 |

| day | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| fewer | 4 | 2 | 3 | 0 | 1 | 5 | 2 | 3 | 0 | 2 | 0 | 0 | 1 | 0 |
| elsewhere | 23 | 23 | 10 | 18 | 30 | 13 | 23 | 27 | 2 | 6 | 7 | 4 | 11 | 10 |

`test_observers`' recorded day is unchanged.

**At dawn** the rule costs about 0.05 s of a day's planning on the development machine under load (days of cities 0 to
3 each planned with and without it, back to back: 1.63 s without, 1.68 s with), of which 0.04 s is inside the rule and
the rest the offers made after a refusal; day 13, whose asks are about four times as many, spends up to 0.16 s inside
it. Before it read a plan's people only where a vehicle reaches them, it cost about four times as much. The change moved
nothing: the placements of 42 days were identical before and after it.

## Rejected

- **The vehicle's ground and height as its box**: a burnt-out car's and the backing truck's bodies are a band and a
  point, smaller than their pictures.
- **Drawing the person over the vehicle** (the item's plainer alternative), not built: a man drawn over a van that
  stands in front of him would read as standing on it.

## Proposed, not asked for

All of the rule is the builder's and the filer's, open to the player's overturn: that whoever has to be seen is covered
not at all and whoever is only part of a place up to half (the brief's pick); which counts as which; that the candidate
gives way, a vehicle too; and that the guard at a checkpoint's hut, never once covered, is not judged.

Stills: `docs/evidence/misty-osprey-the-leaf-blower-stands-clear-of-the-van-2026-12-25/`.
