# sunny-lemur — Her arrival on the road and on calm ground is worked out in two places; both stay, and a test holds them to one moment · 2026-12-04

The entry (filed 2026-12-04 from the review of the telemetry skill's arrival exception) said the moment she
steps from anywhere else onto a carriageway tile, and the moment she steps onto calm ground, are derived
twice: `TelemetryObserver._watch_the_ground()` writes the run log's `cross` and `calm` lines from its own
previous-tile flags, and `DayController._tell_of_arrivals()` emits `EventBus.road_entered` and
`calm_ground_entered` from its own, so the two could drift. It proposed that the day controller derive
the moments once and the observer write its lines from the two signals, if they could carry what the
lines need, and named the plainer alternative: keep both and test that they agree.

## What was built

The plainer alternative. `tests/test_telemetry_observer.gd` walks the generated city (a tile a frame, 400
frames across roads, crossings and calm ground, off them and on again) with the observer and a real
`DayController` side by side, and after every frame requires the `cross` and `calm` lines the run log has
so far to be exactly the `road_entered` and `calm_ground_entered` emissions so far, in order. It also
requires the walk to have made at least three road and two calm arrivals, so the agreement is not a
vacuous one. The suite's header states why it combines the two (the moment is derived in two places that
cannot be one object). No source file changed and the run log's lines are as they were
(`tests/fixtures/observed_run_log.txt` is untouched). The telemetry skill's paragraph on the arrival
exception says the test holds the two together.

## Rejected: the observer listens to the two signals

The observer cannot write its lines from `road_entered` and `calm_ground_entered` alone:

- The `cross` line names the tile she entered at and, on a crossing, whether it is a signalled one or a
  zebra; the `calm` line names the block, its purpose and the baby's sleepiness. The signals carry none
  of that. Widening them to carry a tile would move the line's content into the telemetry skill's
  exception (the arrival check reads her tile and nothing else), which that exception does not cover.
- The observer also writes what no signal says: the `left` line when she steps off calm ground, and the
  `road` stretch line when she steps off the road after `ROAD_LINGER`. Both need the observer's own
  previous-tile state, so the second copy the entry wanted gone would stay, as a half of it.

So listening to the signals removes no copy of the state and widens a listen-only signal; the test that
the two agree is what keeps the one fact from drifting.

## Open to the player's overturn

The choice of the plainer alternative, and of a walk of the generated city (the writing-tests rule for a
realistic walk) over a hand-drawn strip, are the builder's pick; the entry left the open point to
whoever built it and holds no player quote. The band `later` was the filer's.
