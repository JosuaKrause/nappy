class_name QuayLantern
extends ScenerySprite
## A lantern on the southern bulkhead, standing in the line of the guard rail (`QuayRail`) in place
## of one of its posts: `art/props/quay_lantern.svg`, upright in the city's 2.5D projection, drawn
## with its anchor (the picture's bottom centre) on the node's origin.
##
## **It changes nothing about the route decision.** It stands in the bulkhead row, outside the map,
## where no tile, route or event reaches: it has no body and no `GameEnums.TileType`, and `CityMap`
## is untouched.
##
## **In the y-sorted entities, anchored on its foot**, because a lantern rises well above the
## bulkhead, over the promenade behind it in the picture. Its foot is south of every pixel anybody
## can stand on, so it sorts in front of every walker whose picture it overlaps, as something nearer
## the viewer does.

## The region name on the `street_kit` atlas group.
const LANTERN := &"props/quay_lantern"
## The atlas group the lantern is on, acquired on entering the tree and released on leaving it.
const ATLAS_GROUP := &"street_kit"
## How far south of the map's edge the picture's bottom edge stands, in px: the plinth's foot sits
## 2px above that edge (`quay_lantern.svg`), on the rail posts' foot line, the seaward edge of the
## sea wall's coping (`QuayRail.FOOT_BELOW_EDGE`). Its anchor is 2px south of the rail's, so a
## lantern sorts in front of the rail it stands in.
const ANCHOR_BELOW_EDGE := QuayRail.FOOT_BELOW_EDGE + 2.0

## The baked atlas pages the lantern is drawn from (`AtlasLibrary`), handed by the city.
var _atlas: AtlasLibrary = null

## Dresses the lantern before it is added: drawn from `library`.
func dress(library: AtlasLibrary) -> void:
	_atlas = library

func _enter_tree() -> void:
	_atlas.acquire(ATLAS_GROUP)

func _exit_tree() -> void:
	_atlas.release(ATLAS_GROUP)

func _draw() -> void:
	if not residence().is_resident():
		return
	var texture := _atlas.region(LANTERN)
	var extent := texture.get_size()
	draw_texture_rect(texture, Rect2(Vector2(-extent.x * 0.5, -extent.y), extent), false)
