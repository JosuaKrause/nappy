extends RefCounted
## `GroundShape`: the datum a shadow and a solid body are both derived from — M61, "one shape per
## object". `reach()` and `distance_to_spine()` over a point, a segment and a rectangle; `collision_shape()`'s three resource types; and the invariant every obstructing
## catalogue row now carries, `shape.reach() == obstructs_within()`, checked over the whole
## catalogue, every heated copy of every row, and every seal candidate's `sealed_variant()`.

## How far the probe that asks the physics world "is anything solid here" reaches round its point,
## in px: small enough that a probe a few pixels off a body's edge is clear of it.
const _PROBE_RADIUS := 0.5
## How far past an edge (or inside it) a probe stands to be clearly on one side of it, in px.
const _PROBE_MARGIN := 1.0

func run(t: TestRunner) -> void:
	_test_reach(t)
	_test_distance_to_spine_of_a_point(t)
	_test_distance_to_spine_of_a_segment(t)
	_test_a_shape_reaches_over_a_rect(t)
	_test_the_point_of_a_shape_nearest_another(t)
	_test_collision_shape_types_and_sizes(t)
	_test_band_reduces_to_a_point_under_its_own_radius(t)
	_test_every_catalogue_row_agrees_with_its_shape(t)
	_test_every_heated_copy_agrees_with_its_shape(t)
	_test_every_seal_candidate_agrees_with_its_shape(t)
	_test_every_spread_row_still_fills_the_pavement_it_blocked(t)
	await _test_a_hard_seal_capsule_spans_the_street_not_the_kerb(t)
	_test_rect_reach_and_distance_to_spine(t)
	_test_rect_collision_shape(t)
	await _test_a_built_building_carries_its_own_footprint_as_its_body(t)
	_test_a_crowd_car_shape_is_not_smaller_than_its_strike_box(t)
	_test_field_distance_of_a_stationary_point_is_unchanged(t)
	_test_field_distance_of_a_stationary_segment_is_a_capsule(t)
	_test_field_distance_of_a_moving_point_is_an_ellipse(t)
	_test_abeam_half_width_equals_the_resting_radius_at_every_speed(t)
	_test_forward_reach_grows_monotonically_with_speed(t)
	_test_zero_speed_gives_a_disc(t)
	_test_approaching_costs_more_than_receding(t)
	_test_no_emitting_segment_row_moves(t)
	_test_a_side_on_car_casts_one_oval_per_wheel_pair(t)
	_test_an_end_on_car_lays_its_far_pair_behind_the_near_one(t)
	_test_a_point_vehicle_stands_on_two_pairs_inside_its_reach(t)
	_test_a_shape_too_small_casts_no_shadow(t)
	_test_a_shadow_is_the_ovals_the_picture_is_drawn_into(t)
	_test_the_shadow_picture_is_a_filled_disc(t)

# ------------------------------------------------------------------ the datum ---

func _test_reach(t: TestRunner) -> void:
	var point := GroundShape.point(9.0)
	t.check(is_equal_approx(point.reach(), 9.0), "a point's reach is its own radius")

	var segment := GroundShape.segment(12.0, 5.0)
	t.check(is_equal_approx(segment.reach(), 17.0),
			"a segment's reach is half_length + radius (12 + 5)")

func _test_distance_to_spine_of_a_point(t: TestRunner) -> void:
	var shape := GroundShape.point(6.0)
	t.check(is_equal_approx(shape.distance_to_spine(Vector2.ZERO), 0.0),
			"on a point's own spine (the origin) is zero")
	t.check(is_equal_approx(shape.distance_to_spine(Vector2(3.0, 4.0)), 5.0),
			"off it is the plain Euclidean distance, whatever the shape's own radius is")

## The point of a body nearest another: on its edge toward a point outside it, the point itself where the body covers it.
func _test_the_point_of_a_shape_nearest_another(t: TestRunner) -> void:
	var disc := GroundShape.point(10.0)
	t.check(disc.nearest_to(Vector2(30, 0), Vector2.ZERO).is_equal_approx(Vector2(10, 0)), "a disc's edge toward the point")
	t.check(disc.nearest_to(Vector2(3, 4), Vector2.ZERO).is_equal_approx(Vector2(3, 4)), "a point it covers is its own")
	var long := GroundShape.segment(40.0, 5.0)
	t.check(long.nearest_to(Vector2(20, 50), Vector2.ZERO).is_equal_approx(Vector2(20, 5)), "beside a segment, straight across")
	t.check(long.nearest_to(Vector2(0, 100), Vector2(0, 10), Vector2.DOWN).is_equal_approx(Vector2(0, 55)),
			"past the end of one lying the other way, its rounded end")

