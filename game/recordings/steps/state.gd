extends RefCounted
## **What stands in the old game at the end of a step**, read as `README.md` beside this file says and changed nowhere. Each
## function answers one group as the quantities of its things, one after the other. A private variable is read by `get()`.

const MainScript := preload("res://src/main.gd")
const NO_CELL := -2147483648
## The generators kept between steps, in the order `draws` has them. Every name stands in every step.
const GENERATORS: Array[String] = ["walkers and cars", "lights", "events", "pelican", "park", "standing", "van crew",
		"task guard", "flashes", "happenings", "opening shot", "route bag", "resistance"]
## A generator's step, and how many are tried one by one before the distance is worked out.
const STEPS_BY := 6364136223846793005
const STEPS_PLUS := 2885390081777926815
const AT_ONCE := 24
## The events' phases by `ports::EventPhase`.
const PHASES: Dictionary[int, int] = {
	EventInstance.Phase.WAITING: 0, EventInstance.Phase.WARNING: 1, EventInstance.Phase.ACTIVE: 2,
	EventInstance.Phase.STOPPED: 3, EventInstance.Phase.PARKED: 4, EventInstance.Phase.SPENT: 5,
	EventInstance.Phase.LEAVING: 6, EventInstance.Phase.DONE: 7,
}

var _main: MainScript
## The words of the groups said last, for those that are kept whole.
var words: Dictionary[String, Array] = {}
## What a generator took until it was last asked: its seed, its state then and how many draws lay between.
var _taken: Dictionary[int, PackedInt64Array] = {}
var _seeder := RandomNumberGenerator.new()
## The things of the tree that keep a motion or a clock of their own, as they came into it.
var _movers: Array[Node] = []


func _init(main: MainScript) -> void:
	_main = main


## Takes note of a node just come into the tree, where it keeps generators.
func node_came(node: Node) -> void:
	if node is ParkFigure or node is CordonOfficer or node is BlastLight or node is Building:
		_movers.append(node)


func her() -> Stroller:
	return _main.get("_player") as Stroller


func day() -> DayController:
	return _main.get("_day") as DayController


func run() -> RunState:
	return _main.get("_run") as RunState


func manager() -> EventManager:
	return _main.call("_event_source") as EventManager


func crowd() -> Crowd:
	return _main.call("_crowd_now") as Crowd


func _stride(player: Stroller) -> float:
	var figure: ParentFigure = player.get("_figure") as ParentFigure
	return (figure.get("_step") as DrawnStep).at_the_tick()


## What `given` says, asked right after the camera's place is noted.
func say_given() -> Array:
	var player := her()
	var keys := player.input_she_moves_by()
	var facing := player.facing_direction()
	var camera := player.view_place_of_the_tick()
	return [keys.x, keys.y, int(Input.is_action_pressed("run")), player.global_position.x, player.global_position.y,
			facing.x, facing.y, player.velocity.x, player.velocity.y, player.run_excess_ratio(), _stride(player), camera.x,
			camera.y, player.view_margin_of_the_tick()]


func say_her() -> Array:
	var player := her()
	var facing := player.facing_direction()
	var hold := int(player.is_detained()) | int(player.is_led()) << 1 | int(not player.visible) << 2
	return [player.global_position.x, player.global_position.y, facing.x, facing.y, player.velocity.x, player.velocity.y,
			player.run_excess_ratio(), hold, player.alert_level(), _stride(player)]


func say_camera() -> Array:
	var place := her().view_place_of_the_tick()
	return [place.x, place.y, her().view_margin_of_the_tick()]


## The part of the world on the picture, a tile more on each side.
func what_the_picture_shows() -> Rect2:
	var player := her()
	var camera: Camera2D = player.get_node("Camera2D") as Camera2D
	var size := player.get_viewport_rect().size / camera.zoom
	return Rect2(player.view_place_of_the_tick() - size * 0.5, size).grow(Tuning.TILE_SIZE)


func say_baby() -> Array:
	var baby: Baby = _main.get("_baby") as Baby
	return [baby.excitement_level(), baby.sleepiness_level(), baby.last_frame_incoming(), baby.last_frame_decay(),
			baby.condition()]


func say_day() -> Array:
	return [day().phase(), day().seconds_left(), run().header().nerves(), run().resistance().progress(),
			manager().owed_ahead()]


