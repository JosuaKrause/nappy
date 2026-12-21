# Round 1: the Opus planner's answer

Answers `critique-of-opus-by-fable.md`, point by point, then one line for each difference. New measurements:
`probes-opus/graffiti_mix_7.gd` (`run-7.txt`) and `graffiti_joint_8.gd` (`run-8.txt`). Ten cities, every route of days 7
to 14, the Fable probe's view rule. Both use the stricter places of point 2 below (62 to 73 a city).

## New numbers

**My mix, as asked: the list's three places nearest her door first, the rest from the shuffle.** Every task done on its
day. "New" is the share of routes that pass at least one tag of the newest task.

| | 3 a task | 4 | 5 | 6 |
|---|---|---|---|---|
| Day 7 (1 task): on a route / routes with none | 0.85 / 30% | 0.97 / 27% | 1.05 / 24% | 1.13 / 23% |
| Day 8 (2 tasks) | 1.19 / 19% | 1.32 / 16% | 1.53 / 13% | 1.70 / 11% |
| Day 11 (5 tasks) | 1.87 / 13% | 2.31 / 9% | 2.74 / 6% | 3.18 / 6% |
| Day 14 (8 tasks) | 2.74 / 8% | 3.38 / 3% | 4.31 / 2% | 5.07 / 1% |
| New, day 8 | 20% | 23% | 27% | 36% |
| In view on day 14, share of the way | 23% | 28% | 35% | 40% |

(The 17% with none I gave for six in the critique was with my looser places; with the stricter ones it is 23%.)

Its weak spot is the second task: at three or four a task only a fifth of the walks meet anything new on day 8. So I also
ran an order that mends it. **Proposed order: the first task's tags are the nearest places; after that each task takes
the nearest place still free first, and its others from the shuffle.**

| Proposed order | 4 a task | 5 a task | `design.md` (3, nearest first) | `plan-opus.md` (6, anywhere) |
|---|---|---|---|---|
| Day 7: on a route / none | **1.10 / 14%** | 1.25 / 13% | 0.90 / 26% | 0.79 / 46% |
| Day 8 | 1.62 / 7% | 1.86 / 3% | 1.59 / 11% | 1.01 / 41% |
| Day 9 | 2.21 / 10% | 2.39 / 8% | 2.40 / 7% | 2.00 / 19% |
| Day 11 | 2.65 / 7% | 3.18 / 5% | 3.02 / 11% | 3.20 / 10% |
| Day 14 | 4.11 / 1% | 4.64 / 1% | 4.19 / 3% | 4.91 / 4% |
| New, days 8 to 14 | 27 to 44% | 26 to 47% | 27 to 57% | 32 to 58% |
| In view, day 14: near half / far half of a route | 48% / 25% | 51% / 30% | 51% / 18% | 37% / 41% |
| One task only, days 7 to 14: routes with none | 14 to 22% | 9 to 21% | 26 to 35% | 46 to 58% |
| Two in view at once, day 14 | 4.3% | 5.2% | 6.7% | 5.8% |
| Tags at the end | 32 | 40 | 24 | 48 |

**Trucks**, the streets' closing pairs included, sprayed by a seeded generator:

| Day (tasks) | In the city | Boxy truck on a route: every second place / shops only | Sprayed on a route, every second place (routes that see one) | Sprayed, shops only |
|---|---|---|---|---|
| 7 (1) | 35 | 1.56 / 0.18 | 0 (0%) | 0 |
| 8 (2) | 36 | 1.31 / 0.21 | 0.16 (16%) | 0.00 |
| 9 (3) | 13 | 0.61 / 0.09 | 0.21 (19%) | 0.06 |
| 10 (4) | 17 | 0.64 / 0.01 | 0.34 (25%) | 0.00 |
| 11 (5) | 15 | 0.50 / 0.06 | 0.24 (17%) | 0.00 |
| 12 (6) | 15 | 0.47 / 0.02 | 0.23 (20%) | 0.00 |
| 13 (7) | 15 | 0.79 / 0.16 | 0.57 (37%) | 0.06 |
| 14 (8) | 15 | 0.69 / 0.04 | 0.57 (32%) | 0.01 |

The share here is 0 at one task and then a tenth for each task counted (0.2 at two, 0.8 at eight). "Every second place"
is now counted and no longer arithmetic; it still comes from a day's plan, not from a played day.

## The points

1. **Six a task, anywhere: adopted that it is wrong.** The first task has to be seen, and my "nearness does nothing" came
   from a trial that was hardly nearness. Held: not *only* nearest first. With that, the far half of a route has a tag on
   0 to 4% of the way up to three tasks and 18% at eight. The proposed order keeps the near start and mends the far end
   as tasks are added. What it does not mend, said plainly: after one task the far half is empty here too, and the paint
   stays somewhat thicker near home to the end. I called that a fault in the critique; at 48% against 25% I take it for
   the first tasks being seen.
