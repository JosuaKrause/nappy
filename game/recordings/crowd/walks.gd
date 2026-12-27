extends RefCounted
## How the old game's walkers walk: a day of a city begun as the game begins it, its crowd made, and stepped by the
## crowd's own step with the picture and the crowd's box going a written way. `crates/crowd/src/walkers/body/tests/`
## makes the same walkers and holds each to these at every step.
##
## **Given and not asked**: what other parts work out and the walkers only read. Of the cars, whether each walker who
## looked for a gap found one, and who was told to stand before a car; the ground a day shuts, the bodies on it and the
## figures that walk among them.
##
## **Asked**: of each walker after each step his place, his lane, his pace, how he moves on the picture, the state of his
## draws, which one draw more or less makes another, and where the picture has him how far his stride has come, which
## way he is drawn in and whether he walks. Of each look for a gap all he handed in: the line he goes over at, his place, his pace and
## how long he has waited.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const CityFile := preload("../facts/city_file.gd")
const Answers := preload("../base/asking.gd").Answers
const Figures := preload("figures.gd")
const STEP := 1.0 / 30.0

## Of a body stood on the streets before walkers and taken away again: on which steps, for how many.
const BODY_AT: Array[int] = [150, 380]
const BODY_STANDS_FOR := 60

## What a walker is told after a step.
const MAKES_WAY := 0
const IS_TOUCHED := 1
const IS_SEATED := 2
const LEAVES := 3
const IS_PLACED_ANEW := 4
const IS_GIVEN_UP := 5


## One run. `has_all` keeps every walker's numbers of every step; without it a step has one number made of them all.
class Run:
	extends RefCounted
	var name := ""
	var city_seed := 0
	var day := 1
	## How many walkers, 0 for as many as the day has, with its cars.
	var walkers := 0
	var steps := 0
	var has_figures := false
	## She walks where the picture goes, and walkers are set down anew, seated and given up.
	var has_her := false
	var has_all := true
	## The city is cut to a piece of two streets that cross, as a task's scene is.
	var has_stretch := false

	func _init(called: String, seed_value: int, on: int, count: int, length: int, figures: bool, all: bool) -> void:
		name = called
		city_seed = seed_value
		day = on
		walkers = count
		steps = length
		has_figures = figures
		has_her = called.begins_with("her")
		has_stretch = called.begins_with("cut")
		has_all = all


func record(root: Node, folder: String, is_large: bool) -> void:
	var runs: Array[Run] = []
	if is_large:
		runs.append(Run.new("one-4242-1", 4242, 1, 1, 1800, false, true))
		runs.append(Run.new("ten-4242-1", 4242, 1, 10, 1800, false, true))
		runs.append(Run.new("many-4242-1", 4242, 1, 800, 600, false, true))
		for seed_value: int in [4242, 4245, 4247]:
			for day: int in [1, 5, 9]:
				runs.append(Run.new("day-%d-%d" % [seed_value, day], seed_value, day, 0, 1800, false, true))
				runs.append(Run.new("figures-%d-%d" % [seed_value, day], seed_value, day, 0, 900, true, true))
				runs.append(Run.new("her-%d-%d" % [seed_value, day], seed_value, day, 0, 900, false, true))
	else:
		runs.append(Run.new("one-4242-1", 4242, 1, 1, 600, false, true))
		runs.append(Run.new("ten-4247-5", 4247, 5, 10, 450, false, true))
		runs.append(Run.new("day-4242-1", 4242, 1, 0, 450, false, false))
		runs.append(Run.new("figures-4247-9", 4247, 9, 0, 450, true, false))
		runs.append(Run.new("her-4245-9", 4245, 9, 0, 450, false, false))
		runs.append(Run.new("cut-4242-1", 4242, 1, 40, 900, false, false))
	var only := OS.get_environment("ONLY")
	for run in runs:
		if only == "" or run.name.begins_with(only):
			_walk(root, run, folder)


## The view goes with the walk; as the opening shot's and the game's camera hand it.
class MovingView:
	extends CrowdView
	const SHOWN := Vector2(640.0, 360.0)
	var _at := Vector2.ZERO

	func look_at(at: Vector2) -> void:
		_at = at

	func drawn_box() -> Rect2:
		return Rect2(_at - SHOWN * 0.5, SHOWN).grow(DrawnView.MARGIN)

	func camera_square() -> Rect2:
		return Rect2(_at - Vector2(SHOWN.x, SHOWN.x) * 0.5, Vector2(SHOWN.x, SHOWN.x))

	func sees(agent: CrowdAgent) -> bool:
		return drawn_box().intersects(Rect2(agent.position + CrowdAgent.DRAWN_REACH.position,
				CrowdAgent.DRAWN_REACH.size))


