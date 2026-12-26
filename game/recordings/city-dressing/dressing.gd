extends RefCounted
## What the old game lays on a made city, one line for each answer. A place is the bytes of its two 32-bit parts in
## hex. **`game/crates/city-dressing/src/tests.rs` writes the same lines** from what it was asked, so a line that
## differs says what and where; a long list is told by its length and the hash of its text.

## The city of the facts' recordings and two more: the last has streets and blocks of other sizes.
const SEEDS: Array[int] = [4242, 4245, 4247]
const DAYS: Array[int] = [1, 5, 9, 14]
## The rows the made-up plans are of, in turn; the last walks.
const PLAN_ROWS: Array[String] = ["market_stall", "delivery_van", "construction", "cafe_tables", "burnt_shell",
		"dog_walker"]
const WINDOW_CASES_IN_FULL := 40
const WINDOW_CASES := 2040
const SECONDS: Array[float] = [0.0, 0.13, 1.7, 9.4, 33.3, 118.0, 241.5, 601.5, 1803.25]

const CityFile := preload("res://game/recordings/facts/city_file.gd")

var _lines: PackedStringArray = []


func record(folder: String) -> void:
	var cities := CityFile.new()
	for seed_value in SEEDS:
		var map: CityMap = cities.made(seed_value)
		_lines.clear()
		_the_walks(map, seed_value)
		_every_fixture(map, seed_value)
		for day in DAYS:
			_the_ground(map, seed_value, day)
			_the_garbage(map, seed_value, day)
		_the_large_heaps(map, seed_value)
		_the_tags(map, seed_value)
		_store(folder, "city-%d.txt" % seed_value)
	_lines.clear()
	_the_windows()
	_store(folder, "windows.txt")
	_lines.clear()
	_the_lights()
	_store(folder, "lights.txt")


func _store(folder: String, file_name: String) -> void:
	var file := FileAccess.open(folder.path_join(file_name), FileAccess.WRITE)
	file.store_string("\n".join(_lines) + "\n")
	file.close()


func _at(of: Vector2) -> String:
	return PackedFloat32Array([of.x, of.y]).to_byte_array().hex_encode()


func _cell(of: Vector2i) -> String:
	return "%d,%d" % [of.x, of.y]


func _cells(of: Array) -> String:
	var found: PackedStringArray = []
	for cell: Vector2i in of:
		found.append(_cell(cell))
	return " ".join(found)


## A long list by its length and the hash of its text.
func _summed(of: PackedStringArray) -> String:
	return "%d %d" % [of.size(), "\n".join(of).hash()]


func _rect(of: Rect2) -> String:
	return "%s %s" % [_at(of.position), _at(of.size)]


func _the_walks(map: CityMap, seed_value: int) -> void:
	var walks := TutorialWalks.on(map)
	for walk: DaySpec.TutorialWalk in [DaySpec.TutorialWalk.FIRST, DaySpec.TutorialWalk.SECOND]:
		var route := walks.route_for(walk)
		var corners: Array = route.corners_of_the_line().keys() if route != null else []
		_lines.append("walk %d %d %s" % [seed_value, walk, _cells(corners)])


## Every kind the plan lays, those the game leaves out too: side lamps and what stands in the spots.
func _every_fixture(map: CityMap, seed_value: int) -> void:
	var kinds: Array[Fixture.Kind] = []
	for kind: Fixture.Kind in Fixture.Kind.values():
		if kind != Fixture.Kind.STREET_TREE:
			kinds.append(kind)
	for one in StreetFixturePlan.laid_on(map, map.fixtures().of_kind(Fixture.Kind.STREET_TREE), kinds):
		_lines.append("fixture %d %d %s %s %s %s" % [seed_value, one.kind(), _at(one.place()), _cell(one.tile()),
				_cell(one.faces()), _rect(one.foot())])


func _the_ground(map: CityMap, seed_value: int, day: int) -> void:
	var size := map.size_in_tiles()
	for y in size.y:
		var row: PackedStringArray = []
		for x in size.x:
			row.append(str(GroundTiles.source_for(map, Vector2i(x, y), day)))
		_lines.append("ground %d %d %d %d" % [seed_value, day, y, " ".join(row).hash()])
	var piles := GarbageSacks.alley_pile_tiles(map, day)
	_lines.append("piles %d %d %d %d" % [seed_value, day, piles.size(), _cells(piles).hash()])


## Made-up ground kept free and kept open: a rect before every so many sidewalk tiles with a wall behind them.
func _kept(map: CityMap, every: int, size: Vector2) -> Array[Rect2]:
	var found: Array[Rect2] = []
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			var tile := Vector2i(x, y)
			if (x * 7 + y * 13) % every == 0 and GarbageSacks._wall_behind(map, tile) != Vector2i.ZERO:
				found.append(Rect2(map.tile_to_world(tile) - size * 0.5, size))
	return found


func _placed_line(placed: GarbageSacks.Placed) -> String:
	return "%s %s %s" % [placed.picture(), _at(placed.at()), _cell(placed.site().tile())]


