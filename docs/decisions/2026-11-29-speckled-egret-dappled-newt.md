# speckled-egret — The crosswalk between its curbs, and the arrow laid on the street she crosses · 2026-11-29

**The words.** "the crosswalk and crossing the street read badly, too" and, for crossing the street, "we could
do an arrow *on top of* the street spelling out the move exactly. or a symbolic way to indicate switching
the side", with "in some situations arrows could help over a clean design but not everywhere" and different
bubbles for different purposes told apart (inbox #1830 in jolly-llama). Fable's design
(the design `cozy-finch-bubbles-two`, local to the orchestrator's checkout and never committed) is the third of
the entry's three pull requests; this builds the crosswalk picture and cross the street's arrow.

**Built.** The two crosswalk bubbles show the crosswalk between its two curbs, made of the street's own tiles
(`GroundTilePictures`) or parts of them, laid the way the street runs on the screen. A street running up the
screen is 96 by 80 pixels in the tiles' own: a half curb tile (the half that faces the road), two columns of two upright
stripe tiles and a half curb tile across it, a quarter tile of plain road past each end of the stripes; a street
running across the screen is the same turned, 112 by 96, with three stripe tiles along it so the stripes are wider
than the arrow that lies on them. `HintPicture.with_layer()` takes the part of its texture a layer shows, and
`ThoughtBubble` cuts a part again where a wide picture is cut to its middle. A ground lacking any tile of the layout
answers no picture. Cross the street carries `art/ui/hint_sign_move.svg` (18 by 8, a slim arrow drawn pointing right
in the other arrows' blue and outline), laid **on** the picture at its middle at its own size, turned in quarter
turns like the others, and the picture stays fitted as it is alone (`HintSign.is_on_picture()`). Using the crosswalk
shows the same picture with no arrow. `HintPictures.of()` takes the way across the street (`HintWatcher.direction()`)
to lay the picture the street's way; `CrossStreetWatcher` says it as the step from her sidewalk across the carriageway
(the opposite of `CityMap.pavement_inward()`), one of the four screen directions on each of the four
sidewalks a street can give her, every tick, and its `is_over()` takes the bubble down when the direction is no longer
the one it went up with (on the far sidewalk, where it would point back, or on another street's sidewalk); a read of none (the junction box's corner square where every crosswalk begins, the stripes, the road) keeps the one read last, so the bubble stays up until she is across. A checkpoint's hut or post she may walk through (`EventInstance.inspects_her()`) or its boom (`is_a_boom()`) closes no sidewalk for it, so the hut's bubble is the hut's; a roadblock does close her sidewalk, and with the far one open crossing is the true move, so it raises cross the street with the arrow to the open side (a far sidewalk with any body on it is never open). `UseZebraWatcher` answers the way across the
street whose carriageway she stands on, for the picture's orientation alone: none in a junction's box, where the crosswalk
is laid upright.

**The look sheet came first** (`docs/evidence/speckled-egret-crosswalk-2026-11-29/look-sheet.png`: both layouts, with and
without the arrow, beside #1828's two by two, at the bubble's size and at four times): both read, the stacked stripes
included (thicker than the feared two pixels at the game's zoom of 2), so neither fallback is built, the symbol for switching
sides for cross the street, nor the upright layout on every street for use the crosswalk.

**Picks, each open to the player's overturn** (inbox #1831 in dotted-raven): the arrow on the street over the symbol; the
layouts' numbers (a half curb, a quarter of road, two or three stripe tiles); the arrow laid at the picture's middle and not
with its tail on her sidewalk; the picture's orientation from the street's own corridor and never her heading; upright where
the street has no one way (a junction's box); the bubble ending on the direction's change.

**Measured.** No probe: this build changes no rule for which bubble goes up, only what the two crosswalk bubbles show and that
cross the street's bubble comes down when its arrow stops being true (it stood its time before). The suites hold both layouts'
tiles and parts, the four sidewalks' directions, the bubble's early end and the turned arrow's place.

**Captures** (`docs/evidence/speckled-egret-crosswalk-2026-11-29/README.md`): the crosswalk in both layouts in play, and cross the
street's arrow on each, the latter taken in a scratch build with the closing-body requirement lifted since this build's walks met no body on her sidewalk.

**Left open.** Cross the street still answers any solid body on her sidewalk, a checkpoint hut among them, where the hut bubble's advice
is the right one (the record cozy-finch names it). Day 1's lesson where her sidewalk is shut just past the junction, and day 3's
delivery van, were not met by a walk in play. The cross-the-street frames are of a scratch build; the real condition is for the
Review item to walk.
