extends RefCounted
## The tables, whole: which look draws each row, who of each look is modelled, its picture in a thought, the layers of
## each partly animated picture, the pose under every set of answers, and which pictures a sheet holds whole.

const Writing := preload("writing.gd")
const PoseEvent := preload("pose_event.gd")
## The sheets whose pictures an event can draw.
const SHEETS: Array[StringName] = [&"events", &"buildings"]

var _atlas := AtlasLibrary.new()
var _file: FileAccess


func record(folder: String, _is_large: bool, tree_root: Window) -> void:
	for sheet in SHEETS:
		_atlas.acquire(sheet)
	_file = FileAccess.open(folder.path_join("tables.answers"), FileAccess.WRITE)
	_rows()
	_looks()
	_layers(tree_root)
	_poses()
	_whole_pictures()
	_file.close()


## Every row the game can roll or script, with the look its picture picks and, for a roadblock, who stands at it.
func _rows() -> void:
	var drawer := EventDrawer.new(_atlas)
	for def in CatalogueRows.every():
		for guards_walk: bool in [false, true]:
			var look := EventLooks.for_row(null, def.look(), def.body(), drawer, false, null, null, null,
					BarrierKit.Force.POLICE, guards_walk)
			var family := str((look.get_script() as Script).get_global_name())
			var man := "-"
			if look is RoadblockLook:
				var guard: ModelledFigure = look.get("_guard")
				man = str(guard.get("_name"))
			_file.store_line("row\t%s\t%d\t%s\t%s" % [def.id(), int(guards_walk), family, man])


func _looks() -> void:
	for value: int in EventDef.Look.values():
		var named: String = EventDef.Look.find_key(value)
		var words: Array[String] = []
		for figure in EventPictures.modelled(value):
			words.append(str(figure.get("_name")))
		_file.store_line("modelled\t%s\t%d\t%s" % [named, words.size(), "\t".join(words)])
		var forces: Array = BarrierKit.Force.values()
		for i in forces.size():
			var picture := EventPictures.thought_picture_of(value, forces[i])
			var parts: Array[String] = []
			var names := picture.names()
			for at in names.size():
				parts.append("%s\t%s" % [names[at], Writing.rect(picture.rect(at))])
			_file.store_line("thought\t%s\t%d\t%s\t%d\t%s" % [named, i, Writing.place(picture.size()), parts.size(),
					"\t".join(parts)])


## Each partly animated picture built as the game builds it, and its layers read back: the region each lays, its second
## frame, where it lies and which way it is turned.
func _layers(tree_root: Window) -> void:
	for stem: String in EventSceneryParts.LAYERS:
		var picture := "events/" + stem
		for mirrored: bool in [false, true]:
			var scenery := EventScenery.new()
			scenery.draw_through(_atlas, SceneryDrawer.new())
			scenery.configure(picture, mirrored)
			tree_root.add_child(scenery)
			var layers: Array[String] = []
			for child in scenery.get_children():
				var layer := child as SceneryLayer
				var textures: Array = layer.get("_textures")
				var alternates: Array = layer.get("_alternates")
				var rects: Array = layer.get("_rects")
				for i in textures.size():
					layers.append("%s\t%s\t%s\t%s" % [_name_of(textures[i], stem), _name_of(alternates[i], stem),
							Writing.rect(rects[i]), Writing.bits(layer.scale.x)])
			_file.store_line("layers\t%s\t%d\t%d\t%s" % [picture, int(mirrored), layers.size(), "\t".join(layers)])
			tree_root.remove_child(scenery)
			scenery.free()


## The name of the region `texture` was cut as, among the parts of `stem`; `-` for none.
func _name_of(texture: Variant, stem: String) -> String:
	if texture == null:
		return "-"
	var wanted := texture as AtlasTexture
	for part: Array in EventSceneryParts.LAYERS[stem]:
		for suffix: String in ["", "_b"]:
			var named := "events/" + str(part[0]) + suffix
			if not AtlasTable.baked().has_region(StringName(named)):
				continue
			var candidate := _atlas.region(StringName(named))
			if candidate.atlas == wanted.atlas and candidate.region == wanted.region:
				return named
	return "?"


func _poses() -> void:
	var event := PoseEvent.new()
	for answers in 256:
		event.answers = answers
		for leaving: ModelledFigure.Pose in [ModelledFigure.Pose.JOGGING, ModelledFigure.Pose.FLEEING]:
			var pose := PursuerPose.of(event, leaving)
			_file.store_line("pose\t%d\t%s\t%s" % [answers, ModelledFigure.Pose.find_key(leaving),
					ModelledFigure.Pose.find_key(pose)])
	event.free()


func _whole_pictures() -> void:
	var sizes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
			"res://game/crates/rows/data/picture_sizes.json"))
	var drawer := EventDrawer.new(_atlas)
	var names: Array = (sizes["pictures"] as Dictionary).keys()
	names.sort()
	for named: String in names:
		var key := StringName(named)
		if not AtlasTable.baked().has_region(key) or not SHEETS.has(AtlasTable.baked().group_of(key)):
			continue
		_file.store_line("whole\t%s\t%d" % [named, int(drawer.can_paint_faded(named))])
