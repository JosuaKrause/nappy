extends RefCounted
## The eight-sector heading selector (`EightDirection`) and its walker caller (`CrowdAgent`).
##
## `tests/test_stroller.gd` already pins the selector's own boundary/hold behaviour through the
## rig that used to own it; this suite pins the same behaviour through the shared class directly,
## plus the walker-specific wiring: which sector a heading selects, that a stopped walker keeps its
## last facing and stands, that each walker keeps one walk, and that a fresh placement's own heading
## clears whatever was drawn before in one step. The pictures and the frame the ground comes to are
## `tests/test_walker_figure.gd`'s.

## The speed of a clear heading handed to the selector directly: well above any idle threshold.
const SPEED := 90.0

## How far a sidestep asked of a walker moves its steering target (`CrowdAgent.step_aside()`), so
## a diagonal sector is a walker whose lane has a gap to close, the way a bump or a narrow pavement
## leaves it. Any distance does: the cross term is `LaneMover.STEER_SPEED` at either size.
const SIDESTEP := 8.0

## Every sector's `[lane heading, sidestep]`, `0` (east) to `7` (north-east): the cardinal sectors are a
## walker on a lane with nothing to steer across, the diagonals one of the two lanes that lead to it
## and the sidestep that opens the cross-lane gap.
const SECTOR_LANES: Array = [
	[Vector2.RIGHT, Vector2.ZERO],   # 0 E
	[Vector2.RIGHT, Vector2.DOWN],   # 1 SE
	[Vector2.DOWN, Vector2.ZERO],    # 2 S
	[Vector2.DOWN, Vector2.LEFT],    # 3 SW
	[Vector2.LEFT, Vector2.ZERO],    # 4 W
	[Vector2.LEFT, Vector2.UP],      # 5 NW
	[Vector2.UP, Vector2.ZERO],      # 6 N
	[Vector2.UP, Vector2.RIGHT],     # 7 NE
]

const ViewRig := preload("res://tests/view_rig.gd")
const RecordingAtlas := preload("res://tests/recording_atlas.gd")

var _rig: ViewRig

func run(t: TestRunner) -> void:
	_rig = ViewRig.new()
	_test_selector_nearest_covers_all_eight(t)
	_test_selector_boundary_hold(t)
	_test_selector_wrap_boundary_holds(t)
	_test_selector_idle_threshold_retains(t)
	_test_walker_headings_select_the_expected_view(t)
	_test_a_stopped_walker_keeps_its_view(t)
	_test_a_fresh_heading_clears_the_previous_hold_in_one_step(t)
	_test_a_moving_walker_steps_by_the_ground_it_covers(t)
	_test_a_stopped_walker_stands_with_both_feet_down(t)
	await _test_each_walker_keeps_one_of_two_walks(t)
	await _test_a_placed_walkers_shadow_steps_with_the_walk(t)
	await _test_every_drawn_frame_is_on_the_pictures_own_ground(t)
	await _test_a_walker_off_the_screen_is_not_drawn(t)
	_rig.release_atlas()

# ------------------------------------------------------------------- selector ---

func _test_selector_nearest_covers_all_eight(t: TestRunner) -> void:
	for sector in range(8):
		var heading := Vector2.from_angle(deg_to_rad(sector * 45.0))
		t.check(EightDirection.nearest(heading) == sector,
				"heading at %d degrees is nearest sector %d" % [sector * 45, sector])

func _test_selector_boundary_hold(t: TestRunner) -> void:
	var current := EightDirection.nearest(Vector2.from_angle(deg_to_rad(0.0)))
	current = EightDirection.update(current, Vector2.from_angle(deg_to_rad(26.0)))
	t.check(current == 0, "five degree hold keeps east just past the 22.5 degree boundary")
	current = EightDirection.update(current, Vector2.from_angle(deg_to_rad(28.0)))
	t.check(current == 1, "east changes to southeast after the hysteresis margin")
	current = EightDirection.update(current, Vector2.from_angle(deg_to_rad(24.0)))
	t.check(current == 1, "southeast holds while turning back inside the margin")
	current = EightDirection.update(current, Vector2.from_angle(deg_to_rad(16.0)))
	t.check(current == 0, "southeast returns to east below the margin")

func _test_selector_wrap_boundary_holds(t: TestRunner) -> void:
	var current := EightDirection.update(2, Vector2.from_angle(deg_to_rad(330.0)))
	current = EightDirection.update(current, Vector2.from_angle(deg_to_rad(340.0)))
	t.check(current == 7, "north-east holds through the zero degree wrap")
	current = EightDirection.update(current, Vector2.from_angle(deg_to_rad(345.0)))
	t.check(current == 0, "east wins after crossing the wrapped boundary")

