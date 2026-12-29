extends RefCounted
## Asks the old game's looks of vehicles, barriers, wreckage, what fills a street and fire what they draw. Each case is one
## look of one row, in one state, faced one of the eight ways, at one moment: a stand-in for the event
## (`tests/fake_event.gd`) answers what was made up for the case, the old look draws as it does in play, and what it lays
## is written down beside what it was handed. `crates/event-looks/tests/old_game_vehicles.rs` reads the file, hands the
## new look the same and compares line by line.
##
## Numbers are written by their bits: a `float` as 16 hex digits, a part of a place or a color as 8.
##
## The last cases are a roadblock's row as the streets hunt with it (`hunting=1`): before its guard has noticed her,
## while he stands with his hand up (`notice=1`) and once he is after her. There the event is asked which layer its
## own node lies on (`EventInstance._take_the_layer_it_warns_on()`), as its drawn frame asks it.

const Heard := preload("res://game/recordings/event-looks/people_heard.gd")
const Sinks := preload("res://game/recordings/street-things/sinks.gd")
const Fake := preload("res://tests/fake_event.gd")

const MINE: Array[String] = ["DELIVERY_VAN", "FIRE_ENGINE", "ICE_CREAM_VAN", "LORRY", "POLICE_CAR", "UNMARKED_VAN",
		"RIOT_VAN", "ARMY_TRUCK", "MOVING_VAN", "BURNT_OUT_CAR", "REPAIR_VAN", "CAR_ACCIDENT", "CAFE", "SKIP",
		"SCAFFOLDING", "ROADWORKS", "STALL", "BURST_MAIN", "WORKS_FENCE", "COLLAPSED_FRONTAGE", "ROADBLOCK",
		"CLOSING_ROADBLOCK", "BURNING_BUILDING", "CHECKPOINT_HUT", "CHECKPOINT_GATE"]
const STATES := ["goes", "warns", "stands", "leaves", "special"]
## Moments of the large set for each row, way and state.
const MOMENTS := 6
## The moments of a guard who comes after her: he waits, he stands with his hand up, he runs.
enum Hunt { NONE = -1, WAITS, NOTICES, RUNS }


## The stand-in as a node of the tree, which draws itself through its look as a live event does.
class Answering extends Fake:
	## Overrides EventInstance._ready.
	func _ready() -> void:
		set_process(false)
		set_physics_process(false)

	## Overrides EventInstance._enter_tree.
	func _enter_tree() -> void:
		pass

	## Overrides EventInstance._exit_tree.
	func _exit_tree() -> void:
		pass

	## Overrides EventInstance.overhangs.
	func overhangs() -> Overhangs:
		return null

	## Overrides FakeEvent.add_beside_it.
	func add_beside_it(node: Node2D) -> void:
		get_tree().root.add_child(node)
		added.append(node)

	## Overrides FakeEvent.add_slices_beside_it: as the game does (`DrawLayer.add_slices()`), each slice ahead of the
	## event in the tree, so that at a tie of feet its caret is drawn over its own picture.
	func add_slices_beside_it(slices: Array[Node2D], feet: PackedVector2Array) -> void:
		DrawLayer.add_slices_beside(self, slices, feet)
		added.append_array(slices)


## The drawer every look is handed, which also hears what a house's front and a column of smoke lay.
class Drawer extends Heard.Drawer:
	var _names: AtlasLibrary

	func _init(library: AtlasLibrary) -> void:
		super(library)
		_names = library

	## Overrides EventDrawer.lay.
	func lay(canvas: CanvasItem, laid: HouseFront.Laid, foot: Vector2) -> void:
		var size := _names.region(laid.part().picture()).get_size()
		var piece := laid.piece(size)
		if piece.has_area():
			var corner := foot + laid.at() - laid.part().ground_point() + piece.position
			var box := Rect2(corner, piece.size)
			if piece == Rect2(Vector2.ZERO, size):
				add_line(canvas, ["picture", String(laid.part().picture()), box, false, laid.color()])
			else:
				add_line(canvas, ["part", String(laid.part().picture()), piece, box, laid.color()])

	## Overrides EventDrawer.paint_band. A band that is the whole picture is the picture: both are drawn alike.
	func paint_band(canvas: CanvasItem, picture: String, whole: Rect2, band: Rect2) -> void:
		if band.is_equal_approx(whole):
			add_line(canvas, ["picture", picture, _lifted_box(canvas, band), false, Color.WHITE])
		else:
			super(canvas, picture, whole, band)

	static func _lifted_box(canvas: CanvasItem, box: Rect2) -> Rect2:
		box.position += Sprites.base_transform_of(canvas).origin
		return box

	## Overrides EventDrawer.paint_faded.
	func paint_faded(canvas: CanvasItem, picture: String, whole: Rect2, outline: PackedVector2Array,
			shares: PackedFloat32Array) -> void:
		add_line(canvas, ["faded", picture, whole, outline, shares])