## Asked of a rect 12 by 8 px round the origin: from its side, past its corner, from inside, and of a
## segment whose ends are both well off it.
func _test_a_shape_reaches_over_a_rect(t: TestRunner) -> void:
	var ground := Rect2(-6, -4, 12, 8)
	var round_one := GroundShape.point(10.0)
	t.check(round_one.reaches_over(ground, Vector2(15.9, 0)) and not round_one.reaches_over(ground, Vector2(16, 0)),
			"a point of radius 10 reaches over the side 9.9 px from it and only touches the one 10 px from it")
	t.check(round_one.reaches_over(ground, Vector2(11.9, 12)) and not round_one.reaches_over(ground, Vector2(12.1, 12)),
			"past a corner the distance is to the corner, 6 and 8 px away")
	t.check(GroundShape.point(1.0).reaches_over(ground, Vector2.ZERO), "a point inside the rect reaches over it")
	var long := GroundShape.segment(40.0, 5.0)
	t.check(long.reaches_over(ground, Vector2(0, 8)) and not long.reaches_over(ground, Vector2(0, 10)),
			"a segment lying beside the rect reaches over it by its side")
	t.check(long.reaches_over(ground, Vector2.ZERO, Vector2.DOWN), "one lying across it too, its ends 36 px off")
	t.check(not long.reaches_over(ground, Vector2(0, 50), Vector2.RIGHT)
			and long.reaches_over(ground, Vector2(0, 48), Vector2.DOWN), "and the way it lies is the way it is asked")

func _test_distance_to_spine_of_a_segment(t: TestRunner) -> void:
	var shape := GroundShape.segment(10.0, 3.0)
	t.check(is_equal_approx(shape.distance_to_spine(Vector2(5.0, 0.0)), 0.0),
			"on the spine, between its ends, is zero")
	t.check(is_equal_approx(shape.distance_to_spine(Vector2(-10.0, 0.0)), 0.0),
			"on the spine, at an end, is zero too")
	t.check(is_equal_approx(shape.distance_to_spine(Vector2(0.0, 7.0)), 7.0),
			"beside the middle is the perpendicular distance to the spine")
	t.check(is_equal_approx(shape.distance_to_spine(Vector2(15.0, 4.0)), Vector2(15.0, 4.0)
					.distance_to(Vector2(10.0, 0.0))),
			"past an end is the Euclidean distance to that end, not to the line through the spine")

func _test_collision_shape_types_and_sizes(t: TestRunner) -> void:
	var point_shape := GroundShape.point(8.0).collision_shape()
	t.check(point_shape is CircleShape2D, "a point shape's collision resource is a CircleShape2D")
	t.check(is_equal_approx((point_shape as CircleShape2D).radius, 8.0),
			"and its radius is the shape's own radius")

	var segment_shape := GroundShape.segment(9.0, 4.0).collision_shape()
	t.check(segment_shape is CapsuleShape2D, "a segment shape's collision resource is a CapsuleShape2D")
	var capsule := segment_shape as CapsuleShape2D
	t.check(is_equal_approx(capsule.radius, 4.0), "the capsule's radius is the shape's own radius")
	t.check(is_equal_approx(capsule.height, 26.0),
			"and its height is 2 * reach() (2 * 13), the full length end to end")

func _test_band_reduces_to_a_point_under_its_own_radius(t: TestRunner) -> void:
	var wide := GroundShape.band(60.0)
	t.check(wide.spine_half_length() > 0.0, "a band wider than BAND_RADIUS is a real segment")
	t.check(is_equal_approx(wide.reach(), 60.0), "and its reach is exactly what it was asked for")

	var narrow := GroundShape.band(20.0)
	t.check(narrow.spine_half_length() <= 0.0,
			"a band at or under BAND_RADIUS has no spine to be a capsule about — a point instead")
	t.check(is_equal_approx(narrow.reach(), 20.0), "still reaching exactly what it was asked for")

	var boundary := GroundShape.band(GroundShape.BAND_RADIUS)
	t.check(boundary.spine_half_length() <= 0.0,
			"exactly BAND_RADIUS is the boundary case and reduces to a point too")

# ------------------------------------------------------- the catalogue invariant ---
# `EventDef.validate()` already checks this on load and `EventCatalogue.all()` calls
# it over every heated shape of every row — so a broken invariant fails `check.sh`, not only
# this suite. These tests hold the same rule directly, over the shapes themselves, so a failure
# here says which row and which copy rather than only that validation failed somewhere.

## What shuts its whole street has a shape for each kind of street (`BodySpec.filling_a_street()`), and closes as much as
## the longer reach of the two.
func _shape_agrees(def: EventDef) -> bool:
	if def.obstructs_within() <= 0.0:
		return true
	if def.body().loops_as() != &"":
		return is_equal_approx(def.obstructs_within(),
				maxf(def.body().shape_on(false).reach(), def.body().shape_on(true).reach()))
	return def.ground_shape() != null and is_equal_approx(def.ground_shape().reach(), def.obstructs_within())

func _test_every_catalogue_row_agrees_with_its_shape(t: TestRunner) -> void:
	var checked := 0
	for def in CatalogueRows.every():
		if def.look().is_drawn_in_the_world():
			t.check(def.ground_shape() != null,
					"'%s' is drawn in the world and carries a shape" % def.id())
		if def.obstructs_within() > 0.0:
			checked += 1
			t.check(_shape_agrees(def),
					"'%s' obstructs %.1fpx and its shape reaches %.1fpx: they agree"
					% [def.id(), def.obstructs_within(),
							def.ground_shape().reach() if def.ground_shape() else -1.0])
	t.check(checked >= 20, "and most of the catalogue actually obstructs (%d rows)" % checked)

