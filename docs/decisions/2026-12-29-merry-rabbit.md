# merry-rabbit — Nothing says that it loads · 2026-12-29

**The player's words** (inbox #3107 in breezy-llama), in the order said:

- "loading is slowest on 11 of 12 pictures"
- "1. we don't need to show the loading progress unless for debug"
- told that the page would say it is loading, without a number: "1. do we need to show loading? just don't show any UI before the title screen is fully loaded and when the game starts just keep the camera on the park extending the post-fade timeout until everything needed is loaded"
- and, correcting our "nothing shows up at all until the title is completely there": "no, only the UI doesn't show up until everything is ready. the rest can pop in as it loads"

**What is built** (pull request #3120):

- **Before the title** the street is drawn from the first moment there is one, each picture in it as it comes, and people and
  cars move in it. The title's words, buttons, version and links come together once all of it can be drawn, and no press is
  heard before that. This narrows "load everything that can show up at that day" (inbox #3062 in amber-hedgehog) for the
  title alone: a day she walks still has all of it before she walks.
- **Day 1** answers the press at once. The view rests on the park until the whole day is there; people and cars go on and no
  time of the day is spent. A press or Escape meanwhile is remembered and cuts to her door once all is there. A saved day 1,
  which opens on the same shot, does the same.
- **Every other walk waits in the dark**, since it has no view of the park, and Escape opens the pause over it. While another
  city is made after "restart" the picture is black with nothing on it, since the buttons of the pause would answer nothing.
- **`?debug=1`** shows the count as before.
- **A picture that does not come is still told of**: after 20 s in which nothing arrives the title or the day comes without
  it, with "A picture did not load: what is on it is missing until it comes."

**Measured**, one start each in a headless Chrome with the line held and everything pressed as soon as it could be:

| | 10 Mbit/s | 2 Mbit/s |
|---|---|---|
| the title stands | 4.9 s | 23.1 s |
| the park rests longer than its own 2 s | not at all | 7.4 s |
| dark between a won day 4 and day 5 | 1.0 s | 1.3 s |
| dark before a first walk with no park (day 4 by the address) | 1.2 s | 21 s |
| dark before a saved day 5, title and brief pressed away at once | not measured | 21 s |
| dark before the escape, its brief pressed away at once | not measured | 24 s |

The last two are the review's, in a browser that had none of the pictures yet. No phone and no real slow line was tried.

**Our picks, open to the player's overturn:**

- **A later day stays dark until its pictures are there**, up to the 21 and 24 s above on such a line.
- **The sentence after 20 s of silence stays**: it is no progress but says why something is missing.

**And smaller ones, the builder's:**

- On day 1 the park may still fill up as the fade lifts, since the press no longer waits. Its own pictures are asked for first.
- More cars are let into the city while the view rests. The shot's own cars come by a timetable that stands with it, and in 8
  cities the park's streets had none left within 9 s. With the day's cars let in, cars passed again within 20 s in 11 of 12
  cities. A car may still pass near her door as she comes out after a long rest, where none did without one.
- A shadow can be there before the ground it lies on, since each picture is shown as soon as it has come.

**Rejected:** a line that says it is loading, without a number, which was our first reading; and an empty picture until the
title is whole, which was our second. The player corrected both.

The stills of one start are in `docs/evidence/merry-rabbit-nothing-says-that-it-loads-2026-12-29/`. What is left of the entry
is the upper limit of a picture sheet.