## The barrier post the roadblock's guards stand at, answering what was made up.
class Post extends EventBarrierPost:
	var left := false
	var far_at := Vector2.INF
	var far_way := Vector2.RIGHT
	var far_travelled := 0.0
	var far_left := false

	func _init(figure: EventInstance.Figure, row: EventDef) -> void:
		super(figure, null, row, row.look(), WorldMap.open_ground(), null, null)

	## Overrides EventBarrierPost.has_left_its_body.
	func has_left_its_body() -> bool:
		return left

	## Overrides EventBarrierPost.where_the_far_guard_walks.
	func where_the_far_guard_walks() -> Vector2:
		return far_at

	## Overrides EventBarrierPost.which_way_the_far_guard_walks.
	func which_way_the_far_guard_walks() -> Vector2:
		return far_way

	## Overrides EventBarrierPost.how_far_the_far_guard_has_walked.
	func how_far_the_far_guard_has_walked() -> float:
		return far_travelled

	## Overrides EventBarrierPost.has_the_far_guard_left.
	func has_the_far_guard_left() -> bool:
		return far_left


## A map whose sidewalk at any tile faces the one way it was given, which picks a hut's booth.
class DoorMap extends WorldMap:
	var inward := Vector2i.ZERO

	## Overrides WorldMap.pavement_inward.
	func pavement_inward(_tile: Vector2i) -> Vector2i:
		return inward


class Case extends RefCounted:
	var event: Answering
	var look: EventLook
	var words: PackedStringArray = []
	var post: Post
	var is_hunting := false


var _rng := RandomNumberGenerator.new()
var _library := Sinks.NamingLibrary.new()
var _drawer: Drawer
var _tree: SceneTree
var _names: Dictionary[String, bool] = {}
var _lines: PackedStringArray = []


func record(tree: SceneTree, folder: String, large: bool) -> void:
	_tree = tree
	if not Heard.listen():
		tree.quit(1)
		return
	for group: StringName in AtlasTable.baked().groups():
		_library.acquire(group)
	_drawer = Drawer.new(_library)
	var batch: Array[Case] = []
	var count := 0
	var looks_done: Dictionary[int, bool] = {}
	var rows: Array[EventDef] = Shipped.rows().all().duplicate()
	rows.append(Shipped.rows().building_fire())
	for row: EventDef in rows:
		var picture := row.look().picture()
		var picture_name: String = EventDef.Look.find_key(picture)
		# The stairs' fire is drawn by the burning building's look and is a row of its own.
		var stairs := picture == EventDef.Look.BURNING_BUILDING and row.body().has_a_body()
		if picture_name not in MINE or (not large and not stairs and looks_done.has(picture)):
			continue
		looks_done[picture] = true
		for way in 8:
			for state in STATES.size():
				for moment in (MOMENTS if large else 1):
					if not large and (way + 3 * state) % 4 != 0:
						continue
					_rng.seed = hash("%s/%d/%d/%d" % [row.id(), way, state, moment])
					batch.append(_case(row, way, STATES[state], moment if large else (way + state) % 3))
					count += 1
					if batch.size() == 48:
						await _draw(batch)
	for id: String in ["roadblock", "closing_roadblock"]:
		var row := Shipped.rows().heated(Shipped.rows().by_id(id), EventDef.HEAT_HUNTS_LEVEL)
		for way: int in [0, 2]:
			for hunt: int in [Hunt.WAITS, Hunt.NOTICES, Hunt.RUNS]:
				_rng.seed = hash("hunting/%s/%d/%d" % [id, way, hunt])
				batch.append(_case(row, way, "stands", 1, hunt))
				count += 1
	await _draw(batch)
	_write(folder)
	print("vehicles: %d cases" % count)


