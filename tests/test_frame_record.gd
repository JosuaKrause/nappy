extends RefCounted
## The per-system frame record: every microsecond of a frame lands in exactly one bucket, so the
## buckets add up to the frame; a frame that ran into the next refresh is marked; the readout names
## the last slow frame's three largest costs; and the flag and its page word open only where the
## rest of the `?debug=1` bundle does, keeping the run off the save.
##
## The recorder in a real boot of `main` is `tests/test_frame_record_wiring.gd`'s. Two tests here
## still build a real object that is not the record: `_test_draws_are_counted_by_listening` makes one
## of each node class the record sorts a draw by (the sorting is by the node's class, so only the
## class itself can be listened to), and `_test_a_timed_body_runs_once` runs a real event instance
## on real frames under the record, with a stand-in for the screen it asks; that one is the event's
## own check (an instance handed a record times itself once a frame), kept here because the
## bucket it reads, `events`, is the record's.

const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")

const STEP := 1.0 / 60.0
## How long a test holds the clock inside a bucket it wants to read back, in microseconds: long
## enough that the bucket's time cannot read as zero, whatever the timer's resolution.
const SPENT_US := 2000
## The folder the other recorders of this suite are handed, saved or on leaving the tree.
const _SCRATCH_RECORDERS := "user://test_frame_record_scratch_recorders"

func run(t: TestRunner) -> void:
	_test_a_frame_adds_up(t)
	_test_the_physics_callbacks_are_split(t)
	_test_slow_frames_are_marked(t)
	_test_frames_outside_play_are_timed_but_not_kept(t)
	_test_a_headless_frame_draws_nothing(t)
	_test_draw_splits_at_the_renderers_pre_draw(t)
	_test_the_ring_keeps_the_latest_frames(t)
	_test_the_readout_line(t)
	_test_the_readout_says_the_view(t)
	_test_the_environment_carries_the_view_and_the_clock(t)
	_test_a_sittings_recorders_write_one_file(t)
	await _test_a_frame_says_how_much_of_the_harbor_it_drew(t)
	_test_the_report_round_trips(t)
	_test_the_summary_reads_the_frames_without_the_route_rig(t)
	_test_the_record_charges_its_ledger(t)
	_test_draws_are_counted_by_listening(t)
	_test_a_scenery_update_charges_only_the_time_over_its_budget(t)
	_test_the_flag_and_its_page_word(t)
	_test_the_deferred_scenery_window(t)
	_test_slow_frames_outside_callbacks_and_with_scenery(t)
	_test_the_summary_counts_the_frames_the_units_draw_spends_over_its_budget(t)
	await _test_a_timed_body_runs_once(t)

## One frame driven through every phase, with a timed system nested inside another: the inner
## one is charged to itself alone, and the ten buckets sum to the frame's length exactly.
func _test_a_frame_adds_up(t: TestRunner) -> void:
	var ledger := FrameLedger.new(8, 16667)
	ledger.physics_step(1000)
	var outer := ledger.enter(FrameRecord.CROWD, 1100)
	ledger.switch_to(outer, 1600)
	ledger.process_start(2000)
	var before_scenery := ledger.enter(FrameRecord.SCENERY, 2100)
	var before_events := ledger.enter(FrameRecord.EVENTS, 2200)
	ledger.switch_to(before_events, 2300)
	ledger.switch_to(before_scenery, 2900)
	ledger.keep_this_frame()
	ledger.process_end(3000)
	ledger.add(FrameLedger.DRAWS_CROWD, 2)
	ledger.pre_draw(3500)
	ledger.drawn(4000)
	ledger.physics_step(17000)
	var rows := ledger.rows()
	t.check(rows.size() == 1, "a kept frame closes when the next one begins")
	var row: PackedInt64Array = rows[0]
	var named: Array = ledger.report()["columns"]
	t.check(row.size() == named.size(), "a row has one value per column the file names")
	t.check(row[FrameLedger.START] == 1000 and row[FrameLedger.FRAME] == 16000,
			"a frame runs from its first callback to the next frame's first callback")
	var expected: Dictionary[int, int] = {FrameRecord.PHYSICS_REST: 500, FrameRecord.CROWD: 500,
		FrameRecord.PROCESS_REST: 200, FrameRecord.SCENERY: 700, FrameRecord.EVENTS: 100,
		FrameRecord.DRAW: 500, FrameRecord.RENDER: 500, FrameRecord.WAIT: 13000, FrameRecord.INFLUENCE: 0,
		FrameRecord.CUES: 0}
	var total := 0
	for bucket: int in expected:
		var spent := row[FrameLedger.FIRST_BUCKET + bucket]
		total += spent
		t.check(spent == expected[bucket], "%s holds %dus of the frame (got %d)"
				% [FrameRecord.BUCKET_NAMES[bucket], expected[bucket], spent])
	t.check(total == row[FrameLedger.FRAME], "the buckets add up to the frame exactly")
	var counters := FrameLedger.FIRST_COUNTER
	t.check(row[counters + FrameLedger.PHYSICS_STEPS] == 1
			and row[counters + FrameLedger.TIMER_CALLS] == 3
			and row[counters + FrameLedger.DRAWN] == 1,
			"the frame counts its physics steps, its timed entry points and its draw")
	t.check(row[FrameLedger.SLOW] == 0, "a frame inside its budget is not slow")