func _test_every_heated_copy_agrees_with_its_shape(t: TestRunner) -> void:
	var checked := 0
	for def in CatalogueRows.every():
		for level in EventCatalogue.heat_levels():
			var hot := Shipped.rows().heated(def, level)
			checked += 1
			if hot.look().is_drawn_in_the_world():
				t.check(hot.ground_shape() != null,
						"'%s' at heat %d is drawn in the world and carries a shape" % [def.id(), level])
			t.check(_shape_agrees(hot),
					"'%s' at heat %d: obstructs %.1fpx, shape reaches %.1fpx"
					% [def.id(), level, hot.obstructs_within(),
							hot.ground_shape().reach() if hot.ground_shape() else -1.0])
	t.check(checked > CatalogueRows.every().size(), "every row was checked at every heat level")

func _test_every_seal_candidate_agrees_with_its_shape(t: TestRunner) -> void:
	var checked := 0
	for candidate in SealPlanner.candidates():
		for id in candidate.def_ids:
			var def := Shipped.rows().by_id(id)
			t.check(def != null, "seal candidate '%s' names a real catalogue row" % id)
			var sealed := SealPlanner.sealed_variant(def, candidate.strength == SealPlanner.Strength.HARD)
			checked += 1
			t.check(sealed.ground_shape() != null, "'%s' sealed for '%s' carries a shape" % [id, candidate.id])
			t.check(_shape_agrees(sealed),
					"'%s' sealed for '%s': obstructs %.1fpx, shape reaches %.1fpx"
					% [id, candidate.id, sealed.obstructs_within(),
							sealed.ground_shape().reach() if sealed.ground_shape() else -1.0])
	t.check(checked >= 6, "and the seal candidate list was actually walked (%d checks)" % checked)

# --------------------------------------------------------- the pavement guarantee ---
# The same rows `tests/test_events_catalogue.gd`'s
# `_test_a_spread_body_fits_the_ground_it_stands_on` checks against a whole tile, checked here
# against the narrower question this slice changes: a capsule's rounding (`rounding_radius()`)
# is its own half-thickness, which is what a pavement actually has to clear now that the body is
# not a disc.

const _SPREAD_LOOKS: Array[EventDef.Look] = [
	EventDef.Look.ROADBLOCK,
	EventDef.Look.CLOSING_ROADBLOCK,
	EventDef.Look.BARRICADE, EventDef.Look.BURNT_SHELL,
	EventDef.Look.PROTEST, EventDef.Look.FIREFIGHT,
	EventDef.Look.FALLEN_TREE, EventDef.Look.CAR_ACCIDENT,
	EventDef.Look.COLLAPSED_FRONTAGE, EventDef.Look.WORKS_FENCE,
]

func _test_every_spread_row_still_fills_the_pavement_it_blocked(t: TestRunner) -> void:
	var half_band := Lattices.game().narrowest_sidewalk_px() * 0.5
	var checked := 0
	for def in CatalogueRows.every():
		if not _SPREAD_LOOKS.has(def.picture()):
			continue
		var blocked_before := def.obstructs_within() + Tuning.PLAYER_BODY_RADIUS > half_band
		if not blocked_before:
			continue
		checked += 1
		t.check(def.ground_shape().rounding_radius() + Tuning.PLAYER_BODY_RADIUS > half_band,
				("'%s' blocked the whole %.0fpx pavement band as a disc (%.0fpx + her %.0fpx); "
						% [def.id(), half_band * 2.0, def.obstructs_within(), Tuning.PLAYER_BODY_RADIUS])
				+ ("its capsule (%.0fpx across + her %.0fpx) still does" % [def.ground_shape().rounding_radius(),
						Tuning.PLAYER_BODY_RADIUS]))
	t.check(checked >= 6, "and some spread row actually blocked a pavement to check (%d)" % checked)

# ----------------------------------------------------------------- the world's answer ---
# What stops a mover is the body the physics world holds, so a body's extent is asked of that world
# the way the player's own body is stopped by it: a small circle put at a point, asking whether
# anything solid is there (`PhysicsDirectSpaceState2D.intersect_shape()`). The world takes a body in
# on the physics tick after it enters the tree, so a caller lets one tick pass first.

func _solid_at(node: Node2D, point: Vector2) -> bool:
	var probe := CircleShape2D.new()
	probe.radius = _PROBE_RADIUS
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = probe
	query.transform = Transform2D(0.0, point)
	return not node.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

# ------------------------------------------------------------- the hard-seal axis ---
# `SealPlanner._hard_positions` spaces a hard seal's bodies to cover a street's whole width with no
# gap, treating each body's own reach as the distance it covers *across* the street — `positions_
# across()`'s own `width` is the street's kerb-to-kerb measurement, not its length. That packing
# arithmetic is only true of a capsule if the capsule's own spine (the long axis, `reach()`) lies
# across the street too: a capsule laid the other way round reaches its rounding (24px,
# `GroundShape.BAND_RADIUS`) toward each kerb rather than `reach()`, and a hard seal stops being
# hard at exactly the kerbs nothing here would have caught. So this is the one fact the whole
# hard-seal guarantee rests on, checked directly against a real `EventInstance` on a real street of
# each orientation, rather than trusted from `BodyStance.lies_vertically_at()`'s own reasoning.

const _HARD_SEAL_SEED := 424242

