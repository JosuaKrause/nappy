extends RefCounted
## Asks the old game's looks of people, animals, what lies across a street and what rises from a floor what they draw.
## Each case is one look of one row, in one state, faced one of the eight ways, at one moment: a stand-in for the event
## (`tests/fake_event.gd`) answers what was made up for the case, the old look draws as it does in play, and what it lays
## is written down beside what it was handed. `crates/event-looks/tests/old_game_people.rs` reads the file, hands the
## new look the same and compares line by line.
##
## Numbers are written by their bits: a `float` as 16 hex digits, a part of a place or a color as 8.

const Heard := preload("res://game/recordings/event-looks/people_heard.gd")
const Sinks := preload("res://game/recordings/street-things/sinks.gd")
const Fake := preload("res://tests/fake_event.gd")

const MINE: Array[String] = ["CAT", "MOUSE", "YELLER", "NEIGHBOR", "BUSKER", "SCHOOLCHILDREN", "STREET_CHASE",
		"CYCLIST", "CHATTING_MOTHER", "POSTER_CREW", "POSTER_CREW_SQUARE", "FOOD_CART", "IMPACT_CRATER",
		"LANE_CRATER", "LOUDSPEAKER_MAST", "RAT", "STEAM", "DOG_WALKER", "LOOSE_DOG", "CHARGING_DOG", "LEAF_BLOWER",
		"ROBBER", "ROBBER_GIVING_CHASE", "MASKED_PURSUER", "DOOR_GUARD", "VAN_GUARD_GIVING_CHASE",
		"GUARDSMAN_GIVING_CHASE", "POLICEMAN_GIVING_CHASE", "BIRDS", "SQUIRRELS", "BARRICADE", "FALLEN_TREE",
		"PROTEST", "FIREFIGHT"]
const STATES := ["goes", "warns", "waits", "leaves", "stands", "special"]
## The rows whose figure is a man who comes after her.
const PURSUERS := [EventDef.Look.ROBBER, EventDef.Look.ROBBER_GIVING_CHASE, EventDef.Look.MASKED_PURSUER,
		EventDef.Look.DOOR_GUARD, EventDef.Look.VAN_GUARD_GIVING_CHASE, EventDef.Look.GUARDSMAN_GIVING_CHASE,
		EventDef.Look.POLICEMAN_GIVING_CHASE]
## Moments of the large set for each row, way and state.
const MOMENTS := 6


## The stand-in as a node of the tree, which draws itself through its look as a live event does.
class Answering extends Fake:
	var pace := 0.0
	var is_shut := false
	var into_beat := 0.0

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

	## Overrides EventInstance.pace_in_the_last_tick.
	func pace_in_the_last_tick() -> float:
		return pace

	## Overrides EventInstance.is_facing_her_shut_off.
	func is_facing_her_shut_off() -> bool:
		return is_shut

	## Overrides EventInstance.into_its_beat.
	func into_its_beat() -> float:
		return into_beat

	## Overrides EventInstance.overhangs.
	func overhangs() -> Overhangs:
		return null

	## Overrides FakeEvent.add_slices_beside_it. Where the game puts them for an event no world draws
	## (`EventInstance.add_slices_beside_it()`): each ahead of the event in its parent, so that at a tie of feet the
	## event's own lines, its caret among them, are drawn over the slice.
	func add_slices_beside_it(slices: Array[Node2D], feet: PackedVector2Array) -> void:
		DrawLayer.add_slices_beside(self, slices, feet)
		for slice in slices:
			added.append(slice)


class Case extends RefCounted:
	var event: Answering
	var look: EventLook
	var words: PackedStringArray = []
	## What the look kept, read after it has drawn.
	var after: Callable


var _rng := RandomNumberGenerator.new()
var _library := Sinks.NamingLibrary.new()
var _drawer: Heard.Drawer
var _tree: SceneTree
var _names: Dictionary[String, bool] = {}
var _lines: PackedStringArray = []
var _large := false


