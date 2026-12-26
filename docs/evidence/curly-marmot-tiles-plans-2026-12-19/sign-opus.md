# The Opus planner on the one plan (curly-marmot)

**Signed with the changes below** (nine; point 7 asks for none). Read whole: `signed-plan.md` and `critique.md`; main's code at 0c9da89d3 and the branch of #2416 where a point turned on it. No probe was run. The bold lead of each change says whether it corrects a fault or only fills a gap.

## The six points

1. **Noise as one scale of 1.25: signed.**
   - It is my own arithmetic at a share of 0.8 for block and street alike, and a multiplication says it more plainly than a distance object.
   - "Timings and noise etc need to be scaled, too" (inbox #2361 in sunny-dolphin) holds: every noise reaches a quarter further, as the city is a quarter larger.
   - The note on the shape (inbox #2389 in jolly-otter) holds too. It lets the noise be shaped so that it suits the game, and does not ask for a shape that is not round.
   - **No noise costs more from the far sidewalk**: true of all 21 rows my table prints, on both streets. I did not print the loose dog or the rows that chase. T3's check covers every row.
   - **The food cart's 0.6 px is enough only with a way out**, change 2.
   - One row would be scaled twice, change 1.
2. **Amber 2.4 s and horn 2.9 s: signed.** My 2.16 s was wrong: I took the fastest car's speed over the added box and not the signed relation. That gives (26.4 + 240 + 28.45) / 130 = 2.27 s. The horn's need is 2.78 s and the watch 581 px.
3. **The region wall: confirmed in the code, signed.** `SealPlanner.place_hard_on()` gives each of the three bodies a disc of 32 px radius and `StreetSpread.by_bands()` puts them on the bands' middles. On a street running up the discs end at 72 and begin again at 112. A body 128 px long and 64 deep closes it, and at today's 64 px it is today's disc. Its picture has to grow with it, change 6.
4. **Step S before the flip: signed, with changes 3, 4, 5 and 7.** **The hard seal's wreck is explained and is no fault.** A hard seal stands its wrecks edge to edge across the street: 4 today, 5 on 240 px, 6 on 288. My probe measured each wreck alone. That gives exactly the figures it printed: 16 px today, 24 and 48 on a street across, 32 and 48 on one up. Between two wrecks nothing is free. There are more on the sidewalks because each seal has one or two wrecks more.
5. **The ground drawn into each tile's rectangle: signed.** My cells of 4 px were the worse idea. One gap, change 8.
6. **The order and the rows of section 7: ready to paste**, with changes 1, 2, 9 and 10. Two pairs of steps share files and cannot run side by side.

## The changes, exact text

**1. The leaf blower's loud core (a fault).** Its reach is the sidewalk's own width, read from the lattice (`_leaf_blower()`: `with_a_core(35.0, _lattice.sidewalk_px())`). It grows at G by itself, and the scale would grow it again, to 100 px on a sidewalk of 80. One row serves both kinds of street, so it needs one width.
- Section 6, noise, after "It does not scale: what chases her, the last day's explosion, a row with no noise, a deadly core, a body, a catch, a hold, the crowd's own fields." add:
> Nor the leaf blower's loud core: it reaches across the sidewalk he stands on, so it is the wider sidewalk's width asked of the lattice, 80 px.
- Section 7, azure-elk, "1, the rule", replace "A deadly core, a body, a catch and a hold are not;" with:
> A deadly core, the leaf blower's loud core (the wider sidewalk's width, 80 px), a body, a catch and a hold are not;

**2. The food cart's way out (a gap).** Replace "T3 sets it under 36 and a check holds it." with:
> T3 sets it under 36 and a check holds it. If the cost table gives no peak that keeps both its pass and the 36 px, the food cart keeps its own radii, unscaled: its loud reach is then 31.4 px at today's peak.

**3. The truck that backs into a building (a fault).** It does not stand with its nose at the curb today. Its middle is 48 px from the curb and its nose 20 px from it. After the flip it would leave 32 to 36 px at its nose, and she passes 28. Moved to the curb at today's size it would leave the wall (PLAYTEST-07 15).
- Section 5, replace "The truck that backs into a building keeps its nose at the curb." with:
> The truck that backs into a building keeps its back in the wall, and at most 27 px stay free at its nose: 20 today, 27 after the flip, with 3 px of its body still in the wall. From I, at real size, its nose is at the curb.

**4. The crowd kept off the strip is its own step, C (a gap).** It changes how people walk in today's game: they pass a parked van now, beside it toward the houses, and would turn round at it. That is one mechanism of its own, with the crowd's own measurements.
- In the row S of section 8, take out "the crowd's shut lane," and "the crowd's record of standing bodies;". Add the row:
> | **C** | **The crowd does not walk where she cannot** (section 5): a sidewalk lane whose line lies in a free strip under 28 px is shut to walkers | the crowd's record of standing bodies, `src/crowd/walker_strategy.gd`; the suites of the crowd's bodies and streets | walkers turn round at a parked van | S, W2 |
- G also waits on C. In the table of checks add:
> | C | on both fixtures no walker stands in a strip under 28 px beside a body; the crowd's floor and contacts (`tests/crowd_rig.gd`) beside main's |

**5. The wreck (a fault in the text).**
- Section 6, "A fifth more bodies a day", replace "A hard seal's wreck was stood twice as often and left 24 to 48 px; S and E2 must explain it." with:
> The hard seal's wrecks are no part of it. They stand edge to edge across the street, 4 today, 5 on 240 px and 6 on 288, and leave nothing free; the probe's 24 to 48 px are what one wreck alone leaves.
- Section 6, the line "Where", replace "everything inside blocks unchanged (801 to 816)" with:
> everything else, the road's tiles among it, nearly unchanged (801 to 816)
- Section 11, take out the line "The hard seal's wreck ... not explained."
- `tests/test_sidewalk_is_shut.gd` measures a seal by all its bodies together, never by one. Section 5, "The check", replace "every seal's body on a sidewalk" with:
> every seal by all its bodies together

**6. The region wall's picture (a gap).** Section 6, "The region wall", after "Step E2." add:
> Its picture spans the road with it, with no guard on it, as today, and it stays 64 px deep, as today, so it reaches over no alley's mouth.

**7. A body on the road stands on its lane's line (a place for it).** It is in section 5 and in S. Keep it in S: on today's streets the lane's line is the tile's middle, so nothing moves before G. Nothing to write.

**8. The ground's pictures (a gap).** Section 6, "A floor", after "so it runs on over a tile's line with no seam." add:
> Where a tile's rectangle crosses the picture's own edge it is drawn in parts, four at most. W4 counts them in its measure of the frame's time.

**9. Steps that share files (a fault in the order).**
- W2 and F both change `src/crowd/crowd.gd`. Row W2, "Waits on": `W1, F`.
- E2 and S both change `src/routes/seal_planner.gd` and `event_catalogue.gd`. Row S, "Waits on": `W3, E2, #2416`.
- Replace "After W1: W2, W3 and W4 touch different files and run side by side. E2 and S follow W3." with:
> **After W1**: W3 and W4 touch different files and run side by side; W2 joins them once F is merged. E2 follows W3, S follows E2, C follows S and W2.

**10. What G sets (a gap).** Section 7, golden-pelican, "8, row G", replace "the four widths 80, 128, 72 and 96, the amber 2.4 s." with:
> the four widths 80, 128, 72 and 96, the amber 2.4 s, the horn 2.2 and 2.9 s with its watch of 581 px, the calm multiplier 16 and the beats of 10.
- The same row's "Waits for F, W2, W3, W4, E2, S, B2, B3" gets C. So does row G of section 8.
- Section 6, "N5's contracts already read the row's radii, so they hold the scaled ones with no change": make it plain that N5 is not built either. Section 7, azure-elk, "6", becomes:
> **N2 to N7 are not built.** N0 and N1 are merged. N5's contracts read the row's own radii and so hold the scaled ones as they are.

## What I was wrong about

The amber; the cells of 4 px; keeping the noise plan's steps for a freedom nobody asked to have built; moving a vehicle after its tile is accepted; leaving the wreck unexplained; missing the region wall.

## Still open, and not a reason to wait

The time to draw the ground (W4), the day's length (T1), and why a day places a fifth more (G). The plan names the step that measures each.
