class_name CrowdField
extends RefCounted
## The patch of city the crowd is actually simulated in: normally a box that travels with the
## player. An explicit recipe overview fixes it to the whole map and scales the population.
##
## In normal play the crowd exists in the few blocks around the player and nowhere
## else. **Consistency off screen does not matter, because nobody can run after a car to check it
## is still there.**
##
## That last clause is the licence for everything here. A city-wide crowd spends its population
## on pavement nobody is looking at, and the density that reaches the player is whatever is left
## over — which is how 110 cars became *"I can just ignore it and cross the street whenever"*.
## The same agents inside a box a twentieth of the area are a street with traffic on it.
##
## What is given up is continuity: the car that just went past behind you is not the car that
## comes back if you turn round. Nothing in the game can observe that, which is why it is the
## cheap half of the trade.
##
## One object rather than a query on `Crowd`, because `CrowdAgent` recycles itself and a test
## steps agents by hand with no `Crowd` ticking. The agents hold this by reference and read a
## centre that something else moves.

## Where the box is centred — the player, once there is one. Moving it re-sizes the box, which
## is the whole of `_grown_for` below.
var _centre := Vector2.ZERO:
	set(at):
		_looking_at = at
		if not _stretch_box.has_area():
			_centre = _map.world_size() * 0.5 if _city_view and _map else at
			radius = maxf(_map.world_size().x, _map.world_size().y) * 0.5 \
					if _city_view and _map else _grown_for(at)
			_find_the_inside()
			return
		_centre = _stretch_box.get_center()
		radius = maxf(_stretch_box.size.x, _stretch_box.size.y) * 0.5 + Tuning.TILE_SIZE
		_find_the_inside()
## Half-extent of the box. Read by everything that places or recycles an agent; never set from
## outside, because it is a function of where the centre is.
var radius := Tuning.CROWD_FIELD_RADIUS
## The ground of the box that lies on the map, a px short of every edge (`is_well_inside()`).
var _inside := Rect2()
## The view a seating is narrowed to and the seconds a car drives before it is wanted there
## (`seat_within()`); empty when placements are over the whole box.
var _seating_view := Rect2()
var _seating_lead := 0.0
var _map: CityMap
## A recipe's city overview simulates every visible street at the ordinary field density.
## The normal moving field remains the default, including after another day is started.
var _city_view := false
## Whether the box travels faster than anybody walks (`outrun_the_walkers()`).
var _outruns_its_walkers := false
## Authored scenes may give every pedestrian corridor equal weight; cars keep the street hierarchy.
var _uniform_walkers := false
## Where the camera is looking: the point the box is asked to centre on, which a stretch's box
## does not follow. See `looking_at()`.
var _looking_at := Vector2.ZERO
## A task scene's stretch, as a world rectangle round all of it, or empty. **The box is the whole
## stretch and does not move**: the scene's crowd is the street she walks, all of it, for the whole
## scene, so nobody leaves the box and nobody is recycled for being far from her — they are
## recycled where the street stops, at its ends (`stretch_ends`).
var _stretch_box := Rect2()
## Where a stretch's streets run into the void, as the places the crowd enters it:
## `{"vertical", "corridor", "along", "direction"}`, the lane's axis, its corridor, the tile along
## it at the very end, and the way into the stretch. See `_stretch_ends_of()`.
var stretch_ends: Array[Dictionary] = []

func _init(city_map: CityMap, at := Vector2.ZERO) -> void:
	_map = city_map
	_centre = at

## Centres the box on `at`, which re-sizes it (`_centre`).
func centre_on(at: Vector2) -> void:
	_centre = at

## Where the box is centred.
func centre_point() -> Vector2:
	return _centre

## Half the box's extent: how far from its centre an agent is placed or recycled.
func half_extent() -> float:
	return radius

## Whether `at` is on the map and in the box by both axes, and off their very edges: nobody there has left the box, whichever
## way they go (`LaneMover._has_left_the_field()`). The one look that answers for nearly everybody on nearly every tick.
func is_well_inside(at: Vector2) -> bool:
	return _inside.has_point(at)

