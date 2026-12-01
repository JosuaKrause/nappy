extends GroundShadow
## A shadow node that remembers the ovals it was last cast, handed to an object through the drawer
## it builds its shadow with (`RecordingEventDrawer.shadow_under()`) the way the real one is, so a
## check reads which ovals an object put down without reading what the object holds. It draws as
## the real one does. A helper, not a suite: the runner loads only `test_*.gd`.

## The ovals collected since the cast began.
var _collected: Array[Rect2] = []
## The ovals of the last cast that was ended, and how many casts have ended.
var _shown: Array[Rect2] = []
var _casts := 0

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
	_casts += 1
	super()

## The ovals this shadow was last cast.
func shown() -> Array[Rect2]:
	return _shown

## How many casts have been ended: one per draw of the object that casts it.
func casts() -> int:
	return _casts
