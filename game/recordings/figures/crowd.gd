extends RefCounted
## Runs the old game's crowd on real cities for five seconds and writes down, for twenty walkers and ten cars, what their
## looks are made from and what they come to: each picture and where its foot stands, the shadow and the caret. Then every
## pose there is, one by one. `crates/figures/src/crowd_look/old_game.rs` reads it.
##
## The crowd is stepped by hand, one tick after the other. A canvas cannot be asked what it was handed, so the lines that
## lay the pictures are written out here over the look's own answers, as `her.gd` does.

const CITY_SCENE: PackedScene = preload("res://scenes/world/city.tscn")
const RecordingGroundShadow := preload("res://tests/recording_ground_shadow.gd")
const TICK := 1.0 / 30.0
const WALKERS := 20
const CARS := 10
const PREFIXES: Array[String] = [
	"illustrated/crowd-walkers/", "illustrated/crowd-car/", "illustrated/crowd-taxi/",
	"illustrated/long-shadows/walker_", "illustrated/long-shadows/car_",
]

var _names: Array[String] = []
var _out := StreamPeerBuffer.new()
var _library := AtlasLibrary.new()


func record(tree: SceneTree, folder: String, large: bool) -> void:
	_write_names(folder)
	var seeds: Array[int] = [4242]
	var days: Array[int] = [1]
	if large:
		seeds = [4242, 7, 31337]
		days = [1, 5, 9, 14]
	for seed_value in seeds:
		for day in days:
			_day(tree, seed_value, day, 1 if large else 29)
	_every_walker_pose()
	_every_car_pose()
	var file := FileAccess.open(folder.path_join("crowd.bin"), FileAccess.WRITE)
	file.store_buffer(_out.data_array)
	file.close()


