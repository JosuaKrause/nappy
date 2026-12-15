# The resistance's graffiti: the joint plan

Drafted by the Fable planner from `docs/evidence/amber-plover-plans-2026-12-14/discussion/r1-fable.md` and `docs/evidence/amber-plover-plans-2026-12-14/discussion/r1-opus.md`, and signed by both.
It is what the builders work from: the decisions first, then one section for each pull request. The two plans it
replaces are `docs/evidence/amber-plover-plans-2026-12-14/design.md` and `docs/evidence/amber-plover-plans-2026-12-14/plan-opus.md`; where one of them says something else, this file holds. Every figure is
from a probe in `docs/evidence/amber-plover-plans-2026-12-14/probes-fable/` or `docs/evidence/amber-plover-plans-2026-12-14/probes-opus/` (ten cities, every route of days 7 to 14, a tag counted as seen when
its 32 by 30 box meets the view at a cell's middle), read against main when it was signed; none is from a played day.

The entries it builds: amber-plover, graffiti on buildings and posters grows with the resistance's tasks (pull requests
3 and 4), and the sprayed delivery truck of quiet-bunny, the repair vans and the clean and sprayed delivery truck, with
the signs of pebbly-squirrel, the three signs in four color pairs (pull request 6).

## What is decided

### The numbers

A **tag** is one sprayed sign of the resistance on a building's front: the sprout, the two birds or the closed eye, in
one of four color pairs. The count is read once at each dawn, so a task done today shows tomorrow, and a player who
never helps sees clean walls and clean trucks (inbox #2268 in fluffy-finch).

| Tasks done at dawn | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|---|
| Tags standing | 0 | 4 | 8 | 12 | 16 | 20 | 24 | 28 | 32 |
| Share of the boxy delivery trucks sprayed (proposed, not asked for: see "For the player") | 0 | 0 | 0.2 | 0.3 | 0.4 | 0.5 | 0.6 | 0.7 | 0.8 |

Eight tasks earn progress, on days 6 to 13, so the first tags stand on day 7. The last night's step counts as a ninth;
the count is held at eight. The day the truck holds the task, day 7, has at most one task counted and so no sprayed
truck.

What a route shows, every task done on its day (`docs/evidence/amber-plover-plans-2026-12-14/probes-opus/run-8.txt`, the rows `joint x4`):

| Day (tasks) | 7 (1) | 8 (2) | 9 (3) | 10 (4) | 11 (5) | 12 (6) | 13 (7) | 14 (8) |
|---|---|---|---|---|---|---|---|---|
| Tags a route passes | 1.10 | 1.62 | 2.21 | 2.45 | 2.65 | 3.36 | 3.61 | 4.11 |
| Routes that pass none | 14% | 7% | 10% | 5% | 7% | 3% | 6% | 1% |
| Share of the way with a tag in view | 9% | 15% | 18% | 20% | 23% | 27% | 30% | 33% |
| Routes that pass a sprayed truck | 0% | 16% | 19% | 25% | 17% | 20% | 37% | 32% |

With one task only, 14 to 22% of the routes of days 7 to 14 pass no tag. On day 14 a tag is in view on 48% of the
half of a route near her door and on 25% of the far half; two are in view at once on 4.3% of the way. Of the 4.11 a
route passes then, 1.88 lie on a sheet and the rest on bare wall. Five a task is the next value if playing shows the
growth too faint (4.64 a route and 38% of the way on day 14); it is one line of the table.

### Where a tag stands

**The candidates**, read once when the city is stood. A cell is one tile-wide stretch of a building's ground floor,
keyed as the posters key it, by the sidewalk tile in front of it:
1. it is a cell the posters can hang on (`PosterWalls`, the node that pastes and hands over the sheets, holds them by
   building in `_walls`), so it is blank wall facing a sidewalk, never a door, a window, a storefront or a shuttered
   shop with its own tag;
2. the cells on both sides of it, in the same building, are such cells too, so no door, shop or fire escape is beside
   it (a fire escape's platform reaches 8 pixels into the next column and is drawn in front);
3. no tile of the 7 by 7 around the wall's own tile is alley ground (`map.tile_at()` answers
   `GameEnums.TileType.ALLEY`). That is the ground a chalk mark, the task's place, is put on, a courtyard's passage
   included, which `CityMap.alley_lots()` does not list.

**The list**, worked out once for the run from the candidates. Checked before a place is accepted, never repaired:
1. Sort by y, then x. Shuffle with the generator `run.run_rng("graffiti")`, a stream nothing else draws from, from the
   last index down (`j = rng.randi_range(0, i)`, swap), which is the order both probes use.
2. Take them in that order and keep one only if it is 12 tiles or more, the larger of across and down, from every one
   kept. 62 to 73 places a city.
3. Order them. How many places a task takes is the table's step, `GRAFFITI_AFTER_TASKS[n] - GRAFFITI_AFTER_TASKS[n - 1]`,
   four today, and never a number of its own. The first task's are the kept places nearest her door (steps across plus
   down from `map.home_tile()`, ties by y then x). Every later task takes first the nearest place still free, then the
   rest of its step in the shuffle's order. The list ends at the table's last number, 32 today, or where the places do.