## The one behaviour `Stroller` never needed, since its own `facing` is never the zero vector:
## a heading at or below the idle threshold holds instead of being read as a facing at all.
func _test_selector_idle_threshold_retains(t: TestRunner) -> void:
	var current := EightDirection.update(6, Vector2.from_angle(deg_to_rad(90.0)) * SPEED, 5.0)
	t.check(current == 2, "a clear heading above the threshold still updates normally")
	current = EightDirection.update(current, Vector2(3.0, 0.0), 5.0)
	t.check(current == 2, "a heading at or under the idle threshold holds the current sector")
	current = EightDirection.update(current, Vector2.ZERO, 5.0)
	t.check(current == 2, "a exactly zero heading holds too")
	current = EightDirection.update(current, Vector2.ZERO)
	t.check(current == 2, "and so does the default zero threshold Stroller relies on")

# --------------------------------------------------------------------- walker ---

## A walker the game placed on a lane running along `heading` (`CrowdAgent.setup()`), at the pace
## that placement rolled.
func _walker(t: TestRunner, heading: Vector2) -> CrowdAgent:
	var agent := _rig.place(CrowdAgent.Kind.WALKER, heading)
	t.check(agent != null, "a walker is placed heading %s" % heading)
	return agent

## A walker facing `sector`: placed on the lane of `SECTOR_LANES`, and for a diagonal sidestepped
## (`CrowdAgent.step_aside()`) so its steering target is a lane over and its heading swings onto the
## diagonal, as it does for a walker nudged aside by the player. Null when there is no such
## placement; that the walker then draws that sector is what the callers read off its look.
func _walker_facing(t: TestRunner, sector: int) -> CrowdAgent:
	var lane: Array = SECTOR_LANES[sector]
	var agent := _walker(t, lane[0])
	if agent == null:
		return null
	if lane[1] != Vector2.ZERO:
		agent.step_aside(lane[1], SIDESTEP, 1.0)
	return agent

## The sector `look` draws `agent` in now: the first term of the picture it hands the walker's
## redraw gate (`AgentLook.picture()`), read at the walker's own `velocity()` as `CrowdAgent` reads
## it, which is the sector `WalkerLook.draw_body()` draws.
static func _drawn_sector(look: WalkerLook, agent: CrowdAgent) -> int:
	return look.picture(agent.velocity()).x

## The frame `look` draws `agent` in now, the picture's third term the same way.
static func _drawn_frame(look: WalkerLook, agent: CrowdAgent) -> int:
	return look.picture(agent.velocity()).z

func _test_walker_headings_select_the_expected_view(t: TestRunner) -> void:
	for sector in range(8):
		var agent := _walker_facing(t, sector)
		if agent == null:
			continue
		var look := ViewRig.walker_look(agent)
		# Started from the opposite sector every time, so the assertion below is never passing
		# because the previous iteration's hold happened to already agree.
		look.view = (sector + 4) % 8
		var frame := _drawn_sector(look, agent)
		t.check(frame == sector,
				"heading %d degrees selects sector %d (got %d)" % [sector * 45, sector, frame])
		agent.free()

## A give-way, a queue or a halt all reach the walker the same way: `WalkerStrategy._yield_factor()` zeroing
## `LaneMover.velocity()` while it has already arrived at its lane centre, which is exactly the "at rest"
## the look reads as no heading at all. A walker is told to wait the way the player's
## bump tells it (`CrowdAgent.step_aside()` along its own line of travel, away from where it is going).
func _test_a_stopped_walker_keeps_its_view(t: TestRunner) -> void:
	var agent := _walker(t, Vector2.RIGHT)
	if agent == null:
		return
	var look := ViewRig.walker_look(agent)
	look.view = 6  # start from the opposite sector so the frame below cannot pass by luck
	var moving_frame := _drawn_sector(look, agent)
	t.check(moving_frame == 0, "walking east settles on the east view first")

	# Stopped: no cross-lane gap, and the along term reads zero through the same yield the crowd
	# actually stops a walker with.
	_stop(agent)
	var stopped_frame := _drawn_sector(look, agent)
	t.check(stopped_frame == moving_frame,
			"a stopped walker keeps the view it was last drawn with (%d, still %d)"
			% [moving_frame, stopped_frame])
	agent.free()

