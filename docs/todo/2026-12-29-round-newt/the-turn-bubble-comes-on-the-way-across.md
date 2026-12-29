# The turn bubble comes on the way across

**What the player gets:** on day 1, a thought that says to turn while she still crosses the street toward the blocked
side, and not once she stands before the barriers.

**The words it rests on:** the entry's quote (inbox #3062 in amber-hedgehog).

**What stands today**, read from the code and not walked (`game/crates/hints/src/watchers/turn_here.rs`, and
`src/player/hints/turn_here_watcher.gd` in the old game). The bubble goes up once a walk, when all of this is true:

- she stands on one of the two corners **past** the crossing street, not on its crosswalk and not before it;
- on each of the two sidewalks ahead stands a body that leaves her no room, at least half of it in the picture;
- she does not already head the way the route goes on;
- she has not been past the turn or in the park on this walk.

The barriers stand close behind that corner, so by the first condition she is nearly at them when the thought comes.

**Said and decided before:**

- "so the player would cross the street first and then see that both are blocked so I would do the thought on the other side." (inbox #2688 in
  azure-sparrow). It is why the bubble waits for the far corner (the record sandy-quail-tidy-lark, which turned down
  the thought in the junction before she is across, since she has not come to the turn). **The new words move that moment forward**, to
  the crossing itself.
- "a late warning is better than a confusing or incorrect warning" (inbox #2593 in tiny-pelican). So the bubble still
  goes up only once she can see that both sidewalks are blocked, and its arrow points a way she can walk.

**Proposed, not asked for:** the bubble may go up from the moment she steps onto the crosswalk of the crossing street, heading for the
blocked side, as soon as both barriers are half in the picture; the arrow points down the street the route takes, as seen from the far
corner. The plainer alternative is the far corner's square made larger by the crosswalk's last tiles.

**Open**, for whoever builds it:

- Whether both barriers are in the picture while she is still on the crosswalk, on a phone held either way, in every city
  day 1 can draw. Where they are not, the bubble comes when they are.
- Whether what the player saw late was this bubble or *Turn back*, which goes up only when she presses against what shuts
  the street. A walk of day 1 with a player who does not stop at the corner shows which comes first.
- A player who turns by herself at the near corner must not be told; one who walks back over the crossing street on her way home
  must not either.

**It covers:** `docs/EVENTS.md`, "What each thought teaches", its line on *Turn here*.

**What is judged:** day 1, by the player: the thought comes on the way across, and she never has to touch a barrier to be told to
turn.
