class_name FrameLedger
extends RefCounted
## Every frame's time by system, for the last few minutes of play, in preallocated storage — the
## arithmetic half of the per-system frame record, with every timestamp handed in so a test can
## drive a frame without a clock. `FrameRecord` is the switch the game's entry points call;
## `FrameRecorder` is the node that marks the engine's phases and gets the record off the device.
##
## **A frame runs from one frame's first callback to the next one's**, and its time is spent in
## `FrameRecord`'s buckets, one at a time: `switch_to()` charges the time since the last switch to
## the bucket that was running and starts the next. So the buckets of a closed frame add up to
## its length exactly, with whatever no named system claimed left in the phases' own rests.
##
## **A slow frame is one that ran into the next refresh**: longer than one and a half display
## budgets. On a display that waits for the refresh a frame lasts one budget or two, never in
## between, so the half budget of slack keeps the ordinary jitter of a frame that made it from
## being counted, while every frame that missed its refresh is. **A slow frame whose callbacks
## fit inside one budget was held up outside them** — the GPU, the compositor, the browser
## delaying its next animation frame all show as `wait` — so it is named `outside_callbacks`
## rather than after whichever small bucket happened to be largest.
##
## Nothing here allocates per frame, prints, or touches the world: a closed frame is copied into
## a ring of `PackedInt64Array` rows, the oldest overwritten once it is full, so the record always
## holds the most recent `capacity` frames of play.

## About five minutes at 60 frames a second.
const CAPACITY := 18000

## Per-frame counters, after the buckets in a row. The scenery jobs are counted by kind as the
## queue ran them; the guard preparations (the synchronous ones a region or item needs before it
## can be seen) are counted apart, whatever their kind. `SCENERY_DEFERRED` is the part of the
## frame's `scenery` that ran in the engine's deferred flush: the first draws the queue's
## jobs left behind them (see `deferred_scenery_begins()`).
const PHYSICS_STEPS := 0
const TIMER_CALLS := 1
const SCENERY_UPDATES := 2
const SCENERY_OVER_BUDGET := 3
const SCENERY_DEFERRED := 4
const JOBS_GROUND := 5
const JOBS_BUILDING := 6
const JOBS_PROP := 7
const JOBS_SHADOW := 8
const JOBS_DECAL := 9
const GUARD_PREPARATIONS := 10
const DRAWN := 11
const DRAW_CALLS := 12
const RENDER_OBJECTS := 13
const PRIMITIVES := 14
const CROWD_AGENTS := 15
const LIVE_EVENTS := 16
const PLAYER_X := 17
const PLAYER_Y := 18
const DAY := 19
const PROCESS_FRAME := 20
## What the engine itself measured for the viewport's last render, in microseconds, read at the
## post-draw callback (`RenderingServer.viewport_get_measured_render_time_cpu`). 0 where the
## engine does not report it.
const RENDER_CPU_USEC := 21
## How many of the game's own `_draw()` calls ran in the frame, by kind: seven consecutive counters
## from `DRAWS_CROWD`, one per `FrameTiming.Draw` kind in that order (the crowd's agents, the live
## events, the danger halos' rims, scenery, the danger badges, her own stroller, and every other),
## so a kind's counter is `DRAWS_CROWD + kind` (`FrameRecord.drew()`).
const DRAWS_CROWD := 22
## 1 in a frame of day 1's opening shot, 0 in a frame of play.
const OPENING_SHOT := 29
## How many of the harbor's small pictures the frame has the renderer draw (`HarborWater`), 0 while the view does not reach the water and between two of its moments:
## their cost is the renderer's, so what the harbor costs is read by comparing `render` and the frame between the rows with some and those with none.
const WATER_PICTURES := 30
const COUNTER_NAMES: Array[String] = ["physics_steps", "timer_calls", "scenery_updates",
	"scenery_over_budget_usec", "scenery_deferred_usec", "jobs_ground", "jobs_building",
	"jobs_prop", "jobs_shadow", "jobs_decal", "guard_preparations", "drawn", "draw_calls",
	"render_objects", "primitives", "crowd_agents", "live_events", "player_x", "player_y", "day",
	"process_frame", "render_cpu_usec", "draws_crowd", "draws_events", "draws_halos",
	"draws_scenery", "draws_badges", "draws_player", "draws_other", "opening_shot",
	"water_pictures"]
