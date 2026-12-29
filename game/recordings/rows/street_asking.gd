extends RefCounted
## The questions `street.gd` puts to the old game, and the answers as it writes them down.
##
## One line an answer: the question, a tab, the answer. A number is written as its bits, never its decimals: the
## eight bytes of a `float` and the four of each part of a place, low byte first. A whole number (`int`) is written
## as it is.

var _lines: PackedStringArray = []

const _TIMES: Array[float] = [0.0, 0.049, 0.05, 0.1, 0.37, 1.0, 1.234, 2.4, 4.19, 4.2, 7.9, 8.0, 10.8, 100.3, -0.01, -1.0]


func write(out: String) -> void:
	_sidewalk_filling()
	_street_filling()
	_street_loop()
	_wall_fall()
	_barrier_kit()
	_vehicle_kit()
	_car_crash()
	_crane_load()
	_kit_fire()
	_trash_kit()
	_site_crew()
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string("\n".join(_lines) + "\n")
	file.close()


func _put(question: String, answer: Variant) -> void:
	_lines.append(question + "\t" + _text(answer))


## A long list of numbered names, by how many there are, the first, the last and the middle one.
func _ends(names: Array) -> Array:
	if names.size() <= 6:
		return names
	return [names.size(), names[0], names[1], names[names.size() / 2], names[names.size() - 1]]


func _number(value: float) -> String:
	var buffer := StreamPeerBuffer.new()
	buffer.put_double(value)
	return buffer.data_array.hex_encode()


## One part of a place, in the 32 bits it has.
func _part(value: float) -> String:
	var buffer := StreamPeerBuffer.new()
	buffer.put_float(value)
	return buffer.data_array.hex_encode()


func _text(value: Variant) -> String:
	match typeof(value):
		TYPE_BOOL:
			return "true" if value else "false"
		TYPE_INT:
			return str(value)
		TYPE_FLOAT:
			return _number(value)
		TYPE_STRING, TYPE_STRING_NAME:
			return str(value)
		TYPE_VECTOR2:
			var v: Vector2 = value
			return "(%s,%s)" % [_part(v.x), _part(v.y)]
		TYPE_RECT2:
			var r: Rect2 = value
			return "[%s,%s]" % [_text(r.position), _text(r.size)]
		TYPE_COLOR:
			var c: Color = value
			return "<%s%s%s%s>" % [_part(c.r), _part(c.g), _part(c.b), _part(c.a)]
		_:
			var parts: PackedStringArray = []
			for one: Variant in value:
				parts.append(_text(one))
			return "{%s}" % ";".join(parts)


## Which of somebody's times are asked, the whole of `_TIMES` for the one who is asked everything about.
const _A_FEW_TIMES: Array[float] = [0.0, 0.05, 1.234, 7.9, 100.3, -1.0]


func _person(at: String, one: PlacePerson) -> void:
	_put(at + " has_shadows", one.has_shadows())
	_put(at + " middle", one.middle())
	_put(at + " shadow_middle", one.middle_of_the_shadow())
	_put(at + " round_seconds", one.round_seconds())
	_put(at + " pictures", _ends(one.pictures()))
	for t: float in _A_FEW_TIMES:
		_put(at + " picture %s" % _number(t), one.picture(t))
		_put(at + " step %s" % _number(t), one.step_at(t))
		_put(at + " shadow %s" % _number(t), one.shadow(t))


func _persons(at: String, people: Array[PlacePerson]) -> void:
	_put(at + " count", people.size())
	for n: int in people.size():
		_person("%s %d" % [at, n], people[n])


