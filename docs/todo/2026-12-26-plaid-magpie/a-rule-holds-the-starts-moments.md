# A rule holds the start's moments

**What there is.** `SentHome::start_comes_to` (`game/crates/shell/src/sent_home.rs`), which tells the page's line of seconds how far the start has come, is held by no test GitHub runs: with the line that hands the moment on left out, the shell's tests pass and the page never shows its seconds. `look.mjs --query starttimes=1` would see it, but GitHub does not run that (review 6518637269 of #2970).

**Built when:** a rule in `sent_home/tests.rs` fails without that line: it tells `SentHome` `CityStands` and `SheCanWalkFromTheNextPicture`, then asks `start.a_picture_is_drawn` for the line.
