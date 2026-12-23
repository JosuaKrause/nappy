# sandy-quail, the turn has its reason — She thinks of turning where both sidewalks ahead are blocked · 2026-12-22

The first step of sandy-quail; the dog walker is the second. The player: "there is no reason I would turn in the first place" (inbox #2662) and "after the side switch tutorial comes the turn here tutorial then the dog tutorial" (inbox #2667). On where it comes: "not that sidewalk -- the horizontal one" and "the player comes from the bottom right walking left. they will cross the street and not immediately turn upwards" (inbox #2688 in azure-sparrow).

**Built.** On day 1 she walks straight on over the crossing street where the route turns. On its far corner, on either sidewalk, both sidewalks of her own street are blocked right ahead, and there the thought comes: the barrier before her, the slim blue arrow down the street the route takes, "Both sidewalks are blocked. I'll turn here." `TutorialRoute.bend()` is the one answer to where; `TurnHereWatcher` says it only with both barriers at least half in the picture.

**Measured** on run seeds 1 to 24, no crowd, a walker who keeps to her door's side and one who crosses at the stand, at today's pace and at 1.35 times it: the thought came once on each of the 96 walks, after the stand's thought had gone. She turned at the corner; the cloud went 1.4 to 1.5 s after it came up, one second after her turn.

**Rejected.** The thought in the junction before she is across: she has not come to the turn. A crossing because her own sidewalk is blocked, and the second barrier found on the other side: an earlier reading of the player's words, corrected by them. The park's tree as the picture: the wrong way shows it.

**It belongs to the way out.** Once she has been past the turn or in the park the thought is not said again that day: a player who turns at the near corner by herself comes home down the far sidewalk onto that far corner, where the same thought with its arrow back up to the park would be false. Before the rule, a walk home played that way had it on run seeds 1 to 6, all six; with the rule, on none. The route answers whether a tile is past the turn (`TutorialRoute.Bend.is_past()`), and the watcher keeps one yes or no of it and no positions. Asking only that she heads the way she came by would not keep a player who wanders back and forth on her way home from hearing it.

**Alleys beside the turn.** On run seeds 1, 4, 5, 7, 8 and 27 she was walked with the real stroller and collision from the far corner over all the ground round the turn: every alley there is closed to her at its mouth, and no spot she can reach lacks a walk back.

**Accepted by the player** (inbox #2702), shown the clip and asked whether it is the right place and the right moment and whether the two vans on the side street's other arm stay: "lgtm".

**Open.** The sentence, the barrier's picture with the slim blue arrow, and its being a kind of thought apart from day 2's turn-around are picks, open to the player's overturn. The dog walker comes down the near sidewalk of the new street, so whoever turns on the far corner passes him across the street until the second step.
