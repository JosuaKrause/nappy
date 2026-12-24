class_name CrowdLanes
extends RefCounted
## The lane geometry of the street grid, for anything that travels along it.
##
## The city is a lattice of corridors, each `sidewalk | road | sidewalk` across. A lane is
## a strip of one of those bands, running the length of a corridor: a tile of a sidewalk, or half of the
## road whatever its width (`StreetLane`). This is the
## single place that converts between "corridor 3, the lane named 4" and a world coordinate, so the
## crowd never has to re-derive the layout arithmetic that `StreetLattice` owns. `street` in every
## function here is how the streets of one direction are laid out across (`StreetSection`), the
## direction the lane runs; a caller with a map asks `map.lattice().streets(vertical)` for it.
##
## **The lanes of the sidewalks** are `StreetSection.sidewalk_lanes()`, the low sidewalk's first.
## Four lanes of pavement per corridor is what makes a busy street look busy rather than look like
## a queue. Walkers have **no side convention**: a pedestrian picks any of the four and either
## direction. They are not mirrored the way the carriageway is — they are simply unordered, which is
## a different thing and not a bug. Giving them one would be a design change with a measured cost:
## the contact numbers the pavement is balanced on (eleven bumps down a lane centre against one on
## the midline) assume a walker may be coming the other way in any lane.
##
## **The two lanes of the carriageway** are `StreetSection.road_lanes()`, the one with the smaller
## cross-axis coordinate first. Which way each runs depends on the axis (`road_direction()`).

## How far each footway lane is pushed away from the middle of its own footway, in px.
##
## **The careful line has to be wide enough to aim at.** A contact fires inside `BUMP_RADIUS` of a
## lane centre, so with the lanes at their tiles' middles the line with no contact on it is a
## sidewalk tile less `2 * BUMP_RADIUS` wide: on a tile of 32, **four pixels**. The crowd is built
## on "careless is expensive and careful is free", and
## a careful half nobody can aim at is one they can only occasionally be on: measured over three
## seeds, forty seconds down an arterial lane centre costs 13.7 contacts and the midline costs 0.0,
## which is 148 points of a 100 meter riding on those pixels.
##
## Pushing the two lanes of a footway apart widens that line without touching `BUMP_RADIUS`, which
## is the honest direction: the body stays the size it is drawn and the *street* is what changes.
## At 8 the clear line is a sidewalk tile less 12px, 20px on a tile of 32 and 24 to 28 on the
## player's streets — she aims at the middle of the pavement and gets it — and each lane sits half
## a tile less 8px inside its footway's own edge, 8px on a tile of 32 and 10 to 12 on the player's
## streets, so nobody walks in a wall or off a kerb.
##
## It is deliberately **not** applied in a precinct, whose lanes are every tile across a
## street with no carriageway in it (`StreetSection.every_lane()`), so there are no footways to have a middle, and the pairs the
## spread would make are arbitrary. `walker_lane_centre` takes the lane list for that reason.
const SIDEWALK_LANE_SPREAD := 8.0

## How busy a precinct's pavement is against an ordinary street's. It is the other end of the same
## trade the main road is at: nothing on it can kill you, and there is a great deal more of it in
## your way. A retail street — *"a lot of foot traffic and restaurants"* — so this is the crowd
## half of that and `EventScheduler.EVENT_PRECINCT_WEIGHT` is the other.
const PRECINCT_BUSYNESS := 3.6

## The lanes a walker may use in a corridor: the whole width of a precinct, the two footways of
## anything else. A precinct has no carriageway between its two footways, so every tile across it is
## somewhere a person may be; handed the street's own list, the middle of a pedestrianised street
## would stay empty, since those tiles are the carriageway on every other street.
static func walkable_offsets(map: CityMap, vertical: bool, index: int,
		along_tile: int) -> Array[int]:
	if map.street_kind(vertical, index, along_tile) == GameEnums.StreetKind.PEDESTRIAN:
		return map.lattice().streets(vertical).every_lane()
	return map.lattice().streets(vertical).sidewalk_lanes()

## How much busier the arterial is than an ordinary street. This file is the only place that says
## which corridor is the main road; two answers to that question is one too many.
##
## **The share is taken over the streets the player can see, not over the city**, because the crowd
## is populated around her — so this weight buys much more traffic than the same number would over
## sixteen corridors. Push it and the arterial has a safe gap in it under one percent of the time,
## with a mean wait at the kerb of twenty-two seconds out of a hundred and eighty.
##
## A road you have to wait for is the hazard it is meant to be. A road that can only be crossed at
## a zebra is *also* fine — traffic gives way there, and the generator puts one at every junction,
## so nowhere on a street is more than half a block from one. What is not fine is a road that cannot
## be crossed at all and does not say so.
##
## This is the people's weight; the cars have their own, `ARTERIAL_CAR_BUSYNESS`. Between them the
## arterial keeps the noise floor it has to keep (see `tests/crowd_rig.gd`, "a busy street never lets
## the meter fall") and jaywalking it is a real gamble rather than an impossibility. Measured with a
## probe, not derived; re-measure if the population moves.
const ARTERIAL_BUSYNESS := 5.0

