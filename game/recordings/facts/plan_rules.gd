extends "res://game/recordings/facts/plans.gd"
## What the day's plan asks of the city's map, asked on generated cities over several of their days, and plans of rows
## changed as seals, walls and a later day change them.
##
## A line is a question: its kind, what it is asked with, `|`, and what was answered. The lines `city`, `day`, `hold`,
## `wishes`, `soft`, `close` and `region` carry what was done to the city before the lines after them. A `plan` line has
## the form of `plans.gd` with the row's change after its level and no `|`; the plans of a day are numbered from 0 in
## the order asked, and later lines name one by that number. Numbers are written by their bits, as in `plans.gd`.

const CityFile := preload("res://game/recordings/facts/city_file.gd")

const UNEVEN := {"block": "10x10", "streets-up": "80,128", "streets-across": "72,96"}
const DAYS: Array[int] = [1, 4, 9, 12, 14]
const PLANS_A_DAY := 24

var _rows: EventCatalogue
var _plans: Array[EventPlan] = []


## `folder` takes `rules.answers` and, with `write_cities`, a file for each city.
func ask_of_cities(folder: String, first_seed: int, seeds: int, write_cities: bool) -> void:
	_file = FileAccess.open(folder.path_join("rules.answers"), FileAccess.WRITE)
	var writer: CityFile = CityFile.new()
	for number in seeds:
		var seed_value := first_seed + number
		var uneven := number % 3 == 2
		var map := writer.made(seed_value, UNEVEN if uneven else {})
		if write_cities:
			var city := FileAccess.open(folder.path_join("city-%d.json" % seed_value), FileAccess.WRITE)
			city.store_string(writer.written(map, seed_value))
			city.close()
		_rows = EventCatalogue.new(EventCatalogue.shipped_charger_timing(), map.lattice())
		_rng.seed = 9100 + seed_value
		_say_line(["city", str(seed_value), "uneven" if uneven else "even"])
		for day in DAYS:
			_ask_of_a_day(map, day, seeds == 1)
	_file.close()


func _ask_of_a_day(map: CityMap, day: int, few: bool) -> void:
	var state := CityState.new()
	for each in range(1, day + 1):
		state.begin_day(map.plans_by_block(), each)
	map.clear_day_holds()
	map.clear_day_soft_seals()
	map.repaint(state)
	_say_line(["day", str(day)])
	_shut_some_calm(map, state)
	_say_line(["calmblocks", "|", _cells(map.calm_blocks_now())])
	var region := _change_the_day(map)
	_plans = []
	for index in (8 if few else PLANS_A_DAY):
		_ask_a_changed_plan(map, day)
	for index in (2 if few else 4):
		_ask_the_calm(map, day, region)
	_ask_the_targets(map, day, region)
	for index in (20 if few else 80):
		_ask_legal(map, region)
	for index in (6 if few else 30):
		_ask_the_street(map)
	for index in (8 if few else 40):
		_ask_the_corners(map)
	for index in (16 if few else 60):
		_ask_a_mast(map)
	for index in (3 if few else 10):
		_ask_the_bodies(map)
	for index in (2 if few else 3):
		_ask_the_events(map, day, region)


## Shuts the calm areas she slept in, in half of the days, and keeps one park fenced in some.
func _shut_some_calm(map: CityMap, state: CityState) -> void:
	var calm := map.calm_blocks_now()
	var spent: Array[Vector2i] = []
	for block in calm:
		if _rng.randi_range(0, 3) == 0:
			spent.append(block)
	var fenced := Vector2i(-1, -1)
	if _rng.randi_range(0, 2) == 0 and not calm.is_empty():
		fenced = calm[_rng.randi_range(0, calm.size() - 1)]
	var act := _rng.randi_range(1, 4)
	var fenced_in := act if _rng.randi_range(0, 3) > 0 else act - 1
	map.set_spent_calm(spent)
	map.set_fenced_park_state(fenced, fenced_in, act)
	map.repaint(state)
	_say_line(["wishes", _cells(spent), _cell(fenced), str(fenced_in), str(act)])


