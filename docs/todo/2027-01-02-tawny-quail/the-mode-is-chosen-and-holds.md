# The choice of the mode on the title is pressed, seen and kept

**First: see it fail on the built page**, by tap, click and keys, on a phone held upright, a phone held sideways and a desktop, with a fresh save and with a saved run. The code has a box (`game/crates/screens/src/title.rs`); `game/crates/the-game/src/page.rs` reads it as the run begins (`asks_for_hard_mode()` in `front.rs` beside it) and hands it on (`choose_the_mode()` in `play/flow.rs`), so what is missing lies between what is drawn, what is pressed and what the run then does. In the old game the same complaint passed unseen because its test called the title's own function (the record plaid-goose).

**Then:** the box answers a press in sight, and the run that begins is in that mode: in Hard Mode the last nerve lost ends the run, where a normal one goes back to its checkpoint (the record quiet-lynx), a won day gives no nerve back (dotted-hawk), and the title over the saved run names it. Each is looked at on the page, through to the last nerve lost and a start of the page anew.

**A test** sends the press the way the page does, not to the title's own function.
