# merry-walrus — The rules are asked a rule at a time, the line rule a piece, and a day drawn in steps places what it places whole · 2026-12-01

The third change of the game's lag item "spread one unit's draw over frames" (the player's ask is that the game is very
laggy, speckled-elk #1811; the item itself is proposed, not asked for): design steps 6 and 7, the rules in steps and the
days in steps, and the docs of step 8 with them. The records `merry-walrus-golden-penguin` and `merry-walrus-tawny-koala`
say what came before; `merry-walrus-teal-pelican` built `RouteLineRule.prepare()`. The item is deleted.

## What was built

- **The day's rules are asked a rule at a time.** `StreetInvalidation.begin_room()` answers a `RoomAsk` (a `SteppedWork`):
  one `advance()` is one rule's answer, the first refusal ends it, the room round a candidate no rule refused is worked out in
  the step of the last rule's answer, and the refusal counts are kept as the whole ask kept them. `room()` is that ask
  finished, so `EventScheduler` and `RuledRoadblockGround` are untouched. A pacing man whose beat walls a route's sidewalk is
  answered at once (`RoomAsk.answered()`, which a stand-in judge's answer uses too).
- **A rule of many questions answers in steps.** `StreetRule.begin_ask()` answers a `RuleAsk`, null by default, which means the
  rule answers whole through `allows()`. `RouteLineRule` asks a route piece a step (what stands round the piece,
  `_standing_among()`, and the flood, `_survives()`, of the next piece the candidate's reach touches); its `allows()` is that
  ask finished. A list announced between two steps changes nothing but the cost, since a rule handed a list it was not told
  reads it where it stands.
- **`last_refusal_reads_no_plan()` is gone.** `RoomAsk.was_refused_by_the_ground_alone()` carries what it carried (its one
  reader was the offer).
- **An offer's step is a step of its candidate's ask.** `RuledLocationGround._Offer` builds each candidate once, in order, and
  advances the candidate's `RoomAsk` once a step; `offer_on()` and `offer()` run the same object to its end.
- **The days.** `tests/test_unit_draw_in_steps.gd` draws two cities' days 1, 8 and 12 whole and in steps (every unit's draw worked
  out ahead one step a call in one order, then taken in another) and holds every placement's row, tile, point, facing, role and
  route equal, with guards that draws took more than one step and kept draws were used, and prints the distribution of a step's
  time as information (no wall-clock bound is held, since a slow runner would fail a test while placement is right). `probes/unit_draw_fingerprint.gd`
  gains the same second pass (`UW` lines) and fails where the two passes differ.
- **The docs.** `docs/ARCHITECTURE.md`'s listing, the events skill's `references/plan-and-excitement.md` and `docs/EVENTS.md`
  say a draw is work in steps. No hand-in is new, so `tools/test_only_members.txt` is unchanged.

## Placement is main's

`unit_draw_fingerprint.gd`'s `UF` lines (10717), `director_placement_fingerprint.gd` (2360 lines) and
`cordon_placement_fingerprint.gd` (21610) are equal on this change and on main (`ae14b0fdc`); the fingerprint's second pass,
every unit's draw worked out ahead a step a call and taken in another order, equals the first as sets of lines on all 84 days
(317696 steps, 7728 draws worked out when their turn came). `walk_rows.gd` (18 cities, 14 days, two reaches): every placement
and rule line (1605) is equal. A whole draw costs no more: `WQ all`, one unit's whole draw in microseconds (median, 99th
percentile, worst), main and the change run at the same time, not interleaved, on a busy machine: 399, 14619, 82091 on main against
406, 15008, 83341 on the change at the item's relation, and 411, 15394, 96535 against 416, 15858, 103976 at the 270 px reach
(the median and the 99th percentile within 3 percent; the worst of the second 8 percent more, one unit's worst on a busy
machine). The design's bar is 5 percent.

## Frames

