# speckled-sparrow — A replaced thought bubble gives its show back · 2026-11-30

A thought bubble pushed out by a higher hint before it stood `HintWatch.COUNTED_AFTER_SECONDS` (1 s, the time the watch already treats as read for a bubble its own watcher takes down) gives its show back to the `HintLedger`, the same as one its own watcher ends. The seen case: day 10, seed 4242, the checkpoint hut's bubble replaced a tick later by the one to cross the street spent a show nobody read (speckled-elk #1811 point 3: the bubbles read).

**Where the refund lives:** in `HintWatch`, not the ledger. The watch knows when a bubble went up (`_left`), what replaces it (`_put_up()`) and the counted-after time; the ledger only counts and would need to be told a bubble's age. `_put_up()` and `_end_early()` share `_give_back_if_barely_seen()`, which says in the run log whether the bubble was taken down or replaced.

**Rejected:** a refund in `HintLedger.record_show()` when a second show arrives within a time (the ledger would need a clock and the watch's tick), and a separate threshold for replacement (one reading of "read" is enough).

**The exclamation mark is a pause, not an ending:** while the mark is up the bubble is hidden, but the watch keeps it and its remaining time and brings it back once the mark is down, so no show is lost; a refund there would count the returning bubble twice.

Tests: `tests/test_hint_watch.gd` replaces a bubble two frames after it goes up (the show is back, the log says so) and one that stood past a short counted-after time (the show stays spent).