## Made-up plans where every so many things lie.
func _plans(rows: EventCatalogue, placed: Array[GarbageSacks.Placed]) -> Array[EventPlan]:
	var found: Array[EventPlan] = []
	for index in placed.size():
		var thing := placed[index]
		if index % 9 != 0 and not (thing.stops_her() and index % 2 == 0):
			continue
		var row := rows.by_id(PLAN_ROWS[found.size() % PLAN_ROWS.size()])
		var at := thing.at() + Vector2(float(found.size() % 5) * 7.0 - 14.0, 3.0)
		var route := PackedVector2Array()
		if row.id() == "dog_walker":
			route = PackedVector2Array([at - Vector2(96.0, 0.0), at + Vector2(96.0, 0.0)])
		found.append(EventPlan.new(row, at, route))
	return found


func _the_garbage(map: CityMap, seed_value: int, day: int) -> void:
	var kept_free := _kept(map, 23, Vector2(32.0, 40.0))
	var kept_open: Array[Rect2] = []
	if day >= GarbageSacks.LARGE_DAY:
		kept_open = _kept(map, 17, Vector2(2.0, 32.0))
	var none: Array[EventPlan] = []
	var sacks := GarbageSacks.new(map, day, TakenGround.new(map, none, kept_free, kept_open))
	var out := sacks.put_out(GarbageSacks.sites_on(map, day))
	var lines: PackedStringArray = []
	for placed in out:
		lines.append(_placed_line(placed))
	_lines.append("sacks %d %d %s" % [seed_value, day, _summed(lines)])
	# A few in full, so that a difference is found.
	for index in range(0, lines.size(), 25):
		_lines.append("sack %d %d %d %s" % [seed_value, day, index, lines[index]])
	var under: PackedStringArray = []
	for placed in out:
		if placed.stops_her():
			under.append(_cells(placed.tiles_under(map.grid())))
	_lines.append("under %d %d %s" % [seed_value, day, _summed(under)])

	var litter: PackedStringArray = []
	for placed in Litter.placed(map, day):
		litter.append("%s %s" % [Litter.TEXTURES[placed.texture_index], _at(placed.position)])
	_lines.append("litter %d %d %s" % [seed_value, day, _summed(litter)])
	for index in range(0, litter.size(), 100):
		_lines.append("piece %d %d %d %s" % [seed_value, day, index, litter[index]])

	var config := RunConfig.parse(PackedStringArray(), "", true)
	var rows := EventCatalogue.of_run(null, config.charger_timing(), map.lattice())
	var plans := _plans(rows, out)
	# Dawn's plans stand before the first thing is put out.
	var at_dawn := GarbageSacks.new(map, day, TakenGround.new(map, plans, kept_free, kept_open))
	lines = PackedStringArray()
	for placed in at_dawn.put_out(GarbageSacks.sites_on(map, day)):
		lines.append(_placed_line(placed))
	_lines.append("dawn %d %d %d %s" % [seed_value, day, plans.size(), _summed(lines)])
	# And the same plans laid one after the other on a day that had none, every third already spent.
	for index in plans.size():
		if index % 3 == 1:
			plans[index].spend()
		sacks.make_way_for(plans[index])
	_lines.append("after %d %d %s" % [seed_value, day, _summed(_standing(sacks))])


## What is out, in one order whatever the two games keep it in.
func _standing(sacks: GarbageSacks) -> PackedStringArray:
	var found: PackedStringArray = []
	for cell: Vector2i in sacks._out:
		var there: Array = sacks._out[cell]
		for placed: GarbageSacks.Placed in there:
			found.append(_placed_line(placed))
	found.sort()
	return found


func _the_large_heaps(map: CityMap, seed_value: int) -> void:
	var none: Array[EventPlan] = []
	var taken := TakenGround.new(map, none, _kept(map, 23, Vector2(32.0, 40.0)))
	var tiles := GarbageSacks.before_a_large_heap(map, taken)
	_lines.append("before %d %d %d" % [seed_value, tiles.size(), _cells(tiles).hash()])