func _real_segment(map: CityMap, horizontal: bool) -> StreetNetwork.Segment:
	for segment in map.street_network().segments():
		if segment.horizontal == horizontal and map.has_street(segment.key()):
			return segment
	return null

## The street's own along-axis in world space: local X for a horizontal (east-west) street, local
## Y for a north-south one — `StreetNetwork.Segment.horizontal`'s own meaning, read off
## `tile_rect()`'s shape in `street_network.gd` (wide in X for horizontal, wide in Y otherwise).
func _along_axis(segment: StreetNetwork.Segment) -> Vector2:
	return Vector2.RIGHT if segment.horizontal else Vector2.DOWN

func _test_a_hard_seal_capsule_spans_the_street_not_the_kerb(t: TestRunner) -> void:
	var map := CityGenerator.generate(_HARD_SEAL_SEED, Lattices.game())
	var atlas := AtlasLibrary.new()
	atlas.acquire(&"events")
	var def := Shipped.rows().by_id("barricade")
	t.check(def != null and def.ground_shape() != null
			and def.ground_shape().spine_half_length() > 0.0,
			"'barricade' is a hard seal row whose shape is a real segment, not a point")
	for horizontal: bool in [true, false]:
		var segment := _real_segment(map, horizontal)
		t.check(segment != null,
				"the map has a real %s street to check" % ("horizontal" if horizontal else "vertical"))
		if not segment:
			continue
		var positions := StreetSpread.of_a_row(map.tile_rect_to_world(segment.tile_rect()),
				segment.horizontal, def.body())
		t.check(positions.size() > 0, "the seal places at least one body on this street")
		if positions.is_empty():
			continue
		var instance := EventInstance.new()
		instance.setup(def, positions[0], PackedVector2Array(), Vector2.RIGHT,
				EventSurroundings.new().reading(Shipped.rows()).on(map) \
					.drawn_from(atlas))
		t.add_child(instance)

		var along := _along_axis(segment)
		var axis := instance.solid_axis()
		var street_kind := "horizontal" if horizontal else "vertical"
		t.check(absf(axis.dot(along)) < 0.05,
				("on a %s street, solid_axis() (%s) is perpendicular to the street's own "
						% [street_kind, axis])
				+ ("direction (%s), not parallel to it — dot %.3f" % [along, axis.dot(along)]))

		t.check(instance.is_solid(), "the hard seal placement actually builds a body")
		await PhysicsTicks.pass_ticks(t, 1)
		# A capsule's long axis is its reach and its short one is its rounding (`rounding_radius()`),
		# so the body is what the packing arithmetic needs only if the long axis lies across the
		# street: solid out to nearly its full reach toward each kerb, and solid only its rounding
		# along the street.
		var centre := instance.global_position
		var cross := along.rotated(PI * 0.5)
		var reach := def.ground_shape().reach()
		var thickness := def.ground_shape().rounding_radius()
		t.check(reach > thickness + 2.0 * _PROBE_MARGIN,
				"'barricade' reaches further than it is thick (%.1f vs %.1f), so the two axes differ"
				% [reach, thickness])
		t.check(_solid_at(instance, centre), "the world holds the body at its own centre")
		for sign: float in [-1.0, 1.0]:
			t.check(_solid_at(instance, centre + cross * sign * (reach - _PROBE_MARGIN)),
					("on a %s street, the body is solid across the street, %.0fpx toward the "
							% [street_kind, reach - _PROBE_MARGIN]) + "kerb on one side of it")
			t.check(not _solid_at(instance, centre + cross * sign * (reach + _PROBE_MARGIN)),
					"and stops at its reach (%.0fpx) toward that kerb" % reach)
			t.check(_solid_at(instance, centre + along * sign * (thickness - _PROBE_MARGIN)),
					("and along the street it is solid within its thickness (%.0fpx)" % thickness))
			t.check(not _solid_at(instance, centre + along * sign * (thickness + _PROBE_MARGIN)),
					("and is not solid beyond it along the street, which a disc of its reach "
							+ "would be (%.0fpx out)") % (thickness + _PROBE_MARGIN))
			# The corner of the capsule's bounding box lies outside the rounded end, so a body
			# that is a rectangle of the same extent is solid there and a capsule is not.
			for side: float in [-1.0, 1.0]:
				t.check(not _solid_at(instance, centre + cross * sign * (reach - _PROBE_MARGIN)
						+ along * side * (thickness - _PROBE_MARGIN)),
						"and the bounding box's corner is clear: the end is rounded, not square")
		instance.free()
	atlas.release(&"events")

# ---------------------------------------------------------------- the rectangle ---
# A building's footprint is the one shape in the game that is not already a point or a band — see
# `GroundShape.rect()`'s own docstring for why nothing else needs one.

