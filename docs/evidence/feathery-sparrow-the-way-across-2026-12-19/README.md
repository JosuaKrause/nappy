# "I'll cross the street" shows which way across

**The claim.** Her thought beside a loud thing she is to cross away from (the dog's bark, "That dog is barking. I'll
cross the street.") carries the slim blue arrow beside the picture, pointing to the sidewalk she is to cross to, in
place of the three sound lines; where that sidewalk lies behind the way she walks, the cloud shows the U-turn arrow.
The other thoughts do not change: the market stall's "not on my side" cloud is the same on both commits.

**The pictures.**

- `before-seed-6-the-dog-beside-sound-lines.png` (main) and `after-seed-6-the-dog-beside-the-arrow.png` (this
  branch): the same walk on day 1, seed 6, at 6.6 seconds, 1280x720, from a window. The dog's cloud beside the sound
  lines, then beside the arrow pointing left across the street.
- `before-seed-22-the-seller-not-on-my-side.png` and `after-seed-22-the-seller-not-on-my-side.png`: seed 22 at 6.0
  seconds; the stall's cloud and her words are the same on both.
- `after-the-eight-clouds-of-the-dog.png`: the real `ThoughtBubble` composed on the CPU at the camera's play zoom
  (2), the dog's cloud in the four ways across (slim arrow up, down, left, right) and the four ways back (U-turn
  arrow). No walk of seeds 1 to 30 on day 1 or day 2 crosses up or down, so those four are composed, not captured.

**Limits.** The windowed frames are one walk script each (the script `tests/probes/walk_thoughts_by_seed.gd` prints
with `WALK_VERBOSE=1`, bearings rounded to whole degrees), so the frames match the probe's moment only approximately: the
U-turn arrow (seed 22 at about 18.4 s) and the right arrow were not caught in a window. The walk home with both the
home arrow and the task arrow was not captured. The eight composed clouds show what the cloud holds, not how it looks
over the street.

**How.** `DISPLAY=:42 GALLIUM_DRIVER=d3d12 tools/shot.sh <png> <seconds> --seed <n> --day 1 --walk <script>
--invincible` on each commit; `SHEET_ONLY_TITLE="dog_walker, cross" tools/test.sh probes/olive_yak_thought_sheet.gd`
for the composed clouds (cropped to the clouds).

- **Source commit** (the pictures "after"): 49a119fe7c233dad3f6a43386dbcb40ab50845a3 (`refs/pull/PRNUMBER/head` holds
  it and the commits after it)
- **Base commit** (the pictures "before", origin/main): 4b9adf7d4

**Kept.** The five pictures. The gate runs (seeds 1 to 30, both days, the line follower and the standing reader, on
both commits) are equal on every line (`SHOWS`, `PICTURES`, `SAID`, `TEXT`, `BLOCKED`, `DOGSENT`, `REACH`, `RIM`, `HELD`, `WHOLEPEAK`, `FIRSTASK`, `DOGTHOUGHT`) but the instance ids in `NOTTHATWAY`, and are left in
scratch space.

Footprint: 6 files.