func record(tree: SceneTree, folder: String, large: bool) -> void:
	_tree = tree
	_large = large
	if not Heard.listen():
		tree.quit(1)
		return
	_library.acquire(&"events")
	_drawer = Heard.Drawer.new(_library)
	var looks_done: Dictionary[int, bool] = {}
	var batch: Array[Case] = []
	var count := 0
	var rows: Array[EventDef] = Shipped.rows().all().duplicate()
	rows.append(Shipped.rows().building_rat())
	for row: EventDef in rows:
		var picture := row.look().picture()
		var picture_name: String = EventDef.Look.find_key(picture)
		if picture_name not in MINE or (not large and looks_done.has(picture)):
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
					if batch.size() == 64:
						await _draw(batch)
	await _draw(batch)
	await _sequences(large)
	_puffs(large)
	await tree.process_frame
	_write(folder)
	print("people: %d cases" % count)


func _write(folder: String) -> void:
	var head: PackedStringArray = []
	var names := _names.keys()
	names.sort()
	for picture: String in names:
		var size := Vector2(AtlasTable.baked().native_size(StringName(picture)))
		head.append("size %s %s %s" % [picture, _f(size.x), _f(size.y)])
	var stems := EventSceneryParts.LAYERS.keys()
	stems.sort()
	for stem: String in stems:
		var whole := Vector2(AtlasTable.baked().native_size(StringName("events/" + stem)))
		var corner := -Vector2(whole.x * 0.5, whole.y)
		for part: Array in EventSceneryParts.LAYERS[stem]:
			var piece := "events/" + str(part[0])
			var rect := Rect2(corner + Vector2(part[1], part[2]), Vector2(part[3], part[4]))
			head.append("parts events/%s %s %s %s" % [stem, piece, piece + "_b" if part[5] else "-", _rect(rect)])
	var file := FileAccess.open(folder.path_join("people.txt"), FileAccess.WRITE)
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