## The summary's name for a slow frame whose callbacks fit inside one display budget.
const OUTSIDE_CALLBACKS := "outside_callbacks"
## The readout's short names, so three costs fit the readout's width.
const SHORT_NAMES: Array[String] = ["phys", "proc", "scenery", "crowd", "infl", "events", "cues",
	"draw", "render", "wait", "tail", "rig", "resist", "udraw"]

## A row: when the frame started, how long it ran, whether it was slow, then one column per
## bucket and one per counter.
const START := 0
const FRAME := 1
const SLOW := 2
const FIRST_BUCKET := 3
const FIRST_COUNTER := FIRST_BUCKET + 14
const WIDTH := FIRST_COUNTER + 31

enum Phase { NONE, IN_FRAME, AFTER_PROCESS, AFTER_DRAW }

var capacity: int
## One refresh of the display.
var display_budget_usec: int
## Frames longer than this are slow: one and a half display budgets.
var slow_after_usec: int
## Frames kept, at most `capacity`.
var count := 0
## Frames kept and then overwritten by newer ones.
var _overwritten := 0
## Slow frames among every frame ever kept, overwritten ones included.
var _slow_frames := 0
## Whether the open frame is to be kept when it closes. `FrameRecorder` sets it each frame, so a
## paused game, the title and the summary are timed (the phases stay in step) but not kept.
var _keep := false

## Whether the open frame is to be kept when it closes.
func is_keeping() -> bool:
	return _keep

## Marks the open frame to be kept when it closes, or not (`on` false).
func keep_this_frame(on := true) -> void:
	_keep = on
## The last kept slow frame's row, meaningful once `_slow_frames` is above zero. Copied into
## place rather than sliced, so a slow frame allocates nothing either.
var _last_slow := PackedInt64Array()

var _rows := PackedInt64Array()
var _next := 0
var _spent := PackedInt64Array()
var _counters := PackedInt64Array()
var _current := FrameRecord.PROCESS_REST
var _since := 0
var _frame_start := -1
var _phase := Phase.NONE
var _readout := ""
var _readout_for := -1
var _deferred_outer := FrameRecord.DRAW
var _deferred_since := 0

func _init(rows: int = CAPACITY, budget_usec: int = 16667) -> void:
	capacity = clampi(rows, 1, CAPACITY)
	display_budget_usec = budget_usec
	slow_after_usec = budget_usec * 3 / 2
	assert(WIDTH == _columns().size(), "FrameLedger.WIDTH must match its columns")
	_rows.resize(capacity * WIDTH)
	_spent.resize(FrameRecord.BUCKET_NAMES.size())
	_counters.resize(COUNTER_NAMES.size())
	_last_slow.resize(WIDTH)

static func _columns() -> Array[String]:
	var names: Array[String] = ["start_usec", "frame_usec", "slow"]
	for bucket in FrameRecord.BUCKET_NAMES:
		names.append(bucket + "_usec")
	names.append_array(COUNTER_NAMES)
	return names

# ------------------------------------------------------------------ the clock ---

## Charges the time since the last switch to the bucket that was running, starts `bucket`, and
## answers the bucket that was running.
func switch_to(bucket: int, now: int) -> int:
	_spent[_current] += now - _since
	_since = now
	var previous := _current
	_current = bucket
	return previous

## `switch_to()`, counted as one timed entry point: how many there were in a frame is what the
## record's own cost scales with.
func enter(bucket: int, now: int) -> int:
	_counters[TIMER_CALLS] += 1
	return switch_to(bucket, now)

