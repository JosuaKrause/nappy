# One rule for speeds and distances: the Opus plan (snowy-ferret)

Step 1 of the debate: my own plan, written without the other planner's. Read against `streets-flip-measure` at 798427686 (the new streets on) and the docs of the main checkout. Nothing is built.

**Where a number is from.** "Arithmetic" is `opus/numbers.py`. "Probe 1" to "Probe 5" are `opus/sf1` to `sf5` (`.gd` the script, `.out.txt` what it printed), run on `opus/prototype.patch`, a rough build of the rule laid over 798427686 with a switch for three games: **today**, **the speeds alone**, **the one rule**. "Step G's measurements" is the measurements of golden-pelican's step G (a working file of that step, not in this folder). A name marked *new* is this plan's.

**Words.**
- **Up** is up or down the screen, **sideways** is across it. A **street running up** runs north to south, a **street running across** east to west.
- A **seen px** is a px of the game's world as it is drawn. A **ground px** is a px of the ground before the camera shortens it: the same as a seen px sideways, and 0.643 of a seen px high going up. So 100 ground px going up are seen as 64.
- **The share** is that 0.643. **She** is the mother with the stroller.
- **The flip** is this plan's step S5, where the share starts to count in the game.

## In short

1. **Places stay in seen px. Every speed, and every reach that is walked, heard or noticed, is a number of ground px.** One class converts, and it is already in the game: `UnshortenedGround` (`src/unshortened_ground.gd`), which the cars' turns use with 0.643.
2. **Whatever touches stays in seen px**: bodies, walls, the 28 px she needs, tiles, lanes, the camera, the view's edge.
3. **It keeps what the player asked for.** Turned a quarter, a pass by a noise costs the same to 0.001 points for every row tried but the protest (Probe 1). A chase differed by 0.1 to 0.4 s, all of it one line my prototype had not converted (Probe 4, section 8). With the speeds alone, the same passes cost 1.55 times as much going up.
4. **It is not free.** Her door to the nearest calm area goes from 21.4 to 26.2 s (23.8 on blocks 256 deep), a horn on a street running across from 2.2 to 3.4 s, and the far sidewalk of a street running across gets nearly silent.
5. **Six pull requests.** The first four change nothing in play; the fifth turns the rule on by one number. The vehicles' steps H to K and T4 do not wait. **T2 (how many people the crowd has) should wait too**, which the signed order does not say.

## 1. The rule and where it lives

### The ways weighed

| Way | What it is | What breaks |
|---|---|---|
| A. **The speeds alone** (the plainest) | a mover's step going up is multiplied by 0.643; reaches stay as they are | Going up she is in every noise 1.55 times as long: the man who shouts costs 17.0 points and not 10.9, the curfew's announcement 74.6 and not 48.0 (Probe 1). A chaser takes 5.8 s and not 3.8 to catch her walking off (Probe 4). Every contract in `Tuning` that divides px by a speed (telegraphs, pursuits, horns) then holds sideways only |
| B. **Places in seen px, speeds and reaches in ground px, one class between (chosen)** | a step is converted as it is made, a distance as it is measured | About 90 lines must ask the class, and one missed line is a thing that behaves differently going up (section 8) |
| C. **The world itself in ground px**, drawn through a camera that shortens it | every place, tile and body in ground px | "Nothing behaves differently" holds by construction. But a block's tile becomes 32 by 49.8, every picture must be stretched back, a body that is round on the screen is not round in the world, all 28 px gaps and both street widths are cut again, and saves and recipes break. It rebuilds what step G just built |
| D. **B, with the share handed in by the map** as the tile grid is | an object passed to every mover and field | No caller ever wants another share. It is plumbing nobody would miss, and it would run through the field sum, asked of the whole crowd every frame |

B wins because positions, tiles, saves (`GameSave` keeps the run, never a moment inside a day) and the dawn stay as they are.

### What the class answers

`UnshortenedGround` stays static arithmetic in the data layer, like `Field`. It has `of_seen()`, `seen()`, `length_of_seen()` and `seen_length()`. It gains three (*new*):

