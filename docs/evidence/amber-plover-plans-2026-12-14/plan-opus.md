# The resistance's graffiti: the Opus plan

Measured from a detached checkout of `7ec245eda` (main). The probes and what they printed are in `probes-opus/`.
"Measured" below means one of them printed it; "estimated" and "my pick" say so. A "route" is one route of a day's
route tree, read at every 2-tile cell of it; "seen" is a tag in the 640x360 view round that cell.

## The design in short

- **6 tags for every task she has completed**, counted at dawn, 48 at the most (8 tasks). The earliest are there on
  day 7, the morning after the first task can be done. A player who never helps sees none, ever.
- **Where the tags stand is one fixed list for the run**, worked out from the seed: after n tasks the first 6n of it
  stand. So a tag never moves, a task only adds, a lost day takes back what its task added, and nothing is saved.
- **Every second place on the list is a wall place, kept free of posters for the whole run.** Without this almost
  every tag would be on a poster: 97% of the cells are papered by day 12 (measured).
- **A delivery truck is sprayed by the same count**: one truck in ten for each task, so eight in ten after all eight.
- **The sprayed body must stand on ordinary streets.** The pick in the queue (the boxy truck only before shops)
  leaves a sprayed truck on about one route in thirty to fifty. This is the plan's one change to another entry.

## 1. Numbers

Two constants in `src/autoload/tuning.gd`, both **balance** numbers:

- `GRAFFITI_PER_TASK := 6`: the tags one completed task adds.
- `GRAFFITI_TRUCK_SHARE_PER_TASK := 0.1`: the share of delivery trucks one completed task turns.

No constant for the maximum (it is tasks x 6; the list is longer, 80 to 85 places) and none for a first day: there are
8 tasks, one a day on days 6 to 13, so the first dawn with a task behind it is day 7. "Later days" follows by itself.
Two traps: `Tuning.RESISTANCE_GOAL` is 5, the number that earns the ending, and is **not** the number of tasks; a
pickup is a step but not a task, so the count read is `ResistanceRunState.progress()`, never `completed_steps().size()`.

**Walls and posters, when every task is done on its day** (measured, 8 seeds, the scheme of section 2):

| Dawn of day | Tasks | Tags in the city | Seen on a route | of them on a poster | Routes with none | Share of the way with one in view | Most on one route |
|---|---|---|---|---|---|---|---|
| 1 to 6 | 0 | 0 | 0 | 0 | all | 0 | 0 |
| 7 | 1 | 6 | 0.70 | 0.13 | 53% | 5% | 5 |
| 8 | 2 | 12 | 0.84 | 0.28 | 51% | 7% | 5 |
| 9 | 3 | 18 | 1.88 | 0.74 | 22% | 15% | 6 |
| 10 | 4 | 24 | 2.17 | 0.93 | 16% | 18% | 9 |
| 11 | 5 | 30 | 3.15 | 1.62 | 8% | 25% | 10 |
| 12 | 6 | 36 | 3.62 | 1.95 | 5% | 27% | 9 |
| 13 | 7 | 42 | 4.36 | 2.12 | 8% | 31% | 15 |
| 14 | 8 | 48 | 4.70 | 2.05 | 4% | 35% | 15 |

Two tags are in view at once on at most 5% of the way (day 14 with all 8 tasks), and on under 2% up to day 12.
Someone who did only 1, 3 or 5 tasks sees 0.43, 1.61 or 2.88 on a route of day 14. In words: after the first task a
tag on every second walk, in the middle one or two a walk, at the end four or five. 48 tags stand on 48 of about 550
cells that could carry a poster.

**Against it, on the same cities:** 5 a task gives 0.57 rising to 4.00 and only 40% of routes meet the first task's
tags; 8 for the first and 6 after gives 0.88 and 4.86, and is a second rule for one tenth of a tag. 4 a task
(an earlier run, slightly different placement) leaves 2.91 at the end. 6 is the fewest at which the first completed
task is noticed on about half the walks. It is one number and the player can turn it after seeing it.

**Trucks.** Counted with the pairs that close streets (`SealPlanner`), which are most of them (measured):