## The gaps as the cars leave them, each question written down with its answer.
class HeardGaps:
	extends GapInTheTraffic
	var asked: Array = []

	func is_there(way: WalkOver) -> bool:
		var found := super.is_there(way)
		asked.append([way._mover, found, way.junction(), way.road(), way.line(), way.where_he_is(), way.pace(),
				way.has_waited(), way.goes_along()])
		return found


func _walk(root: Node, run: Run, folder: String) -> void:
	var o := Answers.new()
	var map := CityFile.new().made(run.city_seed)
	var city: City = RunCity.new_city(CITY_SCENE)
	root.add_child(city)
	var view := MovingView.new()
	var builder := RunCity.new_builder(map.lattice())
	builder.use_the_crowds_screen(view, CrowdTiming.new())
	RunCity.build(city, RunCity.started_run(run.city_seed), map, builder)
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), run.day)
	var closures := RandomNumberGenerator.new()
	closures.seed = hash("crowd-closures:%d:%d" % [run.city_seed, run.day])
	city.start_day(state, run.day, closures)
	if run.has_figures:
		# Its seals and bodies too: what the day puts on the ground before she walks.
		var events := RandomNumberGenerator.new()
		events.seed = hash("crowd-events:%d:%d" % [run.city_seed, run.day])
		var consumed: Array[String] = []
		RunCity.events(city).start_day(DaySpec.for_day(run.day), events, consumed)
	var crowd := RunCity.crowd(city)
	var gaps := HeardGaps.new(crowd._cars, crowd._signals, crowd._share)
	crowd._gap = gaps
	var at := map.doorstep_world_position()
	if run.has_stretch:
		at = Vector2(map.lattice().streets(true).middle_px(4), map.lattice().streets(false).middle_px(4))
	view.look_at(at)
	var focus := FakeCrowdFocus.new(at)
	crowd.use_focus(null)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("crowd:%d:%d" % [run.city_seed, run.day])
	var draws := RandomNumberGenerator.new()
	draws.seed = rng.seed
	var stretch: Array[Vector2i] = []
	if run.has_stretch:
		stretch = _cut_to_a_stretch(map)
	var act := Tuning.act_for_day(run.day)
	var many := run.walkers if run.walkers > 0 else Tuning.crowd_pedestrians(act)
	crowd.start_day(run.day, rng, at, true, false, false, float(many) / float(Tuning.crowd_pedestrians(act)),
			1.0 if run.walkers == 0 else 0.0)
	crowd.set_gates(city.streets().region_plan().gate_states())
	crowd.use_focus(focus)
	if run.has_stretch:
		crowd.use_stretch()

	o.whole(run.city_seed)
	o.whole(run.day)
	o.whole(many)
	o.whole(run.steps)
	o.yes(run.has_all)
	if run.has_stretch:
		_cells(o, stretch)
	_ground(o, map, city.streets(), city._roads_dug_up(city.streets().closures()))
	o.whole(crowd.door_holds().size())
	for hut in crowd.door_holds():
		o.place(hut.stands_at())
	o.place(at)
	for i in many:
		o.whole(draws.randi())
	crowd._sort_by_kind()
	var walkers := crowd._walkers.duplicate()
	assert(walkers.size() == many)
	var numbers := {}
	for i in many:
		numbers[walkers[i]] = i
	_places(o, walkers, null, run.has_all)
	var figures := Figures.new(map, view) if run.has_figures else null
	var body: Array[Vector2i] = []
	for step in range(1, run.steps + 1):
		var stood_at := at
		at = _her_next_place(at, map, step, run.steps)
		view.look_at(at)
		focus.move_to(at)
		o.place(at)
		var stands := run.has_figures and BODY_AT.has(step)
		if stands:
			body = _tiles_ahead_of_the_unseen(walkers, map, view)
			map.obstruct_tiles(77, body)
		_cells(o, body if stands else [] as Array[Vector2i])
		var goes := run.has_figures and BODY_AT.has(step - BODY_STANDS_FOR)
		o.yes(goes)
		if goes:
			map.release_obstruction(77)
		if figures != null:
			figures.step(crowd, step)
		_figures(o, figures)
		gaps.asked.clear()
		# `Crowd.step()` in its two halves, so that what the cars told the walkers is read between them.
		crowd._advance_the_world(STEP)
		crowd._follow_the_focus()
		var told: Array = []
		for key: Vector3i in crowd._people._on_it:
			for way: WalkOver in crowd._people._on_it[key]:
				if way.stands_before_a_car():
					told.append([numbers[way._mover], way._is_blocked_for])
		crowd._step_the_agents(STEP)
		o.whole(told.size())
		for one: Array in told:
			o.whole(one[0])
			o.whole(one[1])
		_asked(o, gaps.asked, numbers, run.has_all)
		_told(o, walkers, at, (at - stood_at) / STEP, step if run.has_her else 0)
		_places(o, walkers, view, run.has_all)
	if figures != null:
		figures.leave()
	var file := FileAccess.open(folder.path_join(run.name + ".walk"), FileAccess.WRITE)
	file.store_buffer(o.bytes.data_array)
	file.close()
	print("%s: %d walkers, %d steps, %d bytes" % [run.name, many, run.steps, o.bytes.data_array.size()])
	city.free()