- **`between(a, b)`**: how far two seen places are apart on the ground. What a reach is compared with.
- **`pace_of(velocity)`**: how fast a seen velocity goes on the ground. What "is she running", a gait and a field's stretch ask.
- **`step_toward(from, to, ground_px)`**: the seen step along a straight line that covers so much ground. What walks toward a place uses, so it still walks a straight line on the screen.

**Who holds what:**
- **Seen**: `position`, `velocity` (the engine moves her body by it), paths, tiles, lanes.
- **Ground**: `Tuning`'s speeds and accelerations, `EventDef`'s speeds and radii, a crowd body's `_speed`, how far along its path a mover has come, a figure's stride.
- **No reader multiplies by 0.643 itself.** `tools/check_ground_lengths.py` (*new*, run by `tools/lint.sh`) fails `velocity.length()` and a bare 0.643 outside the class. The suite of section 3 catches what a text search cannot.

### A lemma that keeps the change small

**A distance on the ground is never shorter than the same distance as seen.** So:
- "at least N apart", checked in seen px, is still true on the ground. **Every rule that places a day's things stays as it is, and a day places what it places today.**
- "further than its reach, so skip it", checked in seen px, never skips something it should not. The crowd's and the caret's fast early exits stay.
- **Only "within N" must be converted**: heard, noticed, caught, warned.

### Until the flip

From S1 to S4 the class has two shares: the camera's 0.643, which the turns read, and the movers' (*new*, `moved_share`), 1.0. It is a static variable that only the suites write, so that each step is tested at 1.0 (nothing changed) and at 0.643 (it turns). S5 deletes it and everything reads 0.643. The pattern is the noise plan's `NOISE_REACH_SCALE`, 1.0 until its step.

## 2. Each thing: what it reads now, what it reads then

| Thing | Now | Then | What the player can notice |
|---|---|---|---|
| **Her walk and run** (`Stroller`) | 92 and 168 px a second whichever way | the same on the ground; 59 and 108 seen going up. Speeding up, stopping, "standing", "running" all read the ground | she goes slower up the screen |
| **Two keys at once** | 45 degrees on the screen | 45 degrees on the ground: 33 on the screen, 77 px a second. "Shrink their vertical axis", taken literally | her diagonal is flatter |
| **A tap or the joystick** (`TouchControls`) | goes where the finger points | the same: the finger's direction is turned into one on the ground first. 70 px a second at 45 degrees | nothing but the pace |
| **A flight of stairs** in the escape | a slanted line | the same line, at a pace by the ground | slower on stairs |
| **The crowd's people and cars** (`LaneMover`) | `_speed` moves the lane coordinate | `_speed` is ground; one function makes the step, one answers `velocity()`. Steering across a lane converts too | cars and people slower going up |
| **A car in a turn** | 0.643 of its pace in the arc, its whole pace the frame the arc ends | one pace throughout | the jump in speed at the end of a turn goes away |
| **Braking, headway, stop lines, a light's sight** | seen px against a braking distance | the clear road ahead is measured on the ground. A car's own length stays its footprint as seen, which H already makes shorter going up | nothing |
| **The strike** (`CarStrike`) | a box in seen px | stays, the car's footprint as seen from H on | nothing |
| **The horn** | the road's px over her speed: 2.2 s on 96, 2.9 on 128 | the road's **ground** px: 96 seen going up are 149, so **3.4 s** on a street running across; 2.9 on one running up | horns on streets running across start 1.2 s earlier |
| **The amber** | 2.4 s, from a junction 240 px long | the junction is 373 on the ground: **3.4 s**, 3.6 from H | a longer amber |
| **The lights' cycle** | 21.3 s, a wave of three blocks | 33.2 s at three, and she would wait up to 28 s. **At a wave of two 22.1 s**, main road green 47%, wait up to 17 s (16 now) (arithmetic) | about the same wait |
| **The side street's green** | 5.0 s | the main road is crossed sideways: unchanged | nothing |
| **A noise** (`GroundShape.field_distance()`, one function for events and crowd) | a circle in seen px | a circle on the ground: as far sideways as now, 0.643 of it going up. A moving thing's stretched field is worked out on the ground too | section 4 |
| **The glow, the caret, the mark over her head** | the same distance as her bar | still the same distance, so they agree with it | nothing |
| **A chase** (`EventPursuit`): notice, stand-off, lunge, step | seen px | ground px. **Every contract of `Tuning.validate_pursuit()` stays word for word**, since each is ground px over ground speed | nothing |
| **A pursuer's catch** | 26 px and the like, seen | ground: he has no body it could hide behind | nothing |
| **A deadly core round a solid body** (the truck backing in, 46) | seen px | **stays seen**. It must reach past the body she bumps into; shortened to 30 going up it would only just reach the 29.9 where her body stops | nothing |
| **Telegraphs** | reach over her speed | the same numbers, now true both ways | nothing |
| **Things sent ahead of her** (184 px, two seconds) | seen px along her way | ground px: 118 seen going up | nothing: still two seconds |
| **What comes from off the screen** | the view's edge and a lead at both speeds | the edge stays seen px, the lead after it is ground | she sees 3.0 s of walk ahead going up, where it is 2.0 now; 3.5 sideways |
| **The edge badges** | seconds and distance in seen px | their seconds from ground px; where they are drawn is the screen's | nothing |
| **A beat, a route, a patrol, in tiles** | tiles | the same tiles; one going up takes 1.55 times as long | a man paces longer going up |
| **Searches that count tiles** | every tile counts one | S6: a tile going up counts for its ground | section 5 |
| **Contact with a person** (14 and 19 px), **the crowd's bodies** | seen px | stays: it is touch. How far ahead he sees her coming (96) is ground | nothing |
| **How far things stream, "out of sight" (420), the crowd's box** | the screen | stays | nothing |
| **Birds of a flock** | flattened by a 0.55 of their own | left alone: they fly. Their field is the rule's | nothing |