func _sidewalk_filling() -> void:
	var names: Array[StringName] = [&"restaurant", &"dumpster", &"scaffolding", &"dug_up_sidewalk", &"market_stall"]
	for named: StringName in names:
		var row := SidewalkFilling.of(named)
		var at := "sidewalk %s" % named
		for runs_up: bool in [false, true]:
			for wide: float in [72.0, 80.0, 96.0, 100.5]:
				_put(at + " half_extents %s %s" % [runs_up, _number(wide)], row.half_extents(runs_up, wide))
			_put(at + " reach %s" % runs_up, row.reach_along_its_street(runs_up))
		_put(at + " keeps", row.keeps_to_its_house())
		_put(at + " turns", row.turns())
		_put(at + " icon", row.icon())
		_put(at + " pictures", row.pictures())
		_persons(at + " people", row.people())
		for place: int in 4:
			_put(at + " stands_at %d" % place, row.stands_at(place))
			for toward: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN, Vector2(1.0, 1.0), Vector2(-1.0, -1.0),
					Vector2(0.5, -0.5)]:
				var picture := row.at(place, toward)
				var there := "%s at %d %s" % [at, place, _text(toward)]
				_put(there + " picture", picture.picture())
				_put(there + " shadow", picture.shadow())
				_put(there + " middle", picture.middle())
				_put(there + " shadow_middle", picture.middle_of_the_shadow())
				_put(there + " leans", picture.leans_on_a_front())
				_put(there + " hangs", picture.hangs_from_a_window())
				_put(there + " left_alone", picture.is_left_alone_at_times())
				_put(there + " people", picture.people().map(
						func(one: PlacePerson) -> Array: return [one.picture(0.0), one.middle(), one.has_shadows()]))
	for look_name: String in EventDef.Look.keys():
		var found := SidewalkFilling.drawn_as(EventDef.Look[look_name])
		if found != null:
			for named: StringName in names:
				if SidewalkFilling.of(named) == found:
					_put("sidewalk drawn_as %s" % look_name, named)


func _filling_picture(at: String, picture: StreetFilling.Picture) -> void:
	_put(at + " picture", picture.picture())
	_put(at + " shadow", picture.shadow())
	_put(at + " page", picture.page())
	_put(at + " middle", picture.middle())
	_put(at + " shadow_middle", picture.middle_of_the_shadow())
	_pieces(at, picture.pieces())
	_put(at + " ground", picture.ground())
	_put(at + " ground_at", picture.ground_at(Vector2(100.25, -3.5)))


func _pieces(at: String, pieces: Array[StreetFilling.Piece]) -> void:
	_put(at + " pieces", pieces.size())
	for n: int in pieces.size():
		_put(at + " piece %d parts" % n, pieces[n].parts())
		_put(at + " piece %d foot" % n, pieces[n].foot())


func _street_filling() -> void:
	for runs_up: bool in [false, true]:
		for at_a: bool in [false, true]:
			_filling_picture("street barrier %s %s" % [runs_up, at_a], StreetFilling.barrier(runs_up, at_a))
		_filling_picture("street roadworks %s" % runs_up, StreetFilling.roadworks(runs_up))
	_filling_picture("street crane", StreetFilling.crane())
	_pieces("street one_under", StreetFilling.one_under_the_other(Vector2(2.0, 9.5), [5.0, 11.0, 12.5, 40.0], 7.0))
	_put("street without", StreetFilling.without(
			[Rect2(0.0, 0.0, 10.0, 10.0), Rect2(20.0, 0.0, 5.0, 5.0), Rect2(0.0, 30.0, 50.0, 2.0)],
			[Rect2(2.0, 2.0, 3.0, 3.0), Rect2(0.0, 8.0, 50.0, 4.0), Rect2(22.0, -1.0, 1.0, 50.0), Rect2(100.0, 100.0, 1.0, 1.0),
			Rect2()]))


