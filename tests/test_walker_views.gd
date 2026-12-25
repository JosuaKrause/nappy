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
const DrawnWalk := preload("res://tests/drawn_walk.gd")

var _rig: ViewRig
## How many of the walkers told to step aside had the room.
var _stepped_aside := 0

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
	t.check(_stepped_aside > 0, "there was room to step aside on one side (%d)" % _stepped_aside)
	await _test_somebody_held_in_place_stands(t)
	_test_who_stands_moves_and_walks_on_as_they_would(t)
	_test_held_and_let_go_in_turn_nobody_flickers(t)
	_test_a_push_against_the_way_they_face_steps_back(t)
	_test_somebody_nobody_saw_comes_back_facing_their_last_step(t)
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
	look.picture(agent.velocity())
	var figure := WalkerFigure.new()
	var agreed := true
	var shown := {}
	for tick in 120:
		# A pace that changes from tick to tick, as a walker's does.
		var pace := 20.0 + 7.0 * float(tick % 9)
		look.advance(Vector2.RIGHT * pace * 0.02)
		figure.cover(pace * 0.02)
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
		look.advance(Vector2.RIGHT * WalkerFigure.CYCLE / WalkerFigure.FRAMES)
		stands = stands and _drawn_frame(look, agent) >= WalkerFigure.STANDING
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
			agent.advance_the_picture(agent.velocity() * 0.15)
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
		agent.advance_the_picture(agent.velocity() / 30.0)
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

## **A foot stays put in every frame that is drawn, and not only on the ticks**: stepped as the crowd steps it,
## the place a walker is drawn at is in every drawn frame the ground of the picture that shows. Stepping aside
## too, where they go down their street and across it at once: they step for the whole of that ground.
func _test_every_drawn_frame_is_on_the_pictures_own_ground(t: TestRunner) -> void:
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP]:
		await _watch_a_walker(t, "going %s" % way, way, Vector2.ZERO)
	for aside: Vector2 in [Vector2.UP, Vector2.DOWN]:
		await _watch_a_walker(t, "going east and stepping aside to %s" % aside, Vector2.RIGHT, aside)

## For how many ticks a walker is watched.
const TICKS := 6

func _watch_a_walker(t: TestRunner, what: String, way: Vector2, aside: Vector2) -> void:
	var agent := _rig.place_at_speed(CrowdAgent.Kind.WALKER, way, Tuning.PEDESTRIAN_SPEED.y)
	t.check(agent != null, "%s: a walker is placed" % what)
	if agent == null:
		return
	if aside != Vector2.ZERO:
		agent.step_aside(aside, Tuning.BUMP_STEP_ASIDE, Tuning.BUMP_STEP_ASIDE_TIME)
	var began := agent.position
	var recording := RecordingAtlas.new()
	recording.acquire(Crowd.ATLAS_GROUP)
	agent.use_atlas(recording)
	t.add_child(agent)
	var walk := DrawnWalk.new(agent, recording, agent.step)
	await walk.watch(t, TICKS)
	var went := agent.position - began
	# The footway ends beside one of its lanes, so only one of the two ways aside has room to step all the while.
	var all_the_while := LaneMover.STEER_SPEED * TICKS / Engine.physics_ticks_per_second - 0.1
	if aside == Vector2.ZERO or went.dot(aside) > all_the_while:
		_stepped_aside += 0 if aside == Vector2.ZERO else 1
		var faces := EightDirection.way(EightDirection.nearest(went))
		t.check(walk.apart_within_a_tick() > 0.4, "%s, frames are drawn well apart within one tick (%.2f of it)"
				% [what, walk.apart_within_a_tick()])
		t.check(walk.astray(faces) < 0.05, "%s, every one of %d drawn frames is on its picture's own ground (%.3f px off)"
				% [what, walk.frames(), walk.astray(faces)])
	walk.free()
	agent.free()
	recording.release(Crowd.ATLAS_GROUP)