## Those of the crowd that are of `kind`, in the order the crowd walks them.
func bodies(kind: CrowdAgent.Kind) -> Array[CrowdAgent]:
	var found: Array[CrowdAgent] = []
	if crowd() == null:
		return found
	for agent in crowd().agents():
		if agent.is_car() == (kind == CrowdAgent.Kind.CAR):
			found.append(agent)
	return found


func say_walkers() -> Array:
	var said := []
	var map: CityMap = crowd().get("_map") as CityMap if crowd() else null
	for agent in bodies(CrowdAgent.Kind.WALKER):
		var at := agent.global_position
		var velocity := agent.velocity()
		var strategy: WalkerStrategy = agent.lane().strategy() as WalkerStrategy
		var state: int = strategy.get("_door_state")
		var doing := int(agent.is_held_back()) | int(state != WalkerStrategy.DoorState.WALKING) << 1 \
				| int(state == WalkerStrategy.DoorState.INSPECTION) << 2 \
				| int(strategy.call("_stands_at_the_curb") as bool) << 3 \
				| int(Tile.is_road(map.tile_type_at_world(at))) << 4
		said.append_array([at.x, at.y, velocity.x, velocity.y, agent.speed(), agent.lane_key(), doing])
	return said


func say_cars() -> Array:
	var said := []
	for agent in bodies(CrowdAgent.Kind.CAR):
		var at := agent.global_position
		var heading := agent.heading()
		var turn: CarTurn = agent.get("_turn") as CarTurn
		var box := agent.box_held()
		var strategy: CarStrategy = agent.lane().strategy() as CarStrategy
		var waits: bool = strategy.get("_stopped_for_her")
		var doing := int(agent.is_held_back()) | int(agent.mood().is_startled()) << 1 \
				| int(strategy.waits_for_people()) << 2 | int(waits) << 3
		said.append_array([at.x, at.y, heading.x, heading.y, agent.speed(), agent.lane_key(),
				turn.distance_travelled() if turn else -1.0, box.x if box.x >= 0 else NO_CELL,
				box.y if box.x >= 0 else NO_CELL, doing])
	return said


func say_events() -> Array:
	var said := []
	var here := her().global_position
	var named: Array[String] = []
	for event in manager().instances():
		var facing := event.facing_now()
		var phase: int = event.get("_phase")
		var peak := event.peak()
		var flock := Vector2.ZERO
		var flies := Vector2.ZERO
		for offset in event.flock_offsets():
			flies = event.global_position + offset
			flock += flies
		said.append_array([event.row_id(), event.global_position.x, event.global_position.y, facing.x, facing.y,
				PHASES[phase], event.age(), event.path_travelled(),
				1.0 if peak <= 0.0 else clampf(event.current_intensity() / peak, 0.0, 1.0),
				event.source().contribution_at(here), flock.x, flock.y])
		named.append(event.row_id())
	words["events"] = named
	return said


func say_warnings() -> Array:
	var said := []
	var named: Array[String] = []
	for warning in manager().pending_warnings():
		var at := warning.points_at()
		said.append_array([warning.row().id(), at.x, at.y, warning.seconds_left()])
		named.append(warning.row().id())
	words["warnings"] = named
	return said


func say_draws() -> Array:
	var drawn: Dictionary[String, int] = {}
	for named in GENERATORS:
		drawn[named] = 0
	var by_name := generators()
	for named: String in by_name:
		for generator: RandomNumberGenerator in by_name[named] as Array:
			drawn[named] += _draws_of(generator)
	var said := []
	for named in GENERATORS:
		said.append_array([named, drawn[named]])
	words["draws"] = GENERATORS
	return said


