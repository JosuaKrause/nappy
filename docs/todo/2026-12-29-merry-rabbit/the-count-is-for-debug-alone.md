# The count is for debug alone

**What the player gets:** a start that says it is loading, with no number that stands still.

**The words it rests on:** "we don't need to show the loading progress unless for debug" (inbox #3107 in breezy-llama).

**Where:** the line and its count are `loading()` in `game/crates/rows/src/texts.rs`, said by `game/crates/the-game/src/page.rs` as the page starts and before a day. It goes from both.

**Read as** (the assistant's): the sentence that a picture did not load stays, since it is no progress.

**Done when** no count is seen without `?debug=1`, on the title and before a day, and with it the count is as today; a test holds both.