**Wall shielding, sidewalk stances, doors, closures, seals, regions, the dawn: unchanged**, by the lemma or because they are tiles.

## 3. "Nothing behaves differently", as a test

**The statement: on open ground, a scene and the same scene turned a quarter on the ground give the same times and the same points, within one tick (1/30 s) and 0.1 point.**

`tests/test_quarter_turn.gd` (*new*) builds each scene twice from ground places, sideways and up, and compares. Its cases come with the steps: her start, walk, run and stop (S1); a walker, a car, its braking and the time from horn to strike on a road of the same ground width (S2); a chase with the four answers the pursuit suite already asks (stand, walk at him, walk off, run), a beat, a route (S3); a pass by a standing and by a moving noise, a notice, the caret's projection (S4).

**What it showed when I tried it** (Probe 1, one ground offset, sideways then up): man who shouts 10.389 and 10.390, dog walker 12.691 and 12.691, curfew 46.153 and 46.153, fire truck 36.429 and 36.429.

**What cannot satisfy it, by name:**
- **The streets.** Their widths are the player's, in seen px, and differ by direction. Crossing the road takes 1.39 s sideways and 1.62 s up.
- **What touches.** Her body is 14 px round on the screen both ways, which is 22 on the ground going up.
- **A noise with a long body lying along its street**: the protest gives 22.9 and 19.2, because its body is measured as seen.
- **The view**: 320 ground px sideways and 280 up. Today it is 320 and 180, so the rule brings the two together.
- **A chase's stand-off beside a wall**, and anything that asks the tile it is in.

## 4. Noise, against azure-elk's circle

**The noise plan stays, read on the ground.** A row's radii times `NOISE_REACH_SCALE`, 1.25 from T3, is a circle of ground px: the man who shouts is heard 262 px sideways, as signed, and 169 px up the screen.

What walking past costs, in points of the bar's 100, with today's radii (Probe 1):