## **Somebody whose way is held takes no step on the spot.** A body stands on the lane in front of them and
## another beside them, on the lane they would step over to, so they stay at the edge of their tile while
## they still mean to go on: they stand there with both feet down, and walk on when the way is clear.
func _test_somebody_held_in_place_stands(t: TestRunner) -> void:
	var agent := _rig.place_at_speed(CrowdAgent.Kind.WALKER, Vector2.RIGHT, Tuning.PEDESTRIAN_SPEED.y)
	t.check(agent != null, "a walker is placed to be held")
	if agent == null:
		return
	var here := _rig.map.world_to_tile(agent.position)
	_rig.map.obstruct_tiles(1, [here + Vector2i.RIGHT, here + Vector2i.UP, here + Vector2i.DOWN] as Array[Vector2i])
	var recording := RecordingAtlas.new()
	recording.acquire(Crowd.ATLAS_GROUP)
	agent.use_atlas(recording)
	t.add_child(agent)
	var held: Array[String] = []
	var stood_at := Vector2.ZERO
	for tick in 60:
		agent.step(1.0 / Engine.physics_ticks_per_second)
		await t.get_tree().process_frame
		if tick == 40:
			stood_at = agent.position
			recording.pictures_asked()
		elif tick > 40:
			held.append_array(_poses_in(recording.pictures_asked()))
	t.check(agent.position == stood_at and agent.velocity().length() > WalkerLook.IDLE_SPEED,
			"they are held on one point and mean to go on (%s, %s)" % [agent.position, agent.velocity()])
	agent.queue_redraw()
	await t.get_tree().process_frame
	held.append_array(_poses_in(recording.pictures_asked()))
	t.check(not held.is_empty() and held.all(func(pose: String) -> bool: return pose.begins_with("stand")),
			"and stand there with both feet down (%s)" % [held])
	_rig.map.release_obstruction(1)
	var poses := {}
	for tick in 20:
		agent.step(1.0 / Engine.physics_ticks_per_second)
		await t.get_tree().process_frame
		for pose in _poses_in(recording.pictures_asked()):
			poses[pose] = true
	t.check(agent.position != stood_at and poses.size() > 4, "let go, they walk on (%s)" % [poses.keys()])
	agent.free()
	recording.release(Crowd.ATLAS_GROUP)

## How long somebody is watched standing, in ticks: longer than any of the waits between two motions.
const STANDS_FOR := 600

## **Somebody who stands has a small motion, and it begins with the stop**: the first picture is the one a walk
## stops in, others follow for as long as they stand, asking twice in one tick shows the same one, and let go
## they walk on in the step they stopped in. The next stop begins from that first picture again. What moves
## when is `tests/test_standing_motion.gd`'s.
func _test_who_stands_moves_and_walks_on_as_they_would(t: TestRunner) -> void:
	var agent := _walker(t, Vector2.RIGHT)
	if agent == null:
		return
	var look := ViewRig.walker_look(agent)
	var goes := agent.velocity()
	look.picture(goes)
	look.advance(Vector2.RIGHT * 9.0)
	var in_step := look.picture(goes).z
	for stop in 2:
		t.check(look.picture(Vector2.ZERO).z == WalkerFigure.STANDING, "stop %d begins in the picture a walk stops in" % stop)
		var shown := {}
		var settled := true
		for tick in STANDS_FOR:
			look.advance(Vector2.ZERO)
			var frame := look.picture(Vector2.ZERO).z
			settled = settled and frame == look.picture(Vector2.ZERO).z and frame >= WalkerFigure.STANDING
			shown[frame] = true
		t.check(settled, "stop %d: a tick has one picture, of standing still" % stop)
		t.check(shown.size() > 4, "stop %d: they move while they stand (%d pictures)" % [stop, shown.size()])
		# A whole cycle of ground, which comes back to the step they stopped in.
		look.advance(Vector2.RIGHT * WalkerFigure.CYCLE)
		t.check(look.picture(goes).z == in_step, "stop %d: let go, they walk on in the step they stopped in" % stop)
	agent.free()