## A physics step is split where the recorder's last callback runs: what follows it until the next
## callback is `physics_tail`, and a system timed inside the step is charged to itself alone.
func _test_the_physics_callbacks_are_split(t: TestRunner) -> void:
	var ledger := FrameLedger.new(8, 16667)
	ledger.physics_end(500)
	ledger.physics_step(1000)
	ledger.keep_this_frame()
	var outer := ledger.enter(FrameRecord.RIG, 1300)
	ledger.switch_to(outer, 1800)
	ledger.physics_end(2000)
	ledger.process_start(2900)
	ledger.process_end(3000)
	ledger.physics_step(17000)
	var row: PackedInt64Array = ledger.rows()[0]
	var expected: Dictionary[int, int] = {FrameRecord.PHYSICS_REST: 500, FrameRecord.RIG: 500,
		FrameRecord.PHYSICS_TAIL: 900, FrameRecord.PROCESS_REST: 100, FrameRecord.DRAW: 14000}
	var total := 0
	for bucket: int in expected:
		var spent := row[FrameLedger.FIRST_BUCKET + bucket]
		total += spent
		t.check(spent == expected[bucket], "%s holds %dus of the frame (got %d)"
				% [FrameRecord.BUCKET_NAMES[bucket], expected[bucket], spent])
	t.check(total == row[FrameLedger.FRAME], "the split buckets still add up to the frame")
	t.check(FrameRecord.BUCKET_NAMES.size() == FrameLedger.SHORT_NAMES.size(),
			"every bucket has its short name for the readout")

func _test_slow_frames_are_marked(t: TestRunner) -> void:
	var ledger := FrameLedger.new(8, 16667)
	_drive(ledger, 0, 16000, FrameRecord.CROWD, 2000)
	_drive(ledger, 16000, 40000, FrameRecord.SCENERY, 20000)
	_drive(ledger, 56000, 25000, FrameRecord.CROWD, 1000)
	ledger.process_start(81000)
	var rows := ledger.rows()
	t.check(rows.size() == 3, "three kept frames")
	t.check(rows[0][FrameLedger.SLOW] == 0 and rows[1][FrameLedger.SLOW] == 1
			and rows[2][FrameLedger.SLOW] == 0,
			"only the frame past one and a half budgets is slow; one exactly at it is not")
	t.check(ledger.report().slow_frames_ever == 1 and ledger.readout_line().begins_with("slow 40.0/"),
			"the last slow frame is kept for the readout")

func _test_frames_outside_play_are_timed_but_not_kept(t: TestRunner) -> void:
	var ledger := FrameLedger.new(8, 16667)
	ledger.process_start(0)
	ledger.keep_this_frame(false)
	ledger.process_end(5000)
	ledger.process_start(16000)
	ledger.keep_this_frame()
	ledger.process_end(20000)
	ledger.process_start(32000)
	var rows := ledger.rows()
	t.check(rows.size() == 1 and rows[0][FrameLedger.START] == 16000
			and rows[0][FrameLedger.FRAME] == 16000,
			"a paused or title frame is not kept, and the next one is still its own length")

## A headless run has no post-draw callback: the span after process is all `draw`, and the row
## says it drew nothing.
func _test_a_headless_frame_draws_nothing(t: TestRunner) -> void:
	var ledger := FrameLedger.new(8, 16667)
	ledger.process_start(0)
	ledger.keep_this_frame()
	ledger.process_end(3000)
	ledger.process_start(16000)
	var row: PackedInt64Array = ledger.rows()[0]
	t.check(row[FrameLedger.FIRST_BUCKET + FrameRecord.DRAW] == 13000
			and row[FrameLedger.FIRST_BUCKET + FrameRecord.WAIT] == 0
			and row[FrameLedger.FIRST_COUNTER + FrameLedger.DRAWN] == 0,
			"without a draw callback the post-process span is draw, and drawn is 0")

## `draw` ends at the renderer's pre-draw callback and `render` runs to its post-draw one, so the
## two together are what `draw` was before the split; the game's own `_draw()` calls are counted by
## kind through the static switch, only while it is on, and a counter starts every frame at 0.
func _test_draw_splits_at_the_renderers_pre_draw(t: TestRunner) -> void:
	var record := FrameRecord.new()
	var ledger := FrameLedger.new(8, 16667)
	record.start(ledger)
	ledger.process_start(0)
	ledger.keep_this_frame()
	ledger.process_end(1000)
	record.drew(FrameTiming.Draw.SCENERY)
	record.drew(FrameTiming.Draw.SCENERY)
	record.drew(FrameTiming.Draw.HALOS)
	ledger.pre_draw(2500)
	ledger.drawn(6000)
	ledger.process_start(16000)
	ledger.keep_this_frame()
	ledger.process_end(17000)
	ledger.process_start(32000)
	var first: PackedInt64Array = ledger.rows()[0]
	var second: PackedInt64Array = ledger.rows()[1]
	t.check(first[FrameLedger.FIRST_BUCKET + FrameRecord.DRAW] == 1500
			and first[FrameLedger.FIRST_BUCKET + FrameRecord.RENDER] == 3500,
			"draw runs to the pre-draw callback and render from it to the post-draw one")
	t.check(first[FrameLedger.FIRST_COUNTER + FrameLedger.DRAWS_CROWD + FrameTiming.Draw.SCENERY] == 2
			and first[FrameLedger.FIRST_COUNTER + FrameLedger.DRAWS_CROWD + FrameTiming.Draw.HALOS] == 1
			and first[FrameLedger.FIRST_COUNTER + FrameLedger.DRAWS_CROWD] == 0,
			"_draw() calls are counted by kind")
	t.check(second[FrameLedger.FIRST_COUNTER + FrameLedger.DRAWS_CROWD + FrameTiming.Draw.SCENERY] == 0
			and second[FrameLedger.FIRST_BUCKET + FrameRecord.RENDER] == 0,
			"the next frame starts at zero, and a frame with no renderer has no render")

