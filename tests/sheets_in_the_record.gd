extends PosterArt
## A poster art that makes no picture: it hands back a blank one for each sheet a front asks it for,
## so a front that draws through a recording drawer (`tests/recording_front_drawer.gd`) needs no page.
## The drawer is told where the front hangs each sheet as it is told of every other picture, so one
## record holds the order of everything the front drew: what lies under a sheet and what over it. A
## helper, not a suite: the runner loads only `test_*.gd`.

const RecordingFrontDrawer := preload("res://tests/recording_front_drawer.gd")
const FrontReads := preload("res://tests/front_reads.gd")
## This script, to make one from its own static functions.
const _Self := preload("res://tests/sheets_in_the_record.gd")

## What a sheet is written in the record as.
const SHEET := RecordingFrontDrawer.SHEET

var _blank: ImageTexture

func _init() -> void:
	_blank = ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8))

## Hands `building`, watched through a recording drawer (`FrontReads`), an art of blank sheets.
static func record_the_sheets_of(building: Building) -> void:
	building.use_poster_art(_Self.new())

## The entries of the last time `building` drew its own canvas, in order: its pictures as the
## recording drawer holds them, and each sheet as an entry whose picture is `SHEET`. A front can be
## drawn twice in one frame (a redraw asked for on a physics tick and another on the frame's own
## process), so the last pass is read from the last time the front's first picture was painted:
## a pass paints every wall cell once, the first one first.
static func drawn(building: Building) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry in FrontReads.look(building).drawer.shown():
		if entry.canvas == building:
			found.append(entry)
	if found.is_empty():
		return found
	var opening: Dictionary = found[0]
	var start := 0
	for i in range(found.size() - 1, 0, -1):
		var entry: Dictionary = found[i]
		if entry.picture == opening.picture and entry.at == opening.at \
				and entry.colour == opening.colour and not entry.standing:
			start = i
			break
	var last: Array[Dictionary] = []
	last.assign(found.slice(start))
	return last

## Whether `picture` is one a front sprays a tag of the resistance with.
static func is_a_tag(picture: StringName) -> bool:
	for layers: Array in Building.GRAFFITI_LAYERS.values():
		if layers.has(picture):
			return true
	return false

## Where the tag `building` drew in column `col` lies against its sheets: `"under"` when both its
## paints come before every sheet, `"over"` when after, `"none"` when no tag was painted there and
## `"no sheet"` when no sheet was drawn to tell by, else `"mixed"`. A tag's column is read off where
## it was painted, its shift being under half a cell.
static func tag_against_sheets(building: Building, col: int) -> String:
	var drawn := drawn(building)
	var left := -building.columns() * Building.TILE * 0.5
	var tags: Array[int] = []
	var sheets: Array[int] = []
	for i in drawn.size():
		var picture: StringName = drawn[i].picture
		var at: Vector2 = drawn[i].at
		if picture == SHEET:
			sheets.append(i)
		elif is_a_tag(picture) and roundi((at.x - left) / Building.TILE) == col:
			tags.append(i)
	if tags.is_empty():
		return "none"
	if sheets.is_empty():
		return "no sheet"
	if tags[-1] < sheets[0]:
		return "under"
	if tags[0] > sheets[-1]:
		return "over"
	return "mixed"

## The column of `building` whose front is `tile` on `map`.
static func column_of(building: Building, map: CityMap, tile: Vector2i) -> int:
	var left := building.global_position.x - building.columns() * Building.TILE * 0.5
	return floori((map.tile_to_world(tile).x - left) / Building.TILE)

## Overrides PosterArt.texture_for.
func texture_for(_atlas: AtlasLibrary, _kind: int, _tear: int, _neighbor_taken: bool) -> Texture2D:
	return _blank
