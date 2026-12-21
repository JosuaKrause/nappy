class_name StreetFixturePlan
extends RefCounted
## **Where the street's fixtures stand: a lamp at one corner of every ordinary crossing.** Chosen from the
## city's own seed and fixed for the run, as a building and a street tree are.
##
## **A pure function of `CityMap`, and the map's fixtures are its one reader**
## (`CityFixtures.laid_for()`): the drawing, the ground the day is refused and the masts ask that object.
##
## **An ordinary crossing** is a junction off the main road, whose crossings have their traffic lights, and
## off every precinct, whose paving meets no road. **A corner** takes the lamp where the city has both
## streets beside it, so both walks that end there are painted and no house stands behind the shaft or under
## the arm; a corner with one street or none beside it is a plain stretch of sidewalk along a wall or a lawn.
##
## **It stands between the ends of the two walks**, 6 px behind the edge of each road
## (`FixtureKinds.Row.behind_the_road()`), and turns its arm over one of the two roads. The crown is
## higher than a walker's head and hangs over the road, so what she walks behind is the shaft.
##
## **Its place is tested before it is taken, and no lamp is moved afterwards**: a crossing with no corner
## that passes has none. Alleys' mouths, the ways into a park and the front door lie in the sides of a block,
## two tiles or more from the box's inner corner tile, so a lamp is clear of them by where it stands.

## The four corners of a junction box, as `StreetLattice.corner_rect()` names them.
const _CORNERS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]

## **The lamps at the crossings of `map`**, one to each crossing that has a corner for it, by the rows and
## then the columns of the lattice. None on a map that keeps a scene recipe's own ground
## (`CityMap.has_recipe_dawn_ground()`), where only what the recipe lists stands.
##
## Each crossing rolls on a stream of its own (`fixture_lamp:<city>:<crossing>`), so what one crossing has
## moves no other's lamp.
static func lamps_at_crossings(map: CityMap) -> Array[Fixture]:
	var found: Array[Fixture] = []
	if map.has_recipe_dawn_ground():
		return found
	var walked := _corners_of_the_first_walks(map)
	var count := StreetNetwork.junction_count()
	for y in count.y:
		for x in count.x:
			var junction := Vector2i(x, y)
			if not _is_ordinary(map, junction):
				continue
			var corners := _corners_for_a_lamp(map, junction, walked)
			if corners.is_empty():
				continue
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("fixture_lamp:%d:%s" % [map.city_seed(), junction])
			var corner := corners[rng.randi_range(0, corners.size() - 1)]
			found.append(_lamp_at(map.lattice(), junction, corner, rng.randi_range(0, 1) == 0))
	return found

## Whether `junction` is an ordinary crossing: both streets that meet there are ordinary ones the whole way
## through its box, so neither is the main road and no precinct's paving reaches it (`CityMap.street_kind()`).
static func _is_ordinary(map: CityMap, junction: Vector2i) -> bool:
	var box := map.lattice().box_rect(junction)
	for along: int in [box.position.y, box.end.y - 1]:
		if map.street_kind(true, junction.x, along) != GameEnums.StreetKind.ORDINARY:
			return false
	for along: int in [box.position.x, box.end.x - 1]:
		if map.street_kind(false, junction.y, along) != GameEnums.StreetKind.ORDINARY:
			return false
	return true

## The corners of `junction` a lamp may stand at: the city has both streets beside it, so its
## ground is sidewalk, and her line of the first two days has no sidewalk ending at it (`walked`).
static func _corners_for_a_lamp(map: CityMap, junction: Vector2i, walked: Dictionary) -> Array[Vector2i]:
	var arms := {}
	for segment in map.street_network().at_junction(junction):
		if map.has_street(segment.key()):
			arms[segment.other_end(junction) - junction] = true
	var found: Array[Vector2i] = []
	for corner in _CORNERS:
		if not (arms.has(Vector2i(_outward(corner).x, 0)) and arms.has(Vector2i(0, _outward(corner).y))):
			continue
		var tile := map.grid().tile_at(_place_at(map.lattice(), junction, corner))
		if not walked.has(tile):
			found.append(corner)
	return found

## Every tile of the corners the sidewalks of her first two days' lines end at (`TutorialRoute.corners_of_the_line()`), as
## a set: empty for a map with no tutorial laid.
static func _corners_of_the_first_walks(map: CityMap) -> Dictionary:
	var found := {}
	var walks := TutorialWalks.on(map)
	for walk: DaySpec.TutorialWalk in [DaySpec.TutorialWalk.FIRST, DaySpec.TutorialWalk.SECOND]:
		var route := walks.route_for(walk)
		if route != null:
			found.merge(route.corners_of_the_line())
	return found

## The lamp at `corner` of `junction`, its arm over the road running up where `over_the_road_up` and over the
## one running across where not.
static func _lamp_at(lattice: StreetLattice, junction: Vector2i, corner: Vector2i,
		over_the_road_up: bool) -> Fixture:
	var at := _place_at(lattice, junction, corner)
	var inward := -_outward(corner)
	var facing := Vector2i(inward.x, 0) if over_the_road_up else Vector2i(0, inward.y)
	return Fixture.in_a_crossing(Fixture.Kind.STREET_LAMP, at, lattice.grid().tile_at(at), facing)

## Where the middle of a lamp's foot lies at `corner` of `junction`, in px: its near edges as far behind the
## two roads as its row says.
static func _place_at(lattice: StreetLattice, junction: Vector2i, corner: Vector2i) -> Vector2:
	var lamp := FixtureKinds.of(Fixture.Kind.STREET_LAMP)
	return lattice.curb_corner(junction, corner) \
			+ Vector2(_outward(corner)) * (Vector2.ONE * lamp.behind_the_road() + lamp.foot_half_extents())

## The way out of the box at `corner`, a step on each axis.
static func _outward(corner: Vector2i) -> Vector2i:
	return corner * 2 - Vector2i.ONE
