# downy-bunny: what blocks 10 wide and 12 deep do to a day (measures, complete)

before = `6527fcf1c` (blocks 10 by 10, least 2 house rows), the merge base of the branch; now = `7bd71ac95`
(10 by 12, least 4, both the defaults there). Same seeds in both. A city of the same seed is not the same city.
The machine was shared with other agents (load 8 to 58 on 24 cores): game-time seconds are the game's own,
wall-clock and dawn milliseconds are not comparable with another day's.

| Table | Measure |
|---|---|
| `tables/m1-cities.md` | 40 cities and 200 planned days |
| `tables/m2-walked-days.md` | 60 `live` and 60 `invincible` days walked by the route rig |
| `tables/m3-density.md` | events a screen and what stands on a street, per act, 18 cities |
| `tables/m3-crowd-and-ground.md` | the crowd's load and the ground's decay, walked, days 2, 5, 9, 13 |
| `tables/m4-way.md` | a block's seconds, door to calm, day 1's lesson walk |
| `tables/m5-dawn.md` | the dawn's time |
| `tables/m6-curb.md` | vehicles and stalls at the curb |
| `tables/m7-calm.md` | one walk across a park, and the time she stays in one: main at `a743ff6cf` beside the branch after the first review |

## How to run each again

Set `W` to the folder holding two checkouts, `measure-main` (`tools/agent-setup.sh --detach 6527fcf1c measure-main`)
and `measure-blocks` (`--detach 7bd71ac95 measure-blocks`), run `tools/check.sh` in each once, and copy
`probes/zz_db_*.gd` into each `tests/probes/` (never committed). `S` is an output folder outside the repository.

- m1: `probes/cities.sh $W/measure-blocks now $S/m1` and `probes/cities.sh $W/measure-main before $S/m1`
- m2: `probes/walk_days.sh $W/measure-main $W/measure-blocks $S/m2 live "1 3 5 6 9 12" "4242 90210 1234567 77 1301"`,
  then the same with `invincible`
- m3: `probes/parts.sh $W/measure-main $W/measure-blocks $S/m3 zz_db_density "0 2 4 6 8 10 12 14 16" 2`
- m3, crowd and ground: `probes/decay.sh $W/measure-main $W/measure-blocks $S/m3 "2 9 5 13"`, `tables.py $S decay`
- m4: `DB_COUNT=6 tools/test.sh probes/zz_db_way.gd` in each, output to `$S/m4/way-{before,now}.txt`;
  `probes/door.sh $W/measure-main $W/measure-blocks $S/m4/door "1 3" "4242 90210 1234567 77 1301 2024 31337 90241"`
- m5: `probes/dawn.sh $W/measure-main $W/measure-blocks $S/m5/dawn.txt "1 5 9 12" "4242 90210 1234567 77 1301"`
- m7: `tools/test.sh probes/downy_bunny_one_walk_across.gd` in each; `probes/walk_days.sh` as in m2, `invincible`, days 3, 5 and 9
- m6: `tools/test.sh probes/sidewalk_room.gd` in each, its `SW`/`SR` lines to `$S/m6/sidewalk-{before,now}.txt`;
  `probes/parts.sh $W/measure-main $W/measure-blocks $S/m6 zz_db_curb "0 2 4 6" 2`
- tables: `python3 -I probes/tables.py $S m1` (to `m6`; `decay` too)

## Limits

- The route rig walks and never runs from a dog or a robber, so what ends a `live` day says little about a player.
  `invincible` days are for the times only.
- The rig's day-1, 3 and 5 `live`/`invincible` route starts with 4 s standing (no mark, no task), in both.

## What is real

- **The walk up the screen is longer**: a block and its street take 6.33 s for 5.63 s (+0.70 s, +12%); across is 5.97 s
  in both. Deterministic.
- **A street running up is 20% longer and holds the same number of events** (0.39/0.54/0.31/0.31 an up street in acts
  I to IV, for 0.39/0.53/0.29/0.35), since a street is three sections whatever its length (`StreetLocations`) and the
  draws are counted by section. Per 1000 px of up street that is 1.03/1.41/0.82/0.80 for 1.23/1.67/0.91/1.08. A day places
  as many events as before on 12% more map. Streets across are unchanged.
- **The dawn is about 0.3 to 0.4 s slower**: same seed and day, 32 of 40 pairs slower, median +0.32 s on 4 to 4.5 s, on a
  busy machine (15 to 42 on 24 cores).

## What is noise

- Walked days: 9 of 30 won in both sizes (`live`). The same seed lays a different city, so single runs differ by tens
  of seconds either way.
- The crowd's load and the net meter rate on every ground: within what one city differs from another.
- What passing a street's events costs, per street and per 1000 px: moves both ways between acts.
- Day 1's lesson walk in seconds (median 26.5 to 30.9 s, ranges 23.5-29.3 and 20.8-32.6, 8 seeds); its walked length is
  1752 to 1790 px.

## What a player would feel

- A little more walking: door to calm, median 53 tiles both, mean 54.1 to 55.7, longer in 17 of 40 cities, shorter in 1;
  in the game on day 3 the rig's median is 25.6 to 27.9 s. `invincible` days: home at 68 to 70 s median, calm at 31 to
  35 s (30 runs each).
- Streets running up slightly emptier: on screen at once on her route 0.63/0.81/0.51/0.57 to 0.60/0.78/0.49/0.51, the
  share of places with nothing on screen 53/44/61/59% to 54/44/62/62%. Act IV is the largest step (on her route 22 to 19
  events a day, their price 130 to 109 points).
- Nothing at the curb: every row stands at the same places across its street, with the same room beside it
  (`sidewalk_room.gd`, 140 lines identical). She squeezes past nothing she could not before, and the other way round.

## What would need a change, and whose

- Nothing for generation, calm areas or the curb. No day was found that the size makes unwinnable; the rig cannot show a
  day is fair, since it neither runs nor dodges.
- The thinner up streets: downy-bunny's own open item ("the day's length and the noise are measured on it"). Whether
  a street's sections should follow its length is a design call on the density table, the player's; no queue item
  settles it. The noise peaks are azure-elk's and nothing was changed.
- The seconds up the screen move again with coral-rabbit (she walks faster on the bigger city), which was not measured.

## The rig's own failures, seen in these runs

- It stands at a region door until it gives the leg up (3 legs before, 2 now).
- `invincible` day 9 seed 1301 now ran out of its 180 s before reaching calm (mark at 56 s, task at 152 s after 4046 px);
  before, the same seed's legs stuck at a door, so there is nothing to compare it with.
- Day 12: it does not leave the park the police are cordoning, and was shut in once in each size.
- `invincible` day 6 seed 77, now, was first cut by the rig's wall-clock quit under load and was walked again
  (`cut-*` is not in the tables).
