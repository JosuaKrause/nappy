priority: later

# sunny-lemur — Her arrival on the road and on calm ground is worked out in two places · filed 2026-12-04

The moment she steps from anywhere else onto a carriageway tile, and the moment she steps onto
calm ground, are derived twice, separately. `TelemetryObserver._watch_the_ground()` writes the run
log's `cross` and `calm` lines from its own `_was_road` and `_was_calm` flags and its own read of her
tile; `DayController._tell_of_arrivals()` emits `EventBus.road_entered` and `calm_ground_entered` from
its own `_was_on_road` and `_was_on_calm` flags and its own read of her tile, for GoatCounter's
day-one milestones (striped-marten). `EventBus`'s own doc on each signal says the run log's line "is
the same moment".

**Why it matters.** One fact derived in two places is the shape **designing-classes** names: the two
can drift, so that a change to what counts as a road, as calm ground or as "from anywhere else" in
one leaves the other counting a different moment, and the run log and GoatCounter then disagree
about the same step with nothing to say which is right. Each of the two keeps its own previous-tile
state, which is a second copy to keep in step.

**Source.** No player quote: this comes from the review of #2001 (the telemetry skill's exception
for the arrival check), which found the two derivations side by side. The band `later` is the
filer's (the orchestrator's) proposal, not asked for, and open to the player's move.

*Proposed, not asked for:* the band `later` (above), and that one place derives the two moments and both read it, if the traced-run-only
observer allows. The observer is in the tree only while a run is traced, while GoatCounter counts
runs nobody traces, so the one place cannot be the observer; it would be the day controller's
emission (or an object it holds), with the observer listening to `road_entered` and
`calm_ground_entered` for its lines. Whether the observer's lines can be written from those signals
alone (they carry more than the step: where she entered, the crossing's kind) is the open point; the
plainer alternative is to leave the two derivations and test that they agree.
