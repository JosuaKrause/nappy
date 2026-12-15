class_name CurlyPuffinSight
extends RefCounted
## Measurement probe for the design tutorial-noise-bubbles (build 0): what the tutorial's thoughts will
## rest on. Not a suite: it prints numbers rather than asserting, so it lives under `tests/probes/`,
## where the runner never discovers it, and runs only by name:
##
##     tools/test.sh probes/curly_puffin_sight.gd
##
## Prints, one prefix per question (the evidence folder's README says how each is read):
##
## - `SEEN`: per walk and per thing with a drawn box, when it is first in sight ahead of her by the plan's
##   rule (its whole drawn box inside the view, or partly in it for `FALLBACK_SECONDS`), how far it is, how far the
##   nearest crosswalk is, the rate of its field at the top of its beat on her way (at the lane of her
##   sidewalk furthest from it, at its nearest lane, and on the far sidewalk), the most the far-lane rate
##   reached before it fell behind her, and the case the plan's section 3.3 sorts it into.
## - `GLOW`: per thing, the seconds its rim was drawn, the seconds at half strength or more
##   (`ExcitementHalo._magnitude_for()` over `EntityHalo.MAX_ALPHA` at or above 0.5), the first such
##   moment and whether the thing was wholly in view and ahead of her then.
## - `DOGWALKER`: per walk, each dog walker's creation, sight and nearest approach, where she stood at each
##   (on the street before the junction box before lesson (3)'s street, in that box, or on the street) and
##   whether the director sent it; the same walk with the view's focus never told where the camera is
##   (`Mode.VIEW_UNTOLD`) and told as the game tells it, and the census over the city suites' seeds.
## - `PASS`: three passes of the man shouting across the beat of his shout (his side meeting him,
##   his side overtaking him, the far side), the net points of each pass at each phase of his beat.
##
## **The walk** is `tests/tutorial_walk_rig.gd`'s (the real city, day order, events, her camera as the game moves
## it), with the real `Baby` charged by the events (and, in `Mode.CROWD`, by the crowd and its cars stepped
## beside them), and **the view's focus told where the camera looks each tick, as the game tells it**: the
## director sites what it sends against that view, and a focus left at the origin sends a thing down a
## line the player never sees (`Mode.VIEW_UNTOLD`).
##
## Sight is judged against the camera's centre (`Stroller.view_centre_of()`), the whole view (the tap scheme,
## no covered corners) and the drawn box (`EventInstance.drawn_box()`).
##
## **Each tick runs `EventManager.step_the_repeats()` first, as the game's tick does** (`_tick_the_events()`): the
## finished are retired, since a finished thing's clock has stopped and its ledger (`ExcitementSource.landed()`)
## would otherwise never drain, so it would read as a rim from anywhere and sit in the total the decay is shared over.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const Rig := preload("res://tests/tutorial_walk_rig.gd")
const STEP := 0.1
## The six seeds the plan's three earlier probes walked.
const SEEDS: Array[int] = [4400, 5152, 71717, 4431, 5165, 71808]
## Ahead of her is within this cosine of her facing (`WalkWideWatcher.AHEAD_COSINE`).
const AHEAD_COSINE := 0.3
## A row partly in view this long counts as seen without ever being wholly so.
const FALLBACK_SECONDS := 0.5
## Her way is the ten tiles ahead of her.
const LOOK_PX := 10.0 * Tuning.TILE_SIZE
const LANE := float(Tuning.TILE_SIZE)
## A sidewalk's centre line to the far sidewalk's, across the carriageway (sidewalk 2, road 2, sidewalk 2 tiles).
const ACROSS := 128.0
## Her own width: the room a sidewalk must leave beside a solid body.
const ROOM := 2.0 * Tuning.PLAYER_BODY_RADIUS
const HALF_STRENGTH := 0.5
const CROSSWALK_TILES := 10
## How many phases of the man shouting's beat a pass is walked at.
const LAST_PASS_PHASES := 20
enum Mode { BARE, CROWD, VIEW_UNTOLD }

func run(t: TestRunner) -> void:
	for day: int in [1, 2]:
		for seed_value in SEEDS:
			Walk.new(t, seed_value, day, Mode.BARE).walk()
	for day: int in [1, 2]:
		for seed_value in SEEDS:
			Walk.new(t, seed_value, day, Mode.CROWD).walk()
	for seed_value in SEEDS:
		Walk.new(t, seed_value, 1, Mode.VIEW_UNTOLD).walk()
	# The city suites' other seeds, walked bare, for how far the six are typical.
	for day: int in [1, 2]:
		for seed_value in Rig.seeds():
			if not SEEDS.has(seed_value):
				Walk.new(t, seed_value, day, Mode.BARE).walk()
	_census(t)
	_yeller_passes()
	t.check(true, "a probe asserts nothing")

## The dog walker the director sends on day 1's second street, met or not, over the city suites' seeds
## (the walk is `tests/tutorial_walk_rig.gd`'s own, which tells the view's focus as the game does).
func _census(t: TestRunner) -> void:
	var met := 0
	var walked := 0
	var missed: Array[String] = []
	for seed_value in Rig.seeds():
		var found := Rig.walk(t, seed_value)
		if found.is_empty():
			continue
		walked += 1
		var on_its_street := false
		for seen: Dictionary in found:
			if bool(seen.get("sent", false)) and seen["where"] == Rig.OUT_ON_THREE:
				on_its_street = true
		met += 1 if on_its_street else 0
		if not on_its_street:
			missed.append("%d %s" % [seed_value, found])
	print("DOGWALKER census over the city suites' seeds: walks=%d, the sent dog walker met on its street=%d; not met: %s" % [walked, met, missed])

