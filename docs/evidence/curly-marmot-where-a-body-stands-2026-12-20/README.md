# Where a body stands across its sidewalk, main beside the branch

**Claim.** A parked vehicle and a skip stand in the middle of the sidewalk on a street running up the screen, and on
one running across it leave at most 27px behind them without reaching over the curb's line, so she can walk past on
neither; on the wider sidewalks the player chose this keeps holding, where a body 16px or so from the curb left her a
lane. What a day places, the doors, the parks and the lessons she reaches are as on main.

**Revisions.** main at `948a7ad55329e031a5a42d22ddddee5321a1926e`; here at
`fb67b42b50034d8eb70847e119bb2a563c4be254` (`refs/pull/2477/head`). The pacing rule's numbers are of
`67a404d7ab4ce5c9f8d74e2937393c624af55b04`, the branch with main's street lamps in it.

## The stills

One picture a row, main above and the branch below, on both sidewalks of a street running up and of one running
across, the game's own size in a window of 1280x720: `delivery-van.png`, `repair-van.png`, `ice-cream-van.png`,
`night-raid.png`, `skip.png`, `moving-van.png`. Seed 7132, day 2, the same two streets on both sides; the crowd and the
other events are hidden, the game's clock stands still and each row is put on the sidewalk's tile beside the curb by
the probe.

- The raid's van is the one that looks the same: it stood in the middle already, a band 88px across.
- The repair van's picture is picked by the tile its body stands on, so it can be another of its three crews.
- The food cart's four stills are the same bytes on both sides and are not kept.
- Today's streets only. No still of the player's wider streets: nothing draws them yet.

```sh
STILLS_OUT=/tmp/stills godot --path . --resolution 1280x720 res://tests/tests.tscn -- probes/curly_marmot_parked_stills.gd
```

## The numbers

- `free-beside-each-body.txt`: what each row leaves free on either side of it, by street and sidewalk, and its role, on
  today's streets and on the player's (`tools/test.sh probes/sidewalk_room.gd`). On the player's streets main takes the
  delivery van and the repair van for friction, which is put on her routes.
- `days.txt`: six cities, days 1, 2, 3, 7, 10, 11 and 14 (`tools/test.sh probes/curly_marmot_days_beside_main.gd`): how
  many of each row stand, and of the doors' bodies, the parks' tiles and the sidewalk's tiles how many she reaches
  walking with 14px of her own round her. She reaches up to 1% fewer sidewalk tiles: the ones beside a van that
  reached over the curb, between it and the houses.
- `tools/test.sh probes/grassy_beaver_lessons.gd` prints the same line on both: over 144 cities day 1's market stall and
  delivery van stand on the route in 144, the man who paces in 138.

- **The alleys, the review's count and not a probe's here**: of 2,716 mouths of through-alleys in eight cities on days 1,
  2, 3, 5, 7, 9 and 12, 21 more are shut than on main, with round corners and 1px given. Most are shut by a soft seal's
  moving van, skip or delivery van that now stands nearer the mouth on the south sidewalk. No alley is newly shut at
  both ends.

Both probes run on main with the two files and `tests/probes/placement_probe_day.gd` copied into it.

## A van in the one way a man's beat leaves her

On a route street that a man shouting paces, the rule that keeps her a way along it (`PacingOpeningRule`) counted a
body by what it charges her for, one of the two tiles of its sidewalk, and now counts it where it stands with her own
14px beside it. The same days were planned twice, once by each count, on the probe's cities
(`tests/probes/curly_marmot_days_beside_main.gd`): 30 of them, days 1, 2, 3, 5, 7, 10, 12 and 14, 240 days. The switch
between the counts and the count of refusals were in the rule for the measurement and are not kept.

- **14 placements the old count let pass are refused**: a man shouting 7 times, a delivery van 5, an ice cream truck and
  a busker once each. The old count refused 64 of its own.
- **Of 86,213 rows standing, 86,207 stand**: 5 delivery vans and one man shouting fewer, and 5 more rows stand in another
  place. No other row's count moves, and 230 of the 240 days are the same row for row. On the six cities of `days.txt`
  no day changes.
- **The lessons stand in every city** (90 of 90 on day 1, 60 of 60 on day 2), and the doors and the parks' tiles she
  reaches are the same.

## Each case fails without its line

`tools/test.sh test_sidewalk_is_shut`, one line of the branch changed at a time:

| Changed | Checks that fail | The first |
|---|---|---|
| 28px left behind a parked body in place of 27 | 10 | the delivery van on the north sidewalk, 72px wide, leaves a strip of 28px |
| the lorry left on its tile by the wall | 6 | it leaves 32px of a sidewalk of 80px |
| the parked stance not applied | 55 | the delivery van on the west sidewalk, 80px wide, leaves 38px, and she gets past 14px from the houses |
| the dawn reads the tile a body was put on in place of where it stands | 2 | a silent box in the middle of a sidewalk of 80px reads open |
| the food cart without its word that it leaves a lane | 4 | it leaves 34px and does not say so |
| one body fewer in a hard seal | 18 | the barricade leaves a strip of 34px |
| a region's wall body off its sidewalk's middle | 12 | it leaves 40px |
| no refusal on load | 6 | a pole parked on its sidewalk is let stand |

`tools/test.sh test_body_stance`, a body in the road left on its tile: 2 checks fail, a crater on the road's outer tiles.

| Changed | Suite | Checks that fail | What it prints |
|---|---|---|---|
| the pacing rule counts no body | `test_route_rules` | 4 | with him walking west a van is refused on 0 of the 8 tiles of the sidewalk he leaves open, and the same walking east |
| a corner of a block is always taken as open | `test_row_ground` | 16 | a vehicle reaching 70px is offered the tile beside a junction, where it leaves 10px of the crossing sidewalk on the game's streets and 18 or 26 on the player's |
| the room round her is half a tile more than the two bodies | `test_events_start_clearance` | 4 | a delivery van stands 27px from where she is put down on the game's streets, and 33 and 22 on the player's, where the two bodies take 36 |
