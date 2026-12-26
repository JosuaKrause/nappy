# The Opus side's answer to the amendment for a block of 10 and a vehicle in the middle

Answers `amendment.md`. Checked against main at 24f266317 and the draft's base, 7276d3441. New probes: `t5`, `t6` and `t7` in
`probes/`, with `probes/README-opus.md`. "Agreed" means the draft's text goes in as it stands.

**Signed with the replacement texts below in it, and not without the first three of them:**

1. **A court inside a block stays the square of 4 by 4 it is today**, between houses three rows deep, not a yard of 4 by 2 (A).
2. **The repair van's site is a solid piece of its body and never shuts a junction's corner** (C).
3. **The rule for the lower sidewalk is measured to the thumbs and not to the rings**, and today's camera does not keep it (E).

The rest is smaller: the one-floor share, the list of what the picture shows that the city does not (B), and the told list (F).

## What was checked and is agreed

| The draft's section | Answer |
|---|---|
| Opening lines; section 1; section 2 | Agreed, with the bullet on rows in A |
| 3.2 shadow | Agreed (with square courts: 15.7% of the sidewalk, 0.1% of the road, 45.0% of the alleys' ground) |
| 3.3 rows | The finding is right: as signed the rule makes courts disappear. The cure is another one: A |
| 3.4 the middle | Agreed, but for the repair van: C |
| 3.5 the tower | Agreed. Run again with square courts the share is the same, 49.6% of the roofs that carry anything (`t2_numbers_with_square_courts.out.txt`). One addition in B |
| 3.7 trees | Agreed |
| 3.9 the lower sidewalk | Its arithmetic on the rings is right; the rule has to be on the thumbs: E |
| 4 the start values | Agreed: D |
| 5, 6, 8, 9, 10, 11 | Agreed, with the rows that follow from A, C and E, given there |
| 7 the noise question | Agreed word for word. Its eight things, its 14.2, 17.2, 8.1 and 8.6 points and its "fifth" are `t3`'s |

**The alley across in the middle of its block: agreed.** Four, two and four are the whole block, so there is one place. It costs
no way through: about 12.5 alleys across a city, as today (499 in 40 cities with square courts, 499 today), each still from
street to street at mid-block. What goes is that today it lies two or four rows down by the roll.

**The share of one-floor houses: agreed.** With square courts it is 29% of the lots (1,788 of 6,226) where the draft has 27%.
Today 35% of the lots are under six rows deep. In the picture the player judged, two of the six houses have one floor.

## A. The court (the draft's point 1; sections 1, 2, 3.3, 4.3, 4.5, 5, 6, 8, 9, 11)

### Why the yard of 4 by 2 is not the smallest change

It is the smallest change to the rule and the largest to the game. A court inside a block is calm ground she has to find, and
three things read its size. `t5`, 40 cities each, at a block of 10 with the draft's other start values; `t6`, section 1.

| A court inside a block | today, 4x4 | the draft, 4x2 | 6x2 | **4x4, three rows kept** |
|---|---|---|---|---|
| Seeds that make a city themselves | 38 | 39 | 40 | **40** |
| Cities with one; courts in all | 35; 69 | 35; 66 | 35; 67 | **35; 67** |
| Its ground | 16 tiles | 8 | 12 | **16** |
| Walks from corner to corner of it that fill the sleep meter | 3.7 | 6.1 | 3.8 | **4.6** (5.2 in the signed plan) |
| Its ground in the one-tile shade | 44% | 62% | 58% | **44%** |
| Courts the escape's planner counts as a place to rest | 69 of 69 | **0 of 66** | **0 of 67** | **67 of 67** |
| Ways out of the city, of 80, with fewer than the three parks they owe | 0 | **2** | **3, and one that cannot be walked** | **0** |
| From a chalk mark in its archway to the farthest tile, where the robber waits | 115 to 172 px | 101 to 226 | 160 to 195 | **115 to 233** |
| Lots under four rows deep, a city | | 0 | 0 | **4, all beside a court** |

- **The escape's planner drops it.** `FinalePlanner._SMALLEST_CALM_AREA` is 16 tiles, and its comment says why: "a calm area has to
  be big enough to have a route through it [...] A courtyard is 16 tiles and is the smallest thing in a generated city that counts;
  anything under that is a corner of one, not a place." The draft names no reader of a court's size, and this is one.
- **It brings back the circling.** A walk across a court of 4 by 2 is over in 1.2 s and the meter wants 7.0, so she turns round six
  times on a strip 36 px deep for her centre. The player's traced courtyard was this case: 20 s of circles (PLAYTEST-03).
- **It is an alley's width.** 64 px deep, and five of its eight tiles in shade: it reads as a short alley and not as a court.
- **A court open to a street is ruled out by the player**, not only by the design: of a place they took for a courtyard, "if so it
  needs to be surrounded by building on the block" (PLAYTEST-07, row 8 of its table).
- **Three rows keep the player's rule to the letter.** "there always needs to be one wall and one roof at the minimum -- this applies
  to courtyards etc too" (inbox #1957 in minty-gecko): a piece of three rows is one floor of two rows and one row of roof. That a roof
  has two rows is this plan's own rule and not theirs, and the game draws roofs of one row today, on its 891 lots of two rows.

**What it costs**: an exception to one line of the plan, on about four pieces a city, all beside a court. A roof of one row is one
more part of the roofs' kit, and it is three in a hundred of the homes' and shops' roofs. Nothing stands on it, as on one of two.

### Replacement text

**Section 1, the bullet "A building piece is at least four rows deep":**

- **A building piece is at least four rows deep**: one floor and two rows of roof. The houses north and south of a court inside a
  block are three: one floor and one row of roof. The generator cuts on even rows, four or more from a lot's north and south edges,
  and a court inside a block keeps today's square of four tiles in its middle (3.3).

**Section 2, the row "Heights", after "with two rows of roof left":** "(one on the pieces of three rows beside a court, 3.3)".

**Section 3.3, the decision's line:** "**Decided: four rows, with the generator's cuts made for it, and three beside a court inside a
block.**" Its bullet "Why four" gains: "Beside a court inside a block of 10 a piece has three rows and one row of roof, since four,
a court of four and four are 12; that is within the player's rule, which asks for one wall and one roof."

**Section 3.3, the bullet "The cuts", its second item, in place of the draft's:**

  - **a court inside one block keeps its size, 4 by 4 tiles, and leaves the same rows of building north and south of it**:
    `(BLOCK_SIZE - COURTYARD_SIZE_TILES) / 2`, at most `MIN_BUILDING_ROWS`. That is two on today's block, three on a block of 10 and
    four on one of 12. So the flip still changes one number, and at today's the court is where it is now. The apartment complex's
    court keeps four rows, on even rows;
  - **the least rows are the lot's own**, asked by every reader in the generator: the cut, the join of shallow pieces
    (`_without_one_row_pieces()`, `_join_one_row_piece()`) and `validation_problems()`. With the join left at four, an archway to the
    west or east leaves pieces of one and two rows that cannot be joined, and 14 of 40 seeds make a city; asked for the lot's own, 40 of 40.

**Section 3.3, the bullets "Why the court gives, and not the rule" and "What a court of 4 by 2 is", in place of both:**

- **Why the houses beside the court give, and not the court.** With the cuts as signed 5 of 40 seeds make a city themselves at a block
  of 10 (`t0_block10_plan_rule_as_signed.out.txt`), and every city found is one in which no block rolled a court: the rule would be
  kept by the courts going, with nothing saying so. A court two rows deep keeps the rule and loses the court: at 8 tiles (4 by 2) and
  at 12 (6 by 2) it is under the 16 the escape's planner counts as a place (`FinalePlanner._SMALLEST_CALM_AREA`), so none of a city's
  courts count and 2 and 3 of 80 ways out pass fewer than their three parks; she crosses the smaller in 1.2 s against 7.0 to fill the
  meter; and it is as wide as an alley. A court open to a street is no courtyard to the player (PLAYTEST-07). Three rows cost a roof of
  one row on the four pieces a city that stand beside courts (`t5_court_4x4_rows3.out.txt`, `t6_court_and_thumbs.out.txt`).

**Section 3.3, the bullet "Measured with them at a block of 10", in place of the draft's:**

- **Measured with them at a block of 10**, with the start values of 4.2 (`t5_court_4x4_rows3.out.txt`, 40 seeds): all 40 seeds make a
  city themselves (38 on main as it is); 6,226 lots, 163 of them three rows deep, every one beside a court inside a block, and none
  shallower; 1,567 are four rows deep, 58 five, 468 six and 3,850 ten. 35 of the 40 cities have a court inside a block, 67 in all,
  each 4 by 4, and the escape's planner counts every one. There are 39 apartment courts of 12 by 12 and 320 plazas of 4 by 4.

**Section 3.3, "An alley across a block":** 499 in place of 501. **"What four rows cost":** "29% of the lots (1,788 of 6,226) are under
six rows deep and stand one floor high whatever their height rolls". **"What the generator's suites say"**
(`t7_suites_court_4x4.out.txt`): "340 fail, in five groups": the draft's four (the dead end's wall, 120; the doorstep's pieces, 156; the
home block, 2; the calm zone's relation, 3) and "no building piece is one row deep" (59), which reads the constant and is told the
lot's own least. **"Widths":** 28 of 6,226 lots are one column wide.

**Section 3.3, the last bullet, "A floor's count never eats the roof":** "floors are capped at (depth - 2) / 2 and are at least one, so a
lot of three or four rows has one floor and one of six has two."

**Section 4.3, the row "The courts":**

| Number | Tied to |
|---|---|
| A court inside a block (`CityGenerator.COURTYARD_SIZE_TILES` 4, both ways) | two bays of a front; the 16 tiles under which the escape's planner counts no place to rest (`FinalePlanner._SMALLEST_CALM_AREA`) |

**Section 4.5, B2, and section 5, B2:** "the cuts with a court's depth from its block" becomes "the cuts with the rows beside a court
from its block". **Section 5, G** stands. **M3** gains "a roof of one row".

**Section 6, the first check, and the one the draft adds after it:**

- no building lot is under four rows deep, or under three beside a court inside a block, and a front yard is no building (the
  generator's suite, over its seeds);
- over the generator's seeds on the fixture a city has a court inside a block, and the escape's planner counts every one it has: a
  rule that can only be kept by making no court, or none that is a place, is caught;

**Section 8:** the rows of `t5`, `t6` and `t7` from `probes/README-opus.md` go beside the draft's; `t1_rows_rule_at_10.patch` stays as the
record of the court two rows deep. **Section 9:** "nothing has looked at a roof of one row at K, or at a court between two such houses".

**Section 11, the row "Section 9, No building one tile high":** "no lot under four rows deep from G on, three beside a court inside a
block (3.3, section 6)".

## B. What the picture of four blocks shows that this city does not (the draft's point 2)

`docs/evidence/sandy-penguin-the-corner-at-peoples-scale-2026-12-14/8-four-blocks.png`, put together by hand
(`blocks.py` beside it). The player judged the block from it, so each difference is told, with M1's sheet or before.

**The same**: her house (10 by 8 tiles, three floors, two rows of roof, five bays, the door in the middle), the two walled yards of 4 by 2,
the alley 64 px wide between two houses four tiles wide, the tower on a house of two floors and six rows of roof, every vehicle in the
middle, two houses of six with one floor.

| In the picture | In this city | Why |
|---|---|---|
| The court is a pocket 6 tiles wide and 2 deep, open to the street over its whole width | It is closed on all four sides, 4 by 4, and entered by one archway a tile wide | it is calm she has to find; PLAYTEST-07 |
| The houses round the court are three, each of its own color, two of them with two rows of roof | One building round all four sides, one color, one floor in front and behind, one row of roof there | a court's pieces are one building today; A |
| Every roof carries something, hers and the low houses' too | **A roof of one or two rows is bare: 37% of the roofs of homes and shops, and hers** | nothing stands on a roof's outermost cells (3.5) |
| A bread shop beside an alley, a fruit shop beside a court, houses and shops in one block | Shops stand in blocks of their own, with a small square of 4 by 4 at one corner and no alley; alleys and courts are in blocks of homes | as today (`ALLEY_CHANCE`, `COURTYARD_CHANCE`) |
| Six parked vehicles on four blocks | About one on every two blocks | `corner_shift.out.txt`: 4,796 over 84 days of 121 blocks |
| Three street trees on four blocks | About one on every four blocks | 28 a city (3.7) |
| Somebody stands at the ice cream truck's window | Nobody does | 3.4 |

**One addition, to section 3.5's last bullet and M3's row**: "M3's sheet also shows a roof of two rows with a chimney and a skylight on
it, as the picture of four blocks has them, beside a bare one. Bare is what the rule gives." It is their eye that decides; the rule
about the outermost cells rests on today's drawn roof tiles, which the kit replaces. Building it is P's, and one number.

## C. The middle rule and the repair van (the draft's point 3)

**Agreed**: the rule, the table (each gap worked out again from the signed footprints), the four rows' pin, the raid's vans (middles at
80 and 272 px of 320), the backing truck left alone, the check "in the middle". The player's words settle the food cart and the skip
too: they speak of the van, and "every parked vehicle" is as far as that goes.

**Two things the draft leaves open about the site behind the van, and both follow from its own move:**

- **The site has to be solid.** The signed footprint of the repair van is the van alone (89.3 by 50.2), since beside the van the site needed
  no body: she could not get there. Behind it she can: she would walk over the open hole up to the van's doors. Today's disc of 48
  covers both.
- **At a junction it shuts a second sidewalk.** On the tile beside one, on a street running across, the van reaches 28.6 px into the
  corner of 64 and leaves 35.4, which she passes. With its site on that side it reaches 60.7 and leaves 3.3 (`t6`, section 3, with a
  site of 32 px, the draft's own figure). So the sidewalk of the crossing street is shut as well, which neither today's disc nor the signed
  stance does, against "blocked paths will still be blocked the same way" (inbox #2336 in amber-lemur). On the next tile along it leaves 35.3.
  On a street running up it is the same with a site 32 px deep as seen: 19.3 left, against 51.3 by the van alone. In the dawns measured for the signed plan
  26 repair vans in 84 days stand beside a junction (`corner_shift.out.txt`). How many have their back to it was not counted; half is a guess.

**Replacement for the last two sentences of the draft's bullet "The repair van's hole, its frame and its cones":**

  **The site is a piece of the row's body** (`BodySpec.declared_pieces()`), a rectangle behind the van's, so the dawn and she both meet it.
  Van and site together are about 121 px along the sidewalk. **A repair van is offered no tile where van and site leave under 28 px of a
  junction's corner**: that is the one tile beside a junction at its back, at most 26 vans in 84 days. Every other
  row keeps its tiles, as signed. I measures the site at its install and what each vehicle leaves of a corner, the moving van's with its ramp first.

**Section 6, one check more**: "no parked vehicle, its work site counted in, leaves under 28 px of a junction's corner of 64
(`tests/test_sidewalk_is_shut.gd`)". If I finds that another vehicle fails it, that is the signed plan's own fork (its 4.2), and it goes to the player
with the numbers.

**Section 11, the row on 5.2's repair van**, add: "the site is a solid piece of the body, and the row is offered no tile where the two shut a corner".

## D. The start values of section 4 (the draft's point 4)

Each was worked out again from main's constants (`t6`, section 4) and agrees: the calm multiplier 17 (a zone 1.07 walks, a block 1.42, a strip
1.05; 18 fills a strip in one walk), the clock at most 248 and 212, the street rate 0.356 at that clock, the fall 5.42, the crowd 0.849, the routes
36, 48, 60, 60 and 28, the search 12, the park 36, the lights 19.5 s (13.0 at a wave of two), the map 194 by 182, the draw band 544. The
beats of 10 were run again in `t5`: 100%. The apartment court at 12 is 1.19 of its crossing (1.15 today). The protest at 0.87 stays; a fall of 5.5
is the way out if the cost table says the room is too thin.

**One row is written so that a builder can use it**, since the reach is counted in whole tiles from the door's tile and her door is in the
middle of an even block:

| Number (main's value) | Factor | Becomes | Measured effect |
|---|---|---|---|
| The patrol car's reach from her door on the night of the raid (`ResistanceHappenings.RAID_PATROL_REACH_TILES` 7) | by formula | to the middle of the junction at either end of her block, asked of the lattice: 9 tiles west and 8 east of the door's tile | as today |

## E. The lower sidewalk and the thumbs (the draft's point 5)

**Neither the entry nor the draft is right for a thumb.** The player's words are "their thumbs are surely gonna block most of the important
screen" (inbox #2367 in spotted-lark). The entry quiet-beaver says today's camera keeps the rule. The draft is right that it does so only
while she walks her sidewalk's middle line, and measures to the rings' tops. The picture made for this question draws the thumb with its tip
12 px over its ring (an estimate: 19 mm on a screen 68 mm high), and there 8 px of her sidewalk are lost even on the middle line.

`t6`, section 2; px of her sidewalk's 64 that are lost, in the two outer stretches of the screen, with today's camera on her:

| She walks | Rings where they are: beside a ring; under a thumb | The lower rings: ring; thumb |
|---|---|---|
| against the houses | 0; 0 | 0; 0 |
| the middle line | 0; **8.5** | 0; 0 |
| against the curb | 14.5; **26.5** | 0; 0 |
| the middle line, turned to face up the screen | 28.7; **40.7** | 0; 0.7 |

Between the rings 351 px of the screen's width stay open whatever she does, and about 300 between two thumbs 100 px wide, as the picture draws them.

**The rule of 3.9, in place of the draft's:**

> While she walks along the lower sidewalk of a street running across the screen, and the touch controls are the ones in use, the camera's
> middle stands no higher above that street's lower edge than a thumb's tip is under the screen's middle: the rings' top (35.5 px with the
> rings where they are, 75.5 with the lower ones) less what a thumb reaches over its ring (12 px, until it is looked at on a phone), so 23.5
> and 63.5. And no lower than 12 px above that edge, so that the far sidewalk is whole on the screen; 27.5 px keeps it clear of the meter bars too.
> The bounds are read from the controls and the lattice; only the thumb's reach is a number of its own.

**What it means for the two entries, in place of the draft's "The plainest way to keep it" and its claim that the lower rings are not needed:**

- With the rings where they are the camera has 11.5 px to stand in (12 to 23.5) and cannot clear the bars as well. It would hold a line some 9
  px or more under her sidewalk's middle line. With the lower rings it has 51.5, and today's camera keeps the rule wherever she walks on it.
- **So the lower rings (bouncy-penguin) are what answers the player's question, and the camera (leafy-moose) keeps it.** They are built before the
  camera is judged. The flip needs neither, since a street running across stays 192 px.
- The plainest way stands for the camera: on the lower sidewalk its height comes from the street and not from her feet or her facing.

**The sentence the entry quiet-beaver should have**, in its README's Context, in place of "With sidewalks of two tiles and the camera on her, as it
is today, [...] the thumbs lie on the roofs of the block below.":

> With sidewalks of two tiles and the camera on her, as it is today, the street's lower edge is 14 to 50 px under the screen's middle, by where
> across her sidewalk she walks. On the middle line (32) the whole sidewalk is above the rings and a thumb's tip, about 12 px over its ring, covers
> about 8 of its 64 px. By the curb about 14 px lie beside the rings and 26 under the thumbs; by the houses none. So today's camera keeps the rule
> only in part. The lower rings of bouncy-penguin (tops 76 px under the middle, thumbs about 64) keep it everywhere on the sidewalk with the camera on her.

In its paragraph on the band, "today's camera keeps the rule, and it is the camera's new design and the controls' new place that can break it"
becomes: "today's camera keeps the rule in part, the controls' new place mends it, and the camera's new design must not undo it". In its item's file the
rule becomes "above the thumbs' tips", and "with no number of its own" becomes "with one number of its own, how far a thumb reaches over its ring".

**Told list and section 6**: as in F; the check the draft names for quiet-beaver reads "above the thumbs' tips" for "above the rings' top".

## F. What goes to the player (the draft's point 6)

Searched in the playtests, the queue and the records: court, courtyard, entrance, roof, tower, thumb, van, noise.

- **The noise question stays the one question.** Its pick builds less than "well timings and noise etc need to be scaled, too".
- **The court is told.** With A it keeps its size, and three rows keep their rule's words. (At 4 by 2 it would have had to be asked.)
- **The tower on half the roofs is told.** They said how big it is and never how many; where one stands is the layout's roll, today too.
- **The middle for every parked vehicle is told**, as theirs. The repair van's one tile is told with it.
- **The thumbs are told as an answer to their question**, with the open offer of the rings 80 design px lower, which is bouncy-penguin's.
- **The picture's differences (B) are told**, since they judged by it.

**In the draft's list "Told, not asked", replace the first two items and the last one:**

- a court inside a block of 10 stays 4 by 4 tiles, closed on all sides with one archway; the houses north and south of it have one floor and one
  row of roof;
- an alley across a block of 10 lies in its middle, with a row of one-floor houses on each side; 29% of the lots stand one floor high, where a fifth
  would at a block of 12;
- on the lower sidewalk the thumbs cover about 8 of her sidewalk's 64 px while she walks its middle line and up to about 26 by the curb, only in the
  two outer stretches of the screen, today as after the change; the lower rings end it (3.9).

**And add:** what the picture of four blocks shows that the city does not, the table of B; and that the repair van does not stand with its back
at a junction.

**For the session, not part of the plan's text**: the player asked on 2026-09-05 "inner court yards should have two entrances" (PLAYTEST-24, 1). No
entry, no record and no line of the code answers it: a court has one archway. It is a rule about routes, it makes a court a way through, and B2 rewrites the
very cut. It is not put into this plan; it needs an entry of its own, after B2.

## Still disagreed

Nothing the Opus side holds beyond the three texts above; they are open until the Fable side takes them or answers them:

1. the court: 4 by 4 with three rows beside it (A), where the draft has 4 by 2;
2. the repair van's site: solid, and off the one tile where it shuts a corner (C), where the draft leaves the corner to be measured in I;
3. the rule for the lower sidewalk: to the thumbs (E), where the draft measures to the rings.

## What the player is told

1. Vans now stand in the middle of the sidewalk on every street, and each one blocks it. The repair van's open hole is behind it.
2. The blocks are 10 tiles and the city is about a fifth wider and a seventh taller, so walks, the day and the noise get longer with it.
3. About three houses in ten have one floor: beside an alley that runs across, beside a court and beside the small squares.
4. A court stays as big as today and closed all round, with one archway in. Your picture showed it open to the street; the game's is not.
5. Your picture put something on every roof. In the game the lowest roofs stay bare, hers too. I'll show you both.
6. The shorter water tower fits only on houses of two floors that fill the block's depth, so you'll see it on fewer roofs.
7. On the lower sidewalk your thumbs hide a thin strip of it, more by the curb, and nothing near her. Moving the controls lower fixes it.
8. One thing only you can answer: should every noise carry further, or only the ones you already hear across the street?