| | near, street across | near, street up | far sidewalk, across | far sidewalk, up |
|---|---|---|---|---|
| Man who shouts: now | 10.9 | 10.9 | -4.7 | -3.0 |
| the speeds alone | 10.9 | **17.0** | -4.7 | -4.6 |
| **the rule** | 10.7 | 10.9 | **0, silent** | -3.0 |
| Curfew: now | 48.0 | 48.0 | 2.0 | -3.6 |
| the speeds alone | 48.0 | **74.6** | 2.0 | -5.4 |
| **the rule** | 47.1 | 48.0 | **0, silent** | -3.6 |

- **The near pass is what it was, both ways.** That is the pass a route is made of.
- **The far sidewalk of a street running across goes nearly silent**: it is 168 px off as seen and 261 on the ground. At T3's 1.25 the man who shouts just reaches it (Probe 5). It meets the player's bound, "no dearer from the far sidewalk than today". It does bring back, on half the streets, what the noise plan set aside as "crossing answers nearly everything".
- **It can be bought back by a larger scale, at a price.** At 1.55 the far sidewalk across hears the man again, but he is then heard 326 px sideways, a third of a block further than today. **Pick: 1.25 stays.** T3's description says what the far passes came to on both kinds of street.
- **T3's tight limits get looser.** The far lane of her own sidewalk is 36 px on a street across, which is 56 on the ground, so the limit that binds becomes 40 and the food cart gets 4 px of room. The way across becomes 188 and not 150.
- **What chases her keeps its reach** in ground px: as now sideways, shorter up the screen, and the same in seconds. **The last day's explosion** too: 0.643 of its reach up the screen, where the view is also less deep.
- **The crowd's own noise** (22 and 30 px round a person, 38 and 104 round a car) follows the rule. A quiet street running across falls from 0.67 to 0.03 points a second, one running up stays at 0.32, the main road falls from 5.0 to 3.9 (Probe 3, one city, 90 s each). The main road is quieter mostly because fewer cars pass (24.7 a minute to 20.7), which T2 answers.

## 5. What gets longer

**Her walks** (Probe 2, 24 cities; the 256 column squeezes the same cities, it is not a new generator):

| | Now, 320 deep | Rule, 320 deep | Rule, 256 deep |
|---|---|---|---|
| Door to the nearest calm area, median | 21.4 s | **26.2 s** | **23.8 s** |
| the longest of 24 | 26.4 | 35.3 | 31.8 |
| A block and its street, up / sideways | 6.1 / 6.6 | 9.5 / 6.6 | 8.4 / 6.6 |
| Ground in a mean period, against the old streets' 448 | 1.30 | 1.65 | 1.54 |
| Longest wait at the main road, wave of two | 16 (wave of three) | 17 | 15 |

**The day's clock.** Step G's nine walked days take 86.5 s in the mean, 73.0 before G, and every one had over a minute left. The rule makes the walks about 1.2 times as long at 320 and 1.1 at 256. Kept at today's share of the clock that asks for about **300 s at 320 and 280 at 256** where it is 210. The signed bound, the period's factor, becomes 1.65 (347 s) or 1.54 (323 s). **T1 measures it and sets it.** Until T1 no walked day should run out, by these figures.

**The calm.** A calm zone of four blocks takes 18.0 s corner to corner (16.2 at 256) against 14.9 s to fill the meter. The rule in `docs/MECHANICS.md`, that a calm area is big enough to walk in without circling, holds with more room. **The multiplier of 16 stays at the flip.** T1 sets the street's own rate with the clock (0.42 x 210 / the clock), as signed.

**The bar's fall.** The signed 5.1 a second gives back today's 18.5 points over a block and its street of 6.4 s. Over 8.0 s it gives about 23. To give back 18.5 it would be 4.5 (4.7 at 256), under the 5.0 at which the poster crews turn into walls. **Pick: T3 starts from 5.1 and measures.** Below 5.1 it re-sets those two rows in the same pull request, as the signed plan already demands.

**The crowd's people.** Both kinds of agent spend longer on streets running up, so they gather there by themselves: cars 16.7 up and 17.3 across become 21.1 and 12.9 (Probe 3). The street in the crowd's box, counted on the ground, is 0.97 of the old streets' and not 0.77. So T2's numbers become about **195, 146, 41, 68** and not 154, 115, 32, 54 (arithmetic; T2 measures).