## Tells `agent` to wait where it stands: asked to get out of the way of somebody ahead of it on its
## own line of travel, it waits rather than hurrying across (`WalkerStrategy.step_aside()`).
func _stop(agent: CrowdAgent) -> void:
	var behind := -agent.heading()
	agent.step_aside(behind, SIDESTEP, 1.0)

## `LaneMover.setup()` places a walker with no cross-lane steering yet running
## (`WalkerLook.picture()`'s own doc), so this pins the property through the real placement: a walker
## drawn as one sector, then placed again, shows the new lane's own heading on the very next frame,
## because that heading is exactly on a sector centre, 45 degrees clear of its neighbours — twice the
## hold's own 27.5 degree reach — the same "no prior-view hold" guarantee `Stroller.reset_at()`
## gives a new day.
func _test_a_fresh_heading_clears_the_previous_hold_in_one_step(t: TestRunner) -> void:
	var agent := _walker_facing(t, 1)  # south-east, the kind of diagonal only real steering ever produces
	if agent == null:
		return
	var look := ViewRig.walker_look(agent)
	look.view = 1
	t.check(_drawn_sector(look, agent) == 1, "settled on southeast before the placement")

	# A fresh placement: a new lane and direction, no detour or yield left running, sitting exactly
	# on its own lane centre. Placed again until it points north, an adjacent-ish sector to the
	# stale one above.
	var placed_north := false
	for seed_value in range(1, ViewRig.ROLLS):
		look.view = 1
		agent.setup(CrowdAgent.Kind.WALKER, _rig.map, _rig.field, seed_value,
				0.5 * float(seed_value % 2))
		if agent.heading().is_equal_approx(Vector2.UP):
			placed_north = true
			break
	t.check(placed_north, "a walker is placed again heading north")
	t.check(_drawn_sector(look, agent) == 6,
			"the new north heading already wins over the stale southeast view (got %d)"
			% _drawn_sector(look, agent))
	agent.free()

# ---------------------------------------------------------------------- walk ---

func _test_a_moving_walker_steps_by_the_ground_it_covers(t: TestRunner) -> void:
	var agent := _walker(t, Vector2.RIGHT)
	if agent == null:
		return
	var look := ViewRig.walker_look(agent)
	var figure := WalkerFigure.new()
	var agreed := true
	var shown := {}
	for tick in 120:
		# A pace that changes from tick to tick, as a walker's does.
		var pace := 20.0 + 7.0 * float(tick % 9)
		look.advance(Vector2.RIGHT * pace, 0.02)
		figure.cover(Vector2.RIGHT * pace * 0.02)
		agreed = agreed and _drawn_frame(look, agent) == figure.walking_frame()
		shown[_drawn_frame(look, agent)] = true
	t.check(agreed, "a moving walker draws the frame its ground has come to")
	t.check(shown.size() == WalkerFigure.FRAMES, "and goes through the whole walk (%d)" % shown.size())
	agent.free()

## The same give-way, queue or halt that holds the view (`_test_a_stopped_walker_keeps_its_view()`)
## puts both feet down, whatever the stride was doing.
func _test_a_stopped_walker_stands_with_both_feet_down(t: TestRunner) -> void:
	var agent := _walker(t, Vector2.RIGHT)
	if agent == null:
		return
	var look := ViewRig.walker_look(agent)
	_stop(agent)
	var stands := true
	for eighth in WalkerFigure.FRAMES:
		look.advance(Vector2.RIGHT * WalkerFigure.CYCLE / WalkerFigure.FRAMES, 1.0)
		stands = stands and _drawn_frame(look, agent) == WalkerFigure.STANDING
	t.check(stands, "a stopped walker stands, wherever in its stride it stopped")
	agent.free()

## Read off what a placed walker in the tree asks its library for. Both walks turn up among the
## placements, and a walker that has gone on for more than a cycle still walks the one it had.
func _test_each_walker_keeps_one_of_two_walks(t: TestRunner) -> void:
	var recording := RecordingAtlas.new()
	recording.acquire(Crowd.ATLAS_GROUP)
	var walks := {}
	var kept := true
	for seed_value in range(1, 25):
		var agent := _rig.rolled(CrowdAgent.Kind.WALKER, seed_value)
		agent.use_atlas(recording)
		t.add_child(agent)
		var own := {}
		for step in 10:
			agent.advance_the_picture(0.15)
			agent.queue_redraw()
			await t.get_tree().process_frame
			for name in recording.pictures_asked():
				for walk in WalkerFigure.WALKS:
					if String(name).contains(walk):
						own[walk] = true
		kept = kept and own.size() == 1
		walks.merge(own)
		agent.free()
	recording.release(Crowd.ATLAS_GROUP)
	t.check(kept, "a walker walks one walk from frame to frame")
	t.check(walks.size() == WalkerFigure.WALKS.size(), "and both are in the crowd (%s)" % [walks.keys()])

