priority: now

# quiet-bison — The thought goes up when an obstacle comes into view, and the tutorial teaches which to avoid · filed 2026-12-06

**Where it comes from.** After the player's notes on the tutorial's bubbles (sunny-tapir, the tutorial teaches that a halo is noise, and what is shown is ranked so it never floods), the walk-wide bubble ("That's loud. Let's keep our distance.") was reported to go up only once a source's warning mark over its head turns amber, which the man shouting never reaches on the tutorial walk. The player's note is in the playtest teal-gecko. **The band `now` is a note from playing** (olive-koala 11).

**The player's words.**

- "triggering a bubble at orange is way too late. the bubble / the routing decision should happen when seeing an obstacle. the tutorial should teach which obstacles to avoid and which ones are harmless. if the tutorial is reactive in showing thoughts instead of proactive it's not really helpful because the player needs to experience the failure to learn at which point it's the same as no tutorial" (inbox #2045 in teal-gecko). **Read as:**
  - the thought bubble about an obstacle goes up when the obstacle comes into view, which is where the player decides the route, and not when the warning mark over its head turns amber;
  - the tutorial teaches, for each kind of obstacle, whether to avoid it or whether it is harmless;
  - a tutorial that shows a thought only after the player has met the trouble is no tutorial, so no lesson waits on a failure.

**What it collides with** (the filer's reading of the repo; to be checked by whoever picks it up):

- The keep-your-distance bubble (walk_wide) is gated on the amber caret by `walk_wide_watcher.gd`; this entry overturns that gate for the tutorial's lesson. The gate is today's behaviour, never an agreed decision, so this is the player's recorded ask against the code (a code comment is positive; the queue is normative).
- sunny-tapir's README states, as a fact, that walk-wide needs the amber caret and so never fires for the yeller; its framing of the lesson as "reaching a player who never gets close enough for the amber caret" rests on that gate. This entry says the thought goes up on sight, which settles the question of when; sunny-tapir's design still decides what is said and how it ranks.
- striped-llama's rule that a bubble comes down while she already does what it asks holds beside it: going up early never keeps a bubble up while she already walks wide.

**Items:** [thought-goes-up-on-sight.md](thought-goes-up-on-sight.md).

**Related, different entries:** sunny-tapir (what is taught and how it is ranked) and curly-puffin (the tutorial is planned by two planners) decide the design this entry's build follows; a design of any of them must read the others. The three are filed from inbox #2040 in dappled-hawk, inbox #2041 in dappled-hawk, inbox #2045 in teal-gecko and inbox #2046 in teal-gecko.