4. The place at position i wears sign `(i + s) % 3` and pair `(i + p) % 4`, so twelve places in a row are twelve
   looks and neighbors on the list share neither; s, p and each place's shift along the wall, -6 to 6 pixels, are
   drawn from the same generator after the shuffle, s first, then p, then the shifts in the list's order.

**After n tasks the first `Tuning.GRAFFITI_AFTER_TASKS[n]` places stand.** A tag never moves and never changes its
look; a new task adds four. Nothing is saved: the list comes from the seed and the count from the run. A burnt
building draws no tag, as it draws no poster, and the tag is not moved. A boarded or worn one keeps it. The walk out
of the city after day 14 shows the tags as its own dawn counts them.

**Wall places.** The places at even positions (0, 2, ... 30) are wall places, 16 cells: the dawn's pasting never
hangs the *first* sheet on one. A poster crew pastes it like any other cell, and from then on it is an ordinary cell.
It holds from day 4 and for every player, so it tells nothing about the tasks. The other 16 carry their tag on the
wall until a sheet hangs there and on the sheet after.

**Paint and paper, one rule.** The paint lies over a sheet that is whole and hung at dawn, and beneath a sheet that
is torn or was pasted today. A crew pasting on a tagged cell covers the middle of the sign and its edges show round
the sheet (a sign is up to 30 pixels broad, a sheet 20); the next dawn it lies over again. Where she tears a sprayed
sheet, the sign is on the wall behind and the scrap that hangs is clean. The paint on the wall beside a sheet never
changes while she looks; only the paper does, torn by her or pasted by a crew.

### How it is told apart, tearing, and the policeman

- **The chalk mark**, the resistance's sign at a task's place, is one pale color on the ground of an alley; a tag is
  two colors with drips, upright on a front wall, never within three tiles of alley ground.
- **The shuttered shop's tag** is part of the shop's picture; a tag of the resistance is never on a storefront nor
  beside one, and is always one of the three signs in one of the four pairs.
- **A danger cue** is a filled triangle over a thing, a badge at the screen's edge or a rim round a figure, and moves
  with its source. A tag is flat on a wall, drawn beneath the door and the fire escape, and never moves, blinks or
  fades.
- **Nothing happens at a tag**: no thought, no arrow, no line she can read. Its look comes from its place on the list
  and means nothing, and its place is chosen without looking at any task, neither toward one nor away from one
  (PLAYTEST-02 14).
- **A sprayed poster tears like any other**: the same push, the same time, the same one in ten that somebody comes.
  The policeman minds the tearing and not the paint.

### The classes

