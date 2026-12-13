# Her door opens at the start of every day: day 3 started from the title

Evidence for the record frosty-ferret (`docs/decisions/2026-12-12-frosty-ferret.md`) and the review item busy-owl
(`docs/review/2026-12-10-busy-owl.md`), from inbox #2153 in misty-llama ("the door opening should happen every day").

**Commit.** The capture ran on commit 01381b9a6a81251fdbe6d70ce548889096a1a5f8 (branch `game-door-every-day`,
`refs/pull/2155/head`), in a clean working tree.

**How.** A windowed run of `tests/probes/misty_llama_door_burst.tscn` (the command is in its header): the real
`scenes/main.tscn` on `--day 3 --seed 4242`, the title answered as a key press answers it, then the viewport saved
every 0.07 s of real time for 36 pictures, about three seconds. A screenshot rig cannot start a day through the title:
its clock is the day's own, which stands still behind the title, so its `--press` never fires. The debug readout is
on because the run is a debug build; it is not part of the game a player sees.

**Files.**

- `door-four-states-sheet.png`: her street door in its four pictures as the game draws them, see "The sealed door's open
  picture" below.
- `day3-start-door-crop-sheet.png`: all 36 frames in order, left to right and top to bottom, each cropped to 240 by 200 px
  around her door.
- `day3-start-frame-0002.png` to `day3-start-frame-0020.png` (eight of the 36, in full): the door open with her not yet shown
  (2, 4, 6), then her shown below it facing south with the day begun and the door still open behind her (7, 9, 12),
  then the door shut behind her, she standing where she appeared (16, 20).

**What a frame proves, and what it does not.** The street moves through the half second: no two of the first ten frames are
byte-identical, where the first version of the fix froze the whole street for it. The first six frames show the door open,
with the hall dark in the doorway and nobody standing at it; the seventh is the first with her shown, the door still open
behind her through the twelfth; the sixteenth and twentieth show the ordinary door shut behind her. The burst is real-time
and the run's frame rate swings, so the spacing of the frames in game time is uneven, and the lengths (0.5 s open, 0.6 s to
shut) and the day's clock holding still are read from the tests, not from these pictures. What the player judges is the feel
of the half second, which no still can show.
## The sealed door's open picture

**Commit.** `door-four-states-sheet.png` was made on commit 57629f27b4b4b28840139082ef2b34c3e4e2a9b3 (branch
`game-door-every-day`, `refs/pull/2155/head`), the commit that redraws `art/buildings/home_door_sealed_open.svg`.

**How.** `tools/bake-atlases.sh` (the default bake), then each door's region cropped from its baked page by
`assets/atlases/baked/regions.json` (`props/door`, `buildings/home_door_open`, `buildings/home_door_sealed`,
`buildings/home_door_sealed_open`) and enlarged with nearest-neighbour sampling, the game's own texture filter, on a gray
ground. The top row is play size, the 1x bake at the camera's zoom of 2; the bottom row is 4x, for the pixels.

**Why, and what it proves.** Review 6318825145 found the sealed door's open picture reduced to a pale line and two strip
stubs, which read as the ordinary open door. The sheet shows the four pictures side by side, shut and open, ordinary and
sealed, so the open sealed door can be judged against the shut sealed door and the ordinary open door without playing to
day 11. It proves what the pictures are, not how the half second reads in play: no capture here starts day 11.
