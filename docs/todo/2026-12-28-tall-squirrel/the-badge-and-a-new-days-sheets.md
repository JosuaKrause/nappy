# The badge and a new day's sheets

- **The badge at the screen's edge**, which shows what is coming: its dark disc lies under its picture and its distance over both, and a disc drawn over the picture passes every check (`game/crates/screens/src/badges/tests.rs`, review of #2989).
- **A new day holds on to its sheets** (`game/crates/the-game`, review of #3010). A list cut down to what the day before did not name passes: assert after the change of day that every sheet a fresh day 12 page names is named.
- **Whoever is called in or sent by name brings nobody drawn from a model** (the fire engine by `calls_in`, the rows the happenings send), which `who` in `comers.rs` does not ask about. An assert names the first row that does.