func _find_the_inside() -> void:
	if _map == null:
		return
	var box := Rect2(_centre - Vector2(radius, radius), Vector2(radius, radius) * 2.0)
	var land := box.intersection(Rect2(Vector2.ZERO, _map.world_size()))
	_inside = land.grow(-1.0) if land.size.x > 2.0 and land.size.y > 2.0 else Rect2()

## Whether the box covers the whole city, as a recipe's overview asks.
func is_city_view() -> bool:
	return _city_view

## Whether every pedestrian corridor weighs the same.
func weighs_walkers_uniformly() -> bool:
	return _uniform_walkers

## Makes the box the whole city or the moving field.
func use_city_view(now: bool) -> void:
	_city_view = now

## Gives every pedestrian corridor equal weight, or the street hierarchy's.
func use_uniform_walkers(now: bool) -> void:
	_uniform_walkers = now

## Says whether the box travels faster than anybody walks, as it does under day 1's opening shot: a walker
## it leaves behind then waits for a street the box comes to (`StreetsComingIn`) instead of re-entering at
## its edge, where nobody would reach the picture before it has moved on.
func outrun_the_walkers(now: bool) -> void:
	_outruns_its_walkers = now

func outruns_its_walkers() -> bool:
	return _outruns_its_walkers

## Whether the box has left `at` behind: outside it by more than the width of a street, which is the room
## a street half in the box keeps its walkers in.
func has_left(at: Vector2) -> bool:
	var off := (at - _centre).abs()
	return maxf(off.x, off.y) > radius + _map.lattice().widest_street_px()

## Where a stretch's streets run into the void, as the places the crowd enters it.
func ends_of_the_stretch() -> Array[Dictionary]:
	return stretch_ends

func has_stretch() -> bool:
	return _stretch_box.has_area()

## Puts the box over the map's stretch and reads its ends (`CityMap.in_stretch()`): the crowd of
## a task scene walks the stretch and nothing else.
func use_stretch() -> void:
	var box := Rect2i()
	for y in _map.size_in_tiles().y:
		for x in _map.size_in_tiles().x:
			if _map.in_stretch(Vector2i(x, y)):
				box = Rect2i(x, y, 1, 1) if not box.has_area() else box.expand(Vector2i(x, y)) \
						.expand(Vector2i(x + 1, y + 1))
	_stretch_box = _map.tile_rect_to_world(box)
	stretch_ends = _stretch_ends_of(_map)
	_centre = _looking_at

## Where the camera is looking: the box's own centre, except on a stretch, whose box stays put while
## the camera follows her. What "out of view" is measured from (`CrowdAgent._out_of_view()`).
func looking_at() -> Vector2:
	return _looking_at if has_stretch() else _centre

## **The places a stretch's crowd enters it: every lane end where one of its streets runs into the
## void.** *(azure-beaver: "walkers and cars recycled at the stretch's ends".)* A row of a corridor
## whose next tile along it is cut off (`CityMap.is_cut_off()` — ground in the witness, void in the
## scene) is an end, entered the other way. A street that ends at a building is a wall, not an end,
## and nobody enters there. Nor is a junction's own arm into the void: a walker or a car entered there
## would cross the box and be gone again in a few strides, so an end needs more of the stretch
## behind it than a junction is wide.
static func _stretch_ends_of(stretch_map: CityMap) -> Array[Dictionary]:
	var ends: Array[Dictionary] = []
	var seen := {}
	var lattice := stretch_map.lattice()
	for y in stretch_map.size_in_tiles().y:
		for x in stretch_map.size_in_tiles().x:
			var tile := Vector2i(x, y)
			if not stretch_map.in_stretch(tile):
				continue
			for vertical: bool in [true, false]:
				var cross: int = tile.x if vertical else tile.y
				if lattice.streets(vertical).offset_at(cross) < 0:
					continue
				var step := Vector2i.DOWN if vertical else Vector2i.RIGHT
				var box := lattice.cross_streets(vertical).width()
				for outward: int in [-1, 1]:
					if not stretch_map.is_cut_off(tile + step * outward):
						continue
					var run := 0
					while run <= box and stretch_map.in_stretch(tile - step * outward * (run + 1)):
						run += 1
					if run < box:
						continue
					var along: int = tile.y if vertical else tile.x
					var corridor := lattice.streets(vertical).index_at(cross)
					var key := Vector4i(int(vertical), corridor, along, -outward)
					if seen.has(key):
						continue
					seen[key] = true
					ends.append({"vertical": vertical, "corridor": corridor, "along": along,
							"direction": float(-outward)})
	return ends