func _case(row: EventDef, way: int, state: String, moment: int) -> Case:
	var one := Case.new()
	var event := Answering.new()
	one.event = event
	var picture := row.look().picture()
	var face := EightDirection.way(way)
	var special := state == "special"
	event.of_row = row
	event.heading = face
	event.telegraphing = state == "warns" or (special and _rng.randf() < 0.4)
	event.waiting = state == "waits"
	event.on_its_way_out = state == "leaves" or (special and _rng.randf() < 0.3)
	var covered: float = 0.0 if state in ["warns", "waits", "stands"] else [1.07, 0.53, 1.9][moment % 3]
	if special and _rng.randf() < 0.5:
		covered = 0.0
	# Only the robber has pictures of a man who goes while he warns, and only he does.
	if event.telegraphing and picture != EventDef.Look.ROBBER and picture != EventDef.Look.ROBBER_GIVING_CHASE \
			and picture in PURSUERS:
		covered = 0.0
	event.last_covered = covered
	event.striding = covered > 0.0
	event.travelled = [0.0, 13.37, 96.3][moment % 3] + _rng.randf_range(0.0, 60.0)
	event.lived = [0.0, 0.37, 7.91][moment % 3] + _rng.randf_range(0.0, 20.0)
	event.ticked = event.lived + (_rng.randf_range(0.0, 2.0) if moment % 3 == 2 else 0.0)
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
	event.excitement.caret = caret
	event.pulse_length = row.pulses_every()
	event.telegraph_length = row.telegraphs_for()
	event.silenced = special and _rng.randf() < 0.3
	event.chatting = picture == EventDef.Look.CHATTING_MOTHER and (special or state == "waits")
	event.pelican = picture == EventDef.Look.CYCLIST and special
	event.standing_for_its_notice = special and _rng.randf() < 0.5
	if _rng.randf() < 0.1 and picture == EventDef.Look.MOUSE:
		event.lived = 0.0

	# How it stands: across the screen or down it, its middle at the origin.
	var stance := BodyStance.of(WorldMap.open_ground(), row, Vector2.ZERO, face)
	var vertical := (way + STATES.find(state)) % 4 >= 2
	stance.set("_center", Vector2.ZERO)
	stance.set("_vertical", vertical)
	var spine := stance.spine_along(face)
	if not row.drives():
		spine = Vector2.DOWN if vertical else Vector2.RIGHT
		stance.set("_street_spine", spine)
	event.vertical = vertical
	event.solid_direction = spine
	event.spread_direction = Vector2.DOWN if vertical else Vector2.RIGHT
	event.spread_points = {}
	var half := row.body().drawn_width() * 0.5
	for at: float in [-half, half]:
		event.spread_points[at] = event.spread_direction * at
	event.shape = row.ground_shape_along(spine)
	event.car_ground = row.vehicle_ground()

	var trail: EventTrail = null
	var places := PackedVector2Array()
	var trail_covered := 0.0
	if picture in [EventDef.Look.SCHOOLCHILDREN, EventDef.Look.STREET_CHASE, EventDef.Look.LOOSE_DOG] \
			and state != "stands":
		var at := Vector2.ZERO
		for i in _rng.randi_range(1, 9):
			places.append(at)
			at -= EightDirection.way((way + _rng.randi_range(-2, 2) + 8) % 8) * _rng.randf_range(4.0, 40.0)
		places.append(at)
		places.reverse()
		trail_covered = event.travelled + _rng.randf_range(0.0, 300.0)
		trail = EventTrail.new(event.get("_figure") as EventInstance.Figure, row.look().trails_behind())
		trail.set("_places", places)
		trail.set("_covered", trail_covered)

	var pursuers := picture in PURSUERS
	if pursuers:
		# Only the guard's model has pictures of a man who holds somebody.
		event.holding = special and (way % 4 == 1 or way % 2 == 0) and picture not in [EventDef.Look.ROBBER,
				EventDef.Look.ROBBER_GIVING_CHASE, EventDef.Look.POLICEMAN_GIVING_CHASE]
		event.at_her = special and way % 8 == 2
		event.stopped_her = special and way % 8 == 4
		event.held_stood = _place(14.0)
		event.held_in = Color(_rng.randf(), _rng.randf(), _rng.randf())
		event.line_to_her = EightDirection.way((way + 3) % 8) if state == "waits" else Vector2.ZERO
	if picture in [EventDef.Look.BIRDS, EventDef.Look.SQUIRRELS]:
		var birds: Array[EventFlock.Bird] = []
		for i in (0 if state == "stands" and way == 0 else _rng.randi_range(1, 11)):
			var bird := EventFlock.Bird.new()
			bird.place(_place(40.0))
			bird.rise_to(0.0 if _rng.randf() < 0.4 else _rng.randf_range(0.0, 70.0))
			bird.face(Vector2.from_angle(_rng.randf_range(-PI, PI)))
			bird.flap_to(_rng.randf_range(0.0, 20.0))
			birds.append(bird)
		event.flock = birds
	if picture == EventDef.Look.PROTEST and (special or _rng.randf() < 0.3):
		event.placards_point = _place(600.0)

	_tree.root.add_child(event)
	var look := EventLooks.for_row(event, row.look(), row.body(), _drawer, false, DrawnView.new(), null, trail)
	one.look = look
	look.face(face)
	look.stand_as(stance)
	event.set("_look", look)
	look.stand_its_shadow()

	var kept: PackedStringArray = []
	var dog_at := Vector2.ZERO
	match picture:
		EventDef.Look.DOG_WALKER:
			dog_at = _place(34.0)
			var its_way := _rng.randi_range(0, 7)
			var its_ground := _rng.randf_range(0.0, 200.0)
			look.set("_dog_at", dog_at)
			look.set("_dogs_sector", its_way)
			look.set("_dogs_ground", its_ground)
			look.set("_his_ground", event.travelled)
			one.after = func() -> PackedStringArray:
				var man: ModelledFigure.Legs = look.get("_his_legs")
				var dog: ModelledFigure.Legs = look.get("_its_legs")
				return PackedStringArray(["ground=" + _d(man.ground(event.travelled, look.get("_view_sector"))),
						"dog_at=" + _v(dog_at), "dog_way=%d" % its_way,
						"dog_ground=" + _d(dog.ground(its_ground, its_way))])
		EventDef.Look.LOOSE_DOG:
			one.after = func() -> PackedStringArray:
				var legs: ModelledFigure.Legs = look.get("_legs")
				var ran := trail_covered if trail != null else event.travelled
				return PackedStringArray(["ground=" + _d(legs.ground(ran, look.get("_view_sector")))])
		EventDef.Look.CHARGING_DOG:
			var sat := event.ticked - _rng.randf_range(0.0, 1.5)
			look.set("_sat_at", -INF if _rng.randf() < 0.2 else sat)
			look.set("_ran_at", -INF if _rng.randf() < 0.3 else event.ticked - _rng.randf_range(0.0, 0.2))
			look.set("_sat_facing", _rng.randi_range(0, 7))
			event.pace = row.chase_speed() if state == "goes" or (state == "leaves" and way % 2 == 0) else 0.0
			event.is_shut = special and way % 2 == 0
			event.standing_for_its_notice = state == "warns" or (special and way % 2 == 1)
			one.after = func() -> PackedStringArray:
				var pose: ModelledFigure.Pose = look.call("_pose")
				var into: float = look.call("_into", pose)
				return PackedStringArray(["charge_pose=%d" % pose, "charge_way=%d" % look.call("_faces", pose),
						"charge_into=" + _d(into)])
		EventDef.Look.YELLER:
			var rant: Rant = look.get("_rant")
			event.into_beat = _rng.randf()
			if special:
				rant.set("_walk", floori(event.travelled / ModelledFigure.SHUFFLE_CYCLE))
				rant.set("_began", floori(event.travelled / ModelledFigure.SHUFFLE_CYCLE) - 1)
				rant.set("_rants", true)
			one.after = func() -> PackedStringArray:
				var pose := rant.pose_at(event.travelled, event.into_beat)
				return PackedStringArray(["ranting=%d" % int(pose == ModelledFigure.Pose.RANTING),
						"rant_ground=" + _d(rant.ground_of_the_pose(event.travelled))])
		EventDef.Look.BIRDS, EventDef.Look.SQUIRRELS:
			var sectors: Array[int] = []
			for bird in event.flock:
				sectors.append(_rng.randi_range(0, 7))
			look.set("_held_sectors", sectors)
			one.after = func() -> PackedStringArray:
				var held: Array = look.get("_held_sectors")
				var all: PackedStringArray = []
				for sector: int in held:
					all.append(str(sector))
				return PackedStringArray(["bird_ways=" + ",".join(all)])

	one.words = PackedStringArray(["case row=" + ("building_rat" if picture == EventDef.Look.RAT else row.id()), "state=" + state, "way_asked=%d" % way,
			"tele=%d" % int(event.telegraphing), "waits=%d" % int(event.waiting),
			"leaves=%d" % int(event.on_its_way_out), "notice=%d" % int(event.standing_for_its_notice),
			"has_way=%d" % int(has_a_way), "covered=" + _d(event.last_covered), "travelled=" + _d(event.travelled),
			"age=" + _d(event.lived), "clock=" + _d(event.ticked), "gait=" + _d(event.stride),
			"idle=" + _d(event.idle_start), "intensity=" + _d(event.emitting), "caret=%d" % caret,
			"silenced=%d" % int(event.silenced), "chats=%d" % int(event.chatting),
			"pelican=%d" % int(event.pelican), "facing=" + _v(face), "axis=" + _v(spine)])
	if places.size() > 0:
		var all: PackedStringArray = []
		for at in places:
			all.append(_v(at))
		one.words.append("trail=" + ";".join(all))
		one.words.append("trail_covered=" + _d(trail_covered))
	if pursuers and event.holding:
		one.words.append("holds=%s;%s" % [_v(event.held_stood), _color(event.held_in)])
		one.words.append("held_at=" + _v(event.held_stood.round()))
	if event.flock.size() > 0:
		var all: PackedStringArray = []
		for bird in event.flock:
			all.append("%s,%s,%s,%s" % [_v(bird.at()), _d(bird.lift()), _v(bird.heading()), _d(bird.phase())])
		one.words.append("flock=" + ";".join(all))
	if event.placards_point != Vector2.INF:
		one.words.append("placards=" + _v(event.placards_point))
	if picture == EventDef.Look.BARRICADE:
		# Its solid ground along its long side, a px thick: the look reads its middle and its long half.
		var span := DrawLayer.run_of(EventFootprints.solid_footprint_of(stance, face), Vector2.ZERO)
		var across := (span[1] - span[0]).normalized().orthogonal().abs()
		var box := Rect2(span[0] - across * 0.5, span[1] - span[0] + across)
		one.words.append("footprint=%s,%s,%s,%s" % [_f(box.position.x), _f(box.position.y), _f(box.size.x),
				_f(box.size.y)])

	look.build_nodes()
	event.queue_redraw()
	return one


