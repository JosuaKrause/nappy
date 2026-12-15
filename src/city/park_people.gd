class_name ParkPeople
extends RefCounted
## **Where a park's people stand**: the still figures every park has, seated on a bench or standing
## on the grass, and children at its playground, so a park has people in it as everywhere else in
## the city does (inbox #2077 in dappled-otter: "when starting the park should have people around as
## anywhere else"). Placed from the *city* seed, as the park's trees are, so a park holds the same
## people every morning and a retried day stands them where they stood.
##
## **Silent scenery, which is what keeps a park the quiet place it is**: a figure has no body, no
## field, no noise and is no crowd agent (`ParkFigure`), so the noise floor a park answers with, the
## crowd's sum, is what it was with nobody in it.
##
## **Checked before it is accepted, never thinned out afterwards**: a figure stands only where its
## whole picture keeps clear of every picture already standing in the park (its trees, its swing
## frame, the figures placed before it) and stays on the park's open ground; a grown-up's feet stand
## on the grass and a child's on the playground's sand. A spot that fails is rolled again, a bounded
## number of times, and a park too full of trees for every figure it is owed holds fewer.
##
## Pure: handed the map, the block, its layout and what already stands in it, it answers where each
## figure stands, with no node and no scene, so a suite asks it of a generated map.

## The three ways one of the park's people is drawn: seated on a bench, standing, a child at play.
enum Pose { SITTING, STANDING, CHILD }

## **Grown-ups per block's worth of a park's open ground**: three for every 64 tiles of it, the area
## of one block, the unit the park's trees are counted in (`City._TREES`). A four-block calm zone's
## lot takes in the streets it absorbs, 22 tiles a side, so it stands 23 grown-ups against a
## one-block park's 3. A handful, not a crowd: a park is still the empty-looking answer to a noisy
## street.
const ADULTS_PER_BLOCK := 3
## Of the grown-ups, the share seated on a bench; the rest stand.
const SITTING_SHARE := 0.5
## Children at a playground: this many, and one more on half the parks.
const CHILDREN := 2
## How far in from the park's edge a grown-up's feet stand, past the 16px the trees keep, so a bench
## does not stand on the kerb's line.
const EDGE_INSET := 24.0
## How far a child's feet stand in from the playground's own edge.
const SAND_INSET := 6.0
## The room a figure's picture keeps from every other picture in the park, in px each way, so no
## two read as one shape.
const ROOM := 4.0
## How many spots are rolled for each figure a park is owed before it makes do with fewer.
const TRIES := 12

## The region of each pose's coat layer, tinted with the person's coat, and of its trim, drawn
## untinted above it (`art/crowd/park_*.svg`, in the "crowd" atlas group, the crowd walker's own). Every pose's two
## layers share one canvas and one feet anchor, so a pose's picture is its coat's size.
const BODY := {
	Pose.SITTING: &"crowd/park_sitter_body",
	Pose.STANDING: &"crowd/park_stander_body",
	Pose.CHILD: &"crowd/park_child_body",
}
const TRIM := {
	Pose.SITTING: &"crowd/park_sitter_trim",
	Pose.STANDING: &"crowd/park_stander_trim",
	Pose.CHILD: &"crowd/park_child_trim",
}
## The bench a seated person sits on, on the seated person's own canvas, drawn under the coat so it
## stands on when they get up (`ParkFigure.step_away()`).
const BENCH := &"crowd/park_bench"

## One figure: how it is drawn, where its feet stand, its coat and whether it is mirrored.
class Placed extends RefCounted:
	var _pose: ParkPeople.Pose
	var _at: Vector2
	var _coat: Color
	var _flip: bool

	func _init(pose: ParkPeople.Pose, at: Vector2, coat: Color, flip: bool) -> void:
		_pose = pose
		_at = at
		_coat = coat
		_flip = flip

	## How the figure is drawn.
	func pose() -> ParkPeople.Pose:
		return _pose

	## Where its feet stand.
	func at() -> Vector2:
		return _at

	## The colour its coat layer is tinted with, one of the crowd's own (`Palette.COATS`).
	func coat() -> Color:
		return _coat

	## Whether it is drawn mirrored.
	func is_flipped() -> bool:
		return _flip

