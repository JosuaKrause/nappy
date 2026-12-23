# sandy-quail, he walks toward her — Day 1's dog walker comes walking down the sidewalk she took, his dog quiet at first · 2026-12-23

The second step of sandy-quail; the turn is the first (sandy-quail-tidy-lark). The player: "I would place the dog further down" (inbox #2662), "it should be walking towards her not standing" (inbox #2688), "okay let's do the "moment later" for the dog" (inbox #2693), "yes, he keeps walking" (inbox #2697), and of the street after the turn, "up or down shouldn't really matter, no?" (inbox #2688).

**Built.** He is sent once she has turned, from the far end of his street, on the sidewalk she took. He never stops: the stop to look into the stroller is gone from the code. His dog is quiet for 2.5 s in the picture or until she is within 32 px, and it is quiet at whoever walks across his line. Quiet is no noise at all: with a warning's usual share of its noise (15 percent) a pale rim stood round him before the dog had barked, and a rim says what costs her. "I shouldn't walk in the road" stays down for the one crossing a thought sent her on, on every day.

**Measured** two ways. The running game, headless and with the day's crowd, run seed 1 (his street runs down) and seed 2 (up): the cost is the most her bar stood above empty from the thought on, on his dog's noise. And `tests/probes/sandy_quail_dog_walks_toward_her.gd`, run seeds 1 to 20 (10 streets down, 10 up), no crowd, at the game's tick, its bar never below empty: every city sent him, he was whole in the picture and thought about within a tenth of a second, and the ten cities of a direction gave the same figures.

| | down | up |
|---|---|---|
| created, px from her (probe) | 571 | 403 |
| whole in the picture (probe) | 3.1 s later, 191 px off | 2.0 s later, 151 px off |
| she walks on: beside him after (probe) | 1.6 s | 1.2 s |
| walks on: cost (game) | 17 | 17 |
| crosses 0.5 or 1.0 s after the thought (game) | 0 | 0 |
| **crosses after 1.5 s** (game) | 0 | **10** |
| stands 2 s to read, crosses (probe) | 0 | 0 |
| hugs the curb or the wall, crosses after 1.0 s (probe) | 0 | 4 |
| runs on / runs, crosses after 0.5 s (probe) | 13 / 0 | 13 / 2 |

The probe holds her camera nearer than the game showed it in these runs: on seed 2 its thought is at 143 px and the game's at 160. So its costs for crossing late are higher than the game's (crossing after 1.5 s: 8 down and 15 up; walking on 18).

She crosses straight over the road: the crosswalk behind her is 96 px back (down) or 160 (up) and the next is beyond him.

**Up is not as good as down, and nothing in the lesson makes it so.** A figure is 42 px tall and stands on its feet, so coming down the screen the whole of him shows that much later than coming up it. Whoever walks on for 1.5 s on a street running up has met him before she turns. From further off changes nothing, since she sees him at the picture's edge wherever he set out. A bark later still would come behind whoever walked past him.

**What does it, not built:** the picture reaching 42 px further ahead of her when she walks up (`Stroller`'s look-ahead). In the running game on seed 2 the thought is then at 210 px in place of 160, and crossing after 1.5 s costs nothing, as down. It moves the picture on every street of every day, so it is the player's (docs/review).

**Rejected**, each tried in the running game on seed 2, against walking on 17 and crossing after 1.5 s 10 as built. A bark at 12 px: she never comes that near on his sidewalk, so whoever walks on pays nothing. He walks 24 px a second in place of 32 with the bark at 12 px, or 20 with it at 16: the same. No bark in the first 1.2 s: 17 and 10, as built. A dog that barks at a late crosser: crossing after 1.5 s costs 19, more than walking on (17). The bark at 48 px: walking on 19, crossing after 1.0 s 1 and after 1.5 s 14. The bark at a drawn point of its beat: some who walked on passed between two barks and paid nothing. A place that follows the edge of her picture: he would come nearer the corner, over the thought to turn.

**With her coming pace** (pull request #2615, 1.35 times), by the probe's `WALK_PACE` on seeds 1 to 4 and not on that branch: beside him after 1.2 s down and 0.9 up; crossing after 1.0 s costs 2 down and 10 up (walking on 15 and 16), after 1.5 s 14 and 16. So then a second's thought is too long on a street running up.

**The crosswalk's thought** stays down while she crosses as a thought told her to, until she is past the thing, has crossed once or is more than ten tiles (a crosswalk's reach) from where the thought went up; a crossing she is on keeps it. Out of her view does not end it, since walking back to the crosswalk as told takes the thing out of view.

**Left out**, as in the entry's plan: a thought to turn on day 2, the man who shouts, the dog walker of the walk home.
