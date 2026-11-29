extends SceneTree

func _init() -> void:
	var lines: Array[String] = []
	for name: String in EventDef.Look.keys():
		var look: EventDef.Look = EventDef.Look[name]
		var names := EventPictures.silhouette_of(look)
		if names.is_empty():
			continue
		var size := Vector2(AtlasTable.baked().native_size(names[0]))
		lines.append("%s|%s|%d|%d" % [name, ",".join(PackedStringArray(names)), int(size.x), int(size.y)])
	print("LOOKS\n" + "\n".join(lines))
	quit()