## The region `pose`'s coat layer is drawn from.
static func body_of(pose: Pose) -> StringName:
	return BODY[pose]

## The region `pose`'s trim layer is drawn from.
static func trim_of(pose: Pose) -> StringName:
	return TRIM[pose]

## The ground a figure of `pose` with its feet at `at` is drawn over: its canvas, anchored at the
## bottom centre, the bench included for a seated one. Read off the region table, which answers with
## nothing acquired.
static func drawn_rect(pose: Pose, at: Vector2) -> Rect2:
	return Sprites.standing_rect(at, Vector2(AtlasTable.baked().native_size(body_of(pose))))

## **The people of the park on `block`**, laid out as `layout` carves it on `map`, kept clear of
## `standing`, the pictures the park already stands (its trees and its swing frame, each the
## ground it is drawn over): the grown-ups first, on the grass, then the children on the
## playground's sand where it has one. The same answer for the same city every time it is asked.
static func placed(map: CityMap, block: Vector2i, layout: BlockLayout,
		standing: Array[Rect2]) -> Array[Placed]:
	var found: Array[Placed] = []
	if not layout or not layout.has_open_ground():
		return found
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("park_people:%d:%d:%d" % [map.city_seed(), block.x, block.y])
	var taken: Array[Rect2] = standing.duplicate()
	var open := layout.open_ground()
	var block_area := float(map.lattice().block() * map.lattice().block())
	var lots := maxf(1.0, float(open.size.x * open.size.y) / block_area)
	var park := map.tile_rect_to_world(open)
	# A grown-up's picture stays off the playground, which is the children's, as well as off what
	# stands there.
	var off_the_sand: Array[Rect2] = []
	if layout.has_playground():
		off_the_sand.append(map.tile_rect_to_world(layout.playground_rect()))
	var grass := park.grow(-EDGE_INSET)
	var adults := roundi(ADULTS_PER_BLOCK * lots)
	var tries := 0
	var stood := 0
	while stood < adults and tries < adults * TRIES:
		tries += 1
		var pose := Pose.SITTING if rng.randf() < SITTING_SHARE else Pose.STANDING
		var at := Vector2(rng.randf_range(grass.position.x, grass.end.x),
				rng.randf_range(grass.position.y, grass.end.y))
		var coat := _coat(rng)
		var flip := rng.randf() < 0.5
		if map.tile_type_at_world(at) != GameEnums.TileType.PARK:
			continue
		if not map.is_open(map.world_to_tile(at)):
			continue
		var rect := drawn_rect(pose, at)
		if not park.encloses(rect) or _crowds(rect, taken) or _crowds(rect, off_the_sand):
			continue
		taken.append(rect)
		found.append(Placed.new(pose, at, coat, flip))
		stood += 1
	if not layout.has_playground():
		return found
	var sand := map.tile_rect_to_world(layout.playground_rect()).grow(-SAND_INSET)
	var children := CHILDREN + rng.randi_range(0, 1)
	tries = 0
	stood = 0
	while stood < children and tries < children * TRIES:
		tries += 1
		var at := Vector2(rng.randf_range(sand.position.x, sand.end.x),
				rng.randf_range(sand.position.y, sand.end.y))
		var coat := _coat(rng)
		var flip := rng.randf() < 0.5
		if map.tile_type_at_world(at) != GameEnums.TileType.PLAYGROUND:
			continue
		var rect := drawn_rect(Pose.CHILD, at)
		if _crowds(rect, taken):
			continue
		taken.append(rect)
		found.append(Placed.new(Pose.CHILD, at, coat, flip))
		stood += 1
	return found

## One of the crowd's own coats, rolled on `rng`.
static func _coat(rng: RandomNumberGenerator) -> Color:
	return Palette.COATS[rng.randi() % Palette.COATS.size()]

## Whether `rect`, with `ROOM` round it, overlaps any of `others`.
static func _crowds(rect: Rect2, others: Array[Rect2]) -> bool:
	var roomy := rect.grow(ROOM)
	for other in others:
		if roomy.intersects(other):
			return true
	return false