## How much busier the arterial is for cars. Lower than for people, since a road fills up sooner than a
## pavement: a car takes its own length and a gap of its lane, and the side streets it could leave by hold
## only so many waiting at the main road's lights. Raise it and the gaps she could cross in go first.
## Measured with `tests/probes/golden_pelican_traffic_figures.gd`; measure again when a car's length, the
## gaps between cars or the population moves.
const ARTERIAL_CAR_BUSYNESS := 4.0

## Corridors per axis: one on each side of every block, so one more than there are blocks.
static func corridor_count(axis_blocks: int) -> int:
	return axis_blocks + 1

## World coordinate of the line of the lane named `offset` in corridor `index` (`StreetLane.line()`).
##
## Where a **car** drives, and where a sidewalk lane's own tile has its middle. A walker stands
## `SIDEWALK_LANE_SPREAD` off it — see `walker_lane_centre`.
static func lane_centre(street: StreetSection, index: int, offset: int) -> float:
	return street.start_px(index) + street.lane(offset).line()

## Where a walker in that lane actually walks: the lane's line, pushed away from the middle of its own
## footway so the two lanes of a pavement leave a gap between them worth aiming at: the inner lane
## toward its curb and the outer one toward the building fronts (`StreetLane.is_inner()`).
##
## `offsets` is the lane list the walker was chosen from, so a precinct — which has every tile for a
## lane and no footways — is left alone: its walkers go down the middle of their tile, the carriageway's
## tiles included.
static func walker_lane_centre(street: StreetSection, index: int, offset: int,
		offsets: Array[int]) -> float:
	if offsets.size() != street.sidewalk_lanes().size():
		return street.start_px(index) + street.axis().middle_of(offset)
	var lane := street.lane(offset)
	return lane_centre(street, index, offset) \
			+ SIDEWALK_LANE_SPREAD * (lane.curb_side() if lane.is_inner() else -lane.curb_side())

## Corridor index a world coordinate falls in, or -1 when it is inside a block.
static func corridor_at(street: StreetSection, world_coordinate: float) -> int:
	return street.street_at(street.coordinate_at(world_coordinate))

## The sidewalk lane nearest a world coordinate within corridor `index`. Used when a walker
## turns a corner: it keeps to the pavement it is already standing on rather than snapping
## across the road.
static func nearest_sidewalk(street: StreetSection, index: int, world_coordinate: float) -> int:
	var lanes := street.sidewalk_lanes()
	var best := lanes[0]
	var best_distance := INF
	for offset in lanes:
		var distance := absf(lane_centre(street, index, offset) - world_coordinate)
		if distance < best_distance:
			best_distance = distance
			best = offset
	return best

## Which way traffic runs in a carriageway lane: +1 along the axis, -1 against it.
##
## **The city drives on the right, and that is a rule about the side of the road relative to
## travel, not about the offset.** It flips with the axis. A fixed rule like `offset == 3 means
## positive` is right-hand traffic on the east-west streets and left-hand traffic on the
## north-south ones, and **nothing in the suite can see it**: separation, headway, capacity and
## noise are all true either way, and a still frame does not say which way a car is pointing. It
## shows up the moment a human watches a junction.
##
## Screen coordinates have Y pointing down, so along a **vertical** corridor +1 is south and the
## driver's right is west — the *smaller* cross coordinate. Along a **horizontal** one +1 is east
## and their right is south — the larger. Hence the flip.
static func road_direction(street: StreetSection, offset: int) -> float:
	return 1.0 if offset == _positive_lane(street) else -1.0

## The inverse: which lane a car travelling `direction` along this axis belongs in. Written as
## the pair of one function so the two can never drift — a car that turns a corner picks its
## lane from its new direction, and a car that spawns picks its direction from its lane.
static func road_lane(street: StreetSection, direction: float) -> int:
	var lanes := street.road_lanes()
	var positive_lane := _positive_lane(street)
	return positive_lane if direction > 0.0 else (lanes[0] + lanes[1] - positive_lane)

## The lane whose traffic goes toward the high end of the street: see `road_direction()`.
static func _positive_lane(street: StreetSection) -> int:
	return street.road_lanes()[0] if street.runs_up() else street.road_lanes()[1]

## **The way the traffic of the lane beside the sidewalk tile `tile` goes**, a unit step down, up or
## across the screen: the carriageway lane against that sidewalk's curb (`road_direction()`), the same
## from either of its two tiles. Zero where `map` gives the tile no one curb
## (`WorldMap.pavement_inward()`): a junction, the carriageway, a park, a square. What a parked
## vehicle is headed (`PlanBuilder.parked_heading()`).
static func way_beside(map: WorldMap, tile: Vector2i) -> Vector2:
	var inward := map.pavement_inward(tile)
	if inward == Vector2i.ZERO:
		return Vector2.ZERO
	var vertical := inward.x != 0
	# The sidewalk whose buildings lie toward the start of the corridor is beside its first lane.
	var street := map.lattice().streets(vertical)
	var lane := street.road_lanes()[0 if inward.x + inward.y < 0 else 1]
	var direction := road_direction(street, lane)
	return Vector2(0.0, direction) if vertical else Vector2(direction, 0.0)

