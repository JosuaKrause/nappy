extends GroundShadow
## A shadow node that remembers what it was last cast, the ovals or the rendered picture, handed to an
## object the way the real one is (`RecordingEventDrawer.shadow_under()`, `WalkerFigure.cast_on()`), so a
## check reads which shadow an object put down without reading what the object holds. It draws as
## the real one does. A helper, not a suite: the runner loads only `test_*.gd`.

## The ovals collected since the cast began.
var _collected: Array[Rect2] = []
## The ovals of the last cast that was ended, and how many casts have ended.
var _shown: Array[Rect2] = []
var _casts := 0
## The rendered picture last cast and where, no name once ovals are cast.
var _cast_picture: StringName = &""
var _cast_at := Vector2.ZERO

## Overrides GroundShadow.begin_cast.
func begin_cast() -> void:
	_collected = []
	super()

## Overrides GroundShadow.cast_more.
func cast_more(ovals: Array[Rect2]) -> void:
	_collected.append_array(ovals)
	super(ovals)

## Overrides GroundShadow.end_cast.
func end_cast() -> void:
	_shown = _collected
	_cast_picture = &""
	_casts += 1
	super()

## Overrides GroundShadow.cast_picture.
func cast_picture(picture: StringName, at: Vector2) -> void:
	_shown = []
	_cast_picture = picture
	_cast_at = at
	super(picture, at)

## The rendered picture this shadow was last cast, or no name if it was cast ovals.
func picture() -> StringName:
	return _cast_picture

## The ground the picture's canvas covers, in the object's own frame.
func picture_box() -> Rect2:
	return Rect2(_cast_at, AtlasTable.baked().native_size(_cast_picture))

## Where the middle of the picture's dark ground lies, in the object's own frame, read off the pixels
## the bake put on the shadow page: west and south of the object for a shadow falling that way.
func picture_middle() -> Vector2:
	var atlas := AtlasLibrary.new()
	atlas.acquire(GroundShape.SHADOW_GROUP)
	var region := atlas.region(_cast_picture)
	var pixels := region.atlas.get_image().get_region(Rect2i(region.region))
	atlas.release(GroundShape.SHADOW_GROUP)
	var sum := Vector2.ZERO
	var dark := 0.0
	for y in pixels.get_height():
		for x in pixels.get_width():
			var covered := pixels.get_pixel(x, y).a
			sum += (Vector2(x, y) + Vector2(0.5, 0.5)) * covered
			dark += covered
	return _cast_at + sum / dark

## The ovals this shadow was last cast.
func shown() -> Array[Rect2]:
	return _shown

## How many casts have been ended: one per draw of the object that casts it.
func casts() -> int:
	return _casts