func _write(folder: String) -> void:
	# A loop of a fire is laid by the size of its first picture, so every one of its pictures is told.
	for picture: String in _names.keys():
		if picture.begins_with("illustrated/front-fire/") or picture.begins_with("illustrated/burning-building/"):
			for frame in KitFire.FRAMES:
				_names["%s_%d" % [picture.substr(0, picture.rfind("_")), frame]] = true
	var head: PackedStringArray = []
	var names := _names.keys()
	names.sort()
	for picture: String in names:
		var size := Vector2(AtlasTable.baked().native_size(StringName(picture)))
		head.append("size %s %s %s" % [picture, _f(size.x), _f(size.y)])
	var file := FileAccess.open(folder.path_join("vehicles.txt"), FileAccess.WRITE)
	file.store_string("\n".join(head) + "\n" + "\n".join(_lines) + "\n")
	file.close()


# ------------------------------------------------------------------------- numbers ---

static func _d(value: float) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, value)
	return bytes.hex_encode()


static func _f(value: float) -> String:
	var bytes := PackedByteArray()
	bytes.resize(4)
	bytes.encode_float(0, value)
	return bytes.hex_encode()


static func _v(value: Vector2) -> String:
	return _f(value.x) + "," + _f(value.y)


static func _rect(value: Rect2) -> String:
	return "%s %s %s %s" % [_f(value.position.x), _f(value.position.y), _f(value.size.x), _f(value.size.y)]


static func _color(value: Color) -> String:
	return "%s,%s,%s,%s" % [_f(value.r), _f(value.g), _f(value.b), _f(value.a)]


static func _points(points: PackedVector2Array) -> String:
	var all: PackedStringArray = []
	for point in points:
		all.append(_v(point))
	return " ".join(all)


func _place(reach: float) -> Vector2:
	return Vector2(_rng.randf_range(-reach, reach), _rng.randf_range(-reach, reach))


# --------------------------------------------------------------------------- a case ---

