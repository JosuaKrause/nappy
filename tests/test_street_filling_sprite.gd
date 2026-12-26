extends RefCounted
## `StreetFillingSprite`: the pieces of one thing that fills a whole street, stood at their feet, lay its picture as one, with the middle
## of the street where the table says, and cast its long shadow once.

const ShadowChildren := preload("res://tests/shadow_children.gd")
const RecordingSceneryDrawer := preload("res://tests/recording_scenery_drawer.gd")

const MIDDLE := Vector2(400.0, 300.0)

func run(t: TestRunner) -> void:
	for runs_up: bool in [true, false]:
		await _test_the_pieces_lay_one_picture(t, StreetFilling.barrier(runs_up, true))
		await _test_the_pieces_lay_one_picture(t, StreetFilling.roadworks(runs_up))
	await _test_the_pieces_lay_one_picture(t, StreetFilling.crane())

func _test_the_pieces_lay_one_picture(t: TestRunner, shown: StreetFilling.Picture) -> void:
	var library := ShadowChildren.library()
	var recorder := RecordingSceneryDrawer.new()
	var sprites: Array[StreetFillingSprite] = []
	for piece in shown.pieces():
		var sprite := StreetFillingSprite.new(shown, piece, sprites.is_empty(), library, recorder)
		sprite.position = MIDDLE + Vector2(0.0, piece.foot())
		t.add_child(sprite)
		sprite.residence().set_resident(true)
		sprites.append(sprite)
	for n in 2:
		await t.get_tree().process_frame
	var corner := MIDDLE - shown.middle()
	var in_place := true
	var shadows := 0
	for sprite in sprites:
		var laid := recorder.shown_on(sprite)
		in_place = in_place and not laid.is_empty()
		for part in laid:
			var rect: Rect2 = part.rect
			var source: Rect2 = part.source
			in_place = in_place and part.texture == library.region(shown.picture()) and (sprite.position + rect.position).is_equal_approx(corner + source.position) \
					and rect.size == (source.size if source.has_area() else Vector2(AtlasTable.baked().native_size(shown.picture())))
		shadows += ShadowChildren.of(sprite).size()
	t.check(in_place, "%s: every one of its %d pieces lies where it is on the picture" % [shown.picture(), sprites.size()])
	t.check(shadows == 1 and library.pictures_asked().has(shown.shadow()), "%s: its shadow is cast once (%d)" % [shown.picture(), shadows])
	for sprite in sprites:
		sprite.free()
