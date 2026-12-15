extends RefCounted
static func patrol(parent: Node, route: PackedVector2Array) -> Node2D:
	var atlas := AtlasLibrary.new()
	atlas.acquire(EventPictures.ATLAS_GROUP)
	atlas.acquire(GroundShape.SHADOW_GROUP)
	var car := EventInstance.new()
	car.setup(Shipped.rows().by_id("police_patrol"), route[0], route, Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).on(WorldMap.open_ground()) \
			.drawn_from(atlas).hearing(WhereSheIs.nowhere()).drawing_through(EventDrawer.new(atlas)))
	parent.add_child(car)
	return car
