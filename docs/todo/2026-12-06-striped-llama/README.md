priority: now

# striped-llama — The thought bubbles never show while she already does what they ask · filed 2026-12-06

**Where it comes from.** The player played the tutorial and said, of the use-the-crosswalk bubble (the thought bubble over her head that says "Not on the road. Let's use the crosswalk."), that it should not show while she crosses on the crosswalk, and then gave the reason, which reads as holding for every thought bubble. Both notes are in the playtest dappled-hawk. **The band `now` is a note from playing** (olive-koala 11).

**The player's words.**

- "also, when crossing the street on the zebra crossing the \"we should use the zebra crossing\" bubble shouldn't show" (inbox #2042 in dappled-hawk). **Read as:** the use-the-crosswalk bubble (`HintKind.USE_ZEBRA`) must not stand while she is on the stripes.
- "if a bubble shows when the player is doing the right thing we potentially tell them to correct in the wrong direction" (inbox #2043 in dappled-hawk). **Read as:** the reason is general, so the rule holds for every thought bubble: a bubble goes away, and does not go up, while she already does what it asks. The filer's reading of the scope; the player's note names no other bubble.

- "it shouldn't abruptly go away but after like a second obsolete bubbles can go away" (inbox #2043 in dappled-hawk). **Read as:** an obsolete bubble goes away after about a second, never abruptly.

**The facts** (the investigation, copied under `docs/evidence/striped-llama-hint-walk-probe-2026-12-06/`, with its probe; headless on three seeds, days 1 and 2, from a straight cell-to-cell walk that over-counts road touches):

- **use-the-crosswalk goes up on a road tile and then stands its whole 4 seconds.** `UseZebraWatcher` asks only on a `ROAD` tile (`use_zebra_watcher.gd:53`); the stripes are `CROSSING` tiles (`city_map.gd:1408`). The watcher has no `is_over()` (the default, `hint_watcher.gd:46`, is false), so once up it stands its time (`hint_watch.gd:185-197`) across the stripes and onto the far sidewalk. Measured: 11 steps on the road, 7 on the stripes, 22 on the sidewalk, down at 4.9 s. Whether it shows depends on whether a road tile is touched before the stripes; a rig run that entered on stripe tiles directly got none.
- **cross-the-street stands while she crosses on the stripes.** `CrossStreetWatcher` asks only while she walks along a sidewalk (`cross_street_watcher.gd:95`); its `is_over` (`:68`) fires only when the arrow's direction changes. Observed 5 steps on the stripes with it up. It also went up a second time on day 2 seed 71717 at 19.0 s, after she had crossed once.
- **walk-wide has no early end.** Once up it stands 4 s even if she has swerved wide and the amber caret has gone (not reproduced by a swerve; read from the code).
- **way-to-park's start bubble goes up whatever her heading** (day 1, seed 4400, 0.1 s to 4.1 s). It carries no arrow.
- **The chalk-mark and checkpoint-hut bubbles** go up once per mark or door without testing whether she already heads there (the hut one not reproduced).
- **The turn-back and wrong-way bubbles already end when she does the right thing** (a quarter tile walked away, or 8 px the arrow's way), and are the model.

**A doc sentence this overturns.** `docs/EVENTS.md`'s thought-bubble row says of crossing the street's bubble that "on the stripes and on the road the arrow is still true and the bubble stays up", and of the use-the-crosswalk bubble that it is "the one a step into the road shows". The first sentence is intended behaviour today; the player's note (inbox #2043 in dappled-hawk) overturns it, so the build rewrites that sentence with the code. The second stays, restricted to the step into the road.

**The design is made**: section 4 of the joint plan of the two planners, Fable and Opus, in [the plan](../2026-12-06-sunny-tapir/plan.md) (sunny-tapir's folder holds it; the record `2026-12-06-curly-puffin` says how it was made). Its first build, strictly before the others, is this entry's item.

**Item** (a bubble goes away about a second after it is obsolete, and none goes up while she already does what it asks): [bubble-down-while-she-does-it.md](bubble-down-while-she-does-it.md).