func _case(row: EventDef, way: int, state: String, moment: int, hunt := Hunt.NONE) -> Case:
	var one := Case.new()
	one.is_hunting = hunt != Hunt.NONE
	var event := Answering.new()
	one.event = event
	var picture := row.look().picture()
	# A vehicle that stands parked is only ever sited facing along or across its street.
	var face := EightDirection.way(way if row.body().vehicles().is_empty() else way - way % 2)
	var special := state == "special"
	var variant := _rng.randi_range(0, 5)
	if not row.body().vehicles().is_empty():
		var parked := row.body().vehicles()
		var kit := VehicleKit.of(parked[variant % parked.size()])
		if row.body().lies() != BodySpec.Lie.ACROSS \
				and not GroundShadow.WAYS[EightDirection.nearest(face)] in kit.headings():
			face = EightDirection.way(GroundShadow.WAYS.find(kit.headings()[way % kit.headings().size()]))
	event.of_row = row
	if one.is_hunting:
		event.set("_def", row)
	event.heading = face
	event.telegraphing = state == "warns" or (special and _rng.randf() < 0.4)
	event.on_its_way_out = state == "leaves" or (special and _rng.randf() < 0.2)
	if one.is_hunting:
		event.telegraphing = hunt == Hunt.NOTICES
	var covered: float = 0.0 if state in ["warns", "stands"] else [1.07, 0.53, 1.9][moment % 3]
	if special and _rng.randf() < 0.5:
		covered = 0.0
	# The man of a roadblock warns where he stands.
	if event.telegraphing and row.leaves_its_body():
		covered = 0.0
	event.last_covered = covered
	event.striding = covered > 0.0
	event.travelled = [0.0, 13.37, 96.3][moment % 3] + _rng.randf_range(0.0, 60.0)
	event.lived = [0.0, 0.37, 7.91][moment % 3] + _rng.randf_range(0.0, 20.0)
	event.ticked = event.lived + (_rng.randf_range(0.0, 60.0) if moment % 3 != 0 else 0.0)
	event.stride = _rng.randf_range(0.0, TAU)
	event.idle_start = _rng.randf()
	event.pursuing = row.pursues()
	event.travels = row.moves()
	event.approaching_at = row.approach_speed()
	event.telegraphing_still = event.telegraphing and row.holds_still()
	var has_a_way := _rng.randf() < 0.7
	event.route = PackedVector2Array([Vector2.ZERO, face * 100.0]) if has_a_way else PackedVector2Array()
	event.field_peak = 1.0
	event.emitting = 0.93 if _rng.randf() < 0.25 else _rng.randf()
	var caret := (way + moment + STATES.find(state)) % 3
	if one.is_hunting:
		caret = 2
	event.excitement.caret = caret
	event.pulse_length = row.pulses_every()
	event.telegraph_length = row.telegraphs_for()
	event.on_a_call = row.drives() and _rng.randf() < 0.7
	event.variant = variant

	# How it stands, as the lattice says where it was put down.
	var at := Vector2(_rng.randf_range(100.0, 2000.0), _rng.randf_range(100.0, 2000.0)).round()
	var stance := BodyStance.by_the_lattice(row, at, face)
	event.vertical = stance.lies_vertically()
	event.solid_direction = stance.spine_along(face)
	event.shape = row.ground_shape_along(event.solid_direction)
	event.car_ground = row.vehicle_ground()

	var words := PackedStringArray(["case row=" + row.id(), "state=" + state, "way_asked=%d" % way,
			"stairs=%d" % int(row == Shipped.rows().building_fire()),
			"tele=%d" % int(event.telegraphing), "leaves=%d" % int(event.on_its_way_out),
			"has_way=%d" % int(has_a_way), "covered=" + _d(event.last_covered), "travelled=" + _d(event.travelled),
			"age=" + _d(event.lived), "clock=" + _d(event.ticked), "gait=" + _d(event.stride),
			"idle=" + _d(event.idle_start), "intensity=" + _d(event.emitting), "caret=%d" % caret,
			"on_a_call=%d" % int(event.on_a_call), "variant=%d" % event.variant, "facing=" + _v(face),
			"axis=" + _v(event.solid_direction), "at=" + _v(at)])
	if one.is_hunting:
		words.append_array(PackedStringArray(["hunting=1", "notice=%d" % int(hunt == Hunt.NOTICES)]))

	var post: Post = null
	var force := BarrierKit.Force.POLICE
	var guards_walk := false
	if picture in [EventDef.Look.ROADBLOCK, EventDef.Look.CLOSING_ROADBLOCK]:
		force = BarrierKit.Force.POLICE if _rng.randf() < 0.5 else BarrierKit.Force.ARMY
		guards_walk = _rng.randf() < 0.5
		var pieces: PackedStringArray = []
		for piece in RoadblockPieces.on(stance):
			pieces.append("%d:%s:%s" % [piece.piece(), _d(piece.along()), _d(piece.length())])
		words.append_array(PackedStringArray(["force=%d" % force, "guards_walk=%d" % int(guards_walk),
				"pieces=" + ";".join(pieces)]))
		if row.leaves_its_body():
			post = Post.new(event.get("_figure") as EventInstance.Figure, row)
			post.set("_chaser_side", [0, -1, 1][_rng.randi_range(0, 2)] if state != "stands" else 0)
			post.left = post.chaser_side() != 0
			event.only_its_barrier = special and _rng.randf() < 0.3
			post.far_left = special and _rng.randf() < 0.6
			if post.far_left and _rng.randf() < 0.8:
				post.far_at = _place(120.0)
				post.far_way = EightDirection.way((way + 3) % 8)
				post.far_travelled = _rng.randf_range(0.0, 200.0)
			event.waiting = post.chaser_side() == 0 and _rng.randf() < 0.3
			event.standing_for_its_notice = special and _rng.randf() < 0.3
			event.at_her = special and _rng.randf() < 0.2
			event.stopped_her = special and _rng.randf() < 0.2
			if one.is_hunting:
				post.set("_chaser_side", 0 if hunt == Hunt.WAITS else -1)
				post.left = hunt != Hunt.WAITS
				event.waiting = hunt == Hunt.WAITS
				event.standing_for_its_notice = hunt == Hunt.NOTICES

	if picture == EventDef.Look.CHECKPOINT_HUT:
		var map := DoorMap.new()
		map.inward = [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP][_rng.randi_range(0, 3)]
		event.map = map
		event.door_open = special and _rng.randf() < 0.5
		event.power = _rng.randf() < 0.7
		event.guard_warning = special and _rng.randf() < 0.5
		event.guard_inside = special and _rng.randf() < 0.3
		event.chatting = event.guard_inside
		var doorway := EventFootprints.hut_doorway(map, Vector2.ZERO)
		event.guards_feet = EventFootprints.hut_guard_beside(doorway)
		words.append_array(PackedStringArray(["doorway=%d,%d" % [doorway.x, doorway.y],
				"door_open=%d" % int(event.door_open), "power=%d" % int(event.power),
				"warning=%d" % int(event.guard_warning), "inside=%d" % int(event.guard_inside),
				"feet=" + _v(event.guards_feet)]))

	var moved_at := -INF
	if picture == EventDef.Look.CHECKPOINT_GATE:
		event.raised = _rng.randf() < 0.5
		event.power = _rng.randf() < 0.7
		# It moved this long before now; a boom that has not moved is as long ago as can be.
		var since: float = [0.0, 0.031, 0.1, 0.17, 0.4, INF][_rng.randi_range(0, 5)]
		moved_at = event.ticked - since
		words.append_array(PackedStringArray(["raised=%d" % int(event.raised), "power=%d" % int(event.power),
				"moved_at=" + _d(moved_at)]))

	if picture == EventDef.Look.BURNING_BUILDING and not row.body().has_a_body() and _rng.randf() < 0.85:
		event.facade = _facade(words)

	_tree.root.add_child(event)
	var look := EventLooks.for_row(event, row.look(), row.body(), _drawer, false, DrawnView.new(), post, null, force,
			guards_walk)
	one.look = look
	one.post = post
	one.words = words
	look.face(face)
	look.stand_as(stance)
	event.set("_look", look)
	look.stand_its_shadow()
	if picture == EventDef.Look.CHECKPOINT_GATE:
		look.set("_seen", true)
		look.set("_up", event.raised)
		look.set("_moved_at", moved_at)

	look.build_nodes()
	event.queue_redraw()
	return one