## The piece of the city a `cut` walk is in: the street across and the street up that cross at junction (4, 4), each from
## the middle of the second block to the middle of the sixth. The crowd's field comes to this piece, and its walkers
## come in at its ends.
func _cut_to_a_stretch(map: CityMap) -> Array[Vector2i]:
	var up := map.lattice().streets(true)
	var across := map.lattice().streets(false)
	var tiles: Array[Vector2i] = []
	for rect: Rect2i in [
			Rect2i(up.block_middle(2), across.start_of(4), up.block_middle(6) - up.block_middle(2), across.width()),
			Rect2i(up.start_of(4), across.block_middle(2), up.width(), across.block_middle(6) - across.block_middle(2))]:
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				var tile := Vector2i(x, y)
				if not tiles.has(tile):
					tiles.append(tile)
	map.begin_stretch()
	for tile in tiles:
		map.add_stretch_tile(tile, map.tile_at(tile))
	map.show_stretch()
	return tiles


## Where the picture is a step after `at`: across to the middle of the city in the first half, then up or down it.
func _her_next_place(at: Vector2, map: CityMap, step: int, steps: int) -> Vector2:
	var middle := map.world_size() * 0.5
	var pace := Tuning.WALK_SPEED * STEP
	if step <= steps / 2:
		return at + Vector2(pace if at.x < middle.x else -pace, 0.0)
	return at + Vector2(0.0, pace if at.y < middle.y else -pace)


## What the crowd tells its walkers once they have stepped, each written with who and what: they make way for her, whom she
## touches is pushed and steps aside; and on every tenth step one each is seated on a stretch, sent to an edge where nobody
## sees him, set down anew and given up.
func _told(o: Answers, walkers: Array, her: Vector2, going: Vector2, step: int) -> void:
	var told := Answers.new()
	var count := 0
	if step > 0:
		for i in walkers.size():
			var walker: CrowdAgent = walkers[i]
			var away := walker.position - her
			if away.length() > 2.0 * Tuning.CROWD_YIELD_DISTANCE:
				continue
			count += 1
			told.whole(i)
			told.whole(MAKES_WAY)
			told.place(her)
			told.place(going)
			walker.lane().strategy().make_way_for(her, going)
			if away.length() < 20.0:
				var side := away.normalized() if away != Vector2.ZERO else Vector2.RIGHT
				count += 1
				told.whole(i)
				told.whole(IS_TOUCHED)
				told.place(side)
				walker.position += side * 3.0
				walker.place_its_move()
				walker.step_aside(side, Tuning.BUMP_STEP_ASIDE, Tuning.BUMP_STEP_ASIDE_TIME)
	if step > 0 and step % 10 == 0:
		for kind: int in [IS_SEATED, LEAVES, IS_PLACED_ANEW, IS_GIVEN_UP]:
			var who := (step * 7 + kind * 31) % walkers.size()
			var walker: CrowdAgent = walkers[who]
			count += 1
			told.whole(who)
			told.whole(kind)
			if kind == IS_SEATED:
				# The street of somebody else, and a stretch of it round where he is.
				var other: CrowdAgent = walkers[(who + 1) % walkers.size()]
				var lane := other.lane()
				var along := Vector2(lane.position_along() - 200.0, lane.position_along() + 200.0)
				told.yes(lane.is_vertical())
				told.whole(lane.corridor_index())
				told.place(along)
				told.yes(step % 20 == 0)
				told.yes(walker.seat_on(lane.is_vertical(), lane.corridor_index(), along, step % 20 == 0))
			elif kind == LEAVES:
				walker.leave_if_unseen()
			elif kind == IS_PLACED_ANEW:
				told.yes(step % 20 == 0)
				walker.place_anew(1.0 if step % 20 == 0 else 0.0)
			else:
				walker.be_given_up()
	o.whole(count)
	o.bytes.put_data(told.bytes.data_array)


