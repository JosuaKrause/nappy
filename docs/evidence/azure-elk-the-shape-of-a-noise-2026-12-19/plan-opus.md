# The shape of a noise's reach: the Opus plan

For the entry azure-elk, item "A noise carries along its street". Read at d49bd2c72. Nothing is built. Every number is arithmetic from `opus/noise.py` and `opus/forks.py` (outputs beside them), which read the rows of `docs/COSTS.md` and copy the game's curve and its moving field. On today's streets that copy gives the cost table's 20 px pass within 0.3 points for 22 of the 29 rows it can be compared on. The other seven: the cat (the table walks a run across, this does not), the curfew's announcement and the protest (they swell or fade, which the copy leaves out), the crash (its body lies across), the loose dog (+4.3), the market stall (-0.7) and the burnt shell (-0.6). For those seven read the change, not the level. No Godot run was made.

Names marked (new) are this plan's.

## In short

**A block counts as 8 tiles to a noise, however long it is drawn. A street counts as wide as it is.**

A noise is priced by a distance. Today that is the straight distance in px. Here it is measured on a ground where each block's 320 px count as 256, and each street's width counts in full. So:

- along a block a noise carries 5/4 as far as today; across a street exactly as far as today;
- at a corner, in a junction or in a park the same rule answers, with no special case and no jump;
- **both passes of every row come out as they are today**, at the plan's slower bar, with no radius in the catalogue changed. Only the peaks come down, by about a seventh.

The bigger city is then today's city to a noise: the blocks were stretched, and the noise with them.

## 1. The shape

**Words.** *Noise px*: the distance a noise is priced by. *Share*: what a px of block counts for, 8/10 = 0.8. *Reach*: the radius in the catalogue, now read in noise px.

**Formula.** Streets and blocks alternate along x and along y. For each axis, `N(v)` is how many noise px lie between the map's edge and `v`: a px inside a block's span adds 0.8, a px inside a street's width adds 1.

    g = ( Nx(her.x) - Nx(it.x),  Ny(her.y) - Ny(it.y) )
    distance = |g|

Her rate is today's curve at that distance, with today's radii.

**Drawing:** `opus/shape.png`, a reach of 210 (the man who shouts) on blocks of 10. Red is the new edge, dashed blue today's circle. Top: middle of a block, at a corner, in a junction. Bottom: middle of a block's own ground (a park), a thing moving east at 190 px/s, the sidewalk of a wide street. Walls, which silence most of what lies inside a block, are not cut out.

| Where he stands on his sidewalk | Heard west | Heard east |
|---|---|---|
| middle of the block | 242 px | 242 px |
| at its east end, a junction beyond | 262 | 210 |
| middle of the junction | 234 | 234 |
| today, anywhere | 210 | 210 |

Straight across, every px of the street counts in full, so the whole far sidewalk is as far from him as today. Only past the far houses' line does a px count 0.8 again.

**On a street running up**, seven tiles wide, the far sidewalk's middle is 160 px off instead of 128, and those px count in full. A wider road gets her further from a noise, which she can see.

## 2. Where there is no street

The rule asks where the two points lie on the streets' lattice, never what kind of ground the thing stands on or which way "its" street runs.

- **A junction**: both its widths are street, so a noise starts at today's reach both ways and stretches along all four blocks it runs into.
- **A park, a square, a courtyard**: block ground both ways, so the reach is 5/4 both ways, nearly round. A calm area grows by about the same, so a noise beside it spoils the same part of it. A calm area of two by two blocks has the line of a street through it; that strip counts in full, a difference of at most a fifth over its width.
- **Indoors, and on a rig's open ground**: no lattice, so plain px, as today.
- **Crossing a line**: `N` is continuous and its slope is 0.8 or 1. One px walked by her or by the thing changes the distance by at most 1 px (1.5 for the fastest thing allowed), as today. **There is nothing that can jump**, for a man pacing over a junction or a car turning a corner. A car's turn swings the ellipse of section 3 exactly as it does now.

## 3. With the shape a moving thing has

Today a moving thing's distance is `r (1 - e cos a)`: `e` comes from its speed, `a` is the angle off its heading. The same expression, on `g`:

    distance = |g| - e (g . heading)
    a standing body: g is taken from the nearest point of its body, as today

The two stretches multiply along its way and neither touches the other across it. The fire truck is heard 548 px ahead today and up to 637. This keeps the player's own ellipse (PLAYTEST-25, PLAYTEST-55) whole.

**What ends her day is not noise.** The catch, a car's strike, the distance at which a man notices her, a body and a hold stay circles or boxes in plain px.