func _draw(batch: Array[Case]) -> void:
	# A frame to put in what was built for later, one to draw.
	for i in 3:
		await _tree.process_frame
	for one in batch:
		var words := one.words
		if one.after.is_valid():
			words.append_array(one.after.call() as PackedStringArray)
		if one.look is PursuerLook:
			words.append("pose=%d" % one.look.call("_pose_now"))
		words.append("way=%d" % one.look.get("_view_sector"))
		_lines.append(" ".join(words))
		for node: Node in _in_the_tree(one.event):
			_say(node as CanvasItem, Vector2.ZERO if node == one.event else (node as Node2D).position)
		var nodes := one.event.added.duplicate()
		one.look.release_nodes()
		one.event.queue_free()
		for node: Node in nodes:
			if is_instance_valid(node):
				node.queue_free()
		one.after = Callable()
	batch.clear()
	Heard.forget()
	await _tree.process_frame


## The event and what it put beside itself, in the order the engine draws those whose feet are level: their order under
## their parent. What was never put in the tree comes last, as it was asked for.
func _in_the_tree(event: Answering) -> Array[Node]:
	var all: Array[Node] = []
	var loose: Array[Node] = []
	for node: Node in event.added:
		if is_instance_valid(node) and node is CanvasItem:
			(all if node.get_parent() == event.get_parent() else loose).append(node)
	all.append(event)
	all.sort_custom(func(a: Node, b: Node) -> bool: return a.get_index() < b.get_index())
	all.append_array(loose)
	return all