func _test_rect_reach_and_distance_to_spine(t: TestRunner) -> void:
	var shape := GroundShape.rect(Vector2(30.0, 10.0))
	t.check(is_equal_approx(shape.reach(), Vector2(30.0, 10.0).length()),
			"a rectangle's reach is its half-diagonal, the corner rather than an edge")

	t.check(is_equal_approx(shape.distance_to_spine(Vector2.ZERO), 0.0),
			"the centre is inside, so the distance is zero")
	t.check(is_equal_approx(shape.distance_to_spine(Vector2(20.0, 5.0)), 0.0),
			"anywhere inside the box is zero, not only its exact centre")
	t.check(is_equal_approx(shape.distance_to_spine(Vector2(30.0, 5.0)), 0.0),
			"on the boundary counts as inside")
	t.check(is_equal_approx(shape.distance_to_spine(Vector2(40.0, 5.0)), 10.0),
			"beside an edge (past it in X, still within Y) is the plain perpendicular distance")
	t.check(is_equal_approx(shape.distance_to_spine(Vector2(40.0, 20.0)),
					Vector2(10.0, 10.0).length()),
			"past a corner is the Euclidean distance to that corner, not to either edge alone")

func _test_rect_collision_shape(t: TestRunner) -> void:
	var shape := GroundShape.rect(Vector2(48.0, 32.0))
	var collision := shape.collision_shape()
	t.check(collision is RectangleShape2D, "a rectangle shape's collision resource is a RectangleShape2D")
	t.check((collision as RectangleShape2D).size.is_equal_approx(Vector2(96.0, 64.0)),
			"and its size is 2 * half_extents, the building's own full footprint")

## The body is the footprint on the east-west axis and on the south edge (local y = 0, the
## node's own origin — see the class doc), but `Building.NORTH_EDGE_INSET` short of it on the
## north: PLAYTEST-57.md, "Roofs" — *"also allow going in a little bit for northern edges of
## roofs"* — so she may step a little way into the top of a wall in this projection rather than
## stop a tile short of it.
func _test_a_built_building_carries_its_own_footprint_as_its_body(t: TestRunner) -> void:
	var footprint := Vector2(96.0, 160.0)
	var building := Building.new(FrontGrid.new())
	building.stand_on(Rect2i(), footprint, building.look_variant(), building.district(), building.height())
	t.add_child(building)
	# The body the physics engine reads: the building's collision child.
	var body: RectangleShape2D = null
	for child in building.get_children():
		if child is CollisionShape2D:
			body = (child as CollisionShape2D).shape as RectangleShape2D
	t.check(body != null, "a built building's body is a rectangle")
	var size := body.size if body != null else Vector2.ZERO
	t.check(is_equal_approx(size.x, footprint.x),
			"sized off its own footprint on the east-west axis, unchanged")
	var inset_depth := footprint.y - Building.NORTH_EDGE_INSET
	t.check(is_equal_approx(size.y, inset_depth),
			"the north-south extent is the footprint's, short by the north edge's own inset")
	await PhysicsTicks.pass_ticks(t, 1)
	# The world's answer for the body, asked at probes off each edge: x from the node's centre, y
	# up from its south edge (negative is north).
	var half := footprint.x * 0.5
	var north_edge := -inset_depth
	var lot_north_edge := -footprint.y
	t.check(_solid_at(building, Vector2(0.0, -inset_depth * 0.5)), "the world holds the building's body")
	t.check(_solid_at(building, Vector2(half - _PROBE_MARGIN, -inset_depth * 0.5))
			and _solid_at(building, Vector2(-half + _PROBE_MARGIN, -inset_depth * 0.5)),
			"it is solid to the east-west edges of the footprint, the inset leaves them whole")
	t.check(not _solid_at(building, Vector2(half + _PROBE_MARGIN, -inset_depth * 0.5))
			and not _solid_at(building, Vector2(-half - _PROBE_MARGIN, -inset_depth * 0.5)),
			"and no wider than the footprint")
	t.check(_solid_at(building, Vector2(0.0, -_PROBE_MARGIN)),
			"it is solid to the south edge, the lot's own kerb")
	t.check(not _solid_at(building, Vector2(0.0, _PROBE_MARGIN)), "and not past it, so the south edge is unchanged")
	t.check(_solid_at(building, Vector2(0.0, north_edge + _PROBE_MARGIN)),
			"it is solid up to NORTH_EDGE_INSET (%.0fpx) short of the lot's north edge" % Building.NORTH_EDGE_INSET)
	t.check(not _solid_at(building, Vector2(0.0, north_edge - _PROBE_MARGIN)),
			"and not past that edge")
	t.check(not _solid_at(building, Vector2(0.0, lot_north_edge + _PROBE_MARGIN)),
			"so the strip of the lot's north edge, inside the inset, is ground she may step into")
	building.free()

# -------------------------------------------------------------- the strike box ---

## The front half of the car's ground (`VehicleFootprint.front_covers()`) is the lethal rectangle
## `CrowdExcitement.will_be_lethal()` reads — a different mechanism from this shape, on the player's own
## "lethal != noise" — but the noise shape still has to be at least as big as what it stands next
## to, or a car would read (and cast a shadow) smaller than the box that actually kills. If this
## fails, the strike box is not this commit's to change — report it instead.
func _test_a_crowd_car_shape_is_not_smaller_than_its_strike_box(t: TestRunner) -> void:
	var car := CrowdAgent.new(CrowdAgent.Kind.CAR)
	var shape: GroundShape = car.lane().strategy().ground_shape()
	car.free()
	t.check(shape.rect_half_extents().x >= TheCar.half_length(Vector2.RIGHT),
			"a car's noise shape reaches at least as far as its strike box's half-length (%.1f >= %.1f)"
			% [shape.rect_half_extents().x, TheCar.half_length(Vector2.RIGHT)])
	t.check(shape.rect_half_extents().y >= TheCar.half_width(Vector2.RIGHT),
			"and across at least as far as its strike box's half-width (%.1f >= %.1f)"
			% [shape.rect_half_extents().y, TheCar.half_width(Vector2.RIGHT)])

