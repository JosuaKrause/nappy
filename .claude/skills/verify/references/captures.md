# A picture of the page

Part of **verify**. Read it before planning a capture or a measurement, and when one fails.

## How a picture is taken

`tools/game.sh shot OUT.webp [seconds] [flags...]` builds the page where its code or pictures have changed,
plays it in a headless Chrome and keeps one still; `tools/game.sh burst FOLDER [seconds] [flags...]` keeps a
row of pictures, for `tools/clip.sh`. Both need Chrome and Node; `--help` has the rest. The page is drawn by
software there. **Both step the game rather than time it**: a picture is of an exact step, counted from when she
can walk, and the same words give the same picture however busy or slow the machine is.

`game/crates/the-game/page/look.mjs` is what they run, and does more on a built page
(`tools/game.sh page`): keys and taps held one after another (`--walk`), a still after each
(`--each`) and before the walk (`--first`), the run log (`--log`), a phone (`--touch`, `--size`, `--ratio`),
the start on a slow line (`--slow`) and what each long picture was busy with (`--long`). Its `--help` is the
list.

**When a picture is a question, take it once with everything you need already in the flags** rather than
iterating.

## When a capture fails

The command's `no picture was taken:` is followed by what the script saw: a page that says it broke or did
not load, with its log; a game that stands frozen; or no browser. A failed build says so before any browser
starts. A missing picture from an agent is a missing check, never evidence that the change is wrong.

## A measurement is read with the machine's load

**A frame time moves with what else the machine is doing**: a run is read together with the state of the
machine it ran on, and a run taken while the machine was busy is not compared with one taken quiet as like
for like. `tools/machine-quiet.py --record <file>`, run by hand before and after, reads the 1-minute load per
core, the memory pressure level and the busiest processes, warns when either is high, and never blocks a
measurement (the player was not sure it should; inbox #1829 in misty-bison). `--wait [--timeout S]` waits a
bounded time for a quiet machine and then carries on with the warning. A quiet machine is no proof of a fair
run, only a reading to hold it against.

Frame figures are the page's own: `--frame-record` and `--frame-trace` (`docs/TELEMETRY.md`, "The debug
view"), and the figures `look.mjs` prints. A phone's speed is measured in a release build on the phone.
