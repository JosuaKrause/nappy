# Her door opens at the start of every day: day 3 started from the title

Evidence for the record frosty-ferret (`docs/decisions/2026-12-12-frosty-ferret.md`) and the review item busy-owl
(`docs/review/2026-12-10-busy-owl.md`), from inbox #2153 in misty-llama ("the door opening should happen every day").

**Commit.** The capture ran on commit 7aa4a7b3b913ea98e1c081db18ff39c085cca17e (branch `game-door-every-day`), in a
working tree whose only other difference was the review item's text, so the readout's build line says dirty.

**How.** A windowed run of `tests/probes/misty_llama_door_burst.tscn` (the command is in its header): the real
`scenes/main.tscn` on `--day 3 --seed 4242`, the title answered as a key press answers it, then the viewport saved
every 0.07 s of real time for 36 pictures, about three seconds. A screenshot rig cannot start a day through the title:
its clock is the day's own, which stands still behind the title, so its `--press` never fires. The debug readout is
on because the run is a debug build; it is not part of the game a player sees.

**Files.**

- `day3-start-door-crop-sheet.png`: all 36 frames in order, left to right and top to bottom, each cropped to 240 by 200 px
  around her door.
- `day3-start-frame-0002.png` to `day3-start-frame-0018.png` (eight of the 36, in full): the door open with her not yet shown
  (2, 6, 8), then her shown below it facing south with the day begun and the door still open behind her (9, 10, 12, 14),
  then the door shut behind her, she standing where she appeared (18).

**What a frame proves, and what it does not.** The first eight frames show the door open, with the hall dark in the
doorway and nobody standing at it; the ninth is the first with her shown, the door still open behind her through the
fourteenth; the eighteenth shows the ordinary door shut behind her, and it stays so. The burst is real-time and the run's frame rate swings (about 12 to 105 fps), so
the spacing of the frames in game time is uneven, and the lengths (0.5 s open, 0.6 s to shut) are read from the tests, not
from these pictures. What the player judges is the feel of the half second, which no still can show.
