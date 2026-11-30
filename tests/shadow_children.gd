extends RefCounted
## The shadow nodes (`GroundShadow`) an object holds as children, for a check that an object draws
## its shadow from the shadow page, and that `--polygon-shadows` takes the nodes away. A helper, not
## a suite: the runner loads only `test_*.gd`.

const RecordingAtlas := preload("res://tests/recording_atlas.gd")

## Every shadow node among `owner`'s children.
static func of(owner: Node) -> Array[GroundShadow]:
	var found: Array[GroundShadow] = []
	for child in owner.get_children():
		var shadow := child as GroundShadow
		if shadow != null:
			found.append(shadow)
	return found

## A library that records what it is asked for (`tests/recording_atlas.gd`) and, when `polygons`,
## draws shadows as polygons.
static func library(polygons := false) -> RecordingAtlas:
	var recording := RecordingAtlas.new()
	recording.use_polygon_shadows(polygons)
	return recording