**Which way is shorter.** A search that counts tiles takes a tile going up for a tile going sideways, and it now costs 1.55 times as much. In 7 of 24 cities the calm area nearest by tiles is not the nearest to walk, by 3.6 to 8.9 s, and 61 of 799 pairs are ranked wrongly (2 now). That matters where the game tells her which is nearest: the red arrow (`WalkField`), whose rule is the player's "closest here always means path closeness" (inbox #561 in coral-bunny), and where the generator puts her home a least walk from a park. S6 counts a tile sideways as 2 and one going up as 3, close to 1 and 1.55, with a queue of buckets and no heap. Searches that only ask "is there a way" stay.

**Blocks 256 deep.** The design reads px between places, so either depth works. The change itself is not this plan's: the lattice has one block count for both directions and would get two, with every lot and park cut again. If the player says yes it is a step of its own **before S5**, since both walk the 26 scene recipes again, and before T1.

## 6. The share, and the figures

**The share is 0.643, the constant that is there** (`UnshortenedGround.UP_THE_SCREEN`, the sine of 40 degrees), and not a second number near it. The street, the cars, the crowd's people and the turns are drawn with it. A share made for her 25-degree pictures (0.423) would slow everything going up to 39 px a second and unplant the cars and the crowd.

**A diagonal** is a circle on the ground seen as an ellipse, so the pace changes smoothly from 92 to 59 as she turns. **Which of the eight pictures is shown is asked of the direction on the ground** (`EightDirection`, handed the unshortened way), since they are rendered 45 degrees apart there. The sixteen of polite-raven take it the same way.

**What follows for feet and wheels.** `PushingFigure`, `WalkerFigure` and `RollingWheels` count ground px already; from the flip they are handed true ones, so **one step rate holds in every direction**.

