# downy-walrus — The new page's small faults at its edges are gone · 2026-12-29

The new page is the web page the game in Rust runs on. Found by builders and reviewers, not asked for by the player. Nothing
of how a day plays changed.

## Escape cuts the opening shot

Escape is a press like any other while day 1's view goes from the park back to her door: the first cuts to her door, the
second has her out of it, and neither opens a pause. The page had asked for the pause first, and over the shot none opens, so
the key did nothing. In the old game it was a skip too.

## What reaches into the picture of the park is asked for before the shot

The shot waited for the pictures of what the day placed inside its view. What stands just beside it and reaches in was missing
at first: in 225 of 1,004 cities (1 to 1,000, the city 4242 and the three heaviest of the page's browser test), a dumpster in
219 of them, else the long shadow of a van, a stall or a restaurant. What is placed up to 140 px beside the picture is asked for
as well (`AN_EVENT_REACHES`, `game/crates/the-game/src/play/days_sheets.rs`): no event of day 1 is drawn farther from its place, the
restaurant's tables with their awning 133 px, which a test holds. In none of the 1,004 is anything missing now.

**What it costs**, in pictures loaded before the shot (the sheets' own sizes):

| City | Before | Now |
|---|---|---|
| 1, 20, 25, 27 and 4242, the dumpster | 0.58 / 1.19 / 0.66 / 1.18 / 1.18 MB | 0.15 MB more each |
| 2 and 12, a van's shadow | 0.76 / 0.57 MB | 0.07 MB more each |
| 2095127458, 3629867360 and 1418276005, the heaviest titles | 0.57 / 0.57 / 0.96 MB | the same |
| the most of all | | 0.41 MB more |

These come after the pictures of the title. With those the park is at most 5.02 MB, before the program itself. What is loaded before
she can walk did not change, only its order. The cities of the review that found it are not written down, so the six here are the
first six of the 1,004 that had it.

## "A picture did not load" stands until all are there

Another picture that came in began the wait anew, and the sentence went away for up to 20 s with one still missing. The page now
keeps it until all are here or another city begins. **Rejected:** a wait that stays over once it ran out. The same wait
goes on from the park's pictures to the rest of the day's, which would then not have been waited for.

## A save with a number no game writes begins a new run

- **What broke:** a day of 1e18 never came to a title, 1e18 nerves ended the program for want of memory, a played time of 1e300 overflowed. The
  count of cyclists drawn and that of torn posters could hold the page as well, since a bag is brought back to where a run left it draw by draw.
- **Now** each part of a run says whether its numbers are ones the game writes (`RunState::is_one_the_game_writes()`), and a save with
  another is as little a save as one that was cut short: a new run, a line in the log, and the count of a broken save. A
  checkpoint with one is left out and the run goes on.
- **Rejected:** a new run's number in the place of the wrong one, which makes a day 1 with the tasks and scars of a late run.
- **Given up with it:** a save of day 99, or with 600 nerves, was played as it stood, as the old game does. No game writes one either.
- **Left free**, since whoever asks for them answers any number: the seed, a tile, a place, how far a block has come, a poster's sheets, a step of the resistance,
  and an ending (an unknown one is none).
- All 93 saves of the old game's recordings are read as before.

## Rules for the pictures a day asks for

Each was right and held by no test: what an event calls in is asked for with it (the fire engine of a burning building); a restart into
another city asks and waits anew; the park with the events placed there; the escape's city as a walk of its own; a wait for
each day; an end of the first picture's wait; the pictures of the one who walks a saved run; the first sheets once the old game's save was
waited for. Each fault was planted, and a test fails on it.
