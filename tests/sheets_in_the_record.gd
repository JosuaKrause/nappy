extends RefCounted
## What a front that draws through a recording drawer (`tests/recording_front_drawer.gd`) pasted and sprayed on its
## ground floor, read off its parts: which are tags of the resistance, and whether a tag lies over the sheet at its
## place or beneath it. A helper, not a suite: the runner loads only `test_*.gd`.

const FrontReads := preload("res://tests/front_reads.gd")

## The entries of the last time `building` drew its own canvas, in order, as the recording drawer holds them. A front
## can be drawn twice in one frame (a redraw asked for on a physics tick and another on the frame's own
## process), so the last pass is read from the last time the front's first picture was painted:
## a pass paints every part once, the first one first.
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
	return String(picture).get_file().begins_with("sign_")

## Whether `picture` is a sheet, whole or torn.
static func is_a_sheet(picture: StringName) -> bool:
	return String(picture).get_file().begins_with("poster_")

## Where the tag `building` drew over tile column `col` lies against the sheet there: `"under"` when all its
## paint comes before every sheet, `"over"` when after, `"none"` when no tag was painted there and
## `"no sheet"` when no sheet was drawn to tell by, else `"mixed"`.
static func tag_against_sheets(building: Building, col: int) -> String:
	var place := INF
	for there in building.sheet_places():
		if there.column() == col:
			place = there.at().x - building.columns() * Building.TILE * 0.5
	var drawn := drawn(building)
	var tags: Array[int] = []
	var sheets: Array[int] = []
	for i in drawn.size():
		var picture: StringName = drawn[i].picture
		var at: Vector2 = drawn[i].at
		if is_a_sheet(picture) and absf(at.x - place) <= absf(PosterArt.UNDER_OFFSET.x):
			sheets.append(i)
		elif is_a_tag(picture) and absf(at.x - place) <= GraffitiPlaces.MOST_SHIFT:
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
