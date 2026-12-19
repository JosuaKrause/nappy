# A noise carries along its street

**What the player gets** (the assistant's reading of the two quotes below): on the longer blocks a noise is heard as far along the street, in proportion, as it is today, and crossing the street gets her away from whatever it gets her away from today.

**The player's words it rests on:** "We can make the noise not travel as far over the street or only in a certain direction and less so in another direction" (inbox #2389 in jolly-otter); "well timings and noise etc need to be scaled, too" (inbox #2361 in sunny-dolphin).

**The plan** is [plan.md](plan.md), signed by two planners; it holds the rule, who holds it and who asks it, every reader, the numbers, what she learns and what was set aside, for builders who read nothing else. Its evidence is `docs/evidence/azure-elk-the-shape-of-a-noise-2026-12-19/`, its record `tools/decisions.sh azure-elk`. The rule in one line: on each axis apart, a px inside a block counts as a share of it (0.8 once the blocks are 10 tiles) and a px inside a street's width counts as 1, so a noise reaches further along a block and exactly as far across the street; what chases her and the last day's explosion keep their round reach.

**It is built in the steps below**, one pull request each, one fresh builder each, and replaces the split between what carries across the street and what does not in section 4.4 of `docs/todo/2026-12-14-sandy-penguin/plan.md`. N0 to N7 change nothing in play, on today's streets or after the flip to blocks of 10 (G); only T3 moves a number. Pull request #2341 (men pop out of a vehicle) is parked until step J of the golden-pelican plan and no step waits for it; it takes these steps in with its own merge of `main`. The plan's section 6 holds each step's files, checks and what must not change, and a brief reads the file lists again from `origin/main`.

**The steps, in order, and what each waits for:**

1. **N0, the cost table prints the pass from the far sidewalk.** Waits for nothing.
2. **N1, the caret asks its field at both projected places.** Waits for nothing.
3. **N2, a field is priced by the distance its map answers, at a share of 1.0** (`FieldDistance` and its two kinds, the lattice's fifth number, the three discs and the readers of the plan's table). Waits for N1 and the branch `feature-golden-pelican-lanes-and-turns` (`tuning.gd`, `street_lattice.gd`, `ground_shape.gd`, `world_map.gd`); it meets #2405 and #2385.
4. **N3, what a row denies to a route's line is its body or its noise.** Waits for N2; it meets #2385.
5. **N4, the ground a field may not reach is asked of the distance.** Waits for N3 (two files shared); it meets #2385 and #2402.
6. **N5, the contracts ask the row** (`furthest()`, `bound()`). Waits for N3; beside N4, which it meets in `test_event_manager.gd`.
7. **N6, the cost table walks a period.** Waits for N0 and N2.
8. **N7, a reach is read only where a list says** (`tools/check_reach_readers.py`, run by the lint). Waits for N4; beside N5.
9. **T3, noise on the bigger city**: the share 0.8, the bar's fall 5.4, the peaks measured row by row, the sixteen telegraphs, the dog walker's role pinned. Waits for N0 to N7, the order of the signed plan of sandy-penguin (after its K, T2 and T4, so after G). That plan's section 5 holds the same wait.

**Proposed, not asked for:** the shape of the plan, the share of 0.8, the peaks set by the plan's rule, the round reach of what chases her and of the explosion, and the order above. The plainer alternative is the sandy-penguin plan's split between what carries across the street and what does not; the rule of this plan, which the two planners made and signed, replaces both it and the filer's first proposal of 6/5 along the street for every one of the 42 rows. Two choices the player's words leave open are built on the pick and told as open to their overturn: crossing the street gets her as far out of a noise as today, and what chases her keeps its round reach (plan, section 8).

**What the plan answers.** The plan weighed a reach stretched along the street and set it aside, because a noise has no street at a junction, on a square or in a park; the plan's rule says what the shape is there, in a way she can predict, with no special case, and how it adds up with the shape a moving thing already has. The cues that show a noise (the caret, the badge at the screen's edge, the sound lines) read the same distance as the cost does.

**What is judged:** by the player, in play: that a noise feels as it does today on the bigger blocks, and that the other sidewalk is still the way round.