# --------------------------------------------------------------------------------- the man shouting ---

const YELLER := "homeless_yeller"
## Her lateral offsets from the line he paces: the lane beside his on his sidewalk (16 px, the pass the
## route's line gives), and across the carriageway (119 px, the far side of day 1's measured walks).
const OFFSETS: Array[float] = [0.0, 16.0, 32.0, 48.0, 80.0, 112.0, 119.0, 144.0]
const PASS_STEP := 1.0 / 30.0
const LEAD := 500.0
const BEAT_PX := 8.0 * Tuning.TILE_SIZE
## The arrivals walked: his age when she starts, from 0 over `ARRIVALS` steps. Two periods run at once, his
## shout's beat (5 s) and his pacing (a round trip of his beat), and their common multiple is 85 s, so the
## arrivals cover that long in half-second steps and every pairing of the two is met.
const ARRIVALS := 172
const ARRIVAL_STEP := 0.5
## A beat is binned by where it stands at her nearest approach.
const BINS := 10

## What one pass came to.
class PassResult:
	extends RefCounted
	var net := 0.0
	var inside := 0.0
	var meeting := false
	var turned := false
	var beat_at_nearest := 0.0
	var multiplier := 0.0

## The man shouting passed at every arrival: she walks at `Tuning.WALK_SPEED` along the line he paces, awake,
## charged by his field through `EventInstance.source()` as `tests/probes/m174_pass.gd` charges a pass, and billed the
## walking decay while inside his reach. She starts `LEAD` px ahead of him in the way he is heading when she
## starts, walking toward him, or behind him walking his way; which one the pass is at its nearest approach
## (she meets him or overtakes him) is read from the two velocities there, since he turns at the ends of his
## beat, and a pass he turned in is flagged. Binned by where his beat stands when she is nearest.
func _yeller_passes() -> void:
	var def := Shipped.rows().by_id(YELLER)
	var beat := def.pulses_every()
	print("PASS row %s: field peak %.1f/s, beat %.1f s (multiplier 0.25 at phase 0, 1.0 at %.1f s), paces %.0f px at %.0f px/s, heard within %.0f px, decay %.1f/s, %d arrivals over %.0f s" % [
			YELLER, def.peak(), beat, beat * 0.5, BEAT_PX, def.speed(), def.heard_within(),
			Tuning.EXCITEMENT_DECAY_WALKING, ARRIVALS, ARRIVALS * ARRIVAL_STEP])
	for offset in OFFSETS:
		for start_behind: bool in [false, true]:
			var found: Array[PassResult] = []
			for i in ARRIVALS:
				found.append(_yeller_pass(def, start_behind, offset, float(i) * ARRIVAL_STEP))
			_print_passes(def, offset, start_behind, found)

func _print_passes(def: EventDef, offset: float, start_behind: bool, found: Array[PassResult]) -> void:
	var head := "PASS %3.0f px, started %s" % [offset, "behind him" if start_behind else "ahead of him"]
	for meeting: bool in [true, false]:
		for pure_only: bool in [false, true]:
			var count := 0
			var total := 0.0
			var low := INF
			var high := -INF
			var seconds := 0.0
			for r in found:
				if r.meeting != meeting or (pure_only and r.turned):
					continue
				count += 1
				total += r.net
				low = minf(low, r.net)
				high = maxf(high, r.net)
				seconds += r.inside
			if count == 0:
				continue
			print("%s | at nearest she %s him%s | n %3d | mean %6.2f | lowest %6.2f | highest %6.2f | spread %5.2f | %.1f s inside his reach" % [
					head, "meets" if meeting else "overtakes", " (he did not turn)" if pure_only else "",
					count, total / float(count), low, high, high - low, seconds / float(count)])
	if is_equal_approx(offset, 16.0) or is_equal_approx(offset, 119.0):
		var beat := def.pulses_every()
		for meeting: bool in [true, false]:
			var sums: Array[float] = []
			var lows: Array[float] = []
			var highs: Array[float] = []
			var counts: Array[int] = []
			for b in BINS:
				sums.append(0.0)
				lows.append(INF)
				highs.append(-INF)
				counts.append(0)
			for r in found:
				if r.meeting != meeting or r.turned:
					continue
				var b := clampi(int(r.beat_at_nearest / beat * float(BINS)), 0, BINS - 1)
				sums[b] += r.net
				counts[b] += 1
				lows[b] = minf(lows[b], r.net)
				highs[b] = maxf(highs[b], r.net)
			var cells := ""
			for b in BINS:
				if counts[b] == 0:
					cells += " [-]"
				else:
					cells += " [%.1f %.1f..%.1f]" % [sums[b] / float(counts[b]), lows[b], highs[b]]
			print("PASSBEAT %s | he did not turn, she %s him | by his beat at her nearest approach, in %.1f s bins (mean low..high): %s" % [
					head, "meets" if meeting else "overtakes", beat / float(BINS), cells])

