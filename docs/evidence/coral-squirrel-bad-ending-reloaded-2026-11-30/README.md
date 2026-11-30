# The bad ending with and without the line under the run's total time (coral-squirrel)

**Claim.** `--ending bad --reloaded` draws the ending card with "Inaccurate: the game was reloaded mid-day" directly under "Time played", and the card holds it with room to spare. `bad-plain.png` is the same card without `--reloaded`.

**Limits.** A rig's ending has no last day (the "The last day: ..." line appears only after a day has ended), so the card here is one line shorter than the longest a real bad ending shows; the card has room for that line below. The developer readout is on (a debug build's default for a rig), and the total reads 0:00.000 because the rig plays no time. One seed and one 1280x720 window.

**Source.** The branch head that added `--reloaded`, `tools/shot.sh <png> 3 --ending bad --reloaded --day 9 --no-telemetry` (and the same without `--reloaded`). Windowed, no window raised; no other windowed Godot process was running (`ps` checked before and after).
