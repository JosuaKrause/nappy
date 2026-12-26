# The city at people's scale: the amendment for a block of 10 and a vehicle in the middle

An amendment to the plan of the queue entry sandy-penguin, "The city drawn and modelled at people's
scale" (its `plan.md`, called **the plan** here; "the signed plan" stays what it is there, the plan
of the entry golden-pelican, "Real-size vehicles on footprint-sized streets"). **Signed by both
planners, the Fable side and the Opus side**: the Fable side drafted it, the Opus side answered
with three texts it would not sign without and some smaller ones, each checked against the code
and its probes and taken in (the last section says which).

The player has decided, after the first pictures: "okay, let's do 2 tiles both directions, 10 tiles
long. make sure the van is in the _middle_ of the sidewalk otherwise it looks odd"; "middle based
on the bounding box / footprint, not overall sprite"; and "middle of the sidewalk as in middle of
two tiles, not the center of 10 tiles in the block" (inbox #2369 in spotted-lark). So the sidewalk
is two tiles on both kinds of street, the block is 10 tiles where the plan has 12, and a parked
vehicle's footprint has its middle on the middle of its sidewalk on both kinds of street. Nothing
of a sidewalk of three tiles is kept. With them: "my question is still what happens if the player
is on the lower sidewalk. their thumbs are surely gonna block most of the important screen"
(inbox #2367 in spotted-lark), and "take one segment out of the water tower"
(inbox #2368 in spotted-lark).

**How to read it.** Each part below names the section of the plan it changes and gives the text as
it stands after the change; a table row replaces the row with the same first cell. What is not
named stands. The probes `t0` to `t7` are in `probes/` beside this file with two READMEs that say
how each was run (`t0` to `t4` the Fable side's, `t5` to `t7` the Opus side's); they go into the
plan's evidence folder as `probes-amendment/`. Read against main at 7276d3441, and again at
24f266317 for the picture of four blocks. Every Godot run is on main's streets of six tiles, as
the plan's own are. A name invented here is said to be.

## What changed and why

- **The block is 10 tiles and the sidewalk two, by the player's decision.** The question
  `sidewalk-two-or-three-tiles` is answered and leaves section 7; the flip waits on no answer.
- **The row rule as signed does not make courts at a block of 10**: four rows, a court of four
  and four rows are 12, and the block has 10. With the signed cuts 5 of 40 seeds make a city and
  no city found has a court inside a block (`t0`). **The court stays the square of 4 by 4 it is
  today and the houses north and south of it are three rows deep**, one floor and one row of roof
  (3.3). A court two rows deep, the first draft's cure, is under the 16 tiles the escape's planner
  counts as a place to rest, so the game would have dropped every one (`t5`).
- **A parked vehicle stands in the middle of its sidewalk, always, measured by its footprint**
  (3.4, rewritten). The rule that stood it at the curb where that left 20 px or less goes, with
  its check; every footprint still shuts its sidewalk from the middle, by 11 to 24 px. The repair
  van's work site stands behind the van, is solid, and the van is offered no tile where the two
  would shut a junction's corner.
- **Every start value of section 4 is worked out again** for a period 1.18 times today's (the
  plan's is 1.32) and a block's side 1.25 times (1.5): the calm multiplier 17, the bar's fall 5.4,
  the reaches of noise 6/5 with peaks at about 0.87, the crowd 0.85, the beats 10 tiles, the
  routes 6/5, the lights' cycle 19.5 s, the map 194 by 182 tiles.
- **The water tower is one section shorter**, 113 px, and at a block of 10 it stands on the roofs
  of six rows only: half of the roofs that carry anything, where the plan's block gave it nine in
  ten (3.5).
- **The rule for the lower sidewalk is measured to the thumbs**, not to the controls' rings
  (3.9, new). With the controls where they are today's camera keeps it only in part, and no camera
  can keep it and show the far sidewalk clear of the meter bars; with the controls lower today's
  camera keeps it everywhere on her sidewalk. So the lower controls are what answers the player's
  question, and they come before the new camera is judged. The flip changes nothing under the
  thumbs on a street running across, since that street stays 192 px.
- **The player is told in one list** (section 7), which begins with what the picture of four
  blocks they judged the block by shows and the game does not.
- **The order** keeps its letters. B2 is tested on a fixture of 10, G carries 10, 17 and beats of
  10, I carries the middle and loses the curb, and M3 gains a roof of one row.

## The opening lines

**Add after "Nothing is built."**

The block's length, the sidewalk's width and where a parked vehicle stands are the player's
decision of 2026-12-15 (inbox #2369 in spotted-lark), taken after this plan was signed at a block
of 12; the numbers for a block of 10 are measured by the probes `t0` to `t7` in
`probes-amendment/`, read against main at 7276d3441.

## Section 1, in short

**Replace the bullet "Blocks of 12 tiles, 11 by 11 of them" with:**

- **Blocks of 10 tiles, 11 by 11 of them, on the signed streets** (seven tiles on a street running
  up, six across, a sidewalk of 64 px everywhere), by the player's decision
  (inbox #2369 in spotted-lark). People and vehicles keep their sizes and speeds. The map is 194 by
  182 tiles.

**Replace the bullet "A building piece is at least four rows deep" with:**

- **A building piece is at least four rows deep**: one floor and two rows of roof. The houses
  north and south of a court inside a block are three: one floor and one row of roof. The
  generator cuts on even rows, four or more from a lot's north and south edges, and a court inside
  a block keeps today's square of four tiles in its middle (3.3).

**Replace the bullet "The water tower is 4.9 m to its top" with:**

- **The water tower is 4.1 m to its top where a real one is 9**, one section of its tank shorter
  than the first sheet's at the player's word: a picture of 113 px on a roof of six rows (3.5).

**Add after it:**

- **A parked vehicle stands with the middle of its footprint on the middle of its sidewalk**, on
  both kinds of street, and shuts it from there (3.4).

**In the bullet "Every time and length the city's size sets moves with it", nothing changes but the
factor it points at** (section 4: 6/5 where it was 4/3).

**Replace the bullet "Two questions for the player" with:**

- **One question for the player** (section 7): whether every noise carries further or only those
  that already cross the street, which one pull request waits for. The sidewalk's width is
  answered.
- **The camera's entry is handed one rule**: on the lower sidewalk of a street running across, her
  sidewalk stays above the thumbs on the controls; the controls' lower place is what lets a camera
  keep it (3.9).

## Section 2, what both sides hold

| | |
|---|---|
| The lattice | tile 32 px; the signed streets; block 10; 11 by 11 blocks; walking speed 92 px/s |

**In the row "Heights", after "with two rows of roof left", add:** "(one on the pieces of three
rows beside a court, 3.3)".

## Section 3.2, the building's shadow

**Replace "the tower's far end falls 61 px west and 61 south at 4.9 m, `j1_numbers.py` section 6"
with** "the tower's far end falls 51 px west and 51 south at 4.1 m, `t2_numbers_at_10.py`
section 7".

**Add to "Measured, why by height is not built on a guess":** At a block of 10 the one tile shades
15.7% of the sidewalk, 0.1% of the road and 45.0% of the alleys' ground
(`t5_court_4x4_rows3.out.txt`), between today's and the block of 12's. Shade by height is not
measured again at 10: the fronts are as high and the streets as wide as at 12.

## Section 3.3, the rows a building needs

**Replace the decision's line with:**

**Decided: four rows, with the generator's cuts made for it, and three beside a court inside a
block. Three is a size the city makes nowhere else.**

**Add to the bullet "Why four":** Beside a court inside a block of 10 a piece has three rows and
one row of roof, since four, a court of four and four are 12. That is within the player's rule,
which asks for one wall and one roof (inbox #1957 in minty-gecko); that a roof has two rows is
this plan's own rule, and the game draws roofs of one row today, on its 891 lots of two rows.

**Replace the bullets from "The cuts" to "What the generator's suites say" with:**

- **The cuts** (`t5_court_shapes.patch`: the plan's `j2_rows_rule.patch`, the court's own rows,
  and the join and the validation asked for the lot's own least; a probe and not the build):
  - an alley across a block is cut on an even row, four or more from the lot's north and south
    edges;
  - **a court inside one block keeps its size, 4 by 4 tiles, and leaves the same rows of building
    north and south of it**: `(BLOCK_SIZE - COURTYARD_SIZE_TILES) / 2`, at most
    `MIN_BUILDING_ROWS`. That is two on today's block, three on a block of 10 and four on one of
    12. So the flip still changes one number, and at today's the court is where it is now. On a
    block of 10 its two cuts fall on the block's third and seventh rows, the only cuts on an odd
    row; a piece of three rows is one whole floor and one row of roof, so no floor is cut through.
    The apartment complex's court keeps four rows, on even rows;
  - **the least rows are the lot's own**, asked by every reader in the generator: the cut, the
    join of shallow pieces (`_without_one_row_pieces()`, `_join_one_row_piece()`) and
    `validation_problems()`. With the join left at four, an archway to the west or east leaves
    pieces of one and two rows that cannot be joined, and 14 of 40 seeds make a city; asked for
    the lot's own, 40 of 40;
  - the wall across a dead end is four rows deep on a street running up and stays two columns on a
    street running across (it is then six rows deep);
  - the two pieces beside her doorstep are not buildings (below).
- **Why the houses beside the court give, and not the court.** With the cuts as signed 5 of 40
  seeds make a city themselves at a block of 10 (`t0_block10_plan_rule_as_signed.out.txt`: a
  building lot one or two rows deep is named 122 times), and every city found is one in which no
  block rolled a court: the rule would be kept by the courts going, with nothing saying so. A
  court two rows deep keeps the rule and loses the court (`t5_court_4x2_rows4.out.txt`,
  `t5_court_6x2_rows4.out.txt`, `t6_court_and_thumbs.out.txt` section 1):
  - at 8 tiles (4 by 2) and at 12 (6 by 2) it is under the 16 the escape's planner counts as a
    place to rest (`FinalePlanner._SMALLEST_CALM_AREA`, whose comment says "A courtyard is 16
    tiles and is the smallest thing in a generated city that counts; anything under that is a
    corner of one, not a place"). None of a city's courts count, and 2 and 3 of 80 ways out of the
    city pass fewer than the three parks they owe;
  - she crosses the smaller in 1.2 s against 7.0 s to fill the sleep meter, six turns on a strip
    36 px deep for her middle, which is the circling the player traced in a courtyard
    (PLAYTEST-03, 20 s of it);
  - it is as deep as an alley is wide, with five of its eight tiles in the one-tile shade.

  A court open to a street is no courtyard to the player: "if so it needs to be surrounded by
  building on the block" (PLAYTEST-07, row 8). Three rows cost a roof of one row on about four
  pieces a city, all beside courts.
- **The court at 4 by 4 between houses of three rows** (`t5_court_4x4_rows3.out.txt`,
  `t6_court_and_thumbs.out.txt` section 1): 16 tiles, 7 of them in the shade as today; the
  escape's planner counts 67 of 67; no way out of the city passes fewer than its three parks; 4.6
  walks from corner to corner fill the sleep meter, where it is 3.7 today and 5.2 at the plan's
  block of 12.
- **The rule is written over one number, the least rows of a piece** (`MIN_BUILDING_ROWS`): a cut
  falls on a multiple of half of it, at least that many rows from a lot's north and south edges,
  and beside a court inside a block the least is what the block leaves, never more than that
  number. At 2 that is today's rule, so the pull request that writes it (B2) changes no city. The
  flip changes the one number.
- **Measured with them at a block of 10**, with the start values of 4.2
  (`t5_court_4x4_rows3.out.txt`, 40 seeds): all 40 seeds make a city themselves (38 on main as it
  is); 6,226 lots, 163 of them three rows deep, every one beside a court inside a block, and none
  shallower; 1,567 are four rows deep, 58 five, 468 six and 3,850 ten. 35 of the 40 cities have a
  court inside a block, 67 in all, each 4 by 4. There are 39 apartment courts of 12 by 12 and 320
  plazas of 4 by 4.
- **An alley across a block has one place at a block of 10**: four rows from the north edge, with
  four rows south of it (499 alleys in the 40 cities, all there, as many as today). On today's
  block it lies two or four rows down by the roll. It costs no way through.
- **What four rows cost**: 29% of the lots (1,788 of 6,226) are under six rows deep and stand one
  floor high whatever their height rolls, where the block of 12 has a fifth; today 35% of the lots
  are under six rows deep, and 891 of 6,326 are two rows deep and show one row of wall. The rows
  of houses on both sides of an alley across, north and south of a court, and beside a plaza are
  among them.
- **What the generator's suites say** (`t7_suites_court_4x4.out.txt`: `test_generator`,
  `test_home_block`, `test_blocks` on that tree): 340 fail, in five groups, and each is a sentence
  of a test that states today's shape: the dead end's wall named two tiles deep and at one end
  (120); the home's notch leaving three buildings and the building lots covering every building
  tile (156, from her doorstep's two pieces); the home block's three buildings and its roof
  furniture (2); the calm zone's relation (3, section 4); and "no building piece is one row deep"
  (59), which reads the constant and is told the lot's own least. B2 and G rewrite those sentences
  as relations.

**Replace the bullet "The two pieces beside her doorstep" from "are 5 by 2 tiles" to "a half bay
of blank wall at each end." with:**

- **The two pieces beside her doorstep** are 4 by 2 tiles on a block of 10 and cannot hold a floor
  and a roof. They stay what they are in rows, one of wall and one above it, and are drawn as what
  that is at K: a walled front yard, a wall 32 px high with a yard behind it (the name **front
  yard** is this plan's; a part of the kit), two bays wide each. They are solid, as today, so
  nothing about where she walks at her door changes. Her building behind them is 10 by 8: three
  floors and two rows of roof. Her front is five bays wide and her door is its middle bay, so
  every bay is whole.

(The rest of that bullet stands.)

**Replace the bullet "Widths" with:**

- **Widths**: 28 of the 6,226 lots are one column wide, and the pieces west and east of a court
  are three columns, a bay and a half. A half bay of blank wall is a kit part; no lot is refused
  for its width. A block's whole side is five bays: two shops of two bays and a door, where a
  block of 12 holds three shops.

**Replace the last bullet, "A floor's count never eats the roof", with:**

- **A floor's count never eats the roof**: floors are capped at (depth - 2) / 2 and are at least
  one, so a lot of three or four rows has one floor and one of six has two.

## Section 3.4, replaced whole: a parked vehicle stands in the middle

### 3.4 A parked vehicle stands in the middle of its sidewalk

**The rule: a vehicle parked on a sidewalk stands along its street with the middle of its
footprint on the middle line of its sidewalk, on both kinds of street.**

- **The footprint** is the rectangle the vehicles' table gives (`VehicleFootprint.of(look)`, the
  signed plan's 4.1: the tire box and whatever rests on the ground).
- **The sidewalk's middle line** is the line between its two tiles, 32 px from the line where the
  road ends and 32 from the line where the lots begin, as `StreetLattice` hands the band out. It
  is not the middle of the block's length.
- **The middle is measured by the footprint; the roof, the shadow and the mirrors do not count.**
  The view draws a vehicle's roof up the screen from its footprint and its shadow west and south
  of it, so a picture's box is never centered on its wheels; open doors and running boards hang
  over the footprint. None of them is read. No curb is read either.

The player: "make sure the van is in the _middle_ of the sidewalk otherwise it looks odd";
"middle based on the bounding box / footprint, not overall sprite"; "middle of the sidewalk as in
middle of two tiles, not the center of 10 tiles in the block" (inbox #2369 in spotted-lark).

**Which of the player's earlier words it follows, and which it replaces.**

- It follows "the van should be placed in the middle" (inbox #2336 in amber-lemur), said of a van
  at the curb of a street running across.
- It replaces the reading of "unless curbside van is large enough to block the full sidewalk"
  (inbox #2336 in amber-lemur) as an exception that keeps a wide vehicle at the curb on a street
  running up. No vehicle stands at the curb.
- It keeps "if it's blocking it should actually block. place the objects on the sidewalk in a way
  that the player can't pass", and "for a van to block the sidewalk it will need to block the
  whole sidewalk. plus a tiny margin that is not enough to walk past" (inbox #2336 in amber-lemur):
  the table below.

**Every footprint in the middle of 64 px** (`t2_numbers_at_10.py` section 6, the footprints of the
signed plan's 4.1; she needs 28):

| Vehicle | Across its sidewalk, as seen | Free on each side, street across | Free on each side, street up |
|---|---|---|---|
| a car, taxi, police car | 30.1 and 46.7 px | 16.9 | 8.6 |
| delivery van, delivery truck, repair van | 32.3 and 50.2 | 15.9 | 6.9 |
| ice cream truck, unmarked van, army truck | 31.8 and 49.4 | 16.1 | 7.3 |
| moving van (measured at its install) | about 32.5 and 50.5 | about 15.8 | about 6.8 |
| fire truck | 34.2 and 53.2 | 14.9 | 5.4 |
| riot van (measured at its install) | about 38 | about 13 | by its measure |
| a hard seal's wreck, which lies across a street running across and along one running up | 56.9 and 46.7 | 3.6 | 8.6 |

- **Each shuts its sidewalk.** From the middle, a footprint leaves 28 px on a side only if it is
  8 px or less across the sidewalk. The widest gap in the table is 16.9 px, 11.1 under what she
  needs; the narrowest is 3.6.
- **Nothing turns on a line's place.** Both gaps are the same by construction, and the outcome
  does not depend on where a curb is drawn, which is what the plan's threshold of 20 px was for.
- **A street running up is where it changes.** The signed stance there was the curb, with 10.8 to
  17.3 px left toward the house; now 5.4 to 8.6 px are left on each side. On a street running
  across the vehicles were centered already, the repair van aside (below).
- **Its field goes with it.** The field's point is the vehicle's own middle (the signed plan's
  4.2), so it stands 16 px further from the road than today's, on both kinds of street, where the
  signed plan has 16 on a street running across and 9 on one running up.
- **Its role does not change.** Every row of the signed plan's 5.2 that is a wall by where it
  stands today is one after: the widest free strip is under 28 on both sides (`EventScheduler`'s
  reading of the band, which makes a row a wall when the widest gap is under
  `RouteSidewalkRule.HER_LANE_CLEARANCE`, 28 px).

**What stands round a vehicle, placed for one at the curb.**

- **The rows pinned to the curb.** Four vehicle rows are pinned there on main
  (`EventDef.Pavement.AT_THE_KERB`): the delivery van, the repair van, the ice cream truck and the
  moving van. I takes the pin off them. A seal's pair of delivery vans stands as the delivery van
  does, as signed; `SealPlanner.sealed_draft()`, which pins a seal's unpinned bodies to the curb
  so that they are not centered, is read again in I so that it puts no vehicle back there. The
  food cart and the skip are not vehicles; they keep the curb, and the food cart keeps the lane it
  leaves on purpose.
- **The repair van's hole, its frame and its cones** are 20 px across. Beside a van in the middle
  there are 15.9 px on a street running across and 6.9 on one running up, so the site no longer
  stands beside the van anywhere: **it stands behind the van along the sidewalk, on both kinds of
  street, its own middle on the sidewalk's middle line**, wholly inside the sidewalk
  (inbox #2348 in woolly-elk: "just place it further in"). One stance serves both streets, and
  the model's render with the hole behind (#2316) is the one both use.
  - **The site is a piece of the row's body** (`BodySpec.declared_pieces()`, the pieces a row's
    body is declared in), a rectangle behind the van's, so the dawn and she both meet it. The
    signed footprint is the van alone, since beside the van she could not get to the site; behind
    it she can, and would walk over the open hole up to the van's doors. Today's disc of 48 px
    covers both.
  - **A repair van is offered no tile where van and site leave under 28 px of a junction's
    corner.** Van and site together are about 121 px along the sidewalk. On the tile beside a
    junction the van alone reaches 28.6 px into the corner of 64 on a street running across and
    leaves 35.4, which she passes; with its site on that side it reaches 60.7 and leaves 3.3, so
    the sidewalk of the crossing street is shut as well, which neither today's disc nor the signed
    stance does (`t6_court_and_thumbs.out.txt` section 3, with a site of 32 px; on a street
    running up 19.3 px are left where the van alone leaves 51.3). That is against "blocked paths
    will still be blocked the same way" (inbox #2336 in amber-lemur). The van cannot be turned to
    put its back away from the junction: a parked vehicle is headed the way the lane beside it
    drives (`PlanBuilder.parked_heading()`; inbox #2332 in pebbly-otter). So the one tile is
    withheld: the tile beside a junction at the van's back, at most 26 repair vans in the 84 days
    measured for the signed plan (`corner_shift.out.txt`; how many of the 26 have their back to
    the junction was not counted). Every other row keeps its tiles, as signed.
  - I measures the site at its install and what each vehicle leaves of a corner, the moving van's
    with its ramp first.
- **The ice cream truck's window.** Its model has a sales window on both sides and nobody is
  drawn at it; no line of customers exists in the game. Nothing stands beside it, so nothing
  moves. If a line of customers is ever drawn, it stands at the truck's end along the sidewalk,
  since 16.1 px beside it hold nobody.
- **The doors men get in and out of.** Between a vehicle in the middle and the wall or the curb
  there are 5 to 17 px, and a walker's body is 18 across. Nobody is stood there: a man a parked
  vehicle lets out appears at its end, on the sidewalk's middle line, or from behind it, as the
  entry olive-raven (the man comes out from behind the vehicle on the far side) designs it. On a
  street running up the signed stance left 11 to 17 px on the house side, no room for him either.
- **The raid's vans** stand on the far sidewalk of her street, a street running across, three
  tiles to each side of her door (`ResistanceHappenings.RAID_VAN_OFFSET_TILES`), each in the
  middle of that sidewalk with about 13 px on each side. At a block of 10 her door is the block's
  fifth and sixth columns, so the vans' middles are 80 and 272 px along a block of 320, and a van
  87 to 95 px long ends inside the block's corner, by 4 px or less. At today's block of 8 the east
  one would reach about 30 px into the junction's corner at real size. I reads it again against
  the riot van's measured footprint.
- **The truck backing into a building** is not parked along its street: it stands across the
  sidewalk, nose at the road's line and 47 px inside the building's front, and leaves nothing on
  either side. A footprint 110.6 px long has no middle on a sidewalk of 64 that keeps it off the
  road: centered, 23 px of it would stand in the near lane. The rule does not move it. Its stance
  is the signed plan's question `backing-truck-across`, built on its pick.
- **The dawn's readers and the suite** read the footprint where it stands, as signed; nothing
  about them changes but the place.
- **The clips are taken again** with the vans in the middle on both kinds of street.

**The check that holds it** is in the signed suite `tests/test_sidewalk_is_shut.gd` (the signed
plan's 5.4), on a street of each direction of the fixture:

- **in the middle**: for every vehicle the rules stand on a sidewalk along its street, the middle
  of its footprint's rectangle across the sidewalk is the sidewalk's middle line, the two gaps are
  equal, and each is under 28 px. It is asked of the one function that says where a body stands
  across a sidewalk (the signed plan's 5.1, which `BodyStance`, the role and `validate()` all
  call); that function is handed the footprint and the band and no picture;
- **the picture does not move it**: the same answer comes back for a picture of any size and
  offset, and an installed vehicle's picture is drawn with the footprint's middle, as its install
  writes it into the vehicles' table, on the body's middle;
- **a corner stays open**: no parked vehicle, its work site counted in, leaves under 28 px of a
  junction's corner of 64 (the repair van's withheld tile, above);
- the signed checks stand (by the bodies, by walking, the dawn agrees, the other way round). The
  plan's own added check, that no outcome turns when the curb's line moves by a pixel, goes: no
  curb is read.

## Section 3.5, the water tower

**Replace the decision's paragraph with:**

**Decided: one section of its tank shorter than the first sheet's tower, at the player's word:
4.1 m to its top where a real one is 9 m, 0.46 of true size: a picture of 113 px from the front of
its foot to the far rim of its top, 54 px across its tank as before.** The player: "scale water
towers down a bit. people usually see them from the street so a smaller scale is already what
people have in mind" (inbox #2360 in sunny-dolphin); and of the tower of 128 px on the first
sheet, "take one segment out of the water tower" (inbox #2368 in spotted-lark). The tank loses one
of the three sections between its hoops; its width, its legs and its roof stay, and the tower
stands 79 px where it stood 94.

**Replace the table and its lead with:**

Against its roofs at a block of 10 (`t2_numbers_with_square_courts.out.txt` section 7, over the
5,731 lots of homes and shops of `t5_court_4x4_rows3.out.txt`; a thing stands on no outermost row
or column of its roof, its picture's top stays inside its lot, and the tank spans two columns at
every height):

| Tower's picture | Of true | Roofs that carry anything and hold it, block 10 | The same at a block of 12 |
|---|---|---|---|
| 96 px (three rows of roof) | 0.41 | 98.7% | 98.6% |
| **113 px (four rows)** | **0.46** | **49.6%** | 92.7% |
| 128 px (four rows) | 0.54 | 49.6% | 92.7% |
| 160 px (five rows) | 0.68 | 49.6% | 92.7% |

**Replace the bullets "Why 128" to "160 is the next size up" with:**

- **The section taken out changes no roof.** At 113 px as at 128 the tower needs four rows of roof
  from its foot's row to its lot's north edge, so a roof of six rows.
- **The block of 10 changes the roofs.** A lot a whole block deep is ten rows: three floors leave
  four rows of roof and two floors leave six. Of all roofs 37% are one or two rows and carry
  nothing, 31% are four rows and 31% six; at a block of 12 the roofs that carry anything are six
  and eight rows. So, with two and three floors rolled as often as each other, the tower stands on
  half of the roofs that carry anything: the buildings of two floors on a whole block's depth. No
  building of three floors on a block of 10 carries one, and her own building, with two rows of
  roof, carries nothing.
- **What would put it on the three-floor buildings, and is not taken**: a picture of 96 px or
  less, 0.41 of true, a size the player has not asked for after setting it twice; or its foot in
  the roof's front row, against the rule that nothing stands on a roof's outermost cells, which
  are the ones that draw the roof's lip. The roofs' kit sheet (M3) shows a roof of four rows with
  what it does carry.
- **Its share of its building**: it stands 79 px on a front of 128 or 192, where today's tank is
  drawn 48 px on a front of 64 to 96.

**Replace the bullet "Its shadow is correct for the size drawn" with:**

- **Its shadow is correct for the size drawn**: the model's outline at 4.1 m, its far end 51 px
  west and 51 south of its foot, dropped by the building's height where it leaves the roof.

**Replace the last bullet with:**

- The first sheet shows it at 128 px; the roofs' kit sheet (M3) shows it at 113 on a roof of six
  rows. **M3's sheet also shows a roof of two rows with a chimney and a skylight on it, as the
  picture of four blocks has them, beside a bare one.** Bare is what the rule gives: nothing
  stands on a roof's outermost cells, and a roof of one or two rows has no others. The rule rests
  on today's drawn roof tiles, which the kit replaces, so it is the player's eye that decides;
  building it is P's, and one number.

## Section 3.7, trees

**In the bullet "Rarity follows the periods, not the pixels", replace the count with:** 28 street
trees a city at a block of 10 (24 to 32, `t5_court_4x4_rows3.out.txt`) where there are 27
today (23 to 33, `j2_block8.out.txt`).

## Section 3.9, new: the lower sidewalk and the controls

### 3.9 The lower sidewalk and the controls

The player: "my question is still what happens if the player is on the lower sidewalk. their
thumbs are surely gonna block most of the important screen" (inbox #2367 in spotted-lark), after
"the controls of the game with the camera change now are on top of the other sidewalk which is
probably fine but how would it work when the player walks on the lower sidewalk?"
(inbox #2349 in woolly-elk).

**Decided: this plan changes neither the camera nor the controls. It hands their entries one
rule, measured to the thumbs, with its numbers, and the order the rule needs: the controls' lower
place before the new camera is judged. With sidewalks of two tiles a street running across stays
today's 192 px, so the flip changes nothing under the thumbs on such a street.**

All sizes are px of the game's world, of which the screen shows 640 by 360
(`t2_numbers_at_10.py` section 8, `t6_court_and_thumbs.out.txt` section 2).

- **What the controls cover.** The game counts two corners as hidden (`ScreenCover`, the object
  that tells the world what the controls hide): each from its screen edge to its ring's far edge
  and from the ring's top down, the player's own measure (inbox #581 in feathery-lynx). With the
  rings where they are (`TouchControls.FOCUS_LEFT` and `FOCUS_RIGHT`, 120 px under the middle of
  the 1280 by 720 design box and 400 to each side, the running ring 49 in radius) the corners
  begin 35.5 px under the screen's middle and 175.5 px to each side of it.
- **A thumb covers more than its ring.** The picture made for the player's question
  (`6-lower-sidewalk-and-thumbs.png` of the first sheet's folder) draws a thumb 100 px wide with
  its tip 12 px over the top of its ring. That is an estimate, 19 mm on a screen 68 mm high, and
  not yet a look on a phone. By it a thumb's tip is 23.5 px under the screen's middle, and about
  300 px of the screen's width stay open between the two thumbs, where 351 are open between the
  rings.
- **The street against it**: above the rings' top the screen has 215.5 px, 23.5 more than a
  street running across; above the thumbs' tips it has 203.5, 11.5 more; and above the thumbs and
  under the meter bars, which cover the top 15.5 px where they stand, 188, 4 less than the street.

**The rule, for the entries leafy-moose** (the camera moves smartly and keeps in view what
matters) **and bouncy-penguin** (the controls lower on the screen), **checked by the entry
quiet-beaver** (her sidewalk never lies under the thumbs):

> While she walks along the lower sidewalk of a street running across the screen, and the touch
> controls are the ones in use, the camera's middle stands no higher above that street's lower
> edge than a thumb's tip is under the screen's middle: the rings' top (35.5 px with the rings
> where they are, 75.5 with the lower ones) less what a thumb reaches over its ring (12 px, until
> it is looked at on a phone), so 23.5 and 63.5. And no lower than 12 px above that edge, so that
> the far sidewalk is whole on the screen; 27.5 px keeps it clear of the meter bars too. The
> bounds are read from the controls and the lattice; only the thumb's reach is a number of its
> own.

**What today's camera, which is on her, does to it.** She walks from 14 to 50 px above the
street's lower edge (a sidewalk of 64, her body 28). Px of her sidewalk's 64 that are lost, in the
two outer stretches of the screen:

| She walks | Rings where they are: beside a ring; under a thumb | The lower rings: ring; thumb |
|---|---|---|
| against the houses | 0; 0 | 0; 0 |
| the middle line | 0; **8.5** | 0; 0 |
| against the curb | 14.5; **26.5** | 0; 0 |
| the middle line, turned to face up the screen | 28.7; **40.7** | 0; 0.7 |

- **With the controls where they are, today's camera keeps the rule only in part**, on today's
  streets as after the flip: the half of her sidewalk against the houses, and not its middle
  line. What is lost is the strip against the houses, far to each side of her; nothing near her
  is under a thumb, since the thumbs begin about 150 px to each side of the screen's middle.
- **No camera keeps all of it with the controls where they are.** It has 11.5 px to stand in (12
  to 23.5), which holds her sidewalk above the thumbs and the far sidewalk on the screen, with a
  line 8.5 px or more under her sidewalk's middle line; and it cannot clear the meter bars as well
  (27.5).
- **With the lower rings the camera has 51.5 px** (12 to 63.5), and today's camera keeps the rule
  wherever she walks on her sidewalk.
- **Today's look-ahead** (`Stroller.CAMERA_LOOK_AHEAD`: the view leads her by 46 px the way she
  faces, 0.7 of it up and down the screen) moves the view along the street only while she walks
  straight along it. When she faces up the screen, as she does to cross, it lifts the view
  32.2 px: the table's last row. Turning to cross is the moment she leaves her sidewalk, and the
  rule does not ask for it then.
- **What the player asked of that camera** (inbox #2336 in amber-lemur):
  - "like moving it towards the middle etc": on the lower sidewalk a camera on the street's middle
    puts her sidewalk 32 to 96 px under the screen's middle, nearly all of it in the rings' rows.
    **It breaks the rule, with the rings where they are and with the lower ones.** The lower rings
    give it 31.5 px of the 64 (from her sidewalk's middle line at 32 to 63.5), at which the view
    reaches 51.5 px up the fronts across the street, most of a ground floor of 64 px with its door
    of 54; from the middle line today it reaches 20 px, 15.5 of them under the meter bars. On the
    upper sidewalk it is free: the lower sidewalk lies in the rings' rows there whether the camera
    is on her or on the middle, the case the player calls "probably fine"
    (inbox #2349 in woolly-elk);
  - "when the player steers towards an alley it can move up and won't have to show the other side
    of the street anymore": an alley that goes up opens beside the upper sidewalk, and moving up
    from there costs the lower sidewalk, which those words allow. From the lower sidewalk an alley
    goes down: the camera moves down, the far sidewalk leaves the top of the screen, and the
    alley, 64 px wide under her, lies between the two thumbs. Neither breaks the rule.

**What it means for the entries.**

- **The lower rings are what answers the player's question, and the camera keeps the answer.**
  The entry bouncy-penguin moves the rings to 200 px under the middle of the design box where they
  are 120, the orchestrator's pick, open to the player. **It is built before the camera of the
  entry leafy-moose is judged**, so that the camera is designed and looked at against the room it
  will have. The controls stay after the city's scale, as the entry bouncy-penguin has it. The
  flip needs neither.
- **The plainest way for the camera to keep it**, named here and left to that entry's design: on a
  street running across, the camera's height is taken from the street and not from her feet or her
  facing. While she is on the lower sidewalk it holds a line inside the rule's bounds, wherever
  across the sidewalk she walks and whichever way she slants, and it follows her up only once she
  steps onto the road. It is also a camera that does not move when she weaves round a walker.
- **The check on a phone** (quiet-beaver) comes after both, and settles the thumb's reach.

**The entry quiet-beaver's text is corrected**, since it says today's camera keeps the rule. In its
README's Context, in place of the sentence that begins "With sidewalks of two tiles and the camera
on her, as it is today" and ends "the thumbs lie on the roofs of the block below.":

> With sidewalks of two tiles and the camera on her, as it is today, the street's lower edge is 14
> to 50 px under the screen's middle, by where across her sidewalk she walks. On the middle line
> (32) the whole sidewalk is above the rings and a thumb's tip, about 12 px over its ring, covers
> about 8 of its 64 px. By the curb about 14 px lie beside the rings and 26 under the thumbs; by
> the houses none. So today's camera keeps the rule only in part. The lower rings of
> bouncy-penguin (tops 76 px under the middle, thumbs about 64) keep it everywhere on the sidewalk
> with the camera on her.

In its paragraph on the band, "today's camera keeps the rule, and it is the camera's new design
and the controls' new place that can break it" becomes "today's camera keeps the rule in part, the
controls' new place mends it, and the camera's new design must not undo it". In its item's file
the rule reads "above the thumbs' tips" where it reads "above the tops of the two rings", and
"with no number of its own" becomes "with one number of its own, how far a thumb reaches over its
ring".

**Two more facts for the camera's entry.**

- **A street running up is 224 px after the flip.** From the middle of her sidewalk the far
  sidewalk lies 128 to 192 px to the side: its outer 16.5 px, the lane against the houses, fall in
  a ring's columns below the rings' top, and up to 42 px of it in a thumb's; on today's 192 none
  of it is in a ring's columns. Her own sidewalk is never under a thumb there. A move of 16.5 px
  toward the street's middle clears the rings' columns.
- **On the upper sidewalk of a street running across** the lower sidewalk lies in the rings' rows
  with the rings where they are and with the lower ones.

## Section 4, every timing and reach the city's size sets

### 4.1 The factors

**Replace the table and the paragraph after it with:**

`t2_numbers_at_10.py` section 1.

| What grows | Today | Block 10 | Factor |
|---|---|---|---|
| A block's side | 256 px | 320 px | 1.25 |
| A period along a street running across | 448 px, 4.87 s walked | 544 px, 5.91 s | 1.21 |
| A period along a street running up | 448 px, 4.87 s | 512 px, 5.57 s | 1.14 |
| The mean period | 448 px | 528 px | 1.18 |
| A calm zone of two by two blocks, corner to corner | 10.82 s | 13.04 s | 1.21 |
| Her door to the nearest calm area, median (`p6`, `t5`) | 45 tiles, 15.7 s | 50 tiles, 17.4 s | 1.11 |
| A street's width | 192 px | 192 across, 224 up | 1.00, 1.17 |
| Street inside the crowd's box of 1,600 px (`p10`) | 11,429 px | 9,706 px | 0.85 |

**A length along the city takes the period's factor, rounded to 6/5; a number pitched against a
block's side and not a period takes 5/4.** Each is a start value: it is set, the cost table is
regenerated (`tools/cost-table.sh`), and the measurement named in 4.5 is taken before its pull
request merges (the skill **balance**: a density is measured, never derived).

**Add to "A day is not a length":** No day is walked at a block of 10: `j4_walked_days.sh` walked
8 and 12, and 10 lies between them.

### 4.2 What moves

**Replace these rows (the rows not named stand):**

| Number (main's value) | Factor | Becomes | Measured effect |
|---|---|---|---|
| The day's clock (`Tuning.DAY_LENGTH_SECONDS` 210, `CURFEW_DAY_LENGTH_SECONDS` 180) | measured; the period's 1.18 at most | set in T1 so that the walked days take the share of the clock they take today, on the sum over days 6 to 14 and three seeds, leaving out a day that does not finish on both lattices | no day is walked at a block of 10; the five walked days of `j4` are 1.06 times as long in sum at a block of 12. By arithmetic on the medians a day walked well (out, calm, back) is 41.9 s today, 45.3 s at a block of 10 with nothing moved (1.08) and 47.8 s with the calm rate moved (1.14) |
| The sleep meter's rate on a street (`Tuning.SLEEPINESS_GAIN_WALKING` 0.42 a second) | the clock's, inverted | 0.42 x 210 / the new clock (0.368 at 240, 0.356 at 248) | a whole day of street alone reaches 88% of the meter, as its comment and `tests/test_meters.gd` hold it; at a clock of 240 with this kept it reaches 101% |
| The calm zone's multiplier (`Tuning.SLEEPINESS_CALM_ZONE_MULTIPLIER` 21) | to the zone | the calm rate 7.14 a second: 17 at a street rate of 0.42, 20 at 0.356 | a zone fills in 14.0 s against 13.0 s to cross it: 1.07 laps (1.05 today); a block 1.42 (1.44); a strip 1.05 (1.05). Unmoved: 0.87 laps, one walk across fills the meter and three checks of `tests/test_generator.gd` fail (`t7`). At 18 a strip is filled by one walk. The calm rate goes from 8.82 to 7.14 a second, the zone's 1.21 and a little more |
| The bar's fall while walking (`Tuning.EXCITEMENT_DECAY_WALKING` 6.0 a second) | to the period | 5.4, **in T3 with the reaches of 4.4 and never alone** | a period of quiet street gives back 18.4 points (18.5 today); unmoved, 21.8. The bar's net fall on a quiet street is 3.2 a second where it is 3.8: a full bar empties in 31 s where it takes 26. **Alone, the fall makes the protest a wall**: the protest's cost through its middle goes from 46.4 to 49.9 against the line at 48; a pass by the man who shouts costs 19% more and one by the street musician 21%. With 4.4's scaled rows the protest is 47.2 and no row changes its role. A row that is kept costs 0.6 points more for each second inside it: the dog walker 42.7 to 44.1. At 5.1 a period gives back 16.6, less than today |
| The crowd's people (`Tuning.CROWD_PEDESTRIANS_PER_ACT` 200, 150, 42, 70) | 0.85 | 170, 128, 36, 60 | the same people on each px of street: the box round her holds 0.85 of the street. Unmoved, the sidewalks are 1.18 times as full and the quiet street's floor rises |
| The beat of the man who shouts and of the chatting mother (8 tiles each way, on their catalogue rows) | 5/4 | 10 tiles | from a sidewalk tile a beat of 8 passes a junction or a side route 100% of the time on a block of 8 and 84% on 10; a beat of 10 passes one 100% again (`t5`, 163,280 beats). One way takes 10.7 s where it takes 8.5 |
| The routes of what walks or drives a round: the dog walker 30 tiles, the police patrol 40, the unmarked van 50, the army column 50, a route with no length written 24 (`RouteSpec.DEFAULT_TILES`) | 6/5 | 36, 48, 60, 60, 28 | each covers the periods it covers today: 2.18, 2.91, 3.64, 3.64, 1.70 (today 2.14, 2.86, 3.57, 3.57, 1.71; kept, they cover 1.82, 2.42, 3.03, 3.03, 1.45) |
| The patrol car's reach from her door on the night of the raid (`ResistanceHappenings.RAID_PATROL_REACH_TILES` 7) | by formula | to the middle of the junction at either end of her block, asked of the lattice: 9 tiles west and 8 east of the door's tile, which is the block's sixth | as today |
| How far a crossing is looked for by the hints (`NearestCrossing.SEARCH_TILES` 10) | 6/5 | 12 | a crossing is at most half a period off: 7 tiles today, 8.5 |
| The least walk from her door to a park (`CityGenerator.MIN_HOME_TO_PARK_TILES` 30) | 6/5 | 36 | 2.18 periods of walking (2.14 today); 12.5 s where it is 10.4. Measured: all 40 seeds make a city with it (`t5_court_4x4_rows3.out.txt`) |
| The plaza in a shops' block (`CityGenerator.SQUARE_SIZE_TILES` 4) | kept | 4 | half a block of 10 is five rows, no even cut. At 4 the block keeps a row of buildings six rows deep along its whole side, two floors, and a piece of four rows beside the plaza; at 6 the row along the whole side is four rows deep and one floor. Measured at 4 (320 plazas, `t5`) |
| The apartment court (`CityGenerator.APARTMENT_COURT_TILES` 10) | to the mass | 12 | crossed in 5.9 s against 7.0 s to fill, where its comment holds 4.9 against 5.7; six and eight rows of building north and south of it. Measured (39 courts of 12 by 12, `t5`). Kept at 10 it is crossed in 4.9 s against 7.0 |
| The lights' cycle (by `Tuning.signal_cycle_seconds()`) | follows | 19.5 s from 17.1 | her longest wait to cross the main road 12.5 s from 10.1: 2.2 periods of walking from 2.1. At a wave of two blocks the cycle is 13.0 s and the main road's green 31% of it, from 47%. Measured at both at the flip |
| A noise that carries across the street (14 catalogue rows) | 6/5 on the radii, about 0.87 on the peak, 6/5 on the telegraph where it is a walk out of the field | 4.4 | 4.4; waits on the player's answer |

**In "What the bar's fall is held against", replace the numbers** (`t3_noise_at_10.out.txt`
sections 1, 4 and 5):

- **The far lane**: the food cart's loud reach is 29.9 px today and 30.9 at a fall of 5.4; it
  crosses 32 at a fall of 4.7.
- **The way across**: the dog walker's is 97.5 px today and 98.2 at 5.4.
- **The hints**: unchanged; the poster crews' peak is 5.0, and no peak lies between the two falls.
- **Running past**: a row crosses where its mean emission on the line passes 29.6 a second at a
  fall of 6.0, and 28.3 at 5.4. The loose dog's is 28.8. **T3 takes its peak from 39 to 38**, the
  most at which its mean stays under the line (38.3).
- **The cyclist's pass**: pinned at 16.0 points. At 5.4 it is 17.2. **T3 takes his peak from 18 to
  about 17.2**, which gives 16.0 again.

**Replace the paragraph "So 5.1 has 0.1 points of room" with:**

So 5.4 has 0.4 points of room over the poster crews and 1.1 px under the food cart's lane. **A
measured value of 5.0 or less re-sets those two rows in the same pull request or is not taken.**

### 4.3 What is kept, and what ties it

**Replace the rows "The courts" and "The raid's vans" with:**

| Number | Tied to |
|---|---|
| A court inside a block (`CityGenerator.COURTYARD_SIZE_TILES` 4, both ways) | two bays of a front; the 16 tiles under which the escape's planner counts no place to rest (`FinalePlanner._SMALLEST_CALM_AREA`) |
| The raid's vans, three tiles from her door (`RAID_VAN_OFFSET_TILES`) | a van's length beside a doorstep one bay wide; at a block of 10 both stand inside her block's length (3.4); read again in I against the footprint |

### 4.4 How far noise carries

**Replace the decision's paragraph with:**

**The player's word answers whether noise scales: it does** (inbox #2361 in sunny-dolphin).
**Decided: a noise that already carries across the street carries 6/5 as far, at a pass's cost
kept; a noise that stops short of the far sidewalk keeps stopping short. That narrows their word
for 28 of the 42 rows that make noise: the 20 that stop short, and 8 that carry across and are
kept for a reason of their own (the "Kept" bullet below). So it is asked
(`noise-on-longer-blocks`, section 7), and the pull request that changes noise (T3) is not built
before the answer.**

**Replace these bullets, each named by its opening words** (`t3_noise_at_10.out.txt`; the probe at
the plan's own values gives the plan's printed figures, `t3_noise_at_12_check.out.txt`):

- **Why the two halves pull apart.** The blocks grow by a quarter and the street she crosses does
  not. (The rest of the bullet stands.)
- **The game holds the same line on load.** (Stands to its last sentence, which becomes:) The dog
  walker at 6/5 has a loud reach of 117 px and is refused.
- **Of the catalogue's 63 rows 42 make noise.** 22 of them reach the middle of the far sidewalk
  today and 20 stop short; at 6/5, 8 of those 20 would reach it (the cat's dash, the
  schoolchildren, the street chase, the two poster crews, the guard at a door and two who give
  chase).
- **Scaled**: the same 14 rows. Outer radius, a leaf blower's core reach and inner radius x6/5;
  the inner radius is kept where the core ends the day, as signed.
- **The peak comes down so that a pass costs what it costs today**: about x0.87, set row by row
  from "The pass" at 20 px in `docs/COSTS.md` (0.85 to 0.90 over the 14). **The protest is set
  first**: at 0.88, where its pass costs today's, its cost through its middle is 48.2 and over the
  wall line; at 0.87 it is 47.2, 0.8 under the line where it is 1.6 under today, and its pass
  costs 15.2 where it costs 15.7. No row changes its role (section 6).
- **The telegraph follows where it is a walk out of the field.** At 6/5 eleven of the 14 owe more
  than they warn for (what each warns for today in brackets): the street musician 1.89 s (1.7),
  the leaf blower 1.89 (1.8), the ice cream truck 2.50 (2.2), the curfew's announcement 2.15
  (2.0), the police patrol 2.16 (1.97), the unmarked van 4.41 (4.4), the night raid 3.39 (3.0),
  the protest 3.00 (2.6), the army column 5.15 (4.43), the truck backing in 3.57 (3.0) and the
  firefight 7.93 (6.5). The man who shouts owes 2.29 and warns for 2.6, and the loudspeaker 2.15
  and 3.0: theirs stand. The fire truck is warned of before it exists and owes a flat second,
  which stands.
- **Measured effect** (arithmetic on a standing disc, a pulsing row at its mean; the cost table is
  the measurement): the man who shouts covers 95% of a period (94% today, 80% with his radius
  kept), the street musician 86% (85%, 72%). A pass at 20 px costs 14.2 points past the man who
  shouts (14.5 today) and 11.8 past the musician (12.1). With the radii kept and the fall alone
  moved they cost 17.2 and 14.6.
- **What it costs: the far sidewalk gets dearer.** Past the man who shouts it costs 4.8 points
  where it costs 1.2 (3.4 with his radius kept, since the slower fall is most of it); past the
  musician 2.0 where the bar falls by 1.5 today. The curfew's announcement, a wall that does not
  pulse, rises most: 47 where it is 33. T3 prints this column for every scaled row beside today's.
- **Placement** (stands, with:) A beat of 10 tiles (320 px one way) is longer than the scaled loud
  reach of the man who shouts (218 px), as today's 256 is than his 183.
- **A street running up** (stands, with:) the truck backing in has a reach of 175 px today and 210
  scaled, against the 176 px from its field's place to the far sidewalk's middle, so scaled it
  still carries across.
- **A parked vehicle's field** keeps its point, the vehicle's own middle, which 3.4 moves 16 px
  toward the house on both kinds of street; its radii are this section's.

### 4.5 Where each is measured

**Replace the bullets B2 and G with:**

- **B2** (the generator on a fixture of 10): the cuts with the rows beside a court from its
  block, the plaza at 4, the apartment court at 12, the walk to a park at 36, over the generator's
  seeds; `t5` ran them on main's streets of six.
- **G, the flip**: the calm multiplier and the beats, since its own tests need them; the lights at
  a wave of two and three; what a day places (`tests/probes/placement_cells.gd`,
  `placement_rows.gd`), as signed. G sets the multiplier to 17, the calm rate of 7.14 a second at
  the unmoved street rate.

## Section 5, the order of pull requests

**Replace these rows:**

| | Mechanism | Files it changes | Waits on | She sees after it |
|---|---|---|---|---|
| **0** | the sheet of section 10; it is made, and the player's decision came from it | its evidence folder | nothing | nothing in play |
| **B2** | **every lot holds a floor and a roof**: the cuts of 3.3 over the one number, the rows beside a court from its block, the least rows asked of the lot by the cut, the join and the validation, the front yard's own kind, and the apartment court and the park's distance of 4.2 answered from the lattice the generator is handed. `MIN_BUILDING_ROWS` stays 2 until G: at 2 and a block of 8 every seed's city is what it is today (the fingerprints of `tests/probes/no_one_tile_buildings.gd`); tested at 4 on the fixture of 10 | `src/city/city_generator.gd`, `city_map.gd`, `block_layout.gd`; `tests/test_generator.gd`, `test_home_block.gd`, `test_blocks.gd` | B | nothing |
| **G** | **the flip**, as signed, and the lattice's numbers change once: the road three tiles on a street up, the block 10, the least rows 4; with them the calm multiplier 17 and the beats of 10, which the suites ask for; saves and recipes once | as signed, and `src/autoload/tuning.gd`, `game_save.gd` (format 4), `src/city/city_generator.gd` (the one number), `src/events/data/event_catalogue.gd` (two beats), `src/events/simulation/event_director.gd` (the lesson walker's distance), the recipes by a script, `docs/CITY.md`, `docs/COSTS.md` | F, B2 | wide roads up the screen, longer blocks, a larger map; for this pull request today's fronts on larger lots and small cars on wide roads |
| **I, J, K** | as signed, with the rule of 3.4 in I: every parked vehicle's footprint in the middle of its sidewalk, the four rows' pin to the curb taken off and the seal's pin read again, the repair van's site behind it on both kinds of street as a solid piece of its body, the one tile at a junction withheld from it, the checks "in the middle" and "a corner stays open" in the suite | as signed | as signed | as signed, and no van at a curb |

**In the row "M1 to M4", M3 reads:** "M3 roofs, a roof of one row among them for the houses north
and south of a court, towers and their outlines"; its sheet shows the tower at 113 px, and a roof
of two rows both bare and with a chimney and a skylight (3.5).

**Replace these bullets under the table:**

- **What stays small in between**: the fronts from G to N (floors of 32 px on blocks of 10), and
  the vehicles from G to H. Each pull request says so.
- **The camera is asked for one rule, measured to the thumbs** (3.9), and is handed these facts:
  a screen shows 1.18 by 0.70 periods at a block of 10; its lead is the number that
  `Tuning.OUT_OF_SIGHT` and nine readers rest on (`p10`); a street running across stays 192 px and
  one running up becomes 224. The flip does not wait for it.
- **The controls follow this entry, and the camera is judged after them**: the rings' new place
  (the entry bouncy-penguin) after the city's scale; the camera in the game (the second item of
  the entry leafy-moose) judged with the rings there; then the check on the lower sidewalk (the
  entry quiet-beaver). The camera's design, that entry's first item, waits on nothing here. Today
  the entry leafy-moose waits only on the streets, so its second item gains this wait (3.9).

## Section 6, checks that hold

**Replace the first check with, and add the second after it:**

- no building lot is under four rows deep, or under three beside a court inside a block, and a
  front yard is no building (the generator's suite, over its seeds);
- over the generator's seeds on the fixture a city has a court inside a block, and the escape's
  planner counts every one it has: a rule that can only be kept by making no court, or none that
  is a place, is caught;

**Replace the check that begins "a parked vehicle that blocks leaves no gap of 28 px" with:**

- a vehicle parked on a sidewalk has the middle of its footprint on its sidewalk's middle line, on
  both kinds of street, whatever its picture's size, and leaves the same gap, under 28 px, on both
  sides (`tests/test_sidewalk_is_shut.gd`, the check "in the middle" of 3.4);
- no parked vehicle, its work site counted in, leaves under 28 px of a junction's corner of 64
  (the same suite, the check "a corner stays open"). If I finds that a vehicle other than the
  repair van fails it, that is the signed plan's own fork (its 4.2), and it goes to the player
  with the numbers;

**Replace the numbers in three checks:**

- in the check that no row changes its role: at the start values the dog walker and the leaf
  blower stand at 44.1 and 54.3, and the line stays 48;
- in the check on the telegraph and the events' stream: the widest forward reach is the fire
  truck's, 658 px;
- the check on the far lane, the way across and the peaks stands as written (4.2).

**Add at the end:**

- on the lower sidewalk of a street running across, her sidewalk is above the thumbs' tips while
  she walks along it: not this plan's check; the entry quiet-beaver writes it, with the bounds of
  3.9 and one number of its own, the thumb's reach over its ring.

## Section 7, for the player

**Replace the opening paragraph with:**

One question. It blocks one pull request, since its pick builds less than their word. It was
searched in the playtests and the records before it was written (noise, reach, the other side of
the street), and its Context carries the closest of the player's words found.

**`sidewalk-two-or-three-tiles` leaves the section. In its place:**

**Answered: `sidewalk-two-or-three-tiles`.** Two tiles on both kinds of street, with the block 10
tiles long and every parked vehicle in the middle of its sidewalk
(inbox #2369 in spotted-lark). Sections 2, 3.3, 3.4 and 4 carry it.

**Replace `noise-on-longer-blocks` with:**

### noise-on-longer-blocks

- **Question:** does every noise carry further on the longer blocks, or only those that already
  carry across the street? (blocks the step that changes noise; nothing else waits)
- **Context:**
  - **Your words:** "well timings and noise etc need to be scaled, too"
    (inbox #2361 in sunny-dolphin). And earlier: "all obstacles should be routable around by eg
    crossing to the other side of the street" (PLAYTEST-69).
  - **They pull apart** because the blocks grow by a quarter and the street she crosses does not:
    its width comes from the vehicles. A noise that carries a fifth further reaches the other
    sidewalk more often.
  - **Today** 42 things in the game make noise. 22 are heard in the middle of the other sidewalk
    (the man who shouts on his beat, the street musician, the man with the leaf blower, the
    loudspeakers on their masts, the fire truck). 20 are not (the man walking his dog on her
    sidewalk, the schoolchildren who run down it, the crew pasting posters, the cyclist).
  - **Option 1, what carries across the street today carries a fifth further; everything else
    keeps its reach.** That is what stops short of the other sidewalk, and also what runs at her
    or chases her, the pigeons and the last day's explosion. The man who shouts fills as much of a
    block as today, and walking past him costs about what it does today (14.2 points of the bar's
    100, where it is 14.5). The man walking his dog is still passed for free from the other
    sidewalk. Passing the man who shouts from there costs about 5 points where it costs 1. What
    keeps its reach costs a little more to pass, about 1.5 points for the man walking his dog,
    because the bar falls more slowly on the longer blocks.
  - **Option 2, every noise carries a fifth further.** For 8 more things, the schoolchildren and
    the crew pasting posters among them, the other sidewalk is no longer out of earshot. The man
    walking his dog stays just short of it, but the game's own check that the other sidewalk is
    out of a slow walker's reach has to go for him.
  - **Option 3, no noise carries further.** Only the quiet between two noises grows. A block has
    more silent sidewalk than today, and each pass costs about 2 to 5 points more, because the bar
    falls more slowly on the longer blocks: the man who shouts 17.2 where he costs 14.5, a police
    car on patrol 8.1 where it costs 5.7, the unmarked van 8.6 where it costs 5.4. The protest,
    where a resistance task sends her, is made a little quieter so that it stays on her routes.
  - **Changing it later** costs one table of numbers and its measurement; no city and no save
    changes.
  - **My pick:** option 1. It scales noise as you asked wherever crossing the street is not what
    saves her.
  - **You:** 
  - **Me:** 

**Replace the list "Told with the first sheet, not asked" with this one list:**

**Told, not asked.** One list, in the words the player is told it in. Each item is built on the
pick and is theirs to overturn on sight. It begins with what the picture of four blocks shows and
the game does not, since they judged the block by that picture (`8-four-blocks.png` of the first
sheet's folder, put together by hand).

*What your picture of four blocks shows and the game will not:*

1. **The court.** The picture shows a pocket six tiles wide and two deep, open to the street. In
   the game a court stays what it is today: four tiles by four, closed in by one building on all
   four sides, in one color, with one archway a tile wide into it. The parts of that building
   north and south of the court have one floor and a roof one row deep.
2. **The low roofs.** The picture puts a chimney or a skylight on every roof. In the game a roof
   one or two rows deep stays bare, as today: nearly four roofs in ten of the homes and shops, and
   the roof of her own house. The sheet of the roofs' parts shows a low roof both ways, bare and
   with a chimney and a skylight, and you pick.
3. **Shops and homes.** The picture has a bread shop beside an alley and a fruit shop beside a
   court, in blocks with homes. In the game shops stand in blocks of their own, with a small
   square of four tiles by four at one corner and no alley; alleys and courts are in blocks of
   homes. That is as today.
4. **Parked vehicles.** The picture has six on four blocks. The game has about one on every two
   blocks.
5. **Street trees.** The picture has three on four blocks. The game has about one on every four
   blocks, as rare as today.
6. **The ice cream truck.** Somebody stands at its window in the picture. In the game nobody
   does.

*What the game has as the picture shows it:* her house (three floors, five windows wide, the door
in the middle, a walled front yard on each side of it), the alley between two houses, the water
tower on a house of two floors, every parked vehicle in the middle of its sidewalk, and two houses
in six with one floor.

*What follows from blocks of 10 tiles and from the middle:*

7. **Every parked vehicle stands in the middle of its sidewalk**, measured by the ground it
   stands on and not by its picture, on every street, and each one blocks its sidewalk: 15 to
   17 px are left on each side on a street running across and 5 to 9 on one running up, and she
   needs 28. Its noise comes from the middle too.
8. **The repair van's open hole**, with its frame and cones, stands behind the van and not beside
   it, and she cannot walk over it. The repair van is never placed on the first tile after a
   junction with its back to it, since van and hole together would shut the corner and with it
   the sidewalk of the crossing street.
9. **The truck that backs into a building** is not moved by the middle rule. Its own question
   stands (`backing-truck-across`).
10. **An alley that runs across a block lies in the block's middle**, always; today it lies
    nearer one street or the other, by the roll.
11. **About three houses in ten have one floor** (29% of the lots; a fifth at blocks of 12):
    those on both sides of an alley that runs across, north and south of a court, and beside the
    shops' small square.
12. **The water tower**, one section shorter as you asked (113 px tall), fits only on houses of
    two floors that fill their block's depth: half of the roofs that carry anything, where blocks
    of 12 gave it nine in ten. A house of three floors on a block of 10 has no roof deep enough.
13. **The city is 194 by 182 tiles**, about a fifth wider and a seventh taller than today's. The
    walks, the day's clock, the two meters' rates, the crowd and the lights move with it, each
    measured when its step is built.
14. **Your thumbs on the lower sidewalk.** With the controls where they are and the camera as it
    is, your thumbs cover about 8 of her sidewalk's 64 px when she walks along its middle and up
    to about 26 when she walks by the curb. It is the strip against the houses, in the two outer
    stretches of the screen, never near her, and it is so today; the bigger city does not change
    it. Moving the controls 80 px lower on the screen of 720, which is the open offer of the
    entry bouncy-penguin (the controls lower on the screen), ends it wherever she walks on her
    sidewalk. The new camera is judged after that. Moving the camera toward the middle of the
    street, which you asked for, puts her sidewalk under your thumbs on the lower sidewalk and is
    done there only as far as the lower controls leave room.

*What stands from the first pictures:*

15. A building casts the one tile of shadow you asked for; the towers cast their own outlines
    (shadows by height are shown on the sheet of the roofs' parts).
16. A door's opening is 54 px tall with its leaf at 48; a walker of the crowd reads smaller at it
    than the parents, as beside them today.
17. A street tree is a newly planted one (a tree of 5 m is shown on the sheet of the street's
    furniture).
18. The two pieces beside her door are walled front yards, which reads "no building shall be only
    one tile high" as kept, since a yard is no building.

**And one question only they can answer**, `noise-on-longer-blocks`, above.

**For the session, not part of this plan:** the player asked on 2026-09-05 "inner court yards
should have two entrances" (PLAYTEST-24 1). A court has one archway, and no entry, record or line
of the code answers those words. It is a rule about routes, it makes a court a way through, and B2
rewrites the very cut; it is not put into this plan and needs an entry of its own, after B2.

## Section 8, the probes of this plan

**Add these rows:**

| Probe | What it measured | Output |
|---|---|---|
| `probes-amendment/t1_city_at_10.gd` | at a block of 10, over 40 seeds: cities made and how far the search goes, lots under four rows by the block's purpose, her block's lots, courts and plazas by size, where an alley across is cut, her door to the nearest calm ground, beats of 8, 10 and 12, shade at one tile, street trees, lots by depth and width | `t0_block10_plan_rule_as_signed.out.txt` (the row rule as signed), `t1_block10_court_from_the_lot.out.txt` (a court two rows deep), `t1_block10_start_values.out.txt` (the same with the apartment court at 12 and the park at 36 tiles) |
| `probes-amendment/t1_rows_rule_at_10.patch` | the first draft's cut, a court two rows deep, as a patch to the generator; kept as the record of what was tried | read by the two runs beside it |
| the generator's, the home block's and the blocks' suites on that tree | which sentences of today's tests the block of 10 and that cut change | `t4_suites_block10.out.txt` |
| `probes-amendment/t2_numbers_at_10.py` | the factors; the calm zone's and the day's relations at each set of rates; the lights; the lengths written in tiles; the crowd's box and the cars a lane holds; every footprint in the middle of a sidewalk of 64 px; the tower against the roofs of a block of 10 and of 12; the screen, the rings and the two sidewalks | `t2_numbers_at_10.out.txt` |
| `probes-amendment/t3_noise_at_10.py` | the plan's three noise probes in one, at any radius factor, peak factor, fall and period | `t3_noise_at_10.out.txt` (6/5, 0.87, 5.4, 528 px), `t3_noise_at_12_check.out.txt` (the plan's own values, which give its printed figures) |
| `probes-amendment/t5_court_shapes.gd` | `t1_city_at_10.gd` with what a court inside a block is to the game: the calm areas a city has, how many the escape's planner counts, the parks each of its two ways out passes, and how far from a chalk mark in a court's archway the robber can stand | `t5_court_4x4_rows3.out.txt` (the court of this plan), `t5_court_4x2_rows4.out.txt` and `t5_court_6x2_rows4.out.txt` (courts two rows deep), `t5_today_block8.out.txt` (main's generator at a block of 8) |
| `probes-amendment/t5_court_shapes.patch` | the row rule with the court's rows from its block and the least rows asked of the lot, as a patch to the generator | read by the runs beside it |
| `probes-amendment/t6_court_and_thumbs.py` | arithmetic: a court by its shape; the lower sidewalk against the rings and the thumbs; the repair van's site at a junction's corner; the start values of section 4 worked out a second time | `t6_court_and_thumbs.out.txt` |
| `t2_numbers_at_10.py` over the lots of the city with square courts | the tower against its roofs | `t2_numbers_with_square_courts.out.txt` |
| the three suites with the square court | which sentences of today's tests change | `t7_suites_court_4x4.out.txt` |

**Add after the table:** Where a section of this plan now gives a number for a block of 10, the
probes of `probes-amendment/` are its source; the other folders' outputs for a block of 12 stand
as the record of what was measured there.

## Section 9, not measured

**Replace the first two bullets with:**

- **Streets of seven tiles**: every Godot probe ran on main's streets of six, at a block of 10 as
  at 12; the lattice of seven and six exists as a fixture only after A. On it the apartment mass
  is 27 tiles wide and 26 deep where the probes had 26 by 26.
- **The row rule at 2 on today's block**: that it leaves every city as it is, with the rows
  beside a court from its block, has not been run; the fingerprints are B2's check. The plaza at 6
  was not run at a block of 10.
- **A roof of one row at K, and a court between two houses of three rows**: nothing has looked at
  either. M3's sheet is where the roof is seen.

**Replace the last bullet's opening with, and add after it:**

- **The walked days** are five finished days on two seeds at a block of 8 and of 12; none is
  walked at a block of 10. (The rest stands.)
- **The middle rule in the game**: the free room of 3.4 is arithmetic on the signed footprints.
  The riot van's and the moving van's are measured at their installs, as signed. The repair van's
  site is taken as 32 px along its sidewalk; I measures it at its install, and what every parked
  vehicle leaves of a junction's corner. How many repair vans stand with their back to a junction
  was not counted: 26 in 84 days stand beside one.
- **The camera's numbers** of 3.9 are arithmetic on the controls' and the camera's settings; no
  frame was taken. A thumb's reach of 12 px over its ring is an estimate from a picture, not a
  look on a phone.
- **Shade by height** at a block of 10.

## Section 10, the first step

**Replace the opening paragraph with:**

**The sheet is made, and the player decided from it**: sidewalks of two tiles, blocks of 10, the
vehicle in the middle (inbox #2369 in spotted-lark), and the tower one section shorter
(inbox #2368 in spotted-lark). What follows is the record of what it was asked to show. The
pictures made for the decision since (both vans in the middle, the shorter tower, the lower
sidewalk with the thumbs drawn in, four blocks of 10) are in the sheet's folder; nothing waits on
them.

**Replace the last paragraph's two closing sentences with:** A to F, B2 and L do not wait for it.
The flip waits on no answer of the player's; M1 starts from the sheet as it is.

## Section 11, what this replaces in the signed plan

**Replace these rows:**

| The signed plan | Here |
|---|---|
| Section 1, "The map is 172 by 160 tiles" | 194 by 182 tiles: 11 blocks of 10 with streets of 7 across the map and of 6 down it. A junction box stays 7 by 6 |
| Section 2's row "The sidewalk a van blocks whole: Sidewalk 64 everywhere" | stands, and is the player's decision (inbox #2369 in spotted-lark) |
| Section 3.1, "`BLOCK_SIZE` 8" and "the period per axis (15 tiles across the map, 14 down it)" | 10 from G on; 17 and 16 |
| Section 3.3, "The lights' cycle is built along the main road (a block and a street running across, 448 px) and does not move" | the stretch is 512 px, so the cycle follows to 19.5 s from 17.1; G measures it at a wave of two blocks and of three (4.2) |
| Section 3.5, "4.7 for a block and its street on a street running across (6.8 today), 6.3 on one running up" | a period is longer, so by the same arithmetic a lane holds 5.3 and 7.2 real-size cars; "the car count is not changed" stands, and H measures |
| Section 1, "at the curb where that leaves under 28 to the house, otherwise in the middle of the sidewalk" | in the middle of the sidewalk, always, by the footprint (3.4) |
| Section 3.1, third rule, `Tuning.EVENT_DRAW_AHEAD` "keeps today's value" | it follows the lattice, one period, the longer of the two: 544 px from G (4.2) |
| Section 4.2, "carries its field 16 px with it, and 9 px on one running up (its middle 25.1 from the curb, 16 today)" | 16 px on both kinds of street: its middle is 32 px from the road's line (3.4) |
| Section 5.1, rule 1, "if that leaves under 28 to the house, otherwise in the middle" | a vehicle parked on a sidewalk stands with the middle of its footprint on the sidewalk's middle line (3.4). Rules 2 and 3 stand |
| Section 5.2, the column "After, street up" of the rows "Delivery van and truck", "Ice cream truck", "Riot van" and "Moving van" | centered: 6.9 / 6.9, 7.3 / 7.3, and by their measure for the two measured at their install |
| Section 5.2, the row "Repair van with its hole", and the paragraph under the table, "beside the van on a street running across and behind it on one running up ... the van stands at the curb" | the van centered on both, 15.9 / 15.9 and 6.9 / 6.9, its work site behind it on both, centered too; the site is a solid piece of the body, and the row is offered no tile where the two shut a junction's corner (3.4) |
| Section 4.2, "A parked vehicle on the tile beside a junction stands where it is placed ... every row is offered and chooses the tiles it does today" | stands for every row but the repair van, which is not offered the tile beside a junction at its back (3.4) |
| Section 9, "No building one tile high" | no lot under four rows deep from G on, three beside a court inside a block (3.3, section 6) |
| Section 5.2, the rows "Riot van" and "Moving van" on a street running across, "by its measure (5.3)" | centered (3.4) |
| Section 5.3, "A footprint up to 36 deep as seen on a street running across ... is centered there; a wider one stands at the curb" | every footprint is centered; the installs measure the two footprints and the suite prints what each leaves |
| Section 5.4, the suite | two checks added: "in the middle" (3.4), the footprint's middle on the sidewalk's middle line, equal gaps, the same for a picture of any size; and "a corner stays open" (section 6) |
| Section 8, row G | stands, and carries the block of 10, the least rows of 4, the calm multiplier and the beats (section 5) |
| Section 8, row I, "the curb-or-middle rule" | the middle rule of 3.4; "#2316 needs its render with the hole behind" stands, and that render serves both kinds of street |
| Section 10, "Nothing." | one rule, measured to the thumbs, and three facts (3.9, section 5) |
| Section 11, the told list, "a van that stands in the middle of its sidewalk makes its noise from there (I)" | stands, and holds for every parked vehicle on both kinds of street |

## Section 12, still disagreed

**Add:** Nothing is left disagreed in the amendment for a block of 10 either. Its round settled:

- the court inside a block: it stays 4 by 4, and the houses north and south of it are three rows
  deep (3.3). The first draft had a court two rows deep; the escape's planner would have dropped
  it;
- the repair van's site: a solid piece of its body, and no van on the tile where the two shut a
  junction's corner (3.4). The first draft left the corner to be measured in I;
- the rule for the lower sidewalk: measured to the thumbs, with the lower controls before the new
  camera is judged (3.9). The first draft measured to the rings and called the lower controls not
  needed;
- the start values of section 4, each worked out a second time by the other side (4.2);
- one told list, which begins with what the picture of four blocks shows that the game does not
  (section 7).

## The round, not part of the plan's text

**What the Opus side's answer asked for, and what became of each.**

| The answer's text | Taken |
|---|---|
| A, the court of 4 by 4 with three rows beside it: sections 1, 2, 3.3, 4.3, 4.5, 5, 6, 8, 9, 11 | as it stands. Checked: `FinalePlanner._SMALLEST_CALM_AREA` is 16 tiles and `calm_areas()` drops what is under it; `t5` counts 0 of 66 and 0 of 67 courts two rows deep and 67 of 67 square ones; the player's words in PLAYTEST-07 and inbox #1957 read as the answer quotes them. Added: that the court's two cuts are the only ones on an odd row and cut through no floor; the court's own figures as a bullet of 3.3 |
| C, the repair van's site solid, and no tile where van and site shut a corner | as it stands. Checked: `BodySpec.declared_pieces()` exists; 28.6 and 60.7 px into a corner of 64 follow from the signed footprint. Added: why the van is not turned instead (its heading is the lane's, `PlanBuilder.parked_heading()`), a name for the check ("a corner stays open"), and the row of the signed plan's 4.2 that this narrows |
| E, the rule measured to the thumbs; the lower controls first; the entry quiet-beaver's sentence | the rule and the entry's sentence as they stand. Checked: the first sheet's picture draws the thumb 12 px over its ring and 100 wide (`sheet.py`), and the entry's README on main says what the answer quotes. Changed: 3.9 is written again round the rule; "toward the middle" is given its room with the lower rings (31.5 px, not the first draft's 43.5, which was measured to the rings); the order is written into section 5 as a wait of the camera's second item |
| B, what the picture of four blocks shows that the city does not; the roof of two rows on M3's sheet | as it stands, read against the picture on main; it is the top of the told list |
| D, the patrol car's reach as 9 tiles west and 8 east | as it stands |
| F, the told list | one list, in plain words said to the player, with the picture's differences first; the answer's three replaced items and its eight plain sentences are in it |
| The share of one-floor houses 29%, 499 alleys, 340 failing checks in five groups, 28 lots one column wide, shade 45.0%, the tower's share the same with square courts | as they stand, from `t5`, `t7` and `t2_numbers_with_square_courts.out.txt` |

**Signed.**

- The Fable side: signed, 2026-12-15, with the three texts of the Opus side's answer in it.
- The Opus side: signed in its answer on the condition that those three texts are in, which they
  are; the additions to them listed above change none of them.

**Still disagreed:** nothing.