func _test_the_ring_keeps_the_latest_frames(t: TestRunner) -> void:
	var ledger := FrameLedger.new(2, 16667)
	_drive(ledger, 0, 10000, FrameRecord.CROWD, 1000)
	_drive(ledger, 10000, 11000, FrameRecord.CROWD, 1000)
	_drive(ledger, 21000, 12000, FrameRecord.CROWD, 1000)
	ledger.process_start(33000)
	var rows := ledger.rows()
	var long := FrameLedger.new(2, 16667)
	for i in 40:
		_drive(long, i * 20000, 10000, FrameRecord.CROWD, 1000)
	long.process_start(40 * 20000)
	t.check(long.rows().size() == 2 and long.report().overwritten == 38,
			"a full ring never grows: forty frames through two cells keep two and count thirty-eight over")
	t.check(rows.size() == 2 and ledger.report().overwritten == 1
			and rows[0][FrameLedger.START] == 10000 and rows[1][FrameLedger.START] == 21000,
			"a full ring keeps the latest frames, oldest first, and counts what it overwrote")

func _test_the_readout_line(t: TestRunner) -> void:
	var ledger := FrameLedger.new(8, 16667)
	t.check(ledger.readout_line().contains("none yet"), "no slow frame yet says so")
	ledger.process_start(0)
	ledger.enter(FrameRecord.CROWD, 1000)
	ledger.switch_to(FrameRecord.SCENERY, 13000)
	ledger.switch_to(FrameRecord.CUES, 20000)
	ledger.switch_to(FrameRecord.PROCESS_REST, 21000)
	ledger.keep_this_frame()
	ledger.process_end(29000)
	ledger.process_start(40000)
	var line := ledger.readout_line()
	var crowd := line.find("crowd 12.0")
	var draw := line.find("draw 11.0")
	var rest := line.find("proc 9.0")
	t.check(line.begins_with("slow 40.0/40.0 ms") and crowd > 0 and draw > crowd
			and rest > draw and not line.contains("scenery"),
			"the readout names the slow frame, its work and its three largest costs in order (%s)"
			% line)
	t.check(_fits_the_readout(line), "and it fits the readout's width (%s)" % line)
	# The wait is not a cost: a slow frame that mostly waited names the three largest of what it did.
	var waited := FrameLedger.new(8, 16667)
	waited.process_start(0)
	waited.enter(FrameRecord.CROWD, 100)
	waited.switch_to(FrameRecord.EVENTS, 9100)
	waited.switch_to(FrameRecord.DRAW, 16100)
	waited.switch_to(FrameRecord.SCENERY, 21100)
	waited.switch_to(FrameRecord.PROCESS_REST, 23100)
	waited.keep_this_frame()
	waited.process_end(23200)
	waited.pre_draw(23300)
	waited.drawn(23400)
	waited.process_start(60000)
	var waiting_line := waited.readout_line()
	t.check(waiting_line.contains("crowd 9.0") and waiting_line.contains("events 7.0")
			and waiting_line.contains("draw 5.") and not waiting_line.contains("scenery")
			and not waiting_line.contains("wait"),
			"and the three largest costs leave the wait out (%s)" % waiting_line)
	# Three-digit costs under the longest short names: the line drops to the costs that fit.
	var wide := FrameLedger.new(8, 16667)
	wide.process_start(0)
	wide.enter(FrameRecord.SCENERY, 100)
	wide.switch_to(FrameRecord.EVENTS, 300100)
	wide.switch_to(FrameRecord.CROWD, 500100)
	wide.switch_to(FrameRecord.PROCESS_REST, 650100)
	wide.keep_this_frame()
	wide.process_end(650200)
	wide.process_start(650300)
	var wide_record := FrameRecord.new()
	wide_record.start(wide)
	var rig := _rig(t, wide_record)
	var squeezed := rig.recorder.readout_line()
	t.check(_fits_the_readout(squeezed) and squeezed.contains("scenery 300.0")
			and squeezed.contains("events 200.0"),
			"a line too wide for three costs keeps the largest ones that fit (%s)" % squeezed)
	rig.free_all()

func _test_the_report_round_trips(t: TestRunner) -> void:
	var ledger := FrameLedger.new(8, 16667)
	_drive(ledger, 0, 16000, FrameRecord.CROWD, 2000)
	_drive(ledger, 16000, 40000, FrameRecord.SCENERY, 20000)
	ledger.process_start(56000)
	var decoded: Dictionary = JSON.parse_string(JSON.stringify(ledger.report()))
	var columns: Array = decoded.columns
	var rows: Array = decoded.rows
	var summary: Dictionary = decoded.summary
	var largest: Dictionary = summary.largest_cost_in_slow_frames
	t.check(columns.size() == FrameLedger.WIDTH and rows.size() == 2,
			"the file names every column and carries every kept frame")
	t.check(summary.slow_frames == 1 and largest.get("scenery", 0) == 1,
			"the summary says which system was largest in the slow frames")

