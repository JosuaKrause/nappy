# speckled-egret — Arrows that point a way she can walk: the hooked arrow back from a barrier, the straight arrow back to the route · 2026-11-29

**The words.** "the barrier / wrong way bubble should have a reversing arrow *in the direction* the player
should return to. other places the arrows would be okay if they actually give a sensible direction"
(inbox #1830 in jolly-llama), refining the removal of every arrow (speckled-elk #1811), which removed
arrows that pointed at a point at any angle, re-aimed every tick. Fable's design
(the design `cozy-finch-bubbles-two`, local to the orchestrator's checkout and never committed) is the
second of the entry's three pull requests; this builds the turn-back and back-to-the-route arrows.

**Built.** An arrow is true or it is not there: one of up, down, left or right on the screen, a way she can
walk from where she stands, read from the world and never from the way she faces; with no true
direction a bubble whose message is its arrow (back to the route) does not go up, the turn-back bubble goes up with the
barrier's picture and no arrow, and a bubble whose arrow stops being true comes down at once.
`HintWatcher.direction()` says the screen direction (zero for none) and `HintWatcher.is_over(frame)` says the
moment has passed; `HintWatch` hands the direction to `HintSigns.of()`, makes the sign again when the
direction changes and takes the bubble down when its watcher says it is over. Each arrow is one SVG
under `art/ui/` with its atlas line, drawn at rest (`hint_sign_arrow` pointing right, `hint_sign_turn`
with its head left, both 14x14) and laid in clockwise quarter turns (`SceneryDrawer.draw()` takes the
turn, the recording drawer records it, so a test holds the direction); an arrow that points left stands
left of the picture, any other sign right of it (`HintSign`, `ThoughtBubble`).

- **Turn back** goes up at every press (as it does on `main`) and carries the hooked arrow pointing back where one is true:
  a head-on press, in which she walks along the barrier's street toward it and stands `TurnBackWatcher.HEAD_ON_PIXELS`
  (28 px) or more from its middle along that street (a head-on stop is 36 px or more), with a way back. The way back is
  one question with its own piece, `WayBack` (`src/player/hints/way_back.gd`, handed only the `CityMap`): **where can
  she walk from here that is not another barrier.** A street is the stretch between two junction boxes and is **shut**
  when a road closure, a region wall, a hard seal or a soft seal on both sidewalks stands anywhere on it (the soft pair
  counts as shut: curly-moose #819 names the case where both sidewalks are blocked). The piece holds one fact, the last
  tile she stood on that is on a street the day has not shut, stored only when it is one; what shuts a street is written
  at dawn and never during a walk. `from()` has three answers and no other:
  - **On the barrier's own street** (a seal a tile or more into a street): the step along the street from the barrier
    toward her, when no closed tile and no other body that shuts the street lies on her row or between her and the
    junction box that way. Zero on the barrier's own row, and zero inside a closed street she reached through an alley.
  - **In the junction box the barrier stands against** (every road closure's fence and region wall stands on the
    street's first tile row): the step from the box along the street she last walked that the day has not shut, when
    that street is an arm of this box.
  - **Anywhere else**, zero: the box she walked back into from a seal, the arm she walked out along from a closure, a
    box she came into out of a shut street, a seal two rows up an arm.
  `TurnBackWatcher` keeps the press, its arming and the head-on test, hands `WayBack` her tile on every tick and
  keeps no memory of where she has been. Its arrow is decided on the tick the bubble goes up (a press that slides along a body in its 0.4 s is judged where it ends): the piece's answer for the
  barrier, when the press is head-on, and none otherwise. A bubble with an arrow comes down when the piece's answer for
  the barrier changes or goes; **where no direction is true the bubble goes up with the barrier's picture and no arrow
  and stands its time**, as `main`'s does: a press from the side of a body (across the street into a seal's body on its
  sidewalk, or a graze of a long body's end), a box with no open street walked, a box whose every other street is shut,
  a barrier on no street (the fenced park's ground).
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
  player took off the way to the park, inbox #1841), and no bubble at a junction (which drops the turn-around of
  curly-moose #819 there and goes to the player first). Where she has walked no open street that is an arm of the box (she
  came out of a shut street through an alley, or the walk began there, or every other street off the box is shut) the bubble
  goes up with the barrier's picture and no arrow, as on `main`: the player's words limit where an arrow goes and take no
  bubble away.
- **A bubble raised from a junction box comes down the tick she leaves the box by any street**, where an earlier build
  kept it up along the arm across from the barrier (which could point across a junction). It ends as a seal's bubble does,
  when she leaves the place the answer was given for.
- **The fenced park's ground raises the turn-back bubble with no arrow**, as on `main`: it is on no street, so there is no
  way back along one. 1240 of 1240 presses from open ground against its closed tiles ask, on `main`'s watcher (its file's
  code run in the probe) and on this one.
- **P5:** turn back's direction from the street and her side of the barrier, not the opposite of her heading; the bubble's
  early end. **Added by the build, not in the design:** the head-on press (above), its 28 px floor along the street
  (`TurnBackWatcher.HEAD_ON_PIXELS`, which also keeps the arrow from flipping with every pixel when she is level with the
  barrier) and the way back locked on the tick the bubble goes up, so that the bubble ends if she gets round to the barrier's
  other side. The alternative to the head-on rule is a side read from the street (the barred stretch's open end) so that a
  press from a body's side still gives an arrow along the street; the build gives the bubble with no arrow there rather
  than a wrong arrow.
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
`DayPlanner` does: closures, holds, seals, every seal and wall body on the obstruction table). Every press is asked of this build's
watcher with the real `WayBack` and, beside it, of `main`'s watcher, whose file's code the probe runs as a class (`_MainWatcher`, the
doc comments left out): for each case, the presses, those `main` asks on, those this build asks on with an arrow and without one, those
it does not ask on, and those `main` asks on that this build does not (asserted nought for every case), and those whose bubble would end on the tick it goes up (asserted nought for every case; one case slides her 10 px along the body during the press):

| case | presses | `main` asks | arrow | no arrow | none | `main` asks, this does not | ends on the tick it goes up |
|---|---|---|---|---|---|---|---|
| day-1 mouth: a seal body near the route, met from the route's side | 514 | 514 | 503 | 11 | 0 | 0 | 0 |
| box: the stand, no street walked before it | 3930 | 3930 | 0 | 3930 | 0 | 0 | 0 |
| box: in by an open street | 5955 | 5955 | 5955 | 0 | 0 | 0 | 0 |
| box: in by an open street, into a shut one and out again | 3930 | 3930 | 3930 | 0 | 0 | 0 | 0 |
| box: out of a shut street, nothing open walked | 4686 | 4686 | 0 | 4686 | 0 | 0 | 0 |
| seal or wall end: head-on, an open stretch to the box | 44598 | 44598 | 44598 | 0 | 0 | 0 | 0 |
| seal or wall end: head-on, then slid 10 px along the body during the press | 44598 | 44598 | 44598 | 0 | 0 | 0 | 0 |
| seal or wall end: another barrier stands between it and the box | 564 | 564 | 0 | 564 | 0 | 0 | 0 |
| box: every other street off the box is shut (the 819 stands, alone and with each walk out of a shut street) | 2790 | 2790 | 0 | 2790 | 0 | 0 | 0 |
| seal or wall end: the stop is within 28 px of the body's middle | 872 | 872 | 0 | 872 | 0 | 0 | 0 |
| park fence: a press against the fenced park's ground | 1240 | 1240 | 0 | 1240 | 0 | 0 | 0 |
| **all** | 113677 | 113677 | 99584 | 14093 | 0 | 0 | 0 |

**Arrows along a shut street, 0; arrows that cannot be followed, 0; arrows where no direction is true, 0**, each asserted, the shut streets
read from what the day's planners returned and never from `WayBack`. An arrow is followed by walking her body straight that way over the day's
solids to the next junction box without being held off: from a street, along her own line; from a box, along the stand's line or along any lane of
the box, since a body on one sidewalk of an open arm leaves the other lanes to walk. **Day 1's mouths**: 503 of the 514 seal bodies near the route
point toward the route's side, no route tile asks, nothing asks before the stop; the 11 that carry no arrow are bodies on a vertical street's sidewalk
pressed from across the street (no side to read), and the bubble goes up with the body's picture alone. **Every stand at a box's barrier**
(3930, a road closure's fence or a region wall's body on the first row of an arm) asks; **819 of them have no open street off the box** and the bubble
stands with no arrow, as does every walk into a box out of a shut street (4686). **The 872 ends** whose stop the probe's walk line makes within 28 px of
a body's middle (the probe walks each seal end along the line through the stance's middle) ask with no arrow, as on `main`; none is a removal.
**Found by the probe**: `CityMap.is_barred_at()` answered "crossable" for a region wall on a street that also borders the home block (held for both),
so the bubble took a street with a wall across it for open; it asks `HeldStreets.has_a_body_across()`, which also reads a **hard seal** on a street
round the home block as a barrier, so a bubble goes up at it (on `main` it never asked there, since a segment held for the home block read crossable).
The crowd has the same hole (`LaneMover._segment_is_shut()` and `CrowdPockets._shut_the_held_segments()` read a street held for the home block as open
before its other reasons, so a car is not turned away before a hard seal or a wall on one), which `is_crossable()` is left alone for: it is the queue
entry pebbly-badger, band `next`. **Seed 4242's day-1 roadworks** on h(8,6), reached through the doorstep street's h(7,6), which a skip and scaffolding pair
soft-seals on both sidewalks and so shuts, raise the bubble with the closure's picture and no arrow: no street she walked and the day has not shut is
an arm of the box. The shortest walk back from a seal's stop to the street's end is 0.07 s: a stop right at the box's edge.

**Captures** (`docs/evidence/speckled-egret-arrows-2026-11-29/README.md`): see its README for what each frame shows.

**Not built.** The way to the park's arrows (tutorial-first-city, inbox #1841); cross the street's arrow and the
two crosswalk pictures are the entry's next item.

**Left open.** Day 2's dead end shows the turn-back bubble once she has pressed against the stall (it waits for the press
on every day): its arrow is judged for its direction. A seal's body pressed from across the street shows the bubble with no arrow.
