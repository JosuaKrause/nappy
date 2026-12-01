# merry-walrus — The catch tick draws the dusk map in a sixth of the time, the events' tick visits only the plans and instances it acts on, and the poster crew's scans are done at the walk's start · 2026-12-01

The player's ask is that the game is very laggy (speckled-elk #1811). Three lines of the entry's item `name-the-events-spikes.md`
are answered here: the tick that catches her (37 to 47 ms), the steady per-tick costs of the events' tick against v0.29.2, and the
61 ms `EventsAhead._take_what_was_drawn()` took once.

## The catch tick

Throwaway timing laps (never committed), headless `--route mark,task,calm,home --day 8 --seed 777 --force cyclist 4` (a cyclist
reaches her at 6 s, so the day ends on a hard fail). The frame record does not keep the catch tick (`_day.is_running()` gates the
keep), so the lap is a print around `EventReports.tell_hard_fail_triggered()` in `EventManager.check_hard_fails()`.

- The catch itself (the watch told, the charge's catch, the pelican) is 25 µs. The 40 to 45 ms is the signal's synchronous chain:
  `hard_fail_triggered`, `DayController._end()`, `day_finished`, `main._on_day_finished()`, `DayDirector.finish_day()`,
  `EventBus.day_ended`, `RunSession._on_day_ended()`.
- Inside it `Telemetry.write_map()` of the dusk picture is 37.9 ms of the 38.3 ms `day_ended` takes: `TelemetryMap.render()`
  29.7 ms (the ground 27.3 ms: 25 600 tiles, each a `tile_at()`, a colour, a `fill_rect()`; the marks 2.2 ms) and `save_png()` 7.9 ms.
  Nothing else in the chain is over 1.4 ms (the loss screen's first call).

## What was built

- `Telemetry.write_map()` hands the image to `TelemetryPictureWriter` (the worker pool the stills are already encoded on), so the
  8 ms encode and file write leave the tick. The same PNG bytes land in the same file; a suite that reads the maps back hands the log
  the writer that writes at once (`tests/inline_picture_writer.gd`), as the stills' suites do.
- `TelemetryMap._ground()` writes each tile's colour into an image of a pixel a tile and enlarges it by nearest neighbour, the colour
  of a tile type looked up once, the closed tiles darkened after. `CityMap.tile_types()` hands every tile's `tile_at()` answer as one
  byte array a loop indexes (the map's own grid, or, for a stretch or a recipe's window, `tile_at()` asked tile by tile). The ground's
  bytes equal the old `fill_rect()` loop's, and the PNG files of every run below are equal.
- Not built: **the dusk picture drawn later, on the loss screen**. Its inputs are the day's live plans, the observer's trail and met
  lists and the tree, which the next attempt replaces; drawing them a frame later is a picture of a different moment, and the frame
  it lands on is as long.

## The events' steady per-tick costs

Day 8 seed 777, headless `--route` walk, 2169 ticks, each section of `EventManager._tick_the_events()` lapped (the laps are in the
numbers), main against the change in alternation, two rounds, `tools/machine-quiet.py` before and after each (0.23 to 0.35 load per
core, above the 0.25 bar for most), ms a tick:

| part | main | change |
|---|---|---|
| `stream_around` | 0.418 | 0.366 |
| `summon` (`summon_what_has_been_sighted`) | 0.162 | 0.003 |
| the set-off watch (`SetOffWatch.watch`) | 0.140 | 0.003 |
| the doors (`step_the_doors`) | 0.114 | 0.018 |
| `_step_them` | 0.452 | 0.458 |

What grew was loops over every plan of the walk (418) or every live instance (43) that ask each a question its row decides: a place
sets it off, it calls another row in, it holds her or is a boom.

- `WalkEvents.plans_set_off_by_a_place()` and `plans_that_call_in()` hold those plans in the walk's order, sorted as plans are added
  (`add()`; `take()` and `clear()` forget the sorting), and the watch and the summon visit them. The walk's plans are read through
  `plans()`, so a stand-in's array is sorted the same way (`tests/fake_walk_events.gd`).
- `EventWorld.door_parts()` holds the live instances that hold her or are a boom, in the world's order, sorted again the first time it
  is asked after one of the four writers of `instances()` ran. Every loop of `CheckpointController` filters on exactly those
  properties before it does anything, so it walks this list.
- `EventPlan` reads whether its row is set off by a place once, when it is made.
- Not cut: `_step_them` (43 instances' own steps) and the rest of `stream_around`'s 418 distance questions, which a cut would have to
  answer from a cache of where every plan is.

## What `EventsAhead._take_what_was_drawn()` took

It still happens on `main`, after the earlier cuts: 72 ms (day 8 seed 777) and 89.6 ms (seed 4242), once a day, in the tick where the
first unit that hands a poster crew to her walk is drawn: `_siting_for()` makes the walk's siting (19.4 ms) and prepares the crew's row
(53 ms: `RowGround`'s scan of the city for the row's tiles 37 ms, the line rule's pieces 16 ms).

- The siting's build was 19 ms: `Corridor.of(tree)` 8.7 ms, and `RuledLocationGround`'s list of the alleys' sack piles
  (`GarbageSacks.alley_pile_tiles()`, every tile of the map asked) 10.6 ms. `RouteTree.corridor()` is now worked out once (it reads only
  the tree and the run's lattice) and the siting is handed that one; the piles are found by searching the byte array
  `CityMap.tile_types()` hands for the alley tiles. The dawn asks both too, and is shorter by them.
- **The 53 ms is done at the walk's start.** Every input of a siting is fixed once the day is dawned: the map's closed and held
  tiles are written only at dawn (`DayPlanner`'s holds, `close_streets()`, `repaint()`), `CityMap.is_open()` is those tiles and the
  walkability, `CalmAreas` is a snapshot taken when it is made, the poster fronts are read once (`PosterWalls.setup()`) and the
  route tree is grown once; `SitedGround.prepare()`'s own doc says the scan leaves "the day the same day whether or not this ran".
  So the siting made at the start is the one made at the first handed plan, and the scans are the same scans. `EventsAhead.start_day()`
  prepares (`WalkSiting.prepare()`: the crew's `RowGround` scan, the line rule's pieces, the crew's ground by cell) each row the day's
  catalogue may hand to her walk (`EventDef.is_handed_to_her_walk()`, in the shape the run's heat puts it in), on the siting the
  dawn's own left plan made (day 3's fire) where the day has one, else on a siting it makes and **keeps to itself**
  (`EventsAhead._prepared_siting`): the director is handed a siting at the same moment as before, when the day's siting is first asked for (the
  first plan handed over, or a rigged route on days 6, 7 and 11, `_the_days_siting()`), and that is the prepared one; a queued mast
  and the rigging's scans (`prepare_her_route_for()`) read it too. Nothing in it rolls, places or reads a plan.
- What it costs the start: `EventsAhead.start_day()` takes 65 to 72 ms where it took under 1 ms, in the dawn's load (the day's start
  is about 2 s, behind the day's brief or the title), on every day whose catalogue has a row to hand, whether or not a unit hands one.

## Placement is main's

`tests/probes/director_placement_fingerprint.gd` prints the same 2359 `DP` lines, `tests/probes/cordon_placement_fingerprint.gd`
the same 21609 `CP` lines and `tests/probes/unit_draw_fingerprint.gd` the same 21434 lines on main (`a7bf2c23b`) and on the change. The run
log of `--route mark,task,calm,home --invincible --no-title` walks of days 1, 8 and 12, seeds 777 and 4242, has the same lines on
both trees (53 to 189 lines a walk, the lines that carry a clock reading left out: timings, the frame lines, the readiness of a draw,
the seconds a chase ran), and the dawn and dusk map files of the earlier cuts are equal byte for byte. The walker's own `turn` lines
are left out too: two walks of main on day 8 seed 777 differ in them (89 lines), and a walk of main equals a walk of the change.

## Frames

Headless, the walk above (`--route mark,task,calm,home --invincible --no-title --no-save`), main against the change in alternation,
`tools/machine-quiet.py` read before and after each run. The catch tick's `tell_hard_fail_triggered()` was measured over three rounds with
the machine at 0.31 to 0.50 load per core (not quiet, read for size); the laps below were measured with the machine quiet (under 0.25
per core) before and after each run but main's first (0.27). A lap prints the ticks over 3 ms:

| tick (ms) | main | change |
|---|---|---|
| the catch | 45.0, 44.8, 43.8 | 7.5, 7.6, 8.1 |
| `_take_what_was_drawn()`, day 8 seed 777 | 72.4 | none over 3 |
| `_take_what_was_drawn()`, day 8 seed 4242 | 89.1 | none over 3 |
| `EventsAhead.start_day()`, day 8 seed 777 | 0.8 | 65.5 |
| `EventsAhead.start_day()`, day 8 seed 4242 | 0.8 | 71.7 |

## Open to the player's overturn

The cuts are only those that leave every answer as it was. What is left of the catch tick (7.5 ms: the ground's loop over 25 600
bytes, the marks and the loss screen) is the builder's stopping point. The poster crew's scans are done at the start of every day whose
catalogue has a row to hand, whether or not a unit hands one (65 to 72 ms of a start of about 2 s); the pick leaves the start's cost
to the day that needs it and is open to overturn if the player would rather the start stay short.