## A `--route` walk's frames carry the walker's planning (the `rig` bucket), so the summary gives
## the frame figures twice: a frame over the budget only by the rig's time is over it as recorded
## and not without it, and a frame with no rig time is the same in both readings.
func _test_the_summary_reads_the_frames_without_the_route_rig(t: TestRunner) -> void:
	var ledger := FrameLedger.new(8, 16667)
	_drive(ledger, 0, 30000, FrameRecord.RIG, 20000)
	_drive(ledger, 30000, 30000, FrameRecord.CROWD, 20000)
	_drive(ledger, 60000, 10000, FrameRecord.CROWD, 2000)
	ledger.process_start(70000)
	var summary: Dictionary = ledger.report().summary
	t.check(summary.frames_over_budget == 2 and summary.frames_over_budget_without_rig == 1,
			"a frame over the budget only by the rig's time is not over it without the rig")
	t.check(is_equal_approx(summary.frame_max_ms, 30.0)
			and is_equal_approx(summary.frame_without_rig_max_ms, 30.0)
			and is_equal_approx(summary.frame_without_rig_p50_ms, 10.0),
			"the frame percentiles are read again with the rig's time taken out of each frame")

## The path the game's entry points take: `enter()` charges the ledger `start()` installed, and
## `leave()` goes back to what was running.
func _test_the_record_charges_its_ledger(t: TestRunner) -> void:
	var record := FrameRecord.new()
	var ledger := FrameLedger.new(8, 16667)
	record.start(ledger)
	t.check(record.is_on(), "a started record is on")
	ledger.process_start(Time.get_ticks_usec())
	var outer := record.enter(FrameRecord.INFLUENCE)
	OS.delay_usec(SPENT_US)
	t.check(outer == FrameRecord.PROCESS_REST
			and _row_so_far(ledger)[FrameLedger.FIRST_BUCKET + FrameRecord.INFLUENCE] >= SPENT_US,
			"enter answers the bucket that was running and starts its own")
	ledger.process_start(Time.get_ticks_usec())
	outer = record.enter(FrameRecord.INFLUENCE)
	record.leave(outer)
	OS.delay_usec(SPENT_US)
	var after_leaving := _row_so_far(ledger)
	t.check(after_leaving[FrameLedger.FIRST_BUCKET + FrameRecord.PROCESS_REST] >= SPENT_US,
			"leave goes back to it: the time after it is charged to the bucket that was running")
	record.stop()
	t.check(not record.is_on() and record.frame_ledger() == ledger, "stopping switches it off and keeps its ledger")
	var none := FrameTiming.new()
	t.check(not none.is_on() and none.enter(FrameTiming.CROWD) == 0, "the null sink is off and charges nothing")
	none.leave(0)
	none.drew(FrameTiming.Draw.OTHER)
	none.scenery_job(FrameTiming.Job.GUARD)
	var kinds_line_up := true
	for kind: String in FrameTiming.Draw.keys():
		var fresh := FrameLedger.new(1)
		var each := FrameRecord.new()
		each.start(fresh)
		fresh.process_start(0)
		each.drew(FrameTiming.Draw[kind])
		kinds_line_up = kinds_line_up and _row_so_far(fresh)[FrameLedger.FIRST_COUNTER
				+ FrameLedger.COUNTER_NAMES.find("draws_" + kind.to_lower())] == 1
	for kind: String in FrameTiming.Job.keys():
		var fresh := FrameLedger.new(1)
		var each := FrameRecord.new()
		each.start(fresh)
		fresh.process_start(0)
		each.scenery_job(FrameTiming.Job[kind])
		var counter := "guard_preparations" if kind == "GUARD" else "jobs_" + kind.to_lower()
		kinds_line_up = kinds_line_up and _row_so_far(fresh)[FrameLedger.FIRST_COUNTER
				+ FrameLedger.COUNTER_NAMES.find(counter)] == 1
	t.check(kinds_line_up, "every draw and job kind lands on the counter of its own name")

## **A scenery update counts once and charges only what it spent beyond its budget**: one that ran inside
## it adds nothing to the over-budget time, one that ran over adds the excess alone.
func _test_a_scenery_update_charges_only_the_time_over_its_budget(t: TestRunner) -> void:
	var record := FrameRecord.new()
	var ledger := FrameLedger.new(8, 16667)
	record.start(ledger)
	ledger.process_start(Time.get_ticks_usec())
	record.scenery_update(5000, 3000)
	record.scenery_update(1000, 3000)
	var row := _row_so_far(ledger)
	t.check(row[FrameLedger.FIRST_COUNTER + FrameLedger.SCENERY_UPDATES] == 2, "both updates are counted")
	t.check(row[FrameLedger.FIRST_COUNTER + FrameLedger.SCENERY_OVER_BUDGET] == 2000,
			"and only the 2000 us one spent beyond its 3000 us budget is charged (%d)"
			% row[FrameLedger.FIRST_COUNTER + FrameLedger.SCENERY_OVER_BUDGET])