# ---------------------------------------------------------------- the pictures ---

## The shadow page's picture is drawn into each oval: a point's shadow is one oval and a vehicle's
## one per wheel pair, and each is the polygon the debug view traces and the other drawings fill.
func _test_a_shadow_is_the_ovals_the_picture_is_drawn_into(t: TestRunner) -> void:
	var point := GroundShape.point(12.0)
	var ovals := point.shadow_ovals(Vector2(5.0, 7.0))
	t.check(ovals.size() == 1 and ovals[0].get_center().is_equal_approx(Vector2(5.0, 7.0))
			and is_equal_approx(ovals[0].size.x, 24.0)
			and is_equal_approx(ovals[0].size.y, 24.0 * GroundShape.SHADOW_SQUASH),
			"a point's shadow is one oval centred on it, its width and its squashed depth (%s)" % [ovals])
	t.check(GroundShape.point(0.2).shadow_ovals(Vector2.ZERO).is_empty(),
			"a shape too small to cover a pixel casts no oval to draw")
	t.check(GroundShape.segment(11.0, 15.0).shadow_ovals(Vector2.ZERO).is_empty()
			and GroundShape.rect(Vector2(10.0, 5.0)).shadow_ovals(Vector2.ZERO).is_empty(),
			"a capsule and a rectangle have none: their shadows are polygons")
	var car := GroundShape.segment(11.0, 15.0)
	var pairs := car.paired_shadow_ovals(Vector2.ZERO, Vector2.RIGHT, 4.0)
	t.check(pairs.size() == 2, "a car's shadow is one oval per wheel pair")
	var outlines := car.paired_shadow_outlines(Vector2.ZERO, Vector2.RIGHT, 4.0)
	t.check(outlines.size() == 2 and outlines[0] == GroundShape.oval_outline(pairs[0]),
			"and its polygons are those ovals, so the debug view traces what is drawn")
	t.check(GroundShape.rect(Vector2(10.0, 5.0)).paired_shadow_ovals(Vector2.ZERO, Vector2.RIGHT,
			0.0).is_empty(), "a rectangle has no wheel pair")

## The picture is a white disc: opaque at its centre, clear at its corners, and its alpha summed
## over the picture is the disc's own area, so the edge's partly covered pixels are neither dropped
## nor doubled.
func _test_the_shadow_picture_is_a_filled_disc(t: TestRunner) -> void:
	var image := GroundShape.shadow_oval_image()
	var side := 2 * GroundShape.SHADOW_PICTURE_RADIUS
	t.check(image.get_size() == Vector2i(side, side), "the picture is a square twice the radius")
	t.check(image.get_pixel(side / 2, side / 2) == Color(1.0, 1.0, 1.0, 1.0)
			and image.get_pixel(0, 0).a == 0.0, "white and opaque at the centre, clear at the corner")
	var covered := 0.0
	for y in side:
		for x in side:
			covered += image.get_pixel(x, y).a
	var area := PI * pow(float(GroundShape.SHADOW_PICTURE_RADIUS), 2.0)
	t.close_to(covered, area, "the picture covers the disc's own area", area * 0.005)

# ------------------------------------------------------------------- the field ---
# `body ⊕ kernel`: a disc kernel standing still (`field_distance()` reduces to `distance_to_spine`,
# already tested above) and an ellipse moving (`eccentric_distance()`), eccentricity from speed. See
# docs/EVENTS.md, "The emission model".

func _test_field_distance_of_a_stationary_point_is_unchanged(t: TestRunner) -> void:
	var shape := GroundShape.point(9.0)
	for offset: Vector2 in [Vector2(30.0, 0.0), Vector2(0.0, -50.0), Vector2(12.0, 40.0)]:
		var d := shape.field_distance(Vector2.ZERO, Vector2.RIGHT, Vector2.ZERO, offset)
		t.check(is_equal_approx(d, offset.length()),
				("a stationary point's field distance at %s is the plain distance to its centre "
						% offset) + "(%.1f), exactly the circle every field always was" % offset.length())

func _test_field_distance_of_a_stationary_segment_is_a_capsule(t: TestRunner) -> void:
	var shape := GroundShape.segment(40.0, 24.0)
	var outer := 90.0
	var along_point := Vector2(shape.spine_half_length() + outer, 0.0)
	t.check(is_equal_approx(
					shape.field_distance(Vector2.ZERO, Vector2.RIGHT, Vector2.ZERO, along_point), outer),
			"along the spine, the level set at 'outer' sits at half_length + outer from the centre")
	var across_point := Vector2(0.0, outer)
	t.check(is_equal_approx(
					shape.field_distance(Vector2.ZERO, Vector2.RIGHT, Vector2.ZERO, across_point), outer),
			"across the spine's middle, the level set at 'outer' sits at 'outer' from the centre — "
			+ "no half_length added, which is the capsule's whole point")

