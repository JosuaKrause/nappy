# Build 2 of the tutorial's thoughts: the bubbles on sight, walked on the six seeds

Revision `43558fe78` (the probe output is the same as at `f8e6749cf`: the place she stands relative to a thing's street changes no walk). `probe-output.txt` is the whole output of `tools/test.sh probes/sunny_tapir_sight_two.gd`, unfiltered: day 1 and day 2 of
the tutorial on seeds 4400, 5152, 71717, 4431, 5165 and 71808, bare and then with the crowd and its cars stepped beside
the events. The real thought-bubble watchers (`SimulationBuilder`'s, in the order they win in) are driven by the real
`HintWatch` over a bubble that draws nothing; the view's focus is told where the camera looks each tick, as the game
tells it, and she steers where she walks, so her first step is her own. Per walk, a `WALKSCRIPT` line (the walk as a
`--walk` script), a line for each bubble going up (hint, case and the thing's row, its distance from her), becoming
obsolete, coming down and giving its show back, a `VAN` line each time what the cross-the-street thought sees of the
nearest delivery or repair van within ten tiles changes (the tile she stands on and its `pavement_inward`, whether the van
is in her view, whether a cross-the-street watcher of the probe's own, asked beside the real ones, would ask: the arrival
at the near side of the vans' street), and a `SIGHT` line each time the real `SeenThings` first offers a thing (the moment of its first sight, its case and its row), and a `SHOWS` line with each bubble's seconds. The walk is the walk to the park only.

## Day 1 on the six seeds, bare (the crowd and its cars change no bubble): first sight and the thought, side by side

Each cell is the case, the time the thing was first sighted and the time its thought went up. They are the same time in every cell: a thought goes up at its thing's first sight.

| Seed | Market stall | Dog walker | Leaf blower | Man shouting |
|---|---|---|---|---|
| 4400 | fine, far: 1.5 / 1.5 s | cross: 4.4 / 4.4 s | none | between: 16.1 / 16.1 s |
| 5152 | fine, far: 1.6 / 1.6 s | cross: 5.0 / 5.0 s | not that way: 10.9 / 10.9 s | between: 16.8 / 16.8 s |
| 71717 | fine, far: 2.1 / 2.1 s | cross: 5.0 / 5.0 s | not that way: 10.9 / 10.9 s | between: 16.5 / 16.5 s |
| 4431 | fine, far: 1.5 / 1.5 s | cross: 4.4 / 4.4 s | not that way: 12.6 / 12.6 s | keep away: 17.4 / 17.4 s (she overtakes him) |
| 5165 | fine, far: 2.1 / 2.1 s | cross: 5.0 / 5.0 s | none | between: 16.5 / 16.5 s |
| 71808 | fine, far: 1.2 / 1.2 s | cross: 4.4 / 4.4 s | none | between: 16.6 / 16.6 s |

The way-to-the-park thought goes up at 0.1 s and again at 21 to 23 s. The market stall's thought ends when the dog walker's goes
up (it is replaced, not given back: it stood its time). A thing sighted and not named in a cell was sighted and asked
nothing. **Five leaf blowers to avoid are sighted and never told**, because another thought stands or their row's once-a-run show is
spent: day 1 on 5152 (a blower sighted at 6.4 s, while the dog walker's thought stands; the 10.9 s thought is a second blower), on 4431
(the *keep away* sighting at 14.9 s is a second blower, the row having been spent at 12.6 s by the first) and on 5165 (17.2 s, while the
man shouting's stands), and day 2 on 4431 (8.6 s) and 5152 (10.1 s), both while the crash's thought stands. A cafe's tables and a chatting
mother are told or not the same way. The plan's rule that a thought that loses goes up when the column frees is build 3's.

**No cross-the-street thought stands on any of the six seeds, and none is swapped within a second (this table is from before the stand-a-second rule, which changes none of it).** On 5152, 71717 and 5165
she turns onto the stretch with a skip (a quiet solid body that leaves her no room) at 6.1 s, where the cross-the-street
thought is true; the dog walker is sighted at 4.4 to 5.0 s, earlier, and his thought asks the same move and stands.

The cause of the swap an earlier build had was not a thing still coming into view: it was `SeenThingWatcher._holds()`,
which called her "already across" by a sideways offset from the thing's line (96 px) that is also large while she is on
the street *before* the turn into the thing's street. It held the dog walker's thought for about 1.4 s, long enough for
the skip's cross-the-street thought to go up first and be taken over. She is now across only on the carriageway or on the far
sidewalk of the thing's own street (`SeenThing.street()`), and `SeenThings._crossing_answers()` reads that street's far
sidewalk, not the far sidewalk of the street she is on. The 0.5 s wait that masked it is gone.

Day 2: the food cart is *fine, with room* on all six seeds; the crash is *not that way* on all six (4 s, across the turn);
extras are *not that way* for the leaf blower (4431) and the ice cream van (5165).

## A thought stands a second before another replaces it, and the game's own run

`HintWatch.STAND_SECONDS` (1 s): a higher thought that comes to apply while a lower one has stood less than a second waits, is asked every tick and goes up when the second is over if it still holds. The hints that correct what she does this moment pre-empt at once (`HintWatcher.pre_empts()`): turn back (pressed against a barrier), back to route (the wrong way on a tutorial day) and the crosswalk (on the carriageway away from the stripes), the three highest in the watchers' order. The exclamation mark over her still wins the column over every bubble.

The probe's six seeds are unchanged by it: all 24 `SHOWS` lines (days 1 and 2, bare and with the crowd) are the same as before the rule. The one thing in them that is not first sight is day 2 on seed 4431, where the leaf blower is sighted at 10.0 s and its thought goes up at 10.4 s: the crash's thought, up since 6.3 s, is still standing.

The game's own run (its events are not the probe's) on seed 5152 had a swap the probe does not hold: a not-that-way thought for a market stall at 1.1 s, replaced at 1.3 s by the cross-the-street thought, obsolete at 1.4 s and taken down at 2.5 s. Its run log now reads `1.1 thought bubble: walk_wide/market_stall (show 1), case not_that_way`, then `5.7 ... walk_wide/dog_walker (show 1), case cross`: the cross-the-street thought waits until 2.1 s, no longer holds, and is never put up. Seeds 4400 and 71717 in the game's own run have no replacement within a second either.

## What a first sight is read from, and why a row differs from what one would expect

- **The dog walker is *cross* on all six seeds.** He comes into view from the junction where the crosswalk is (4.4 to 5.0 s).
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

## The rim at half strength, on the head

`glow-probe-output.txt` is the `WALK` and `GLOW` lines of `tools/test.sh probes/curly_puffin_sight.gd` on revision `4de7e2c35` for the six seeds (the probe's other lines, and its census seeds, are not kept). With the view's focus told, the dog walker's rim is drawn for 2.0 s on every seed, bare and with the crowd, and its net never rises above 0.0: it never reaches half strength (a net of about 3.7). The man shouting's does on three seeds: 71717 (0.9 s from 19.8 s), 5165 (1.0 s from 19.7 s) and 4431 (1.8 s from 21.1 s). With the focus not told (the `view untold` lines) the dog walker's reaches it on three seeds of three. The plan's section 6 carries these figures.

**Limit, found by the record tall-otter:** the probes kept finished things in the world where the game's tick retires them. A rim's strength here can read high, never low; not re-measured.