## What `canvas` and its children laid, in the order the engine draws them, on a node that stands at `at`.
func _say(canvas: CanvasItem, at: Vector2) -> void:
	var feet := at.y
	var shadow := canvas as Heard.Shadow
	if shadow != null:
		for cast: Array in shadow.heard_pictures:
			var picture := String(cast[0])
			var size := Vector2(AtlasTable.baked().native_size(StringName(picture)))
			_names[picture] = true
			_lines.append("d S %s picture %s %s 0 %s" % [_f(feet), picture, _rect(Rect2(cast[1], size)),
					_color(Palette.SHADOW)])
		for oval in shadow.heard_ovals:
			_names["shadows/oval"] = true
			_lines.append("d S %s picture shadows/oval %s 0 %s" % [_f(feet), _rect(oval), _color(Palette.SHADOW)])
	for line: Array in Heard.calls.get(canvas.get_instance_id(), []):
		var kind: String = line[0]
		match kind:
			"picture":
				_names[line[1]] = true
				_lines.append("d E %s picture %s %s %d %s" % [_f(feet), line[1], _rect(_about(line[2], at)),
						int(line[3]), _color(line[4])])
			"part":
				_names[line[1]] = true
				_lines.append("d E %s part %s %s %s %s" % [_f(feet), line[1], _rect(line[2]),
						_rect(_about(line[3], at)), _color(line[4])])
			"outline":
				_lines.append("d E %s outline %s %s" % [_f(feet), _color(line[2]), _points(_from(line[1], at))])
			"line", "circle":
				_lines.append("d E %s %s %s %s %s" % [_f(feet), kind, _f(line[3]), _color(line[2]),
						_points(_from(line[1], at))])
	for child in canvas.get_children():
		if child is CanvasItem and not child.is_queued_for_deletion():
			_say(child as CanvasItem, at)


