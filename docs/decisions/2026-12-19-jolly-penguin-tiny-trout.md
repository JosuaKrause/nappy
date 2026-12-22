# jolly-penguin — Whoever of the crowd stands breathes, shifts their weight and turns their head · 2026-12-22

The crowd's half of step 1 of the entry is built. The entry stays open: the accident's onlookers and the other kinds who stand in one
place are its item.

## What the player asked, and what they answered

"a note on prop NPCs (eg kids in the park, guy sitting on a bench, etc.) all of them should have some motion or animation. even if it's just
a blink or something. it looks weird if there is no motion at all" (inbox #2418 in speckled-marmot). Shown two clips of the standing walkers
in the game, before and now, and asked whether the people who stand still look right: "New: people who stand still move a little - yes"
(inbox #2601 in misty-hare). The look is approved. No phone has run it.

## What was built

A walker who stands takes a breath (the chest and head a pixel down and up), puts their weight on one leg and then the other by way of both,
and now and then turns their head a little to a side (`StandingMotion`, `src/crowd/standing_motion.gd`). Each has waits and a breath of
their own, drawn from the walker's roll, and every stop begins in the pose a walk stops in, so there is no jump into the stand or out of it.
The lengths are the parks' people's (`ParkPersonClock`), whose motions the player liked. The motion is told the time and never where she is,
no hand lifts and nothing flashes. The head does not turn within the 2.5 s somebody stops for her, or whoever lets her pass would look after
her. 94 pictures, rendered from the modelled pedestrian with the soles checked not to move; one coat serves all three ways the head looks.
Nobody walks elsewhere than before.

No blink: the modelled pedestrian wears dark glasses. No weight shift from the side: the hips go away from the viewer, and nothing shows.

## Who stands

Nobody of the crowd waits at a traffic light, which only the cars obey, against what the entry's table said. A walker stands while letting her
or an event's figure by, while a body holds their step and in the line at a checkpoint hut. In twelve short runs at the huts never more than
two stood on the screen at once, mostly for under a tenth of a second and at most 2.1 s. The long stands are beside her, for as long as she
stands there, and at a crossing where the man who shouts paces, up to 30 s.

## Measured

On one desktop computer, the last 20 seconds of each run, with and without the motion. A crossing with 4.4 standers in view: 4.7 changes of a
standing picture a second, the crowd's redraws 718 a second against 713, the process step and drawing equal, draw calls equal. Day 1's start
with one stander: 1.15 changes a second, 2257 redraws against 2256. **With a real window a frame's work on day 1 was about 1 ms longer with
the motion**, in 18 of 21 pairs, also with that side run first and against a control for the modified tree. Every timed part of the frame
rose alike, parts the motion does not touch among them; headless, five pairs showed no lean; and the motion's own work is about 4
microseconds a tick for the one walker who stands on the whole map. No cause was found. Time at start (the atlas pages held): 24 boots a side, medians 135 and 153 ms in a
spread of 100 to 400 ms, not to be told apart. The crowd's page is 1176x1026, 4.83 MB held against 4.38. Nobody walks elsewhere: the nine
hashes of the crowd's probe are equal. No phone was measured.

## Set aside

- A whole second picture of the figure for every pose, head and all: the coat is one picture for the three looks and only the head, hands and
  legs differ.
- The parks' people's clock itself: it is for somebody at rest all day and starts part of the way in, where this one starts at every stop.
- A breath up, as a chest rises: the canvas of 26×42 has no room above the head, so the breath let out goes down.
- Not drawing the weight shift again for somebody seen from the side, whose picture it does not change: about 1.4 redraws of a figure a second
  in the busiest view measured, among some seven hundred of the crowd.

## Found and left

Somebody who lets a figure by for long steps on for one tick when the 2.5 s run out and is stopped again, still drawn standing: a creep of
about 2 px, the same before this change. It is the crowd's movement, and the entry pebbly-goose holds it.

The pictures, the clips, the scripts and the commands are in `docs/evidence/jolly-penguin-walkers-who-stand-2026-12-22/`.