## Held and let go in turn, somebody walks on slowly and is never drawn standing in between; and stopped of
## themselves they stand at once.
func _test_held_and_let_go_in_turn_nobody_flickers(t: TestRunner) -> void:
	var agent := _walker(t, Vector2.RIGHT)
	if agent == null:
		return
	var look := ViewRig.walker_look(agent)
	look.picture(agent.velocity())
	var stood := 0
	var walked := {}
	for tick in 160:
		look.advance(Vector2.RIGHT if tick % 4 == 0 else Vector2.ZERO)
		var frame := _drawn_frame(look, agent)
		stood += 1 if frame >= WalkerFigure.STANDING else 0
		walked[frame] = true
	t.check(stood == 0, "let go every fourth tick, they never stand (%d ticks of 160)" % stood)
	t.check(walked.size() == WalkerFigure.FRAMES, "and go through the whole walk (%d)" % walked.size())
	look.advance(Vector2.RIGHT * 2.0)
	_stop(agent)
	t.check(_drawn_frame(look, agent) == WalkerFigure.STANDING, "stopping of themselves they stand at once")
	agent.free()

## Pushed back over the ground they came, somebody takes the same steps backward, and pushed square to the way
## they face, none.
func _test_a_push_against_the_way_they_face_steps_back(t: TestRunner) -> void:
	var agent := _walker(t, Vector2.RIGHT)
	if agent == null:
		return
	var look := ViewRig.walker_look(agent)
	look.picture(agent.velocity())
	look.advance(Vector2.RIGHT * 9.0)
	var there := _drawn_frame(look, agent)
	look.advance(Vector2.DOWN * 9.0)
	t.check(_drawn_frame(look, agent) == there, "pushed to the side, they are moved in the step they were in")
	look.advance(Vector2.RIGHT * 6.0)
	t.check(_drawn_frame(look, agent) != there, "going on, they step")
	look.advance(Vector2.LEFT * 6.0)
	t.check(_drawn_frame(look, agent) == there, "and pushed back, they step back")
	agent.free()

## **Somebody nobody saw comes back facing the way they last stepped, unless they have been turned since**: off
## the screen no stride is taken and a walker on their way has no facing worked out, so their last step is
## what faces them; one who stands is worked out, since they may be turned to the road without a step.
func _test_somebody_nobody_saw_comes_back_facing_their_last_step(t: TestRunner) -> void:
	var agent := _walker(t, Vector2.RIGHT)
	if agent == null:
		return
	var goes := agent.velocity()
	var look := ViewRig.walker_look(agent)
	look.picture(goes)
	look.advance_unseen(Vector2.DOWN * 2.0)
	look.goes_unseen()
	_stop(agent)
	var back := look.picture(agent.velocity())
	t.check(back.x == 2 and back.z == WalkerFigure.STANDING,
			"gone south and stopped unseen, they come back standing and facing south (%s)" % back)
	look.advance_unseen(Vector2.DOWN * 2.0)
	look.advance_unseen(Vector2.ZERO)
	look.goes_unseen()
	t.check(look.picture(Vector2.ZERO).x == 2, "and standing on, they keep facing it")
	# Turned to the way they would go while they stand, as at a curb: no step says so.
	var turned := _walker(t, Vector2.RIGHT)
	if turned != null:
		var facing_on := ViewRig.walker_look(turned)
		facing_on.advance_unseen(Vector2.DOWN * 2.0)
		facing_on.advance_unseen(Vector2.ZERO)
		facing_on.goes_unseen()
		t.check(facing_on.picture(Vector2.ZERO).x == 0,
				"one turned east while standing unseen comes back facing east")
		turned.free()
	agent.free()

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

## The poses of the bodies among `pictures`, in the order drawn.
static func _poses_in(pictures: Array[StringName]) -> Array[String]:
	var poses: Array[String] = []
	for name in pictures:
		if String(name).contains("_body_"):
			poses.append(String(name).get_slice("_body_", 1))
	return poses

## The pose of the walker's long shadow among `pictures`, or `otherwise` when none is there: what
## follows the way in its name.
static func _shadow_pose_in(pictures: Array[StringName], otherwise: String) -> String:
	for name in pictures:
		if String(name).contains("long-shadows/walker_"):
			var way_and_pose := String(name).get_slice("walker_", 1)
			return way_and_pose.substr(way_and_pose.find("_") + 1)
	return otherwise
