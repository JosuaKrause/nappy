# What day 1's straight way to the park is today (teal-badger), 2026-12-29

**Why.** The plan of the entry teal-badger (`docs/todo/2026-12-28-teal-badger/plan.md`) says what shuts the straight way to the park
that day 1 shows, and when the bubble of the turn comes (round-newt). Its figures are counted by these probes, kept here so that they can
be counted again before and after a change.

**Where.** `main` at commit 969d9e30f5b86aeab4cb9628aac0e1a10eba0c4d, the game in Rust, without a screen.

**How.** `main.rs`, `rig.rs` and `fits.rs` are one test of the crate `the-game`, never part of the game: put into
`game/crates/the-game/tests/day_one_probe/`, they run with the Rust that `tools/game.sh` installs.

- `DAY_ONE_SEEDS=<1,2,...> DAY_ONE_OUT=<file> cargo test -p the-game --test day_one_probe day_one` walks day 1 of each city: straight at
  the park, and over the crossing street on both sidewalks. With 1 to 100 it wrote `hundred.txt.gz`; the first twenty cities are the
  plan's twenty. `python3 sum.py hundred.txt` counts the plan's two tables.
- `DAY_ONE_CITIES=100 DAY_ONE_OUT=<file> cargo test -p the-game --test day_one_probe fits_everywhere` asks of each city what fits at the first corner and
  behind her, and which parks are reached with the streets shut. It wrote `fits.txt.gz`.
- `python3 map.py hundred.txt map.png 5 "<title>" 6 "<title>"` draws the two maps of `map.webp`.

**Files.** `map.webp`: city 5, a typical one, and city 6, the worst. Blue is the way the opening shot shows, orange the walker, red what blocks, yellow every way
of the day.

**Limits.**

- The walker is simple: it stops at some things a player walks round, as in city 6.
- What stands is measured at dawn; what is drawn while she walks is only met by the walker.
- That the block behind her fits is worked out from the sizes, and was not laid in the game.
- The outputs were made a few minutes before the three scripts got the form they have here.

**Footprint:** 9 files.