## The recorder counts the nodes' own `_draw()` calls by listening to their `draw` signal: a node of
## a counted class is connected as it enters the tree, whichever class it is, and only a running
## record counts; a node that is not one of those (a label) is not connected.
func _test_draws_are_counted_by_listening(t: TestRunner) -> void:
	var record := FrameRecord.new()
	var ledger := FrameLedger.new(2)
	record.start(ledger)
	ledger.process_start(0)
	var rig := _rig(t, record)
	var prop := Prop.new()
	t.add_child(prop)
	var label := Label.new()
	t.add_child(label)
	var chunk := Node2D.new()
	chunk.set_meta(FrameTiming.DRAW_KIND_META, FrameTiming.Draw.SCENERY)
	t.add_child(chunk)
	var marker := ClosureMarker.new()
	t.add_child(marker)
	prop.draw.emit()
	chunk.draw.emit()
	label.draw.emit()
	marker.draw.emit()
	var drawn := _row_so_far(ledger)
	var counters := FrameLedger.FIRST_COUNTER
	t.check(drawn[counters + FrameLedger.DRAWS_CROWD + FrameTiming.Draw.SCENERY] == 2 and drawn[counters + FrameLedger.DRAWS_CROWD + FrameTiming.Draw.OTHER] == 1
			and drawn[counters + FrameLedger.DRAWS_CROWD + FrameTiming.Draw.PLAYER] == 0,
			"a prop and a tagged canvas count as scenery, a marker as other, a label as nothing")
	t.remove_child(prop)
	t.add_child(prop)
	prop.draw.emit()
	t.check(_row_so_far(ledger)[counters + FrameLedger.DRAWS_CROWD + FrameTiming.Draw.SCENERY] == 1,
			"a node that re-enters the tree is counted once")
	record.stop()
	prop.draw.emit()
	t.check(_row_so_far(ledger)[counters + FrameLedger.DRAWS_CROWD + FrameTiming.Draw.SCENERY] == 0,
			"a record that is off counts nothing")
	record.start(ledger)
	# Each node of a counted class lands on the counter of its kind when it draws; one that is
	# not counted (a label) lands on none. Every node enters the tree, as the game's do.
	var someone := ParkFigure.new()
	someone.dress(AtlasLibrary.new(), ParkPeople.Placed.new(Vector2.ZERO, Color.WHITE,
			ParkPersonLook.new(ParkPeople.Pose.STANDING, &"brown", ParkPersonLook.SOUTH), 0))
	var nodes: Array[CanvasItem] = [someone, Prop.new(), SceneryLayer.new(), SceneryWater.new(),
		TrafficLight.new(), ParkFenceMarker.new(), MeterBar.new(), HomeArrow.new(),
		ModeButton.new(), DangerEdge.new(), FixtureSprite.new(Fixture.in_a_crossing(Fixture.Kind.STREET_LAMP,
		Vector2.ZERO, Vector2i.ZERO, Vector2i.RIGHT), FixtureKinds.of(Fixture.Kind.STREET_LAMP),
		AtlasLibrary.new(), SceneryDrawer.new()), Label.new()]
	var expected: Array[int] = [FrameTiming.Draw.SCENERY, FrameTiming.Draw.SCENERY,
		FrameTiming.Draw.SCENERY, FrameTiming.Draw.SCENERY, FrameTiming.Draw.OTHER, FrameTiming.Draw.OTHER,
		FrameTiming.Draw.OTHER, FrameTiming.Draw.OTHER, FrameTiming.Draw.OTHER,
		FrameTiming.Draw.BADGES, FrameTiming.Draw.SCENERY, -1]
	for i in nodes.size():
		var node := nodes[i]
		t.add_child(node)
		_row_so_far(ledger)
		node.draw.emit()
		var row := _row_so_far(ledger)
		var landed := -1
		for kind: String in FrameTiming.Draw.keys():
			if row[counters + FrameLedger.COUNTER_NAMES.find("draws_" + kind.to_lower())] > 0:
				landed = FrameTiming.Draw[kind]
		t.check(landed == expected[i], "%s is counted as kind %d (landed on %d)"
				% [node.get_class(), expected[i], landed])
		t.remove_child(node)
		node.free()
	rig.free_all()
	for node: CanvasItem in [prop, label, chunk, marker]:
		node.free()

## The flag and its page word, read the way the game reads them: off the configuration
## `RunConfig.parse()` builds from the command line, the page's query and the build.
func _test_the_flag_and_its_page_word(t: TestRunner) -> void:
	t.check(_debug_build(["--frame-record"]).asks_for_a_frame_record(),
			"the command line's --frame-record starts the record")
	t.check(_page("?debug=1&framerecord=1").asks_for_a_frame_record(),
			"?framerecord=1 starts it on a page whose bundle is open")
	t.check(not _page("?framerecord=1").asks_for_a_frame_record(),
			"a release page without ?debug=1 ignores ?framerecord=1")
	t.check(not _page("?debug=1&framerecord=0").asks_for_a_frame_record()
			and not _page("?debug=1").asks_for_a_frame_record(),
			"only the value 1 asks for it, and ?debug=1 alone does not")
	t.check(_page("?debug=1&framerecord=1").used_a_web_debug_flag(),
			"a page that records stays off the save, like the bundle's other words")

## The configuration a release page whose address bar says `query` runs on.
func _page(query: String) -> RunConfig:
	return RunConfig.parse(PackedStringArray(), query, false)

## The configuration a debug build started with `words` runs on.
func _debug_build(words: Array[String]) -> RunConfig:
	return RunConfig.parse(PackedStringArray(words), "", true)

