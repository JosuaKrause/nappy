priority: now
after: 2026-12-19-curly-marmot
after: 2026-12-14-golden-pelican

# leafy-rabbit — The wrong-way thought on a valid path says she has left the way shown · filed 2026-12-21

**The player's words** (the playtest file is `docs/playtests/2026-12-21-mossy-lark.md`, inbox #2494 in mossy-lark), said in the session chat, unprompted. Direct quote: "the "this doesn't look right" message comes up on valid paths. on valid paths (during the tutorial) the message should be a bit different. doesn't look right implies that it's wrong to go that way but really in this case it's just not going the way that was shown at the beginning".

**Read as** (the orchestrator's reading, not the player's words):
- The message is the wrong-way thought of day 1, the cloud with the park tree and the blue U-turn arrow that goes up before she has reached the park when she stands off the route the opening shot showed for a moment (`OFF_ROUTE_SECONDS`, 0.6 s) or walks that route backwards six steps or more (`BackToRouteWatcher`, `src/player/hints/back_to_route_watcher.gd`). With the arrow up it says "This doesn't look right. I'll try a different way." (`Texts.THOUGHT_WRONG_WAY`); once the arrow has come off a cloud that stands, "I should find a park." (`Texts.THOUGHT_WRONG_WAY_NO_ARROW`).
- Where the way she has taken still leads to the park (a valid path), the words say that she has left the way shown at the start, not that the way is wrong. For example, "This isn't the way I planned. I'll go back to it."; the exact words are the builder's pick, open to the player's overturn.
- The picture (the park tree, the U-turn arrow) and when the cloud goes up stay as they are; only the words change.
- Whether any day-1 way off the shown route is not valid, which would keep today's words for it, is for the builder to measure. Day 1 is sealed past its first block so that no valid route leaves the tutorial route past it (gentle-owl #1253, as `src/routes/tutorial_route.gd`'s header says), so the valid ways off the shown route may all lie in the first block, or the cloud may go up only on valid ones; the builder reads which, and a single line for every case is the plainer outcome where every case is valid.

**What it replaces.** The record cozy-swan (`tools/decisions.sh cozy-swan`, "The wrong-way thought claims no direction") built today's line as the orchestrator's pick from the player's example of the kind of thing she could say, keeping the player's word "different" (inbox #2152 in speckled-pelican). The player's new words replace that line where the way is valid; that record's reasons stay: her words claim no direction and say nothing she cannot know, and they do not echo the blocked street's thought ("The way is blocked. I'd better turn back.").

**Waits:** the `after:` lines name curly-marmot, whose steps come before the new streets, and golden-pelican, whose step G switches them on. This is the orchestrator's reading of "most important for now is getting the rectangular tiles and the new street / sidewalk design we agreed upon" (inbox #2475 in lilac-hedgehog), that nothing else is built until they are on, as the queue's other held entries read it; golden-pelican's entry holds more than G, so the lines hold the queue's print longer than the wait. If the player wants it started now, the lines go.

**The band `now`**: a note from playing, filed `now` since the player named no band.

**Items.**
1. [the-words-on-a-valid-path.md](the-words-on-a-valid-path.md)
