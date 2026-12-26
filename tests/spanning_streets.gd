class_name SpanningStreets
extends RefCounted
## **The ground the suites of what spans a street stand on**: the game's lattice, one whose streets are
## seven tiles wide up the screen and six across it, a wider one and the widths the player chose, a street of each direction on each, laid as the game
## lays its own, and what a body across it covers. A helper, not a suite: the runner loads only `test_*.gd`.

## The lattices a body that spans its street is checked on: the game's, whose two directions are alike,
## one whose two differ, so a body that takes the other direction's width is right on the first and
## wrong on the second, one wider than seven tiles, so a length that holds for 224px only is heard, and
## one whose tiles across a street are not 32px, so a length counted in tiles of 32 is.
static func lattices() -> Array[StreetLattice]:
	return [Lattices.game(), Lattices.seven_up_six_across(8, 2), Lattices.nine_up_eight_across(8, 2),
			Lattices.the_players_streets()]

## A map of `lattice` three junction boxes across each way, its streets laid and nothing else on it.
static func map_of(lattice: StreetLattice) -> CityMap:
	var map := CityMap.new(lattice, lattice.box_rect(Vector2i(2, 2)).end)
	map.index_posts()
	StreetLayout.lay(map)
	return map

## The street leaving the junction `(1, 1)` of `lattice`, east where `horizontal` and south where not.
static func street_of(lattice: StreetLattice, horizontal: bool) -> StreetNetwork.Segment:
	return StreetNetwork.Segment.new(lattice, Vector2i(1, 1), horizontal)

## Where `at` lies across the street `segment`: its distance from the street's low edge, in px.
static func across(map: CityMap, segment: StreetNetwork.Segment, at: Vector2) -> float:
	var world := map.tile_rect_to_world(segment.tile_rect())
	return at.y - world.position.y if segment.horizontal else at.x - world.position.x

## The tile offset across the street `segment` that `at` lies on, counted from the street's low edge.
static func offset_across(map: CityMap, segment: StreetNetwork.Segment, at: Vector2) -> int:
	var tile := map.world_to_tile(at) - segment.tile_rect().position
	return tile.y if segment.horizontal else tile.x

## **The widest strip of the street `segment` that none of `reaches` covers**, in px: `reaches` is each
## body's place across the street and how far it reaches either way, the street running from `0` to its
## width. Nothing covers a strip narrower than she is wide to get through (28px), and this is what the
## widest of the strips left over is.
static func widest_gap(segment: StreetNetwork.Segment, reaches: Array[Vector2]) -> float:
	var spans: Array[Vector2] = []
	for reach in reaches:
		spans.append(Vector2(reach.x - reach.y, reach.x + reach.y))
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var width := segment.section().width_px()
	var covered_to := 0.0
	var widest := 0.0
	for span in spans:
		widest = maxf(widest, span.x - covered_to)
		covered_to = maxf(covered_to, span.y)
	return maxf(widest, width - covered_to)

## The place across `segment` and the reach either way of each body of `plans`, as `widest_gap()` reads them.
static func reaches_of(map: CityMap, segment: StreetNetwork.Segment, plans: Array[EventPlan]) -> Array[Vector2]:
	var reaches: Array[Vector2] = []
	for plan in plans:
		reaches.append(Vector2(across(map, segment, plan.body_at()), plan.obstructs_within()))
	return reaches

## The place across `segment` and the reach either way across it of each solid piece of `plans`, where the body
## stands once it is built (`BodyStance.of_plan()`), as `widest_gap()` reads them: what a body parked along its
## street takes of the street's width, where `reaches_of()` reads its length.
static func pieces_of(map: CityMap, segment: StreetNetwork.Segment, plans: Array[EventPlan]) -> Array[Vector2]:
	var across_it := Vector2.DOWN if segment.horizontal else Vector2.RIGHT
	var reaches: Array[Vector2] = []
	for plan in plans:
		for piece in BodyStance.of_plan(map, plan).pieces():
			var shape := piece.ground_shape()
			var half := absf(piece.axis().dot(across_it)) * shape.spine_half_length() + shape.rounding_radius()
			if shape.is_rect():
				var reach := shape.rect_half_extents()
				half = absf(piece.axis().dot(across_it)) * reach.x + absf(piece.axis().orthogonal().dot(across_it)) * reach.y
			reaches.append(Vector2(across(map, segment, piece.center()), half))
	return reaches
