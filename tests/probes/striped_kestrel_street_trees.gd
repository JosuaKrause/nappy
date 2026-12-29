extends RefCounted
## Measurement probe for striped-kestrel: **what room a street tree's trunk would leave her on its sidewalk**, were it solid at
## its foot as a park's trees are. The game's street trees have no body; this asks what one would do.
##
## `FEET` holds the ground the trunk of each street tree's model covers, from its middle, as the evidence folder
## `docs/evidence/sandy-penguin-the-streets-furniture-2026-12-19/` models them (`trees.py`): the linden and the acacia with the
## iron guard round them, the birch between its two stakes.
##
## Prints, over `CITIES` cities and, for each kind of tree, on the streets running up and those running across:
##
## - `ST`: how many trees stand there, and the least room between the trunk and the buildings and between it and the curb;
## - `SB`: over the days of `DAYS`, how many of the trees have a solid thing of the day beside them, on the sidewalk within her
##   28 px along it, the least that stays free across the sidewalk past both where the thing alone leaves her 28 px, and at how
##   many trees that is less than her 28 px.
##
## Not a suite: it prints rather than asserts, and runs by name:
##
##     tools/test.sh probes/striped_kestrel_street_trees.gd

const CITIES := 12
const DAY_CITIES := 4
const DAYS: Array[int] = [1, 3, 5, 7, 9, 11, 13]
const HER := Tuning.PLAYER_BODY_RADIUS * 2.0
const FEET: Dictionary[StringName, Vector2] = {
	&"linden": Vector2(15.0, 9.0), &"acacia": Vector2(15.0, 9.0), &"birch": Vector2(19.0, 6.0),
}

func run(t: TestRunner) -> void:
	_beside_the_buildings()
	for day in DAYS:
		for i in DAY_CITIES:
			_beside_what_the_day_stands(t, day, i)
	t.check(true, "ran")

func _beside_the_buildings() -> void:
	for kind in FEET:
		for runs_up: bool in [true, false]:
			var trees := 0
			var fit := 0
			var inner := INF
			var curb := INF
			for i in CITIES:
				var map := CityGenerator.generate(4200 + i, StreetLattice.new(CitySizes.of_the_game()))
				var street := map.lattice().streets(runs_up)
				for tree in map.fixtures().of_kind(Fixture.Kind.STREET_TREE):
					if (tree.street().z == 1) != runs_up:
						continue
					trees += 1
					var room := _rooms(street, tree, runs_up, FEET[kind])
					inner = minf(inner, room.x)
					curb = minf(curb, room.y)
					fit += int(room.x >= HER)
			print("ST %s %s: %d trees, %d leave %.0f px by the buildings (least %.1f), %.1f px by the curb"
					% [kind, "up" if runs_up else "across", trees, fit, HER, inner, curb])

## The room between a trunk with the foot `foot` and the buildings, and between it and the curb.
func _rooms(street: StreetSection, tree: Fixture, runs_up: bool, foot: Vector2) -> Vector2:
	var across := tree.place().x if runs_up else tree.place().y
	var half := (foot.x if runs_up else foot.y) * 0.5
	var from_the_edge := across - street.start_px(street.index_at_px(across))
	var into := minf(from_the_edge, street.width_px() - from_the_edge)
	return Vector2(into - half, street.sidewalk_px() - into - half)

func _beside_what_the_day_stands(t: TestRunner, day: int, i: int) -> void:
	var the_day := PlacementProbeDay.prepared(day, i, "placement_rows", t, false, true)
	var map := the_day.map
	var plans := the_day.placements()
	for standing in the_day.standing():
		if not plans.has(standing):
			plans.append(standing)
	for runs_up: bool in [true, false]:
		var street := map.lattice().streets(runs_up)
		var trees := 0
		var near := 0
		var least := INF
		var shut: Array[String] = []
		for tree in map.fixtures().of_kind(Fixture.Kind.STREET_TREE):
			if (tree.street().z == 1) != runs_up:
				continue
			trees += 1
			var foot := Rect2(tree.place() - FEET[&"birch"] * 0.5, FEET[&"birch"])
			var sidewalk := _sidewalk_of(street, tree, runs_up)
			var beside: Array[Vector2] = []
			var rows := {}
			for plan in plans:
				if not plan.is_placed() or not plan.row().has_a_body() or plan.row().moves():
					continue
				for piece in BodyStance.of_plan(map, plan).pieces():
					if piece.ground_shape().reaches_over(_cross_section(foot, sidewalk, runs_up), piece.center(), piece.axis()):
						beside.append(_covered(piece, sidewalk, runs_up))
						rows[plan.row().id()] = true
			if beside.is_empty():
				continue
			near += 1
			var without := _widest(sidewalk, beside)
			beside.append(Vector2(foot.position.x, foot.end.x) if runs_up else Vector2(foot.position.y, foot.end.y))
			var with_it := _widest(sidewalk, beside)
			if without >= HER:
				least = minf(least, with_it)
				if with_it < HER:
					shut.append("%.1f px beside %s, %.1f without the tree" % [with_it, rows.keys(), without])
		print("SB day %d city %d %s: %d trees, %d with a body beside them, least way %.1f, %d closed to her by the trunk %s"
				% [day, i, "up" if runs_up else "across", trees, near, least, shut.size(), shut])

## The two edges of the sidewalk `tree` stands on, across its street.
func _sidewalk_of(street: StreetSection, tree: Fixture, runs_up: bool) -> Vector2:
	var across := tree.place().x if runs_up else tree.place().y
	var start := street.start_px(street.index_at_px(across))
	return Vector2(start, start + street.sidewalk_px()) if across - start < street.width_px() * 0.5 \
			else Vector2(start + street.width_px() - street.sidewalk_px(), start + street.width_px())

## The ground of the sidewalk she comes over as she passes `foot`: its whole width, her width before the trunk and past it.
func _cross_section(foot: Rect2, sidewalk: Vector2, runs_up: bool) -> Rect2:
	var along := foot.grow(HER)
	return Rect2(sidewalk.x, along.position.y, sidewalk.y - sidewalk.x, along.size.y) if runs_up \
			else Rect2(along.position.x, sidewalk.x, along.size.x, sidewalk.y - sidewalk.x)

## What `piece` covers across the sidewalk, asked a px at a time.
func _covered(piece: StandingPiece, sidewalk: Vector2, runs_up: bool) -> Vector2:
	var covered := Vector2(INF, -INF)
	var reach := piece.ground_shape().reach()
	for px in ceili(sidewalk.y - sidewalk.x):
		var across := sidewalk.x + px
		var strip := Rect2(across, piece.center().y - reach, 1.0, reach * 2.0) if runs_up \
				else Rect2(piece.center().x - reach, across, reach * 2.0, 1.0)
		if piece.ground_shape().reaches_over(strip, piece.center(), piece.axis()):
			covered = Vector2(minf(covered.x, across), maxf(covered.y, across + 1.0))
	return covered

## The widest free way across `sidewalk` between the stretches `taken`.
func _widest(sidewalk: Vector2, taken: Array[Vector2]) -> float:
	var ordered: Array[Vector2] = taken.duplicate()
	ordered.sort_custom(func(one: Vector2, other: Vector2) -> bool: return one.x < other.x)
	var widest := 0.0
	var from := sidewalk.x
	for stretch: Vector2 in ordered:
		widest = maxf(widest, stretch.x - from)
		from = maxf(from, stretch.y)
	return maxf(widest, sidewalk.y - from)
