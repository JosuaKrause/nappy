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
## Whether a picture was cast since the cast began, which is then the shadow when it ends.
var _pictures_now := false

## Overrides GroundShadow.begin_cast.
func begin_cast() -> void:
	_collected = []
	_pictures_now = false
	super()

## Overrides GroundShadow.cast_more.
func cast_more(ovals: Array[Rect2]) -> void:
	_collected.append_array(ovals)
	super(ovals)

## Overrides GroundShadow.end_cast.
func end_cast() -> void:
	if not _pictures_now:
		_shown = _collected
		_cast_picture = &""
	_casts += 1
	super()

## Overrides GroundShadow.cast_picture.
func cast_picture(picture: StringName, at: Vector2) -> void:
	_shown = []
	_pictures_now = true
	_cast_picture = picture
	_cast_at = at
	super(picture, at)

## The rendered picture this shadow was last cast, or no name if it was cast ovals.
func picture() -> StringName:
	return _cast_picture

## The ground the picture's canvas covers, in the object's own frame.
func picture_box() -> Rect2:
	return Rect2(_cast_at, AtlasTable.baked().native_size(_cast_picture))

## The middle of every pixel of the picture that is at least half in the shadow, in the object's own
## frame, read off the pixels the bake put on the shadow page.
func dark_ground() -> Array[Vector2]:
	var atlas := AtlasLibrary.new()
	atlas.acquire(GroundShape.SHADOW_GROUP)
	var region := atlas.region(_cast_picture)
	var pixels := region.atlas.get_image().get_region(Rect2i(region.region))
	atlas.release(GroundShape.SHADOW_GROUP)
	var dark: Array[Vector2] = []
	for y in pixels.get_height():
		for x in pixels.get_width():
			if pixels.get_pixel(x, y).a >= 0.5:
				dark.append(_cast_at + Vector2(x, y) + Vector2(0.5, 0.5))
	return dark

## The middle of `dark_ground()`: west and south of the object for a shadow falling that way.
func picture_middle() -> Vector2:
	var dark := dark_ground()
	var sum := Vector2.ZERO
	for at in dark:
		sum += at
	return sum / dark.size()

## The ovals this shadow was last cast.
func shown() -> Array[Rect2]:
	return _shown

## How many casts have been ended: one per draw of the object that casts it.
func casts() -> int:
	return _casts