static func _yeller_pass(def: EventDef, start_behind: bool, offset: float, age_at_start: float) -> PassResult:
	var path := PackedVector2Array([Vector2.ZERO, Vector2(BEAT_PX, 0.0)])
	var instance := EventInstance.new()
	instance.setup(def, path[0], path)
	for _i in int(ceil((def.telegraphs_for() + 0.05 + age_at_start) / PASS_STEP)):
		instance.step(PASS_STEP)
	var heading_x := signf(instance.facing_now().x)
	if is_zero_approx(heading_x):
		heading_x = 1.0
	var her := instance.position + Vector2(heading_x * LEAD * (-1.0 if start_behind else 1.0), offset)
	var velocity := Vector2(heading_x * Tuning.WALK_SPEED * (1.0 if start_behind else -1.0), 0.0)
	var result := PassResult.new()
	var nearest := INF
	var elapsed := 0.0
	var entered := 0.0
	var beat := def.pulses_every()
	for _i in int(ceil((((LEAD * 2.0 + BEAT_PX) / (Tuning.WALK_SPEED - def.speed()))) / PASS_STEP)):
		instance.step(PASS_STEP)
		elapsed += PASS_STEP
		her += velocity * PASS_STEP
		var gap := her.distance_to(instance.position)
		if gap <= def.heard_within():
			result.net += (instance.source().contribution_at(her) - Tuning.EXCITEMENT_DECAY_WALKING) * PASS_STEP
			result.inside += PASS_STEP
			var facing := signf(instance.facing_now().x)
			if is_zero_approx(entered):
				entered = facing
			elif facing != entered and facing != 0.0:
				result.turned = true
		if gap < nearest:
			nearest = gap
			result.meeting = signf(instance.facing_now().x) * velocity.x < 0.0
			result.beat_at_nearest = fmod(def.telegraphs_for() + 0.05 + age_at_start + elapsed, beat)
			result.multiplier = instance.current_intensity() / def.peak()
	instance.free()
	return result

# -------------------------------------------------------------------------------------- the geometry ---

## Her sidewalk and the street round it at the point of her way nearest a thing.
class Lanes:
	extends RefCounted
	var on_way := Vector2.ZERO
	var lateral := 0.0
	var direction := Vector2.RIGHT
	## How far along the way, from her, its nearest point to the thing is.
	var along := 0.0
	## The unit vector across her sidewalk, and how far its two edges are from `on_way` along it.
	var across := Vector2.DOWN
	var edge_plus := 0.0
	var edge_minus := 0.0
	var far_lane := Vector2.ZERO
	var near_lane := Vector2.ZERO
	var far_side_far := Vector2.INF
	var far_side_near := Vector2.INF
	var on_a_sidewalk := false

static func _type_at(map: CityMap, point: Vector2) -> GameEnums.TileType:
	return map.tile_at(map.world_to_tile(point))

static func _is_road(map: CityMap, point: Vector2) -> bool:
	var type := _type_at(map, point)
	return type == GameEnums.TileType.ROAD or type == GameEnums.TileType.CROSSING

## A plain sidewalk is one tile each side of her line.
const SIDEWALK_TILES_EACH_SIDE := 1

## How many tiles follow each other from `from` along `step` (a tile's width, on one axis), up to `cap`:
## sidewalk tiles, or for `sidewalk` false road tiles. A street is sidewalk, road, sidewalk, two tiles each, so
## the caps keep a count to one street: past a corner the tiles across her line are another street's
## sidewalk. The first sample is half a tile along, since her line is the middle of her sidewalk, the
## boundary of its two tiles, which a tile lookup cannot place.
static func _tiles_run(map: CityMap, from: Vector2, step: Vector2, sidewalk: bool, cap: int) -> int:
	var count := 0
	var p := from + step * 0.5
	for _i in cap:
		var wanted := _type_at(map, p) == GameEnums.TileType.SIDEWALK if sidewalk else _is_road(map, p)
		if not wanted:
			break
		count += 1
		p += step
	return count

