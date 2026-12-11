# striped-puffin — A street of the escape stands one placed event wherever the bag holds one that fits; the trucks and vans are owed to the director and are not a street's marble; the escape draws about two and a half full bags · 2026-12-04

striped-puffin's `raise-the-escape-density.md`. The player, in downy-owl (inbox #2015 in downy-owl), right
after the notes on the abduction vans: "also escape feels really empty right now -- we need more things and
less spaced out".
A re-report in part of curly-moose #803, whose record is `tools/decisions.sh lilac-marten-striped-stork`.
The player's earlier answer on how many a street holds stands, at most one placed event a street: "one per
street. fill empty in if any segment or location in the street has an event" (inbox #1185 in gentle-owl).
The player's answer on what the escape's order means, settled (inbox #2030 in leafy-yak): the order "trucks >
explosions > vans > barriers > empty" (inbox #785 in minty-lemur) is the bag's count, and they expect her to
draw a couple of full bags during the entire escape.

**Built.** (1) `MarbleDraw` does not count a row handed to the director (the escape's trucks and vans) as one of
a street's marbles: the marble is taken and owed, as often as it comes up (at most six a street,
`MarbleDrawJob.OWED_A_UNIT_AT_MOST`, a guard against a bag of nothing else, which binds about once a plan, and the
rows it refuses stay in the bag), the row is judged alone among the plans handed in and laid nowhere in the
street, and the street draws on, so it stands one placed row whenever the bag holds one that fits. Before, a truck's
marble was the street's one marble and the street stood nothing: that, and not the one empty marble, was the half of
streets with nothing. (2) `DaySpec.ESCAPE_BAGS` gains `E`, the default: 11 trucks, 8 explosions, 3 vans, 2 roadblocks
and 1 empty marble, 25 marbles, and `F`, the 36, 26, 3, 2 and 1 this pull request first built, kept to play against it.
Bags `A` to `D` are drawn by the new rule too. (3) `tests/probes/escape_winnable.gd` prints the trucks and vans owed a
plan and the distance from each placed van, roadblock and explosion to the nearest other one. (4) The test that every
bag holds as many marbles as the others is gone (trucks no longer count against a street); `tests/finale_rig.gd`
holds that an escape plan draws at least two full bags on average over the rig's four seeds (bag `F` fails it; one seed alone may draw fewer), that every street the
bag can fill stands at most one placed event, and that the default bag keeps at least one empty marble, fewer than the
roadblocks. `tests/fixtures/observed_run_log.txt` is re-recorded for the escape's plan lines.

**Why this size** (the player gave no count: the orchestrator's pick, open to the player's overturn). The whole
walk draws from one bag, filled again where it holds nothing (`ViewBag`, `docs/EVENTS.md`), and a plan draws a
marble for each of its streets (22 to 37, about 29) and one for every truck and van it owes on the way. **The count is a
plan's**: the plan holds both exits' streets and is drawn before she sets off, and her one walk runs along one chain, so
the streets of her walk draw fewer marbles than the plan does. The player's words are "her ... during the entire escape"
(inbox #2030 in leafy-yak). Bag `F` (68 marbles) is drawn 0.91 of a bag on the median seed: far from a couple. The order
is kept strict (inbox #785 in minty-lemur): the fewest marbles it allows for the vans, roadblocks and empty marble are 3, 2
and 1, with more explosions than vans and more trucks than explosions, the trucks to explosions near `F`'s 36 to 26 (11 to
8). Measured on the 24 seeds, bag `E` is drawn 48 to 80 marbles a plan, median 63: **2.5 bags on the median seed, 1.9 to
3.2 over the spread** (one seed under two, three over three). **Why two and a half and not two** (the orchestrator's
reading, open to overturn): "a couple of full bags" is read as at least two whole bags on nearly every escape, so the
median sits above two and the small cities stay near it. The smallest strict bag has 15 marbles; sizes measured are 20
marbles (8, 6, 3, 2, 1: 3.15 bags), 23 (10, 7, 3, 2, 1: 2.70), 25 (2.5) and 32 (14, 12, 3, 2, 1: 1.84); none between 25
and 32 was measured, so a bag of 30 is not known. With the order strict, the vans and roadblocks a plan draws rise with
every extra bag drawn, so this size sets the difficulty the player is asked to judge.

**What it moves in earlier records.** misty-plover's "a street that draws the truck marble stands
nothing" no longer holds: a street that draws a truck or a van owes it and draws on. polite-tapir-misty-lynx's "one
marble a street, which stands a row alone in the street or leaves it empty" holds for the placed rows:
the owed truck or van stands in no segment or location of the street, so a street still stands one placed event at
most (inbox #1185 in gentle-owl). frosty-marmot's reading that her walk meets more trucks than explosions heard does
not hold under bag `D` as measured here or under bag `E`; the player's order is the bag's counts (inbox #2030 in
leafy-yak), so it does not need to. Its own figures for bag `D` (commit dde7cc2a4: trucks 4.67 / 3.33 against
explosions 4.00 / 3.17) were taken on an older main, whose convoy siting has changed since (tall-raven, PR #1850, among
other changes), and which of those moved them is not known.

**What was measured** (plans and walks over twenty-four seeds 4242, 1, 77, 9001, 23, 5, 31337, 2024, 7, 808,
4216201080, 11, 13, 17, 19, 29, 31, 37, 41, 43, 47, 53, 59, 61, both exits, the game's plain walker, which plays no
lure; tunnel / bridge; "before" is bag `D` on main at 099bd8e78 over the same seeds, except the gap, which is the
twelve-seed figure of ed930dc44 taken on this branch with its changes reverted, since main's probe has no gap measure; every figure on the merged tree, in which main's
unmarked van drives up and sends its man, so trucks and vans are both owed to the director). The walks are far apart in
length, so every per-walk count is given beside the mean walk length and as a rate a minute walked:

| | D, before (main) | F, the first build | E, the default | G, 2 vans and 1 roadblock |
|---|---|---|---|---|
| Marbles a plan draws | not measured | 0.91 of 68 | 2.5 of 25 (48 to 80, median 63) | not measured |
| Placed explosions and roadblocks a street | 0.55 (dangers a street, vans included, as the probe prints it) | 0.96 | 0.90 | 0.90 |
| Vans owed to the director a plan (stand on no street) | in the 0.55 | 2.7 | 7.2 | 5.3 |
| Trucks owed to the director a plan | not counted | 31.4 | 26.8 | 28.8 |
| Streets standing none | 52% | 4% | 10% | 10% |
| Nearest other placed event, mean tiles | 14.0 (twelve seeds, ed930dc44) | 11.0 | 11.3 | 11.3 |
| Roadblocks placed a plan | 2.0 | 2.0 | 5.3 | 3.0 |
| Mean walk length, seconds | 23.7 / 26.0 | 38.3 / 38.8 | 23.8 / 16.5 | 26.7 / 22.6 |
| Trucks met a walk, and a minute | 1.62 / 2.58, 4.1 / 6.0 | 3.50 / 3.29, 5.5 / 5.1 | 1.08 / 0.96, 2.7 / 3.5 | 1.88 / 1.42, 4.2 / 3.8 |
| Vans met a walk, and a minute | not counted | 0.12 / 0.17, 0.2 / 0.3 | 0.50 / 0.29, 1.3 / 1.1 | 0.46 / 0.29, 1.0 / 0.8 |
| Roadblock guards met a walk, and a minute | not counted | 0.46 / 0.54, 0.7 / 0.8 | 0.79 / 0.92, 2.0 / 3.3 | 0.54 / 0.83, 1.2 / 2.2 |
| Explosions heard a walk, and a minute | 2.83 / 3.46, 7.2 / 8.0 | 5.21 / 6.38, 8.2 / 9.9 | 3.96 / 3.62, 10.0 / 13.2 | 4.08 / 4.50, 9.2 / 11.9 |
| Walks out (tunnel / bridge) | 3 of 24 / 3 of 24 | 10 of 24 / 8 of 24 | 0 of 24 / 0 of 24 | 2 of 24 / 2 of 24 |

Read as rates, bag `E` meets fewer trucks a minute than main (2.7 / 3.5 against 4.1 / 6.0) and hears more explosions
(10.0 / 13.2 against 7.2 / 8.0): the shorter walks of `E`, every one of them lost, account for part of the drop in the
counts and not for all of it.

**The cost of two and a half bags, for the player.** A bag drawn that often stands the order's vans and roadblocks
that often: the strict order puts at least 3 vans and 2 roadblocks in every bag, so a plan stands about 7.2 vans
(owed to the director) and 5.3 roadblocks, where it stood 2 and 2 on main. The plain walker (no lure) is caught on every
walk to either exit: 37 of the 48 by a roadblock's guard and 11 by a van's man, 19 of 48 within fifteen seconds. It got out of
6 of 48 on main. **This collides with two things the player said**: "make escape winnable with minimal changes (fixing
event distribution in some cheap way)" (inbox #794 in minty-lemur; the record downy-tapir), and, said of the old escape
with four events on every street, "that is why the density is so high that it's impossible to get anywhere ... we need a
fair mix" (inbox #785 in minty-lemur, statement 9). Bag `E` is what the player's words in inbox #2030 in leafy-yak
build, and a player who lures the guard off (the man posted at a roadblock band, who charges a walker coming straight
at him) is not the walker the probe measures, so a walk it loses may be one a player wins; the plan-level checks hold on
every rig seed (`tests/finale_rig.gd`: both exits stay reachable past every body and every reach). Whether the escape stays
winnable as hard as two and a half bags make it is the player's to say by playing.

**Fewer vans and roadblocks, measured and not taken.** Bag `E` with 2 vans and 1 roadblock (11, 8, 2, 1, 1: 23
marbles) stands 5.3 vans owed and 3.0 roadblocks a plan, meets 0.46 / 0.29 vans and 0.54 / 0.83 guards a walk and gets the
plain walker out of 4 of 48 walks (2 and 2), against 0 of 48 (the table's column G). It is selectable as `--escape-bag G`,
for the Review tab. It is not the pick: with one roadblock and one empty marble
the bag no longer holds fewer empty marbles than roadblocks, which the player's order "barriers > empty" (inbox #785 in
minty-lemur) asks, and it still falls short of main's 6 of 48. The bag that reaches main's walks is `F`, which
draws less than one bag, which is not what the player expects (inbox #2030 in leafy-yak).

**Trucks met and explosions heard.** Her walk meets fewer trucks than it hears explosions under bags `D`, `F` and
`E`. The player's answer (inbox #2030 in leafy-yak) is that the order is the bag's count, so this is no longer in
question: where a truck can come is the lanes', so owing more trucks or a shorter handout wait does not change it
(53 trucks owed met 4.0 / 3.1 against 6.5 / 5.5 heard; a wait of 0.10 against 0.25 met 3.5 / 3.6 against 4.3 / 5.2
heard with more crying), and the wait stays 0.25.

**Not taken.** Two marbles a street (bags of 32 and 64 marbles tried) put 1.35 placed events on a street at
7 tiles, but overturn "one per street" (inbox #1185 in gentle-owl), tripled the vans and roadblocks and
left the walker 1 and 0 of 24 walks out. No empty marble: the player called the empty marble absolutely
needed (inbox #785 in minty-lemur). One placed event a street cannot stand closer than about ten tiles.

**Open to the player.** The redraw rule and the bag `E` counts, which are the orchestrator's pick for "a couple of full
bags": 25 marbles, 11, 8, 3, 2 and 1, two and a half bags drawn a plan; the wait share left at 0.25. The alternative
the walks favour, bag `G` (`E` with 2 vans and 1 roadblock, `--escape-bag G`), trades the order's "barriers > empty" for 4 of 48 walks out
of the plain walker. `--escape-bag D` plays the lilac-marten default under the new rule, `--escape-bag F` the first
build and `--escape-bag G` the alternative.
