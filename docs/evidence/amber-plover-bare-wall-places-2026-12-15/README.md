# amber-plover, the 16 wall places: before and after

**Claim and limits.** After the change, the dawn's pasting never hangs the first sheet on a wall place (every
place at an even position of the graffiti list, 16 cells), so the wall place is a clean cell among the sheets, with
the tag on bare wall once the tasks stand it. Nothing else on the walls moves. The stills are one seed, one day and
one wall, chosen because its neighbors are uniform sheets; the text is a rig's dawn over 8 seeds, which pastes with
no route tree (the game's own dawn also reads the day's routes), so its counts say how the rule acts, not how many
sheets a played day shows.

**Source.** Before: `420f5d9dc2e4702e4b0fc1a98e14b656837683f0` (main). After:
`8bb205fc68cbf1ea9c856fa62a9f621917dc4dc9` (the pull request's code commit).

**Stills** (`tools/shot.sh <png> 2 --seed 4248 --day 9 --tasks N --spawn tile:11:17 --invincible`, window 1280 by
720, `DISPLAY=:42`, `GALLIUM_DRIVER=d3d12`). The `tile:X:Y` spawn word is a throwaway local patch to
`DevRig.for_spawn_target()` (a raw tile as the camera's place) that is not part of the pull request; both trees ran
with it. The wall's cell in the middle of the picture is the wall place at front tile (11, 14), place 14 of the list.
The danger markers and the dog are the day's own events.
- `seed4248-day9-tile11-14-before_t0.png`: main, no task: the whole wall is sheets.
- `seed4248-day9-tile11-14-after_t0.png`: the change, no task: the middle cell is clean wall between the sheets.
- `seed4248-day9-tile11-14-before_t8.png`: main, eight tasks: the tag lies over a sheet.
- `seed4248-day9-tile11-14-after_t8.png`: the change, eight tasks: the same tag on the bare cell.

**Text** (`sheets-8-seeds.txt`): for seeds 1 to 6, 4248 and 90215, at the morning of days 9 and 14, a throwaway rig
(a suite stood a real city, ran `PosterWalls.dress_for()` for every dawn and printed `run.posters().cells()`) on main
and on the change. Every row: the sheets on every cell but the 16 wall places are identical before and after
(`other_sheets_identical`), and the wall places hold 0 sheets after, where they held 13 to 16 before.

Footprint: 6 files.