| Day | Delivery vehicles in the city | Seen on a route | before shops, seen on a route | Share sprayed | Sprayed, seen on a route (estimated) |
|---|---|---|---|---|---|
| 7 | 34 | 2.7 | 0.21 | 10% | 0.14 |
| 8 | 35 | 2.5 | 0.15 | 20% | 0.25 |
| 9 | 13 | 1.1 | 0.11 | 30% | 0.16 |
| 10 | 17 | 1.2 | 0.00 | 40% | 0.23 |
| 11 | 15 | 1.2 | 0.05 | 50% | 0.30 |
| 12 | 14 | 0.8 | 0.02 | 60% | 0.24 |
| 13 | 17 | 1.5 | 0.17 | 70% | 0.51 |
| 14 | 13 | 1.1 | 0.04 | 80% | 0.45 |

The last column is "seen on a route" x the share x **one half**, the half being the next paragraph.

**The finding about the truck.** The entry busy-marten (both delivery bodies in the game) has the orchestrator's pick,
open to overturn, that the boxy truck stands before shops and the plain van on the streets people live in. Only 8 of a
city's about 120 blocks are shops, so a boxy truck is seen on a route 0.00 to 0.21 times, and a *sprayed* one about
0.03 times. The player's "the truck should follow the same rule" would be built and never met. **My pick: the boxy
truck stands before shops always, and at every second place elsewhere, by a hash of the tile**, which is how a row
picks among its pictures today (`LookSpec.variant_at()`). It keeps the player's words ("can be used for different
places / variety"), loses only "the plain van alone on residential streets", and costs no picture. The other way, a
sprout on the plain van as well, needs a ninth and tenth picture fitted to the short panel beside its sliding door,
and the player's yes; not picked. If busy-marten lands unchanged, the truck's step still works and is simply rare.

A truck's paint is **not** tied to the task: the truck that carries day 7's package is drawn by the same hash as any
other, so a sprayed truck neither marks it nor rules it out (PLAYTEST-02 14).

## 2. Placement

**The candidates** are the cells that can carry a poster, `PosterWalls.fronts()`: one entry per cell, named by the
sidewalk tile in front of it. They are already only blank ground-floor wall: `Building.blank_ground_floor_cells()`
leaves out windows, doors, storefronts (the shuttered shop with its own tag is one), the portico, every fire escape's
column, one-row fronts, the power station and the whole of her own block. A measured 531 to 579 a city, and **the same
list in the same order** in a city built on any of the 14 days, over a kept or a fresh map (28 of 28 on three seeds).
So no new test of doors or windows is written; that is the one place that already decides them.

**One more filter:** a cell within 2 tiles of an alley's ground (`CityMap.alley_lots()`, each grown by 2) is out, so no
paint stands at the mouth where the chalk mark lies. 498 to 560 are left.

**The list**, worked out once when the city is stood:

1. Sort the candidates by y, then x, so the order does not rest on how the buildings were listed.
2. Shuffle them with `run.run_rng("graffiti")`, a stream of its own. Nothing else draws from it, so no existing draw
   moves.
3. Take them in that order; keep one only if it is **12 tiles or more** (the larger of the two distances across and
   down) from every one already kept. A refused cell is dropped, never shifted: checked, not repaired.
4. Beside each kept one, its look from a bag of the twelve (three signs x four pairs), emptied before it is refilled,
   from the same stream.

This gives 80 to 85 places (measured on 8 seeds), always more than 48. 8 tiles would let two tags share most views; 16
gives only 31 to 38 places, too few.

**After n tasks the first 6n stand.** A tag stays from day to day on its cell, with its look. A new task's six come
anywhere in the city. (Putting one of every six near her home was measured: it changed almost nothing, so it is out.)

**The count is read once a day, at dawn.** `complete_resistance_step()` raises `progress()` at once, in the middle of
the day, while walls are redrawn whenever she tears a sheet. Read live, six tags would appear at a tear. So the dawn
reads the number and the day keeps it. A lost day needs nothing: `give_back()` has put `progress()` back before the
retry's dawn. The same for going back to a checkpoint.

**Wall or poster.** The places at even positions on the list (0, 2, 4, ...) are **wall places**: the poster crews'
pasting leaves that cell bare for the whole run, whether or not a tag stands there yet. At odd positions nothing is
kept: the tag is on the wall until a sheet hangs there, then over the sheet. At all 8 tasks a route sees 2.65 on bare
wall and 2.05 on posters (measured).

- It holds for at most 43 of 550 cells, from the first pasting on day 4. It does not depend on the tasks, so it tells a
  player nothing, and a player who never helps has a few papered walls with one clean cell. A whole wall of uniform
  sheets can have such a gap.
