# amber-plover, the 16 wall places: before and after

**Claim and limits.** After the change the dawn's pasting never hangs the first sheet on a wall place (a place
whose position `i` on the graffiti list has `i + i / 4`, whole division, even: 16 cells of 32), so a wall place is a
clean cell among the sheets and its tag, once the tasks stand it, is on bare wall. Nothing else on the walls
moves. The stills are one seed and one wall, chosen because its neighbors are uniform sheets. The text is a rig's
dawn, which pastes with no route tree (the game's own dawn also reads the day's routes), so it says how the rule
acts and not how many sheets a played day shows. The tag counts are set by `--tasks`: a played day 11 has at most
five tasks behind it, and five only if every task of days 6 to 10 was done, which is the case shown.

**Source.** Before: `4c2e753eb7f40380793d5db1477727d74f4f66ae` (main). After:
`d6e78b8690f6df5e868a8a6503b8f19fe3c57721` (the pull request's code, with main merged in), each with the spawn patch below
in the tree, which the build line in the stills does not show.

**Stills** (`tools/shot.sh <png> 2 --seed 4248 --day 11 --tasks N --spawn tile:80:59 --invincible`, window 1280 by 720,
`DISPLAY=:42`, `GALLIUM_DRIVER=d3d12`). The `tile:X:Y` spawn word is a throwaway local patch to
`DevRig.for_spawn_target()` (a raw tile as her place), hidden from git with `update-index --assume-unchanged` so the
build line stays clean, and is not in the pull request; both trees ran with it. She stands in the road, three tiles
south of the wall. The wall place is the one at front tile (80, 56), place 2 of the list, which stands from the first
task. The water main, the barriers and her thought are the day's own events.
- `no-task-before-and-after.png`: no task, cut close: main (left) hangs a sheet on the cell, the change (right)
  leaves it clean wall.
- `sign-before-and-after.png`: five tasks, cut close: main (left) has the sign over a sheet, the change (right) the
  same sign on the bare cell.
- `seed4248-day11-tile80-56-{before,after}-tasks{0,5}.png`: the full frames the two are cut from.

**Text** (`sheets-10-seeds.txt`): ten seeds (1 to 6, 4242, 4248, 90210, 90215) at the morning of days 9 and 14, from a
throwaway rig (a suite stood a real city, ran `PosterWalls.dress_for()` for every dawn and printed
`run.posters().cells()`) on main and on the change. In every row the sheets on every cell but the 16 wall places are
identical before and after, the wall places hold 0 sheets after where they held 12 to 16 before, all four pairs and
all three signs stand on the wall places and on the other places alike, and 4 to 6 of the eleven places nearest her
door are wall places.

Footprint: 8 files.
