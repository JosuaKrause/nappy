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

- **Turn back** carries the hooked arrow pointing back, and asks only for a head-on press: she walks along the
  barrier's street toward it and stands `TurnBackWatcher.HEAD_ON_PIXELS` (28 px) or more from its middle along
  that street (a head-on stop is 36 px or more). The way back is one question with its own piece, `WayBack`
  (`src/player/hints/way_back.gd`, handed only the `CityMap`): **where can she walk from here that is not another
  barrier.** A street is the stretch between two junction boxes and is **shut** when a road closure, a region wall, a
  hard seal or a soft seal on both sidewalks stands anywhere on it. The piece holds one fact, the last tile she stood on
  that is on a street the day has not shut, and tests it against the world when it answers. `from()` has three
  answers and no other:
  - **On the barrier's own street** (a seal a tile or more into a street): the step along the street from the barrier
    toward her, when no closed tile and no other body that shuts the street lies on her row or between her and the
    junction box that way. Zero on the barrier's own row, and zero inside a closed street she reached through an alley.
  - **In the junction box the barrier stands against** (every road closure's fence and region wall stands on the
    street's first tile row): the step from the box along the street she last walked that the day has not shut, when
    that street is an arm of this box and is not shut now.
  - **Anywhere else**, zero: the box she walked back into from a seal, the arm she walked out along from a closure, a
    box she came into out of a shut street, a seal two rows up an arm.
  `TurnBackWatcher` keeps the press, its arming and the head-on test, hands `WayBack` her tile on every tick and
  keeps no memory of where she has been; its arrow is the piece's answer for the barrier she was last pressed against,
  and the bubble comes down when that answer changes or goes. A press from the side of a body (across the street into a
  seal's body on its sidewalk, off its middle or level with it, or a graze of a long body's end) asks nothing, and so does
  a press with no way back: an arrow is true or it is not there.
- **Back to the route** carries the straight arrow along `StraightWalk` (new, `src/player/hints/`): the
  shortest straight walk of at most five tiles over open ground that is no carriageway off the crosswalk's
  stripes to the route's ground, a tie going to the way more against her heading. The bubble asks
  after 0.6 s off the route as before, and only with such a walk; it comes down when she is back on the
  route or no walk remains.
- **The way to the park carries no arrow**: the park tree stays as it is (tutorial-first-city, inbox #1841).

**Picks, each open to the player's overturn** (the build-first rule, inbox #1831 in dotted-raven):
- **Back is the street she last walked that the day has not shut** (the rethink after three *not ready* verdicts;
  open to the player's overturn, inbox #1830 in jolly-llama and the build-first rule, inbox #1831 in dotted-raven). The
  alternatives: the way toward the route (a different sentence on the bubble, which would bring back a route arrow the
  player took off the way to the park, inbox #1841), and no arrow, or no bubble, at a junction (which drops the turn-around
  of curly-moose #819 there). Where she has walked no open street that is an arm of the box (she came out of a shut street
  through an alley, or the walk began there) there is no arrow and no bubble.
- **A bubble raised from a junction box comes down the tick she leaves the box by any street**, where an earlier build
  kept it up along the arm across from the barrier (which could point across a junction). It ends as a seal's bubble does,
  when she leaves the place the answer was given for.
- **A press against the fenced park's ground raises no bubble**: `CityMap.close_streets()` keeps the park's walkable ground
  closed, `main`'s watcher asks at any closed tile ahead of her, and the park is on no street, so there is no way back along
  one. Measured on 46 cities (days 8 and 12 on 23 seeds, each with a fenced park), 1240 presses from open ground against its
  closed tiles at the stand 20 px short of the face: `main`'s own `TurnBackWatcher` (its file run as a scratch class in the
  probe) asks on 1240, this one on none. A removal, open to the player's overturn; the alternative is a bubble with no
  arrow there.
- **P5:** turn back's direction from the street and her side of the barrier, not the opposite of her heading; the bubble's
  early end. **Added by the build, not in the design:** the head-on press (above), its 28 px floor along the street
  (`TurnBackWatcher.HEAD_ON_PIXELS`, which also keeps the arrow from flipping with every pixel when she is level with the
  barrier) and the way back locked at the first tick of the press, so that the bubble ends if she gets round to the barrier's
  other side. The alternative to the head-on rule is a side read from the street (the barred stretch's open end) so that a
  press from a body's side still gives an arrow along the street; the build gives no bubble there rather than a wrong one.
- **A show counted only for a bubble she saw** (`HintWatch.COUNTED_AFTER_SECONDS`, 1 s): a bubble its watcher takes
  down early before it has stood that long gives its show back to the ledger (`HintLedger.refund_show()`) and the run
  log says so. Pressed head-on at a seal a step from the junction it opens from, a player who turns at once leaves
  the barred street within 0.07 s of walking, and the bubble would have spent one of the lesson's three shows on
  that. The plainer alternative is every put-up counted.
- **P8:** the straight arrow on back to the route, and no bubble with no straight walk (the alternatives: the
  hooked arrow; the tree alone). She can leave the route down a carriageway and see no route bubble, only
  the crosswalk's.
- The hooked arrow is drawn in 14x14, not the design's 14x16, so a quarter turn fills the same 14-wide seat.

**Measured by the probe** (`tests/probes/woolly_owl_turn_back.gd`; 23 generated cities, days 1, 4, 8 and 12, each dawned the way
`DayPlanner` does: closures, holds, seals, every seal and wall body on the obstruction table). **Day 1's mouths**: 503 of the
514 seal bodies near the route ask when she is stopped against them, and the 503 all point toward the route's side; no route
tile asks, nothing asks before the stop. The 11 that do not ask are bodies on a vertical street's sidewalk pressed from across
the street (no side to read). **Boxes with a barrier against them** (a road closure's fence or a region wall's body on the first
row of an arm, 3930 stands): in by each open arm all 5955 walks ask and each arrow is that arm; in by an open arm, into each other
shut arm of the box and out again, all 3930 ask and each arrow is the open arm (the case the third review measured at 240 of
2020); begun in a shut arm with no open street walked, 4686 walks, none asks. **819 stands have no open arm at all** and stay
quiet. **Every seal and wall body that shuts its street, met in its street from each end**: 44598 ends with an open stretch to the
box and a head-on stop ask, point toward the box she came from, and the bubble is over once she is in that box; 564 ends with
another barrier between her and the box, none asks; **872 ends with an open stretch stop her within 28 px of the body's middle
(a long body's end) and stay quiet**; 1722 bodies stand against a box and are counted with the boxes. **Over all of them: arrows
along a shut street, 0; arrows that cannot be followed (her body walked straight that way over the day's solids, held off before
a box on a street, or before leaving the box onto the arm), 0**, both asserted, the shut streets read from what the day's planners
returned and never from `WayBack`. **Presses that asked on `main` and stay quiet here**: the 11 seal bodies pressed across the
street; the 4686 box walks and the 819 box stands above with no way back known; the 872 grazed ends; and the 1240 presses against
the fenced park's ground (above). **Found by the probe**: `CityMap.is_barred_at()` answered "crossable" for a region wall on a
street that also borders the home block (held for both), so the bubble took a street with a wall across it for open; it now asks
`HeldStreets.has_a_body_across()`, and the crowd's `is_crossable()` is untouched. **Day 1's roadworks are not always a bubble**:
a street holding a soft seal on both sidewalks is shut, so a road closure reached only through one (seed 4242's roadworks on
h(8,6), reached by the doorstep street's h(7,6) between the box at its west and the box at the roadworks) raises no bubble: no
street she walked and the day has not shut is an arm of the box. A headless walk of the same route on this build logs no
`turn_back`. The shortest walk back from a seal's stop to the street's end is 0.07 s: a stop right at the box's edge.

**Captures** (`docs/evidence/speckled-egret-arrows-2026-11-29/README.md`): see its README for what each frame shows.

**Not built.** The way to the park's arrows (tutorial-first-city, inbox #1841); cross the street's arrow and the
two crosswalk pictures are the entry's next item.

**Left open.** Day 2's dead end shows the turn-back bubble once she has pressed against the stall (it waits for the press
on every day): its arrow is judged for its direction. A seal's body pressed from across the street shows no bubble.
