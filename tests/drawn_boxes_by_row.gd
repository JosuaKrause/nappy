class_name DrawnBoxesByRow
extends DrawnBoxes
## A stand-in for the pictures' boxes (`DrawnBoxes`) for a check of where a day asks them: a delivery van's picture is
## a tall box round the place it stands at and a leaf blower is one man on his feet there, and nothing else has a box.
## Tall enough that a van standing well past every spacing below a man is still drawn over him. A helper, not a suite.

## How far down the street from a man the van that covers him stands: past the spacing between any two of the day's
## things, so only the pictures can refuse the pair.
const BELOW := Vector2(0.0, 160.0)

## Overrides DrawnBoxes.vehicle_of.
func vehicle_of(plan: EventPlan, _map: WorldMap) -> DrawnBoxes.Drawn:
	if plan.row_id() != "delivery_van":
		return null
	var at := plan.placed_at()
	return DrawnBoxes.Drawn.new(Rect2(at - Vector2(60.0, 300.0), Vector2(120.0, 320.0)), at.y)

## Overrides DrawnBoxes.people_of.
func people_of(plan: EventPlan, _map: WorldMap) -> Array[DrawnBoxes.Drawn]:
	var found: Array[DrawnBoxes.Drawn] = []
	if plan.row_id() == "leaf_blower":
		var at := plan.placed_at()
		found.append(DrawnBoxes.Drawn.new(Rect2(at - Vector2(10.0, 40.0), Vector2(20.0, 40.0)), at.y))
	return found

## A sidewalk tile of `map` (`StreetMap.full()`) with a street running up and down it, near the map's middle.
static func a_tile(map: CityMap) -> Vector2i:
	var tile := map.size_in_tiles() / 2
	while map.tile_at(tile) != GameEnums.TileType.SIDEWALK or map.tile_at(tile + Vector2i(0, 5)) \
			!= GameEnums.TileType.SIDEWALK:
		tile.x += 1
	return tile

## **What `rules` answers for the two on `a_tile()`**, one of them standing and the other asked: a man put down behind
## a standing van (`man_behind`), a van put down in front of a standing man (`van_in_front`), and the man with the van
## as far up the street instead, which covers nothing (`man_in_front`). True where the rules allow it.
static func answers_of(rules: StreetInvalidation, map: CityMap) -> Dictionary:
	var tile := a_tile(map)
	var man := Shipped.rows().by_id("leaf_blower")
	var van := Shipped.rows().by_id("delivery_van")
	var at := map.tile_to_world(tile)
	var below := map.world_to_tile(at + BELOW)
	var man_here := EventPlan.new(man, at)
	var van_below: Array[EventPlan] = [EventPlan.new(van, at + BELOW)]
	var van_above: Array[EventPlan] = [EventPlan.new(van, at - BELOW)]
	var man_standing: Array[EventPlan] = [man_here]
	return {
		"man_behind": rules.room(EventPlan.new(man, at), GameEnums.BlockerRole.WALL, tile, van_below,
				van_below) > -INF,
		"van_in_front": rules.room(EventPlan.new(van, at + BELOW), GameEnums.BlockerRole.WALL, below,
				man_standing, man_standing) > -INF,
		"man_in_front": rules.room(EventPlan.new(man, at), GameEnums.BlockerRole.WALL, tile, van_above,
				van_above) > -INF,
	}