**The crowd keeps plain px.** A walker's hum (30 px) and a car's (104 px) are tied to a body (sandy-penguin's plan, 4.3), and its step T2 sets how many there are per px of street. Stretching them would raise the sidewalk's noise floor a second time.

## 4. Who owns it, and every reader

**`NoiseGround` (new)**, data layer, beside `src/field.gd`: "how far apart two places are to a noise".

| Method | Answers | Asked by |
|---|---|---|
| `between(from, to) -> Vector2` | `g` | everything that asks whether, or how loud |
| `box_round(at, reach) -> Rect2` | the px box holding every point within `reach` | placement's coarse filters |
| `furthest(reach) -> float` | the most px that `reach` can cover from anywhere | contracts, which have no place |
| `place(from, g) -> Vector2` | the px point at `g` from `from` | the debug view's outline |

Because each axis is mapped on its own, `box_round()` and the nearest point of a rectangle are exact, not bounds.

Two implementations: `EvenGround` (new), plain px, and `BlockGround` (new), made from `StreetLattice` and one constant, `Tuning.NOISE_BLOCK_TILES` (new), what a block counts as. While that constant equals the block's length the composition root hands out `EvenGround`, so today is bit for bit today. The map answers it (`WorldMap.noise_ground()`, beside `wall_between()`), and the catalogue is handed it with its lattice. `GroundShape.field_distance()` and `field_outline()` take it as an argument. The ellipse becomes a function of `g` and a velocity, which the crowd calls with a plain difference.

| Reader | Today | Becomes |
|---|---|---|
| Her meter, the halo, the thoughts' `loudest_at()`, the far-sidewalk check, the run log's "in its field" (`EventInstance.field_at()`, `field_reaches()`) | one distance | the same one, through `between()`: nothing of theirs changes |
| **The caret's projection** (`ExcitementSource._sample_expected_landed()`) | holds the source still and slides her past it | **must ask at both projected places**: a distance that depends on place cannot be slid. The one change of logic. The walls are already asked this way |
| The skip of far sources (`FieldSpec.silent_beyond()`) | reach / 0.5 | also divided by the share |
| The debug view's fields layer, its rings | outline in px | through `place()` |
| The doubled mark's "still warning" radius (`WarningBoard`), the ground a lethal row keeps from her start (`clearance_around_her()`), the dog walker's stop, a car that left her | plain circle of the outer radius | `field_reaches()`, or `furthest()` where there is no live event |
| What a row denies (`EventPlan.denies()`, `is_loud_on()`, `reach_touches()`, `reach_box()`) | one number, the larger of body and loud reach | the body in px **or** the loud reach in noise px. The pair moves inside the plan, and callers stop passing a reach |
| Doors, masts, unused calm, a lethal row's clear ground, park spoilers, streaming, `PlanBoxes` | `field_reach()` in px | `box_round()` with a place, `furthest()` without |
| The far lane (32 px) and the way across (112 px) | loud reach against a width of street | unchanged: both lie across a street |
| The telegraph, the cat's crouch, "created outside its own field" | radii in px | `furthest()`, for rows that make a noise. **A silent row keeps its plain radii**: barricades, fences and the like have leftover radii of 40 and 120 and warn for 0.9 s; stretched they would owe 1.09 s and be refused on load |
| What walking through a row costs, so its role | along a line | the line down the middle of a block |
| The badge (`BadgeModel.heard_within`) | gap to the field's edge, used for order | unchanged in use; handed `furthest()` |
| The cost table and `M174Pass` | one open line | the mean over eight places along a block, plus a column for the far sidewalk |
| Suites | open ground | `EvenGround` by default; a fake answers `between()` |

**The telegraph's contract** stays "she can walk out the worst way", which is now along the block. Sixteen rows owe more than they warn for (seconds warned -> owed): the street musician 1.7 -> 1.97, the leaf blower 1.8 -> 1.97, the ice cream truck 2.2 -> 2.61, the curfew's announcement 2.0 -> 2.24, the patrol 1.97 -> 2.25, the night raid 3.0 -> 3.52, the protest 2.6 -> 3.12, the convoy 4.43 -> 4.99, the backing truck 3.0 -> 3.50, the firefight 6.5 -> 7.70, the cat 2.81 -> 3.14, the pigeons 1.7 -> 1.93, both poster crews 1.0 -> 1.09, the crash 0.9 -> 0.98, the burnt shell 0.7 -> 0.73. The loose dog is the tightest the other way: heard at most 175 px along a block, and created no nearer than 180.

## 5. What she learns

> "He's loud all down the block. Cross the street and you're mostly past it."

That is what she says today, and it stays true on the bigger blocks, which the player asks for: learned predictions "should be true, ie the game shouldn't suddenly change how it works" (inbox #2389 in jolly-otter). **No new cue.** The halo and the caret read the same distance as the meter, so they cannot disagree with it. A drawn edge would be the ring **cues** refuses.

What she could catch out: the same man is heard 210 to 262 px off depending on where in the block he stands. It changes by a quarter at most, gradually, over the length of a block.

## 6. The numbers

Arithmetic. A pass in points of the bar, awake, as the cost table walks it, averaged over eight places along a block of a street running across. "Today": blocks of 8, fall 6.0. The others: blocks of 10, fall 5.4. "Plan": sandy-penguin 4.4. "Shape": this plan, with the peak set so that the near pass is today's.

| Row | Peak x | Near: today | plan | shape | Far: today | plan | shape |
|---|---|---|---|---|---|---|---|
| man who shouts | 0.87 | 10.9 | 10.6 | 10.9 | 0.9 | 3.6 | 0.6 |
| street musician | 0.87 | 11.9 | 11.9 | 11.9 | -1.6 | 1.8 | -2.0 |
| leaf blower | 0.86 | 22.5 | 23.2 | 22.5 | -1.6 | 1.8 | -2.2 |
| loudspeaker | 0.87 | 14.5 | 14.2 | 14.5 | 1.3 | 4.7 | 1.0 |
| curfew's announcement | 0.86 | 73.0 | 75.3 | 73.0 | 33.5 | 47.0 | 33.6 |
| ice cream truck | 0.88 | -0.3 | -1.5 | -0.3 | -6.2 | -5.5 | -6.6 |
| protest | 0.89 | 22.9 | 21.5 | 22.1 | 11.4 | 13.6 | 10.8 |
| police patrol | 0.88 | 3.3 | 2.9 | 3.3 | -2.5 | -1.3 | -2.8 |
| unmarked van | 0.88 | 2.2 | 1.8 | 2.2 | -0.6 | -0.1 | -0.8 |
| army column | 0.86 | 29.6 | 30.4 | 29.6 | 22.3 | 25.4 | 22.2 |
| night raid | 0.89 | 36.3 | 36.2 | 36.3 | 25.9 | 29.2 | 26.3 |
| fire truck | 0.87 | 31.7 | 32.4 | 31.7 | 25.5 | 28.4 | 25.8 |
| firefight | 0.89 | 66.3 | 65.3 | 66.3 | 54.6 | 56.9 | 55.1 |
| backing truck | 0.88 | 5.5 | 4.6 | 5.5 | -5.1 | -3.4 | -5.7 |
| dog walker | 0.85 | 15.3 | 16.3 | 15.3 | 0 | 0 | 0 |
| loose dog | 0.84 | 28.0 | 28.7 | 28.0 | 0.2 | 0.5 | 0.0 |
| schoolchildren | 0.84 | 13.4 | 14.1 | 13.4 | 0 | 0 | 0 |
| street chase | 0.86 | 7.9 | 8.4 | 7.9 | 0 | 0 | 0 |
| cyclist | 0.85 | 5.4 | 5.8 | 5.4 | 0 | 0 | 0 |
| poster crews | 0.94 | -5.2 | -3.8 | -5.2 | 0 | 0 | 0 |

- **By place along the block** the near pass moves by at most 2.4 points either way (the curfew), 0.8 for the man who shouts.
- **On the wide streets running up** the far sidewalk is quieter still: the man who shouts -4.3, the musician -7.4, the protest about 4.7, the curfew 12.9. With circles kept these would be -2.4, -5.2, 7.7 and 14.8.
- **Share of a block and its street** in which he is heard on his own sidewalk: today 94%; circle kept 77%; shape 89% on a street across, 94% on one up. The dog walker: 47%, 39%, 46%, 49%.
- **Roles: none changes.** Through the middle, against the wall line of 48: the dog walker 42.7 -> 44.3, the leaf blower 52.9 -> 51.7, the protest 46.4 -> 47.0. The protest is the one set by hand: at 0.90, where its pass is today's, it is 47.9, with no room left.
- **The loud reaches move by 4 px at most**, so none crosses the far lane or the way across: the food cart 29.9 -> 29.2 (limit 32), the dog walker 97.5 -> 97.0 and the schoolchildren 108.5 -> 107.6 (limit 112). No peak crosses the fall.
- **Two special cases of the plan's 4.2**: the loose dog's is no longer needed (mean 24.1 a second against the line at 28.3). The cyclist's pinned 16.0 needs a peak of about 15.2.
- **What chases her, and the last day's explosion: peak kept as a start.** A chase lasts seconds, not blocks, so a pass is the wrong measure. The stretch alone charges up to about a tenth more at 100 px from a chaser. The step measures an escape with the real meter and lowers the peak until it costs today's.

## 7. The steps

| | Mechanism | Built on | Changes in play |
|---|---|---|---|
| **1** | **One object says how far apart two places are to a noise.** `NoiseGround`, its two implementations, the fields, the caret's projection by both places, the debug outline. Held by: the cost table unchanged; the reuse suite for the caret; on the lattice fixture of 10 counting as 8: no jump over any line, across a street as plain px, the outline equal to the distance | today, once the lanes' work has left `src/crowd/` (one override there changes its arguments) | nothing |
| **2** | **What a day places asks it**: `denies()` as body or noise, boxes, doors, masts, calm, streaming | 1 | nothing: every seed's day is the same |
| **3** | **The contracts ask it**: telegraph, crouch, creation, role; silent rows left out. The cost table gains the far sidewalk | 1 | nothing |
| **G** | the flip sets the block to 10 **and leaves a block counting as 10**, so its noise is as signed until T3 | signed plan | as signed |
| **T3** | **A block counts as 8.** That one number, the fall 5.4, the peaks and telegraphs above. Replaces the radii of 4.4 | 1 to 3, K, T2, T4 | the bigger city sounds like today's |

Steps 1 to 3 can land now. T3 is then a table of numbers, undone by one constant. T3 also measures what a day places, main against branch, and all six masts finding a place.

## 8. Weighed and set aside

- **6/5 along the street the thing stands on** (the filer's). On a block it is nearly this one (the man who shouts 10.7 near, 0.4 far, at the same peak). It needs an answer for "which street" at every junction, square and park, and its long axis flips when a thing turns. Here that question never comes up.
- **The plan's split** (14 rows x6/5 all round). The far sidewalk gets dearer, most for the curfew (33.5 -> 47.0), and 28 rows do not scale.
- **Circles kept.** Near passes cost up to 4 points more, and a quiet gap opens on every block.
- **Stretching the streets too.** Crossing would then gain her less than today.
- **A rule on the ground between the two** (count the road under the line from it to her). Good in words, but a truck on the road would be muffled ahead of itself, and the line must be cut tile by tile for each sample.
- **Sound that runs down streets and round corners.** Truest, dearest, and nobody could predict it.
- **Counting the wide road as a narrow one**, for exactly today's numbers there. A wider road that does not help is the thing she would notice.

## 9. For the player

By **board**'s rule a choice their words leave open is built on the pick and played. One fork, which **blocks no step**:

### noise-over-the-road

- **Question:** should crossing the street take her further out of a noise than it does today?
- **Context:**
  - **Your words:** "We can make the noise not travel as far over the street" (inbox #2389 in jolly-otter). "all obstacles should be routable around by eg crossing to the other side of the street" (PLAYTEST-69). On the trailer, where the leaf blower's glow came back on the far sidewalk: "teaching the wrong lesson" (olive-hedgehog).
  - **Option 1, as today.** Noise stretches along the longer blocks and keeps its reach across. From the far sidewalk the man who shouts costs about 1 point of 100, the street musician nothing, the curfew's loudspeaker 34.
  - **Option 2, the road swallows noise**: a px of road counts half again. The man who shouts is then a rest from over there (the bar falls 4), the curfew costs 13 and the protest 4 instead of 11.
  - **What it costs:** with option 2 crossing answers nearly everything, so the loud things that make her pick another street today stop doing so.
  - **Later:** either is one number, with the peaks of what drives on the road measured again. No city and no save changes.
- **My pick:** option 1. The streets running up become wider with the bigger city and already give much of option 2, so you can feel both in play.

**Told, not asked:** noises fill a block as they do now; every peak that makes a pass comes down by about a seventh, because a block takes longer to walk; people and cars on the street keep their own small hum as it is.

## What I am least sure of

1. **The chasers** (section 6): not worked out, only bounded.
2. **Placement in step 2.** "Body or noise" replaces one number in several rules. That days stay identical is reasoned, not run.
3. **The role line.** The cost through a row is taken down the middle of a block, where the stretch is greatest. It leaves the protest 1.0 under the line.
4. **Whether 210 against 262 px** for one man in two places ever feels like a trick. I think the walls and the screen hide it; only play says.