func _write_names(folder: String) -> void:
	var table := AtlasTable.baked()
	for group: StringName in table.groups():
		_library.acquire(group)
	var regions: Dictionary = table.get("_regions")
	for key: StringName in regions.keys():
		var name := String(key)
		for prefix in PREFIXES:
			if name.begins_with(prefix):
				_names.append(name)
				break
	_names.sort()
	var lines: PackedStringArray = []
	for name in _names:
		var region := _library.region(StringName(name))
		var size := region.get_size()
		lines.append("%s %d %d %d %d %d %d" % [name, int(size.x), int(size.y), int(region.margin.position.x),
				int(region.margin.position.y), int(region.region.size.x), int(region.region.size.y)])
	var file := FileAccess.open(folder.path_join("crowd_names.txt"), FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()


## The roll the `number`th body is dressed by, of both signs and with bits above the sixteenth.
func _roll(number: int) -> int:
	return (hash("dress %d" % number) << 24) * (-1 if number % 3 == 0 else 1) + number


func _day(tree: SceneTree, seed_value: int, day: int, every: int) -> void:
	var run := RunCity.started_run(seed_value)
	var city := RunCity.new_city(CITY_SCENE)
	tree.root.add_child(city)
	RunCity.build(city, run, CityGenerator.generate(seed_value, Lattices.game()))
	var crowd := RunCity.crowd(city)
	crowd.use_focus(null)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("crowd:%d:%d" % [seed_value, day])
	crowd.start_day(day, rng)
	var chosen: Array[CrowdAgent] = []
	var walkers := 0
	var cars := 0
	for agent in crowd.agents():
		if agent.is_car() and cars < CARS:
			chosen.append(agent)
			cars += 1
		elif not agent.is_car() and walkers < WALKERS:
			chosen.append(agent)
			walkers += 1
	# A day with fewer on its streets than are asked for gives what it has, and says so.
	print("seed %d day %d: %d walkers, %d cars" % [seed_value, day, walkers, cars])
	assert(walkers > 0 and cars > 0)
	var before: Array[Vector2] = []
	for agent in chosen:
		before.append(agent.position)
	for tick in 150:
		crowd.step(TICK)
		for i in chosen.size():
			if (tick + i) % every == 0:
				_agent(chosen[i], i, tick, before[i])
			before[i] = chosen[i].position
	city.free()


## One body after this tick, looked at between two ticks every other time.
func _agent(agent: CrowdAgent, number: int, tick: int, before: Vector2) -> void:
	var between := 0.35 if (tick + number) % 2 == 1 else 1.0
	var at := before.lerp(agent.position, between)
	var roll := _roll(number)
	if agent.is_car():
		var car := agent._look as CarLook
		car.dress(roll)
		car.picture(agent.velocity())
		# The caret and the burst are put on by hand: nobody is in the rig to be run over, and a horn needs somebody.
		var strength := 0
		if number % 2 == 0:
			strength = (tick + number) % 3
		var mood := agent.mood()
		var was_left := mood._jolt
		var was_lasts := mood._jolt_for
		var burst := int(tick / 7.0 + number) % 3 == 0
		mood._jolt = 0.05 * float(tick % 5 + 1) if burst else 0.0
		mood._jolt_for = 0.4 if burst else 1.0
		_car(at, before, agent.position, car.view, agent.heading(), agent.velocity(), agent.visible, roll,
				car.paint(agent._rolled), car._travelled, strength, mood._jolt, mood._jolt_for,
				mood.jolt_swell_after(between / 30.0), between)
		mood._jolt = was_left
		mood._jolt_for = was_lasts
		return
	var walker := agent._look as WalkerLook
	var figure := walker._figure
	figure.take_walk(roll)
	walker.picture(agent.velocity())
	figure._step._shown = figure._step.at_the_tick()
	if walker._walking:
		figure.show_between_ticks(between)
	var motion := walker._motion
	_walker(at, before, agent.position, walker.view, agent.visible, not walker._walking, motion.weight(),
			motion.breathes_out(), motion.look(), roll, agent.clothing_colour(), figure, walker._frame(), between)


func _head(kind: int, way: int, visible: bool, standing: bool, roll: int, coat: Color, before: Vector2,
		place: Vector2, between: float) -> void:
	_out.put_u8(kind)
	_out.put_u8(way)
	_out.put_u8(_bits(visible) | _bits(standing) << 1)
	_out.put_64(roll)
	_color(coat)
	_place(before)
	_place(place)
	_out.put_double(between)


func _walker(at: Vector2, before: Vector2, place: Vector2, view: int, visible: bool, standing: bool,
		weight: int, breathes_out: bool, looks: int, roll: int, coat: Color, figure: WalkerFigure, frame: int,
		between: float) -> void:
	_head(0, view, visible, standing, roll, coat, before, place, between)
	_out.put_u8(weight)
	_out.put_u8(_bits(breathes_out))
	_out.put_u8(looks)
	_out.put_double(figure._step.at_the_tick())
	_out.put_double(figure._step._last_tick)
	var pose := figure._pose(view, frame)
	var off := figure.off_their_ground(view, frame)
	# The shadow as the look casts it, at the walk as it is shown.
	var shadow: RecordingGroundShadow = RecordingGroundShadow.new(_library)
	figure.cast_on(shadow, view, frame)
	_picture(String(shadow.picture()), at + shadow._cast_at)
	shadow.free()
	var foot := at + (off + Vector2(0.0, WalkerFigure.BELOW_THE_GROUND_POINT))
	_picture(String(WalkerFigure._bodies[pose]), foot)
	_picture(String(WalkerFigure._trims[pose]), foot)


func _car(at: Vector2, before: Vector2, place: Vector2, view: int, heading: Vector2, velocity: Vector2,
		visible: bool, roll: int, coat: Color, travelled: float, strength: int, left: float, lasts: float,
		swell: float, between: float) -> void:
	_head(1, view, visible, false, roll, coat, before, place, between)
	_place(heading)
	_place(velocity)
	_out.put_double(travelled)
	_out.put_double(left)
	_out.put_double(lasts)
	_out.put_u8(strength)
	var view_name: String = CarLook.VIEW_BY_SECTOR[view]
	var bob := RollingWheels.lift(travelled, velocity.length() / CarLook.BOB_FULL_SPEED)
	var taxi := posmod(hash(roll >> 16), CarLook.TAXI_ONE_IN) == 0
	var bodies := CarLook.TAXI_BODY_BY_VIEW if taxi else CarLook.BODY_BY_VIEW
	var trims := CarLook.TAXI_TRIM_BY_VIEW if taxi else CarLook.TRIM_BY_VIEW
	var shadow: RecordingGroundShadow = RecordingGroundShadow.new(_library)
	shadow.cast_picture(StringName("illustrated/long-shadows/car_%s" % GroundShadow.WAYS[view]),
			Vector2(0.0, CarLook._ground_line(heading)) - CarLook.GROUND_LINE_ON_THE_SHADOW)
	_picture(String(shadow.picture()), at + shadow._cast_at)
	shadow.free()
	var anchor := CarLook.body_anchor(view_name, heading)
	var lifted := at + (anchor + Vector2(0.0, bob))
	var body: String = bodies[view_name]
	var trim: String = trims[view_name]
	var wheels: String = CarLook.WHEELS_BY_VIEW[view_name]
	_picture(body, lifted)
	_picture(trim, lifted)
	_picture(RollingWheels.picture(wheels, view, travelled), at + anchor)
	_out.put_u8(_bits(strength > 0))
	if strength > 0:
		var footprint := VehicleFootprint.of(VehicleFootprint.CROWD_CAR)
		var height := footprint.high_as_seen() + 0.5 * footprint.southern_reach(heading) + CarLook.CARET_OVER_THE_ROOF
		_place(at + Vector2(0.0, -(height + 10.0 * swell)))
		_out.put_double(CrowdAgent.MARK_WIDTH * (0.55 + 0.45 * swell))


## Every frame of both walks and every way of standing, in all eight ways.
func _every_walker_pose() -> void:
	var at := Vector2(512.0, 640.0)
	var rolls: Array[int] = []
	for walk in 2:
		var number := 0
		while posmod(hash(_roll(number)), WalkerFigure.WALKS.size()) != walk:
			number += 1
		rolls.append(_roll(number))
	for view in 8:
		for roll in rolls:
			var figure := WalkerFigure.new()
			figure.take_walk(roll)
			for step in 38:
				figure._step.restart()
				figure._step.take(float(step) * 0.93)
				figure._step.take(0.8 if step % 2 == 0 else -0.8)
				figure.show_between_ticks(0.25)
				_walker(at, at, at, view, true, false, 0, false, 0, roll, Color.WHITE, figure,
						figure.walking_frame(), 0.25)
			for weight in 3:
				for breath in 2:
					for looks in 3:
						figure._step.restart()
						var held: StandingMotion.Weight = weight
						var turned: StandingMotion.Look = looks
						_walker(at, at, at, view, true, true, weight, breath == 1, looks, roll, Color.WHITE,
								figure, WalkerFigure.standing_frame(held, breath == 1, turned), 1.0)


## Every way, as a car and as a taxi, its wheels at every step, heading along and across the way drawn.
func _every_car_pose() -> void:
	var at := Vector2(512.0, 640.0)
	var rolls: Array[int] = []
	var taxis := 0
	var others := 0
	var number := 0
	while taxis < 2 or others < 2:
		var taxi := posmod(hash(_roll(number) >> 16), CarLook.TAXI_ONE_IN) == 0
		if taxi and taxis < 2:
			rolls.append(_roll(number))
			taxis += 1
		elif not taxi and others < 2:
			rolls.append(_roll(number))
			others += 1
		number += 1
	for view in 8:
		for roll in rolls:
			for step in 9:
				var travelled := fposmod(float(step) * 5.9, RollingWheels.CYCLE)
				var heading := Vector2.from_angle(float(view) * TAU / 8.0 + float(step % 5 - 2) * 0.17)
				var velocity := heading * float(step % 4) * 23.0
				_car(at, at, at, view, heading, velocity, true, roll, Color.WHITE, travelled, step % 3, 0.0, 1.0,
						1.0, 1.0)


func _bits(value: bool) -> int:
	return 1 if value else 0


func _place(value: Vector2) -> void:
	_out.put_float(value.x)
	_out.put_float(value.y)


func _color(value: Color) -> void:
	_out.put_float(value.r)
	_out.put_float(value.g)
	_out.put_float(value.b)
	_out.put_float(value.a)


func _picture(name: String, foot: Vector2) -> void:
	var line := _names.find(name)
	assert(line >= 0, "a picture the sheets do not hold: %s" % name)
	_out.put_u16(line)
	_place(foot)