## What the day shut: the closed streets with their kinds, the roads dug up, the ground that is closed for it, the held
## streets, the soft seals, and the bodies that stand.
func _ground(o: Answers, map: CityMap, streets: DayStreets, dug_up: Array[RoadDugUp]) -> void:
	o.whole(map.tile_types().hex_encode().hash())
	o.whole(streets.closures().size())
	for closure in streets.closures():
		o.whole(closure.kind())
		if closure is not ParkClosure:
			_key(o, closure.street_key())
	o.whole(dug_up.size())
	for road in dug_up:
		_cells(o, road.tiles())
	_cells(o, map.closed_tile_set().keys())
	var held := map.held_streets()._reasons
	o.whole(held.size())
	for key: Vector3i in held:
		_key(o, key)
		o.whole(held[key])
	_cells(o, map.soft_sealed_tiles().keys())
	var layer := map._blocked
	o.whole(layer._owners.size())
	for owner: int in layer._owners:
		o.yes(layer._giving_way.has(owner))
		_cells(o, layer._owners[owner])
		var lanes: ShutLanes = layer._shut_by.get(owner)
		_cells(o, lanes.up() if lanes else [] as Array[Vector2i])
		_cells(o, lanes.across() if lanes else [] as Array[Vector2i])
		_cells(o, lanes.walkers() if lanes else [] as Array[Vector2i])


func _key(o: Answers, key: Vector3i) -> void:
	o.whole(key.x)
	o.whole(key.y)
	o.whole(key.z)


func _cells(o: Answers, cells: Array) -> void:
	o.whole(cells.size())
	for cell: Vector2i in cells:
		o.cell(cell)


## The figures of this step: which, where, how wide, whether one goes round it, and for a long one its half and its way.
func _figures(o: Answers, figures: Figures) -> void:
	var there: Array[MoveProposal] = []
	if figures != null:
		there = figures.there()
	o.whole(there.size())
	for move in there:
		o.whole(figures.number_of(move))
		o.place(move.stands_at())
		o.number(move.body_radius())
		o.yes(move.is_walked_round())
		var long := figures.half_of(move)
		o.place(long)
		if long != Vector2.ZERO:
			o.place(figures.drives())


func _asked(o: Answers, asked: Array, numbers: Dictionary, has_all: bool) -> void:
	o.whole(asked.size())
	var all := o if has_all else Answers.new()
	for one: Array in asked:
		o.bytes.put_16(numbers[one[0]])
		o.yes(one[1])
		all.cell(one[2])
		all.whole(one[3])
		all.number(one[4])
		all.place(one[5])
		all.number(one[6])
		all.number(one[7])
		all.place(one[8])
	if not has_all:
		o.whole(_in_one(all))


func _places(o: Answers, walkers: Array, view: MovingView, has_all: bool) -> void:
	var all := o if has_all else Answers.new()
	for walker: CrowdAgent in walkers:
		all.place(walker.position)
		all.whole(walker.lane_key())
		all.number(walker.speed())
		all.place(walker.velocity())
		all.whole(walker._rng.state)
		var is_seen := view != null and view.sees(walker)
		all.yes(is_seen)
		if is_seen:
			var look: WalkerLook = walker._look
			all.number(look._figure._step._covered)
			all.whole(look.view)
			all.yes(look._walking)
	if not has_all:
		o.whole(_in_one(all))


## All that was written, eight bytes at a time, made one number.
func _in_one(of: Answers) -> int:
	while of.bytes.data_array.size() % 8 != 0:
		of.bytes.put_8(0)
	var bytes := of.bytes.data_array
	var made := 1469598103934665603
	for word: int in bytes.to_int64_array():
		made = (made ^ word) * 1099511628211
		made ^= (made >> 29) & 0x7ffffffff
	return made


## A tile two ahead of each of the first twenty walkers nobody sees, along the way each is walking.
func _tiles_ahead_of_the_unseen(walkers: Array, map: CityMap, view: MovingView) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for agent: CrowdAgent in walkers:
		if view.sees(agent):
			continue
		var tile := map.world_to_tile(agent.position + agent.heading() * 2.0 * float(Tuning.TILE_SIZE))
		if map.in_bounds(tile) and map.is_street(tile) and not tiles.has(tile):
			tiles.append(tile)
			if tiles.size() == 20:
				break
	return tiles