## The scenery queue's deferred window: what its update left to the engine's flush is charged to
## `scenery` and counted apart, and the frame still adds up.
func _test_the_deferred_scenery_window(t: TestRunner) -> void:
	var ledger := FrameLedger.new(8, 16667)
	ledger.process_start(0)
	var outer := ledger.enter(FrameRecord.SCENERY, 100)
	ledger.switch_to(outer, 600)
	ledger.keep_this_frame()
	ledger.process_end(1000)
	ledger.deferred_scenery_begins(1500)
	ledger.deferred_scenery_ends(2500)
	ledger.drawn(4000)
	ledger.process_start(17000)
	var row: PackedInt64Array = ledger.rows()[0]
	var total := 0
	for i in FrameRecord.BUCKET_NAMES.size():
		total += row[FrameLedger.FIRST_BUCKET + i]
	t.check(row[FrameLedger.FIRST_BUCKET + FrameRecord.SCENERY] == 1500
			and row[FrameLedger.FIRST_BUCKET + FrameRecord.DRAW] == 2000
			and row[FrameLedger.FIRST_COUNTER + FrameLedger.SCENERY_DEFERRED] == 1000,
			"the flush's scenery work is scenery's, counted apart, and the rest of drawing is draw's")
	t.check(total == row[FrameLedger.FRAME], "and the frame still adds up")

## A slow frame whose callbacks fit in one budget was held up outside them; and the summary splits
## the slow frames by whether the scenery queue ran a job in them.
func _test_slow_frames_outside_callbacks_and_with_scenery(t: TestRunner) -> void:
	var ledger := FrameLedger.new(8, 16667)
	ledger.process_start(0)
	ledger.keep_this_frame()
	ledger.process_end(2000)
	ledger.drawn(3000)
	ledger.process_start(40000)
	t.check(ledger.readout_line().ends_with("outside callbacks")
			and ledger.readout_line().begins_with("slow 40.0/3.0 ms"),
			"a slow frame that was mostly waiting says so (%s)" % ledger.readout_line())
	var outer := ledger.enter(FrameRecord.SCENERY, 40100)
	ledger.add(FrameLedger.JOBS_GROUND, 1)
	ledger.switch_to(outer, 70100)
	ledger.keep_this_frame()
	ledger.process_end(70200)
	_drive(ledger, 80000, 40000, FrameRecord.CROWD, 30000)
	ledger.process_start(120000)
	var summary: Dictionary = ledger.report().summary
	var largest: Dictionary = summary.largest_cost_in_slow_frames
	var with_jobs: Dictionary = summary.largest_cost_in_slow_frames_with_scenery_jobs
	var without_jobs: Dictionary = summary.largest_cost_in_slow_frames_without_scenery_jobs
	t.check(largest.get(FrameLedger.OUTSIDE_CALLBACKS, 0) == 1
			and summary.slow_frames_with_scenery_jobs == 1
			and with_jobs.get("scenery", 0) == 1
			and summary.slow_frames_without_scenery_jobs == 2
			and without_jobs.get("crowd", 0) == 1,
			"the summary names waiting frames apart and splits slow frames by scenery jobs")

## The summary counts the frames that spent more on the units' draw (`unit_draw`) than the budget it
## works ahead under, and gives the most one spent; given no budget it counts none.
func _test_the_summary_counts_the_frames_the_units_draw_spends_over_its_budget(
		t: TestRunner) -> void:
	var ledger := FrameLedger.new(8, 16667)
	_drive(ledger, 0, 20000, FrameRecord.UNIT_DRAW, 1500)
	_drive(ledger, 20000, 20000, FrameRecord.UNIT_DRAW, 2500)
	_drive(ledger, 40000, 20000, FrameRecord.UNIT_DRAW, 7000)
	_drive(ledger, 60000, 20000, FrameRecord.CROWD, 9000)
	ledger.process_start(80000)
	var summary: Dictionary = ledger.report(2000).summary
	t.check(summary.unit_draw_frames_over_budget == 2,
			"two of the four frames spent more than the budget on the units' draw (%s)"
			% summary.unit_draw_frames_over_budget)
	t.check(is_equal_approx(summary.unit_draw_max_ms, 7.0),
			"and the most one spent was 7 ms (%s)" % summary.unit_draw_max_ms)
	var unbudgeted: Dictionary = ledger.report().summary
	t.check(unbudgeted.unit_draw_frames_over_budget == 0 and is_equal_approx(unbudgeted.unit_draw_max_ms, 7.0),
			"a summary asked with no budget counts no frame over it and still gives the most")