func _street_loop() -> void:
	var names: Array[StringName] = [&"works_fence", &"burst_water_main"]
	# In one color; what the color changes is asked of every one in `_wall_fall()`.
	for wall: WallFall.Wall in WallFall.Wall.values():
		names.append(WallFall.heap_of(wall, 0))
	for named: StringName in names:
		var row := StreetLoop.of(named)
		var at := "loop %s" % named
		_put(at + " icon", row.icon())
		for runs_up: bool in [false, true]:
			for wide: float in [240.0, 288.0, 100.5]:
				_put(at + " half_extents %s %s" % [runs_up, _number(wide)], row.half_extents(runs_up, wide))
			for paved: bool in [false, true]:
				var loop := row.on_a_street(runs_up, paved)
				var there := "%s on %s %s" % [at, runs_up, paved]
				_put(there + " shadow", loop.shadow())
				_put(there + " shadow_middle", loop.middle_of_the_shadow())
				_put(there + " lasts", loop.lasts())
				_put(there + " pictures", _ends(loop.pictures()))
				_put(there + " parts", loop.parts().size())
				for n: int in loop.parts().size():
					var part := loop.parts()[n]
					var here := "%s part %d" % [there, n]
					_put(here + " pictures", _ends(part.pictures()))
					_put(here + " moves", part.moves())
					_put(here + " middle", part.middle())
					_put(here + " piece parts", part.piece().parts())
					_put(here + " piece foot", part.piece().foot())
					_put(here + " color", part.color())
					for t: float in (_TIMES if part.moves() else _A_FEW_TIMES):
						_put(here + " at %s" % _number(t), part.picture_at(t))
	for look_name: String in EventDef.Look.keys():
		_put("loop pictures_of %s" % look_name, _ends(StreetLoop.pictures_of(EventDef.Look[look_name])))
		var found := StreetLoop.drawn_as(EventDef.Look[look_name])
		if found != null:
			for named: StringName in names:
				if StreetLoop.of(named) == found:
					_put("loop drawn_as %s" % look_name, named)


func _wall_fall() -> void:
	_put("fall constants", [WallFall.HALF_A_GAP, StreetLoop.FALLS_PAGE])
	for wall: WallFall.Wall in WallFall.Wall.values():
		_put("fall word %d" % wall, WallFall.word_for(wall))
		for bricks: int in Palette.colors_of_brick():
			var fall := WallFall.new(Rect2i(3, 4, 8, 9), wall, Vector2(812.3, 96.7), 2, bricks)
			var at := "fall %d %d" % [wall, bricks]
			_put(at + " heap", fall.heap())
			_put(at + " says", [fall.lot_of_the_house().position.x, fall.lot_of_the_house().size.y, int(fall.side()), fall.floors(),
					fall.bricks()])
			_put(at + " middle", fall.middle())
			var row := StreetLoop.of(fall.heap())
			for runs_up: bool in [false, true]:
				for paved: bool in [false, true]:
					for part in row.on_a_street(runs_up, paved).parts():
						_put(at + " on %s %s %s" % [runs_up, paved, part.pictures()[0]], part.color())
	for street: Rect2 in [Rect2(100.0, 40.0, 400.0, 240.0), Rect2(0.1, 0.7, 150.3, 288.2), Rect2(-31.3, 7.9, 1024.6, 1024.6)]:
		for runs_up: bool in [false, true]:
			_put("fall ground %s %s" % [_text(street), runs_up], WallFall.ground_for_a_heap(street, runs_up))


func _barrier_picture(at: String, picture: BarrierKit.Picture) -> void:
	_put(at + " picture", picture.picture())
	_put(at + " shadow", picture.shadow())
	_put(at + " middle", picture.middle())
	_put(at + " shadow_middle", picture.middle_of_the_shadow())


func _barrier_kit() -> void:
	_put("barrier constants", [BarrierKit.ARMY_FROM_DAY, BarrierKit.BOOM_STEP_SECONDS, BarrierKit.BOOM_CUTS,
			BarrierKit.BOOM_FOOT, BarrierKit.BOOM_FOOT_STANDS, BarrierKit.BOOM_ARM_STANDS, BarrierKit.DOOR_OPEN_SECONDS,
			BarrierKit.PAGE])
	for day: int in range(0, 17):
		_put("barrier force_on %d" % day, int(BarrierKit.force_on(day)))
	for force: int in 2:
		for of_it: int in 5:
			for runs_up: bool in [false, true]:
				_barrier_picture("barrier piece %d %d %s" % [force, of_it, runs_up], BarrierKit.piece(force, of_it, runs_up))
	for place: int in 4:
		for open: bool in [false, true]:
			for powered: bool in [false, true]:
				_barrier_picture("barrier booth %d %s %s" % [place, open, powered], BarrierKit.booth(place, open, powered))
	_put("barrier boom_steps", BarrierKit.boom_steps())
	for runs_up: bool in [false, true]:
		for step: int in range(-1, 6):
			for powered: bool in [false, true]:
				_barrier_picture("barrier boom %s %d %s" % [runs_up, step, powered], BarrierKit.boom(runs_up, step, powered))
	for look_name: String in EventDef.Look.keys():
		var look: int = EventDef.Look[look_name]
		var pictures := BarrierKit.drawn_as(look)
		if not pictures.is_empty():
			_put("barrier drawn_as %s count" % look_name, pictures.size())
			for n: int in pictures.size():
				_barrier_picture("barrier drawn_as %s %d" % [look_name, n], pictures[n])
		for force: int in 2:
			var icon := BarrierKit.icon(look, force)
			if not icon.is_empty():
				_put("barrier icon %s %d" % [look_name, force], icon)