## A front made up as the burning building is handed one, and what it answers written into `words`.
func _facade(words: PackedStringArray) -> BuildingFacade:
	var wall_rows := _rng.randi_range(2, 6)
	var roof_rows := _rng.randi_range(0, 3)
	var columns := _rng.randi_range(2, 14)
	var foot := Vector2(_rng.randf_range(-200.0, 200.0), _rng.randf_range(-100.0, 100.0)).round()
	var open: Array[Vector2i] = []
	var from := 0
	while from < columns:
		var to := mini(columns, from + _rng.randi_range(1, columns))
		if _rng.randf() < 0.85:
			open.append(Vector2i(from, to))
		from = to + 1
	var facade := BuildingFacade.new(foot, wall_rows, roof_rows, open)
	var width := columns * 32.0 - (_rng.randf_range(0.0, 20.0) if _rng.randf() < 0.3 else 0.0)
	facade.ending_at(width)

	var windows: Dictionary[Vector2i, Vector2] = {}
	var tall: Array[Vector2i] = []
	var kept: Array[Vector2i] = []
	var in_stone: Array[Vector2i] = []
	var floors := maxi(1, wall_rows / 2)
	var bays := maxi(1, columns / 2)
	for floor_at in floors:
		for bay in bays:
			if _rng.randf() < 0.2:
				continue
			var cell := Vector2i(bay, floor_at)
			windows[cell] = Vector2(bay * 64.0 + 32.0, -floor_at * 64.0 - _rng.randf_range(0.0, 12.0)).round()
			if _rng.randf() < 0.2:
				tall.append(cell)
			if _rng.randf() < 0.1:
				kept.append(cell)
			if _rng.randf() < 0.2:
				in_stone.append(cell)
	facade.with_windows(windows, tall, kept)
	facade.with_windows_in_stone(in_stone)
	var ways_in: Array[Vector2] = []
	for i in _rng.randi_range(0, 3):
		ways_in.append(Vector2(_rng.randf_range(32.0, width - 32.0), 0.0).round())
	var entrance := Vector2.INF
	var portico := Vector2.INF
	var stone := Vector2.INF
	var which := CityKit.Entrance.WITH_A_VASE
	if _rng.randf() < 0.5:
		entrance = Vector2(_rng.randf_range(32.0, width - 32.0), 0.0).round()
		facade.with_an_entrance(entrance)
	if _rng.randf() < 0.3:
		portico = Vector2(_rng.randf_range(32.0, width - 32.0), 0.0).round()
		facade.with_a_portico(portico)
	elif _rng.randf() < 0.3:
		stone = Vector2(_rng.randf_range(32.0, width - 32.0), 0.0).round()
		which = [CityKit.Entrance.WITH_A_VASE, CityKit.Entrance.FRAMING_THE_WINDOW,
				CityKit.Entrance.UNDER_A_FACE][_rng.randi_range(0, 2)]
		facade.with_a_stone_entrance(which, stone)
	facade.with_shops(ways_in)

	var standing: Array[HouseFront.Laid] = []
	if _rng.randf() < 0.3:
		for i in _rng.randi_range(1, 3):
			var part := CityKit.escape(_rng.randi_range(0, CityKit.Escape.size() - 1) as CityKit.Escape)
			var where := Vector2(_rng.randf_range(32.0, width - 32.0), -_rng.randf_range(0.0, 180.0)).round()
			standing.append(HouseFront.Laid.new(part, where, Vector2(-1000.0, 3000.0)))
	facade.with_standing_out(standing)
	var units: Array[Vector2i] = []
	for i in _rng.randi_range(0, 4):
		units.append(Vector2i(_rng.randi_range(0, columns - 1), _rng.randi_range(0, 2)))
	facade.with_roof_units(units)

	var cells: PackedStringArray = []
	for cell: Vector2i in facade.windows():
		cells.append("%d:%d:%s" % [cell.x, cell.y, _v(facade.windows()[cell])])
	var stretches: PackedStringArray = []
	for stretch in facade.open_wall():
		stretches.append(_v(stretch))
	var shops: PackedStringArray = []
	for at in facade.shops():
		shops.append(_v(at))
	var out: PackedStringArray = []
	for laid: HouseFront.Laid in facade.standing_out():
		var size := Vector2(AtlasTable.baked().native_size(laid.part().picture()))
		_names[String(laid.part().picture())] = true
		out.append("%s:%s:%s" % [laid.part().picture(), _v(laid.at() - laid.part().ground_point()), _v(size)])
	var on_the_roof: PackedStringArray = []
	for cell in units:
		on_the_roof.append("%d:%s" % [cell.y, _d(minf(cell.x * 32.0, width - 32.0))])
	words.append_array(PackedStringArray(["front=1", "front_foot=" + _v(facade.foot()), "head=" + _d(facade.head()),
			"roof_rows=%d" % facade.roof_rows(), "windows=" + ";".join(cells),
			"tall=" + _cells(tall), "kept=" + _cells(kept), "in_stone=" + _cells(in_stone),
			"open=" + ";".join(stretches), "shops=" + ";".join(shops), "standing=" + ";".join(out),
			"units=" + ";".join(on_the_roof)]))
	if entrance != Vector2.INF:
		words.append("entrance=" + _v(entrance))
	if portico != Vector2.INF:
		words.append("portico=" + _v(portico))
	if stone != Vector2.INF:
		words.append("stone=%d;%s" % [which, _v(stone)])
	return facade


