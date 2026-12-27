extends RefCounted
## **What one walk of the old hints writes down**: before each step of `HintWatch` what it is lent, and after it
## what it said. Every number of a place or a time is written as its bits.

const DawnFile := preload("res://game/recordings/dawn/dawn_file.gd")

## The lines of the walk so far.
static var lines: PackedStringArray = []
## Where the city's own file is written.
static var folder := ""
static var steps := 0
## Whether the watch is in its step, so that what the live events are asked then is its question.
static var listening := false
static var manager: EventManager = null
static var watch: HintWatch = null
## The city of the walk that stands.
static var map: CityMap = null
## The lesson walk of the walk that stands, for a walk begun again.
static var route: TutorialRoute = null
static var ids := {}
static var sizes := {}
static var _blocked := ""
static var _held := ""
static var _seed := 0
static var _day := 0
## What was last written of each event, and each answer of its noise: one that has not changed is not written again.
static var _events := {}
static var _asked := {}


static func num(value: float) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, value)
	bytes.reverse()
	return bytes.hex_encode()


static func place(value: Vector2) -> String:
	return "%s %s" % [num(value.x), num(value.y)]


static func area(value: Rect2) -> String:
	return "%s %s" % [place(value.position), place(value.size)]


static func flag(value: bool) -> String:
	return "1" if value else "0"


static func word(value: Variant) -> String:
	var said := str(value)
	return "-" if said == "" else said


static func say(kind: String, parts: Array) -> void:
	var all := PackedStringArray([kind])
	for part: Variant in parts:
		all.append(str(part))
	lines.append("\t".join(all))


static func id_of(instance: Object) -> int:
	var key := instance.get_instance_id()
	if not ids.has(key):
		ids[key] = ids.size() + 1
	return ids[key]


static func cells(tiles: Array) -> String:
	var parts := PackedStringArray()
	for tile: Vector2i in tiles:
		parts.append("%d %d" % [tile.x, tile.y])
	return " ".join(parts)


## The city, the ground of the day, the lesson walk and what the run's ledger holds, as a walk begins.
static func begin(city: CityMap, lesson: TutorialRoute, state: RunState) -> void:
	map = city
	route = lesson
	var file := DawnFile.new()
	var day := state.header().day()
	var seed_value := state.header().run_seed()
	_seed = seed_value
	_day = day
	say("walk", [seed_value, day])
	FileAccess.open(folder.path_join("city-%d.json" % seed_value), FileAccess.WRITE).store_string(
			file.written(city, city.city_seed()))
	say("today", [file.file("today", seed_value, day, file.today(city))])
	if lesson != null:
		say("lesson", [file.file("lesson-walk", seed_value, day, file.lesson_walk(lesson))])
	_blocked = ""
	_held = ""


static func before(her: Stroller, delta: float, baby_sleeps: bool, mark: Vector2) -> void:
	steps += 1
	var view := manager.world.visible_view()
	say("step", [steps, num(delta), place(her.global_position), place(her.facing_direction()),
			flag(her.steering_direction() != Vector2.ZERO), flag(her.is_led()), flag(not baby_sleeps),
			flag(her.alert_level() != Stroller.Alert.NONE), "-" if mark == Vector2.INF else place(mark),
			area(view.camera_view()), flag(view.get("_joystick") as bool),
			area(view.get("_left") as Rect2), area(view.get("_right") as Rect2)])
	# The day's plan is laid after the walk begins, so the ground is written again at the first step, and
	# whenever it changes after that.
	var held := str([map.held_streets().get("_reasons"), map.soft_sealed_tiles().keys(), map.closed_tile_set().keys(),
			(map.get("_fenced_tiles") as Dictionary).keys()])
	if held != _held:
		_held = held
		var file := DawnFile.new()
		say("now", [file.file("today", _seed, _day, file.today(map))])
	var bodies := cells((map.get("_blocked") as BlockedLayer).todays_body_tiles().keys())
	if bodies != _blocked:
		_blocked = bodies
		say("bodies", [bodies])
	var here := PackedStringArray()
	for instance in manager.world.instances():
		here.append(str(id_of(instance)))
		_event(instance)
	say("ids", [" ".join(here)])