## The scenery queue's deferred window opens: the engine's flush is about to run what an update
## left behind it — the first draw of a new region, a newly shown building, a shadow chunk or a
## decal — and that is charged to `scenery` until the window closes. `SceneryResidency`
## queues both ends as deferred calls around its update, so whatever the update queued runs
## between them, whichever ground mode queued it.
func deferred_scenery_begins(now: int) -> void:
	_deferred_outer = switch_to(FrameRecord.SCENERY, now)
	_deferred_since = now

func deferred_scenery_ends(now: int) -> void:
	_counters[SCENERY_DEFERRED] += now - _deferred_since
	switch_to(_deferred_outer, now)

func add(counter: int, amount: int) -> void:
	_counters[counter] += amount

func set_counter(counter: int, value: int) -> void:
	_counters[counter] = value

# ----------------------------------------------------------------- the phases ---

## The first physics callback of a step. The first one after the process step begins a frame.
func physics_step(now: int) -> void:
	if _phase != Phase.IN_FRAME:
		_begin_frame(now)
	_counters[PHYSICS_STEPS] += 1
	switch_to(FrameRecord.PHYSICS_REST, now)

## The last physics callback of a step: what follows, until the next callback of any kind, is the
## engine's own flush of what the callbacks queued and the physics server's step.
func physics_end(now: int) -> void:
	if _phase == Phase.IN_FRAME:
		switch_to(FrameRecord.PHYSICS_TAIL, now)

## The first process callback. Begins a frame if no physics step did.
func process_start(now: int) -> void:
	if _phase != Phase.IN_FRAME:
		_begin_frame(now)
	switch_to(FrameRecord.PROCESS_REST, now)

## The last process callback: what follows is drawing.
func process_end(now: int) -> void:
	switch_to(FrameRecord.DRAW, now)
	_phase = Phase.AFTER_PROCESS

## The renderer's pre-draw callback: what follows is the renderer's own work. A headless run never
## calls this, so its `render` is 0.
func pre_draw(now: int) -> void:
	if _phase != Phase.AFTER_PROCESS:
		return
	switch_to(FrameRecord.RENDER, now)

## The renderer's post-draw callback: what follows is waiting. A headless run draws nothing and
## never calls this, so its whole span after process is `draw`, and its `drawn` column is 0.
## Without a pre-draw callback first (a test's frame), the span up to here is all `draw`.
func drawn(now: int) -> void:
	if _phase != Phase.AFTER_PROCESS:
		return
	switch_to(FrameRecord.WAIT, now)
	_counters[DRAWN] = 1
	_phase = Phase.AFTER_DRAW

func _begin_frame(now: int) -> void:
	if _frame_start >= 0:
		switch_to(_current, now)
		if _keep:
			_keep_frame(now - _frame_start)
	_spent.fill(0)
	_counters.fill(0)
	_keep = false
	_frame_start = now
	_since = now
	_phase = Phase.IN_FRAME

func _keep_frame(length: int) -> void:
	var offset := _next * WIDTH
	var slow := length > slow_after_usec
	_rows[offset + START] = _frame_start
	_rows[offset + FRAME] = length
	_rows[offset + SLOW] = 1 if slow else 0
	for i in _spent.size():
		_rows[offset + FIRST_BUCKET + i] = _spent[i]
	for i in _counters.size():
		_rows[offset + FIRST_COUNTER + i] = _counters[i]
	if slow:
		_slow_frames += 1
		for i in WIDTH:
			_last_slow[i] = _rows[offset + i]
	_next = (_next + 1) % capacity
	if count == capacity:
		_overwritten += 1
	else:
		count += 1

# ------------------------------------------------------------------- reading ---

## The kept frames, oldest first, one `PackedInt64Array` row each.
func rows() -> Array[PackedInt64Array]:
	var first := 0 if count < capacity else _next
	var out: Array[PackedInt64Array] = []
	for i in count:
		var offset := ((first + i) % capacity) * WIDTH
		out.append(_rows.slice(offset, offset + WIDTH))
	return out