## Holds streets, seals soft tiles, closes streets and draws a region plan, saying each.
func _change_the_day(map: CityMap) -> RegionPlan:
	var segments := map.street_network().segments()
	for index in 8:
		var segment: StreetNetwork.Segment = segments[_rng.randi_range(0, segments.size() - 1)]
		var why: int = [1, 2, 4, 8, 16, 32][_rng.randi_range(0, 5)]
		map.hold_segment(segment.key(), why as HeldStreets.Why)
		_say_line(["hold", _key(segment), str(why)])
	var soft: Array[Vector2i] = []
	for index in 30:
		var tile := _any_tile(map)
		map.seal_soft_tile(tile)
		soft.append(tile)
	_say_line(["soft", _cells(soft)])
	var closures: Array[RoadClosure] = []
	var words := PackedStringArray()
	for index in _rng.randi_range(0, 5):
		var segment: StreetNetwork.Segment = segments[_rng.randi_range(0, segments.size() - 1)]
		closures.append(RoadClosure.new(RoadClosure.Kind.ROADWORKS, segment))
		words.append(_key(segment))
	map.close_streets(closures)
	_say_line(["close", "k" + ";".join(words)])
	var region := RegionPlan.new()
	var doors := PackedStringArray()
	var home := map.street_network().around_blocks(Rect2i(map.home_block_coordinate(), Vector2i.ONE))
	for index in _rng.randi_range(0, 7):
		var segment: StreetNetwork.Segment = segments[_rng.randi_range(0, segments.size() - 1)]
		if index == 0:
			segment = home[_rng.randi_range(0, home.size() - 1)]
		region.add_door(segment)
		doors.append(_key(segment))
	var alleys := PackedStringArray()
	var lots := map.alley_lots()
	for index in mini(lots.size(), _rng.randi_range(0, 6)):
		var rect: Rect2i = lots[_rng.randi_range(0, lots.size() - 1)]
		region.add_walled_alley(rect)
		alleys.append(_cell_rect(rect))
	_say_line(["region", "k" + ";".join(doors), "k" + ";".join(alleys)])
	return region


func _any_tile(map: CityMap) -> Vector2i:
	var size := map.size_in_tiles()
	return Vector2i(_rng.randi_range(0, size.x - 1), _rng.randi_range(0, size.y - 1))


## A tile with a reason to be refused, in four cases of five.
func _a_telling_tile(map: CityMap, region: RegionPlan) -> Vector2i:
	var size := map.size_in_tiles()
	match _rng.randi_range(0, 4):
		0:
			var closed := map.closed_tile_set().keys()
			if not closed.is_empty():
				return closed[_rng.randi_range(0, closed.size() - 1)]
		1:
			var walled := region.walled_alleys()
			if not walled.is_empty():
				var rect: Rect2i = walled[_rng.randi_range(0, walled.size() - 1)]
				return rect.position + Vector2i(_rng.randi_range(-1, rect.size.x), _rng.randi_range(-1, rect.size.y))
		2:
			var home := map.world_to_tile(map.doorstep_world_position())
			return home + Vector2i(_rng.randi_range(-10, 10), _rng.randi_range(-10, 10))
		3:
			return Vector2i(_rng.randi_range(-2, size.x + 1), _rng.randi_range(-2, size.y + 1))
	return _any_tile(map)


func _ask_legal(map: CityMap, region: RegionPlan) -> void:
	var tile := _a_telling_tile(map, region)
	var held := _rng.randi_range(0, 1) == 0
	var walled: Array[Rect2i] = []
	if _rng.randi_range(0, 3) > 0:
		walled = region.walled_alleys()
	_say_line(["legal", _cell(tile), _yes(held), _yes(not walled.is_empty()), "|",
			_yes(SpawnSiting.is_legal_ground(map, tile, walled, held))])