func _overlays(at: String, overlays: Array[VehicleKit.Overlay]) -> void:
	_put(at + " count", overlays.size())
	for n: int in overlays.size():
		_put(at + " %d" % n, [overlays[n].picture(), overlays[n].at()])


func _vehicle_kit() -> void:
	_put("vehicle ways", VehicleKit.EIGHT_WAYS)
	_put("vehicle street_ways", VehicleKit.STREET_WAYS)
	_put("vehicle all", VehicleKit.all().map(func(kit: VehicleKit) -> String: return kit.name()))
	for kit: VehicleKit in VehicleKit.all():
		var at := "vehicle %s" % kit.name()
		_put(at + " of", VehicleKit.of(StringName(kit.name())) == kit)
		_put(at + " look", EventDef.Look.find_key(kit.look()))
		_put(at + " page", kit.page())
		_put(at + " drives", kit.drives())
		_put(at + " headings", kit.headings())
		_put(at + " icon", kit.icon())
		_put(at + " standing_pictures", kit.standing_pictures())
		var margins: Array = []
		for view: String in kit.canvas_margins():
			margins.append([view, float(kit.canvas_margins()[view])])
		_put(at + " margins", margins)
		_put(at + " ground_point", kit.ground_point_on_the_shadow())
		_put(at + " round", kit.worker_round().map(func(beat: VehicleKit.Beat) -> Array: return [beat.step(), beat.held()]))
		_put(at + " lamps", kit.lamps())
		for way: String in VehicleKit.EIGHT_WAYS:
			var there := "%s %s" % [at, way]
			_put(there + " body", kit.body(way))
			_put(there + " shadow", kit.shadow(way))
			for travelled: float in [0.0, 13.5, 500.25]:
				_put(there + " wheels %s" % _number(travelled), kit.wheels(way, travelled))
			_overlays(there + " doors", kit.doors(way))
			_overlays(there + " people", kit.people(way))
			for named: StringName in kit.lamps() + [&"nothing"]:
				_put(there + " shows %s" % named, kit.shows_lamp(way, named))
				_put(there + " lamp %s" % named, kit.lamp(way, named))
	_put("vehicle of nothing", VehicleKit.of(&"nothing") == null)
	for vehicle: String in ["police_car", "army_truck"]:
		for sector: int in 8:
			for travelled: float in [0.0, 13.5, 500.25]:
				_put("vehicle wheels_picture %s %d %s" % [vehicle, sector, _number(travelled)],
						VehicleKit.wheels_picture(vehicle, sector, travelled))
	for look_name: String in EventDef.Look.keys():
		var look: int = EventDef.Look[look_name]
		var driving := VehicleKit.driving_as(look)
		if driving != null:
			_put("vehicle driving_as %s" % look_name, driving.name())
		var standing := VehicleKit.standing_as(look)
		if not standing.is_empty():
			_put("vehicle standing_as %s" % look_name,
					standing.map(func(kit: VehicleKit) -> String: return kit.name()))