## A row's `n` largest costs, largest first, as `[bucket index, microseconds]` pairs. `wait` is
## not a cost and is never among them.
static func _top_costs(row: PackedInt64Array, n: int = 3) -> Array:
	var costs: Array = []
	for i in FrameRecord.BUCKET_NAMES.size():
		if i != FrameRecord.WAIT:
			costs.append([i, row[FIRST_BUCKET + i]])
	costs.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return costs.slice(0, n)

## What a row's callbacks took: the frame without its `wait`.
static func work_usec(row: PackedInt64Array) -> int:
	return row[FRAME] - row[FIRST_BUCKET + FrameRecord.WAIT]

## Whether any scenery job ran in a row's frame, guard preparations included.
static func scenery_ran(row: PackedInt64Array) -> bool:
	var jobs := 0
	for counter: int in [JOBS_GROUND, JOBS_BUILDING, JOBS_PROP, JOBS_SHADOW, JOBS_DECAL,
			GUARD_PREPARATIONS]:
		jobs += row[FIRST_COUNTER + counter]
	return jobs > 0

## What a slow frame is named after: its largest cost, or `OUTSIDE_CALLBACKS` when its callbacks
## fit inside one display budget and the frame was held up outside them.
func slow_cause(row: PackedInt64Array) -> String:
	if work_usec(row) < display_budget_usec:
		return OUTSIDE_CALLBACKS
	return FrameRecord.BUCKET_NAMES[_top_costs(row, 1)[0][0]]

## The readout's line: the last slow frame's length and what its callbacks took, as
## `frame/work`, then its three largest costs in ms under short names — or two, when `fits` (a width test the caller supplies) says
## three do not fit. Built once per slow frame rather than once per frame the readout asks.
func readout_line(fits: Callable = Callable()) -> String:
	if _slow_frames == 0:
		return "slow  none yet"
	if _readout_for != _slow_frames:
		var head := "slow %.1f/%.1f ms" % [_last_slow[FRAME] / 1000.0,
			work_usec(_last_slow) / 1000.0]
		if slow_cause(_last_slow) == OUTSIDE_CALLBACKS:
			_readout = head + "  outside callbacks"
		else:
			for n: int in [3, 2, 1]:
				var parts: Array[String] = []
				for cost: Array in _top_costs(_last_slow, n):
					parts.append("%s %.1f" % [SHORT_NAMES[cost[0]], cost[1] / 1000.0])
				_readout = head + "  " + "  ".join(parts)
				if not fits.is_valid() or fits.call(_readout):
					break
		_readout_for = _slow_frames
	return _readout