## A live event made with the record off is never timed, even once it is on; one made under it runs
## its drawn frame (its look's redraw) once a frame, inside `events`, and once the record stops, it
## still redraws and the record it ran under is not touched again. Its step times nothing of its
## own: the manager's physics tick that runs it is timed. Each event draws on real frames, one at
## a time (`_one_drawn_frame()`).
func _test_a_timed_body_runs_once(t: TestRunner) -> void:
	var record := FrameRecord.new()
	var def := Shipped.rows().by_id("protest")
	var untimed_view := _SlowView.new()
	var untimed_event := _event(t, def, untimed_view)
	var scratch := FrameLedger.new(4)
	record.start(scratch)
	scratch.process_start(Time.get_ticks_usec())
	await _one_drawn_frame(t, untimed_event)
	var untimed := _row_so_far(scratch)
	t.check(untimed[FrameLedger.FIRST_COUNTER + FrameLedger.TIMER_CALLS] == 0 and untimed_view.asked == 1,
			"an event handed no record is not timed while another is on")
	var view := _SlowView.new()
	var event := _event(t, def, view, record)
	await _one_drawn_frame(t, event)
	# Time spent after the frame, measured, lands in what was running before the event: had the
	# event left its bucket open, it would land in `events` on top of the redraw's own.
	var after_from := Time.get_ticks_usec()
	OS.delay_usec(4 * SPENT_US)
	var after := Time.get_ticks_usec() - after_from
	var timed := _row_so_far(scratch)
	t.check(view.asked == 1 and timed[FrameLedger.FIRST_BUCKET + FrameRecord.EVENTS] >= SPENT_US,
			"a timed event's drawn frame redraws once a frame, inside the events bucket (%d redraws)"
			% view.asked)
	t.check(timed[FrameLedger.FIRST_COUNTER + FrameLedger.TIMER_CALLS] == 1
			and timed[FrameLedger.FIRST_BUCKET + FrameRecord.PROCESS_REST] >= after
			and timed[FrameLedger.FIRST_BUCKET + FrameRecord.EVENTS] < after,
			"as one timed call, and the clock goes back to what was running")
	# Past its telegraph, so its first step announces it, in whatever bucket was running: its step
	# times nothing itself, so the time spent in the announcement is the rest of the process's.
	event.restore(EventSave.aged(def.telegraphs_for() + 0.01))
	var age := event.age()
	var slept := func(_instance: Variant) -> void: OS.delay_usec(SPENT_US)
	EventBus.event_activated.connect(slept)
	event.step(STEP)
	EventBus.event_activated.disconnect(slept)
	var stepped := _row_so_far(scratch)
	t.check(is_equal_approx(event.age(), age + STEP)
			and stepped[FrameLedger.FIRST_BUCKET + FrameRecord.PROCESS_REST] >= SPENT_US
			and stepped[FrameLedger.FIRST_BUCKET + FrameRecord.EVENTS] < SPENT_US
			and stepped[FrameLedger.FIRST_COUNTER + FrameLedger.TIMER_CALLS] == 0,
			"its step runs once a call and times nothing of its own")
	record.stop()
	await _one_drawn_frame(t, event)
	var stopped := _row_so_far(scratch)
	t.check(view.asked == 2
			and stopped[FrameLedger.FIRST_COUNTER + FrameLedger.TIMER_CALLS] == 0
			and stopped[FrameLedger.FIRST_BUCKET + FrameRecord.EVENTS] == 0,
			"once the record stops, an event made under it redraws once and times nothing")
	untimed_event.free()
	event.free()

## Lets `event` draw on exactly one real frame: its process callback is on from the start of one
## frame to the start of the next.
func _one_drawn_frame(t: TestRunner, event: EventInstance) -> void:
	await t.get_tree().process_frame
	event.set_process(true)
	await t.get_tree().process_frame
	event.set_process(false)

## The screen an event's look asks whether any of it is shown, which counts the asks and spends the
## time in each: the look asks it once in each drawn frame's redraw check, which is the call the
## record times under `events`, so the asks are the times the event's drawn frame ran its redraw
## check and the time spent in each is spent inside it.
class _SlowView extends DrawnView:
	var asked := 0

	## Overrides DrawnView.shows.
	func shows(_item: Node2D, _reach: Rect2) -> bool:
		asked += 1
		OS.delay_usec(SPENT_US)
		return true

## A live event standing alone, its process callback off until the test lets it draw, as
## `tests/test_acts.gd` builds one.
func _event(t: TestRunner, def: EventDef, view: DrawnView,
		timing: FrameTiming = null) -> EventInstance:
	var instance := EventInstance.new(ToldEvents.on(EventBus))
	var surroundings := EventSurroundings.new().reading(Shipped.rows()) \
			.shown_by(view) \
			.drawing_through(RecordingEventDrawer.new())
	if timing != null:
		surroundings.timed_by(timing)
	instance.setup(def, Vector2.ZERO, PackedVector2Array(), Vector2.RIGHT, surroundings)
	t.add_child(instance)
	instance.set_process(false)
	return instance

## The frame the ledger is in the middle of, closed the way the next frame's first callback closes
## it, as the row it writes — what the ledger records of a frame is its rows, and a frame a test is
## partway through is read by ending it. The next frame starts at once, counters at zero.
func _row_so_far(ledger: FrameLedger) -> PackedInt64Array:
	ledger.keep_this_frame()
	var at := Time.get_ticks_usec()
	ledger.process_end(at)
	ledger.process_start(at + 1)
	var rows := ledger.rows()
	return rows[rows.size() - 1]

## One kept frame starting at `start` and lasting `length`, of which `spent` went to `bucket`.
func _drive(ledger: FrameLedger, start: int, length: int, bucket: int, spent: int) -> void:
	ledger.process_start(start)
	var outer := ledger.enter(bucket, start + 100)
	ledger.switch_to(outer, start + 100 + spent)
	ledger.keep_this_frame()
	ledger.process_end(start + 200 + spent)


## The readout says the window and what is drawn, each line within the readout's width.
func _test_the_readout_says_the_view(t: TestRunner) -> void:
	var lines := FrameRecorder.view_lines()
	t.check(lines.size() == 2 and lines[0].begins_with("window") and lines[1].begins_with("drawn"),
			"the readout says the window and what is drawn")
	for line in lines:
		t.check(_fits_the_readout(line), "the line fits the readout: %s" % line)

## Whether `line` is no wider than the readout, at the font the readout uses.
func _fits_the_readout(line: String) -> bool:
	return ThemeDB.fallback_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1,
			FrameRecorder.READOUT_FONT_SIZE).x <= FrameRecorder.READOUT_WIDTH

