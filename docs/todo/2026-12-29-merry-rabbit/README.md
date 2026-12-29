priority: now

# merry-rabbit — Nothing says that it loads, and no picture sheet is much larger than the others · filed 2026-12-29

As the page starts it says "Loading the pictures, 11 of 12". Each of the twelve is a sheet of the atlas, which holds many pictures.

**The player's words** (the playtest file is `docs/playtests/2026-12-29-breezy-llama.md`), direct quotes, in the order said:

- "loading is slowest on 11 of 12 pictures" · "also we don't have an atlas anymore?"
- and, told that the twelve are sheets and that the one with the house fronts comes in last: "1. we don't need to show the loading progress unless for debug" · "2. let's do an upper limit per atlas so the file sizes stay roughly the same maybe?"
- told that a house or a person stays together on one sheet: "2. yeah keep like things together"
- told that the page would say it is loading, without a number: "1. do we need to show loading? just don't show any UI before the title screen is fully loaded and when the game starts just keep the camera on the park extending the post-fade timeout until everything needed is loaded"
- and, correcting our "Before the title: nothing shows up at all until the title is completely there": "no, only the UI doesn't show up until everything is ready. the rest can pop in as it loads"

(all inbox #3107 in breezy-llama)

And from the day before, of the same start: "let the title screen / next day screen come up as fast as possible (load what they need first)" (inbox #3062 in amber-hedgehog).

**Read as** (the assistant's reading, not the player's words, open to their correction):

- No word says that it is loading, neither before the title nor at a day's start. The street behind the title comes in picture by picture; the words, the buttons and the rest of the UI come once all the title needs is there.
- On day 1 the view rests on the park after the fade until all that is needed is there, and only then goes to her door.
- With `?debug=1` the count is as today.
- A sheet's file has an upper limit, and what is over it goes onto a further sheet, so that no one sheet is waited for alone. What belongs together, a house or a person, stays on one sheet.

**Measured** on the live page on 2026-12-29, with the line held to 10 Mbit/s (the orchestrating session's figures): the twelve files are fetched side by side, 2.2 MB together. The
house fronts are the largest by far, 0.71 MB; the people are 0.43 and the street 0.25. The fronts arrive last, alone. **Not measured:** how long a phone takes to unpack that sheet.

**The band `now`** is the note being one from playing.

**Items,** either first.
1. [nothing-says-that-it-loads.md](nothing-says-that-it-loads.md)
2. [a-sheet-has-an-upper-limit.md](a-sheet-has-an-upper-limit.md)