| Figure | Its pictures' camera | After the flip |
|---|---|---|
| The crowd's people, people leaving a park | 40 degrees | one stride plants them in every direction. Its length (54 px now, the model's own is 35) is leafy-stork's |
| Cars and the stroller's wheels | 40 (cars) | right by the ground; the stroller's wheel pictures are striped-plover's |
| She, the father, policeman, guard, robber | 25 | sideways planted once leafy-stork sets 1.96 cycles a second. **Going up they still slide**, about 6 px while a foot stands, against 24 now (pull request #2504, rows G and F) |

- **If the player takes M** (rendered from 40 degrees): planted with no code of this plan changed. The policeman, the guard and the robber need the same or they slide beside her.
- **If N** (a longer stride): the same rate, new pictures, from behind only.
- **If K** (today's figure, quicker steps going up): a step rate for each direction on those five figures. It is a number of their pictures, `PushingFigure`'s, and never enters the rule.

## 7. The steps

One mechanism a pull request, one fresh builder each. Each brief reads its file list again from `origin/main`.

| | Mechanism | Main files | She sees | Its tests hold | Waits on |
|---|---|---|---|---|---|
| **S1** | **The rule's three answers, and her steps by it** | `src/unshortened_ground.gd`, `src/player/stroller.gd`, `src/ui/touch_controls.gd`, `src/dev/walk_plan.gd`, `tools/check_ground_lengths.py` | nothing | `test_quarter_turn.gd` begun; a tap goes where it points; `test_touch.gd`'s one walk and one run, on the ground | G |
| **S2** | **The crowd and its traffic**: steps, braking, gaps, the horn, amber and cycle asked in ground px of the street | `src/crowd/lane_mover.gd`, `car_strategy.gd`, `walker_strategy.gd`, `crowd.gd`, `car_look.gd`, `walker_look.gd`, `src/city/street_section.gd`, `traffic_signals.gd` | nothing | the turn; the fairness suites and `way_table_rig.gd` at both shares; pace without a jump at a turn's end | S1, H (the same files) |
| **S3** | **What moves among the events**: routes, beats, departures, grabs, chases, the park's cordon | `src/world/navigator.gd`, `src/events/simulation/behaviours/*`, `event_instance.gd`, `src/resistance/park_cordon.gd` | nothing | the turn for a chase's four answers and a beat; the pursuit suite unchanged | S1 |
| **S4** | **What is heard, noticed and caught**: the field's distance, notice, catch, the caret, leads and badges | `src/ground_shape.gd`, `excitement_source.gd`, `event_excitement.gd`, `warning_board.gd`, `src/ui/badge_model.gd`, `src/offscreen.gd`, `event_director.gd`, the field layer of the debug view | nothing | the turn for a pass; the drawn outline is the priced one; at 1.0 `docs/COSTS.md` is byte for byte the same | S3 |
| **S5** | **The flip**: the share counts everywhere, the second one deleted; `SIGNAL_PROGRESSION_BLOCKS` 3 to 2; the 26 scene recipes walked again; docs | `src/unshortened_ground.gd`, `src/autoload/tuning.gd`, recipes, `docs/COSTS.md` with a pass on both kinds of street, `docs/MECHANICS.md`, `EVENTS.md`, `CITY.md` | **everything slower going up, noises shorter going up** | the turn on the game's own number; the crowd's floor, stopped share, waits and gaps to cross, beside S4's | S2, S4 |
| **S6** | **The nearest place is the nearest to walk** | `src/world/walk_field.gd`, `src/city/city_map.gd` (`walk_field_from()`), `city_generator.gd` | the arrow picks the place she reaches first | the arrow's pick against a slow exact search on 24 cities; the sweep's cost beside main's | S5 |

**Each of S1 to S4 shows that nothing changed**: the same seeded day gives the same run log and the same table of costs before and after, at 1.0. S5 is then small and can be taken back by one number.

**Where they sit among the signed steps:**

    vehicles:   H    I    J    K    T4
    the rule:   S1   S2 (after H)   S3   S4   S5   S6
    then:       T2 (after H and S5)   T1 (after T4 and S5)   T3 last

- **H first**, so S2 does not write the same car code twice. S1 can start at once.
- **T2 moves from straight after H to after S5.** The rule changes its answer by a quarter (0.77 to 0.97). Set before S5 it is measured twice. The cost is that sidewalks stay about 1.3 times as full until then, in a game no release is cut from.
- **S3 and J both write the event cars' driving.** Whichever lands second takes the other in. I and K do not meet the rule.
- **leafy-stork and striped-plover** come after S5.
- S6 can slip behind T3; nothing measures on it but T1, slightly.

### What it overturns

| Where | Says | Becomes |
|---|---|---|
| curly-marmot's plan, 4 | "A px costs the same up the screen as across it" and "every reach and every clock are in px" | the rule of section 1 |
| the same, 4 | "Going a block up the screen is 8% shorter than a block across" | 43% longer to walk at 320 deep, 27% at 256 |
| the same, 1 | a period up 6.09 s; across the road 1.04 s | 9.47 s; 1.62 s |
| the same, 4 and 6; golden-pelican's, 1, 3.3, 3.6 | horn 2.2 s on 96, amber 2.4, cycle 21.3, watch 581 | 3.4 s; 3.4 (3.6 from H); 22.1; 673 ground px |
| the same, 6; azure-elk's, 1, 5 and told 5 and 6 | a noise is a circle, "262 px in every direction" | a circle on the ground: 262 sideways, 169 up |
| azure-elk's, told 1; curly-marmot's, 10.2 | crossing a street across gets her as far out of a noise as today | much further |
| sandy-penguin's, 4.1 and 4.2 | crowd 0.77; clock 1.30 at most; wave of three | 0.97; 1.65 or 1.54; wave of two |
| the same, 5 | T2 straight after H | after S5 |
| `docs/MECHANICS.md`, the turns, and the crowd-traffic skill's `references/turns.md` | a car's seen speed steps where an arc meets a street running up | gone |
| `docs/MECHANICS.md`, "Walk speed 92 px/s", the horn's table, the calm zone's seconds; `docs/EVENTS.md`, "exactly the circle it always was" | seen px | ground px |

**What holds:** "there should only ever be one speed (plus a second via running)" (PLAYTEST-27), on the ground. The horn's rule of the record freckled-swan (whether a car's way covers her). The player's street widths. The record teal-osprey's "in every direction", which becomes true.

## 8. Risks

| Risk | Size | What holds it |
|---|---|---|
| **A line is missed**, and one thing behaves differently going up | 472 lines of `src/` measure a length or a distance. By my reading about 90, in 35 files, must change; I did not trace each one | the quarter-turn suite, the lint check, and four steps that each show an unchanged game |
| My own prototype missed one: the catch stayed in seen px | the day-3 dog caught her 0.10 s early going up when she stood, 0.39 s when she walked off (Probe 4); 26 seen px are 40 on the ground, and the 14 between them are those times | shows both the size of a miss and that the suite would find it |
| **Lights at a wave of three** | a wait up to 28 s of a 210 s day | the wave of two in S5, measured there. It is arithmetic; the share of cars met by green is not measured |
| **More cars stand still** | step G already raised the stopped share from 0.24 to 0.33. In Probe 3 standing on streets running up falls (34 to 26% at the main road), on streets across it moves both ways | S5 measures it over 20 cities, as G did. One city is no answer |
| **A quiet street running across has almost no noise floor** | 0.03 points a second (one city) | the crowd suite's check of a quiet street; T2 |
| **Horns nag** | 3.4 s ahead is a car up to 630 px off, off the screen | needed by any way that slows her, the speeds alone included, or she cannot walk off the road in time |
| **Suites that walk her up the screen by hand** | 79 test files name her speeds | they walk by the class; most walk sideways |
| **The days get easier** until T3 | each block gives back more calm | as the signed plan accepts for G; no release before T3 |

**Not measured:** a day walked whole by the route rig under the rule, the escape's two walks, contacts on a sidewalk, the tick's cost of the converted field. S4 and S5 owe them.

## For the player

The depth of a block and the picture of her walk are open with you already. This adds what they cost here.

**1. How deep is a block: 320 or 256?** You asked "So blocks would look rectangular? Does that look right?" (inbox #2502), and the pictures are pull request #2503. Once she goes slower up the screen, the walk from her door to the nearest park or square takes about 26 s with blocks 320 deep and 24 with 256; it is 21 s now.
- *320:* nothing is cut again. Going up a block takes 9.5 s against 6.6 sideways, and a day's clock grows from 210 to about 300 seconds (an estimate; it is measured).
- *256:* 8.4 s against 6.6, and a clock of about 280. Every house lot and park is cut again, one more large step; her home loses its top floor.
- *My pick: 256, if you say so before the slower speeds are switched on*, because the recorded scenes are walked again then anyway. Said later it costs that work twice.

**2. Is it right that crossing the street gets her out of nearly every noise, on streets that run across the screen?** Distances get shorter up the screen together with her speed. A man shouting on one sidewalk is then no longer heard on the other one, where today she still hears him faintly. On streets that run up the screen nothing changes. You once said "We can make the noise not travel as far over the street" (inbox #2389).
- *Yes:* walking past a noise on her own sidewalk costs the same in every direction, which is the point of the rule. Crossing becomes the easy answer on half the streets.
- *No, she should still hear it over there:* noises get louder-reaching all round, about half again as far as today sideways, so she hears more of the next block too.
- *My pick: yes.* It is one number and can be changed after you have played it.

**Told, built on my pick unless you object:**
- With two arrow keys held, she walks at a flatter angle, about 33 degrees and not 45, as if the ground were seen at a slant. A tap or the joystick still goes exactly where you point.
- On a street running across, a car's horn sounds 3.4 seconds ahead, where it is 2.2 now, because she needs longer to walk off that road.
- The lights on the main road change in a shorter pattern, so that she waits up to about 17 seconds, as now, and not 28.
- She sees things above and below her about 3 seconds of walking ahead, where it is 2 now.
