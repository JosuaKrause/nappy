# She walks a city the new game makes

**Step 1 of the plan** ([plan.md](plan.md), sections 5, 6, 9 and 10).

**What the player gets:** at `/rc/rust/` on the phone, a city they walk with the stroller, with nobody else in it. First a city saved from the old game, to look at and feel how she walks; then the new game makes the city itself, and they judge **the wait at the start**, next to the old game on the same phone.

**What it is:** the parts of steps "1" in section 5's tables, with the shell and the painter. The page starts with only what it draws first and fetches each further picture sheet when it needs it ("But pictures can be loaded on demand", inbox #2866 in gentle-lynx). It shows its seconds and saves its figures as a file ("Make it also record stats that I can download", inbox #2866 in gentle-lynx). Reading a save of the old game is tried here for the first time.

**Done when** gate 1 is passed (section 9):
- by machine, under the limits that gave 53.7 s: something is seen within 2 s and she walks within 10 s, with the seconds until the city stands beside the old game's own;
- on the player's phone, old and new one after the other in a private tab: she walks after at most a quarter of the old wait; the memory in use is written down beside it;
- it is opened in Safari on the Mac as well;
- **and the player has said that it goes on.** With this step they are asked the two questions that wait (the entry's `README.md`). Until their yes only this step and the crowd's three parts are built.

A gate missed twice starts nothing new: the player gets the figures and decides.

## Left by the first page

**Found by a review and by the builder of the page, not the player's words** (pull request #2970, the first page of the new game, and #2959, the first look at it).

- **`SentHome::start_comes_to`** (`game/crates/shell/src/sent_home.rs`), which tells the page's line of seconds how far the start has come, is held by no test GitHub runs: with the line that hands the moment on left out, the shell's tests pass and the page never shows its seconds. `look.mjs --query starttimes=1` would see it, but GitHub does not run that. One rule in `sent_home/tests.rs` holds it: tell it `CityStands` and `SheCanWalkFromTheNextPicture`, then ask `start.a_picture_is_drawn` for the line (review 6518637269 of #2970).
- **`?up-the-screen=` in the address shortens the way of the keys twice:** `Controls::her_keys` and `Her::steered` both turn it into the way that is seen, though `ports::HerKeys` says it is that already. A press aslant then walks her at the wrong slope.
- **`tile=` in the address is also the name of a setting of the city's sizes,** so an address with it has the city's other settings refused.

Nobody meets the last two with the game's own settings.

## Where gate 1's measure stands

**The old page on the player's phone, opened twice, both times from the browser's cache:** the city stands after 11.5 and 9.3 s, and she walks after 18.2 and 16.0 s. A quarter of that wait is 4 to 4.5 s. The gate's own measure on the phone is taken in a private tab (above), so these two runs are not it.

## Under gate 1's limits by machine

**Measured by the builder of the first page** (2026-12-26, the description of #2970): headless Chrome, 10 Mbit/s, the processor four times slower, nothing cached, both pages by the same script and the same line of seconds. It is no phone's figure. The old page is the one `/rc/` served of `main` at 73e2808cf.

| Page | Runs | City stands | She can walk | Downloaded by then |
|---|---|---|---|---|
| old | 2 | 59.1 and 62.6 s | 84.7 and 93.4 s | 29.6 MB |
| new | 4 | 4.2 to 7.9 s | 4.2 to 7.9 s | 3.8 MB |

**The new page plans no day yet:** it has no people, cars or events. The 23 to 27 s the old page takes for its day, between its two figures, are not saved but still to come, in whatever they cost in the new game.
