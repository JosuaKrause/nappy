# striped-puffin — A street of the escape stands one placed event wherever the bag holds one that fits; the trucks are owed to the director and are not a street's marble; the escape draws about two full bags · 2026-12-04

striped-puffin's `raise-the-escape-density.md`. The player, in downy-owl (inbox #2015 in downy-owl), right
after the notes on the abduction vans: "also escape feels really empty right now -- we need more things and
less spaced out".
A re-report in part of curly-moose #803, whose record is `tools/decisions.sh lilac-marten-striped-stork`.
The player's earlier answer on how many a street holds stands, at most one placed event a street: "one per
street. fill empty in if any segment or location in the street has an event" (inbox #1185 in gentle-owl).
The player's answer on what the escape's order means (inbox #2030 in leafy-yak): the order "trucks > explosions >
vans > barriers > empty" (inbox #785 in minty-lemur) is the bag's count, and they expect her to draw a couple of
full bags during the entire escape.

**Built.** (1) `MarbleDraw` does not count a row handed to the director (the escape's trucks) as one of
a street's marbles: the marble is taken and owed, as often as it comes up (at most six a street,
`MarbleDrawJob.OWED_A_UNIT_AT_MOST`, a guard against a bag of nothing else, which binds twice in 1159 draws over
24 seeds under the default bag, and the trucks it refuses stay in the bag), the truck is judged alone
among the plans handed in and laid nowhere in the street, and the street draws on, so it stands one placed
row whenever the bag holds one that fits. Before, a truck's marble was the street's one marble and the
street stood nothing: that, and not the one empty marble, was the half of streets with nothing. (2)
`DaySpec.ESCAPE_BAGS` gains `E`, the default: 8 trucks, 6 explosions, 3 vans, 2 roadblocks and 1 empty
marble, 20 marbles, and `F`, the 36, 26, 3, 2 and 1 this pull request first built, kept to play against it. Bags `A`
to `D` are drawn by the new rule too. (3) `tests/probes/escape_winnable.gd` prints the trucks owed a plan and
the distance from each placed van, roadblock and explosion to the nearest other one. (4) The test that every
bag holds as many marbles as the others is gone (trucks no longer count against a street); `tests/finale_rig.gd`
holds that a plan draws at least two bags' worth of rows on the rig's four seeds (on average; bag `F` fails it), and that
the default bag keeps at least one empty marble, fewer than the roadblocks. `tests/fixtures/observed_run_log.txt`
is re-recorded for the escape's plan lines.

**Why this size** (the player gave no count: the orchestrator's pick, open to the player's overturn). The whole
walk draws from one bag, filled again where it holds nothing (`ViewBag`, `docs/EVENTS.md`), and a plan draws a
marble for each of its streets (a plan has 22 to 37, 29 in the middle) and one for every truck it owes on the way.
Bag `F` (68 marbles) was drawn 45 to 80 times a plan, median 56, so 0.82 of a bag: far from a couple. Two to three bags
a plan means a bag of about 20 marbles. The order is kept strict (inbox #785 in minty-lemur): the fewest marbles it
allows for the vans, roadblocks and empty marble are 3, 2 and 1, with more explosions than vans and more trucks than
explosions, the trucks to explosions near `F`'s 36 to 26 (8 to 6). Measured on the 24 seeds, a plan draws 38 to 62
marbles, 2.3 bags on the median seed, 1.9 to 3.1 over the spread (one seed under two, one over three; the draw is one
for both exits). Bags of 25 (11, 8, 3, 2, 1: 2.04 median, 1.6 low, ten seeds under two) and 23 (10, 7, 3, 2, 1: 2.17, six
seeds under two) were planned too and not walked: the vans and roadblocks a plan stands barely fall with them, and a median
at two leaves every small city under it.

**What it moves in earlier records.** misty-plover's "a street that draws the truck marble stands
nothing" no longer holds: a street that draws a truck owes it and draws on. polite-tapir-misty-lynx's "one
marble a street, which stands a row alone in the street or leaves it empty" holds for the placed rows:
the owed truck stands in no segment or location of the street, so a street still stands one event at most
(inbox #1185 in gentle-owl). frosty-marmot's reading that her walk meets more trucks than explosions
heard does not hold under bag `D` as measured here or under bag `E`; the player's order is the bag's counts
(inbox #2030 in leafy-yak), so it does not need to. Its own figures for bag `D`
(commit dde7cc2a4: trucks 4.67 / 3.33 against explosions 4.00 / 3.17) were taken on an older main, whose
convoy siting has changed since (tall-raven #1850 among other changes), and which of those moved them is
not known.

**What was measured** (plans and walks over twenty-four seeds 4242, 1, 77, 9001, 23, 5, 31337, 2024, 7, 808,
4216201080, 11, 13, 17, 19, 29, 31, 37, 41, 43, 47, 53, 59, 61, both exits, the game's plain walker, which plays no lure;
tunnel / bridge; "before" is bag `D` on main at 099bd8e78, "F" the 36, 26, 3, 2 and 1 first built here, measured over twelve seeds
for the walks):

| | D, before (main) | F, the first build | E, the default |
|---|---|---|---|
| Marbles a plan draws, bags of its size | not measured | 0.82 (45 to 80, median 56, of 68) | 2.3 (38 to 62, median 46.5, of 20) |
| Placed events a street (vans, roadblocks, explosions) | 0.55 | 0.97 | 0.92 |
| Streets standing none | 52% | 3% | 8% |
| Nearest other placed event, mean tiles | 14.0 (twelve seeds) | 10.8 | 11.3 |
| Vans and roadblocks placed a plan | 2.2 and 2.0 | 2.8 and 1.8 | 7.7 and 4.9 |
| Trucks owed to the director a plan | not counted | 28.0 | 18.6 |
| Trucks met a walk (tunnel / bridge) | 1.62 / 2.58 | 3.3 / 4.0 | 1.54 / 1.46 |
| Explosions heard a walk | 2.83 / 3.46 | 4.9 / 6.3 | 3.46 / 3.00 |
| Walks out (tunnel / bridge) | 3 of 24 / 3 of 24 | 5 of 12 / 5 of 12 | 1 of 24 / 0 of 24 |

**The cost of two bags, for the player.** A bag drawn twice stands the order's vans and roadblocks twice: the strict order
puts at least 3 vans and 2 roadblocks in every bag, so a plan of two to three bags stands about 7.7 vans and 4.9
roadblocks, where it stood 2 and 2 on main. The plain walker (no lure, the way the probe measures) is caught early on
nearly every walk (23 of 24 walks to each exit end in a hard loss, many in the first ten seconds), which is why the walks out fall from 6 of 48 on main to 1 of 48. The pull request's plan-level checks hold:
both exits stay reachable past every body and every reach on every rig seed (`tests/finale_rig.gd`), and a player who
lures the guard off is not the walker the probe measures. Whether the escape stays as hard as two bags make it is the
player's to say by playing. With the order kept strict, the vans and roadblocks a plan stands follow from how many bags it
draws, so fewer of them means fewer bags drawn, which is not what the player expects.

**Trucks met and explosions heard.** Her walk meets fewer trucks than it hears explosions under bags `D`, `F` and
`E`. The player's answer (inbox #2030 in leafy-yak) is that the order is the bag's count, so this is no longer in
question. Owing more trucks (53 a plan, 70 truck marbles of bag `F`) met 4.0 / 3.1 against 6.5 / 5.5 heard, and a
handout wait of 0.10 against 0.25 met 3.5 / 3.6 against 4.3 / 5.2 heard with more crying: the trucks she can meet are the
lanes', so the wait stays 0.25.

**Not taken.** Two marbles a street (bags of 32 and 64 marbles tried) put 1.35 placed events on a street at
7 tiles, but overturn "one per street" (inbox #1185 in gentle-owl), tripled the vans and roadblocks and
left the walker 1 and 0 of 24 walks out. No empty marble: the player called the empty marble absolutely
needed (inbox #785 in minty-lemur). One placed event a street cannot stand closer than about ten tiles.

**Open to the player.** The redraw rule and the bag `E` counts, which are the orchestrator's pick for "a couple of full
bags": 20 marbles, 8, 6, 3, 2 and 1; the wait share left at 0.25. `--escape-bag D` plays the lilac-marten default under the
new rule and `--escape-bag F` the first build.