func _ask_the_street(map: CityMap) -> void:
	var segments := map.street_network().segments()
	var segment: StreetNetwork.Segment = segments[_rng.randi_range(0, segments.size() - 1)]
	var section := Location.new(segment, 1, segment.tile_rect(), Vector2.ZERO, 0, true)
	_say_line(["mainroad", _key(segment), "|", _yes(EventScheduler.is_on_the_main_road(map, section))])
	var rect := segment.tile_rect()
	var along := -1
	if _rng.randi_range(0, 1) == 0:
		along = (rect.position.x + _rng.randi_range(0, rect.size.x - 1) if segment.horizontal
				else rect.position.y + _rng.randi_range(0, rect.size.y - 1))
	var cells := map.route_cells()
	var open := {}
	var open_words: Array[Vector2i] = []
	for index in _rng.randi_range(0, 3):
		var tile := rect.position + Vector2i(_rng.randi_range(0, rect.size.x - 1),
				_rng.randi_range(0, rect.size.y - 1))
		var cell := cells.cell_of(tile)
		open[cell] = true
		open_words.append(cell)
	_say_line(["through", _key(segment), str(along), _cells(open_words), "|",
			_yes(SealPlanner.runs_through(segment, cells, open, along))])


func _ask_the_corners(map: CityMap) -> void:
	var all := _rows.all()
	var filling: Array[EventDef] = []
	for one in all:
		if one.body().fills_as() != &"":
			filling.append(one)
	var row: EventDef = filling[_rng.randi_range(0, filling.size() - 1)]
	if _rng.randi_range(0, 7) == 0:
		row = all[_rng.randi_range(0, all.size() - 1)]
	var variant := "0"
	if row.body().fills_as() != &"" and _rng.randi_range(0, 3) == 0:
		variant = "4:%d" % _rng.randi_range(40, 200)
	var held := _changed(row, variant)
	# A tile of a sidewalk, where anything that fills one stands.
	var tile := _any_tile(map)
	for tries in 200:
		var offsets := map.corridor_offsets(tile)
		if (offsets.x >= 0) != (offsets.y >= 0):
			break
		tile = _any_tile(map)
	var at := map.tile_to_world(tile) + Vector2(_rng.randf_range(-16.0, 16.0), _rng.randf_range(-16.0, 16.0))
	_say_line(["corners", row.id(), variant, _place(at), "|",
			_yes(RowGround.ends_at_its_corners(map, held.body(), at))])


func _ask_a_mast(map: CityMap) -> void:
	var tile := _any_tile(map)
	match _rng.randi_range(0, 3):
		0:
			var home := map.world_to_tile(map.doorstep_world_position())
			tile = home + Vector2i(_rng.randi_range(-30, 30), _rng.randi_range(-30, 30))
		1:
			var calm := map.calm_blocks_now()
			if not calm.is_empty():
				var lot := map.lot_rect(calm[_rng.randi_range(0, calm.size() - 1)])
				tile = lot.position + Vector2i(_rng.randi_range(-8, lot.size.x + 8),
						_rng.randi_range(-8, lot.size.y + 8))
		2:
			var refused := map.fixtures().refused_tiles().keys()
			if not refused.is_empty() and _rng.randi_range(0, 1) == 0:
				tile = refused[_rng.randi_range(0, refused.size() - 1)]
	var at := map.tile_to_world(tile) + Vector2(_rng.randf_range(-16.0, 16.0), _rng.randf_range(-16.0, 16.0))
	var doors := PackedVector2Array()
	if _rng.randi_range(0, 1) == 0:
		for index in _rng.randi_range(1, 3):
			doors.append(at + Vector2(_rng.randf_range(-500.0, 500.0), _rng.randf_range(-500.0, 500.0)))
	_say_line(["mast", _place(at), _places(doors), "|", _yes(MastSites.is_eligible(_rows, at, map, doors))])


## `row` as `variant` changes it: a seal's two copies, the wall's road body, a body as wide as an alley's mouth, and the
## row of a later day.
func _changed(row: EventDef, variant: String) -> EventDef:
	var parts := variant.split(":")
	match parts[0]:
		"1": return SealPlanner.sealed_variant(row, false)
		"2": return SealPlanner.sealed_variant(row, true)
		"3": return SealPlanner._the_walls_road_body(SealPlanner.sealed_variant(row, false))
		"4":
			var draft := row.redraft()
			draft.body(row.body().as_wide_as(float(parts[1])))
			return draft.build()
		"5": return row.for_day(int(parts[1]))
	return row


