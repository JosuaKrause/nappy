# The crate rows lacks the walking trial's parameter

**What there is:** the old game's page takes `?trial=walking`, which makes way for the walking people of `trials/rust-and-typescript/` once the title is seen (`walking_trial_requested()` in `src/dev/dev_flags.gd`, with `trial` in the list of the names that keep the player's save untouched). The crate `rows`, which answers for the dev flags in the game in Rust (`game/crates/rows/src/dev_flags.rs`), has neither.

**Built when:** `rows` answers for `trial` as the old game does, or says beside its list why the game in Rust has no use for the name.
