class_name ParkTrees
extends RefCounted
## **Where the trees of a block's open ground stand**, rolled from the city's seed and so the same every morning: a fixed
## city the player can learn has to include its trees. `City` stands a `Prop` for each. In a park they keep off the paths and
## the playground, which are laid first (`ParkLayout`).
##
## It reads the map and changes nothing.

## Trees per *block* of open ground, by what the block currently is. A forest is a park with more trees in it and no
## swings, which is most of what the difference between them is on the ground. Per block rather than per lot: a four-block
## calm zone is nearly seven blocks' worth of ground once the absorbed streets are counted, and ten trees spread over
## that is a field with some shrubs in it rather than a park.
const _PER_BLOCK := {
	GameEnums.BlockPurpose.PARK: 10,
	GameEnums.BlockPurpose.FOREST: 22,
	GameEnums.BlockPurpose.QUIET_SQUARE: 4,
	GameEnums.BlockPurpose.COURTYARD: 3,
}
## The smallest and largest scale a tree's `scale_factor()` is rolled at.
const SCALES := Vector2(0.75, 1.25)

## One tree: where it stands, which picture it is and how large.
class Planted extends RefCounted:
	var _at: Vector2
	var _variant: int
	var _scale: float

	func _init(at: Vector2, variant: int, scaled: float) -> void:
		_at = at
		_variant = variant
		_scale = scaled

	## Its ground point.
	func at() -> Vector2:
		return _at

	## The roll its picture is chosen by.
	func variant() -> int:
		return _variant

	func scale() -> float:
		return _scale

## The trees of the lot anchored at `block` while it is `purpose`, in the order they are rolled: none for a purpose that has
## none and for a lot with no open ground.
static func planted(map: CityMap, block: Vector2i, purpose: GameEnums.BlockPurpose) -> Array[Planted]:
	var found: Array[Planted] = []
	var layout: BlockLayout = map.layout_of(block)
	var per_block: int = _PER_BLOCK.get(purpose, 0)
	if per_block == 0 or not layout or not layout.has_open_ground():
		return found
	var monument_at := Vector2.INF
	if layout.has_monument():
		monument_at = map.tile_rect_to_world(layout.monument_rect()).get_center()
	# A block's worth of open ground is the unit the table above is written in, so the count
	# follows the area actually being dressed. Clamped at one block from below rather than
	# scaled down: a courtyard is a quarter of a block and its three trees are what makes it
	# read as a court rather than as a yard, which is a tuned number and not an area.
	var block_area := float(map.lattice().block_size().x * map.lattice().block_size().y)
	var open := layout.open_ground()
	var lots := maxf(1.0, float(open.size.x * open.size.y) / block_area)
	var wanted := roundi(per_block * lots)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("props:%d:%d:%d" % [map.city_seed(), block.x, block.y])
	var lot := map.tile_rect_to_world(layout.open_ground())
	var park := map.park_layout(block) if purpose == GameEnums.BlockPurpose.PARK else null
	var benches: Array[Rect2] = []
	if park != null:
		for place in park.bench_places(ParkPeople.ROOM_FOR[ParkPeople.Pose.SITTING]):
			# With the room a bench keeps round it, since a crown inside that room would shut the place too.
			benches.append(ParkPeople.bench_at(place).grow(ParkPeople.ROOM))
	var attempts := 0
	# A candidate too close to a tree already found is rejected before it is added rather than thinned out
	# afterwards, the same rule closures and events are held to.
	var spacing := _min_tree_spacing()
	# **The one exception to "the same every morning" is the one park this run ever fences.**
	# `ParkClosure`'s line stands on the lot's own edge row, and a tree seeded there before the
	# fence existed would stand on the fence line — cleared for the barrier the same way the
	# ground itself was, on the one occasion the ground changes at all. `margin` only widens past
	# the ordinary 16px inset while `block` is `map.fenced_park_block()`, so every other park's trees are
	# untouched by this at every reading.
	var margin := 16.0
	if map.fenced_park_block() == block and ClosurePlanner.calm_area_rect(map, block) == layout.open_ground():
		margin += Tuning.CLOSURE_BARRIER_DEPTH
	while found.size() < wanted and attempts < wanted * 8:
		attempts += 1
		var at := Vector2(rng.randf_range(lot.position.x + margin, lot.end.x - margin),
				rng.randf_range(lot.position.y + margin, lot.end.y - margin))
		if not Tile.is_calm(map.tile_type_at_world(at)):
			continue
		if _too_close_to_a_tree(at, found, spacing):
			continue
		# Clear of the statue or the fountain by a whole canopy past its base, so no tree stands
		# in front of it or grows out of it: rejected before it is planted, like the two above.
		if at.distance_to(monument_at) < Prop.MONUMENT_FOOTING_RADIUS + spacing:
			continue
		var variant := rng.randi()
		var scaled := rng.randf_range(SCALES.x, SCALES.y)
		# No crown over a park's paths, its open place or its playground, so that all of them read whole, nor where a bench
		# may stand beside them, or a small park would have no place left for one.
		var crown := Sprites.standing_rect(at, TreePictures.drawn_size(variant, scaled))
		if park != null and (not park.is_clear(crown) or benches.any(func(bench: Rect2) -> bool: return bench.intersects(crown))):
			continue
		found.append(Planted.new(at, variant, scaled))
	return found

## The least two trees in one lot may stand apart, centre to centre — read off the pictures rather
## than asked for: the widest tree picture at its own size (`TreePictures.widest_canopy()`) times
## the largest scale `planted()` rolls (`SCALES`), the widest either canopy is ever
## drawn. Two canopies planted any closer than their own width overlap and read as one shape rather
## than as two trees, which is the clump this spacing exists to stop.
static func _min_tree_spacing() -> float:
	return TreePictures.widest_canopy() * SCALES.y

## Whether `at` lands within `spacing` of a tree this lot already has.
static func _too_close_to_a_tree(at: Vector2, trees: Array[Planted], spacing: float) -> bool:
	for other in trees:
		if at.distance_to(other.at()) < spacing:
			return true
	return false