static func _cells(cells: Array[Vector2i]) -> String:
	var all: PackedStringArray = []
	for cell in cells:
		all.append("%d:%d" % [cell.x, cell.y])
	return ";".join(all)


func _draw(batch: Array[Case]) -> void:
	# A frame to put in what was built for later, then what the look does on every drawn frame, then frames to draw.
	for i in 3:
		await _tree.process_frame
	for one in batch:
		one.look.move_nodes(true)
		one.look.call("_step_in_key")
	for i in 2:
		await _tree.process_frame
	# Only what is drawn from here on is written down, so that nothing stands there twice.
	Heard.forget()
	for one in batch:
		_shake(one)
		if one.is_hunting:
			one.event._take_the_layer_it_warns_on()
	for i in 3:
		await _tree.process_frame
	for one in batch:
		var words := one.words
		_told_of_the_guards(one, words)
		words.append("way=%d" % one.look.get("_view_sector"))
		_lines.append(" ".join(words))
		_say_the_case(one)
		var nodes := one.event.added.duplicate()
		one.look.release_nodes()
		one.event.queue_free()
		for node: Node in nodes:
			if is_instance_valid(node):
				node.queue_free()
	batch.clear()
	Heard.forget()
	await _tree.process_frame


## Puts whoever stands somewhere into a random moment of their standing about, and draws everything again.
func _shake(one: Case) -> void:
	var motions: Array[StandingMotion] = []
	if one.look is RoadblockLook:
		var posted: Dictionary = one.look.get("_motions")
		for side: int in posted:
			motions.append(posted[side])
		var chaser: StandingMotion = one.look.get("_chasers_motion")
		if chaser != null:
			motions.append(chaser)
	if one.look is CheckpointLook:
		var guard: StandingMotion = one.look.get("_motion")
		if guard != null:
			motions.append(guard)
	_rng.seed = hash(" ".join(one.words))
	for motion in motions:
		motion.run_on(_rng.randf_range(0.0, 30.0))
	_draw_again(one.event)
	for node: Node in one.event.added:
		if is_instance_valid(node):
			_draw_again(node)


