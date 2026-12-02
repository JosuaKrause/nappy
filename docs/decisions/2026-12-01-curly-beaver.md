# curly-beaver — The run log's turns follow the tick · 2026-12-01 · not from an entry

Found in the reviews of the pull request that made the catch tick draw the dusk map in a sixth of the
time: two unchanged runs of one day wrote run logs that agreed on every gameplay line and differed in
the `turn` lines (`doubled back N°`), from one line to 89 on day 8, seed 777. Neither sunny-swan
(two runs of one day part from the first frame) nor misty-penguin (the camera's place follows the
frame loop) covers it: neither is about the observer.

## What was found

`TelemetryObserver` ran every watcher once per rendered frame (`_process(delta)`), the turn watch
among them. The turn watch reads her velocity, adds `delta` to its hold and commit times, and writes
the bearing of the heading it read at the instant it fires. Her velocity changes only on the tick; a
frame is a sample of it. The game ticks 30 times a second and frames come at the screen's rate, so
a frame may see every tick, or several ticks behind it, and which frame fires the line differs from
run to run. The line then names a different instant of the same swing: a scripted walk whose heading
swings 3 degrees a tick wrote 306, 309 or 300 degrees in the unchanged-run case depending on the
frames' alignment, and 297 to 312 degrees with frames held up so the engine ran several ticks in each.
The clock it stamps the line with and the second it measures a barrier seen before (`after seeing the
...`) were read at the frame too.

## What was done

The turn watch runs on the physics tick: `TelemetryObserver._physics_process()` mirrors the day's
clock into the run log's and asks `_watch_direction()` with the tick's own length. The observer's
physics priority is 100, after her step and `main`'s tick of the day's clock, which run at the default
priority, so the watch reads the velocity and the clock of the tick that has just been stepped
whatever the tree's order. The other watchers (a hold against a wall, a crossing, what is near, the
trail) read a frame's sample of where she stands and stay on the frame; each is a different
question, and their lines carry no bearing read off a changing heading. `_process()` mirrors the
clock as before, since those watchers stamp their lines with it.

## What it leaves

- **A closure's "after seeing" suffix** is the difference of two stamps, the seeing's, written by the
  frame's closure watch, and the turn's, now a tick's. The day's clock moves only on the tick, so the
  seeing's stamp is the tick the frame was drawn after, one tick off between two runs at most, and a
  suffix at its rounding edge (`%.1f`) can still differ. The closure watch itself is a frame
  watcher.
- **Two runs of one day still differ in timing lines**, `frame` and `spike`, which measure the
  frames and are meant to.

## How it is held

`tests/test_telemetry_observer.gd` walks one scripted heading change (east, then a swing back
west, stepped by a node of its own on the tick) in a run with the frames as the engine draws them and
in three runs with each frame held up by 15, 25 and 45 milliseconds, so the engine takes several ticks
in each, and requires the four `turn` lines equal. Run against the observer before the change, it
fails in at least one hitching run of each of three whole runs (all three in two of them), with the
unheld run's own line varying from run to run; on the change it passes in every run. The consumers of the line were read: nothing
under `tools/` and no golden fixture (`tests/fixtures/observed_run_log.txt` holds no `turn` line)
parses it, and `tests/probes/woolly_owl_turn_back.gd` measures the turn-back bubble, a different
object. `docs/TELEMETRY.md`'s `turn` row says the line is the tick's.