## A slice lays from its own place; every other canvas from the event's.
static func _about(rect: Rect2, at: Vector2) -> Rect2:
	rect.position += at
	return rect


static func _from(points: PackedVector2Array, at: Vector2) -> PackedVector2Array:
	var moved := PackedVector2Array()
	for point in points:
		moved.append(point + at)
	return moved


# ----------------------------------------------------------- the last puffs of a vent ---

func _puffs(large: bool) -> void:
	for i in (600 if large else 60):
		_rng.seed = hash("puffs/%d" % i)
		var seconds := _rng.randf_range(0.0, 1.2)
		var rest := _rng.randf_range(0.2, 4.0)
		var puffs := SteamLook.LastPuffs.new(_drawer)
		puffs.begin(rest)
		var lasts: float = puffs.get("_lasts")
		var picture: int = -1 if seconds >= lasts else puffs.call("_picture_at", seconds)
		_lines.append("puffs %s %s %d" % [_d(seconds), _d(rest), picture])
		puffs.free()


# ------------------------------------------------------- what goes on from step to step ---
# Each old look is walked through steps of a thirtieth of a second, and what it kept is written after each. The new
# game keeps the same in `ports::Carried`, taken on by its step.

const SEQUENCES := {"DOG_WALKER": "dog", "CHARGING_DOG": "charge", "YELLER": "rant", "BIRDS": "birds",
		"ROBBER": "held", "MASKED_PURSUER": "held", "LOOSE_DOG": "loose"}
const STEP := 1.0 / 30.0


func _sequences(large: bool) -> void:
	var done: Dictionary[String, bool] = {}
	for row: EventDef in Shipped.rows().all():
		var picture_name: String = EventDef.Look.find_key(row.look().picture())
		var kind: String = SEQUENCES.get(picture_name, "")
		if kind.is_empty() or done.has(picture_name):
			continue
		done[picture_name] = true
		for run in (40 if large else 2):
			_rng.seed = hash("sequence/%s/%d" % [row.id(), run])
			_walk_through(row, kind, run)
			await _tree.process_frame


