# "I'll cross the street" shows which way across

**The claim.** Her thought beside a loud thing she is to cross away from (the dog's bark, "That dog is barking. I'll
cross the street.") carries the slim blue arrow beside the picture, pointing to the sidewalk she is to cross to, in
place of the three sound lines; where that sidewalk lies behind the way she walks (her heading turned more than 45
degrees from the street's line, away from it) the cloud shows the U-turn arrow. The other thoughts do not change: the
market stall's "not on my side" cloud is the same on both commits.

**The pictures.** Each pair is one walk script on both commits, taken from a window at 1280x720; each frame carries
the commit it was taken at in its top-right corner (`655073a2c` for "after", `5ac092021` for "before").

- `before-seed-6-...` and `after-seed-6-...`: day 1, seed 6, at 6.6 seconds. The dog's cloud beside the sound lines,
  then beside the arrow pointing left across the street.
- `before-seed-1-...` and `after-seed-1-...-right.png`: day 1, seed 1, at 8.5 seconds, walk
  `2.34@132@4.9@90@3.5@180@1.4@90@4.9@180@`. The arrow points right.
- `before-seed-22-...` and `after-seed-22-...`: day 1, seed 22, at 6.0 seconds; the stall's cloud and her words are
  the same on both.
- `after-the-eight-clouds-of-the-dog.png`: the real `ThoughtBubble` composed on the CPU at the camera's play zoom
  (2), the dog's cloud in the four ways across (slim arrow up, down, left, right) and the four ways back (U-turn
  arrow), from commit 49a119fe7c233dad3f6a43386dbcb40ab50845a3 (the bubble and the signs are unchanged since).

**Limits.** The up and down arrows and the U-turn arrow are shown only by the composed picture. The running game
raises them: on day 2 seeds 12 and 27 the leaf blower's thought carries the down arrow at 23.5 seconds, and on day 1
seed 22 the man shouting carries the U-turn arrow at about 21 seconds, in the by-seed probe, but the window frames
tried for them (day 2 seed 12 at 22.8, 23.4, 23.9 and 24.4 seconds; day 1 seed 22 at 19.5, 20.5, 21.6 and 22.4
seconds) were of another moment of the walk (a window's walk drifts from the probe's by a second or two, and the
wrong-way cloud takes the frame), so none is kept. No later day's dog walker, no arrow over bare road in a window,
and no walk home with the home arrow and the task arrow were captured; the by-seed probe's walk ends before the
return phase, which is the only time the home arrow shows, so it counts none. The composed clouds show what the cloud
holds, not how it looks over the street.

**How.** `DISPLAY=:42 GALLIUM_DRIVER=d3d12 tools/shot.sh <png> <seconds> --seed <n> --day 1 --walk <script>
--invincible` on each commit; the seed 6 and 22 scripts are the `WALKSCRIPT` the probe prints with `WALK_VERBOSE=1` (line
follower, bearings rounded to whole degrees). `SHEET_ONLY_TITLE="dog_walker, cross" tools/test.sh
probes/olive_yak_thought_sheet.gd` for the composed clouds, cropped to the clouds.

- **Source commit** (the "after" frames): 655073a2cb2da4f574abecee2c7619c649d64b94 (`refs/pull/2452/head` holds it
  and the commits after it)
- **Base commit** (the "before" frames, main): 5ac092021429bff0b0ce5194e67a94c770cf703f

**Kept.** The seven pictures. The gate runs (seeds 1 to 30, both days, the line follower and the standing reader, on
both commits) are equal on every line (`SHOWS`, `PICTURES`, `SAID`, `TEXT`, `BLOCKED`, `DOGSENT`, `REACH`, `RIM`,
`HELD`, `WHOLEPEAK`, `FIRSTASK`, `DOGTHOUGHT`) but the instance ids in `NOTTHATWAY`, and are left in scratch space.

Footprint: 8 files.
