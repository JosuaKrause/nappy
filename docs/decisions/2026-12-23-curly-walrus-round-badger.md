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

**How often it stands**, over 15 cities and 14 days each (`tests/probes/curly_walrus_ways_in_by_the_burst_main.gd` with `ROW=works_fence`), the same tree with and
without the change, before main's roadblocks of #2849:

| | Drawing, 48 px | Model, 144 and 93 px |
|---|---|---|
| Fences | 235 | 188 |
| On days 1 to 3 | 114 | 78 |
| Days with one, of 210 | 132 | 122 |
| Before a house's door | 24 | 37 |
| Across an alley's mouth | 12 | 16 |
| In a tree's pit, a crossing street's sidewalk or another body | 0 | 0 |
| Burst water mains | 2,350 | 2,386 |
| Streets shut whole | 25,166 | 25,166 |

The 47 fences fewer stand as burst mains or burnt-out cars, so every street that was shut is shut. Of the alleys no way leads into, 6 were cut off by fences and 7
are; of the courtyards, 1 and none.

**Where it still stands before a door** (17 on days 1 to 3, where it was 6; 20 later, where it was 18). The search asks for a place that leaves the door open and takes
another quiet picture where there is none. On days 1 to 3 a pedestrian street has the burst main alone for that, which is longer: one street looked at on the southern
shore, 320 px long with its door in the middle, has no place for either, and the fence then stands before the door, as the main does by the same rule. Why the later
days' 20 are not taken by burnt-out cars is not measured. Nobody she meets goes in there.

**What it costs.** One draw call on a street running up and two on one running across where she stands beside it, its shadow included; 0.48 MB for its page and
0.36 MB more on the page of shadows, held for the whole run, less the two drawings (0.08 MB). With its shadows on its own page it was a call more. The recorded walks
(`test_observers`, `test_route_rig`) are unchanged.

**Set aside.** The page read only on days with a fence, as the crane's is: half a megabyte is not worth a loading window, and a fence stands on more than half
of all days.

## What the player said of it

- "I see random gray barriers placed half on the street and half on the sidewalk — no clue what they are supposed to be but they raise excitement for some reason?" (PLAYTEST-13 3): it stands from wall to wall, the plate says STREET CLOSED and one sees the street paved anew behind it (`street-up-from-below.webp`); it is silent.
- "they're always horizontal even when they should be vertical. and they're all placed with an offset that makes them clip into other things" (PLAYTEST-19 1): each kind of street has a picture of its own, and it stands on no tree, fixture or body (the table above).
- "barriers are still placed in odd ways that leave gaps and overlap with other things." (PLAYTEST-22 1): it is as wide as its street, which `tests/test_seals.gd` holds on streets of every width.
- "the vertical segments look like rotated sideways sections right now." · "the corners don't have a pole that connects the orthogonal pieces together" · "it doesn't read as a fence right now" (amber-otter), of the fence round a park: here the mesh that goes away from her is modelled and seen from its end, with a post and a foot at every joint (`street-across-upper-side.webp`).
- "road construction can be randomly with and without crew" (inbox #2736 in amber-marten), of the dug-up sidewalk: the fence has no crew; the bed of sand is left clear for one. Whether it was meant for these works too is not said, and is open to their word.
- "the fence round new paving" · "looks good" (inbox #2800 in brisk-alpaca), of the model by the name the page of pictures gave it: it is in the game as approved, to the byte.
- "what is the barrier in the lst picture? is that a new one? it looks like an old one" (inbox #2847 in gentle-sparrow): it was the old drawing; the game draws the model now.
