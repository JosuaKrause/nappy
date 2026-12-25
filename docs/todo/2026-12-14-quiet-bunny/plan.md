# The sprayed delivery truck: what is left of the graffiti's signed plan

The last step of the plan that a Fable and an Opus planner drew up, criticized and signed together for the resistance's
graffiti. The plan as signed, its working and its probes are in `docs/evidence/amber-plover-plans-2026-12-14/`
(`joint-plan.md`); what it built is in the game, the tags on walls and posters, and `tools/decisions.sh amber-plover`
says how. Every figure is from one of its probes, and none is from a played day.

## What is decided

The count of the tasks done is read once at each dawn (`Graffiti`, `src/city/graffiti.gd`), so a task done today shows
tomorrow, and a player who never helps sees clean trucks (inbox #2268 in fluffy-finch).

| Tasks done at dawn | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|---|
| Share of the boxy delivery trucks sprayed (proposed, not asked for) | 0 | 0 | 0.2 | 0.3 | 0.4 | 0.5 | 0.6 | 0.7 | 0.8 |
| Routes that pass a sprayed truck, every task done on its day (days 7 to 14) | | 0% | 16% | 19% | 25% | 17% | 20% | 37% | 32% |

The day the truck holds the task, day 7, has at most one task counted and so no sprayed truck.

`Graffiti` gets `on_a_truck_at(tile) -> GraffitiLook` or null and is handed the run's seed for it; the table, times
ten, is `GRAFFITI_TRUCK_TENTHS` in `src/autoload/tuning.gd`, beside `GRAFFITI_AFTER_TASKS`.

## Both delivery bodies (in the game, picked by the tile alone, the record tall-quail; the share below is left to this plan)

- **What this plan asks of it:** the boxy truck stands before shops always and at every second place elsewhere, by
  `LookSpec.variant_at()` with two pictures (what already picks a row's picture by its tile), and the live event answers
  which body it has. Before shops only, a route has 0.01 to 0.21 boxy trucks in view and a sprayed one is met on
  0 to 5% of routes.
- **Whose it is:** where each body stands is the orchestrator's pick in that entry, built without asking first and
  open to the player's overturn.
- **Waits for:** the police car and the unmarked van, as that entry says.

## The sprayed truck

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
  beside the picture's variant, `paint()`); `src/events/simulation/views/event_pictures.gd` (the two pictures' names,
  `graffiti/sprout_truck_outline` and `graffiti/sprout_truck_fill` on the `events` page);
  `src/events/simulation/views/event_vehicle_look.gd` (if the body is the boxy truck, it shows its side heading east,
  the one way the game parks it, and `paint()` is not null: outline then fill at 3 across and 20 down from the truck
  picture's corner, with `EventDrawer.paint()`, which takes a color; no other view wears paint). The 3 and 20 are
  measured on the planner's render `boxy_truck_east.png`, which is not kept
  (`docs/evidence/brisk-toad-boxy-delivery-truck-2026-12-14/boxy_truck.py` draws it); if the picture in the game has another size or corner, they are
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
- **Waits for:** both delivery bodies, above.

## What its pull request closes

It finishes the item of quiet-bunny and the truck's item of pebbly-squirrel (the signs on the delivery truck):
each leaves the queue with it, and the record is written (the skill **committing**). Its stills are taken at the same
seed and place for each count, `--seed N --day D --tasks T`.

**The escape's city is dressed without the dawn being photographed** (`DaySpec`'s `_photographs_the_dawn` is false
there), so what reads the run "at dawn" there reads what the last won day left.

## For the player

Two things are proposed and not asked for, and the player may overturn each: the boxy truck at every second place, shown
in its own pull request; and the trucks starting one task after the walls (none sprayed at one task while four tags
stand) with the ramp of a tenth a task, the planners' numbers, against the player's "yes the truck should follow the same
rule" (inbox #2268 in fluffy-finch). The reason is that on day 7 a truck holds the task, so a sprayed truck would read as
a pointer to it. It is built as planned meanwhile and judged by playing.