2. **What a spot keeps clear of: adopted whole.** Blank wall on both sides; no alley ground
   (`map.tile_at() == TileType.ALLEY`) within 3 tiles. I checked the passage: `alley_lots()` holds through-alleys only,
   `CityGenerator` and `_repaint_block()` lay a courtyard's passage as alley ground, and a mark is placed by that tile
   type. My filter missed it. With both checks and my 12 tiles there are 62 to 73 places, enough for 5 a task and more.
3. **Trucks from the second task: adopted.** None at one task. The steeper of the two ramps is my pick: a tenth for each
   task counted, nothing at one. A tenth for each task *after the first* gives 0.11 on day 8 and 0.47 on day 14, hardly
   different; I do not mind either.
   **The count on the walk out of the city: adopted.** The last night's step does earn progress. The count is held at 8.
4. **Cells kept free of posters: held, in a smaller and better form.** Two of the three costs go away:
   - **Only the dawn skips, and only a cell with no sheet yet.** A crew pastes a kept cell like any other, and from then on
     it is an ordinary cell. So no crew works round a hole, no queue changes, `_job_for()` is not touched, and "every
     other sheet hangs where it hung before" is true of crews too.
   - **16 cells, not 43**: every second one of the 32 places that can ever stand.
   - What remains: at most 16 walls can have one clean cell, for a player who never helps as well. That touches "darker
     uniform sheets ... covering whole walls in act III", the orchestrator's words that the player called "already good"
     (PLAYTEST-119). One clean cell in a wall still reads as a covered wall, I think; a picture has to show it.

   With it a route at eight tasks passes about 2.2 tags on wall and 1.9 on paper. **Not a question for the player:** they
   said "on buildings and posters" (#2259), and without this it is posters only. It is shown to them, with the gap, in
   the pictures of its own pull request, and stands under "Proposed, not asked for".
5. **The boxy truck's place: adopted that it is not this plan's to decide; held that it is not a question for the player.**
   The entry busy-marten says the placing is the orchestrator's pick and "is built without asking first". So it goes to
   the orchestrator, now, before that entry is built, with the table above; the player overturns it on the picture if
   they like. The truck's step does not care which is chosen.
6. **Who refreshes the count: adopted that the trucks must not hang on the poster walls; held that `progress_at_dawn()`
   read live is not the cure.** `finish_day()` photographs the run after a won day too, so that number rises while the old
   day's city still stands. The cure for both: `SimulationBuilder` connects `graffiti.count_the_tasks` to `day_dressed`
   itself, before the walls' connection. The walls and the events then both only ask. A test holds the order.
7. **Step 2 is too much: adopted.** Split as below.
8. **Smaller: adopted.** The seed and the resistance's part are handed in, not the run. A test that a saved and loaded run
   shows the same tags. Tests for what a place keeps clear of. The sign by the place's number modulo three, the pair
   modulo four, so neighbors on the list share neither. The shop's row says: one sign, two colors, never on a shop nor
   beside one. On `sign`: thanks for the correction; the word stays `Sign`.

Also taken from `design.md`: the shift of up to 6px along the wall; the count as a table per number of tasks; the check
that the posters' data is the same at no task and at eight but for the kept cells.

## My proposal for the joint plan

| Difference | Proposal |
|---|---|
| Tags a task | **4**, so 0, 4, 8, ... 32; a table, held at eight tasks; counted once at dawn, from day 7 |
| How a spot is chosen | One list for the run: blank wall on both sides, 3 tiles from any alley ground, 12 tiles apart; the first task's four are the nearest to her door, then each task the nearest one left and three from the shuffle |
| Cells kept free | Every second place of the 32 (16 cells): the dawn never hangs the *first* sheet there; crews paste as always |
| Over and under | Paint over a sheet that is whole and hung at dawn; beneath one torn, or pasted today; nothing is ever hidden for the day |
| Trucks' share | None at 0 and 1 task; then a tenth for each task: 0.2 at two to 0.8 at eight; two values from a seeded generator, never `hash() % 4` |
| Where the boxy truck stands | To the orchestrator before busy-marten is built: before shops, and at every second place elsewhere. With shops only, a sprayed truck is met on 0 to 5% of routes |
| Steps | (1) the `--tasks N` flag, now; (2) the eight pictures on the pages, now, or with 3 and 6 if a check refuses art nobody draws; (3) the tags over whatever the cell holds, after the fire's change of `building.gd`; (4) paint beneath a torn or fresh sheet, right after 3; (5) the kept cells; (6) the sprayed truck, after 3 and both delivery bodies |
| Classes | `Graffiti` (list, count, truck), `GraffitiLook`, `PosterWalls` hands paint and paper over together; no `BlankWalls`, no new node |
| For the player | Nothing to answer before building |

Five a task is the next best and I would not fight it: a little more at every step, 38% of the way at the end against 33%.
Three is too few with any order that reaches past her own streets.