func _walk_through(row: EventDef, kind: String, run: int) -> void:
	var event := Answering.new()
	event.of_row = row
	var way := _rng.randi_range(0, 7)
	event.heading = EightDirection.way(way)
	var look := EventLooks.for_row(event, row.look(), row.body(), _drawer, false, DrawnView.new(), null, null)
	look.face(event.heading)
	_lines.append("sequence row=%s kind=%s run=%d" % [row.id(), kind, run])
	event.idle_start = _rng.randf()
	var travelled := 0.0
	var clock := _rng.randf_range(0.0, 3.0)
	var place := Vector2.ZERO
	var phase := 0.0
	var stands_to := 0
	var birds: Array[EventFlock.Bird] = []
	if kind == "birds":
		for i in _rng.randi_range(2, 11):
			var bird := EventFlock.Bird.new()
			bird.face(Vector2.from_angle(_rng.randf_range(-PI, PI)))
			birds.append(bird)
		event.flock = birds
	var holds_from := _rng.randi_range(1, 20)
	var sits_to := _rng.randi_range(0, 30)
	var tells_to := sits_to + _rng.randi_range(0, 45)
	var leaves_from := tells_to + _rng.randi_range(20, 40)
	var trail_covered := 0.0
	for step in (150 if _large else 90):
		if step > 0:
			clock += STEP
		if _rng.randf() < 0.04:
			way = (way + _rng.randi_range(-2, 2) + 8) % 8
		var heading := EightDirection.way(way).rotated(_rng.randf_range(-0.1, 0.1))
		event.heading = heading
		if _rng.randf() < 0.05:
			stands_to = step + _rng.randi_range(2, 20)
		var covered := 0.0 if step < stands_to or step == 0 else _rng.randf_range(0.2, 2.2)
		if kind == "charge":
			event.waiting = step < sits_to
			event.standing_for_its_notice = step >= sits_to and step < tells_to
			event.on_its_way_out = step >= leaves_from
			event.is_shut = event.on_its_way_out and run % 3 == 0
			if event.waiting or event.standing_for_its_notice:
				covered = 0.0
		travelled += covered
		place += heading * covered
		event.position = place
		event.travelled = travelled
		event.last_covered = covered
		event.striding = covered > 0.0
		event.ticked = clock
		event.lived = clock
		phase = wrapf(phase + covered * 0.09, 0.0, TAU)
		var words := PackedStringArray(["step", "way=%d" % EightDirection.nearest(heading), "clock=" + _d(clock),
				"age=" + _d(clock), "covered=" + _d(covered), "travelled=" + _d(travelled), "place=" + _v(place),
				"facing=" + _v(heading), "waits=%d" % int(event.waiting),
				"notice=%d" % int(event.standing_for_its_notice), "leaves=%d" % int(event.on_its_way_out),
				"shut=%d" % int(event.is_shut)])
		match kind:
			"dog":
				look.select_view(event.facing_now())
				look.call("_bring_the_dog_along", travelled)
				var sector: int = look.get("_view_sector")
				var man: ModelledFigure.Legs = look.get("_his_legs")
				var dog: ModelledFigure.Legs = look.get("_its_legs")
				words[1] = "way=%d" % sector
				words.append("is_ground=" + _d(man.ground(travelled, sector)))
				words.append("is_dog_at=" + _v(look.get("_dog_at")))
				words.append("is_dog_way=%d" % look.get("_dogs_sector"))
				words.append("is_dog_ground=" + _d(dog.ground(look.get("_dogs_ground"), look.get("_dogs_sector"))))
			"loose":
				var sector := EightDirection.nearest(heading)
				trail_covered += covered
				var legs: ModelledFigure.Legs = look.get("_legs")
				words.append("trail=" + _v(place))
				words.append("trail_covered=" + _d(trail_covered))
				words.append("is_ground=" + _d(legs.ground(trail_covered, sector)))
			"charge":
				event.pace = covered / STEP if step > 0 else 0.0
				var pose: ModelledFigure.Pose = look.call("_pose")
				var into: float = look.call("_into", pose)
				var faces: int = look.call("_faces", pose)
				look.select_view(heading)
				words[1] = "way=%d" % look.get("_view_sector")
				words.append("is_pose=%d" % pose)
				words.append("is_into=" + _d(into))
				words.append("is_charge_way=%d" % faces)
			"rant":
				var rant: Rant = look.get("_rant")
				var beat := 0.0 if event.on_its_way_out else row.field().into_a_beat(clock)
				var pose := rant.pose_at(travelled, beat)
				words.append("is_ranting=%d" % int(pose == ModelledFigure.Pose.RANTING))
				words.append("is_rant_ground=" + _d(rant.ground_of_the_pose(travelled)))
			"held":
				event.holding = step >= holds_from and step < holds_from + 90
				if step == holds_from:
					event.held_stood = place + _place(20.0)
				var sector := EightDirection.nearest(heading)
				words.append("holds=" + (_v(event.held_stood) if event.holding else "-"))
				var held: HeldPasserByLook = look.get("_held")
				words.append("is_held_at=" + _v(held.follow(EventPictures.EIGHT_VIEW_BY_SECTOR[sector],
						EightDirection.is_mirrored(sector))))
			"birds":
				var headings: PackedStringArray = []
				for bird in birds:
					bird.face(bird.heading().rotated(_rng.randf_range(-0.5, 0.5)))
					headings.append(_v(bird.heading()))
				look.call("_see_every_bird", birds)
				var held: Array = look.get("_held_sectors")
				var sectors: PackedStringArray = []
				for i in birds.size():
					held[i] = EightDirection.update(held[i], birds[i].heading())
					sectors.append(str(held[i]))
				words.append("birds=" + ";".join(headings))
				words.append("is_bird_ways=" + ",".join(sectors))
		_lines.append(" ".join(words))
	event.free()
