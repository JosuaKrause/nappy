# The choice of the mode on the title is pressed, seen and kept

**First: see it fail on the built page**, by tap, click and keys, on a phone held upright, a phone held sideways and a desktop, with a fresh save and with a saved run. The code has a box (`game/crates/screens/src/title.rs`), reads it as the run begins (`asks_for_hard_mode()` in `game/crates/the-game/src/front.rs`) and hands it on (`choose_the_mode()` in `play.rs`), so what is missing lies between what is drawn, what is pressed and what the run then does. In the old game the same complaint passed unseen because its test called the title's own function (the record plaid-goose).

**Then:** the box answers a press in sight, and the run that begins is in that mode: after a lost day in Hard Mode there is no checkpoint to go back to, a won day gives no nerve back, and the title over the saved run names it. Each is looked at on the page, through to a lost day and a start of the page anew.

**A test** sends the press the way the page does, not to the title's own function.
