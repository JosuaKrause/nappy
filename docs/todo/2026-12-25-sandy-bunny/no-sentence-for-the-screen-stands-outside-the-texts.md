# No sentence for the screen stands outside the texts

**What there is:** in the old game `tests/test_texts_catalogue.gd` fails a quoted sentence anywhere under `src/` but in `Texts`, with a list of what no player reads (developer readouts, log lines, error messages). In the game in Rust the words stand in `game/crates/rows/src/texts.rs`, and no check holds them there.

**Proposed, not asked for:** a check in `tools/`, run by `tools/game.sh check`, that fails such a sentence in any other file of `game/`, with its own list of what no player reads.

**Built when:** a sentence written into a part's screen fails the check with its file and line, the check passes on what is there, and it is in place before the screens are written (step 3).