## **A placed walker casts its shadow, and it steps with the walk.** Placed the way the game places it
## (`CrowdAgent.setup()`, so it has a shape) and put in the tree over a library that records what it
## is asked for, its shadow node draws the rendered shadow of the pose the body is drawn in.
func _test_a_placed_walkers_shadow_steps_with_the_walk(t: TestRunner) -> void:
	var agent := _rig.place(CrowdAgent.Kind.WALKER, Vector2.RIGHT)
	t.check(agent != null, "a walker is placed heading east")
	if agent == null:
		return
	var recording := RecordingAtlas.new()
	recording.acquire(Crowd.ATLAS_GROUP)
	agent.use_atlas(recording)
	t.add_child(agent)
	await t.get_tree().process_frame
	var asked := recording.pictures_asked()
	t.check(not asked.has(GroundShape.SHADOW_OVAL_PICTURE), "a placed walker has no oval under them")
	var poses := {}
	var in_step := true
	var shadow := _shadow_pose_in(asked, "")
	for step in 30:
		agent.advance_the_picture(1.0 / 30.0)
		agent.end_the_frame(0.0)
		await t.get_tree().process_frame
		# A redraw of the body that shows the same pose again leaves its shadow as it is.
		var pictures := recording.pictures_asked()
		shadow = _shadow_pose_in(pictures, shadow)
		poses[shadow] = true
		for name in pictures:
			if String(name).contains("_body_"):
				in_step = in_step and String(name).get_slice("_body_", 1) == shadow
	t.check(in_step, "every redraw shows the shadow of the pose drawn")
	t.check(poses.size() > 2, "through the frames of the walk (%s)" % [poses.keys()])
	agent.free()
	recording.release(Crowd.ATLAS_GROUP)

## The factor the ticks are slowed by for `_test_every_drawn_frame_is_on_the_pictures_own_ground()`, each
## still a tick's own length of the game, so that several frames are drawn in one.
const TICKS_APART := 4

## Steps a walker on every tick, as the crowd does, and keeps what each drawn frame shows of it, read after
## its own `_process()` by running later than it does.
class DrawnFrames extends Node:
	var walker: CrowdAgent
	var shadow: GroundShadow
	var library: RecordingAtlas
	## Ticks passed, and where the walker was at the last two.
	var ticks := 0
	var previous := Vector2.ZERO
	var current := Vector2.ZERO
	## One entry a drawn frame: the tick it is drawn after, how far into the next one, and where the walker
	## is drawn, read off the shadow that is laid down with it.
	var drawn_after: Array[int] = []
	var into: Array[float] = []
	var places: Array[Vector2] = []
	## The picture that shows, read off what the last drawing asked for, so of the frame before.
	var pictures: Array[int] = []

	func _init(of: CrowdAgent, from: RecordingAtlas) -> void:
		walker = of
		library = from
		current = of.position
		process_priority = 1
		for child in of.get_children():
			if child is GroundShadow:
				shadow = child

	func _physics_process(delta: float) -> void:
		ticks += 1
		previous = current
		walker.step(delta)
		current = walker.position

	func _process(_delta: float) -> void:
		if ticks < 2:
			return
		var asked := library.pictures_asked()
		if not places.is_empty():
			for name in asked:
				if String(name).contains("_body_"):
					pictures.append(String(name).get_slice("_", String(name).get_slice_count("_") - 1).to_int())
		var fraction := Engine.get_physics_interpolation_fraction()
		drawn_after.append(ticks)
		into.append(fraction)
		var corner := shadow.outlines(Vector2.ZERO)[0][0]
		places.append(previous.lerp(current, fraction) + corner + WalkerFigure.GROUND_POINT_ON_THE_SHADOW)