## The lanes of her sidewalk at the point of `way` nearest `thing`, read off the tiles across the way (it runs
## along a grid axis, down the middle of her sidewalk): her sidewalk is the run of sidewalk tiles each side
## of it, a lane to a tile, and the far sidewalk the run of sidewalk tiles after the carriageway on the side
## the road is.
static func lanes_at(map: CityMap, way: PackedVector2Array, thing: Vector2, facing: Vector2) -> Lanes:
	var found := Lanes.new()
	var best := INF
	var walked := 0.0
	found.on_way = way[0]
	found.direction = facing if facing != Vector2.ZERO else Vector2.RIGHT
	for i in way.size() - 1:
		if way[i].is_equal_approx(way[i + 1]):
			continue
		var closest := Geometry2D.get_closest_point_to_segment(thing, way[i], way[i + 1])
		var d := thing.distance_to(closest)
		if d < best:
			best = d
			found.on_way = closest
			found.direction = (way[i + 1] - way[i]).normalized()
			found.along = walked + way[i].distance_to(closest)
		walked += way[i].distance_to(way[i + 1])
	found.lateral = thing.distance_to(found.on_way)
	found.near_lane = found.on_way
	found.far_lane = found.on_way
	var axis := Vector2(signf(found.direction.x) if absf(found.direction.x) > absf(found.direction.y) else 0.0,
			signf(found.direction.y) if absf(found.direction.y) >= absf(found.direction.x) else 0.0)
	found.across = axis.orthogonal()
	var step := found.across * LANE
	var plus := _tiles_run(map, found.on_way, step, true, SIDEWALK_TILES_EACH_SIDE)
	var minus := _tiles_run(map, found.on_way, -step, true, SIDEWALK_TILES_EACH_SIDE)
	found.on_a_sidewalk = plus + minus > 0
	if not found.on_a_sidewalk:
		return found
	found.edge_plus = LANE * float(plus)
	found.edge_minus = LANE * float(minus)
	var lanes: Array[Vector2] = []
	for k in plus:
		lanes.append(found.on_way + step * (float(k) + 0.5))
	for k in minus:
		lanes.append(found.on_way - step * (float(k) + 0.5))
	found.far_lane = lanes[0]
	found.near_lane = lanes[0]
	for lane in lanes:
		if thing.distance_to(lane) > thing.distance_to(found.far_lane):
			found.far_lane = lane
		if thing.distance_to(lane) < thing.distance_to(found.near_lane):
			found.near_lane = lane
	for toward: float in [1.0, -1.0]:
		var run := plus if toward > 0.0 else minus
		var carriageway := _tiles_run(map, found.on_way + step * toward * float(run), step * toward, false,
				Lattices.up().width() - 2 * Lattices.game().sidewalk())
		if carriageway == 0:
			continue
		var past := found.on_way + step * toward * float(run + carriageway)
		var far_tiles := _tiles_run(map, past, step * toward, true, Lattices.game().sidewalk())
		for k in far_tiles:
			var lane := past + step * toward * (float(k) + 0.5)
			if found.far_side_far == Vector2.INF or thing.distance_to(lane) > thing.distance_to(found.far_side_far):
				found.far_side_far = lane
			if found.far_side_near == Vector2.INF or thing.distance_to(lane) < thing.distance_to(found.far_side_near):
				found.far_side_near = lane
		break
	return found

## How many tiles of her way the cases are decided on: 20, twice the ten the plan names, so that a thing in
## view beyond the tenth is still read (and flagged as beyond it).
const LONG_WAY_PX := 2.0 * LOOK_PX

## The widest gap between a solid body (its shape's reach, `EventInstance.solid_reach()`) and an edge of the
## sidewalk the lanes describe.
static func room_of(ev: EventInstance, lanes: Lanes) -> float:
	if not lanes.on_a_sidewalk:
		return 0.0
	var half_width := ev.solid_reach() if ev.is_solid() else 0.0
	var across := (ev.global_position - lanes.on_way).dot(lanes.across)
	return maxf(lanes.edge_plus - (across + half_width), lanes.edge_minus + (across - half_width))

static func rate_at(ev: EventInstance, point: Vector2) -> float:
	if point == Vector2.INF or ev.peak() <= 0.0:
		return 0.0
	return ev.field_at(point, ev.peak(), Vector2.INF)

# ---------------------------------------------------------------------------------------- a walk ---

## What a walk learns of one event instance.
class Seen:
	extends RefCounted
	var row := ""
	var created := 0.0
	var created_gap := 0.0
	var created_in_view := false
	var sent := false
	var has_box := false
	## Where the day's market stall stood against her when this thing was first wholly in view, as a line (the dog
	## walker's only).
	var stall_text := ""
	var part_t := -1.0
	var whole_t := -1.0
	var sight_t := -1.0
	var kind := ""
	var at_start := false
	var gap := 0.0
	var gap_through := 0.0
	var lateral := 0.0
	var ground := ""
	var crossing_px := INF
	var crossing_tiles := 99
	var solid := false
	var peak := 0.0
	var beats := false
	var multiplier := 0.0
	var rate_far := 0.0
	var rate_near := 0.0
	var rate_far_side := 0.0
	var rate_far_side_near := 0.0
	var rate_far_max := 0.0
	var rate_far_max_t := 0.0
	var tracking := true
	var room := 0.0
	var along := 0.0
	var decided_t := -1.0
	var decided_gap := 0.0
	var straight_lateral := 0.0
	var straight_room := 0.0
	var straight_along := 0.0
	var straight_on_sidewalk := false
	var straight_edges := Vector2.ZERO
	var straight_side := 0.0
	var on_her_sidewalk := false
	var straight_on_rate := 0.0
	var way_turns_off := false
	var case_id := ""
	var nearest := INF
	var nearest_t := 0.0
	var multiplier_nearest := 0.0
	var lit := 0.0
	var half := 0.0
	var half_t := -1.0
	var half_gap := 0.0
	var half_ahead := false
	var half_whole := false
	var top_net := 0.0
	var top_rate := 0.0
	var last_t := 0.0
	## Where she stood when it was created, first in sight and first wholly in view (`Walk._place_of()`), and how
	## far she was then from the junction box before lesson (3)'s street.
	var created_place := ""
	var created_box_px := 0.0
	var sight_place := ""
	var sight_box_px := 0.0
	var whole_place := ""
	var whole_box_px := 0.0

