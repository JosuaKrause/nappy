# Build 2 of the tutorial's thoughts: the bubbles on sight, walked on the six seeds

Revision `11276cc85` (the code is the same on every later head of the pull request). `probe-output.txt` is the whole output of `tools/test.sh probes/sunny_tapir_sight_two.gd`, unfiltered: day 1 and day 2 of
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
nothing (the leaf blower on 4431 turns *keep away* at 14.9 s after its thought is up, and a cafe's tables and a chatting
mother are *fine, far* or *not that way* only after another thought stands).

**No cross-the-street thought stands on any of the six seeds, and none is swapped within a second.** On 5152, 71717 and 5165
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

## The game's own run (the stills)

`STILLS.md` has the command. On seed 5152, in the game's own run (its events are not the probe's), a not-that-way thought for
a market stall goes up at 1.1 s, is replaced at 1.3 s by the cross-the-street thought, which is obsolete at 1.4 s and
taken down at 2.5 s: the higher cross-the-street watcher replacing a standing lower one by design, and not the pair the probe's
six seeds hold. It is not hidden here, and the rule of no swap within a second is not made general for it (the six seeds
hold none).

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
