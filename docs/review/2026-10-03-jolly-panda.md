# jolly-panda — Choose the rail or the bollards, and judge the waterfront · 2026-12-01

**What to do.** Look at the southern waterfront, where the promenade meets the water: the bulkhead
row is a sea wall a tile high, its coping at the promenade's level and its face dropping to the
water, which begins at its foot (inbox #1949 in coral-osprey), and a guard rail runs along the
coping with lanterns standing in its line. `tools/run.sh --seed 4242 --spawn edge:s --invincible` stands her at the
bridge with the promenade both sides of it, and `--spawn corner:sw` at the south-west corner, where
the rail carries on past the end of the map under the fence and the grass. Walk the promenade east
and west, and walk to a corner, watching the rail and the lanterns at the screen's edge as they come
into view.

**Where to look.** The review sheet
`docs/evidence/jolly-panda-waterfront-edge-2026-12-01/review-sheet-rail-or-bollards.png` holds
the edge before the wall, A (the guard rail, built) and B (mooring bollards every four cells, not
built), each with the same lanterns, in the same frame; the rail and the lanterns now stand on the
wall's coping, and `docs/evidence/coral-osprey-south-water-wall-2026-12-03/review-sheet-sea-wall.png` shows the
wall before and after, at the bridge and at the south-west corner. In play: whether the rail reads as a rail and the edge as
a quay, and the wall as a wall about a tile high; the lanterns' height against her and the walkers in front of them; where the rail stops at
the bridge; and whether anything along the edge appears late or breaks at the screen's edge.

**The question a run answers.** A or B: a guard rail or mooring bollards along the sea wall? You
offered either (minty-hedgehog #451), and neither changes play: both are drawn in the bulkhead row
outside the map with no body, the map is the same tile for tile, and the boundary wall at the map's
edge is what stops her either way. The rail is the built pick because it is the one that shows
that wall: a continuous rail reads as *the edge, no further*, where a row of bollards with stone
between them looks like a gap she could step through and cannot. Switching to bollards is small:
the bollard picture already drawn for the sheet
(`docs/evidence/jolly-panda-waterfront-edge-2026-12-01/option-b-mooring-bollards.svg`, one bollard
in a 128px segment) moves to `art/props/` in place of `quay_rail.svg`, `QuayRail` lays it as it lays
the rail, and the docs that name the rail are reworded; no other code changes and nothing about a
route moves. I would keep A, the rail, for the reason above. And, once the game is stable, do the
wall, the rail and the lanterns look right, or should anything about them (the wall's height, its
stone, the wet at its foot, the rail's height, their colour, the lanterns' spacing, the glass
unlit) change?

**Proposed, not asked for, each open to the player's overturn:** the wall's look (the coping, three
courses of ashlar, the wet foot) and that it is drawn from its SVG with no illustrated transfer; the
rail as the built option; the
lanterns unlit; one lantern opposite every street's axis and every block's middle; the rail and
lanterns carrying on past each end of the map.