func _ask_a_changed_plan(map: CityMap, day: int) -> void:
	var all := _rows.all()
	var row: EventDef = all[_rng.randi_range(0, all.size() - 1)]
	# The wall's road body is made of the roadblock alone, as in the game.
	var variant := str(_rng.randi_range(0, 2))
	if _rng.randi_range(0, 2) == 0:
		# The rows a day seals a street or walls a region with.
		for tries in 200:
			if row.obstructs_within() > 0.0:
				break
			row = all[_rng.randi_range(0, all.size() - 1)]
	if _rng.randi_range(0, 7) == 0:
		row = _rows.by_id("roadblock")
		variant = "3"
	var level := _rng.randi_range(0, EventCatalogue.heat_levels()) if _rng.randi_range(0, 2) == 0 else 0
	var held: EventDef = _rows.heated(row, level) if level > 0 else row
	if held.body().fills_as() != &"" and _rng.randi_range(0, 1) == 0:
		variant = "4:%d" % _rng.randi_range(40, 200)
	elif _rng.randi_range(0, 9) == 0:
		variant = "5:%d" % day
	held = _changed(held, variant)
	var at := _somewhere(map, _plans)
	var path := PackedVector2Array()
	if _rng.randi_range(0, 3) == 0:
		path.append(at)
		for turn in _rng.randi_range(1, 3):
			path.append(at + Vector2(_rng.randf_range(-300.0, 300.0), _rng.randf_range(-300.0, 300.0)))
	var facing: Vector2 = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN][_rng.randi_range(0, 3)]
	var role := _rng.randi_range(0, 3)
	var part := _rng.randi_range(0, 9)
	var plan := EventPlan.new(held, at, path)
	plan.face(facing)
	plan.give_role(role as GameEnums.BlockerRole)
	match part:
		1: plan.stand_as_a_door()
		2: plan.stand_in_the_wall()
		3: plan.stand_as_a_seal()
		4: plan.stand_as_a_mast("mast_1")
		5: plan.make_permanent()
	_line = PackedStringArray(["plan", row.id(), str(level), variant, _place(at), _places(path), _place(facing),
			str(role), str(part)])
	var stance := BodyStance.of_plan(map, plan)
	_ask_the_plan(plan)
	_ask_round_it(plan)
	_ask_the_stance(map, plan, stance)
	for back in range(1, mini(_plans.size(), 4) + 1):
		var other := _plans[_plans.size() - back]
		_say("gap", _float(plan.gap_to(other)))
		_say("shares", _yes(plan.shares_ground_with(other)))
	_say("room", _float(StreetInvalidation.room_around(plan, _plans.slice(-8))))
	_end_line()
	_plans.append(plan)


func _ask_the_calm(map: CityMap, day: int, region: RegionPlan) -> void:
	var used: Array[Vector2i] = []
	for block in map.calm_blocks_now():
		if _rng.randi_range(0, 2) == 0:
			used.append(block)
	if _rng.randi_range(0, 2) == 0:
		used.append(Vector2i(_rng.randi_range(0, 3), _rng.randi_range(0, 3)))
	var on: int = day if _rng.randi_range(0, 1) == 0 else [0, 9, 12, 14][_rng.randi_range(0, 3)]
	var target := ResistanceDirector.target_ground(map, on, region)
	if _rng.randi_range(0, 4) == 0:
		target = []
	var areas := CalmAreas.of(map, used, on, target)
	var words := ["calm", str(on), _cells(used), _cells(target), "|", _cells(areas.blocks())]
	for block in areas.blocks():
		words.append(_cell_rect(areas.rect_of(block)) + "/" + _rect(areas.ground_of(block)))
	var nowhere := Vector2i(-7, -7)
	words.append(_cell_rect(areas.rect_of(nowhere)) + "/" + _rect(areas.ground_of(nowhere)))
	words.append(_cells(areas.used()))
	var unused := PackedStringArray()
	for ground in areas.unused_ground():
		unused.append(_rect(ground))
	words.append("u" + ";".join(unused))
	words.append(_cell(areas.besides()))
	_say_line(words)