## M114, the moving field grows forward: the resting disc's own width is what the ellipse keeps
## (`R` abeam at every speed), and motion only adds reach *ahead* of it — `R · Field.scale(e)`
## dead ahead, `R/(1+e)` behind, both derived from `GroundShape.eccentric_distance()`'s own
## docstring.
func _test_field_distance_of_a_moving_point_is_an_ellipse(t: TestRunner) -> void:
	var speed := 130.0
	var e := Field.eccentricity(speed)
	var scale := Field.scale(e)
	var velocity := Vector2(speed, 0.0)
	var outer := 100.0
	var forward_r := outer * scale
	var forward := Vector2(forward_r, 0.0)
	t.check(is_equal_approx(GroundShape.eccentric_distance(Vector2.ZERO, velocity, forward), outer),
			("dead ahead, the level set at 'outer' sits at outer * Field.scale(e) (%.1f) — the field "
					% forward_r) + "reaches further ahead of itself than it is wide")
	var rear_r := outer / (1.0 + e)
	var behind := Vector2(-rear_r, 0.0)
	t.check(is_equal_approx(GroundShape.eccentric_distance(Vector2.ZERO, velocity, behind), outer),
			"behind, the level set at 'outer' sits at outer / (1+e) (%.1f), closer than ahead"
			% rear_r)
	var abeam := Vector2(0.0, outer)
	t.check(is_equal_approx(GroundShape.eccentric_distance(Vector2.ZERO, velocity, abeam), outer),
			"abeam, the level set at 'outer' sits at exactly 'outer' — the resting disc's own width, "
			+ "kept whatever the speed")
	t.check(rear_r < outer and outer < forward_r,
			"and the three reaches are strictly ordered: behind < abeam(=outer) < ahead")

## The player's own reference: *"an unstretched car field should be the same width... if anything
## the moving size should be bigger than the rest size"* — the abeam half-width is the resting
## radius `R` exactly, at a standstill and at every speed up to the eccentricity cap.
func _test_abeam_half_width_equals_the_resting_radius_at_every_speed(t: TestRunner) -> void:
	var outer := 120.0
	for speed: float in [0.0, 40.0, 130.0, 165.0, 240.0, 500.0]:
		var velocity := Vector2(speed, 0.0)
		var abeam := Vector2(0.0, outer)
		var d := GroundShape.eccentric_distance(Vector2.ZERO, velocity, abeam)
		t.check(is_equal_approx(d, outer),
				("abeam of a %.0fpx/s emitter, the level set at 'outer' still sits at exactly " % speed)
				+ "'outer' (%.1f, got %.1f) — width is kept, not stretched" % [outer, d])

## The width the player asked to keep is not the reach the player asked to grow: forward reach
## strictly increases with speed, right up to the eccentricity cap.
func _test_forward_reach_grows_monotonically_with_speed(t: TestRunner) -> void:
	var outer := 120.0
	var previous := outer
	for speed: float in [0.0, 50.0, 100.0, 130.0, 165.0, 240.0, 390.0, 500.0]:
		var scale := Field.scale(Field.eccentricity(speed))
		var forward_reach := outer * scale
		t.check(forward_reach >= previous - 0.001,
				("forward reach at %.0fpx/s (%.1f) is not less than the previous speed's (%.1f) — " % [
						speed, forward_reach, previous]) + "it only ever grows")
		previous = forward_reach
	t.check(previous > outer, "and by the fastest speed sampled, forward reach has actually grown "
			+ "past the resting radius (%.1f > %.1f)" % [previous, outer])

func _test_zero_speed_gives_a_disc(t: TestRunner) -> void:
	var point := Vector2(37.0, -14.0)
	var d := GroundShape.eccentric_distance(Vector2.ZERO, Vector2.ZERO, point)
	t.check(is_equal_approx(d, point.length()),
			"a standing emitter's effective distance is the plain distance — zero speed is a disc")

func _test_approaching_costs_more_than_receding(t: TestRunner) -> void:
	var velocity := Vector2(150.0, 0.0)
	var r := 80.0
	var approaching := GroundShape.eccentric_distance(Vector2.ZERO, velocity, Vector2(r, 0.0))
	var receding := GroundShape.eccentric_distance(Vector2.ZERO, velocity, Vector2(-r, 0.0))
	t.check(approaching < receding,
			("the same %.0fpx ahead of a moving emitter reads as a shorter effective distance " % r)
			+ ("(%.1f) than the same distance behind it (%.1f) — approaching costs more"
					% [approaching, receding]))

## D2: nobody builds the general capsule-and-ellipse sum, because a moving emitter's field is priced
## from its centre as a point (`GroundShape.field_distance()`). That is only true to the row's own
## body when the body lies inside its own field's core — the patrol car's 21px capsule inside its
## 44px core, `police_patrol` being the one emitting segment that moves (`EventDef.drives()`): the
## core is full strength wherever the body is, and past it the point is wrong by at most the spine's
## half-length. A moving segment reaching past its core would quietly drop its own body from its
## field — this is the regression guard.
func _test_no_emitting_segment_row_moves(t: TestRunner) -> void:
	var checked := 0
	for def in CatalogueRows.every():
		if def.ground_shape() == null or not def.ground_shape().is_segment() or def.peak() <= 0.0:
			continue
		checked += 1
		if not def.moves() and not def.pursues():
			continue
		t.check(def.ground_shape().reach() <= def.core_within(),
				("'%s' emits, is a segment and moves, so its %.0fpx body must lie inside its %.0fpx "
				% [def.id(), def.ground_shape().reach(), def.core_within()])
				+ "core (D2: moving objects are points)")
	t.check(checked >= 1, "and at least one emitting segment row was actually checked (%d)" % checked)

