extends RefCounted
## Writes every value of the city's kits and every answer of their functions, one `key|value` line each, into
## `kits.txt` beside this file. The Rust side writes the same lines and compares (`rows`, `city_kit/tests.rs`).

var _lines: PackedStringArray = []

func _put(key: String, value: String) -> void:
	_lines.append(key + "|" + value)

## A number as its own bits, the bytes of a `float` in hex, so that nothing is rounded on the way.
func _n(x: float) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, x)
	return bytes.hex_encode()

## A place as the bits of its two parts, four bytes each.
func _v(p: Vector2) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_float(0, p.x)
	bytes.encode_float(4, p.y)
	return bytes.hex_encode()

func _r(r: Rect2) -> String:
	return "%s;%s" % [_v(r.position), _v(r.size)]

func _ri(r: Rect2i) -> String:
	return "%d,%d,%d,%d" % [r.position.x, r.position.y, r.size.x, r.size.y]

func _b(x: bool) -> String:
	return "1" if x else "0"

func _part(key: String, p: CityKit.Part) -> void:
	if p == null:
		_put(key, "none")
		return
	var sheets := ""
	for s: Vector2 in p.sheet_places():
		sheets += _v(s) + " "
	var openings := ""
	for o: Rect2 in p.openings():
		openings += _r(o) + " "
	_put(key, " ".join(PackedStringArray([String(p.picture()), _v(p.ground_point()), str(p.bays()), "o=" + openings,
			_n(p.bare_west()), _n(p.bare_east()), "s=" + sheets, _v(p.sign_place()), _v(p.window_place()),
			_v(p.horns_place()), _b(p.goes_over_the_ledge()), _n(p.at_the_end(false, 192.0)), _n(p.at_the_end(true, 192.0)),
			_r(p.piece_on_a_house(Vector2(256.0, 192.0), -10.0, 192.0)), _r(p.piece_on_a_house(Vector2(96.0, 64.0), 40.0, 64.0)),
			_r(p.piece_on_a_house(Vector2(256.3, 192.7), -10.1, 192.3)), _n(p.at_the_end(true, 160.7)),
			_b(CityKit.stands_beside_corner_stones(p))])))

func write() -> void:
	_constants()
	_fixtures()
	_kits()
	_rooms()
	_trees_and_park()
	_people()
	_house()
	var f := FileAccess.open("res://game/recordings/rows/kits.txt", FileAccess.WRITE)
	f.store_string("\n".join(_lines) + "\n")
	f.close()
	_write_sums()