Nothing new is a node, and nothing is saved.

| Piece | Layer, file | What it is |
|---|---|---|
| `GraffitiLook` | data, `src/city/graffiti_look.gd` | One tag's look: `enum Sign { SPROUT, TWO_BIRDS, CLOSED_EYE }`, the fill and the outline color, the shift along the wall. `static func of(which: Sign, pair: int, shift := 0.0)`, `which_sign()`, `fill()`, `outline()`, `shift()`. The four pairs are `Palette.GRAFFITI_PAIRS` in `src/palette.gd`, fill then outline: pink `c4708f` in pale green `9fcab0`, violet `5a4580` in sand `d2a684`, peach `e89f80` in dark teal `1f474a`, dark green `2f6b50` in rose `e8a9c0`. It names no picture. |
| `GraffitiPlaces` | model, `src/city/graffiti_places.gd` | The run's list as a value with no count in it: `static func of(cells: Array[Vector2i], home: Vector2i, rng: RandomNumberGenerator)`, `size()`, `index_of(tile)` (-1 for none), `look(i)`, `is_wall_place(i)`. |
| `Graffiti` | model, `src/city/graffiti.gd` | **The one place that derives how many tags stand** and which truck is sprayed. `_init(places, resistance: ResistanceRunState, run_seed: int)`, `static func none()`, `count_the_tasks()`, `tag_at(tile) -> GraffitiLook` or null, `keeps_bare(tile) -> bool`, `on_a_truck_at(tile) -> GraffitiLook` or null, `standing() -> int`. It holds the number it counted, never the run's live one. |
| `PosterWalls` | simulation, exists | `cells_for_tags()` (the candidates, since it holds the walls and the map), `wear(graffiti)`, and in `_refresh_wall()` the hand-over of paint with paper. |
| `Building` | world, exists | `hand_over_graffiti(over: Dictionary, under: Dictionary)`, column to `GraffitiLook`; drawn round `_draw_posters()`. |
| `SimulationBuilder.in_the_city()` | root, exists | Builds the three and wires them. |

The three new files get a line each in `FILES` of `tools/layer_map.py`, since `src/city/` is the world layer by
default. `Graffiti` is handed the seed and the resistance's part of the run, not the run. The numbers are in
`src/autoload/tuning.gd`: `GRAFFITI_AFTER_TASKS`, `GRAFFITI_TRUCK_TENTHS` (the table above times ten),
`GRAFFITI_SPACING` (12) and `GRAFFITI_ALLEY_CLEARANCE` (3). The last two are each read by one file, so
they are constants of that file, `GraffitiPlaces.SPACING` and `PosterWalls.GRAFFITI_ALLEY_CLEARANCE`, and
not in `Tuning` (the record amber-plover-cozy-magpie says why).

**The count is told at dawn by the dressing's own signal.** `SimulationBuilder` connects
`graffiti.count_the_tasks.unbind(2)` to `CityDressing.day_dressed` (the signal the city emits once a day's dressing is
done, on a day, on an authored scene's day and in the escape's city) on the line before the walls' own connection
to it, so the count is fresh when the walls are dressed and long before an event is placed. `count_the_tasks()` reads
`ResistanceRunState.progress()`, capped at eight: at that moment it is the dawn's number on every path (a day
photographs it just before, a retried day has been given it back, a save is written only when the two agree, and the
escape runs no resistance). Between a won day and the next dawn the run's number rises and the held one does not.

## The two points left, settled

