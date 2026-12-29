extends RefCounted
## `TrashKit`, the table of the garbage's pictures, held to the pictures: that each sack's and heap's ground point and the
## ground it covers lie on its picture and its shadow, and that no picture of what leans on a house's front reaches a sheet
## that hangs there or over a way in beside it.

const THINGS: Array[StringName] = [&"sack_a", &"sack_b", &"sack_torn", &"sacks_two", &"heap_small_across", &"heap_small_up",
		&"heap_boards_across", &"heap_boards_up", &"heap_large_across", &"heap_large_up"]

func run(t: TestRunner) -> void:
	var table := AtlasTable.baked()
	for thing in THINGS:
		var picture := Rect2(-TrashKit.ground_point(thing), table.native_size(TrashKit.picture(thing)))
		var covered := TrashKit.covers(thing)
		t.check(picture.size.x > 0.0 and picture.position.x <= covered.position.x and picture.end.x >= covered.end.x,
				"%s covers the ground its picture stands on (%s, %s)" % [thing, picture, covered])
		t.check(TrashKit.picture_box(thing) == picture, "%s's picture is as large as the table says" % thing)
		var shadow := Rect2(-TrashKit.shadow_ground_point(thing), table.native_size(TrashKit.shadow(thing)))
		t.check(shadow.has_point(Vector2.ZERO), "%s stands in its shadow (%s)" % [thing, shadow])
		for rect in TrashKit.solid(thing):
			t.check(covered.encloses(rect), "%s stops her nowhere but on the ground it covers (%s, %s)" % [thing, covered, rect])
		var deep := covered.position.x if String(thing).ends_with("_up") else covered.position.y
		t.check(deep >= -TrashKit.from_the_wall(thing), "%s has its back out of the wall it leans on" % thing)
	for texture in Litter.TEXTURES:
		t.check(table.native_size(texture).x > 0.0, "%s is a picture" % texture)
	_test_none_reaches_a_sheet_or_a_way_in(t)

## How far up the front a sheet's paper begins is read off its picture, at the lowest place one hangs, an open shop's glass.
func _test_none_reaches_a_sheet_or_a_way_in(t: TestRunner) -> void:
	var lowest := 0.0
	for place in CityKit.shop(CityKit.Goods.values()[0] as CityKit.Goods, CityKit.Trade.AWNING).sheet_places():
		lowest = maxf(lowest, place.y)
	t.check(lowest > 0.0, "a sheet on the glass hangs lower than one on the wall")
	var paper := INF
	for kind: PosterArt.Kind in PosterArt.Kind.values():
		var sheet := PosterArt.part_for(kind, PosterState.INTACT, false)
		paper = minf(paper, sheet.ground_point().y - _ink(sheet.picture()).end.y - lowest)
	for thing in THINGS:
		if String(thing).ends_with("_up"):
			continue
		var drawn := _ink(TrashKit.picture(thing))
		drawn.position -= TrashKit.ground_point(thing)
		t.check(-drawn.position.y - TrashKit.from_the_wall(thing) <= paper,
				"%s ends below a sheet on the wall behind it (%s of %s px)" % [thing, -drawn.position.y - TrashKit.from_the_wall(thing), paper])
		t.check(TrashKit.covers(thing).grow(TakenGround.CLEAR).encloses(Rect2(drawn.position.x, 0.0, drawn.size.x, 0.0)),
				"%s is no wider than the ground it keeps free" % thing)

## The part of the picture `name` that is not empty.
func _ink(name: StringName) -> Rect2:
	return Rect2(Image.load_from_file(ProjectSettings.globalize_path("res://art/%s.png" % name)).get_used_rect())