func _constants() -> void:
	_put("const city_kit", " ".join(PackedStringArray([_n(CityKit.BAY), _n(CityKit.FLOOR), _n(CityKit.HALF_BAY),
			_n(CityKit.WALL_FOR_A_SHEET), _n(CityKit.SHEETS_APART), _n(CityKit.WALL_FOR_A_SIGN), _n(CityKit.BESIDE_A_PIPE),
			_n(CityKit.NOTCHES_OVER_THE_ROOF), String(CityKit.ATLAS_GROUP), str(CityKit.TEARS)])))
	_put("const ground_kit", "%s %d" % [GroundKit.FOLDER, GroundKit.FIRST_SOURCE])
	var floors: PackedStringArray = []
	for source: int in [GroundTiles.ROAD, GroundTiles.SIDEWALK, GroundTiles.SIDEWALK_KERB_N, GroundTiles.SIDEWALK_KERB_S,
			GroundTiles.SIDEWALK_KERB_E, GroundTiles.SIDEWALK_KERB_W, GroundTiles.GRASS, GroundTiles.PLAY_POURED,
			GroundTiles.PLAY_TILES, GroundTiles.ALLEY, GroundTiles.PLAZA, GroundTiles.STOOP, GroundTiles.FOREST,
			GroundTiles.QUIET_SQUARE, GroundTiles.COURTYARD, GroundTiles.SPOILED, GroundTiles.SIDEWALK_KERB_MAIN_N,
			GroundTiles.SIDEWALK_KERB_MAIN_S, GroundTiles.SIDEWALK_KERB_MAIN_E, GroundTiles.SIDEWALK_KERB_MAIN_W,
			GroundTiles.PRECINCT, GroundTiles.WATER, GroundTiles.BULKHEAD, GroundTiles.FENCE, GroundTiles.FENCE_EAST,
			GroundTiles.MOUNTAIN, GroundTiles.MOUNTAIN_FOOT]:
		floors.append(str(source))
	_put("const ground_tiles", " ".join(floors))
	var cracks: PackedStringArray = []
	for source: int in [GroundTiles.ROAD_CRACKED_HAIRLINE_A, GroundTiles.ROAD_CRACKED_HAIRLINE_B,
			GroundTiles.ROAD_CRACKED_CRACKED_A, GroundTiles.ROAD_CRACKED_CRACKED_B, GroundTiles.ROAD_CRACKED_BROKEN_A,
			GroundTiles.ROAD_CRACKED_BROKEN_B, GroundTiles.SIDEWALK_CRACKED_HAIRLINE_A,
			GroundTiles.SIDEWALK_CRACKED_HAIRLINE_B, GroundTiles.SIDEWALK_CRACKED_CRACKED_A,
			GroundTiles.SIDEWALK_CRACKED_CRACKED_B, GroundTiles.SIDEWALK_CRACKED_BROKEN_A,
			GroundTiles.SIDEWALK_CRACKED_BROKEN_B, GroundTiles.ALLEY_CRACKED_HAIRLINE_A,
			GroundTiles.ALLEY_CRACKED_HAIRLINE_B, GroundTiles.ALLEY_CRACKED_CRACKED_A, GroundTiles.ALLEY_CRACKED_CRACKED_B,
			GroundTiles.ALLEY_CRACKED_BROKEN_A, GroundTiles.ALLEY_CRACKED_BROKEN_B]:
		cracks.append(str(source))
	_put("const cracks", " ".join(cracks))
	var kerbs: PackedStringArray = []
	for source: int in GroundTiles.ROUTE_KERB_SOURCES:
		kerbs.append("%d>%d" % [source, GroundTiles.ROUTE_KERB_TWIN[source]])
	_put("const kerbs", " ".join(kerbs))
	var words := ""
	for way: Vector2i in FixtureKinds.WORDS:
		words += "%d,%d=%s " % [way.x, way.y, FixtureKinds.WORDS[way]]
	_put("const words", words)
	_put("const cooling", "%s %s" % [_n(CoolingMachines.COLUMNS), _n(CoolingMachines.FLOORS)])
	_put("const room_moves", "%s %d %s %s %s" % [RoomMoves.ATLAS_GROUP, RoomMoves.WINDOWS_TO_A_ROOM,
			_n(RoomMoves.HOUSES_WITH_A_LIGHT), _r(RoomMoves.THE_GLASS), _n(RoomMoves.STEP)])
	_put("const park_things", "%s %d %d %d %d %d%d%d%d %s %s" % [_n(ParkThings.PICTURE_SECONDS), ParkThings.BREATH_EVERY,
			ParkThings.BREATH_STEP, ParkThings.WATER_FRAMES, ParkThings.RIPPLE_FRAMES, ParkThings.WEST, ParkThings.EAST,
			ParkThings.NORTH, ParkThings.SOUTH, ",".join(PackedStringArray(ParkThings.BREATHS)),
			",".join(PackedStringArray(ParkThings.TREES))])

func _shape(shape: GroundShape) -> String:
	return "%s %s %s %s %s" % [_b(shape.is_rect()), _b(shape.is_segment()), _n(shape.spine_half_length()),
			_n(shape.rounding_radius()), _n(shape.reach())]

