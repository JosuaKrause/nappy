class_name QuayRail
extends ScenerySprite
## The guard rail along the southern bulkhead, the sea wall the city's south side ends at: one run of
## `art/props/quay_rail.svg` laid end to end eastward from the node's origin, a segment a bulkhead
## cell, registered on the bulkhead row so each post stands on the coping's seaward edge.
##
## **It changes nothing about the route decision.** It stands in the bulkhead row, outside the map,
## where no tile, route or event reaches: it has no body and no `GameEnums.TileType`, and `CityMap`
## is untouched. What stops her at the edge is the boundary wall `City._spawn_boundary()` puts
## there; the rail is what makes that wall something she can see.
##
## **Under the entities, as the bridge deck is**, because the whole rail is drawn inside the
## bulkhead row, south of every pixel anybody can stand on, so no walker's picture ever meets it.
## The city lays one run each side of the bridge, so the rail stops where the deck's own parapet
## takes over.
##
## **One node a run, resident as a whole**, so it is never partly drawn: its residency bounds are its
## whole length (`_scenery_bounds()`), as the bridge deck's are, and the rail is drawn end to end
## or not at all.

## The region name on the `street_kit` atlas group.
const RAIL := &"props/quay_rail"
## The atlas group the segment is on, acquired on entering the tree and released on leaving it.
const ATLAS_GROUP := &"street_kit"

## How far the run reaches east of the origin, in px; a whole number of bulkhead cells.
var _length := 0.0
## The baked atlas pages the segment is drawn from (`AtlasLibrary`), handed by the city.
var _atlas: AtlasLibrary = null

## Dresses the run before it is added: `length` px of rail drawn from `library`.
func dress(library: AtlasLibrary, length: float) -> void:
	_atlas = library
	_length = length

func _enter_tree() -> void:
	_atlas.acquire(ATLAS_GROUP)

func _exit_tree() -> void:
	_atlas.release(ATLAS_GROUP)

func _draw() -> void:
	if not residence().is_resident():
		return
	var texture := _atlas.region(RAIL)
	var extent := texture.get_size()
	for segment in int(ceil(_length / extent.x)):
		draw_texture_rect(texture, Rect2(Vector2(extent.x * segment, 0.0), extent), false)

## The run's own stretch for the residency test, in place of the 512px square every other
## structure uses: the bulkhead row it is drawn in, along its whole length.
##
## Overrides ScenerySprite._scenery_bounds.
func _scenery_bounds() -> Rect2:
	return Rect2(global_position, Vector2(_length, Tuning.TILE_SIZE))
