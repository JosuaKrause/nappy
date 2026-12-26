# curly-walrus — The fence round street works is drawn from its model · 2026-12-25

Of step 4 of the entry's order, what shuts a whole street. The seal row `works_fence`, which shuts a pedestrian street, is rendered from the approved
model: two rows of steel mesh panels from wall to wall, with orange banners and the plate STREET CLOSED, and between them the street being paved
anew. The model, its scripts and the family's recipe are in
[the model's folder](../evidence/curly-walrus-the-crash-the-fence-and-the-crane-2026-12-24/README.md), what the running game shows in
[the game's folder](../evidence/curly-walrus-the-works-fence-in-the-game-2026-12-25/README.md).

**What is built.**

- **A second row of `StreetLoop`**, beside the burst water main: its body, its moving off doors and alleys, the trees and its footprint are the main's
  mechanism unchanged. It is solid from one row of mesh to the other, 144 px along a street running across and 93 along one running up, where the
  drawing before was 48 deep.
- **A loop may have a long shadow** (`StreetLoop.Loop.shadow()`), one picture on the page of all shadows; the main has none. **Only parts that move are asked for
  their picture each frame**, which spares the main's trestles too.
- **On a street running across it is thirteen parts**: a foot of either row each, each sign whole, and the works on the ground under her. On one running up it is one.
- **Its picture in a thought and in a badge is one panel with its banner and the plate**, a scene of its own in the model's script.
- **Its family is `works-fence` of `tools/render-models.sh`**: rendered again, its four pictures are the record's to the byte.
- **Its two drawings are out**, in the archive of rejected graphics (`works-fence-2026-12-25`).

**How often it stands**, over 15 cities and 14 days each (`tests/probes/curly_walrus_ways_in_by_the_burst_main.gd` with `ROW=works_fence`), main at 96ca4feb2, the car
crash of #2797 in it, without the change and with it:

| | Drawing, 48 px | Model, 144 and 93 px |
|---|---|---|
| Fences | 239 | 195 |
| On days 1 to 3 | 118 | 108 |
| Days with one, of 210 | 132 | 112 |
| Before a house's door, days 1 to 3 · later | 6 · 18 | 17 · 0 |
| Across an alley's mouth, days 1 to 3 · later | 3 · 9 | 9 · 0 |
| In a tree's pit, a crossing street's sidewalk or another body | 0 | 0 |
| Burst mains on pedestrian streets, days 1 to 3 | 36 | 46 |
| of them before a door · an alley's mouth | 10 · 0 | 21 · 11 |
| Streets shut whole | 25,166 | 25,166 |

On every one of the 210 days as many streets are shut whole as before, and no pedestrian street that was shut is open. Where a fence is missing a burst main stands on days 1 to 3 (11 of
11, and one fence stands where a main did) and burnt-out cars from day 4 (34 of 34). Of the alleys no way leads into, 6 were cut off by fences and 4 are; of the
courtyards, 1 and none.

**Since a fallen house front lies before its house** (the record silver-moose), the same count gives 83 fences on days 1 to 3 and 115 later, on 126
days; before a door 10 and none, across a mouth 7 and none; 71 burst mains on pedestrian streets on days 1 to 3, 10 before a door and 10 across a
mouth; and the same 25,166 streets shut whole, with none open that was shut. What the days before the fourth have of it is the doors of the dealt fronts alone, which stand in other bays, so
on days 1 to 3 a main stands in 26 places where a fence did, and a fence in one where a main did. Later a front with no house to fall from gives its street to
burnt-out cars (23), a fence (8), a main (7) or a barricade (1), and 67 streets of burnt-out cars take a main (47) or a fence (20).

**Why it stands before a door on days 1 to 3 and never later.** The search moves the fence along its street to a place that leaves the ways in open, and where there is none
asks for another picture, which it moves in the same way since #2797. From day 4 on burnt-out cars, short along the street, have such a place on every street the fence has
none on. On days 1 to 3 a pedestrian street has the burst main alone for that, which is longer than the fence: a street 320 px long with its door in the middle has no place for
either, and what was drawn stands before the door. That is also why more mains do: the short drawing used to take their place. Nobody she meets goes in there.

**What it costs.** One draw call more on a street running up, and two on one running across, her stroller beside it and its shadow included, where the street is emptied.
With the day's crowd and events, beside the main road (seed 90241), it was eight more, and the old drawing twelve: whatever is sorted between two of its feet splits what is
drawn at once, and there a row of bollards, the lamps and the lights stand between all of them, on two pages of their own. So **the fence and the bollards are on the
page of the lamps and lights, `street_kit`**, and the same picture takes one more, and one fewer without a fence. People between its feet, on their own page, can still split it. The page grows by
less than the fence's own page took: 0.2 MB fewer in all. On the page of shadows it takes 0.36 MB more. The recorded walks (`test_observers`, `test_route_rig`) are unchanged.

**A test that asked nothing.** `test_street_loop_look` stood the main and the fence across the screen in both of its cases, so where the one part of a fence on a street running up is sorted was
not held, nor where the main's rows are. Both are stood on a street of either kind now, seen red with the fence's foot 100 px above and below its middle.
`test_seals` lets no pedestrian street go without a seal before day 4 any more: on the game's streets the fence fits between two end cells.

**Set aside.** The page read only on days with a fence, as the crane's is: half a megabyte is not worth a loading window, and a fence stands on more than half
of all days.

## What the player said of it

- "I see random gray barriers placed half on the street and half on the sidewalk — no clue what they are supposed to be but they raise excitement for some reason?" (PLAYTEST-13 3): it stands from wall to wall, the plate says STREET CLOSED and one sees the street paved anew behind it (`street-up-from-below.webp`); it is silent.
- "they're always horizontal even when they should be vertical. and they're all placed with an offset that makes them clip into other things" (PLAYTEST-19 1): each kind of street has a picture of its own, and it stands on no tree, fixture or body (the table above).
- "barriers are still placed in odd ways that leave gaps and overlap with other things." (PLAYTEST-22 1): it is as wide as its street, which `tests/test_seals.gd` holds on streets of every width.
- "the vertical segments look like rotated sideways sections right now." · "the corners don't have a pole that connects the orthogonal pieces together" · "it doesn't read as a fence right now" (amber-otter), of the fence round a park: here the mesh that goes away from her is modelled and seen from its end, with a post and a foot at every joint (`street-across-upper-side.webp`).
- "road construction can be randomly with and without crew" (inbox #2736 in amber-marten), of the dug-up sidewalk: the fence has no crew; the bed of sand is left clear for one. Whether it was meant for these works too is not said, and is open to their word.
- "the fence round new paving" · "looks good" (inbox #2800 in brisk-alpaca), of the model by the name the page of pictures gave it: it is in the game as approved, to the byte.
- "yes" (inbox #2869 in plush-hedgehog), to "New: the fence round street works, in the running game": the pictures from the running game are approved, and the game draws them as shown.
- "what is the barrier in the lst picture? is that a new one? it looks like an old one" (inbox #2847 in gentle-sparrow): it was the old drawing; the game draws the model now.

The review item crisp-beaver, walk past the works fence on a pedestrian street, keeps what this yes does not answer: whether
the fence should stand on every street, and what else the pedestrian streets should get. The fence stays on pedestrian streets
meanwhile, the pick open to their overturn.
