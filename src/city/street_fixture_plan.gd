class_name StreetFixturePlan
extends RefCounted
## **Where the street's fixtures stand: every lamp, light and spot of the city.** Chosen from the
## city's own seed and fixed for the run, as a building and a street tree are.
##
## **A pure function of `CityMap`, and the map's fixtures are its one reader**
## (`CityFixtures.laid_for()`): the drawing, the ground the day is refused and the masts ask that object.
##
## **Each comes after what it keeps off** (`laid_on()`): the traffic lights, which stand already, the lights for people
## on foot, the crossings' lamps, the main road's lamps, the spots (`StreetSpots`) and last the lamps of the sides
## with no tree and no spot.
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
## The kinds that stand by the crossings and the trees, whose places ask nothing of what stands along the sides.
const _AT_A_CROSSING: Array[Fixture.Kind] = [Fixture.Kind.STREET_TREE, Fixture.Kind.STREET_LAMP,
		Fixture.Kind.TRAFFIC_LIGHT, Fixture.Kind.WALK_LIGHT]
## The share of the sides with no tree and no spot that have a lamp.
const _SHARE_WITH_A_LAMP := 0.25
## The tile of a side its lamp stands in, counted from the end it rolls, and the most it is shifted along it, in px.
const _LAMPS_TILE := 4
const _MOST_SHIFT := 6

## **Every fixture of `map` of one of `kinds`** but the street trees, which are `planted`. What stands where does not
## follow from `kinds`: one left out leaves its places empty. None on a map that keeps a scene recipe's own ground
## (`CityMap.has_recipe_dawn_ground()`), where only what the recipe lists stands.
static func laid_on(map: CityMap, planted: Array[Fixture], kinds: Array[Fixture.Kind]) -> Array[Fixture]:
	var found: Array[Fixture] = []
	if map.has_recipe_dawn_ground():
		return found
	if kinds.has(Fixture.Kind.STREET_LAMP):
		found.append_array(_lamps_at_crossings(map))
	if kinds.has(Fixture.Kind.TRAFFIC_LIGHT):
		found.append_array(_traffic_lights(map))
	if kinds.has(Fixture.Kind.WALK_LIGHT):
		found.append_array(_walk_lights(map))
	if kinds.any(func(kind: Fixture.Kind) -> bool: return not _AT_A_CROSSING.has(kind)):
		found.append_array(_along_the_sides(map, planted).filter(func(fixture: Fixture) -> bool:
			return kinds.has(fixture.kind())))
	return found

## Everything along the sides: the main road's lamps, the spots and the sides' lamps.
static func _along_the_sides(map: CityMap, planted: Array[Fixture]) -> Array[Fixture]:
	var found: Array[Fixture] = []
	var opened := StreetSpots.openings(map)
	for side in _sides(map, GameEnums.StreetKind.MAIN):
		_add_a_lamp(map, side, 1.0, opened, found)
	var taken := {}
	for tree in planted:
		var street := map.lattice().streets(tree.street().z == 1)
		var offset := street.offset_at(tree.tile().x if tree.street().z == 1 else tree.tile().y)
		taken[Vector4i(tree.street().x, tree.street().y, tree.street().z, offset)] = true
	var sides := _sides(map, GameEnums.StreetKind.ORDINARY)
	var lessons := _lesson_streets(map)
	var spots := StreetSpots.laid_on(map, sides.filter(func(side: StreetSide) -> bool:
		return not lessons.has(side.street())), taken)
	for fixture in spots:
		taken[fixture.side().identity()] = true
	found.append_array(spots)
	for side in sides:
		if not taken.has(side.identity()):
			_add_a_lamp(map, side, _SHARE_WITH_A_LAMP, opened, found)
	return found

## Both sides of every street of `map` that is of `kind` from end to end and has a sidewalk on each side, but her own.
static func _sides(map: CityMap, kind: GameEnums.StreetKind) -> Array[StreetSide]:
	var home := map.home_tile_rect()
	var her_own: StreetNetwork.Segment = map.street_network().segment_containing(
			Vector2i(home.position.x, home.end.y)) if home.has_area() else null
	var found: Array[StreetSide] = []
	for segment in map.street_segments():
		if segment == her_own:
			continue
		var both: Array[StreetSide] = []
		for lane in segment.section().curb_lanes():
			var side := StreetSide.new(map.lattice(), segment.key(), lane)
			var ends: Array[Vector2i] = [side.tiles().position, side.tiles().end - Vector2i.ONE]
			if ends.all(func(tile: Vector2i) -> bool: return map.street_kind_at(side.runs_up(), tile) == kind) \
					and map.rect_tiles(side.tiles()).all(func(tile: Vector2i) -> bool:
						return map.tile_at(tile) == GameEnums.TileType.SIDEWALK):
				both.append(side)
		if both.size() == segment.section().curb_lanes().size():
			found.append_array(both)
	return found