## Half-extent that keeps the amount of **city** in the box the same wherever she is standing.
##
## The population is a fixed number per act and a box near the boundary is half wall, so a box of
## fixed size spreads the same two hundred people over half the ground: against the west wall it is
## 53% city and still puts 67 walkers on screen — the same count as mid-map, in half the streets —
## and the corridors beside the wall read as 1.6x an ordinary middle one, loud enough that on two
## of five seeds one of them beats the main road.
##
## The fix is a property of the box rather than of the population, which is why it is here and is
## nine lines: everything downstream already reads `radius`, so `contains`, `along_bounds` and
## `corridor_range` all follow, and no agent is ever created, destroyed or made to vanish. Growing
## it is always safe — the floor under `CROWD_FIELD_RADIUS` is that nothing may be seen to appear,
## and that is a floor.
##
## Solved by iteration rather than in closed form. The exact answer is a quadratic whose terms
## depend on which of the four sides are against a wall and which of them clip *while it grows*,
## which is four cases to get wrong; scaling by the square root of the shortfall converges to
## within a pixel in three passes because a bigger box can only add city on the sides that are
## not already against a wall.
func _grown_for(at: Vector2) -> float:
	if not _map:
		return Tuning.CROWD_FIELD_RADIUS
	var want := pow(Tuning.CROWD_FIELD_RADIUS * 2.0, 2.0)
	var grown := Tuning.CROWD_FIELD_RADIUS
	for _pass in 3:
		var area := _city_area(at, grown)
		if area <= 0.0 or area >= want:
			break
		grown *= sqrt(want / area)
	return grown

## How much of a box of this size, centred here, is inside the city.
func _city_area(at: Vector2, half: float) -> float:
	var extent := _map.world_size()
	var across := minf(extent.x, at.x + half) - maxf(0.0, at.x - half)
	var down := minf(extent.y, at.y + half) - maxf(0.0, at.y - half)
	return maxf(0.0, across) * maxf(0.0, down)

## The lowest and highest coordinate the box spans along an axis, clamped to the map. Agents
## enter at one of these and leave at the other.
func along_bounds(vertical: bool) -> Vector2:
	var extent := _map.world_size()
	var here: float = _centre.y if vertical else _centre.x
	var limit: float = extent.y if vertical else extent.x
	return Vector2(maxf(0.0, here - radius), minf(limit, here + radius))

## The stretch an agent driving `velocity` px a second along the axis is placed in: the box's
## (`along_bounds()`), and while a seating is under way (`seat_within()`) the part of it such a car
## stands in the seating's view from, `_seating_lead` seconds on.
func placement_bounds(vertical: bool, velocity: float) -> Vector2:
	var bounds := along_bounds(vertical)
	if not _seating_view.has_area():
		return bounds
	var driven := velocity * _seating_lead
	var from := (_seating_view.position.y if vertical else _seating_view.position.x) - driven
	var to := (_seating_view.end.y if vertical else _seating_view.end.x) - driven
	var seated := Vector2(maxf(bounds.x, from), minf(bounds.y, to))
	return seated if seated.x < seated.y else bounds