func _fixtures() -> void:
	var ways: Array[Vector2i] = [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]
	var laid := ""
	for k: int in FixtureKinds.laid():
		laid += str(k) + " "
	_put("laid", laid)
	for k: int in Fixture.Kind.values():
		var row := FixtureKinds.of(k)
		if row == null:
			_put("row %d" % k, "none")
			continue
		for up: bool in [false, true]:
			_put("row %d foot %s" % [k, _b(up)], _v(row.foot(up)) + " " + _n(row.behind_the_road(up)))
		_put("row %d" % k, "%s %s %d %s" % [_b(row.has_a_body()), _n(row.hides()), row.how_many(), _b(row.has_a_light())])
		if k == Fixture.Kind.STREET_LAMP or k == Fixture.Kind.SIDE_LAMP:
			for w: Vector2i in ways:
				_put("row %d way %d,%d" % [k, w.x, w.y], " ".join(PackedStringArray([String(row.picture(w)),
						String(row.picture(w, true)), String(row.glass(w)), _v(row.light_on_ground(w)), _v(row.foot_on_picture(w)),
						String(row.shadow(w))])))
			_put("row %d light" % k, String(row.ground_light()) + " " + _v(row.foot_on_shadow()))
		var made := Fixture.in_a_crossing(k, Vector2(101.3, 40.7), Vector2i(3, 1), Vector2i.LEFT)
		_put("crossing %d" % k, " ".join(PackedStringArray([str(made.kind()), _v(made.place()), str(made.tile()),
				_b(made.is_on_a_street()), _b(made.is_on(Vector3i.ZERO)), str(made.faces()), _v(made.refused_extent()),
				_r(made.foot()), _r(made.hides()), _v(made.lies_along()), _b(made.body() == null), _b(made.side() == null)])))
	var plain := Fixture.new(Fixture.Kind.STREET_TREE, Vector2(3.0, 4.0), Vector2i(1, 2), Vector3i(5, 6, 1), Vector2(7.0, 8.0))
	_put("plain", " ".join(PackedStringArray([_v(plain.place()), str(plain.street()), _b(plain.is_on(Vector3i(5, 6, 1))),
			_b(plain.is_on(Vector3i(5, 6, 0))), _v(plain.refused_extent()), _v(plain.lies_along()), str(plain.kind()),
			str(plain.tile()), _b(plain.is_on_a_street()), str(plain.faces()), _r(plain.foot()), _r(plain.hides()),
			_b(plain.body() == null), _b(plain.side() == null)])))
	_fixtures_on_a_side()
	for i: int in 101:
		var roll := i / 100.0
		_put("cool %d" % i, "%d %d" % [CoolingMachines.cage(roll), CoolingMachines.kind(roll)])

## A fixture of every placed kind on both sides of a street each way, turned each way.
func _fixtures_on_a_side() -> void:
	var lattice := StreetLattice.new(CitySizes.of_the_game())
	for up: bool in [false, true]:
		var section := lattice.up() if up else lattice.across()
		for curb: int in section.curb_lanes():
			var side := StreetSide.new(lattice, Vector3i(2, 3, 1 if up else 0), curb)
			for k: int in Fixture.Kind.values():
				var row := FixtureKinds.of(k)
				if row == null:
					continue
				var along := (side.ground().position.y if up else side.ground().position.x) + 41.3
				var foot := side.foot_at(along, row.foot(up), row.behind_the_road(up))
				for facing: Vector2i in [Vector2i.DOWN, Vector2i.LEFT]:
					var made := Fixture.on_a_side(k, foot, side, facing)
					var body := made.body()
					var body_of := "none" if body == null else "%s %s %s" % [_b(body.is_segment()),
							_n(body.spine_half_length()), _n(body.rounding_radius())]
					_put("on_a_side %d %s %d %d,%d" % [k, _b(up), curb, facing.x, facing.y], " ".join(PackedStringArray([
							str(made.kind()), _v(made.place()), str(made.tile()), str(made.street()), _b(made.is_on_a_street()),
							str(made.faces()), _v(made.refused_extent()), _r(made.foot()), _r(made.hides()),
							_v(made.lies_along()), body_of, _b(made.side() == side)])))

func _kits() -> void:
	for name: StringName in GroundKit.names():
		_put("ground " + name, "%d %d %s" % [GroundKit.source_of(name), GroundKit.tinted_source_of(name), _v(GroundKit.size_of(name))])
	_put("ground none", str(GroundKit.source_of(&"nothing")))
	for name: StringName in [&"curb_n", &"curb_s", &"curb_w", &"curb_e", &"curb_main_w", &"curb_main_e"]:
		_put("tint " + name, _ri(GroundKit.tinted_part(name)))
	for source: int in 70:
		_put("twin %d" % source, str(GroundTiles.route_twin_of(source)))
	for way: StringName in ParkSeat.FACES:
		_put("seat " + way, _v(ParkSeat.FACES[way]) + " " + _r(ParkSeat.foot(way)) + " " + _r(ParkSeat.drawn(way)))
	_put("bin", " ".join(PackedStringArray([String(ParkBin.PICTURE), String(ParkBin.SHADOW), String(ParkBin.ATLAS),
			_v(ParkBin.GROUND), _v(ParkBin.SHADOW_GROUND), _r(ParkBin.FOOT), _r(ParkBin.drawn())])))

