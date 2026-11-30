priority: later

# brisk-squirrel — The crosswalk bubble draws a signalled crossing as zebra stripes · filed 2026-11-29

On the main road a crossing is drawn as two dotted lines, a signalled crossing, where the traffic is stopped by the light and
does not give way (`GroundTiles._crossing_variant()` picks the `CROSSING_MAIN_*` tiles), and the thought bubbles about a crosswalk
(use the crosswalk, cross the street; `HintPictures`) always show the zebra stripes (`CROSSING_V`, `CROSSING_H`). Where the nearest
crossing is a signalled one (a run log says "at a signalled crossing") the bubble does not show the crossing the street shows there.

**Proposed, not asked for.** The player's note on the crosswalk bubbles (inbox #1830 in jolly-llama) asked that they read well and
look like the street; it did not name the main road. Found by the review of the pull request that drew the crosswalk between its
curbs (speckled-egret); band `later` is the filer's proposal. The picture could take its tiles from the crossing nearest to her
(the main road's dotted tiles on the main road), or stay the zebra everywhere as a deliberate simplification, since a zebra means
traffic gives way and the main road's does not; the player's call, asked when it is picked up.