## **Narrows the stretch a placement rolls along to the one that puts it in `view` `lead` seconds from
## now** (a car's seating for a view that is elsewhere, `Crowd.seat_cars_for_the_shot()`): along each
## street, `view`'s own length, moved back by what the rolled car drives until then. A placement rolled
## along the whole box lands in a view that is a tenth of it only now and then, and so does one rolled
## along all that some car could reach the view from, the more so the longer the lead; seating by
## chance until one does is a cost on a frame the player waits through. The street is drawn, weighted as
## ever, from the ones that cross `view` (`placement_corridors()`). Ended by `end_seating()`; where the narrowing
## and the box do not meet, the box stands.
func seat_within(view: Rect2, lead: float) -> void:
	_seating_view = view
	_seating_lead = lead

## Ends `seat_within()`: placements are over the whole box again.
func end_seating() -> void:
	_seating_view = Rect2()
	_seating_lead = 0.0

## The corridors a placement draws its street from along one axis: the box's (`corridor_range()`), and while
## a seating is under way (`seat_within()`) the ones of them that cross the seating's view, the box's again
## where none does.
func placement_corridors(vertical: bool) -> Vector2i:
	var corridors := corridor_range(vertical)
	if not _seating_view.has_area():
		return corridors
	var across := streets_between(vertical, _seating_view.position.x if vertical else _seating_view.position.y,
			_seating_view.end.x if vertical else _seating_view.end.y)
	var seated := Vector2i(maxi(across.x, corridors.x), mini(across.y, corridors.y))
	return seated if seated.x <= seated.y else corridors

## The corridors of one axis some of whose width lies between two px across them, first and last; the first
## past the last for none.
func streets_between(vertical: bool, from: float, to: float) -> Vector2i:
	var street := _map.lattice().streets(vertical)
	# `index_at_px()` names the street before a block for a place in the block, which does not lie there.
	var first := street.index_at_px(from)
	if from >= street.end_px(first):
		first += 1
	var blocks: int = Tuning.CITY_BLOCKS.x if vertical else Tuning.CITY_BLOCKS.y
	return Vector2i(maxi(first, 0), mini(street.index_at_px(to), CrowdLanes.corridor_count(blocks) - 1))

## The corridors of one axis some of whose width lies in the box, first and last. `corridor_range()` also
## names the one before a block the box's edge lies in, which is up to a block outside it.
func corridors_in_the_box(vertical: bool) -> Vector2i:
	var here: float = _centre.x if vertical else _centre.y
	return streets_between(vertical, here - radius, here + radius)

## The corridors of one axis that the box overlaps, as an inclusive index range.
##
## Clamped to the city rather than to the box: near the map edge the box hangs over the
## boundary wall, and a corridor index out there does not exist.
##
## This used to claim the clamp is *why* the crowd thins out in the corner of the map instead of
## bunching against the wall, "because there are simply fewer streets to put anybody on". On its
## own it does the opposite: fewer streets and the same two hundred people is more people per
## street, which measures 1.6x an ordinary corridor beside the wall. What makes the sentence
## true is `_grown_for` — the range still clamps, and the box it clamps is now big enough that
## the streets left in it hold the population at the density they hold it at mid-map.
func corridor_range(vertical: bool) -> Vector2i:
	# The cross-axis coordinate is what picks a corridor: a vertical corridor is a range of x.
	return corridor_range_round(vertical, _centre.x if vertical else _centre.y)

## `corridor_range()` as it would be with the box centred on `here`, px across the corridors.
func corridor_range_round(vertical: bool, here: float) -> Vector2i:
	var blocks: int = Tuning.CITY_BLOCKS.x if vertical else Tuning.CITY_BLOCKS.y
	var last := CrowdLanes.corridor_count(blocks) - 1
	var street := _map.lattice().streets(vertical)
	var lo := street.index_at_px(here - radius)
	var hi := street.index_at_px(here + radius)
	return Vector2i(clampi(lo, 0, last), clampi(hi, 0, last))