- `PosterWalls._paste_one(tile, kind, rng)` takes its two values from the stream **first**, then returns if the cell is
  kept bare. So every other sheet of the run hangs where it hung before.
- `PosterWalls._job_for()` leaves such a cell out of a crew's queue (the same `continue` as a cell off the wall), or
  the crew would stand two seconds over nothing. `fronts()` still names the cell, so where crews are sited does not
  change.
- Turned down: taking sheets down at dawn (the record M180 says nothing but her takes a sheet down); choosing bare
  cells anew each day (tags would move, and by day 13 only 1% of the cells are bare); keeping a tag's state in the save.
- A run saved before this change can have a sheet on such a cell. The tag is then drawn over it. Nothing to migrate.

**Paint over paper, or paper over paint: one rule.** *The paint lies over a sheet that is whole and was hanging at dawn;
otherwise it lies beneath.*

- A crew pastes on a tagged cell while she watches: the new sheet covers the paint, whose edges show round it (the tag
  is about 28px wide, the sheet 20). The next dawn it is sprayed again and lies over.
- She tears a sprayed sheet: the paper that stays is clean, and where it came off the sign is on the wall behind.
  There is nothing to draw for it. Cutting the paint by the three tears would be truer to the last scrap and costs 18
  more composed pictures; not picked. Paint floating in the air where the paper is gone would be wrong.
- It stays so on the days after, until a crew or a dawn pastes there again.

**A burnt building** draws no tag, as it draws no poster (`Building._draw_posters()` returns for
`Condition.BURNT`). The tag is not moved elsewhere.

**The walk out of the city** (the escape after day 14) shows the walls as they are: tags included, counted at its
dawn like any other.

## 3. How it is told apart

