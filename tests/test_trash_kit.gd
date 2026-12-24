extends RefCounted
## `TrashKit`, the table of the garbage's pictures, held to the pictures: that each sack's and heap's ground point and the
## ground it covers lie on its picture and its shadow.

const THINGS: Array[StringName] = [&"sack_a", &"sack_b", &"sack_torn", &"sacks_two", &"heap_small_across", &"heap_small_up",
		&"heap_boards_across", &"heap_boards_up", &"heap_large_across", &"heap_large_up"]

func run(t: TestRunner) -> void:
	var table := AtlasTable.baked()
	for thing in THINGS:
		var picture := Rect2(-TrashKit.ground_point(thing), table.native_size(TrashKit.picture(thing)))
		var covered := TrashKit.covers(thing)
		t.check(picture.size.x > 0.0 and picture.position.x <= covered.position.x and picture.end.x >= covered.end.x,
				"%s covers the ground its picture stands on (%s, %s)" % [thing, picture, covered])
		var shadow := Rect2(-TrashKit.shadow_ground_point(thing), table.native_size(TrashKit.shadow(thing)))
		t.check(shadow.has_point(Vector2.ZERO), "%s stands in its shadow (%s)" % [thing, shadow])
		var deep := covered.position.x if String(thing).ends_with("_up") else covered.position.y
		t.check(deep >= -TrashKit.from_the_wall(thing), "%s has its back out of the wall it leans on" % thing)
	for texture in Litter.TEXTURES:
		t.check(table.native_size(texture).x > 0.0, "%s is a picture" % texture)