func _rooms() -> void:
	var looks: Array = []
	for kind: int in WindowRooms.Kind.values():
		_put("stays %d" % kind, _n(WindowRooms.stays_in_its_column(kind)))
		for mirrored: bool in [false, true]:
			looks.append(["rooms %d %s" % [kind, _b(mirrored)], WindowRooms.rooms(kind, mirrored)])
	looks.append(["tall", WindowRooms.tall_rooms()])
	for entry: Array in looks:
		var rooms: Array = entry[1]
		for i: int in rooms.size():
			var room: WindowRooms.Room = rooms[i]
			var of_it := room.looks()
			var text := ""
			for look: WindowRooms.Look in of_it:
				var stand := RoomMoves.stands_as(look)
				text += "%d,%d>%d,%d " % [look.lit(), look.dark(), stand.lit(), stand.dark()]
			var of_the_kind := ""
			for other: WindowRooms.Room in WindowRooms.of_the_kind_of(of_it):
				for look: WindowRooms.Look in other.looks():
					of_the_kind += "%d,%d;" % [look.lit(), look.dark()]
				of_the_kind += "/"
			text += "loop=%d light=%s of_the_kind=%s" % [RoomMoves.loop_in(of_it), _b(RoomMoves.has_a_light(of_it)),
					of_the_kind]
			_put("%s %d" % [entry[0], i], text)
	for look: int in CityKit.WindowLook.values():
		_put("turn %d" % look, _n(RoomMoves.turn_of(look)))
		for barred: bool in [false, true]:
			var seen: PackedStringArray = []
			for step: int in range(-3, 110):
				var piece := RoomMoves.piece_at(look, barred, step * 0.125 + 0.01)
				seen.append("-" if piece == null else "%s@%s@%s" % [String(piece.picture()).get_file(), _v(piece.corner()),
						_r(piece.part())])
			if RoomMoves.turn_of(look) > 0.0:
				_put("pieces %d %s" % [look, _b(barred)], " ".join(seen))
			if not barred or CityKit.has_bars(look) or look == CityKit.WindowLook.BOARDED:
				var glass := RoomMoves.glass_of(look, barred)
				_put("glass %d %s" % [look, _b(barred)], "%s %s %s" % [glass.picture(), _r(glass.part()), _v(glass.corner())])

func _trees_and_park() -> void:
	for region: StringName in TreePictures.REGIONS:
		_put("native " + region, str(AtlasTable.baked().native_size(region)))
	for variant: int in range(-3, 5):
		_put("tree %d" % variant, " ".join(PackedStringArray([String(TreePictures.region(variant)),
				_v(TreePictures.drawn_size(variant, 1.37)), _v(TreePictures.street_tree_size(variant)),
				_v(TreePictures.trunk_size(variant, 0.83)), _shape(TreePictures.shape(variant, 1.37)),
				_shape(TreePictures.street_tree_shape(variant))])))
	_put("canopy", _n(TreePictures.widest_canopy()) + " " + _n(TreePictures.widest_reach()))
	for links: int in [1, 2, 4, 8, 3, 12, 10, 9, 6, 5]:
		for low: bool in [false, true]:
			for long: int in [32, 30, 40]:
				var text: PackedStringArray = []
				for turn: int in range(-4, 4):
					text.append(String(ParkThings.hedge(links, low, long, turn)))
				text.append(String(ParkThings.hedge_shadow(links, low, long, false)))
				text.append(String(ParkThings.hedge_shadow(links, low, long, true)))
				_put("hedge %d %s %d" % [links, _b(low), long], " ".join(text))
		if links in [1, 2, 4, 8]:
			_put("post %d" % links, _v(ParkThings.gatepost_at(links)) + " " + _v(ParkThings.gatepost_at(links, 41)))
	for frame: int in range(0, 14):
		_put("water %d" % frame, "%s %s %s" % [ParkThings.water(&"fountain", frame), ParkThings.water(&"fountain_large", frame), ParkThings.ripple(&"c", frame)])
	for side: StringName in [&"n", &"s", &"w", &"e"]:
		_put("way " + side, "%s %s" % [ParkThings.opening(side), ParkThings.way_in(side, &"path")])
	for clump: StringName in ParkThings.REEDS:
		_put("reeds " + clump, "%s %s" % [ParkThings.reeds(clump), _v(ParkThings.REEDS[clump])])
	for thing: StringName in [&"fountain", &"statue", &"round_bed", &"long_bed", &"park_lamp", &"swing", &"slide", &"seesaw", &"sandbox"]:
		_put("thing " + thing, "%s %s %s" % [ParkThings.picture(thing), ParkThings.shadow(thing), _r(ParkThings.drawn(thing))])
	for thing: StringName in ParkThings.FEET:
		_put("foot " + thing, _r(ParkThings.FEET[thing]))
	for kind: StringName in ParkThings.TREES:
		var covers := ""
		for y: int in range(-120, 16, 3):
			for x: int in range(-46, 48, 3):
				covers += _b(ParkThings.tree_covers(kind, Vector2(x + 0.5, y + 0.25)))
		_put("covers " + kind, covers)
		_put("drawn " + kind, _r(ParkThings.tree_drawn(kind)))
	for row: StringName in ParkThings.GROUND:
		for region: String in ["illustrated/park-things/%s" % row, "illustrated/park-things/%s_water_3" % row]:
			_put("ground_of " + region, _v(ParkThings.ground(region)))
	for row: StringName in ParkThings.SHADOW_GROUND:
		var region := "illustrated/long-shadows/in_park_%s_low" % row
		_put("shadow_of " + region, _v(ParkThings.shadow_ground(region)))
	_put("ground_of tree", _v(ParkThings.ground(&"park_oak")) + " " + _v(ParkThings.shadow_ground(&"in_park_bush")))