## The keys of the lesson streets of her first two walks, as a set: a lesson stands on the tiles of its slot and is not
## placed when none takes it (`DawnTutorial`), so neither side of its street has a spot.
static func _lesson_streets(map: CityMap) -> Dictionary:
	var found := {}
	if map.tutorial_ground() != null:
		for walk in map.tutorial_ground().walks():
			for key in walk.lesson_street_keys():
				found[key] = true
	return found

## The heads of the main road's traffic lights, where the signals say they stand (`TrafficSignals.heads()`).
static func _traffic_lights(map: CityMap) -> Array[Fixture]:
	var found: Array[Fixture] = []
	for head in TrafficSignals.new(map).heads():
		var segment := map.street_network().segment_containing(map.world_to_tile(head.place()))
		if segment == null:
			continue
		var into := map.lattice().offsets_at(map.world_to_tile(head.place()))
		var side := StreetSide.new(map.lattice(), segment.key(), into.y if segment.horizontal else into.x)
		var size := FixtureKinds.of(Fixture.Kind.TRAFFIC_LIGHT).foot(side.runs_up())
		found.append(Fixture.on_a_side(Fixture.Kind.TRAFFIC_LIGHT, Rect2(head.place() - size * 0.5, size), side,
				-Vector2i(head.heading())))
	return found

## **The lights for people on foot**, one at each end of the two walks over the main road, each at its corner between
## the walk and the road it is beside, turned toward whoever comes over the main road to it.
static func _walk_lights(map: CityMap) -> Array[Fixture]:
	var found: Array[Fixture] = []
	var signals := TrafficSignals.new(map)
	for y in StreetNetwork.junction_count().y:
		var junction := Vector2i(map.main_road_corridor(), y)
		if not signals.has_lights(junction):
			continue
		for corner in _CORNERS:
			var at := _place_at(map.lattice(), junction, corner, Fixture.Kind.WALK_LIGHT)
			var tile := map.world_to_tile(at)
			if map.tile_at(tile) == GameEnums.TileType.SIDEWALK:
				found.append(Fixture.in_a_crossing(Fixture.Kind.WALK_LIGHT, at, tile,
						Vector2i(-_outward(corner).x, 0)))
	return found

## Adds to `found` the lamp of `side`, which has one with the chance `share`, in the fourth tile from an end that
## passes, its arm over the road.
static func _add_a_lamp(map: CityMap, side: StreetSide, share: float, opened: Array[Rect2i],
		found: Array[Fixture]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("fixture_side_lamp:%d:%s:%d" % [map.city_seed(), side.street(), side.lane()])
	if rng.randf() >= share:
		return
	var row := FixtureKinds.of(Fixture.Kind.SIDE_LAMP)
	var size := row.foot(side.runs_up())
	var long := size.y if side.runs_up() else size.x
	var ends: Array[Rect2] = []
	for far: bool in [false, true]:
		var tile := side.stretch(far, _LAMPS_TILE, 1)
		if StreetSpots.is_clear(side, tile, 0.0, opened):
			ends.append(tile)
	if ends.is_empty():
		return
	var in_tile := ends[rng.randi_range(0, ends.size() - 1)]
	var low := in_tile.position.y if side.runs_up() else in_tile.position.x
	var high := in_tile.end.y if side.runs_up() else in_tile.end.x
	var shift := float(rng.randi_range(0, _MOST_SHIFT))
	var is_the_far_end := in_tile == side.stretch(true, _LAMPS_TILE, 1)
	var foot := side.foot_at(high - shift - long if is_the_far_end else low + shift, size,
			row.behind_the_road(side.runs_up()))
	found.append(Fixture.on_a_side(Fixture.Kind.SIDE_LAMP, foot, side, side.toward_the_road()))

## **The lamps at the crossings of `map`**, one to each crossing that has a corner for it, by the rows and
## then the columns of the lattice.
##
## Each crossing rolls on a stream of its own (`fixture_lamp:<city>:<crossing>`), so what one crossing has
## moves no other's lamp.
static func _lamps_at_crossings(map: CityMap) -> Array[Fixture]:
	var found: Array[Fixture] = []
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

## Where the middle of the foot of `kind` lies at `corner` of `junction`, in px: its near edges as far behind the
## two roads as its row says.
static func _place_at(lattice: StreetLattice, junction: Vector2i, corner: Vector2i,
		kind := Fixture.Kind.STREET_LAMP) -> Vector2:
	var row := FixtureKinds.of(kind)
	return lattice.curb_corner(junction, corner) + Vector2(_outward(corner)) \
			* (Vector2(row.behind_the_road(true), row.behind_the_road(false)) + row.foot(false) * 0.5)

## The way out of the box at `corner`, a step on each axis.
static func _outward(corner: Vector2i) -> Vector2i:
	return corner * 2 - Vector2i.ONE
