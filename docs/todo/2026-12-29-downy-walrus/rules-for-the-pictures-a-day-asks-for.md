# Rules for the pictures a day asks for

Each of these is right today. Going wrong, most would be seen: a thing that is not drawn when she comes to it, or a wait that is too short or never ends. The reviews of pull requests #3079 and #3090 planted each fault and every test passed. Done is a test that fails on the fault. The table is in `game/crates/the-game/src/play/days_sheets.rs`, the waits in `game/crates/the-game/src/page.rs`.

**Write first:**
- **The fire engine a burning building calls in.** It is no event of the day itself, so one line of the table alone brings its picture. A rule that takes what each event calls in closes it.
- **A restart into another city.** The page remembers which day it has asked for, and day 1 is the same word for both cities. If that were not cleared, the new city's pictures would not be asked for and nothing would wait for them. A test restarts into another seed.

**Then:**
- the park asked for without the events placed there;
- the escape's city taken for the same walk as its building, so that its pictures are not waited for;
- one day's wait carried over into the next;
- the end of the first picture's wait taken away;
- a saved run of the father's that fetches the mother's pictures;
- the first pictures not asked for once the old game's save was waited for, which costs time alone.