func _people() -> void:
	var shown: Array[int] = [0, 2, 1, 2]
	for begins: int in [-3, 0, 3, 7]:
		var plain := PlacePerson.new("some/one", Vector2(12.0, 30.5), shown, 0.4, begins)
		var with := PlacePerson.new("some/one", Vector2(12.0, 30.5), shown, 0.4, begins).with_shadows(Vector2(4.0, 5.0))
		var text: PackedStringArray = []
		for i: int in range(-2, 24):
			var now := i * 0.21
			text.append("%d:%s:%s" % [plain.step_at(now), plain.picture(now), with.shadow(now)])
		_put("person %d" % begins, " ".join(text))
		_put("person of %d" % begins, " ".join(PackedStringArray([_b(plain.has_shadows()), _b(with.has_shadows()),
				_v(plain.middle()), _v(plain.middle_of_the_shadow()), _v(with.middle_of_the_shadow()),
				",".join(PackedStringArray(plain.pictures())), _n(plain.round_seconds())])))

func _house() -> void:
	var flags: Array[bool] = [false, true]
	for d: int in CityKit.Door.values():
		for a: bool in flags:
			for b: bool in flags:
				_part("door %d %s %s" % [d, _b(a), _b(b)], CityKit.door(d, a, b))
		if d != CityKit.Door.BURNT:
			_part("boarded_door %d" % d, CityKit.boarded_door(d))
	for a: bool in flags:
		for b: bool in flags:
			_part("portico %s %s" % [_b(a), _b(b)], CityKit.portico(a, b))
		_part("burnt_shop %s" % _b(a), CityKit.burnt_shop(a))
		_part("pipe %s f" % _b(a), CityKit.pipe(a, false))
		_part("pipe %s t" % _b(a), CityKit.pipe(a, true))
		_part("smooth %s" % _b(a), CityKit.smooth_stone(a))
		_part("her_garden %s" % _b(a), CityKit.her_garden(a))
		_part("corner f %s" % _b(a), CityKit.corner_stones(false, a))
		_part("corner t %s" % _b(a), CityKit.corner_stones(true, a))
		for b: bool in flags:
			_part("pier %s %s" % [_b(a), _b(b)], CityKit.pier(a, b))
			for c: bool in flags:
				_part("her_door %s %s %s" % [_b(a), _b(b), _b(c)], CityKit.her_door(a, b, c))
	for g: int in CityKit.Goods.values():
		for t: int in CityKit.Trade.values():
			for a: bool in flags:
				_part("shop %d %d %s" % [g, t, _b(a)], CityKit.shop(g, t, a))
	for look: int in CityKit.WindowLook.values():
		_put("look %d" % look, " ".join(PackedStringArray([_b(CityKit.has_bars(look)), _b(CityKit.has_a_machine(look)),
				_b(CityKit.stands_behind_an_escape(look)), _b(CityKit.leaves_the_wall_under_it(look)),
				_b(CityKit.stands_in_a_surround(look))])))
		for ground: bool in flags:
			if ground and not (CityKit.has_bars(look) or look == CityKit.WindowLook.BOARDED):
				continue
			for cage: int in CityKit.Cage.values():
				_part("window %d %s %d" % [look, _b(ground), cage], CityKit.window(look, ground, cage))
		for a: bool in flags:
			for b: bool in flags:
				_part("machine %d %s %s" % [look, _b(a), _b(b)], CityKit.wall_machine(look, a, b))
	for e: int in CityKit.Escape.values():
		_part("escape %d" % e, CityKit.escape(e))
	_part("bricks", CityKit.bricks())
	_part("edge", CityKit.edge())
	_part("shadow", CityKit.her_gardens_shadow())
	for a: bool in flags:
		var s := _b(a)
		for k: int in CityKit.Strip.values():
			for bay: int in [-1, 0, 3]:
				_part("strip %d %s %d" % [k, s, bay], CityKit.strip(k, a, bay))
		for k: int in CityKit.StoneStrip.values():
			_part("stone %d %s" % [k, s], CityKit.stone_strip(k, a))
		for k: int in CityKit.Entrance.values():
			_part("entrance %d %s" % [k, s], CityKit.entrance(k, a))
		for k: int in CityKit.Surround.values():
			_part("surround %d %s" % [k, s], CityKit.surround(k, a))
		for k: int in CityKit.BayRelief.values():
			_part("bay %d %s" % [k, s], CityKit.bay_relief(k, a))
			_part("small %d %s" % [k, s], CityKit.small_relief(k, a))
		for k: int in CityKit.Relief.values():
			_part("over %d %s" % [k, s], CityKit.over_the_portico(k, a))
		for k: int in CityKit.Ornament.values():
			_part("ledge %d %s" % [k, s], CityKit.on_the_ledge(k, a))
		for k: int in CityKit.RoofEdge.values():
			_part("roof %d %s" % [k, s], CityKit.round_the_roof(k, a))
		for along: float in [10.0, 96.0, 180.0]:
			_part("gargoyle %s %s" % [_n(along), s], CityKit.gargoyle(along, 192.0, a))
	for k: int in CityKit.Sheet.values():
		_part("sheet %d" % k, CityKit.sheet(k))
		for tear: int in [-1, 0, 1, 2, 4]:
			_part("torn %d %d" % [k, tear], CityKit.torn_sheet(k, tear))
	for k: int in GraffitiLook.Sign.values():
		for pair: int in [-1, 0, 2, 7]:
			for on: int in [CityKit.Ground.WALL, CityKit.Ground.SHUTTER, CityKit.Ground.BOARDS, CityKit.Ground.PAPER]:
				_part("sprayed %d %d %d" % [k, pair, on], CityKit.sprayed(k, pair, on))
	for pair: int in [-1, 0, 2, 7]:
		_part("sprout %d" % pair, CityKit.small_sprout(pair))

## The checked-in form: one line for each first word of the keys, with how many lines it has and their
## FNV-1a sum; and the trees' picture sizes, which the Rust side is handed.
func _write_sums() -> void:
	var counts: Dictionary[String, int] = {}
	var sums: Dictionary[String, int] = {}
	for line: String in _lines:
		var group := line.get_slice("|", 0).get_slice(" ", 0)
		var sum: int = sums.get(group, -3750763034362895579)
		for byte: int in (line + "\n").to_utf8_buffer():
			sum = (sum ^ byte) * 1099511628211
		sums[group] = sum
		counts[group] = counts.get(group, 0) + 1
	var out: PackedStringArray = []
	for region: StringName in TreePictures.REGIONS:
		var size := AtlasTable.baked().native_size(region)
		out.append("native %s %d %d" % [region, size.x, size.y])
	for group: String in sums:
		out.append("%s %d %d" % [group, counts[group], sums[group]])
	var f := FileAccess.open("res://game/recordings/rows/kits.sums", FileAccess.WRITE)
	f.store_string("\n".join(out) + "\n")
	f.close()
