extends RefCounted
## `EventDrawer.paint_faded()`'s refusal: it draws by coordinates on the page, so it takes only a picture
## whose page holds its whole canvas. The refusal itself is a `push_error`, which fails the whole run, so
## what is asked here is the predicate it stands on (`can_paint_faded()`). The atlas is a fake that hands
## out the two pictures a page can hold, whole and cut; that the burning building's smoke, the one picture
## drawn this way, is on its real page whole is `tests/test_building_fire.gd`'s.

## Hands out the picture it is built with, under any name.
class _Pages extends AtlasLibrary:
	var _picture: AtlasTexture

	func _init(picture: AtlasTexture) -> void:
		super()
		_picture = picture

	## Overrides AtlasLibrary.region.
	func region(_name: StringName) -> AtlasTexture:
		return _picture

func run(t: TestRunner) -> void:
	var whole := AtlasTexture.new()
	whole.region = Rect2(0.0, 0.0, 16.0, 8.0)
	t.check(EventDrawer.new(_Pages.new(whole)).can_paint_faded("smoke"),
			"a picture its page holds whole can be painted faded")
	# The same canvas, of which the page holds a part: the rest is the texture's margin.
	var cut := AtlasTexture.new()
	cut.region = Rect2(0.0, 0.0, 6.0, 4.0)
	cut.margin = Rect2(5.0, 2.0, 10.0, 4.0)
	t.check(cut.get_size() == whole.get_size(), "the two are pictures of one size")
	t.check(not EventDrawer.new(_Pages.new(cut)).can_paint_faded("smoke"),
			"a picture its page holds only part of cannot")