## The record as one dictionary for a file: the rows, their column names, and a summary that
## answers the question the record exists for — in the slow frames, which system was largest, and
## whether the scenery queue had run a job in them; and, over every frame, how many spent more on
## the units' draw than the budget it works ahead under (`unit_draw_budget_usec`, the caller's; none
## are counted where it is zero) and the most one frame spent on it. **The frame figures are given
## twice**, as recorded and without the dev route rig's own time (`FrameRecord.RIG`, `frame_usec` less
## `rig_usec`): a `--route` walk carries the walker's planning in its frames, which is not the game's,
## and the second set reads the game alone. The two are equal in play, where the rig bucket is zero.
func report(unit_draw_budget_usec := 0) -> Dictionary:
	var kept := rows()
	var lengths: Array[int] = []
	var lengths_without_rig: Array[int] = []
	var over_budget := 0
	var over_budget_without_rig := 0
	var buckets := FrameRecord.BUCKET_NAMES.size()
	var all_spent := PackedInt64Array()
	all_spent.resize(buckets)
	var with_spent := all_spent.duplicate()
	var without_spent := all_spent.duplicate()
	var largest := {}
	var largest_with := {}
	var largest_without := {}
	var with_count := 0
	var without_count := 0
	var unit_draw_over := 0
	var unit_draw_most := 0
	var json_rows: Array = []
	for row in kept:
		json_rows.append(Array(row))
		lengths.append(row[FRAME])
		var unit_draw: int = row[FIRST_BUCKET + FrameRecord.UNIT_DRAW]
		unit_draw_most = maxi(unit_draw_most, unit_draw)
		if unit_draw_budget_usec > 0 and unit_draw > unit_draw_budget_usec:
			unit_draw_over += 1
		var without_rig: int = row[FRAME] - row[FIRST_BUCKET + FrameRecord.RIG]
		lengths_without_rig.append(without_rig)
		over_budget += 1 if row[FRAME] > display_budget_usec else 0
		over_budget_without_rig += 1 if without_rig > display_budget_usec else 0
		for i in buckets:
			all_spent[i] += row[FIRST_BUCKET + i]
		if row[SLOW] != 1:
			continue
		var cause := slow_cause(row)
		largest[cause] = int(largest.get(cause, 0)) + 1
		if scenery_ran(row):
			with_count += 1
			largest_with[cause] = int(largest_with.get(cause, 0)) + 1
			for i in buckets:
				with_spent[i] += row[FIRST_BUCKET + i]
		else:
			without_count += 1
			largest_without[cause] = int(largest_without.get(cause, 0)) + 1
			for i in buckets:
				without_spent[i] += row[FIRST_BUCKET + i]
	lengths.sort()
	lengths_without_rig.sort()
	var summary := {"frames": kept.size(), "slow_frames": with_count + without_count,
		"display_budget_ms": display_budget_usec / 1000.0,
		"slow_after_ms": slow_after_usec / 1000.0,
		"frame_p50_ms": _percentile(lengths, 0.5), "frame_p95_ms": _percentile(lengths, 0.95),
		"frame_p99_ms": _percentile(lengths, 0.99),
		"frame_max_ms": lengths.back() / 1000.0 if not lengths.is_empty() else 0.0,
		"frames_over_budget": over_budget,
		"frame_without_rig_p50_ms": _percentile(lengths_without_rig, 0.5),
		"frame_without_rig_p95_ms": _percentile(lengths_without_rig, 0.95),
		"frame_without_rig_p99_ms": _percentile(lengths_without_rig, 0.99),
		"frame_without_rig_max_ms":
				lengths_without_rig.back() / 1000.0 if not lengths_without_rig.is_empty() else 0.0,
		"frames_over_budget_without_rig": over_budget_without_rig,
		"mean_ms_per_frame": _means(all_spent, kept.size()),
		"mean_ms_per_slow_frame": _means(_sum(with_spent, without_spent), with_count + without_count),
		"largest_cost_in_slow_frames": largest,
		"unit_draw_frames_over_budget": unit_draw_over,
		"unit_draw_max_ms": unit_draw_most / 1000.0,
		"slow_frames_with_scenery_jobs": with_count,
		"mean_ms_per_slow_frame_with_scenery_jobs": _means(with_spent, with_count),
		"largest_cost_in_slow_frames_with_scenery_jobs": largest_with,
		"slow_frames_without_scenery_jobs": without_count,
		"mean_ms_per_slow_frame_without_scenery_jobs": _means(without_spent, without_count),
		"largest_cost_in_slow_frames_without_scenery_jobs": largest_without}
	return {"capacity": capacity, "retained": kept.size(), "overwritten": _overwritten,
		"slow_frames_ever": _slow_frames, "columns": _columns(), "rows": json_rows,
		"summary": summary}

static func _means(spent: PackedInt64Array, frames: int) -> Dictionary:
	var means := {}
	for i in spent.size():
		means[FrameRecord.BUCKET_NAMES[i]] = spent[i] / 1000.0 / maxi(1, frames)
	return means

static func _sum(a: PackedInt64Array, b: PackedInt64Array) -> PackedInt64Array:
	var total := a.duplicate()
	for i in total.size():
		total[i] += b[i]
	return total

static func _percentile(sorted: Array[int], fraction: float) -> float:
	if sorted.is_empty():
		return 0.0
	return sorted[ceili(sorted.size() * fraction) - 1] / 1000.0