## Asks for a new drawing of `node` and of everything under it.
static func _draw_again(node: Node) -> void:
	if node is CanvasItem:
		(node as CanvasItem).queue_redraw()
	for child in node.get_children():
		_draw_again(child)


static func _motion_words(motion: StandingMotion) -> String:
	if motion == null:
		return "-"
	return "%d,%d,%d,%d" % [int(motion.breathes_out()), motion.weight(), motion.look(), int(motion.eyes_shut())]


## What the roadblock's and the hut's men were drawn by, and the posts as they are.
func _told_of_the_guards(one: Case, words: PackedStringArray) -> void:
	if one.look is CheckpointLook:
		words.append("stands=" + _motion_words(one.look.get("_motion") as StandingMotion))
	if not one.look is RoadblockLook or one.post == null:
		return
	var post := one.post
	var posted: PackedStringArray = []
	var stands: PackedStringArray = []
	if post.chaser_side() != 0 and not one.event.is_only_its_barrier():
		stands.append(_motion_words(one.look.get("_chasers_motion") as StandingMotion))
		words.append("pose=%d" % one.look.call("_chasers_pose"))
	var motions: Dictionary = one.look.get("_motions")
	for side in post.sides_still_posted():
		posted.append(str(side))
		stands.append(_motion_words(motions.get(side) as StandingMotion))
	words.append("chaser=%d" % post.chaser_side())
	words.append("barrier_alone=%d" % int(one.event.is_only_its_barrier()))
	words.append("posted=" + ",".join(posted))
	words.append("stands=" + ";".join(stands))
	if post.far_at != Vector2.INF:
		words.append("far=%s;%s;%s;%d" % [_v(post.far_at), _v(post.far_way), _d(post.far_travelled),
				one.look.get("_far_sector")])


