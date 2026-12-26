# Critique of the Fable plan, by the Opus planner

Of `design.md` in this folder, read against the code at d49bd2c72. "Ours" is `plan-opus.md`.

**My probes** are in `critique/`, each with its output beside it. Two ran in Godot through `tools/test.sh`, in a scratch copy of the tree, on today's blocks of 8:

- `noise_critique.gd`: every row's contract numbers; the masts of 40 cities; where the dawn stands 2,168 noisy things (days 3, 6, 9, 11, 13 on six cities).
- `noise_critique_fade.gd`: how far from the junction box it stands them along a street (days 6 and 11, four cities).

The other three are arithmetic: `box_factors.py` (the Fable plan's own functions), `caret_and_movers.py`, `mouth_park_box.py`.

**In one paragraph.** On the middle of a street the shape is right, and simpler than ours. It fails at the junction box, where it gives up "across as far as today". The plan treats the box as a rare place. It is where 68% of the loudspeaker masts stand, where the man who shouts spends 56% of his beat, and where the game's own rule sends her to wait out the dog walker. The choice it puts to the player there does not have to be made: ours keeps both halves at a corner.

## Grave

**1. It breaks the way round the dog walker, at the place that rule exists for.**
- `docs/CITY.md` ("A way across the street stays at every junction her routes cross"): she steps across **at the box**, waits against the far buildings, "the one place out of his bark from every line of hers", and comes back. It rests on the player's words: she can "cross the street, wait, then come back without ever getting excited by it" (PLAYTEST-71).
- `EventDef.is_heard_at_the_far_column()` holds it on load: a slow row that comes down her sidewalk must be loud for less than 112 px, from the curb edge of her sidewalk to that column.
- In a box the plan makes him loud to 117 px. Its own output says so (`shape_numbers.out.txt`, section 8: "0 px from the box: heard 126, loud 117"). At 112 px he lands 7.8 points a second at the top of his beat, against a fall of 5.4, where today he lands nothing.
- The text does not report it. Section 6 gives "The way across: 97.1", and section 4 leaves the check as it is because it is "across a street". Section 4's own rule says a check that a field is *narrow enough* reads the level times S, and that reading is 117 and refuses the row. Section 8 sets another option aside for exactly this ("117 px against 112").
- How large it is: 112 px is the worst line, his walking at the curb. From the middle of the sidewalk (128 px) he stays silent, and at the mean of his beat he lands 4.9. The guarantee breaks, by a little.

**2. Most masts stand in a box, so the curfew comes out almost as dear as in the split the player's answer replaced.**
- Of 240 masts in 40 cities, **164 stand in a junction box**, 70 on a street, 6 on a square. The plan leaves this "read from the placed days in T3".
- From the far sidewalk the curfew's announcement costs 33.3 today, 47.1 in the replaced split, and **45.5** from a mast in a box. The loudspeaker: 1.2, 4.8 and **5.0**. The table prints 32.8 and 0.7, true for under a third of the masts.
- "In short" says "both passes keep their price". For these two rows they mostly do not.

**3. "Across as far as today" holds on less than half of a street.**
- On blocks of 10, a street across is a box of 224 px and a block of 320. Less a faded tile at each end, the whole exception covers 256 of 544 px (47%). On a street up it is 50%.
- Noisy things at dawn: 46% stand where the exception is whole, 19% in the fade, 25% in a box, 10% off the streets.
- The man who shouts paces: 34% of his beat is on the whole part, 11% in the fade, **56% in a box**. His far pass is 0.7 on the first and 5.0 in the last. So his noise swells and shrinks across as he paces, the very thing the plan holds against option 2 of its first fork ("a walker would pulse smaller at each junction").

**4. The claim the fade is built on is false.**
- Section 1: the day stands a thing "at the middle of one of the street's three sections", 48 px from the box, so one tile of fade "leaves every such place with the whole exception".
- A section is three tiles long and a row may stand on any of them (`LocationFit.tiles()` offers every tile of the location). On a street, 98 of 368 things stand **16 px** from the box, where the factor across is 1.1. In the larger probe it is 402 of 1,409 (29%).
- There the man who shouts costs 3.1 from the far sidewalk and the curfew would cost 39.9. The suite the plan proposes ("the middle of every location lies outside the fade") would pass and hold nothing.

**5. Its first fork rests on a choice that does not have to be made.**
- Section 1: at a corner "no shape can be both 'as far as today across' and '6/5 as far along'", and "something must give". That is true only of a shape set by one pair of factors for the place the thing stands.
- Measured between the two points, with street px counted in full and block px at 0.8, a thing in a box is heard exactly as today across both streets and further down all four blocks. The man who shouts: 210 px across, 234 along. No fade, no share, no fork.
- The player's words also lean against its pick: "all obstacles should be routable around by eg crossing to the other side of the street" (PLAYTEST-69), and the words in point 1. The question does not name the dog walker, the one thing those words were about.

## High

**6. Fourteen silent rows would be refused on load.**
- The telegraph's new formula covers every row that does not chase her. The probe behind "17 rows owe more" skips rows with no noise (`if def.peak() <= 0.0: continue`).
- Silent rows carry leftover radii, and `EventDef.validate()` checks them. The barricade, the burnt-out car, the burst main, the collapsed frontage, the fallen tree, both craters, the moving van, the scaffolding, the skip and the works fence warn for 0.90 s and would owe 1.04. The delivery van and the repair van: 1.30 and 1.44. The construction site: 1.80 and 2.01.
- The fix is small (a silent row keeps plain radii, as ours says), but T3 as written does not load.

**7. It stretches bodies.**
- `EventDef.line_reach()` is the larger of the loud reach and the **body**. The plan sends that one number through the stretch (`denies(at)`, `touches()`, `box()`).
- For 22 rows the body is the larger, 17 of them silent: a barricade (62 px), a fence (96) or a roadblock (64) would deny a fifth more ground along the street than it stands on. That changes what a day places, for no noise at all.
- The plan itself says contact is not noise. The test has to be the body in px **or** the loud reach in the shape.

**8. `EventDef.stretch_on(ground, at)` breaks the layers.** `EventDef` is data; `ground` is a `WorldMap`, which is model (`tools/layer_map.py`). Data may not name model, `tools/check_layers.py` fails it in CI, and nothing under `src/events/data/` names a map today. Either the caller asks the map and hands the stretch in, or the map's answer is a data-layer type.

**9. The caret would disagree with the meter for anything that moves.**
- The caret's projection holds the thing still and slides her past it. `ExcitementSource` says why that is allowed: "the field translates, a wall does not". Under this plan the field depends on where the thing is, so it no longer translates.
- Section 4 reads the stretch once and says "nothing else changes". A thing now in a box is then projected with the box's reach for all five seconds, though it leaves the box in one or two.
- Worst cases, in points over the five seconds: the loose dog 8.7 foretold against 2.7, the schoolchildren 3.7 against nothing, the police car 7.8 against 11.1. The caret's line is at 40, so it seldom flips, but the entry asks that the cues read the shape the cost does. The stretch has to be asked at each projected place, as the walls already are.

## Medium

**10. It misses the cat's crouch.** `EventDef.nearest_crouch()` sites the cat so that she, walking on, stays outside its field while it crouches. It reads the plain outer radius, 120 px, and along the street the field becomes 144. The reader is not in section 4. Two more appear only as file names in N1, with no word on what they should ask: the dog walker's stop, which ends inside his noise (`EventRouteWalk`), and the patrol car being quiet until it has left her (`EventInvestigation`).

**11. `holds_in_its_field(point)` drops the route.** Spacing uses `EventPlan.gap_to()`, which measures between two whole routes. Asking only "the other's place" would let a pacing man's beat run into a field that ends the day.

**12. Off the streets the far sidewalk also gets nearer.** The plan says open ground has no far sidewalk to walk on. A park or a square has one, across the street beside it. A curfew mast 48 px inside a square lands 10.1 a second there, against 0.7 today and 3.5 with ours. A musician is heard there from up to about 64 px inside his park; today it is 30. It is rare (6 of 240 masts), but the reason given is wrong.

**13. N2 cannot be reviewed alone.** It is 29 files under `src/` and three mechanisms: a plan answers its own shape, every plan is made with its map, and the fairness contracts change formula. Ours splits the contracts off; the map should be a step of its own too.

**14. The noise number does not belong on `StreetLattice`.** That class is "the layout of the city's streets and blocks, numbers and arithmetic only". How far a noise carries is a balance number. `StreetStretch` can be handed it.

**15. What she has to learn takes four rules:** an oval on a street, a bigger disc at a corner and in the open, a plain disc for what chases her, and the stretch ahead of what moves. The plan's own answer to "what she learns" needs two sentences.

## Low

**16. The movers' rows in the table are not passes.** Every thing is priced as standing still. The fire truck is 96.5 where the cost table has 31.5, the army column 68.3 (29.7), the schoolchildren 31.0 (13.4), the cyclist 15.2 (5.3). The plan says this of the man who shouts only. The peak factors hardly move.

**17. The second fork should be told, not asked.** The signed plan already ties a chase to a person's time and to the screen (sandy-penguin 4.3, 4.4), and nothing the player said since touches that.

## Where it is better than ours

- **A pass costs the same wherever on the open street the thing stands.** Ours drifts: the man who shouts is heard 210 to 262 px off depending on his place, and not equally both ways.
- **Ours is too cheap in a box, and our table did not say so.** It averages over the block only. With the thing in a box, our near pass is 66.9 for the curfew (73.0 today), 12.4 for the loudspeaker (14.5), 9.0 for the man who shouts (10.9). Given points 2 and 3, our peaks must be set over the whole period, box included.
- **It leaves the chasers alone.** Ours stretches them and admits it has not worked them out.
- **It reports the mouth of a side street**, where a noise comes out further than today. Ours has nearly the same effect and is silent about it: the man who shouts, 120 px down his street, costs 2.8 today, 3.8 with ours and 4.9 with theirs.
- **It found a reader we declared untouched**: the stretch of far sidewalk her thoughts sample (`SeenThings`, plus or minus the outer radius) has to grow in ours too.
- **N0 first**: the cost table shows the far sidewalk before anything changes. Its file lists, and its sentence on which checks read the least reach and which the most, are the better brief.

## The differences

| | Fable | Opus | I would take |
|---|---|---|---|
| The shape | one pair of factors, from where the thing stands | a distance between two places: a block's px count 0.8, a street's 1 | **Opus**: across is as today everywhere, boxes included (points 1 to 5) |
| At a corner | 6/5 all round, also across | as today across, further down all four blocks | **Opus**: no fork, and the dog walker's rule holds |
| No jump | a fade of one tile | continuous by construction | **Opus**: the fade covers places the day uses |
| Evenness along a block | the same everywhere on the open street | drifts by up to a quarter | **Fable** is better here; I accept the drift as the price of the corner |
| Along the street | 6/5 | 5/4 of block px, about 6/5 over a period | either; it follows the shape |
| Peaks | 0.84 to 0.94, set on an endless street | 0.84 to 0.94, set over a block | **neither**: set over a whole period, box included |
| What chases her | keeps today's reach | stretched, peak to be measured | **Fable**, told and not asked |
| Day 14's explosion | stretched, peak lowered | stretched, peak measured on the escape | **neither**: keep today's reach, as the signed plan does |
| Silent rows and bodies | not noticed | plain px | **Opus** |
| The caret | the stretch read once | asked at both projected places | **Opus** |
| Owner | `FieldStretch` and `StreetStretch`, S on the lattice, `EventDef` asks the map | `NoiseGround`, two implementations, the map answers it | **Opus**, for the layers and the lattice |
| Reader list | longer, with files | shorter; misses the thoughts' bounds | **Fable's** list, plus the crouch, the bodies and the silent rows |
| Steps | N0, N1, N2, T3 | 1, 2, 3, T3 | **N0 first, then ours**, with "a plan is handed its map" as its own step |
| Forks for the player | the corner; the chasers | should crossing gain her more than today | drop both of Fable's. Ours blocks nothing and can also be told as built |
