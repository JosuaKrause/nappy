extends RefCounted
## Puts pictures of every hint and pictures of many sizes into the old game's thought bubble, each with every sign, and
## writes down what the bubble lays: the cloud, the layers and the sign. `crates/figures/src/thought_look/old_game.rs`
## reads it. The bubble is drawn through a drawer that writes down what it is told to lay and lays nothing.

const FRAME_NAME := "ui/thought_bubble"
## Sizes of a picture that are small, wide, very wide, tall and both, and the pair the box beside a sign has.
const SIZES: Array[Vector2] = [
	Vector2(10.0, 8.0), Vector2(34.0, 20.0), Vector2(35.0, 20.0), Vector2(28.0, 20.0), Vector2(68.0, 20.0),
	Vector2(200.0, 20.0), Vector2(10.0, 80.0), Vector2(300.0, 60.0), Vector2(85.0, 50.0), Vector2(126.0, 78.0),
]


## Writes down what it is told to lay.
class Drawer extends SceneryDrawer:
	var laid: Array[Dictionary] = []

	## Overrides SceneryDrawer.draw.
	func draw(_canvas: CanvasItem, texture: Texture2D, rect: Rect2, source: Rect2, tint := Color.WHITE,
			quarter_turns := 0) -> void:
		laid.append({"texture": texture, "rect": rect, "source": source, "tint": tint, "turns": quarter_turns})


var _out := StreamPeerBuffer.new()
var _library := AtlasLibrary.new()
var _names_of: Dictionary[String, String] = {}
var _used: Dictionary[String, bool] = {}


func record(tree: SceneTree, folder: String, large: bool) -> void:
	var table := AtlasTable.baked()
	for group: StringName in table.groups():
		_library.acquire(group)
	var regions: Dictionary = table.get("_regions")
	var names: Array[String] = []
	for key: StringName in regions.keys():
		names.append(String(key))
	names.sort()
	for name in names:
		# A region that holds numbers in place of colors is drawn another way, and no hint shows one.
		if _library.is_by_number(StringName(name)):
			continue
		var key := _key(_library.region(StringName(name)))
		if not _names_of.has(key):
			_names_of[key] = name
	var bubble := ThoughtBubble.new()
	bubble.use_atlas(_library)
	var drawer := Drawer.new()
	bubble.draw_through(drawer)
	tree.root.add_child(bubble)
	var pictures := _pictures()
	var signs := _signs()
	var every := 1 if large else 11
	var number := 0
	for picture in pictures:
		for sign in signs:
			number += 1
			if number % every == 0:
				_case(bubble, drawer, picture, sign, 1.0 if number % 3 != 0 else 0.4)
	bubble.free()
	var lines: PackedStringArray = []
	var used: Array = _used.keys()
	used.sort()
	for name: String in used:
		var region := _library.region(StringName(name))
		var size := region.get_size()
		lines.append("%s %d %d %d %d %d %d" % [name, int(size.x), int(size.y), int(region.margin.position.x),
				int(region.margin.position.y), int(region.region.size.x), int(region.region.size.y)])
	var listed := FileAccess.open(folder.path_join("thought_names.txt"), FileAccess.WRITE)
	listed.store_string("\n".join(lines) + "\n")
	listed.close()
	var file := FileAccess.open(folder.path_join("thought.bin"), FileAccess.WRITE)
	file.store_buffer(_out.data_array)
	file.close()


## A region as the sheets hold it: two names of one region are one picture.
func _key(region: AtlasTexture) -> String:
	return "%d %s %s" % [region.atlas.get_instance_id(), region.region, region.margin]


func _name_of(texture: Texture2D) -> String:
	var name: String = _names_of[_key(texture as AtlasTexture)]
	_used[name] = true
	return name


## The pictures the game makes of its hints, then ones of every shape made of real regions, parts of which lie outside
## what a cut leaves.
func _pictures() -> Array[HintPicture]:
	var made: Array[HintPicture] = []
	var game := HintPictures.new(_library)
	for kind: HintKind.Kind in HintKind.Kind.values():
		for across: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN]:
			var subjects: Array[ThoughtPicture] = [ThoughtPicture.new()]
			if kind == HintKind.Kind.TURN_BACK:
				subjects.append(HintPictures.the_parks_fence())
			for subject in subjects:
				var picture := game.of(kind, subject, across)
				if picture != null:
					made.append(picture)
	var one := _library.region(&"ui/hint_crosswalk_upright")
	var other := _library.region(&"ui/hint_sign_question")
	for size in SIZES:
		made.append(HintPicture.new(size).with_layer(one, Rect2(Vector2.ZERO, size))
				.with_layer(other, Rect2(size * 0.3, size * 0.4), Color(0.2, 0.4, 0.6, 0.8))
				.with_layer(other, Rect2(Vector2.ZERO, Vector2(size.x * 0.1, size.y))))
	return made


func _signs() -> Array[HintSign]:
	var made: Array[HintSign] = [HintSign.new(), HintSign.new(HintSign.QUESTION), HintSign.new(HintSign.NOISE)]
	for region: StringName in [HintSign.MOVE, HintSign.TURN]:
		for way: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
			for on_picture: bool in [false, true]:
				made.append(HintSign.new(region, way, on_picture))
	return made


func _case(bubble: ThoughtBubble, drawer: Drawer, picture: HintPicture, sign: HintSign, share: float) -> void:
	bubble.put_up(picture, sign)
	bubble.fade_to(share)
	drawer.laid = []
	bubble._draw()
	_place(picture.size())
	_out.put_u8(picture.layer_count())
	for i in picture.layer_count():
		_out.put_utf8_string(_name_of(picture.texture(i)))
		_rect(picture.rect(i))
		_color(picture.tint(i))
	_out.put_u8(0 if sign.is_none() else 1)
	if not sign.is_none():
		_used[String(sign.region())] = true
		_out.put_utf8_string(String(sign.region()))
		_out.put_u8(sign.quarter_turns())
		_out.put_u8(1 if sign.sits_left() else 0)
		_out.put_u8(1 if sign.is_on_picture() else 0)
	_out.put_double(bubble.modulate.a)
	_used[FRAME_NAME] = true
	_out.put_u8(drawer.laid.size())
	for laid: Dictionary in drawer.laid:
		var texture: Texture2D = laid["texture"]
		var rect: Rect2 = laid["rect"]
		var source: Rect2 = laid["source"]
		var tint: Color = laid["tint"]
		var turns: int = laid["turns"]
		_out.put_utf8_string(_name_of(texture))
		_rect(rect)
		_rect(source)
		_color(tint)
		_out.put_u8(turns)


func _place(value: Vector2) -> void:
	_out.put_float(value.x)
	_out.put_float(value.y)


func _rect(value: Rect2) -> void:
	_place(value.position)
	_place(value.size)


func _color(value: Color) -> void:
	_out.put_float(value.r)
	_out.put_float(value.g)
	_out.put_float(value.b)
	_out.put_float(value.a)
