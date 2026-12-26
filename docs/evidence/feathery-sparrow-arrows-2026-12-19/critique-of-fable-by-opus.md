# Critique of the arrow and standing dog walker design

Read against `d49bd2c72`. "Probe" below is a scratch copy of the by-seed walk that computed, for every *cross*
thought, the arrow of design 2.1 and what each later look would do to it: day 1 seeds 1 to 60, day 2 seeds 1 to 60,
and day 1 seeds 1 to 20 with the watchers given no route, which is how every later day sorts. Each seed is walked two ways (along
the line, and crossing at the dog walker), and the no-route counts of 71 are over both. Bare streets, no window.
The outputs are in `critic/` beside this file (`a.txt`, `day1.txt`, `day2.txt`, `noroute.txt`); the probe file is removed from the worktree.

## Blocks

**1. On day 1 the new arrow can point straight back the way she came, and gate 6.3 passes it.**
On seeds 22, 37 and 59 (3 of 60 cities, the walker who keeps to the line) the man shouting's *cross* goes up at 18.4 s
while she walks left, and the arrow points right: `heading (-1, 0)`, `dir (1, 0)`. She has just stepped onto the stripes
of his street, toward his sidewalk; the far sidewalk of 2.1 is measured from the route's line, which runs on his
sidewalk, so "across" is the sidewalk she has just left. `HerPlace` calls her "on her side" because she is not headed
toward it (`far_sidewalk.gd`, `is_headed_across()`). The words say "I'll cross the street" while she is crossing it.
- This is the fault the player called "just plain wrong" (speckled-ibis #1860: "the arrow pointed the opposite direction").
- It breaks the design's own rule in section 1, "a slim arrow for a way she walks, a U-turn arrow for a way back".
- 6.3 counts it as good: the direction is one of four, and the tile it points at is on the route's ground.
  `TutorialRoute.runs_over()` covers both sidewalks and the road, so that count cannot fail for a street of the route.
- *Settles it:* say what happens when the way across is against her heading or behind her (no *cross* there, another
  case, or no arrow), and add a gate: no *cross* goes up with an arrow against the way she walks. List every one found.

**2. The question `crosswalk-arrow` tells the player something false, and the pick rests on it.**
Section 8: "A crosswalk within ten tiles is 160 px away at most ... so the stripes it means are on the screen while the
cloud is up." A tile is 32 px (`Tuning.TILE_SIZE`), and `NearestCrossing.SEARCH_TILES` is 10 to each side, so it is up to
320 px along one axis. Her view reaches 180 px up and down. On a street that runs up the screen the crosswalk can be well
off the screen, which is where an arrow would help most.
- *Settles it:* correct the sentence, measure how often the stripes are off the screen when the thought goes up, and pick
  again. The other reasons for no arrow stand (two moves, pointing along the road she should leave), but against them
  "I'll use the crosswalk" is a move to a definite place, and the player's "whenever" is wide. I would not call the
  pick safe until this is measured.

**3. As designed, the standing pose would freeze on the screen.**
An event redraws only when its picture key changes: "A term missing from the key is a frozen picture rather than a crash"
(`event_look.gd`, above `redraw_if_the_picture_changed()`). The key holds the stride, the view, the caret and some flags. For the dog
walker the idle timer is not in it (`FigureLook._idle_frame_in_key()` answers for steam only), and standing covers no
ground. So the swap to the stand picture, the dog's 0.3 s move and the quarter-second bark change nothing in the key.
Sections 5.4, 5.5 and step D never mention it, and `test_dog_walker_pose.gd`, which loads no picture, would be green.
- *Settles it:* the pose answers a number for the key, `FigureLook` puts it there, and a test holds that a standing dog
  walker asks for a redraw at each change and a walking one asks for no more than today.

**4. In half the cities the player's condition, "it'll have to look good", is not met, and the player is not told.**
He comes up from the bottom on 77 of 150 seeds. There 16 of his 42 px are in view when he stops (my reading of the
design's own tracks: head at 344 of 360, feet at 386). The standing reader sees that for all 2.5 s; he is in his back
view, so it is hair and shoulders. The new arm, stance and lead hand are below the edge. The design says so in 5.2 and 9.2 and leaves it
to leafy-moose (the camera keeps in view what matters), but section 8 does not raise it.
- I replayed the recorded tracks with a cheaper rule, "stand when the whole of him is in view, or she is within N px",
  N from 150 to 200. None works from the bottom: the line follower is over the decay on 77 of 77 at every N. So the
  design is right that the trigger alone cannot fix it.
- *Settles it:* tell the player plainly, as a fork or a stated limit with a picture of that half: ship with half the
  cities showing a head at the edge, or hold the "looks good" item until the camera can show him.

## Should change

**5. "His field ... do not change" (5.5) is false if the model turns him.** `EventInstance.travel_velocity()` is
`_heading * speed`, also while he stands, and `field_at()` stretches his noise along it (`GroundShape.eccentric_distance()`).
`turn_to()` sets that heading, so turning him points the long side of his noise at her for the whole stand, and turns the
caret's projection too. 9.4 treats this as a doubt; the code decides it.
*Settles it:* take 9.4's fallback now: the model keeps his heading, and a separate "looks toward" is read by the look only.

**6. The margins are overstated.** "His noise reaches 105 px, so the pick leaves 14 px ... and 9 px" (6.2). At 32 px/s the
reach ahead of him is 105 / (1 - 32/500) = 112 px. The margins are about 7 px from the top (119) and 2 px from the bottom
(114) wherever he faces her. The gate itself is safer than that, since it asks for more than 6 a second, near 97 px
by distance. *Settles it:* state both numbers, and print his noise on her, not only the gap.

**7. The pose is not a function of "two numbers the model already has" (5.4).**
- The model has no ground covered since the stand, only the total (`path_travelled()`).
- Let off early, `EventRouteWalk` sets `_stood_for = stop`. A stand cut at 0.1 s, or never begun because she was already
  inside his noise, then reads as 2.5 s stood, and the way out starts from a pose he never reached.
- The view he faces changes during the stand. In the recorded tracks from the top, both readers cross a sector: the
  standing reader from lower right to down at 1.9 s, the line follower from down to lower left at 1.3 s. The dog stands
  "along the sector he faces", so it jumps about 16 px in one frame. 5.4 promises no jump and covers only the start.

*Settles it:* name the state the model must add (when he stood, when he was let go, where on his way), save it, and say
how the dog moves when the view changes mid-stand.

**8. `sorted_now()` (4.3) cannot give the four answers of 2.1.** `_found` does not hold every sorted thing: a thing sorted
`NONE`, or *not that way* under 1.2 s, is dropped. Null therefore means both "not looked at" and "sorted as nothing".
- Read by 2.1's words ("sorts it any other way ... the arrow is over"), a builder who returns `NONE` breaks later days. With no
  route, her way follows her facing: turning diagonally ahead and across sorted the thing `NONE` on 27 of 71 *cross*
  thoughts, so the arrow would leave as she starts to obey it.
- Read by 4.3, a thing that no longer reaches her keeps its arrow, which 2.1 says it must not.

*Settles it:* say what `NONE` means for the arrow, and hold it with a test on a day with no route: she turns diagonally
toward the far side and the arrow stays.

**9. The arrow can send her onto bare road, and the next thought corrects her.** It points across from where she stands,
not toward the crosswalk. With no route, 15 of 71 *cross* arrows had bare carriageway across from her and not stripes.
Stepping there raises "I shouldn't walk in the road. I'll use the crosswalk.", which replaces a standing cloud at once
(`UseZebraWatcher.pre_empts()`). **cues** calls a thought wrong "when the thought that follows undoes it". The words
have this fault today; an arrow straight at the road makes it an instruction. *Settles it:* say whether that is accepted, as it is for
the blocked sidewalk's arrow, and why, or where the arrow goes when there are no stripes across; count it in 6.3 and show one still.

**10. Step A says nothing changes on the screen, and 4.2 changes something.** Today `HintWatch` reads the direction each
tick. When she walks back onto the route under the wrong-way cloud, `BackToRouteWatcher.direction()` is zero, so the arrow
comes off and her words become "I should find a park." With 4.2 ("no longer reads a direction each tick") the arrow stays.
**cues** says it should stay, so 4.2 looks right, but step A also says "the step keeps it". Neither of step A's gates sees
it: the probe's walkers do not leave the route and the sheet has no ticks. *Settles it:* choose, and put the change in a step that says so.

**11. "On a day with no route there is nothing to disagree with" (2.5) is false.** The home arrow, also blue, points home
while she carries the sleeping baby, on every day, and the red arrow points to a task. A *cross* arrow can point against
either. *Settles it:* say so, and include a still of the walk home with both.

**12. The entry's open after-landing case is not mentioned.** The entry says a follower who crossed as told on seed 6
walked on along her route and met him at 15 px, and that "a fix has to answer it, and is measured by the game's own runs".
Step C moves where he stands on that seed's half of the cities, and step B tells her to make that crossing. *Settles it:*
say it stays open, and run the game on seed 6 before and after step C.

**13. `park-arrow` puts two moments in one question, and leaves out the player's newest words.**
- On the doorstep she cannot know where the park is (inbox #2152 in speckled-pelican), so the pick is right there.
- When the park has come into view that reason is gone: the way is seen and true. Ask or decide it apart.
- "We can do things in the tutorial only if it teaches a general lesson" (inbox #2392 in jolly-otter) bears directly on
  an arrow only the tutorial can have, and it narrows the older inbox #1841 the question cites. Cite it.
- "The day-1 plan of October" was the assistant's list; the player answered "agree with the thought bubble". Say both.
- "One line in one watcher" is too cheap: the arrow also needs its test of when it stops being true.

**14. Step C alone ships what the entry forbids.** It brings the whole man into view for 2.5 s in his walking picture held
still, until D lands. *Settles it:* merge C and D together, or D first.

## Small

**15.** "The whole of him in view" counts the 640 by 360 rectangle, not the HUD. From the top his head is at pixel 0 of the
view for the standing reader's whole stand, with no room above it for a rim or a caret, and near the end it passes behind the clock
at the top center. Look at that in the burst; a few pixels more may be worth asking for.

**16.** The bark is a drawing between painted walks, for 2.5 s, in the one scene judged on looks. The precedent (the
charging dog) is real, but `docs/GRAPHICS.md` leaves it for the player to judge. Show the fifteen pictures before the
code, and say a session with an image generator could make the ten transfers.

**17.** `ThoughtWay.is_the_same_as()` has no caller in the design; `designing-classes` says what no caller would miss goes.

**18.** "Every taller picture ... does not change" (4.4) misses the ice cream van (50 by 40), which also shrinks a little.

## Will the standing dog walker look good?

From the top, probably, if 3, 5 and 7 are fixed: he is whole, faces her, and a straining, barking dog is the right
choice over a sitting one. From the bottom, no: there is almost nothing of him to see. Everybody in the crowd is drawn
much like him, so the dog and the taut lead have to carry the picture; passers-by can cover the dog, as on seed 1108.

## Checked and right

- The table lists all sixteen lines and nine hints in `texts.gd` and `hint_kind.gd`. I would change no sign but the open rows 7 and 8.
- The chalk mark keeps its question mark, the two turn-back thoughts their U-turn (inbox #1771, #1830, #1860).
- No route line is drawn in play; `RouteLines` is the developer's readout. Telling the player so is right.
- *Cross* is only said of a street with a far side, so every one goes up with one of four directions (all in the probe).
- At the tutorial's dog walker the arrow points straight on over his street on 60 of 60 seeds, and turning on the spot
  never changed it.
- Turning straight across on a day with no route leaves the thing unsorted, so the arrow stays (71 of 71).
- `HintSigns.of()` lists arrows by hint and `direction()` has two meanings; one value for a way is a sound fix, and the layers are right.
- The seat sums: 44 wide, 18 for the arrow, 2 between, 24 left for the picture.
- He stands a third in view today, and from the top the pick shows the whole of him; my replay of the tracks gives the
  design's distances and its failure of "whole of him in view" from the bottom.
- 0 of 156 over the decay for both readers is what the kept outputs say, and the design is open that 294 seeds, touch
  and the crowd are not run.
- The man and dog are drawings with no model, and Claude Code has no image generator.
- Keeping the stop to the tutorial's first dog walker is what the player said.