| Beside it | What tells them apart |
|---|---|
| The chalk mark (a paper boat, pull request #2307) | The mark is one pale color, thin, on the **ground** of an alley; a tag is two colors with drips, upright on a front wall, never within 2 tiles of an alley. None of the three signs is the mark. |
| The shuttered shop's own tag | It is part of the shop's picture, on a shutter; the resistance's is never on a storefront and is always one of the three signs in two of the four pairs. |
| Every danger cue | A cue is a filled triangle over a thing, a badge at the screen's edge, or a rim round a figure, and moves with its source. A tag is flat on a wall, below the cues, has no triangle and no closed rim, and never moves, blinks or fades. The pair "violet in pale yellow" was turned down for looking like a danger's rim; the four in use are the player's yes (#2301). |
| A clickable or a hint | Nothing happens at a tag. No thought, no arrow, no line in the log she can see, nothing that says which task or where. Looks are drawn from a bag, so none of them means anything. |

**Tearing.** A sprayed poster tears like any other: same push, same time, same marble, same one in ten that somebody
comes. Nothing in `_push_to_tear()` or `_tear()` asks about paint. **The policeman does not mind paint**: no tag has a
field, a witness or an effect on anyone. Anything else would be a new rule about where to walk, which nobody asked for.

## 4. Classes

Four pieces. Nothing new is a node.

**`GraffitiLook`** (new, `src/city/graffiti_look.gd`, layer *data*, with a line in `FILES` of `tools/layer_map.py`,
since the folder's layer is *world*). One look: a sign, a fill color and an outline color. It does not change.

- `enum Sign { SPROUT, TWO_BIRDS, CLOSED_EYE }`
- `static func on_walls() -> Array[GraffitiLook]`: the twelve.
- `static func on_trucks() -> Array[GraffitiLook]`: the sprout in the four pairs.
- `func outline() -> Color`, `func fill() -> Color`, `func sign() -> Sign`.
- The colors are in `src/palette.gd`, the data file for colors: `GRAFFITI_PAIRS`, four [fill, outline]: pink `c4708f` in
  mint `9fcab0`; violet `5a4580` in tan `d2a684`; peach `e89f80` in deep green `1f474a`; dark green `2f6b50` in rose
  `e8a9c0`.
- It names no picture. Whoever draws knows its own: the wall's six are constants of `Building`, the truck's two of
  `EventPictures`, as every other picture of theirs is.

**`Graffiti`** (new, `src/city/graffiti.gd`, layer *model*, a line in `FILES`). **The one place that derives how many
tags stand**, where, and which truck is sprayed. `RefCounted`, one per city that is stood.

```
func _init(run: RunState, cells: Array[Vector2i])   # works out the list of places (section 2)
static func none() -> Graffiti                      # no run, no places: the default wherever none is handed in
func count_the_tasks() -> void                      # reads run.resistance().progress(); once, at each dawn
func tag_at(tile: Vector2i) -> GraffitiLook         # what stands at that cell today, or null
func keeps_bare(tile: Vector2i) -> bool             # a wall place, the same answer all run long
func on_a_truck_at(tile: Vector2i) -> GraffitiLook  # what a truck parked there wears today, or null
func standing() -> int                              # how many tags stand today: for the run log
```

- It holds the number of tasks it counted, never `progress()` itself. The city is **not** rebuilt between two days
  (`main._on_summary_continued()`, `NEXT_DAY`, starts the next day in the same city), so the count cannot be taken in
  the constructor, and reading it on every question would be the live reading section 2 rules out.
- `on_a_truck_at()`: a `RandomNumberGenerator` seeded with `hash("%d:%d:%d:graffiti-truck" % [seed, x, y])`, as
  `PosterWalls._job_for()` does. Its first value below `tasks x GRAFFITI_TRUCK_SHARE_PER_TASK` means sprayed, the second
  picks the pair. A place that is sprayed after 3 tasks is so after 4.
- It needs no signal, no save and no entry in the run's registry.

**`Building`** (world) gains one hand-over beside the posters':

- `func hand_over_graffiti(over: Dictionary, under: Dictionary) -> void`: column to `GraffitiLook`, the ones over the
  sheets and the ones beneath; stores them, `queue_redraw()`.
- In `_draw()`, round today's `_draw_posters()`: `_draw_graffiti(_graffiti_under)`, `_draw_posters()`,
  `_draw_graffiti(_graffiti_over)`, then `_draw_front_overlay()` as now, so a door, a portico and a fire escape stay in
  front. `_draw_graffiti()` returns for `Condition.BURNT`.
- A tag is two calls of the drawer the front already has: `_front_drawer.paint(self, picture, _cell(col, 0) +
  Vector2(0, -4), color)`, outline first, then fill. `FrontDrawer.paint()` takes a tint today. The canvas is 32x30, so
  it stays in its column and reaches 4px into the row above, below that row's sill.

**`PosterWalls`** (simulation) hands both over, since which of paint and paper is on top is one fact about one cell and
it alone knows when a sheet was pasted.

- `func wear(graffiti: Graffiti) -> void`, called after `setup()`, like `watch_events()`. Default `Graffiti.none()`.
- `dress_for()`, its first two lines: `_graffiti.count_the_tasks()`, `_pasted_today.clear()`. It runs on
  `CityDressing.day_dressed`, which is after `RunCalendar.begin_day()` and before any event is planned, so the trucks
  are placed under the count of their own dawn. It is also the escape's path.
- `_work_the_crews()` adds the tile it pasted to `_pasted_today`, a set. Not saved.
- `_refresh_wall()` asks `tag_at(tile)` for each cell of the wall and puts it in `under` if a sheet hangs there and
  (`is_torn(tile)` or it is in `_pasted_today`), else in `over`.
- `_paste_one()` and `_job_for()` ask `keeps_bare()` as section 2 says.

**`SimulationBuilder.in_the_city()`** puts it together, after `posters.setup(...)`:
`var graffiti := Graffiti.new(run, posters.cells_away_from(map.alley_lots()))`, `posters.wear(graffiti)`, and
`.sprayed_by(graffiti)` in the events' chain. `cells_away_from(lots)` is a small new method of `PosterWalls` beside
`fronts()`: the same cells less those within 2 tiles. The building the escape starts in has no city, and gets the
default none.

**The truck's side** (simulation):

- `EventSurroundings`: `func sprayed_by(graffiti: Graffiti)` and `func graffiti() -> Graffiti`, default none.
- `LookSpec`: `func wearing_paint() -> LookSpec` and `func wears_paint() -> bool`, so the row says it, not the code; only
  the row `delivery_van` states it.
- `EventInstance`: `_paint: GraffitiLook`, read once in `setup()`, and again in `move_to()`, beside `_picture_variant`:
  `_surroundings.graffiti().on_a_truck_at(tile)` if the look wears paint. `func paint() -> GraffitiLook`. Because the
  instance holds it and its answer is the same all day, a truck on the screen never changes, nor one that streams out
  and back in.
- `EventVehicleLook`, at `DELIVERY_VAN`: if the body is the boxy truck, its side view is up and `event.paint()` is not
  null, two calls of `EventDrawer.paint()` (it takes a color) at `(3, 20)` from the truck picture's top-left corner,
  mirrored with it if it is. The game parks it heading east only. The plain van never wears paint.
- The thought bubble and the edge badge read `EventPictures`, not the instance, so they show the clean truck.

**How the pictures reach the atlas.** The eight drawn layers of `docs/evidence/resistance-graffiti-2026-12-14/layers/`
are copied to `art/graffiti/` and named in `assets/atlases/membership.json`: the six for walls in the group
`buildings`, the two for the truck in the group `events`. The pages are baked on demand and are not in git. They are
white shapes; the tint is the color multiplied in as they are drawn. That is the cars' approach (#2273), and needs no
shader and no composing.

**Light and worn days.** Nothing to do: the day's light is the canvas's own color (`CanvasModulate`,
`City.set_daylight()`), so the paint darkens with the wall it is on. A building that is boarded or worn keeps its tag;
only a burnt one loses it.

**The run log** gets one line at each dawn that has any: `PosterWalls` writes
`trace.note("scar", "12 tags of the resistance stand after 2 tasks")`. Write, never read (skill **telemetry**).

## 5. Cost, and how it is measured

- **Draw:** two pictures a tag, from the page the wall itself is drawn from, in the building's own drawing, tinted by
  vertex color. So no new node, no new page, no shader and (expected, to be measured) no new draw call. A building is
  redrawn at the moments it is already redrawn: dawn, a crew's sheet, a tear. Nothing is asked per frame. The truck's
  two pictures are drawn when the truck is.
- **Dawn:** about 550 questions to a dictionary. **Standing the city:** one shuffle of 550 cells, and up to 85
  comparisons for each.
- **Store:** 8 SVG files, 19 KiB of pixels on two pages that exist. Nothing in the save.
- **Measure:** (a) the pages' sizes in `assets/atlases/baked/` before and after `tools/bake-atlases.sh --force`: if
  either page grows a step, say so in the pull request; (b) the same still with `--seed N --day 13 --tasks 0` and
  `--tasks 7`, at a place with two tags, and the `frame` lines of the two run logs (draw calls, renderable objects,
  primitives; `docs/TELEMETRY.md`, "What a frame cost"): objects may rise by the tags in view x 2, draw calls must not;
  (c) the time of `SimulationBuilder.in_the_city()` with and without, from a headless probe: under 5 ms, or the
  comparison goes through a grid of 12-tile squares. Evidence under `docs/evidence/`.

## 6. Tests

Each suite tests the module it is named for, with mocks. How thick the tags are on a route is a probe
(`probes-opus/graffiti_plan_opus_3.gd` is it), not a test.

| Suite | Test | What breaks it |
|---|---|---|
| `test_graffiti.gd` (new) | No task, no tag, no sprayed truck on any tile | a constant offset; counting days |
| | After n+1 tasks every tag of n stands, same cell, same look, and `GRAFFITI_PER_TASK` more | drawing the places anew for each count |
| | All 8 tasks are placed in full on a made grid of cells that holds them; on a grid of three cells, three stand | an index past the list |
| | No two places within the spacing, whatever order the cells are handed in, and the same places for both orders | leaving out the sort, or the check |
| | `progress()` moves after `count_the_tasks()`: nothing changes until it is called again | a live reading |
| | The count goes down again: the newest go | adding instead of deriving |
| | `keeps_bare()` is the same at 0 and at 8 tasks, for every second place | tying it to the count, which would let a wall tell |
| | A truck sprayed at n is so at n+1, in the same pair, and wears the sprout | a roll that mixes the count into the seed |
| | Making one draws nothing from any other stream of the run | a shared stream |
| `test_city_decay.gd` (it reads a front through `tests/recording_front_drawer.gd`), or a new `test_front_graffiti.gd` with the same drawer | A tag paints outline, then fill, each in its color | swapped order or color |
| | Over: after the sheet; under: before it; both before the door and the fire escape | the order in `_draw()` |
| | A burnt front paints none | the missing return |
| `test_posters.gd` | A cell kept bare is never pasted by a dawn or a crew, and **every other cell's sheet is the same** as with `Graffiti.none()`, over days 4 to 14 | returning before the two values are drawn |
| | A crew's queue names no such cell and is as long as its wall allows | the gap in the queue |
| | A sheet a crew pastes on a tagged cell lies over the tag that day, and under it after the next dawn | forgetting, or never clearing, `_pasted_today` |
| | Tearing a sprayed sheet: same marble as without paint, and the tag is handed over as beneath | a rule for paint in `_tear()` |
| `test_look_spec.gd`, `test_event_redraw.gd` | The instance keeps its paint when the count moves; a row that does not wear paint asks nothing | reading it in the drawing |
| `test_event_views.gd` | The boxy truck heading east with paint draws its body, then outline and fill at the spot; the plain van never; no paint draws the body alone | paint on the wrong body |
| `test_simulation_builder.gd` | The city's walls and events are handed the same object; no place within 2 tiles of an alley | two objects, whose counts could differ |

Mutate each rule once while writing (drop the sort, read live, return early in `_paste_one()`), see the test fail, and
say so in the pull request. Suites that hold a whole wall of uniform sheets use `Graffiti.none()`.

## 7. Steps

One mechanism a pull request.

1. **`--tasks N`, a developer's flag**: the run starts with N tasks counted, so a `--day 12` boot can be looked at.
   Without it nobody can photograph steps 2 to 5. `main._apply_the_mode_flags()` sets `resistance().set_progress(n)`
   beside `--nerves`, before the dawn.
   Files: `src/dev/dev_flags.gd`, `src/run_config.gd`, `src/main.gd`, the flag's line in the list at the top of `dev_flags.gd` (what `--help` and the cli-tools skill ask for).
   **Can start now.**
2. **The tags on walls and posters.** `Graffiti` without `keeps_bare()` and without the truck, `GraffitiLook`, the six
   pictures, the drawing, over and beneath, the run log's line.
   Files: `src/city/graffiti.gd`, `src/city/graffiti_look.gd`, `tools/layer_map.py`, `src/palette.gd`,
   `src/autoload/tuning.gd`, `src/city/building.gd`, `src/city/poster_walls.gd`, `src/simulation_builder.gd`,
   `art/graffiti/*.svg`, `assets/atlases/membership.json`, `docs/CITY.md`, `docs/GRAPHICS.md`, the suites.
   **Starts after** the fire builder's change of `building.gd` has merged (it rewrites the windows' part; this touches
   `_draw()` round `_draw_posters()` and one new hand-over). `graffiti.gd`, `graffiti_look.gd` and `test_graffiti.gd`
   can be written before that. For the player: stills of the same street at 0, 3 and 8 tasks, by day and at dusk, a
   torn and a freshly pasted one, and one beside the chalk boat (after #2307).
3. **Wall places are kept free of posters.** `keeps_bare()`, `_paste_one()`, `_job_for()`.
   Files: `graffiti.gd`, `poster_walls.gd`, the poster paragraph of `docs/CITY.md`, two suites. **After 2.** Apart,
   because it alone changes what a player who never helps sees. Proof: the walls' sheets before and after on 8 seeds,
   the same but for those cells.
4. **Both delivery bodies** is the entry busy-marten's own pull request, after the police car (#2267) and the unmarked
   van (#2309), as decided. This plan asks one thing of it: the boxy truck at every second place, not only before
   shops, and a name for the boxy body that `EventVehicleLook` can ask for.
5. **The sprayed truck.** `on_a_truck_at()`, the constant of its share, `LookSpec`, `EventSurroundings`,
   `EventInstance`, `EventVehicleLook`, `EventPictures`, the row `delivery_van` in `event_catalogue.gd`, two pictures,
   `docs/EVENTS.md`, the suites. **After 2 and 4**; not after 3. Measure how many are seen, seals included, and put the
   real numbers where section 1 has estimates.

The crowd's wheels (#2308) and the parents (#2311) touch nothing here but, at most, other lines of `membership.json`.

## 8. For the player

Nothing. Their words decide the rest, and what is left is a reading they can overturn on the pictures of steps 2 and 5:
how many (6 a task), the wall places that stay free of posters, the sign that shows on the wall behind a torn sheet,
and the boxy truck on ordinary streets too.

## What I am least sure of

- **The truck's numbers.** The vans and the seals were counted by putting the day's plan and the seals side by side in
  a probe, not by playing a day, and "half of them boxy" is arithmetic, not a measurement.
- **The torn sheet.** The scrap that stays turns clean under her hands. At the game's size I expect it to pass, since
  the sign stays where it was; only a still of a tear can say. If it does not, cut the paint by the three tear masks
  (`PosterArt.prepare()` has the recipe) and drop the "torn" half of the rule.
- **"Sparingly."** A tag in view on a third of the way at eight tasks is a lot or a little by eye, not by count.