## The record's environment carries the pixels the page draws, as the file a phone hands over, and
## what the timer costs on the device: the smallest step its clock takes and what a timing pair
## costs. Read off the file the recorder writes on the desktop as it leaves the tree.
func _test_the_environment_carries_the_view_and_the_clock(t: TestRunner) -> void:
	var rig := _rig(t, FrameRecord.new())
	t.remove_child(rig.recorder)
	var environment: Dictionary = JSON.parse_string(
			FileAccess.get_file_as_string(rig.sitting.frame_record_file()))["environment"]
	for key: String in ["window_width", "window_height", "device_pixel_ratio", "drawn_width", "drawn_height"]:
		# A headless window reports 0 by 0, so only the keys and the ratio are pinned.
		t.check(environment.has(key), "the record's environment carries %s" % key)
	t.check(environment["device_pixel_ratio"] > 0.0, "the ratio is never 0")
	t.check(environment.has("unit_draw_budget_usec") and environment["unit_draw_budget_usec"] > 0,
			"the budget the units' draw works ahead under is in the environment, for the summary's "
			+ "count of the frames over it to be read against")
	var step: float = environment["timer_resolution_usec"]
	t.check(step >= 1 and step < 2000, "the clock's smallest step is measured (%.0fus)" % step)
	t.check(environment["timer_pair_usec"] >= 0.0, "and so is what a timing pair costs")
	rig.free_all()

## Where the desktop record goes, written as a recorder leaves the tree: the first recorder of a
## sitting chooses a file in the folder it was handed and the sitting keeps it, and a recorder set up
## on a sitting that already keeps one, as the held restart's reload sets up the next, rewrites that
## file rather than starting a second, so a restart leaves one whole record.
func _test_a_sittings_recorders_write_one_file(t: TestRunner) -> void:
	var rig := _rig(t, FrameRecord.new())
	t.remove_child(rig.recorder)
	var chosen := rig.sitting.frame_record_file()
	t.check(chosen.begins_with(_SCRATCH_RECORDERS + "/") and FileAccess.file_exists(chosen),
			"the first recorder of a sitting writes its record in the folder it was handed (%s)"
			% chosen)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(chosen))
	# The file a recorder before the reload chose, named apart from any the clock could name.
	var kept := _SCRATCH_RECORDERS + "/kept-before-the-restart.json"
	rig.sitting.keep_frame_record_file(kept)
	rig.recorder.free()
	rig.recorder = FrameRecorder.new()
	t.add_child(rig.recorder)
	rig.recorder.setup(_no, _no, null, null, SceneryGround.Mode.ONE, _no, null, null,
			RunState.new(), rig.sitting, _SCRATCH_RECORDERS)
	t.remove_child(rig.recorder)
	t.check(rig.sitting.frame_record_file() == kept
			and FileAccess.get_file_as_string(kept).contains("nappy-frame-record"),
			"and the next recorder of the sitting rewrites the file it keeps")
	rig.free_all()

## The page's frame record is where the harbor's cost on a phone is read, so each frame's row says how many of its pictures that frame drew.
func _test_a_frame_says_how_much_of_the_harbor_it_drew(t: TestRunner) -> void:
	var record := FrameRecord.new()
	var rig := _rig(t, record)
	var crowd := Crowd.new()
	var events := FakeEventManager.new()
	var her := Stroller.new()
	var told := [0]
	var water := func() -> int:
		told[0] += 1
		return told[0]
	rig.recorder.free()
	rig.recorder = FrameRecorder.new()
	t.add_child(rig.recorder)
	rig.recorder.setup(_no, _yes, events, crowd, SceneryGround.Mode.ONE, water, her, null, RunState.new(), rig.sitting, _SCRATCH_RECORDERS)
	for frame in 4:
		await t.get_tree().process_frame
	var said: Array[int] = []
	for row in record.frame_ledger().rows():
		said.append(row[FrameLedger.FIRST_COUNTER + FrameLedger.WATER_PICTURES])
	t.check(said.size() >= 2 and said == range(said[0], said[0] + said.size()),
			"each frame's row carries what the water answered on it (%s)" % [said])
	rig.free_all()
	her.free()
	events.free()
	crowd.free()

func _yes() -> bool:
	return true

## The answer of a screen that is not up.
func _no() -> bool:
	return false

## A recorder in the tree on `record`, set up as `main` sets one up with no world to count, and its
## sitting's records handed a scratch folder so that a save, or leaving the tree, writes there and not
## under the player's own records. `free_all()` frees it all and removes the file.
func _rig(t: TestRunner, record: FrameRecord) -> _Rig:
	var rig := _Rig.new()
	rig.sitting = Sitting.new()
	rig.sitting.use_frame_timing(record)
	rig.recorder = FrameRecorder.new()
	t.add_child(rig.recorder)
	rig.recorder.setup(_no, _no, null, null, SceneryGround.Mode.ONE, _no, null, null,
			RunState.new(), rig.sitting, _SCRATCH_RECORDERS)
	return rig

class _Rig extends RefCounted:
	var recorder: FrameRecorder
	var sitting: Sitting

	func free_all() -> void:
		# Leaving the tree writes the record to the sitting's path.
		recorder.free()
		var written := sitting.frame_record_file()
		sitting.free()
		if written != "":
			DirAccess.remove_absolute(ProjectSettings.globalize_path(written))
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_frame_record_scratch_recorders"))