func _car_crash() -> void:
	_put("crash constants", [CarCrash.PAGE, CarCrash.STEP])
	for runs_up: bool in [false, true]:
		var scene := CarCrash.on(runs_up)
		var at := "crash %s" % runs_up
		_put(at + " picture", scene.picture())
		_put(at + " middle", scene.middle())
		_put(at + " shadow", scene.shadow())
		_put(at + " shadow_middle", scene.middle_of_the_shadow())
		_put(at + " road", scene.on_the_road())
		_put(at + " road_middle", scene.middle_of_the_road())
		_put(at + " front", scene.front())
		_put(at + " mark", scene.mark_foot())
		_put(at + " feet", scene.feet())
		_put(at + " pictures", scene.pictures())
		_person(at + " steam", scene.steam())
		_persons(at + " people", scene.people())
	var lists: Dictionary = {"cars": CarCrash.cars(), "people": CarCrash.people()}
	for which: String in lists:
		var pieces: Array[BodyPiece] = lists[which]
		_put("crash %s count" % which, pieces.size())
		for n: int in pieces.size():
			var piece := pieces[n]
			var at := "crash %s %d" % [which, n]
			_put(at + " lies", piece.lies_as_its_street())
			_put(at + " reach", piece.reach())
			for runs_up: bool in [false, true]:
				var shape := piece.shape_on(runs_up)
				_put(at + " middle %s" % runs_up, piece.middle_on(runs_up))
				_put(at + " is_rect %s" % runs_up, shape.is_rect())
				_put(at + " shape_reach %s" % runs_up, shape.reach())
				if shape.is_rect():
					_put(at + " half %s" % runs_up, shape.rect_half_extents())


func _crane_load() -> void:
	var loops: Dictionary = {"tank": CraneLoad.tank(), "shadow": CraneLoad.shadow()}
	for which: String in loops:
		var loop: CraneLoad.Loop = loops[which]
		for t: float in _TIMES:
			_put("crane %s number %s" % [which, _number(t)], loop.number_at(t))
		for n: int in [0, 5, 10, 83]:
			_put("crane %s picture %d" % [which, n], loop.picture(n))
		_put("crane %s page" % which, loop.page())
		_put("crane %s middle" % which, loop.middle())
	_put("crane lasts", CraneLoad.lasts())


func _fire_loop(at: String, loop: KitFire.Loop) -> void:
	for frame: int in range(-1, 10):
		_put(at + " picture %d" % frame, loop.picture(frame))
	_put(at + " ground_point", loop.ground_point())


func _kit_fire() -> void:
	_put("fire constants", [KitFire.ATLAS_GROUP, KitFire.FRAMES, KitFire.HOLE_OVER_THE_HEAD])
	for opening: int in 5:
		for flame: int in 4:
			_fire_loop("fire window %d %d" % [opening, flame], KitFire.window(opening, flame))
	for look_name: String in CityKit.WindowLook.keys():
		for ground: bool in [false, true]:
			_put("fire leaves_out %s %s" % [look_name, ground], KitFire.leaves_out(CityKit.WindowLook[look_name], ground))
	for flame: int in 4:
		for hole: float in [-5.0, 7.9, 8.0, 50.0, 96.0, 96.1]:
			_put("fire beside %d %s" % [flame, _number(hole)], int(KitFire.beside_the_hole(flame, hole)))
	_fire_loop("fire door", KitFire.door())
	_fire_loop("fire shop", KitFire.shop())
	_fire_loop("fire porch", KitFire.porch())
	for which: int in 3:
		_fire_loop("fire entrance %d" % which, KitFire.entrance(which))
	_fire_loop("fire roof", KitFire.roof())


func _trash_kit() -> void:
	_put("trash page", TrashKit.ATLAS_GROUP)
	for day: int in range(0, 17):
		_put("trash is_out_on %d" % day, TrashKit.is_out_on(day))
	var things: Array[StringName] = [&"sack_a", &"sack_b", &"sack_torn", &"sacks_two", &"heap_small_across",
			&"heap_small_up", &"heap_boards_across", &"heap_boards_up", &"heap_large_across", &"heap_large_up"]
	for thing: StringName in things:
		var at := "trash %s" % thing
		_put(at + " picture", TrashKit.picture(thing))
		_put(at + " shadow", TrashKit.shadow(thing))
		_put(at + " ground_point", TrashKit.ground_point(thing))
		_put(at + " shadow_ground_point", TrashKit.shadow_ground_point(thing))
		_put(at + " covers", TrashKit.covers(thing))
	_put("trash litter picture", TrashKit.picture(&"litter_can"))


func _site_crew() -> void:
	_put("crew constants", [SiteCrew.PAGE, SiteCrew.STEP])
	for runs_up: bool in [false, true]:
		_persons("crew %s" % runs_up, SiteCrew.at(runs_up))
