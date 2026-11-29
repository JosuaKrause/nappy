# speckled-egret — Arrows that point a way she can walk: the hooked arrow back from a barrier, the straight arrow back to the route · 2026-11-29

**The words.** "the barrier / wrong way bubble should have a reversing arrow *in the direction* the player
should return to. other places the arrows would be okay if they actually give a sensible direction"
(inbox #1830 in jolly-llama), refining the removal of every arrow (speckled-elk #1811), which removed
arrows that pointed at a point at any angle, re-aimed every tick. Fable's design
(`.claude/briefs/designs/cozy-finch-bubbles-two.md`, local to the orchestrator's checkout) is the
second of the entry's three pull requests; this builds the turn-back and back-to-the-route arrows.

**Built.** An arrow is true or it is not there: one of up, down, left or right on the screen, a way she can
walk from where she stands, read from the world and never from the way she faces; with no true
direction the bubble does not go up, and a bubble whose arrow stops being true comes down at once.
`HintWatcher.direction()` says the screen direction (zero for none) and `HintWatcher.is_over(frame)` says the
moment has passed; `HintWatch` hands the direction to `HintSigns.of()`, makes the sign again when the
direction changes and takes the bubble down when its watcher says it is over. Each arrow is one SVG
under `art/ui/` with its atlas line, drawn at rest (`hint_sign_arrow` pointing right, `hint_sign_turn`
with its head left, both 14x14) and laid in clockwise quarter turns (`SceneryDrawer.draw()` takes the
turn, the recording drawer records it, so a test holds the direction); an arrow that points left stands
left of the picture, any other sign right of it (`HintSign`, `ThoughtBubble`).

- **Turn back** carries the hooked arrow pointing away from the barrier along the street it shuts. The
  watcher keeps the barrier's tile and place beside the subject it already keeps; the street's axis is
  `CityMap.corridor_offsets()` of the barrier's tile (a tile in one corridor only), and the side is the
  sign of her place less the barrier's along it. The bubble comes down when she has left the barred street
  after standing on it, or got to the barrier's other side from the one she first pressed on. A barrier in
  a junction box (or on no street) answers no direction and the bubble does not ask; one she is pressed
  against from inside a box, a closure at the box's edge, keeps its arrow for its time, since she never left
  the street she is on.
- **Back to the route** carries the straight arrow along `StraightWalk` (new, `src/player/hints/`): the
  shortest straight walk of at most five tiles over open ground that is no carriageway off the crosswalk's
  stripes to the route's ground, a tie going to the way more against her heading. The bubble asks
  after 0.6 s off the route as before, and only with such a walk; it comes down when she is back on the
  route or no walk remains.
- **The way to the park carries no arrow**: the park tree stays as it is (tutorial-first-city, inbox #1841).

**Picks, each open to the player's overturn** (the build-first rule, inbox #1831 in dotted-raven):
- **P5:** turn back's direction from the street and her side of the barrier, not the opposite of her heading;
  the bubble's early end. **Added by the build, not in the design:** a level deadband (`TurnBackWatcher.LEVEL_PIXELS`, 12 px)
  and the side locked at the first tick of the press that had one. Without the first, a body pressed from its
  side or slid along flips the arrow with every pixel; without the second, the bubble ended itself as she
  slid past a soft seal's body on the sidewalk and was counted as a show for a flash.
- **P8:** the straight arrow on back to the route, and no bubble with no straight walk (the alternatives: the
  hooked arrow; the tree alone). She can leave the route down a carriageway and see no route bubble, only
  the crosswalk's.
- The hooked arrow is drawn in 14x14, not the design's 14x16, so a quarter turn fills the same 14-wide seat.

**Measured by the probe** (`tests/probes/woolly_owl_turn_back.gd`, day 1 on 23 generated cities): every seal body
that is approached along its street and asks answers a direction, and it points toward the route's side:
503 of the 514 mouth bodies ask against them (514 asked before this change), and the 503 all answer a
direction and all point toward the route's side. **The 11 that no longer ask** are the probe's own side-on
approaches (it walks in along the line from the nearest route tile, which for those mouths is across the
street, so her stopping place is level with the body's middle and the arrow has no side to point away from).
Whether a player ever presses a seal's body that way is not known; the bubble then does not go up.
Nothing else in the probe moved (no route tile asks, nothing asks before the stop).

**Captures** (`docs/evidence/speckled-egret-arrows-2026-11-29/README.md`): the hooked arrow against a road
closure on a street running across the screen, unchanged after she turns; against a seal's skip on a street
running up the screen, a flash (she skims it on the sidewalk); the park tree with the straight arrow back
to the route. No walk on seed 4242 pressed a vertical-street seal head-on; the suites and the probe hold it.

**Not built.** The way to the park's arrows (tutorial-first-city, inbox #1841); cross the street's arrow and the
two crosswalk pictures are the entry's next item.

**Left open.** A soft seal's body can be skimmed on a sidewalk (or the road beside it) and still press her
(the press is her circle, or the pram's, moved a few pixels along her heading), so turn back's bubble goes up for
a moment and ends at once with the arrow now level or past the barrier; it is counted as a show. Day 2's
dead end shows the turn-back bubble once she has pressed against the stall (it waits for the press on every
day): its arrow is judged for its direction.