**Each later task takes the nearest place still free first: yes, the Opus order.** Both orders on the same places,
four a task, the first task's four nearest in both (`docs/evidence/amber-plover-plans-2026-12-14/probes-fable/graffiti_round1_mix.out.txt`, the rows `4 a task, 4
near`, against `docs/evidence/amber-plover-plans-2026-12-14/probes-opus/run-8.txt`):

| | Later tasks all from the shuffle | One nearest, three from the shuffle |
|---|---|---|
| Routes that pass a tag of the newest task, days 8 to 14 | 19 to 28% | 27 to 44% |
| Day 8: tags a route passes, routes with none | 1.54, 11% | 1.62, 7% |
| Day 14: tags a route passes | 3.54 | 4.11 |
| Day 14: in view on the half near her door, on the far half | 38%, 25% | 48%, 25% |
| Day 14: two in view at once | 2.5% | 4.3% |

The item is judged by each task showing a little more, and that is the row it improves, by half again. The far half
of a route loses nothing. Its price is paint somewhat thicker near her door to the end, 48% against 25%, which
`docs/evidence/amber-plover-plans-2026-12-14/design.md`'s own order had at 51 against 18.

**Who triggers the count: the dressing's signal, connected in `SimulationBuilder`, the Opus proposal.** I proposed
`DayDirector` (the object that runs a walk's start in order), right after `calendar.begin_day()`. The code is against
it: that call stands under `if _spec.photographs_the_dawn()`, which the escape's city answers with no, although that
city is dressed and shows walls; and the director holds neither the walls nor anything built for one city, which
`SimulationBuilder` does, where the walls' own connection to `day_dressed` already stands
(`world.day_dressed.connect(posters.dress_for)`). The signal fires on all three ways a city is dressed. What my
objection asked for holds in it: the trucks do not hang on the poster walls having been dressed, and no new accessor
of the dawn's count is needed.

## The pull requests

Each is one mechanism, follows the skills its files name, and embeds its pictures in its own description. The stills
are taken with the same seed and place at each count, `--seed N --day D --tasks T`.

Pull request 4 finishes amber-plover and 6 finishes the third item of quiet-bunny and the truck's item of
pebbly-squirrel: each takes its entry out of the queue and writes its record (the skill **committing**).

### 1. The developer's flag `--tasks N`

- **Mechanism:** a fresh run starts with N tasks of the resistance counted (0 to 8), so a late day can be looked at
  with any count. Without it nobody can photograph 3 to 6.
- **Files:** `src/dev/dev_flags.gd` (the parsing beside `--nerves`, the line in the flag list at its top, a refusal
  of anything but a whole number from 0 to 8), `src/run_config.gd`, `src/main.gd` (`_apply_the_mode_flags()` sets
  `resistance().set_progress(n)` before the first dawn, which then photographs it). `README.md`, the table of the flags, beside `--nerves`. The flag's
  help says that five or more also offers the last night's sabotage, since that reads the same number.
- **Tests:** `tests/test_run_config.gd`: the flag reaches the run's configuration; a value out of range is refused
  with the flag's own warning (broken by clamping silently). One in the suite that covers `main`'s flags, if there is
  one, that the run's first dawn holds N (broken by setting it after the dawn).
- **Pictures:** none.
- **Waits for:** nothing.

### 2. The eight pictures on the atlas pages

- **Mechanism:** the approved layers are in the game's atlas: an outline and a fill for each of the three signs on a
  wall, and for the truck's sprout. White and gray shapes, tinted when drawn.
- **Files:** `docs/evidence/resistance-graffiti-2026-12-14/layers/*.svg` copied to `art/graffiti/`;
  `assets/atlases/membership.json`, the six wall layers in the group `buildings` and the two of the truck in `events`. The region's name is the path under `art/` without the ending,
  `graffiti/sprout_wall_outline`: one folder and one slash, the shape `tests/test_atlas_events.gd` reads a picture's name
  by, so no folder inside `art/buildings/` or `art/events/`.
- **Tests:** the atlas checks `tools/lint.sh` runs; `tools/bake-atlases.sh --force` and the two pages' sizes before
  and after, said in the description if a page grows a step.
- **Pictures:** the two baked pages' new regions, enlarged.
- **Waits for:** nothing. If a check refuses a member no code draws, the six go into 3 and the two into 6.

### 3. Tags on walls and posters, paint over or beneath the paper

- **Mechanism:** after n tasks the first places of the run's list wear their sign, on the wall or the sheet, by the
  rule of paint and paper. Everything under "What is decided" but the wall places and the truck.
- **Files:** new `src/city/graffiti_look.gd`, `src/city/graffiti_places.gd` (without `is_wall_place()`),
  `src/city/graffiti.gd` (without `keeps_bare()` and `on_a_truck_at()`); `tools/layer_map.py`; `src/palette.gd`;
  `src/autoload/tuning.gd` (without `GRAFFITI_TRUCK_TENTHS`);
  `src/city/poster_walls.gd`; `src/city/building.gd`; `src/simulation_builder.gd`; `docs/CITY.md` and
  `docs/GRAPHICS.md`.
- **`PosterWalls`:** `cells_for_tags()` beside `fronts()`. `wear(graffiti)`, default `Graffiti.none()`.
  It keeps the object alive: a signal's connection does not hold a `RefCounted`.
  `dress_for()` empties a set `_pasted_today` first; `_work_the_crews()` adds the cell it pasted before it calls
  `_refresh_wall()`, or the new sheet would be drawn under the paint. `_refresh_wall()`
  asks `tag_at(tile)` for each cell and puts the look in `under` if a sheet hangs there and it is torn
  (`PosterState.is_torn()`) or in `_pasted_today`, else in `over`, and hands both to the building with the sheets.
  At the end of `dress_for()` it writes one line to the run log if any stand, with the walls' own kind:
  `trace.note("scar", "12 tags of the resistance stand")`, the number from `standing()`. Written, never read.
- **`Building`:** in `_draw()`, the tags beneath, then `_draw_posters()`, then the tags over, then
  `_draw_front_overlay()` as now, so a door and a fire escape stay in front. A tag is two calls of
  `_front_drawer.paint()` (the drawer that paints a region of the page tinted) at `_cell(col, 0)` plus the shift and
  4 pixels up, the outline first, then the fill. None on a burnt building.
- **Tests:**

| Suite | Holds | Broken by |
|---|---|---|
| `test_graffiti_places.gd` (new) | No two places under 12 tiles apart, and the same list whatever order the cells are handed in | leaving out the sort or the check |
| | The first four are the nearest to the home tile; positions 4, 8, ... 28 are each the nearest still free; the places between them are not in the order of distance | sorting the whole list by distance |
| | Twelve places in a row wear twelve looks; every shift is within 6 pixels | a look drawn at random |
| | On a made grid of three cells the list has three | an index past the list |
| `test_graffiti.gd` (new) | No task: no tag on any tile. After n + 1 tasks every tag of n stands with its look, and four more | places drawn anew for each count |
| | The run's count moves after `count_the_tasks()`: nothing changes until it is called again; nine counts as eight | a live reading; an index past the table |
| | The count goes down: the newest go | adding instead of deriving |
| `test_posters.gd` | A crew's sheet on a tagged cell: the tag is handed as beneath that day and as over after the next dawn | never clearing `_pasted_today` |
| | A torn sprayed sheet: the same marble as without paint, and the tag handed as beneath | a rule for paint in `_tear()` |
| | No candidate has a neighbor that is not a poster cell, nor alley ground within three tiles, a courtyard's passage included | asking `alley_lots()` |
| | `run.posters().to_data()` over days 4 to 14 is the same with no task and with eight | a tag that pastes or tears |
| `test_front_graffiti.gd` (new): a `Building` with `tests/recording_front_drawer.gd`, and for the sheet a fake `PosterArt` handed in by `use_poster_art()` whose `texture_for()` adds a line to the same record, since a sheet is not painted through the front drawer | A tag paints outline, then fill, each in its color, at its shift; beneath before the sheet and over after it, both before the door and the fire escape; a burnt front paints none | swapped order or color; the order in `_draw()`; the missing return |
| `test_simulation_builder.gd` | The count is told before the walls are dressed on `day_dressed`; a city stood with a run of three tasks shows twelve after the dawn and none before | the two connections swapped |

- **Pictures:** one street at 0, 1, 3 and 8 tasks, by day and at dusk; a torn sprayed sheet; a sheet a crew has just
  pasted over a tag; the tag nearest to a chalk mark's alley; one beside a shuttered shop's street; a burnt building
  that holds a place. And the cost: the `frame` lines of two run logs of the same still at `--tasks 0` and
  `--tasks 8` (draw calls must not rise), and the time of `SimulationBuilder.in_the_city()` with and without (the
  list took 9 to 18 ms a city in `docs/evidence/amber-plover-plans-2026-12-14/probes-fable/graffiti_plan_cost.out.txt`, most of it reading the walls the posters
  already read).
- **Waits for:** the fire in the game's change of `building.gd` to merge; 1 for its pictures; 2. The three new
  files and their two suites can be written before.

### 4. The 16 wall places

- **Mechanism:** the dawn's pasting never hangs the first sheet on a wall place, so half of the tags are seen on
  bare wall ("on buildings and posters", inbox #2259 in fluffy-finch).
- **Files:** `src/city/graffiti.gd` (`keeps_bare()`: a place at an even position, the same answer at any count);
  `src/city/graffiti_places.gd` (`is_wall_place()`);
  `src/city/poster_walls.gd`: `_paste_one()` (the function that pastes one sheet on one cell, for the dawn and the crews
  alike) gets a last parameter, `may_hang_the_first := true`. It takes its two values, then returns if that is false
  and `PosterState.has_sheet()` says none hangs there. Only the first loop of `_paste_the_dawn()`, over the cells the
  wall's working covers, hands it `not _graffiti.keeps_bare(tile)`. The dawn's second loop, over torn sheets, a crew's
  call and `_job_for()` are untouched.
  `docs/CITY.md`, the posters' paragraph.
- **Tests:** `test_graffiti.gd`: `keeps_bare()` is the same at no task and at eight, true of 16 cells. `test_posters.gd`:
  over days 4 to 14 with no crew, a kept cell has no sheet and **every other cell's sheet is the same** as with
  `Graffiti.none()` (broken by returning before the two values are drawn); a crew pastes a kept cell, and the next
  dawn may paste over it (broken by skipping in `_paste_one()` for every caller).
- **Pictures:** a wall of uniform sheets with its one clean cell, at no task and at eight tasks, before and after the
  change; and, as text, the sheets of 8 seeds before and after, the same but for those cells.
- **Waits for:** 3. It is apart because it alone changes what a player who never helps sees: at most 16 walls with one
  clean cell, in act III's walls of uniform sheets too. Proposed, not asked for, and shown to the player here.

### 5. Both delivery bodies (the entry busy-marten's own pull request, not a step of this plan)

- **What this plan asks of it:** the boxy truck stands before shops always and at every second place elsewhere, by
  `LookSpec.variant_at()` with two pictures (what already picks a row's picture by its tile), and the live event answers
  which body it has. Before shops only, a route has 0.01 to 0.21 boxy trucks in view and a sprayed one is met on
  0 to 5% of routes.
- **Whose it is:** where each body stands is the orchestrator's pick in that entry, built without asking first and
  open to the player's overturn. It is changed there, now, before the entry is built.
- **Waits for:** the police car and the unmarked van, as that entry says.

### 6. The sprayed truck

- **Mechanism:** a boxy delivery truck parked at a tile is sprayed or clean by the tasks counted at dawn, with the
  sprout alone in one of the four pairs. Decided when the truck is placed and kept, so a truck on the screen never
  changes, nor one that streams out and back in.
- **The dice:** `on_a_truck_at(tile)` seeds a `RandomNumberGenerator` with
  `hash("%d:%d:%d:graffiti-truck" % [run_seed, tile.x, tile.y])`. Its first value below
  `GRAFFITI_TRUCK_TENTHS[tasks] / 10.0` means sprayed; its second, `randi_range(0, 3)`, is the pair. The day is not
  in the seed, so a place sprayed at three tasks is sprayed at four. Never `hash(...) % 4`: a string's hash modulo 4
  is the sum of its letters, which gave two pairs of four (`docs/evidence/amber-plover-plans-2026-12-14/probes-opus/run-6.txt`).
- **Files:** `src/city/graffiti.gd`; `src/autoload/tuning.gd`; `src/events/data/parts/look_spec.gd`
  (`wearing_paint()`, `wears_paint()`, stated by the row `delivery_van` alone); `src/events/data/event_catalogue.gd`;
  `src/events/simulation/event_surroundings.gd` (`sprayed_by(graffiti)`, `graffiti()`, default none);
  `src/simulation_builder.gd`; `src/events/simulation/event_instance.gd` (`_paint`, read in `setup()` and `move_to()`
  beside the picture's variant, `paint()`); `src/events/simulation/views/event_pictures.gd` (the two pictures' names);
  `src/events/simulation/views/event_vehicle_look.gd` (if the body is the boxy truck, it shows its side heading east,
  the one way the game parks it, and `paint()` is not null: outline then fill at 3 across and 20 down from the truck
  picture's corner, with `EventDrawer.paint()`, which takes a color; no other view wears paint). The 3 and 20 are
  measured on the evidence's `boxy_truck_east.png`; if pull request 5's picture has another size or corner, they are
  measured again there. The thought bubble and the badge at the screen's edge show the clean truck; `docs/EVENTS.md`.
- **Tests:** `test_graffiti.gd`: no sprayed truck at no task and at one; a truck sprayed at n is sprayed at n + 1 in
  the same pair and wears the sprout; **every pair comes up** among the sprayed trucks of a few hundred tiles; and at
  five tasks, over a grid of at least 1000 tiles, a tile and the one two east of it are both clean on 15 to 35% of the
  places (a fair roll gives 25%; a hash modulo 4 gives 6% and fails).
  `test_look_spec.gd`, `test_event_redraw.gd`: the instance keeps its paint when the count moves; a row that wears
  none asks nothing. `test_event_views.gd`: the boxy truck with paint draws body, outline, fill; the plain van never.
  `test_simulation_builder.gd`: the walls and the events are handed the same object.
- **Pictures:** a street with a clean and a sprayed boxy truck and the plain van; the four pairs on the truck by day
  and at dusk; and the count of sprayed trucks in view over a played day at two and at eight tasks, put where this
  file has a probe's figures.
- **Waits for:** 3 and 5; not 4.

## Signed

Both planners sign this text: the Fable planner drafted it, the Opus planner signed it with fifteen corrections
(`docs/evidence/amber-plover-plans-2026-12-14/discussion/r2-opus.md`), which are worked in. Nothing is still disagreed.

## For the player

Nothing to answer before building. Three things are proposed and not asked for, and the player may overturn each: the
16 wall places and the boxy truck at every second place, shown in their own pull requests; and the trucks starting one
task after the walls (none sprayed at one task while four tags stand) with the ramp of a tenth a task, the planners'
numbers, against the player's "yes the truck should follow the same rule" (inbox #2268 in fluffy-finch). The reason is
that on day 7 a truck holds the task, so a sprayed truck would read as a pointer to it. It is built as planned meanwhile
and judged by playing.

## Seen on the way

- **The grass pictures may run in step along a row**, the same fault as the truck's, in `src/visuals/ground_layers.gd`: the
  entry that holds it is "The grass pictures may run in step along a row", filed apart from this plan.
- **The escape's city is dressed without the dawn being photographed** (`DaySpec`'s `_photographs_the_dawn` is false
  there), so anything that reads the run "at dawn" there reads what the last won day left.
