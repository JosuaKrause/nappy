# sandy-quail, he walks toward her — Day 1's dog walker comes walking down the sidewalk she took, his dog quiet at first · 2026-12-23

The second step of sandy-quail; the turn is the first (sandy-quail-tidy-lark). The player: "I would place the dog further down" (inbox #2662), "it should be walking towards her not standing" (inbox #2688), "okay let's do the "moment later" for the dog" (inbox #2693), "yes, he keeps walking" (inbox #2697).

**Built.** He is sent once she has turned, from the far end of his street, on the sidewalk she took. He never stops: the stop to look into the stroller is gone from the code. His dog is quiet for 2.5 s in the picture or until she is within 32 px, and is not loud at whoever walks across his line. "I shouldn't walk in the road" stays down for a crossing a thought sent her on, on every day.

**Measured** with `tests/probes/sandy_quail_dog_walks_toward_her.gd`, run seeds 1 to 20 (10 streets down, 10 up), no crowd, today's pace. Every city sent him, and the thought came on the tick he was whole in the picture. The cost is the most her meter stood above where it was.

| | down | up |
|---|---|---|
| created, px from her | 569 | 401 |
| whole in the picture | 3.1 s later, 191 px off | 2.1 s later, 140 px off |
| she walks on: beside him after | 1.6 s | 1.2 s |
| walks on: cost (seeds 1 to 8) | 10 to 12 | 12 to 14 |
| crosses 0.5 s after the thought | 0 | 0 |
| crosses after 1.0 s (seeds 1 to 8) | 0 | 0 to 1 |
| crosses after 1.5 s (seeds 1 to 8) | 0 to 2 | 11 to 12 |
| stands 2 s to read, crosses | 0 | 0 |
| hugs the curb or the wall, crosses after 1.0 s | 0 | 0 to 1 |
| runs on / runs, crosses after 0.5 s (seeds 1 to 8) | 10 / 0 | 11 / 3 to 4 |

The figures marked seeds 1 to 8 are with the first bark at its loudest; the others were taken before it and no bark had fallen by then or none reached her. She crosses straight over the road: the crosswalk behind her is 96 px back (down) or 160 (up) and the next is beyond him.

**Rejected.** A dog that barks at a late crosser: crossing after 1.0 s on a street running up then cost 20, more than walking on (15). 48 px near: a crosser after 1.0 s up pays 6. The bark at a drawn point of its beat: some who walked on passed between two barks and paid nothing. A place that follows the edge of her picture: he would come nearer the corner, over the thought to turn.

**Open.** On a street running up she has 1.2 s from seeing him to being beside him, 1.6 running down; whoever takes 1.5 s to start up the street has met him. Whether the first walk always goes down is the player's (docs/review). With her new pace (pull request #2615, 1.35 times) both times shorten to about 0.9 and 1.2 s by the arithmetic; not measured on its branch.
