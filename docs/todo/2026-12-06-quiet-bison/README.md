priority: now
after: 2026-12-06-striped-llama

# quiet-bison — The thought goes up when an obstacle comes into view, and the tutorial teaches which to avoid · filed 2026-12-06

**Where it comes from.** After the player's notes on the tutorial's bubbles (sunny-tapir, the tutorial teaches that a halo is noise, and what is shown is ranked so it never floods), the walk-wide bubble ("That's loud. Let's keep our distance.") was reported to go up only once a source's warning mark over its head turns amber, which the man shouting never reaches on the tutorial walk. The player's note is in the playtest teal-gecko. **The band `now` is a note from playing** (olive-koala 11).

**The player's words.**

- "triggering a bubble at orange is way too late. the bubble / the routing decision should happen when seeing an obstacle. the tutorial should teach which obstacles to avoid and which ones are harmless. if the tutorial is reactive in showing thoughts instead of proactive it's not really helpful because the player needs to experience the failure to learn at which point it's the same as no tutorial" (inbox #2045 in teal-gecko). **Read as:**
  - the thought bubble about an obstacle goes up when the obstacle comes into view, which is where the player decides the route, and not when the warning mark over its head turns amber;
  - the tutorial teaches, for each kind of obstacle, whether to avoid it or whether it is harmless;
  - a tutorial that shows a thought only after the player has met the trouble is no tutorial, so no lesson waits on a failure.

**What it collides with** (the filer's reading of the repo; to be checked by whoever picks it up):

- **The amber-caret gate.** The walk-wide bubble goes up only for a source that would put the amber caret over itself for her, and the player's note overturns that gate for the tutorial's lesson:
  - the record `2026-10-24-grassy-beaver-quiet-egret`, which builds walk wide of the noise as "a source ahead of her within eight tiles whose `caret_strength()` is the amber one, not the doubled red", and the record `2026-10-24-grassy-beaver`, which has the hint fire "for whichever noise source would raise the amber caret over itself for her";
  - `docs/EVENTS.md`'s thought-bubble row, which says the noise bubble stands "beside the thing under the amber caret";
  - the header of `walk_wide_watcher.gd`, which says the bubble is "the amber caret alone", the very answer the caret draws, "so the bubble and the caret never disagree".

  The build rewrites each with the code. Where a record's reason for the gate still holds (the bubble never disagrees with the caret), the plan carries it forward or says why it goes.
- sunny-tapir's README states, as a fact, that walk-wide needs the amber caret and so never fires for the yeller; its framing of the lesson as "reaching a player who never gets close enough for the amber caret" rests on that gate. This entry says the thought goes up on sight, which settles the question of when; sunny-tapir's design still decides what is said and how it ranks.
- striped-llama's rule that a bubble comes down while she already does what it asks holds beside it: going up early never keeps a bubble up while she already walks wide.

**Items:** [thought-goes-up-on-sight.md](thought-goes-up-on-sight.md).

**Related:** the entry sunny-tapir (what is taught and how it is ranked) and the record striped-llama (when a bubble comes down) decide the design this entry's build follows: the joint plan of the two planners, Fable and Opus, in [the plan](../2026-12-06-sunny-tapir/plan.md) (the record `2026-12-06-curly-puffin` says how it was made), whose section 3 answers this entry and whose build 2 is the pull request that builds this item together with sunny-tapir's things-in-sight item. The entry stays open and is not folded into sunny-tapir: it is the player's own ask, and the build of both resolves both. The four are filed from inbox #2040 in dappled-hawk, inbox #2041 in dappled-hawk, inbox #2045 in teal-gecko and inbox #2046 in teal-gecko.
