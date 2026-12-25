class_name QuayRail
extends ScenerySprite
## The guard rail along the southern bulkhead, the sea wall the city's south side ends at: one run of
## the modelled rail (`art/illustrated/city-edge/quay_rail.png`) laid end to end eastward from the node's origin, a segment a bulkhead
## cell, its posts standing on the seaward edge of the wall's coping (`FOOT_BELOW_EDGE`).
##
## **It changes nothing about the route decision.** It stands in the bulkhead row, outside the map,
## where no tile, route or event reaches: it has no body and no `GameEnums.TileType`, and `CityMap`
## is untouched. What stops her at the edge is the boundary wall `City._spawn_boundary()` puts
## there; the rail is what makes that wall something she can see.
##
## **In the y-sorted entities, sorted on its posts' foot**, because the coping is the top of the
## bulkhead row, so the rail rises from it over the last row of the promenade in the picture: a
## walker standing on that row is behind the rail, and drawn behind it, as the lanterns standing in
## its line sort. The node's origin is the run's west end on the posts' foot line, south of every
## pixel anybody can stand on, so the rail sorts in front of every walker whose picture it meets.
## The city lays one run each side of the bridge, and the last piece of a run is cut where the run ends, so the rail
## goes up to the stone the bridge comes ashore on.
##
## **One node a run, resident as a whole**, so it is never partly drawn: its residency bounds are its
## whole length (`_scenery_bounds()`), as the bridge deck's are, and the rail is drawn end to end
## or not at all.

## The region name on the `city_edge` atlas group.
const RAIL := &"illustrated/city-edge/quay_rail"
## The atlas group the segment is on, acquired on entering the tree and released on leaving it.
const ATLAS_GROUP := CityEdge.GROUP
## How far south of the map's edge the posts' foot stands, in px: the coping's seaward edge, the
## coping being the sea wall's rows 0 to 6. The lanterns' plinths
## stand on the same line (`QuayLantern.ANCHOR_BELOW_EDGE`). The picture and this number describe
## one line.
const FOOT_BELOW_EDGE := 4.5
## How far below the segment picture's top edge the posts' foot is, in px.
const FOOT_IN_PICTURE := 25.0

## How far the run reaches east of the origin, in px.
var _length := 0.0
## The baked atlas pages the segment is drawn from (`AtlasLibrary`), handed by the city.
var _atlas: AtlasLibrary = null
var _drawer: SceneryDrawer = null

## Dresses the run before it is added: `length` px of rail drawn from `library` through `drawer`.
func dress(library: AtlasLibrary, drawer: SceneryDrawer, length: float) -> void:
	_atlas = library
	_drawer = drawer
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
	for segment in ceili(_length / extent.x):
		var from := extent.x * segment
		var shown := Vector2(minf(extent.x, _length - from), extent.y)
		_drawer.draw(self, texture, Rect2(Vector2(from, -FOOT_IN_PICTURE), shown), Rect2(Vector2.ZERO, shown))

## The run's own stretch for the residency test, in place of the 512px square every other
## structure uses: a tile's height from the picture's top edge, which holds the whole picture, along
## the run's whole length.
##
## Overrides ScenerySprite._scenery_bounds.
func _scenery_bounds() -> Rect2:
	return Rect2(global_position - Vector2(0.0, FOOT_IN_PICTURE),
			Vector2(_length, Tuning.TILE_SIZE))