class Walk:
	extends RefCounted
	var _t: TestRunner
	var _seed: int
	var _day: int
	var _mode: CurlyPuffinSight.Mode
	var _tag := ""
	var _city: City
	var _route: TutorialRoute
	## The junction box she comes onto lesson (3)'s street by, in tiles; an empty rect where the route has none.
	var _lesson_box := Rect2i()
	var _events: EventManager
	var _crowd: Crowd
	var _player: Stroller
	var _baby: Baby
	var _focus: FakeViewFocus
	var _path: Array[Vector2] = []
	var _progress := 0
	var _clock := 0.0
	var _seen: Dictionary = {}
	var _order: Array[CurlyPuffinSight.Seen] = []
	var _last_centre := Vector2.INF
	var _last_travel := 0.0
	var _peak_bar := 0.0
	var _crowd_lit := 0.0
	var _rims_at_once := 0

	func _init(t: TestRunner, seed_value: int, day: int, mode: CurlyPuffinSight.Mode) -> void:
		_t = t
		_seed = seed_value
		_day = day
		_mode = mode
		_tag = ["bare", "crowd", "view untold"][mode]

	static func _rng(seed_value: int, stream: String) -> RandomNumberGenerator:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("noisewalk:%d:%s" % [seed_value, stream])
		return rng

	func walk() -> void:
		var run := RunCity.started_run(2)
		_city = RunCity.new_city(CurlyPuffinSight.CITY_SCENE)
		_t.add_child(_city)
		var map := CityGenerator.generate(_seed, Lattices.game())
		RunCity.build(_city, run, map)
		var walks := TutorialWalks.on(_city.map())
		var first := walks.route_for(DaySpec.TutorialWalk.FIRST)
		_route = walks.route_for(DaySpec.TutorialWalk.FIRST if _day == 1 else DaySpec.TutorialWalk.SECOND)
		if first == null or _route == null:
			print("SEEN day %d seed %d [%s]: no route" % [_day, _seed, _tag])
			_city.free()
			return
		if _day == 2:
			GivenRun.settled(run, 1, first.park_block())
		_city.use_tutorial_walks(walks)
		_lesson_box = _box_before_lesson_street()
		var state := CityState.new()
		state.begin_day(_city.map().plans_by_block(), _day)
		_city.start_day(state, _day, _rng(_seed, "closures"))
		var consumed: Array[String] = []
		_events = RunCity.events(_city)
		_events.start_day(DaySpec.for_day(_day), _rng(_seed, "events"), consumed)
		_crowd = RunCity.crowd(_city)
		_path = CurlyPuffinSight.Rig._to_the_park(_city, _route)
		if _path.size() < 2:
			print("SEEN day %d seed %d [%s]: no path" % [_day, _seed, _tag])
			_city.free()
			return
		_player = Stroller.new()
		var camera := Camera2D.new()
		camera.name = "Camera2D"
		camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
		camera.enabled = false
		_player.add_child(camera)
		_t.add_child(_player)
		_player.set_physics_process(false)
		_events.use_player(_player)
		_focus = FakeViewFocus.new()
		_events.use_view_focus(_focus)
		_baby = Baby.new()
		_baby.name = "Baby"
		_baby.use_bus(EventBus)
		_baby.set_world(_city)
		_player.add_child(_baby)
		_baby.set_physics_process(false)
		_player.global_position = _city.map().doorstep_world_position()
		var follow := CurlyPuffinSight.Rig.FollowCamera.new(camera, CurlyPuffinSight.Rig.AS_IN_PLAY,
				CurlyPuffinSight.Rig._smoothing_speed())
		CurlyPuffinSight.Rig._along(_player, _path, tick, follow, Tuning.WALK_SPEED)
		_report()
		_player.free()
		_city.free()

	func tick() -> void:
		var looked_from := Stroller.view_centre_of(_player)
		if _mode != CurlyPuffinSight.Mode.VIEW_UNTOLD:
			var travel := 0.0 if _last_centre == Vector2.INF else looked_from.distance_to(_last_centre)
			_last_centre = looked_from
			var per_tick := travel / (CurlyPuffinSight.STEP * float(Engine.physics_ticks_per_second))
			_focus.move_to(looked_from, VisibleView.margin_after(per_tick, per_tick - _last_travel))
			_last_travel = per_tick
		var owed_before := _events.owed_ahead()
		var before := {}
		for instance in _events.instances():
			before[instance.get_instance_id()] = true
		# As the game's tick does first (`EventManager._tick_the_events()`): the finished are retired and
		# what repeats comes back, so no finished thing's ledger stays in the total a rim's net is shared over.
		_events.step_the_repeats(CurlyPuffinSight.STEP)
		_events.step_what_is_ahead(CurlyPuffinSight.STEP)
		var sent_now := _events.owed_ahead() < owed_before
		_events.step_the_encounters(CurlyPuffinSight.STEP)
		if _mode == CurlyPuffinSight.Mode.CROWD:
			_crowd.step(CurlyPuffinSight.STEP)
		_baby._physics_process(CurlyPuffinSight.STEP)
		_clock += CurlyPuffinSight.STEP
		_peak_bar = maxf(_peak_bar, _baby.excitement_level())
		var her := _player.global_position
		var heading := _player.velocity.normalized()
		var view := VisibleView.around(Stroller.view_centre_of(_player), null)
		_advance_progress(her)
		var way := _her_way(her)
		var map := _city.map()
		for ev in _events.instances():
			if ev.is_gone():
				continue
			var id := ev.get_instance_id()
			var rec: CurlyPuffinSight.Seen = _seen.get(id)
			var box := ev.drawn_box()
			var rect := Rect2(ev.global_position + box.position, box.size)
			if rec == null:
				rec = CurlyPuffinSight.Seen.new()
				rec.row = ev.row_id()
				rec.created = _clock
				rec.created_gap = ev.global_position.distance_to(her)
				rec.created_in_view = box.has_area() and view.sees_any(rect)
				rec.created_place = _place_of(her)
				rec.created_box_px = _box_px(her)
				rec.sent = sent_now and not before.has(id)
				rec.has_box = box.has_area()
				_seen[id] = rec
				_order.append(rec)
			rec.last_t = _clock
			var to_it := ev.body_position() - her
			var gap := to_it.length()
			var cosine := to_it.normalized().dot(heading) if gap > 1.0 else 1.0
			if gap < rec.nearest:
				rec.nearest = gap
				rec.nearest_t = _clock
				rec.multiplier_nearest = _multiplier(ev)
			if rec.sight_t < 0.0 and box.has_area():
				var ahead := cosine >= CurlyPuffinSight.AHEAD_COSINE
				if ahead and view.sees_any(rect):
					if rec.part_t < 0.0:
						rec.part_t = _clock
					if view.sees_all(rect):
						rec.whole_t = _clock
						rec.whole_place = _place_of(her)
						rec.whole_box_px = _box_px(her)
						rec.stall_text = _stall_against(rec, her, heading)
						_sight(rec, ev, "whole", her, heading, way, gap)
					elif _clock - rec.part_t >= CurlyPuffinSight.FALLBACK_SECONDS:
						_sight(rec, ev, "fallback", her, heading, way, gap)
				elif not view.sees_any(rect):
					rec.part_t = -1.0
			elif box.has_area() and rec.whole_t < 0.0 and cosine >= CurlyPuffinSight.AHEAD_COSINE \
					and view.sees_all(rect):
				rec.whole_t = _clock
				rec.whole_place = _place_of(her)
				rec.whole_box_px = _box_px(her)
				rec.stall_text = _stall_against(rec, her, heading)
			if rec.sight_t >= 0.0 and rec.tracking and map != null:
				var lanes := CurlyPuffinSight.lanes_at(map, way, ev.global_position, heading)
				var rate := CurlyPuffinSight.rate_at(ev, lanes.far_lane)
				if rec.decided_t < 0.0 and lanes.along <= CurlyPuffinSight.LOOK_PX:
					rec.decided_t = _clock
					rec.decided_gap = gap
				if rate > rec.rate_far_max:
					rec.rate_far_max = rate
					rec.rate_far_max_t = _clock
				if cosine < 0.0:
					rec.tracking = false
		_glows(view, her, heading)

	## Where the market stall stands against her as the dog walker `rec` comes wholly into view: how far from her
	## and whether behind her (the stall's side of her along her heading), `no stall` where the day placed none.
	func _stall_against(rec: CurlyPuffinSight.Seen, her: Vector2, heading: Vector2) -> String:
		if rec.row != "dog_walker":
			return ""
		for ev in _events.instances():
			if ev.row_id() == TutorialLessons.NOISE_PASSED_WIDE and not ev.is_gone():
				var to_it := ev.body_position() - her
				return "%.0f px %s" % [to_it.length(), "ahead" if to_it.dot(heading) > 0.0 else "behind"]
		return "no stall"

	## The junction box before lesson (3)'s street, where the crosswalk of that street is.
	func _box_before_lesson_street() -> Rect2i:
		for street in _route.lesson_streets():
			var middle := street.tile_rect().get_center()
			if _route.is_on_lesson(TutorialLessons.Lesson.NOISE_WITH_LESS_ROOM, middle):
				var junction := _route.arrives_at(street)
				return Rect2i(Lattices.game().box_origin(junction),
						Vector2i(Lattices.up().width(), Lattices.across().width()))
		return Rect2i()

	## Where `her` stands on her way to lesson (3)'s dog walker: on its street, in the junction box before
	## it, on the street before that box, or elsewhere.
	func _place_of(her: Vector2) -> String:
		var tile := _city.map().world_to_tile(her)
		if _route.is_on_lesson(TutorialLessons.Lesson.NOISE_WITH_LESS_ROOM, tile):
			return "on his street"
		if _lesson_box.has_point(tile):
			return "in the box"
		if _route.is_coming_to_lesson(TutorialLessons.Lesson.NOISE_WITH_LESS_ROOM, tile):
			return "street before"
		return "elsewhere"

	## How far she is from the junction box before lesson (3)'s street, in px: 0 inside it.
	func _box_px(her: Vector2) -> float:
		if not _lesson_box.has_area():
			return -1.0
		var rect := _city.map().tile_rect_to_world(_lesson_box)
		var clamped := Vector2(clampf(her.x, rect.position.x, rect.end.x),
				clampf(her.y, rect.position.y, rect.end.y))
		return her.distance_to(clamped)

	func _multiplier(ev: EventInstance) -> float:
		return ev.current_intensity() / ev.peak() if ev.peak() > 0.0 else 0.0

	func _advance_progress(her: Vector2) -> void:
		var best := INF
		var pick := _progress
		for i in range(_progress, mini(_progress + 4, _path.size() - 1)):
			var closest := Geometry2D.get_closest_point_to_segment(her, _path[i], _path[i + 1])
			var d := her.distance_to(closest)
			if d < best:
				best = d
				pick = i
		_progress = pick

	## The route's line ahead of her, twenty tiles of it (the plan's ten are judged by `along`).
	func _her_way(her: Vector2) -> PackedVector2Array:
		var way := PackedVector2Array([her])
		var left := CurlyPuffinSight.LONG_WAY_PX
		var last := her
		for i in range(_progress + 1, _path.size()):
			var piece := last.distance_to(_path[i])
			if piece >= left:
				way.append(last + (_path[i] - last).normalized() * left)
				return way
			way.append(_path[i])
			left -= piece
			last = _path[i]
		return way

	func _sight(rec: CurlyPuffinSight.Seen, ev: EventInstance, kind: String, her: Vector2, heading: Vector2, way: PackedVector2Array, gap: float) -> void:
		var map := _city.map()
		rec.sight_t = _clock
		rec.kind = kind
		rec.at_start = _clock <= CurlyPuffinSight.STEP * 1.5
		rec.gap = gap
		rec.gap_through = ev.global_position.distance_to(her)
		rec.ground = GameEnums.TileType.keys()[CurlyPuffinSight._type_at(map, ev.global_position)]
		rec.solid = ev.is_solid()
		rec.peak = ev.peak()
		rec.beats = ev.pulses_every() > 0.0
		rec.multiplier = _multiplier(ev)
		var tile := map.world_to_tile(her)
		for dx in range(-CurlyPuffinSight.CROSSWALK_TILES - 2, CurlyPuffinSight.CROSSWALK_TILES + 3):
			for dy in range(-CurlyPuffinSight.CROSSWALK_TILES - 2, CurlyPuffinSight.CROSSWALK_TILES + 3):
				var near := tile + Vector2i(dx, dy)
				if map.is_crossing(near):
					var px := her.distance_to(map.tile_to_world(near))
					if px < rec.crossing_px:
						rec.crossing_px = px
					rec.crossing_tiles = mini(rec.crossing_tiles, maxi(absi(dx), absi(dy)))
		var lanes := CurlyPuffinSight.lanes_at(map, way, ev.global_position, heading)
		rec.lateral = lanes.lateral
		rec.rate_far = CurlyPuffinSight.rate_at(ev, lanes.far_lane)
		rec.rate_near = CurlyPuffinSight.rate_at(ev, lanes.near_lane)
		rec.rate_far_side = CurlyPuffinSight.rate_at(ev, lanes.far_side_far)
		rec.rate_far_side_near = CurlyPuffinSight.rate_at(ev, lanes.far_side_near)
		rec.rate_far_max = rec.rate_far
		rec.rate_far_max_t = _clock
		rec.along = lanes.along
		rec.sight_place = _place_of(her)
		rec.sight_box_px = _box_px(her)
		if lanes.along <= CurlyPuffinSight.LOOK_PX:
			rec.decided_t = _clock
			rec.decided_gap = gap
		rec.room = CurlyPuffinSight.room_of(ev, lanes)
		var on_sidewalk := CurlyPuffinSight._type_at(map, ev.global_position) == GameEnums.TileType.SIDEWALK
		rec.on_her_sidewalk = lanes.lateral <= 48.0 and on_sidewalk
		var straight := PackedVector2Array([her, her + heading * CurlyPuffinSight.LONG_WAY_PX])
		var straight_lanes := CurlyPuffinSight.lanes_at(map, straight, ev.global_position, heading)
		rec.straight_on_rate = CurlyPuffinSight.rate_at(ev, straight_lanes.far_lane)
		rec.straight_lateral = straight_lanes.lateral
		rec.straight_along = straight_lanes.along
		rec.straight_room = CurlyPuffinSight.room_of(ev, straight_lanes)
		rec.straight_edges = Vector2(straight_lanes.edge_plus, straight_lanes.edge_minus)
		rec.straight_side = (ev.global_position - straight_lanes.on_way).dot(straight_lanes.across)
		rec.straight_on_sidewalk = on_sidewalk and straight_lanes.lateral <= 24.0
		rec.case_id = _case_of(rec)


	## The plan's section 3.3 read off the numbers above. A reading, to be compared with the numbers.
	func _case_of(rec: CurlyPuffinSight.Seen) -> String:
		var loud := rec.peak > 0.0
		var reaches := rec.rate_far > Tuning.EXCITEMENT_DECAY_WALKING
		var crosswalk := rec.crossing_tiles <= CurlyPuffinSight.CROSSWALK_TILES
		if loud and reaches:
			if rec.rate_far_side <= 0.0 and crosswalk:
				return "cross"
			return "between" if rec.beats else "keep away"
		if rec.solid and rec.straight_on_sidewalk and rec.straight_along <= CurlyPuffinSight.LOOK_PX \
				and rec.straight_room < CurlyPuffinSight.ROOM:
			return "shuts her sidewalk"
		if rec.on_her_sidewalk:
			return "fine, room" if loud else "fine, quiet"
		if loud:
			if rec.straight_on_rate > Tuning.EXCITEMENT_DECAY_WALKING:
				return "not that way"
			if rec.lateral <= 160.0:
				return "fine, far"
		return "none"

	func _glows(view: VisibleView, her: Vector2, heading: Vector2) -> void:
		var found: Array = []
		_events.excitement_sources().every_source(found)
		if _mode == CurlyPuffinSight.Mode.CROWD:
			_crowd.sources().every_source(found)
		var picked := ExcitementHalo._select_sources(found, her)
		_rims_at_once = maxi(_rims_at_once, picked.size())
		var total_landed := 0.0
		for item: ExcitementSource in found:
			total_landed += item.landed()
		var decay := _baby.decay_in_window()
		var crowd_lit := false
		for item: ExcitementSource in picked:
			var body := item.body()
			if not (body is EventInstance):
				crowd_lit = true
				continue
			var ev: EventInstance = body
			var rec: CurlyPuffinSight.Seen = _seen.get(ev.get_instance_id())
			if rec == null:
				continue
			var net := ExcitementSource.net_landed(item.landed(), total_landed, decay)
			var strength := ExcitementHalo._magnitude_for(net) / EntityHalo.MAX_ALPHA
			rec.lit += CurlyPuffinSight.STEP
			rec.top_net = maxf(rec.top_net, net)
			rec.top_rate = maxf(rec.top_rate, item.contribution_at(her))
			if strength >= CurlyPuffinSight.HALF_STRENGTH:
				rec.half += CurlyPuffinSight.STEP
				if rec.half_t < 0.0:
					rec.half_t = _clock
					var to_it := ev.body_position() - her
					rec.half_gap = to_it.length()
					rec.half_ahead = to_it.normalized().dot(heading) >= CurlyPuffinSight.AHEAD_COSINE
					var box := ev.drawn_box()
					rec.half_whole = box.has_area() and view.sees_all(Rect2(ev.global_position + box.position, box.size))
		if crowd_lit:
			_crowd_lit += CurlyPuffinSight.STEP

	func _report() -> void:
		var in_park := _route.has_in_its_park(_city.map().world_to_tile(_player.global_position))
		var head := "day %d seed %d [%s]" % [_day, _seed, _tag]
		print("WALK %s END t=%.1f in the park %s; peak bar %.1f; most rims at once %d; seconds a crowd body had a rim %.1f; crowd on %s" % [
				head, _clock, in_park, _peak_bar, _rims_at_once, _crowd_lit, _mode == CurlyPuffinSight.Mode.CROWD])
		for rec in _order:
			if rec.row == "dog_walker":
				print("DOGWALKER %s created t=%.1f %.0f px from her (she: %s, %.0f px from the box), in view %s, sent by the director %s; first in sight t=%s (%s; she: %s, %.0f px from the box), wholly in view t=%s (she: %s, %.0f px from the box), nearest %.0f px at t=%.1f, lead to nearest %.1f s; stall at first whole sight: %s" % [
						head, rec.created, rec.created_gap, rec.created_place, rec.created_box_px, rec.created_in_view, rec.sent,
						"never" if rec.sight_t < 0.0 else "%.1f" % rec.sight_t, rec.kind, rec.sight_place, rec.sight_box_px,
						"never" if rec.whole_t < 0.0 else "%.1f" % rec.whole_t, rec.whole_place, rec.whole_box_px,
						rec.nearest, rec.nearest_t, rec.nearest_t - (rec.whole_t if rec.whole_t >= 0.0 else rec.sight_t),
						rec.stall_text])
			if rec.sight_t >= 0.0:
				print("SEEN %s | t=%4.1f %s%s (partly from t=%.1f, wholly from t=%s) | %s | peak %.0f x%.2f beats %s solid %s | %3.0f px ahead (%3.0f to its feet), %3.0f px off her way %3.0f px along it (decidable from t=%s at %.0f px), on %s | nearest crosswalk %3.0f px (%d tiles) | rate at the far lane %4.1f, near lane %4.1f, far sidewalk far lane %4.1f near lane %4.1f; far lane most %4.1f at t=%.1f | room %3.0f px, on her sidewalk %s; straight on: rate %4.1f, %3.0f px off, %3.0f along, room %3.0f (sidewalk edges %.0f and %.0f px across it, body at %.0f) | case: %s | nearest %3.0f px at t=%.1f (x%.2f)" % [
						head, rec.sight_t, rec.kind, " at her first step" if rec.at_start else "", rec.part_t,
						"never" if rec.whole_t < 0.0 else "%.1f" % rec.whole_t, rec.row, rec.peak,
						rec.multiplier, rec.beats, rec.solid, rec.gap, rec.gap_through, rec.lateral, rec.along,
						"never" if rec.decided_t < 0.0 else "%.1f" % rec.decided_t, rec.decided_gap, rec.ground,
						rec.crossing_px, rec.crossing_tiles, rec.rate_far, rec.rate_near, rec.rate_far_side,
						rec.rate_far_side_near, rec.rate_far_max, rec.rate_far_max_t, rec.room,
						rec.on_her_sidewalk, rec.straight_on_rate, rec.straight_lateral, rec.straight_along,
						rec.straight_room, rec.straight_edges.x, rec.straight_edges.y, rec.straight_side, rec.case_id, rec.nearest, rec.nearest_t,
						rec.multiplier_nearest])
			elif rec.has_box and rec.part_t >= 0.0:
				print("SEEN %s | %s was partly in view and never counted" % [head, rec.row])
			if rec.lit > 0.0:
				print("GLOW %s | %s | rim %.1f s, at half strength or more %.1f s%s | top rate %.1f/s, top net %.1f" % [
						head, rec.row, rec.lit, rec.half,
						"" if rec.half_t < 0.0 else " from t=%.1f (%.0f px, ahead %s, wholly in view %s)" % [
								rec.half_t, rec.half_gap, rec.half_ahead, rec.half_whole],
						rec.top_rate, rec.top_net])
