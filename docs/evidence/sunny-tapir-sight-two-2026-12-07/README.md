# Build 2 of the tutorial's thoughts: the bubbles on sight, walked on the six seeds

`probe-output.txt` is the whole output of `tools/test.sh probes/sunny_tapir_sight_two.gd`, unfiltered: day 1 and day 2 of
the tutorial on seeds 4400, 5152, 71717, 4431, 5165 and 71808, bare and then with the crowd and its cars stepped beside
the events. The real thought-bubble watchers (`SimulationBuilder`'s, in the order they win in) are driven by the real
`HintWatch` over a bubble that draws nothing; the view's focus is told where the camera looks each tick, as the game
tells it, and she steers where she walks, so her first step is her own. Per walk, a `WALKSCRIPT` line (the walk as a
`--walk` script), a line for each bubble going up (hint, case and the thing's row, its distance from her), becoming
obsolete, coming down and giving its show back, a `VAN` line each time what the cross-the-street thought sees of the
nearest delivery or repair van within ten tiles changes (the tile she stands on and its `pavement_inward`, whether the van
is in her view, whether a cross-the-street watcher of the probe's own, asked beside the real ones, would ask: the arrival
at the near side of the vans' street), and a `SHOWS` line with each bubble's seconds. The walk is the walk to the park only.

## Day 1 on the six seeds, bare (the crowd and its cars change no bubble)

| Seed | Market stall | Dog walker | Leaf blower | Man shouting |
|---|---|---|---|---|
| 4400 | fine, far 1.5 s | cross 5.8 s | none | between 16.1 s |
| 5152 | fine, far 1.6 s | cross 6.4 s | not that way 10.9 s | between 16.8 s |
| 71717 | fine, far 2.1 s | cross 6.4 s | not that way 10.9 s | between 16.5 s |
| 4431 | fine, far 1.5 s | cross 5.8 s | not that way 12.6 s | keep away 17.4 s (she overtakes him) |
| 5165 | fine, far 2.1 s | cross 6.4 s | none | between 16.5 s |
| 71808 | fine, far 1.2 s | cross 5.8 s | none | between 16.6 s |

The way-to-the-park thought goes up at 0.1 s and again at 21 to 23 s. On 5152, 71717 and 5165 she turns onto the
stretch with a skip (a quiet solid body that leaves her no room) at 6.1 s, where the cross-the-street thought is true;
the dog walker comes into view at 6.3 to 6.4 s and his thought asks the same move. The cross-the-street thought settles
for half a second (`SeenThings.FALLBACK_SECONDS`, the longest a thing takes to be sighted) before it speaks, so on
those three seeds it is never put up: his thought is the first at 6.4 s, with no 0.1 s flash before it. (Without the
settle the cross-the-street thought stood 0.1 s and was given back.)

Day 2: the food cart is *fine, with room* on all six seeds; the crash is *not that way* on all six (4 s, across the turn);
extras are *not that way* for the leaf blower (4431) and the ice cream van (5165).

## What a first sight is read from, and why a row differs from what one would expect

- **The dog walker is *cross* on all six seeds.** He comes into view from the junction where the crosswalk is (5.8 to 6.4 s).
  His field (reach 105 px) does not touch the far sidewalk, a crosswalk is near and the far sidewalk is open abreast of
  him: crossing is refused only by a body centred on the far sidewalk between where he is first heard and where he is left
  behind that leaves her no room (`FarSidewalk.FAR_ROOM`: a body's reach, `solid_reach()`, is where her centre rests
  against it, so it holds one radius already, and what is left to the curb must hold the other). The market stall on
  the far sidewalk, which leaves 4 px, stands before that stretch and does not shut it; a body that stood abreast of
  him with that little room would.
- **The leaf blower is *not that way* where her route turns off the street it stands on.** At first sight its noise
  reaches her route's line at 0.0 to 5.6 a second, under the walking decay of 6, and the street straight on is the one it
  stands on, where it is 30 to 48 px off her own sidewalk's line at 32 to 35 a second.
- **The delivery van never asks for cross the street on the six seeds.** On 4400, 4431 and 71808 at 10.1 to 10.4 s the van
  stands on her stretch and leaves 26 px of the 28 she needs; the far side is open, a crosswalk is near and the van is
  seen. She stands on the junction's corner square, whose `pavement_inward` is zero, which `CrossStreetWatcher` counts as
  already crossing. On the other seeds the van is not seen until she reaches that square. The `VAN` lines show it: at the
  near side of the vans' street the probe's own cross-the-street watcher asks only for a body on her sidewalk that is not a
  van.
- The man shouting is *between* when she meets him and *keep away* when she would overtake him.
- The glow's line (build 3) is not here.

Every case and rule is the planners' pick, open to the player's overturn (plan section 12).