static func _event(instance: EventInstance) -> void:
	var def := instance.get("_def") as EventDef
	var phase := 6 if instance.is_gone() else (5 if instance.is_on_its_way_out() else 2)
	var shape: GroundShape = instance.ground_shape() if instance.is_solid() else null
	var body := "-"
	var box := "-"
	var axis := place(instance.global_position)
	if shape != null:
		body = "%s %s %s %s %s" % [flag(shape.is_rect()), num(shape.spine_half_length()),
				num(shape.rounding_radius() if not shape.is_rect() else 0.0),
				num(shape.rect_half_extents().x), num(shape.rect_half_extents().y)]
		box = area(instance.solid_box())
		axis = place(instance.solid_axis())
	var pieces := PackedStringArray()
	for piece in instance.standing_pieces():
		pieces.append("%s %s" % [place(piece.center()), place(piece.axis())])
	var stance := instance.stance()
	var laid := "-" if stance == null else "%s %s %s %s" % [place(stance.get("_center") as Vector2), flag(stance.get("_vertical") as bool),
			flag(stance.get("_side_on") as bool), place(stance.get("_facing") as Vector2)]
	var said: Array = [id_of(instance), instance.row_id(), phase, place(instance.global_position),
			place(instance.body_position()), place(instance.get("_heading") as Vector2), area(instance.drawn_rect()), box, body,
			flag(not instance.visible), flag(instance.has_chatted()), axis,
			num(instance.mean_over_its_beat()), num(def.heard_within()), flag(instance.inspects_her()),
			";".join(pieces), laid]
	var line := str(said)
	if _events.get(id_of(instance), "") != line:
		_events[id_of(instance)] = line
		say("event", said)


static func asked(instance: EventInstance, point: Vector2, its: float) -> void:
	var question := "%d %s" % [id_of(instance), place(point)]
	var answer := num(its)
	if _asked.get(question, "") != answer:
		_asked[question] = answer
		say("asked", [id_of(instance), place(point), answer])


static func after() -> void:
	var bubble := watch.get("_bubble") as ThoughtBubble
	if not (bubble.get("_up") as bool):
		say("bubble", ["-"])
		return
	var picture := bubble.get("_picture") as HintPicture
	var textures: Dictionary = _atlas().get("_textures")
	var layers := PackedStringArray()
	for i in picture.layer_count():
		var named := ""
		for name_: StringName in textures:
			if textures[name_] == picture.texture(i):
				named = name_
				break
		sizes[named] = [picture.texture(i).get_size(), EventPictures.native_size(named)]
		var tint := picture.tint(i)
		layers.append("%s %s %d" % [named, area(picture.rect(i)), tint.to_abgr32()])
	var beside := bubble.get("_sign") as HintSign
	var sign_said := "-" if beside.is_none() else "%s %d %s %s" % [beside.region(), beside.quarter_turns(),
			flag(beside.sits_left()), flag(beside.is_on_picture())]
	say("bubble", [num(bubble.modulate.a), place(picture.size()), sign_said, ";".join(layers)])


static func _atlas() -> AtlasLibrary:
	return (watch.get("_pictures") as HintPictures).get("_atlas") as AtlasLibrary


## The sizes of every picture the atlas has been asked for, which the new game looks its own up in.
static func ask_sizes() -> void:
	var textures: Dictionary = _atlas().get("_textures")
	for name_: StringName in textures:
		if not sizes.has(String(name_)) and String(name_).begins_with("ui/"):
			sizes[String(name_)] = [(textures[name_] as Texture2D).get_size(),
					EventPictures.native_size(String(name_))]
	var names := sizes.keys()
	names.sort()
	for named: String in names:
		say("picture", [named, place(sizes[named][0]), place(sizes[named][1])])