# ------------------------------------------------------- the shadow of what it stands on ---

func _bounds(points: PackedVector2Array) -> Rect2:
	var rect := Rect2(points[0], Vector2.ZERO)
	for point in points:
		rect = rect.expand(point)
	return rect

## **A car seen side on casts one oval under each wheel pair, on its picture's ground line, and
## nothing above it** (minty-hedgehog 1: a car's shadow only where its wheels would be, never above
## its roof). The pairs are the capsule's two spine ends; each oval is centred on the line the
## picture stands on, the two do not meet, and none reaches higher above the line than a point
## shadow of the car's own width would, where the capsule's own shadow reached its whole width up.
func _test_a_side_on_car_casts_one_oval_per_wheel_pair(t: TestRunner) -> void:
	var shape := GroundShape.segment(11.0, 15.0)
	var ground_line := 14.0
	var outlines := shape.paired_shadow_outlines(Vector2.ZERO, Vector2.RIGHT, ground_line)
	t.check(outlines.size() == 2, "a side-on car casts two ovals (%d)" % outlines.size())
	if outlines.size() != 2:
		return
	var rear := _bounds(outlines[0])
	var front := _bounds(outlines[1])
	t.check(rear.get_center().distance_to(Vector2(-shape.spine_half_length(), ground_line)) < 0.01,
			"the rear pair's oval is centred under the spine's rear end, on the ground line")
	t.check(front.get_center().distance_to(Vector2(shape.spine_half_length(), ground_line)) < 0.01,
			"the front pair's oval is centred under the spine's front end, on the ground line")
	t.check(rear.end.x < front.position.x, "the two ovals do not meet (%.1f, %.1f)"
			% [rear.end.x, front.position.x])
	var point_shadow := _bounds(GroundShape.point(shape.rounding_radius()).shadow_outline(
			Vector2(0.0, ground_line)))
	t.check(minf(rear.position.y, front.position.y) >= point_shadow.position.y - 0.01,
			"no oval reaches higher above the ground line than a point shadow of the car's width")

## **End on, the near pair lies along the picture's bottom and the far one behind it**, nearer than
## the ground's own distance between them, since the pictures foreshorten what lies behind, and
## each oval spans the car's whole width.
func _test_an_end_on_car_lays_its_far_pair_behind_the_near_one(t: TestRunner) -> void:
	var shape := GroundShape.segment(11.0, 15.0)
	var ground_line := 26.0
	var outlines := shape.paired_shadow_outlines(Vector2.ZERO, Vector2.DOWN, ground_line)
	t.check(outlines.size() == 2, "an end-on car casts two ovals (%d)" % outlines.size())
	if outlines.size() != 2:
		return
	var far := _bounds(outlines[0])
	var near := _bounds(outlines[1])
	t.check(near.get_center().distance_to(Vector2(0.0, ground_line)) < 0.01,
			"the near pair's oval is centred on the ground line")
	var behind := near.get_center().y - far.get_center().y
	t.check(behind > 0.0 and behind < 2.0 * shape.spine_half_length(),
			"the far pair lies behind the near one, nearer than the ground's %.0fpx (%.1f)"
			% [2.0 * shape.spine_half_length(), behind])
	t.close_to(near.size.x, 2.0 * shape.rounding_radius(),
			"the near oval spans the car's whole width", 0.5)

## **A point-shaped vehicle stands on two pairs too**, either side of its centre along its axis and
## inside its own reach, so a parked van's shadow is two patches rather than one disc its width.
func _test_a_point_vehicle_stands_on_two_pairs_inside_its_reach(t: TestRunner) -> void:
	var shape := GroundShape.point(22.0)
	var outlines := shape.paired_shadow_outlines(Vector2.ZERO, Vector2.RIGHT, 0.0)
	t.check(outlines.size() == 2, "a point vehicle casts two ovals (%d)" % outlines.size())
	if outlines.size() != 2:
		return
	var rear := _bounds(outlines[0])
	var front := _bounds(outlines[1])
	t.close_to(rear.get_center().x, -front.get_center().x,
			"the two pairs stand either side of its centre")
	t.check(rear.end.x < front.position.x, "and their ovals do not meet")
	t.check(rear.position.x >= -shape.reach() and front.end.x <= shape.reach(),
			"both lie inside the van's own reach")

## A shadow narrower than half a pixel is drawn neither way, the faded bird's case.
func _test_a_shape_too_small_casts_no_shadow(t: TestRunner) -> void:
	t.check(not GroundShape.point(GroundShape.MIN_DRAWN_SHADOW_RADIUS * 0.5).casts_a_shadow(),
			"a shape under half a pixel casts no shadow")
	t.check(GroundShape.point(GroundShape.MIN_DRAWN_SHADOW_RADIUS).casts_a_shadow(),
			"and one of half a pixel does")
