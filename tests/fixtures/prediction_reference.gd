extends RefCounted
## Independent pre-reuse gross projection, kept for bitwise behavioral comparisons.
## The sampling loops and arithmetic follow the stacked baseline; no new cache path is used.
## `her_velocity` and `sensitivity` are her motion as the halo last told the source
## (`ExcitementSource.set_her_motion()`), which the suite's told sources keep.
##
## **The reference series** (`event_series()`, `crowd_series()`) are the same samples before her
## sensitivity, with what a path that does not sample leaves: empty where the source is outranked, out
## of reach or lands nothing, its present rate at every sample where both bodies are still or the
## event does not project. The reference has no silent-distance skip, so where the source skips, its
## series is empty and the reference's is all zeros: `same_series()` counts the two as equal.

static func event_gross(source: EventInstance, player_position: Vector2, her_velocity: Vector2,
		sensitivity: float) -> float:
	if source.is_gone() or source.is_on_its_way_out() or source.source().is_outranked():
		return 0.0
	var velocity := source.caret_velocity()
	var closing := her_velocity - velocity
	var reach := closing.length() * Tuning.EXPECTED_IMPACT_HORIZON + source.row().field_reach()
	if source.global_position.distance_to(player_position) > reach:
		return 0.0
	if velocity.is_zero_approx() and her_velocity.is_zero_approx():
		return 0.0
	var current_rate := source.source().contribution_at(player_position)
	var live_intensity := source.caret_intensity_over_horizon()
	var dt := 0.25
	var steps := int(round(Tuning.EXPECTED_IMPACT_HORIZON / dt))
	var landed := 0.0
	var grid := source.source().wall_grid()
	for i in steps:
		var time := float(i + 1) * dt
		var sample := player_position + her_velocity * time - velocity * time
		var rate := source.field_at(sample, live_intensity, velocity)
		if rate > 0.0 and grid != null and grid.wall_between(source.global_position, sample):
			rate = 0.0
		landed += rate * dt
	var gross := landed - current_rate * Tuning.EXPECTED_IMPACT_HORIZON
	return maxf(gross * sensitivity, 0.0)

static func crowd_gross(source: CrowdAgent, player_position: Vector2, her_velocity: Vector2,
		sensitivity: float) -> float:
	var vel := source.velocity()
	var closing := her_velocity - vel
	var reach := closing.length() * Tuning.EXPECTED_IMPACT_HORIZON + _crowd_reach(source)
	if source.global_position.distance_to(player_position) > reach:
		return 0.0
	if vel.is_zero_approx() and her_velocity.is_zero_approx():
		return 0.0
	var current_rate := source.mood().contribution_at(player_position)
	var dt := 0.25
	var steps := int(round(Tuning.EXPECTED_IMPACT_HORIZON / dt))
	var landed := 0.0
	for i in steps:
		var time := float(i + 1) * dt
		landed += source.mood().contribution_at(
				player_position + her_velocity * time - vel * time) * dt
	var gross := landed - current_rate * Tuning.EXPECTED_IMPACT_HORIZON
	return maxf(gross * sensitivity, 0.0)

## The rate each sample of the horizon puts out at her, before her sensitivity, as
## `ExcitementSource.projected_series()` answers it for an event.
static func event_series(source: EventInstance, player_position: Vector2, her_velocity: Vector2) \
		-> PackedFloat64Array:
	if source.source().is_outranked():
		return PackedFloat64Array()
	var velocity := source.caret_velocity()
	var closing := her_velocity - velocity
	var reach := closing.length() * Tuning.EXPECTED_IMPACT_HORIZON + source.row().field_reach()
	if source.global_position.distance_to(player_position) > reach:
		return PackedFloat64Array()
	if (velocity.is_zero_approx() and her_velocity.is_zero_approx()) \
			or source.is_gone() or source.is_on_its_way_out():
		return _held(source.source().contribution_at(player_position))
	var live_intensity := source.caret_intensity_over_horizon()
	var dt := 0.25
	var steps := int(round(Tuning.EXPECTED_IMPACT_HORIZON / dt))
	var series := PackedFloat64Array()
	series.resize(steps)
	var grid := source.source().wall_grid()
	for i in steps:
		var time := float(i + 1) * dt
		var sample := player_position + her_velocity * time - velocity * time
		var rate := source.field_at(sample, live_intensity, velocity)
		if rate > 0.0 and grid != null and grid.wall_between(source.global_position, sample):
			rate = 0.0
		series[i] = rate
	return series

## The rate each sample of the horizon puts out at her, before her sensitivity, for a crowd body.
static func crowd_series(source: CrowdAgent, player_position: Vector2, her_velocity: Vector2) \
		-> PackedFloat64Array:
	var vel := source.velocity()
	var closing := her_velocity - vel
	var reach := closing.length() * Tuning.EXPECTED_IMPACT_HORIZON + _crowd_reach(source)
	if source.global_position.distance_to(player_position) > reach:
		return PackedFloat64Array()
	if vel.is_zero_approx() and her_velocity.is_zero_approx():
		return _held(source.mood().contribution_at(player_position))
	var dt := 0.25
	var steps := int(round(Tuning.EXPECTED_IMPACT_HORIZON / dt))
	var series := PackedFloat64Array()
	series.resize(steps)
	for i in steps:
		var time := float(i + 1) * dt
		series[i] = source.mood().contribution_at(player_position + her_velocity * time - vel * time)
	return series

## Whether two series are the same, bit for bit, an empty one counting as all zeros.
static func same_series(a: PackedFloat64Array, b: PackedFloat64Array) -> bool:
	var length := maxi(a.size(), b.size())
	for i in length:
		var left := a[i] if i < a.size() else 0.0
		var right := b[i] if i < b.size() else 0.0
		if var_to_bytes(left) != var_to_bytes(right):
			return false
	return true

## `rate` at every sample of the horizon, or nothing where it is zero.
static func _held(rate: float) -> PackedFloat64Array:
	var series := PackedFloat64Array()
	if rate <= 0.0:
		return series
	series.resize(int(round(Tuning.EXPECTED_IMPACT_HORIZON / 0.25)))
	series.fill(rate)
	return series

## The furthest the body's field reaches, worked out from the tuning and what the body shows: its
## kind's outer radius, or the jolt's while one is running and reaches further, grown forward by
## `Field.scale()` at the top of its kind's speed range. This is its own working-out and shares
## nothing with the source's, so a wrong reach in the source shows as a failed parity.
static func _crowd_reach(source: CrowdAgent) -> float:
	var car := source.lane().kind() == CrowdAgent.Kind.CAR
	var reach := Tuning.CAR_OUTER_RADIUS if car else Tuning.PEDESTRIAN_OUTER_RADIUS
	if source.mood().is_startled():
		reach = maxf(reach, source.mood().jolt_radii().y)
	var top_speed := Tuning.CAR_SPEED.y if car else Tuning.PEDESTRIAN_SPEED.y
	return reach * Field.scale(Field.eccentricity(top_speed))