## The generators that are alive, by the name they are counted under.
func generators() -> Dictionary[String, Array]:
	var found: Dictionary[String, Array] = {}
	var had := {}
	var add := func(named: String, holder: Object, variable: String) -> void:
		var generator: RandomNumberGenerator = null
		if holder != null:
			generator = holder.get(variable) as RandomNumberGenerator
		if generator != null:
			if not had.has(generator.get_instance_id()):
				had[generator.get_instance_id()] = true
				(found.get_or_add(named, []) as Array).append(generator)
	var stands := func(motion: Object) -> void:
		add.call("standing", motion, "_chance")
		add.call("standing", motion, "_eyes_chance")
	var town := crowd()
	if town:
		var all: Array[CrowdAgent] = town.agents().duplicate()
		var cars: Array[CrowdAgent] = town.get("_parked")
		all.append_array(cars)
		for agent in all:
			add.call("walkers and cars", agent, "_rng")
			var look: Object = agent.get("_look") as Object
			if look is WalkerLook:
				stands.call(look.get("_motion"))
		add.call("opening shot", town.get("_streets_coming_in") as Object, "_rng")
		add.call("opening shot", town.get("_shot_timetable") as Object, "_rng")
	var ahead: EventsAhead = manager().get("_ahead") as EventsAhead
	var director := ahead.director()
	add.call("events", director, "_rng")
	if director:
		add.call("route bag", director.get("_route") as Object, "_rng")
	var spawner: Object = manager().get("_spawner") as Object
	if spawner != null:
		add.call("pelican", spawner.get("_pelican_bag") as Object, "_rng")
	for event in manager().instances():
		for look: Object in looks_of(event):
			stands.call(look.get("_motion"))
			stands.call(look.get("_chasers_motion"))
			var motions: Variant = look.get("_motions")
			if motions is Dictionary:
				for motion: Object in (motions as Dictionary).values():
					stands.call(motion)
			add.call("van crew", look.get("_crew") as Object, "_chance")
	for node in _movers:
		if not is_instance_valid(node):
			continue
		if node is ParkFigure:
			for variable: String in ["_breath_chance", "_look_chance", "_pose_chance"]:
				add.call("park", node.get("_clock") as Object, variable)
		elif node is CordonOfficer:
			stands.call(node.get("_motion"))
		elif node is BlastLight:
			add.call("flashes", node.get("_rhythm") as Object, "_far")
		elif node is Building:
			var deal: Object = node.get("_deal") as Object
			if deal != null:
				for mover: Object in (deal.get("_movers") as Dictionary).values():
					add.call("lights", mover.get("_light") as Object, "_rng")
	var resistance: ResistanceDirector = _main.get("_resistance") as ResistanceDirector
	add.call("task guard", resistance, "_task_guard_moves")
	add.call("resistance", resistance, "_rng")
	if resistance:
		add.call("happenings", resistance.get("_happenings") as Object, "_rng")
	return found


## The looks of `event` that keep something of their own.
static func looks_of(event: EventInstance) -> Array[Object]:
	var found: Array[Object] = []
	var look: Object = event.get("_look") as Object
	if look != null:
		found.append(look)
	return found


## How many draws `generator` has taken since it was last given a seed. From where it stood when it was last asked it is a
## few steps of its row; from its seed on it is the distance, one bit after another.
func _draws_of(generator: RandomNumberGenerator) -> int:
	var its_seed := generator.seed
	var to := generator.state
	var before: PackedInt64Array = _taken.get(generator.get_instance_id(), PackedInt64Array())
	var drawn := -1
	if before.size() == 3 and before[0] == its_seed:
		var state := before[1]
		for more in AT_ONCE:
			if state == to:
				drawn = before[2] + more
				break
			state = state * STEPS_BY + STEPS_PLUS
	if drawn < 0:
		_seeder.seed = its_seed
		drawn = draws_between(_seeder.state, to)
	_taken[generator.get_instance_id()] = PackedInt64Array([its_seed, to, drawn])
	return drawn


static func draws_between(state: int, to: int) -> int:
	var by := STEPS_BY
	var plus := STEPS_PLUS
	var distance := 0
	for bit in 32:
		if ((state ^ to) >> bit) & 1 == 1:
			state = state * by + plus
			distance |= 1 << bit
		plus = (by + 1) * plus
		by = by * by
	return distance


## Every event the day has planned by now, a line each: its row, its role, where it stands, the way it faces, its way, and when
## it comes, comes again and rests, by the bits of the numbers. Then the ground of the city, `#` for a tile nobody can walk.
func say_plans() -> Array[String]:
	var said: Array[String] = []
	for plan in manager().plans():
		var places := PackedVector2Array([plan.placed_at(), plan.faces()])
		places.append_array(plan.walks())
		var times := PackedFloat64Array([plan.first_comes_in(), plan.comes_again_every(), plan.arrives_aged()])
		said.append("\t".join([plan.row_id(), str(plan.role()), plan.mast_id(), places.to_byte_array().hex_encode(),
				times.to_byte_array().hex_encode()]))
	var map: CityMap = _main.call("_world_map") as CityMap
	if map == null:
		return said
	var size := map.size_in_tiles()
	for y in size.y:
		var row := ""
		for x in size.x:
			row += "." if map.is_open(Vector2i(x, y)) else "#"
		said.append(row)
	return said