## **A foot stays put in every frame that is drawn, and not only on the ticks**: the engine draws a walker
## between its last two ticks, and more than one picture of the walk goes by in a tick. Stepped as the
## crowd steps it, in every drawn frame the place the walker is drawn is the same place in the picture that
## shows: that picture's own ground, a picture's ground on from the one before.
func _test_every_drawn_frame_is_on_the_pictures_own_ground(t: TestRunner) -> void:
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP]:
		var agent := _rig.place_at_speed(CrowdAgent.Kind.WALKER, way, Tuning.PEDESTRIAN_SPEED.y)
		t.check(agent != null, "a walker is placed heading %s" % way)
		if agent == null:
			continue
		var recording := RecordingAtlas.new()
		recording.acquire(Crowd.ATLAS_GROUP)
		agent.use_atlas(recording)
		t.add_child(agent)
		var rate := Engine.physics_ticks_per_second
		var scale := Engine.time_scale
		var steps := Engine.max_physics_steps_per_frame
		Engine.physics_ticks_per_second = floori(rate / float(TICKS_APART))
		Engine.time_scale = scale * Engine.physics_ticks_per_second / rate
		Engine.max_physics_steps_per_frame = 1
		var frames := DrawnFrames.new(agent, recording)
		t.add_child(frames)
		while frames.ticks < 6:
			await t.get_tree().process_frame
		Engine.physics_ticks_per_second = rate
		Engine.time_scale = scale
		Engine.max_physics_steps_per_frame = steps
		var a_picture := WalkerFigure.CYCLE / WalkerFigure.FRAMES
		var astray := 0.0
		var first := 0.0
		var within_a_tick := 0.0
		var earliest: Dictionary[int, float] = {}
		for i in frames.pictures.size():
			var on_the_picture := frames.places[i].dot(way) - frames.pictures[i] * a_picture
			if i == 0:
				first = on_the_picture
			astray = maxf(astray, absf(wrapf(on_the_picture - first,
					-WalkerFigure.CYCLE * 0.5, WalkerFigure.CYCLE * 0.5)))
			var tick := frames.drawn_after[i]
			earliest[tick] = minf(earliest.get(tick, 1.0), frames.into[i])
			within_a_tick = maxf(within_a_tick, frames.into[i] - earliest[tick])
		t.check(within_a_tick > 0.4, "going %s, frames are drawn well apart within one tick (%.2f of it)"
				% [way, within_a_tick])
		t.check(astray < 0.05, "going %s, every one of %d drawn frames is on its picture's own ground (%.3f px off)"
				% [way, frames.pictures.size(), astray])
		frames.free()
		agent.free()
		recording.release(Crowd.ATLAS_GROUP)

## A screen that shows the walkers or is far from them, as a case says.
class MovedScreen extends CrowdView:
	var shown := Rect2()

	## Overrides CrowdView.drawn_box.
	func drawn_box() -> Rect2:
		return shown

## A walker the screen shows is drawn in every frame while it walks, one that only the margin of the box
## holds is not drawn between two ticks, and one outside the box is drawn in no frame.
func _test_a_walker_off_the_screen_is_not_drawn(t: TestRunner) -> void:
	var agent := _walker(t, Vector2.RIGHT)
	if agent == null:
		return
	var screen := MovedScreen.new()
	agent.use_crowd_parts(null, null, screen, null)
	t.add_child(agent)
	var drawn: Array[int] = [0]
	agent.draw.connect(func() -> void: drawn[0] += 1)
	var here := Rect2(agent.position, Vector2.ZERO).grow(200.0)
	# The box begins inside the walker's reach by less than the margin.
	var beside := Rect2(agent.position + Vector2(CrowdAgent.DRAWN_REACH.end.x - DrawnView.MARGIN * 0.5, -200.0),
			here.size)
	var far := Rect2(here.position - Vector2(5000.0, 5000.0), here.size)
	var cases: Dictionary[String, Rect2] = {"on the screen": here, "in its margin": beside,
			"on it again": here, "off it": far}
	for where in cases:
		screen.shown = cases[where]
		agent.end_the_frame(0.0)
		# The frame in which what was asked for before is drawn.
		await t.get_tree().process_frame
		await t.get_tree().process_frame
		drawn[0] = 0
		for frame in 8:
			await t.get_tree().process_frame
		t.check(drawn[0] >= 7 if cases[where] == here else drawn[0] == 0,
				"%s, a walking walker is drawn %d times in 8 frames with no tick" % [where, drawn[0]])
	agent.free()

## The pose of the walker's long shadow among `pictures`, or `otherwise` when none is there: what
## follows the way in its name.
static func _shadow_pose_in(pictures: Array[StringName], otherwise: String) -> String:
	for name in pictures:
		if String(name).contains("long-shadows/walker_"):
			var way_and_pose := String(name).get_slice("walker_", 1)
			return way_and_pose.substr(way_and_pose.find("_") + 1)
	return otherwise