## The corridor the arterial runs down, for one axis.
static func arterial_index(axis_blocks: int) -> int:
	return axis_blocks / 2

## How busy a corridor is, relative to an ordinary street. Seeded from the city rather than
## the day, because it is a property of the city: the same street is busy every morning, and
## learning which ones are quiet is most of what a fixed city is *for*.
##
## The plain form is the pavement's answer. `busyness_for` is the one anything placing an agent
## should ask, because the two populations do not want the same streets: a precinct is the busiest
## pavement in the city and has no cars on it at all.
##
## **It takes the map, because "which corridor is the main road" is a fact about a city and not
## about an axis.** Answering it as `index == arterial_index(blocks)` — with `blocks` from whichever
## axis is being asked about — weights the middle corridor of **each** axis at `ARTERIAL_BUSYNESS`,
## and the city then has one main road you can see and two the traffic believes in, with the
## weighting measured for one street spent on two. Measured that way over five seeds, the phantom
## east-west arterial held **14.6 cars against the spine's 11.2**: more traffic on the street with
## no lights, no dark asphalt and no clearway than on the one that has all three.
##
## `street_kind`, `GroundTiles`, `TrafficSignals` and `decay_multiplier` all ask the map. This is
## the fourth place that has to agree with them and the easiest one to leave behind.
static func _busyness(map: CityMap, vertical: bool, index: int, cars: bool) -> float:
	if map.is_main_road(vertical, index):
		return ARTERIAL_CAR_BUSYNESS if cars else ARTERIAL_BUSYNESS
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("busy:%d:%s:%d" % [map.city_seed(), "v" if vertical else "h", index])
	return rng.randf_range(0.5, 1.7)

## How busy a corridor is *for one kind of traffic*.
##
## A pedestrianised street is the whole reason this is not one number. There is no carriageway on
## it, so a car's weight there is zero — not low, zero, because a car that picks it has nowhere
## legal to be and diverts out on its first frame, which reads as cars appearing in a precinct
## and immediately leaving. Its pavement, meanwhile, is the busiest in the city, which is the
## other end of the trade it offers: nothing on it can kill you and a great deal of it is in
## your way.
static func busyness_for(map: CityMap, vertical: bool, index: int, cars: bool) -> float:
	for span in map.precinct_stretches():
		if (span.x == 1) != vertical or span.y != index:
			continue
		# Walkers only. A precinct is three blocks of an otherwise ordinary street, so the cars
		# keep their weight and divert at the bollards; what changes is that the corridor is now
		# the busiest pavement in the city, and because the crowd is a box around the player,
		# "busiest corridor" delivers its people to wherever on it she is standing.
		if not cars:
			return PRECINCT_BUSYNESS
	return _busyness(map, vertical, index, cars)

## A corridor chosen in proportion to how busy it is, restricted to an inclusive range of
## corridor indices — the streets that are actually inside the crowd's field. This is what makes
## a route decision out of a grid: a uniform crowd would make every street equally loud, and then
## there would be nothing to choose between them.
##
## The weighting survives the restriction, and that is the point of doing it this way rather
## than picking uniformly among the few streets in view: the arterial is still the busy one
## when it is one of three corridors on screen, so a player who has learned which street is
## loud is still right about it.
##
## A window with no weight in it at all is possible and is not an error — a car whose field only
## reaches precincts — so it falls back to the first corridor rather than dividing by nothing.
## The caller re-rolls anyway; see `CrowdAgent._recycle`.
static func pick_corridor_in_range(rng: RandomNumberGenerator, map: CityMap, vertical: bool,
		range_inclusive: Vector2i, cars: bool) -> int:
	var lo := range_inclusive.x
	var hi := maxi(lo, range_inclusive.y)
	var total := 0.0
	for index in range(lo, hi + 1):
		total += busyness_for(map, vertical, index, cars)
	if total <= 0.0:
		return lo
	var target := rng.randf() * total
	for index in range(lo, hi + 1):
		target -= busyness_for(map, vertical, index, cars)
		if target <= 0.0:
			return index
	return hi

## A point on the pavement beside the north-south arterial, half way down the map. The one
## place the crowd's noise floor is highest, which makes it the place worth measuring.
static func arterial_pavement(map: CityMap) -> Vector2:
	var up := map.lattice().up()
	var x := up.start_of(map.main_road_corridor()) + up.curb_lanes()[0]
	return map.tile_to_world(Vector2i(x, map.size_in_tiles().y / 2))