## What the case laid, in the order the engine draws it: the slices stand ahead of the event in its tree, and what is
## beside it after.
func _say_the_case(one: Case) -> void:
	var slices: Array[Node2D] = []
	var beside: Array[Node2D] = []
	for node: Node in one.event.added:
		if not is_instance_valid(node) or node.is_queued_for_deletion() or not node is Node2D:
			continue
		if node is SpreadLook.Slice or node is StreetLoopLook.Laid:
			slices.append(node as Node2D)
		else:
			beside.append(node as Node2D)
	var is_crash := one.look is CrashLook
	for node in slices:
		_say(node, node.position, is_crash)
	_say(one.event, Vector2.ZERO, is_crash)
	for node in beside:
		_say(node, node.position, is_crash)


## What `canvas` and its children laid, on a node that stands at `at`. A crash's mark is drawn on its cars' front from
## where the event stands, which the front's own place is taken off for. The layer's letter: `E` among the things of the
## street, `W` over them while he warns, `S` a shadow, `G` on the road, `O` in its own color, `N` with colors by number.
func _say(canvas: CanvasItem, at: Vector2, is_crash: bool) -> void:
	var feet := at.y
	var layer := "E"
	if DrawLayer.is_drawn_on(canvas, DrawLayer.Layer.WARNING):
		layer = "W"
	elif canvas.name == "Shine":
		layer = "O"
	elif canvas.name == "OnTheRoad":
		layer = "G"
	elif canvas is StreetLoopLook.Laid and (canvas as StreetLoopLook.Laid).material != null:
		layer = "N"
	var shadow := canvas as Heard.Shadow
	if shadow != null:
		for cast: Array in shadow.heard_pictures:
			var picture := String(cast[0])
			var size := Vector2(AtlasTable.baked().native_size(StringName(picture)))
			_names[picture] = true
			_lines.append("d S %s picture %s %s 0 %s" % [_f(feet), picture, _rect(_about(Rect2(cast[1], size), at)),
					_color(Palette.SHADOW)])
		for oval in shadow.heard_ovals:
			_names["shadows/oval"] = true
			_lines.append("d S %s picture shadows/oval %s 0 %s" % [_f(feet), _rect(_about(oval, at)),
					_color(Palette.SHADOW)])
	var mark_from := at
	if is_crash and canvas is SpreadLook.Front:
		mark_from = Vector2.ZERO
	var tint := (canvas as Node2D).modulate if canvas is StreetLoopLook.Laid else Color.WHITE
	for line: Array in Heard.calls.get(canvas.get_instance_id(), []):
		var kind: String = line[0]
		match kind:
			"picture":
				_names[line[1]] = true
				_lines.append("d %s %s picture %s %s %d %s" % [layer, _f(feet), line[1], _rect(_about(line[2], at)),
						int(line[3]), _color((line[4] as Color) * tint)])
			"part":
				_names[line[1]] = true
				_lines.append("d %s %s part %s %s %s %s" % [layer, _f(feet), line[1], _rect(line[2]),
						_rect(_about(line[3], at)), _color((line[4] as Color) * tint)])
			"faded":
				_names[line[1]] = true
				var corners: PackedStringArray = []
				var outline: PackedVector2Array = line[3]
				var shares: PackedFloat32Array = line[4]
				for i in outline.size():
					corners.append("%s:%s" % [_v(outline[i] + at), _f(shares[i])])
				_lines.append("d %s %s faded %s %s %s" % [layer, _f(feet), line[1], _rect(_about(line[2], at)),
						" ".join(corners)])
			"outline":
				_lines.append("d %s %s outline %s %s" % [layer, _f(feet), _color(line[2]),
						_points(_from(line[1], mark_from))])
			"line", "circle":
				_lines.append("d %s %s %s %s %s %s" % [layer, _f(feet), kind, _f(line[3]), _color(line[2]),
						_points(_from(line[1], mark_from))])
	for child in canvas.get_children():
		if child is CanvasItem and not child.is_queued_for_deletion():
			_say(child as CanvasItem, at, is_crash)


## A node of the look's own lays from its own place; every other canvas from the event's.
static func _about(rect: Rect2, at: Vector2) -> Rect2:
	rect.position += at
	return rect


static func _from(points: PackedVector2Array, at: Vector2) -> PackedVector2Array:
	var moved := PackedVector2Array()
	for point in points:
		moved.append(point + at)
	return moved
