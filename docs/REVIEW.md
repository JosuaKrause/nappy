# Review

**What waits on a human.** Everything here is built, measured by a rig, and unfelt: a person has
to play it, look at it, or decide about it. *(2026-09-11: "keep a document with items that need
human review / test runs. That way you can keep working without having to stop. And test runs
can capture multiple items at once.")* The work goes on while this list waits, and one run
answers as many of these as it passes through. The player would rather judge when everything is stable than decide
on a feature that may be changed later anyway (inbox #1869 in misty-chipmunk).

**How it is kept.** Each item is a file under [review/](review/), named after the queue entry whose
work it asks about (`<entry name>.md`, and `<entry name>-<adjective>-<animal>.md` for a second item from the same
entry); an item from before names is named by the date it was written and its first words
(`<date>-<first words>.md`). It enters when work lands that only a person can
judge, in the same PR as the work, and names what to do, where to look, and the question a run
answers — not what was built, which is the record's under [decisions/](decisions/). A playtest
closes the items it covered: the finding goes in the playtest's file, the item's file is deleted in
the same commit, and what the player asked for goes to the queue. Nothing here is a task; a task is
an item under [todo/](todo/). What a rig has measured and no person has felt yet is an item like
any other. The orchestrating session shows each item on the Nappy board's Review tab and keeps the
tab in step with this folder (**board**); the file stays the item.

## Next run, in one sitting

Each file under [review/](review/) is a thing to try or look at and the question it settles.
An address `https://nappy.josuakrause.com/rc/?debug=1&seed=<n>&day=<n>` puts a run where an item says; what
stands behind it says the rest, and your own run is left as it is. The number keys toggle the layers of the
debug view, `4` the readout at the top right (`docs/TELEMETRY.md`, "The debug view"). `invincible=1` is the
way to walk the whole list in one sitting: nothing ends the day, the clock stands still and the excitement
meter never rises, so one run can stand next to every item for as long as looking takes. Where an item gives
`tools/game.sh serve --open`, it asks for something that address does not take: the command plays the build of
a checkout in the browser.

**An item that starts beside a thing (`--spawn`) or in a staged scene (`--recipe`) cannot be started so yet.**
The page does neither, and tools/run.sh, the command such an item names, went with the old game. A staged
scene on the page is leafy-toad (a staged scene is played by hand on the new page, and pictured); until then
the thing is walked to, on the item's seed and day.