func _the_tags(map: CityMap, seed_value: int) -> void:
	var cells: Array[Vector2i] = []
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			if (x + y * 3) % 5 == 0 and GarbageSacks._wall_behind(map, Vector2i(x, y)) == Vector2i.UP:
				cells.append(Vector2i(x, y))
	var home := map.home_tile_rect()
	var door := Vector2i(home.position.x, home.end.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = ("graffiti-ask:%d" % seed_value).hash()
	var places := GraffitiPlaces.of(cells, door, rng)
	_lines.append("cells %d %d %s" % [seed_value, cells.size(), _cell(door)])
	var table := Tuning.GRAFFITI_AFTER_TASKS
	for progress: int in [0, 1, 2, 5, 8, 9]:
		var standing := mini(table[clampi(progress, 0, table.size() - 1)], places.size())
		var tags: PackedStringArray = []
		for tile in cells:
			var index := places.index_of(tile)
			if index >= 0 and index < standing:
				var look := places.look(index)
				tags.append("%s:%d:%d:%d" % [_cell(tile), look.which_sign(), look.pair(), int(look.shift())])
		_lines.append("tags %d %d %d %s" % [seed_value, progress, standing, " ".join(tags)])
	var bare: Array[Vector2i] = []
	for tile in cells:
		if places.is_wall_place(places.index_of(tile)):
			bare.append(tile)
	_lines.append("bare %d %s" % [seed_value, _cells(bare)])


func _picture(look: CityKit.WindowLook) -> String:
	return str(CityKit.window(look, false).picture()).get_file()


func _piece(piece: RoomMoves.Piece) -> String:
	if piece == null:
		return "-"
	return "%s %s %s" % [str(piece.picture()).get_file(), _rect(piece.part()), _at(piece.corner())]


## One house: what it was asked with, and what it was dealt.
func _window_case(number: int) -> PackedStringArray:
	var made := RandomNumberGenerator.new()
	made.seed = number * 7919 + 1
	var bays := made.randi_range(1, 9)
	var floors := made.randi_range(1, 6)
	var windows: Dictionary[Vector2i, WindowDeal.Place] = {}
	var asked: PackedStringArray = []
	for level in floors:
		for bay in bays:
			if made.randf() >= 0.9:
				continue
			var roll := made.randf()
			var place := WindowDeal.Place.OPEN
			if roll >= 0.85:
				place = WindowDeal.Place.BEHIND_A_LANDING
			elif roll >= 0.7:
				place = WindowDeal.Place.PLAIN
			windows[Vector2i(bay, level)] = place
			asked.append("%d,%d,%d" % [bay, level, place])
	var moving := made.randf() < 0.85
	var west: Dictionary[int, RoomMoves.Kind] = {}
	var beside: PackedStringArray = []
	for level in floors:
		if made.randf() < 0.3:
			var kind := made.randi_range(0, 5) as RoomMoves.Kind
			west[level] = kind
			beside.append("%d,%d" % [level, kind])
	var rng := RandomNumberGenerator.new()
	rng.seed = ("deal:%d" % number).hash()
	var deal := WindowDeal.new(bays, floors, windows, rng, moving, west)
	var lines: PackedStringArray = []
	lines.append("house %d %d %d %d|%s|%s" % [number, bays, floors, int(moving), " ".join(asked), " ".join(beside)])
	lines.append("then %d %d %d" % [number, deal.cage(), rng.randi()])
	for cell: Vector2i in windows:
		lines.append("window %d %s %s %s %s %d" % [number, _cell(cell), _picture(deal.look_at(cell, true)),
				_picture(deal.look_at(cell, false)), _cell(deal.lights_with(cell)), int(deal.is_tall(cell))])
	var moves: PackedStringArray = []
	for cell in deal.moving_windows():
		moves.append("%s:%d" % [_cell(cell), deal.mover_at(cell).kind()])
	lines.append("movers %d %s" % [number, " ".join(moves)])
	var last := deal.moving_in_bay(bays - 1)
	var east: PackedStringArray = []
	for level: int in last:
		east.append("%d,%d" % [level, last[level]])
	lines.append("east %d %s" % [number, " ".join(east)])
	for cell in deal.moving_windows():
		var pieces: PackedStringArray = []
		# Asked in this order, since a light remembers what it was last told and counts its changes from there.
		for lit: bool in [true, false, true]:
			for seconds in SECONDS:
				pieces.append(_piece(deal.mover_at(cell).piece(cell, lit, seconds)))
		lines.append("pieces %d %s %d %d" % [number, _cell(cell), pieces.size(), ";".join(pieces).hash()])
	return lines


func _the_windows() -> void:
	for number in WINDOW_CASES_IN_FULL:
		_lines.append_array(_window_case(number))
	var block: PackedStringArray = []
	for number in range(WINDOW_CASES_IN_FULL, WINDOW_CASES):
		block.append_array(_window_case(number))
		if number % 100 == 99 or number == WINDOW_CASES - 1:
			_lines.append("houses %d %s" % [number, _summed(block)])
			block = PackedStringArray()


func _the_lights() -> void:
	for index in 60:
		var seed_value := index * 977 - 20
		var turns := LightTurns.new(seed_value)
		var made := RandomNumberGenerator.new()
		made.seed = index
		var seconds := 0.0
		var by_the_day := false
		var asked: PackedStringArray = []
		var answers := ""
		for ask in 80:
			seconds += made.randf_range(0.0, 90.0)
			if made.randf() < 0.1:
				by_the_day = not by_the_day
			asked.append("%d,%s" % [int(by_the_day),
					PackedFloat64Array([seconds]).to_byte_array().hex_encode()])
			answers += str(int(turns.is_changed(by_the_day, seconds)))
		_lines.append("light %d %s %s" % [seed_value, answers, " ".join(asked)])