Headless `--route mark,task,calm,home --invincible --no-title --frame-record --no-save`, the walk's own length, seeds and days
4242/1, 12345/3, 777/8, 4242/12 and 67/12, main (`ae14b0fdc`, a detached checkout) against the change in alternation, three
rounds, the order swapped in the second; `tools/machine-quiet.py --record` before and after every run. **The machine was
busy for every run** (1-minute load 0.2 to 0.5 per core against the bar of 0.25, one core of it the run's own Godot), recorded
beside each run; the reading before and after is in the last column. Rounds are shown as a/b/c. The frames with any
`unit_draw` are the same count on both trees (1132, 1244, 2152, 2660 and 3730 to 3742), the p50 is 0.01 ms on both.

| walk, tree | largest unit_draw frame ms | over 2 ms | over 4 ms | over 8 ms | unit_draw in all, ms | frames over 16.7 ms a minute | day start ms | load per core before-after |
|---|---|---|---|---|---|---|---|---|
| 4242/d1 main | 5.9/6.4/7.0 | 24/26/27 | 3/6/6 | 0/0/0 | 123/138/140 | 7.9/11.1/7.9 | 1470/1436/1430 | 0.292-0.517 / 0.482-0.444 / 0.254-0.247 |
| 4242/d1 change | 3.2/3.1/3.9 | 32/32/37 | 0/0/0 | 0/0/0 | 132/125/140 | 3.2/4.8/4.8 | 1497/1483/1446 | 0.517-0.398 / 0.27-0.482 / 0.247-0.225 |
| 12345/d3 main | 5.7/4.6/3.8 | 10/8/9 | 2/1/0 | 0/0/0 | 83/73/69 | 18.8/5.8/2.9 | 1219/1211/1219 | 0.398-0.386 / 0.41-0.295 / 0.237-0.279 |
| 12345/d3 change | 3.7/3.1/3.0 | 9/10/9 | 0/0/0 | 0/0/0 | 77/77/72 | 11.6/2.9/5.8 | 1229/1195/1241 | 0.386-0.367 / 0.444-0.41 / 0.279-0.312 |
| 777/d8 main | 5.6/5.5/5.7 | 5/10/6 | 1/1/1 | 0/0/0 | 110/132/124 | 2.5/2.5/14.2 | 1564/1526/1592 | 0.367-0.284 / 0.213-0.196 / 0.312-0.263 |
| 777/d8 change | 2.6/2.9/2.7 | 6/13/8 | 0/0/0 | 0/0/0 | 112/132/126 | 4.2/2.5/5 | 1652/1537/1618 | 0.284-0.277 / 0.295-0.213 / 0.272-0.304 |
| 4242/d12 main | 4.2/6.2/3.9 | 5/5/5 | 1/1/0 | 0/0/0 | 106/135/107 | 2.7/4.7/4.1 | 1223/1195/1227 | 0.277-0.284 / 0.196-0.221 / 0.304-0.305 |
| 4242/d12 change | 2.5/3.0/2.4 | 5/9/5 | 0/0/0 | 0/0/0 | 110/141/119 | 3.4/4.1/4.7 | 1241/1210/1291 | 0.284-0.333 / 0.196-0.196 / 0.305-0.243 |
| 67/d12 main | 6.7/7.9/17.3 | 20/25/25 | 4/4/8 | 0/0/3 | 189/240/256 | 1/2.9/9.6 | 1158/1139/1139 | 0.337-0.308 / 0.252-0.254 / 0.254-0.405 |
| 67/d12 change | 4.1/3.3/3.0 | 25/34/32 | 1/0/0 | 0/0/0 | 195/243/248 | 1/4.8/1.4 | 1165/1139/1144 | 0.308-0.27 / 0.221-0.252 / 0.405-0.23 |

Reading, said plainly:

- **The largest `unit_draw` frame of every walk falls**: 3.8 to 7.0 ms on main (and 17.3 ms in one round of seed 67) against 2.4 to 4.1 ms on the change.
  Frames over 4 ms, 0 to 8 a walk on main (1 to 6 on day 1, 1 on day 8, 4 to 8 on seed 67), are none on the change but one of seed 67 in round a (4.1 ms).
  Seed 67 round c on main had 3 frames over 8 ms and one over 16.7 ms; the change has none in any round.
- **Frames over 2 ms rise a little** (4242/1: 24 to 27 against 32 to 37; 67/12: 20 to 25 against 25 to 34; 777/8: 5 to 10 against 6 to 13; day 3 and day 12 are level): a step is
  a rule now, so the budget of 2 ms is filled to its end where one candidate's judging used to run a step past it, which is what the budget is for.
- **The walk's `unit_draw` in all does not move beyond run-to-run noise** (4242/1 123 to 140 ms on main against 125 to 140; 67/12 189 to 256 against 195 to 248): the same work,
  cut finer. The day's start does not move (1.2 to 1.6 s on both trees). Frames over 16.7 ms a minute (frame less rig) do not separate the trees at this machine's noise.
- **A step's time** (`tests/test_unit_draw_in_steps.gd`, 28173 steps of the twelve days, a busy machine): median 33 us, 99th percentile 1.3 ms, 99.9th percentile 2.2 ms,
  worst 24.9 ms (the line rule's first ask of a day in a probe's fresh rule, which works out its route pieces once). **CI's reading** (shard 4 of this
  pull request's run, 28173 steps): median 31 us, 99th percentile 1159 us, 99.9th percentile 1863 us, worst 23440 us. The suite prints the line and holds no bound
  (freckled-moose #914, tests that are not flaky); a bound, if one is wanted, is set from several CI runs, in a probe or here.
- **Not measured windowed**: no frame of the walks is a visible change, the machine was busy, and the brief asked for headless first; the windowed minutes of the earlier records stand.

## Mutations shown failing

Each applied alone: the line rule's ask stopping after its first piece (`test_route_line_rule.gd`, four checks: a stall both pieces
let stand is not done after the first piece, a stall the second refuses is not done after the first, it is refused in the second
step, a step on a done ask changes nothing); `RoomAsk` skipping the room round the candidate (`test_street_invalidation.gd`, one check: a candidate a plan beside it
leaves no room is not refused). Both change the whole draw and the stepped one alike, so the days' suite cannot see them; the
two rule suites hold them, as the design says.

## Turned down

- **A `RoomAsk` that runs the cheap rules in one step and stops only at the line rule**: fewer steps, but the other rules' worst single calls were 6 to 11 ms in the design's probes
  (`OneSidewalkOpenRule`, `RouteSidewalkRule`, `PacingOpeningRule`), which a step a rule bounds.
- **The line rule's pieces fetched when the ask is made**: the first ask of a day works them out (16 to 32 ms in the probes), which would make that a cost of making an ask; the
  ask fetches them in its first step instead (`prepare()` having done it at the day's start for the walk's own rule).

## Open to the player's overturn

- **The steps are cut at a rule and at a route piece**, the design's finest cut (open point 4): a finer cut inside a piece is a change inside one class.
- **The days' suite stands on real cities** (`PlacementProbeDay`), for the reason in its header: the guarantee spans the unit draw, the judge, the rules and their memos.
- **Open, the player's to judge**: whether the start's draw may shrink from two periods to one (`EventsAhead.START_DRAW_AHEAD`) now that the work is smooth. It moves where a beat near her door stands; the review item `docs/review/2026-11-28-merry-walrus.md` asks it of a run, after the pick of `merry-walrus-sunny-yak`.
