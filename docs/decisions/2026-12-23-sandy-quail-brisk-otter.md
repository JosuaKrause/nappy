# sandy-quail, he walks toward her — Day 1's dog walker comes walking down the sidewalk she took, his dog quiet at first · 2026-12-23

The second step of sandy-quail; the turn is the first (sandy-quail-tidy-lark). The player: "I would place the dog further down" (inbox #2662), "it should be walking towards her not standing" (inbox #2688), "okay let's do the "moment later" for the dog" (inbox #2693), "yes, he keeps walking" (inbox #2697), and of the street after the turn, "up or down shouldn't really matter, no?" (inbox #2688).

**Built.** He is sent once she has turned, from the far end of his street, on the sidewalk she took. He never stops: the stop to look into the stroller is gone from the code. His dog is quiet for 2.5 s in the picture or until she is within 32 px, and it is quiet at whoever walks across his line. Quiet is no noise at all: with a warning's usual share of its noise (15 percent) a pale rim stood round him before the dog had barked, and a rim says what costs her. "I shouldn't walk in the road" stays down for a crossing a thought sent her on, on every day.

**Measured** with `tests/probes/sandy_quail_dog_walks_toward_her.gd`, run seeds 1 to 20 (10 streets down, 10 up), no crowd. Every city sent him, the thought came on the tick he was whole in the picture, and the ten cities of a direction gave the same figures. The cost is the most her meter stood above where it was.

| | down | up |
|---|---|---|
| created, px from her | 569 | 401 |
| whole in the picture | 3.1 s later, 191 px off | 2.1 s later, 140 px off |
| she walks on: beside him after | 1.6 s | 1.2 s |
| walks on: cost | 9 | 12 |
| crosses 0.5 or 1.0 s after the thought | 0 | 0 |
| **crosses after 1.5 s** | 0 | **10** |
| stands 2 s to read, crosses | 0 | 0 |
| hugs the curb or the wall, crosses after 1.0 s | 0 | 0 |
| runs on / runs, crosses after 0.5 s | 9 / 0 | 10 / 2 |

She crosses straight over the road: the crosswalk behind her is 96 px back (down) or 160 (up) and the next is beyond him.

**Up is not as good as down, and nothing in the lesson makes it so.** A figure is 42 px tall and stands on its feet, so coming down the screen the whole of him shows that much later than coming up it. Whoever walks on for 1.5 s on a street running up has met him before she turns. Tried on the street of seed 2, which runs up (before the dog was wholly quiet), the cost of crossing after 1.5 s and of walking on: as built 12 and 14; the bark at 12 px 10 and 12; no bark in the first 1.2 s 10 and 12; he walks 24 px a second in place of 32, with the bark at 12 px, 8 and 13; 20 a second, bark at 16 px, 8 and 14. From further off changes nothing, since she sees him at the picture's edge wherever he set out. A bark later still would come behind whoever walked past him.

**What does it, not built:** the picture reaching 42 px further ahead of her when she walks up (`Stroller`'s look-ahead). Seeds 2 to 8: he is whole 190 px off (down 191), beside her after 1.6 s, and crossing after 1.5 s costs 1 to 2, as down. It moves the picture on every street of every day, so it is the player's (docs/review).

**Rejected.** A dog that barks at a late crosser: on seed 2 (the only city it was tried in) crossing after 1.0 s up cost 20, more than walking on (15). 48 px near: a crosser after 1.0 s up paid 6 (seed 2). The bark at a drawn point of its beat: some who walked on passed between two barks and paid nothing. A place that follows the edge of her picture: he would come nearer the corner, over the thought to turn.

**With her coming pace** (pull request #2615, 1.35 times), by the probe's `WALK_PACE` on seeds 1 to 4 and not on that branch: beside him after 1.2 s down and 0.9 up; crossing after 1.0 s costs 0 down and 9 up (walking on 12), after 1.5 s 10 and 12. So then a second's thought is too long on a street running up.

**Left out**, as in the entry's plan: a thought to turn on day 2, the man who shouts, the dog walker of the walk home.
