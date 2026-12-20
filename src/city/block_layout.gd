class_name BlockLayout
extends RefCounted
## The fixed geometry of one block: which rects were carved out of it at generation.
##
## Separating this from `BlockPurpose` is what lets a block change what it *is* without
## changing what it *looks like the shape of*. The layout is decided once, from the run
## seed; the purpose decides only which ground goes in the open rect. Repainting a block on
## a later day therefore re-rolls nothing — the same court is a court on day 1 and churned
## mud on day 12, in the same place, the same size.
##
## Empty rects mean "this block has none of that".

## What stands at a quiet square's centre (`_monument_kind`): nothing, a statue or a fountain.
enum Monument { NONE, STATUE, FOUNTAIN }

## The block's open ground: the whole lot for a park, a forest or a quiet square; the court
## for a courtyard block; empty for a plain built one. This is the rect whose tile type
## follows the purpose.
var _open_rect := Rect2i()
## The playground inside a park. Only a park has one, and it goes with the park: a
## requisitioned park has no swings in it.
var _playground := Rect2i()
## The market plaza carved out of a commercial block. Stays whatever happens to the block —
## paving does not care who is in charge.
var _square := Rect2i()
## The through-alley, if this block has one.
var _alley := Rect2i()
## The archways from a courtyard out to the streets, in the order they were cut (the first is the one
## every court has). A court with no way in is a hole in the map, which is exactly what the first
## version of this was — the connectivity check caught it on every seed. Each is paved as an alley on
## purpose: reaching hidden calm costs a few seconds of somewhere you would rather not be.
var _passages: Array[Rect2i] = []
## The footing of the statue or the fountain at a quiet square's centre: the tiles its base stands
## on, solid for the whole run (`CityMap.index_posts()` records them with the precincts' posts).
## Only a quiet square has one, and it stays when the square is requisitioned: the lattice is fixed,
## and no purpose change moves a walkable tile.
var _monument := Rect2i()
## Which of the two stands on `_monument`; `Monument.NONE` where the block has no footing.
var _monument_kind := Monument.NONE

## The same carves as a layout of its own (`CityMap.copy()`).
func copy() -> BlockLayout:
	var twin := BlockLayout.new()
	twin._open_rect = _open_rect
	twin._playground = _playground
	twin._square = _square
	twin._alley = _alley
	twin._passages = _passages.duplicate()
	twin._monument = _monument
	twin._monument_kind = _monument_kind
	return twin

## The block's open ground (`_open_rect`), empty for a plain built block.
func open_ground() -> Rect2i:
	return _open_rect

## Whether the block has open ground.
func has_open_ground() -> bool:
	return _has(_open_rect)

## Carves the block's open ground out of it at generation.
func carve_open_ground(rect: Rect2i) -> void:
	_open_rect = rect

## The playground inside a park (`_playground`), empty on any other block.
func playground_rect() -> Rect2i:
	return _playground

## Whether the block has a playground.
func has_playground() -> bool:
	return _has(_playground)

## Carves the playground out of the park at generation.
func carve_playground(rect: Rect2i) -> void:
	_playground = rect

## The market plaza of a commercial block (`_square`), empty on any other block.
func square_rect() -> Rect2i:
	return _square

## Whether the block has a plaza.
func has_square() -> bool:
	return _has(_square)

## Carves the plaza out of the block at generation.
func carve_square(rect: Rect2i) -> void:
	_square = rect

## The through-alley (`_alley`), empty on a block with none.
func alley_rect() -> Rect2i:
	return _alley

## Whether the block has a through-alley.
func has_alley() -> bool:
	return _has(_alley)

## Carves the through-alley out of the block at generation.
func carve_alley(rect: Rect2i) -> void:
	_alley = rect

## The archways from a courtyard to the streets (`_passages`), in the order they were cut: empty on a
## block with none, one rect on a court with one way in and two on a court with two. Every reader of a
## court's ways in asks this list, never for "the" archway.
func passage_rects() -> Array[Rect2i]:
	return _passages.duplicate()

## Carves one more archway out of the block at generation.
func carve_passage(rect: Rect2i) -> void:
	_passages.append(rect)

## The footing of the statue or the fountain at a quiet square's centre (`_monument`), empty on any
## other block.
func monument_rect() -> Rect2i:
	return _monument

## Whether the block has a statue or a fountain.
func has_monument() -> bool:
	return _has(_monument)

## Which of the two stands on the footing (`_monument_kind`), `Monument.NONE` where there is none.
func monument() -> Monument:
	return _monument_kind

## Carves the footing of `kind` out of the quiet square at generation.
func carve_monument(rect: Rect2i, kind: Monument) -> void:
	_monument = rect
	_monument_kind = kind

## The carves by name, each a tile rect, empty where the block has none: `open_rect`, `playground`,
## `square`, `alley`, `passage` (the court's first archway) and `monument`, with `monument_kind` the
## `Monument` standing on the last, and `more_passages` (a list of rects) the archways after the first,
## named only where the court has more than one. What an authored scene saves of the block
## (`CityMap.capture()`) and `restored()` makes the same layout from.
func capture() -> Dictionary:
	var carves := {"open_rect": _open_rect, "playground": _playground, "square": _square,
			"alley": _alley, "passage": _passages[0] if not _passages.is_empty() else Rect2i(),
			"monument": _monument, "monument_kind": _monument_kind}
	if _passages.size() > 1:
		carves["more_passages"] = _passages.slice(1)
	return carves

## The layout `carves` describes, as `capture()` names them. A saved scene from before the squares had
## monuments names no `monument`, and its layout has none.
static func restored(carves: Dictionary) -> BlockLayout:
	var layout := BlockLayout.new()
	layout._open_rect = carves["open_rect"]
	layout._playground = carves["playground"]
	layout._square = carves["square"]
	layout._alley = carves["alley"]
	var first: Rect2i = carves["passage"]
	if _has(first):
		layout._passages.append(first)
	var more: Array = carves.get("more_passages", [])
	for rect: Rect2i in more:
		layout._passages.append(rect)
	layout._monument = carves.get("monument", Rect2i())
	layout._monument_kind = int(carves.get("monument_kind", Monument.NONE)) as Monument
	return layout

## Whether `rect` is a carve at all: an empty rect means the block has none of that.
static func _has(rect: Rect2i) -> bool:
	return rect.size.x > 0 and rect.size.y > 0
