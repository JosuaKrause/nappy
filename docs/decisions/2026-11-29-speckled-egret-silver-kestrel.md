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

- **Turn back** carries the hooked arrow pointing away from the barrier along the street it shuts, and asks only
  for a head-on press: her tile is on the barred street itself and she walks along it into the barrier. The
  watcher keeps the barrier's tile and place beside the subject it already keeps; the street's axis is
  `CityMap.corridor_offsets()` of the barrier's tile (a tile in one corridor only), and the side is the sign of
  her place less the barrier's along it, which a head-on press makes the side she came by. The bubble comes down
  when her tile is off the barred street, or she got to the barrier's other side from the one she first pressed
  on. A press from the side of a body (across the street into a seal's body on its sidewalk, off its middle or
  level with it) asks nothing: where she stands along a body says only which half of it she touched, and the arrow
  would point past the barrier into the shut stretch. A barrier in a junction box, or one pressed from inside the
  box (a closure at the box's edge), asks nothing either: the barred street's other arm lies across the junction,
  and which arm she came in by is not known, so any arrow there would point across the junction at nothing.
- **Back to the route** carries the straight arrow along `StraightWalk` (new, `src/player/hints/`): the
  shortest straight walk of at most five tiles over open ground that is no carriageway off the crosswalk's
  stripes to the route's ground, a tie going to the way more against her heading. The bubble asks
  after 0.6 s off the route as before, and only with such a walk; it comes down when she is back on the
  route or no walk remains.
- **The way to the park carries no arrow**: the park tree stays as it is (tutorial-first-city, inbox #1841).

**Picks, each open to the player's overturn** (the build-first rule, inbox #1831 in dotted-raven):
- **P5:** turn back's direction from the street and her side of the barrier, not the opposite of her heading;
  the bubble's early end. **Added by the build, not in the design:** the head-on press (above), a level deadband
  (`TurnBackWatcher.LEVEL_PIXELS`, 12 px) and the side locked at the first tick of the press. The deadband keeps the
  arrow from flipping with every pixel when she is level with the barrier; the lock ends the bubble if she gets
  round to the barrier's other side. The alternative to the head-on rule is a side read from the street (the
  barred stretch's open end) so that a press from a body's side still gives an arrow along the street; the build
  gives no bubble there rather than a wrong one.
- **A show counted only for a bubble she saw** (`HintWatch.COUNTED_AFTER_SECONDS`, 1 s): a bubble its watcher takes
  down early before it has stood that long gives its show back to the ledger (`HintLedger.refund_show()`) and the run
  log says so. Pressed head-on at a seal a step from the junction it opens from, a player who turns at once leaves
  the barred street within 0.07 s of walking, and the bubble would have spent one of the lesson's three shows on
  that. The plainer alternative is every put-up counted.
- **P8:** the straight arrow on back to the route, and no bubble with no straight walk (the alternatives: the
  hooked arrow; the tree alone). She can leave the route down a carriageway and see no route bubble, only
  the crosswalk's.
- The hooked arrow is drawn in 14x14, not the design's 14x16, so a quarter turn fills the same 14-wide seat.

**Measured by the probe** (`tests/probes/woolly_owl_turn_back.gd`, day 1 on 23 generated cities): every seal body
that is approached along its street and asks answers a direction, and it points toward the route's side:
503 of the 514 mouth bodies ask against them (514 asked before this change), and the 503 all point toward the
route's side (a count that can fail: the probe compares each direction with the street direction from the body to
the nearest route tile). **The 11 that do not ask** are the bodies on a vertical street's sidewalk 4 to 5 rows past
the box (seed 10's moving van at (88, 94), for one), approached across the street from the route: the press is
from the side, so no side of the barrier can be read from her position, and a wrong arrow would be worse than none.
The probe prints each with the street's axis and the axis she was walked in along; none of the 514 stands in a
junction box. Whether a player ever presses a seal's body that way is not known; the bubble then does not go up.
Nothing else in the probe moved (no route tile asks, nothing asks before the stop). The shortest walk back from a
stop to the street's end is 0.07 s: a stop right at the box's edge.

**Captures** (`docs/evidence/speckled-egret-arrows-2026-11-29/README.md`): see its README for what each frame shows.

**Not built.** The way to the park's arrows (tutorial-first-city, inbox #1841); cross the street's arrow and the
two crosswalk pictures are the entry's next item.

**Left open.** Day 2's dead end shows the turn-back bubble once she has pressed against the stall (it waits for the press
on every day): its arrow is judged for its direction. A seal's body pressed from across the street shows no bubble.