func _ask_the_targets(map: CityMap, day: int, region: RegionPlan) -> void:
	for on: int in [day, 9, 12, 14]:
		for with_region: bool in [true, false]:
			var given: RegionPlan = region if with_region else null
			var step := ResistanceSteps.narrow_target_on(on)
			var pool := NarrowTargetPool.tiles(step, map, given)
			var places := PackedStringArray()
			for place: Array in ClosurePlanner.places_to_reach_today(map, on, given):
				places.append(_cells(place))
			_say_line(["target", str(on), _yes(with_region), "|", _cells(pool),
					_cells(ResistanceDirector.target_ground(map, on, given)), "p" + "/".join(places)])


## Asks the ground of some of today's plans: where each is touched from, what it shuts read where it does not stand, and
## what several block together.
func _ask_the_bodies(map: CityMap) -> void:
	var index := _rng.randi_range(0, _plans.size() - 1)
	var plan := _plans[index]
	_say_line(["touch", str(index), "|", _cells(RuledRoadblockGround.tiles_touching(map, plan))])
	var at := plan.body_at() + Vector2(_rng.randf_range(-60.0, 60.0), _rng.randf_range(-60.0, 60.0))
	var radius := _rng.randf_range(0.0, 260.0)
	_say_line(["groundof", str(index), _place(at), _float(radius), "|",
			_ground(EventScheduler.ground_of(map, plan, at, radius))])
	var blockers: Array[EventPlan] = []
	var numbers := PackedStringArray()
	for each in _rng.randi_range(0, 4):
		var number := _rng.randi_range(0, _plans.size() - 1)
		blockers.append(_plans[number])
		numbers.append(str(number))
	_say_line(["blocked", "k" + ";".join(numbers), "|",
			_cells(EventScheduler.blocked_by(map, blockers).keys())])


## The day's events gathered over its calm areas: which plans spoil each, and whether one pursues.
func _ask_the_events(map: CityMap, day: int, region: RegionPlan) -> void:
	var used: Array[Vector2i] = []
	for block in map.calm_blocks_now():
		if _rng.randi_range(0, 3) == 0:
			used.append(block)
	var areas := CalmAreas.of(map, used, day, ResistanceDirector.target_ground(map, day, region))
	var events := DayEvents.over(areas)
	var numbers := PackedStringArray()
	var all := _rows.all()
	var added: Array[EventPlan] = []
	for each in _rng.randi_range(1, 14):
		var blocks := areas.blocks()
		var ground := areas.ground_of(blocks[_rng.randi_range(0, blocks.size() - 1)])
		var row: EventDef = all[_rng.randi_range(0, all.size() - 1)]
		var at := ground.get_center() + Vector2(_rng.randf_range(-500.0, 500.0), _rng.randf_range(-500.0, 500.0))
		var plan := EventPlan.new(row, at)
		events.add(plan)
		added.append(plan)
		numbers.append(row.id() + ":" + _place(at))
	var words := ["events", str(day), _cells(used), "k" + ";".join(numbers), "|", str(events.size()),
			_yes(events.has_a_pursuit())]
	for block in areas.blocks():
		var spoilers := PackedStringArray()
		for plan in events.spoilers_of(block):
			spoilers.append(str(added.find(plan)))
		words.append(_yes(events.is_spoiled(block)) + ":" + ",".join(spoilers))
	_say_line(words)


func _say_line(words: Array) -> void:
	_file.store_line(" ".join(PackedStringArray(words)))


func _cell(value: Vector2i) -> String:
	return "%d,%d" % [value.x, value.y]


func _cells(values: Array) -> String:
	var text := "c"
	for value: Vector2i in values:
		text += "%d,%d;" % [value.x, value.y]
	return text


func _cell_rect(value: Rect2i) -> String:
	return "%d,%d,%d,%d" % [value.position.x, value.position.y, value.size.x, value.size.y]


func _key(segment: StreetNetwork.Segment) -> String:
	var key := segment.key()
	return "%d,%d,%d" % [key.x, key.y, key.z]
