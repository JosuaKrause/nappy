class_name ParkPeople
extends RefCounted
## **Where a park's people are, and who they are**: the figures every park has, seated on a bench or standing
## on the grass, and children at its playground, so a park has people in it as everywhere else in
## the city does (inbox #2077 in dappled-otter: "when starting the park should have people around as
## anywhere else"). Placed from the *city* seed, as the park's trees are, so a retried day stands
## the same people where they stood, and so does every morning on which the same things stand in the park. Where
## a day's animals keep some ground, somebody is placed elsewhere: most of the other grown-ups keep their places
## and coats but may have another head (`_dealt()`), and the children may be placed anew.
##
## **Silent scenery, which is what keeps a park the quiet place it is**: a figure has no body, no
## field, no noise and is no crowd agent (`ParkFigure`), so the noise floor a park answers with, the
## crowd's sum, is what it was with nobody in it.
##
## **Checked before it is accepted, never thinned out afterwards**: a figure stands only where the room
## it keeps (`ROOM_FOR`) is clear of every picture already standing in the park (its trees, its swing
## frame) and of every other figure's room, and stays on the park's open ground; a grown-up's feet stand
## on the grass and a child's on the playground's sand. **A bench stands beside a path**, the open place or the playground, its
## front to it and never on it *(inbox #2672 in round-heron: "park benches and playgrounds should go next to paths")*: where
## one may stand is the park's layout's to say (`ParkLayout.bench_places()`), and who finds none free is not there. A spot that fails is rolled again, a bounded
## number of times, and a park too full of trees for every figure it is owed holds fewer.
##
## Pure: handed the map, the block, its layout and what already stands in it, it answers where each
## figure stands, with no node and no scene, so a suite asks it of a generated map.

## The three ways one of the park's people is drawn: seated on a bench, standing, a child at play.
enum Pose { SITTING, STANDING, CHILD }

## **Grown-ups per block's worth of a park's open ground**: three for every block's area of tiles
## (10 by 12), the unit the park's trees are counted in (`ParkTrees`). A four-block calm zone's
## lot takes in the streets it absorbs, 27 tiles by 30, so it stands 20 grown-ups against a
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
## The grass between one bench and the next, in px, so that two do not read as one long one.
const BETWEEN_BENCHES := 40.0
## How many spots are rolled for each figure a park is owed before it makes do with fewer.
const TRIES := 12

## **The room each of them is given**, in px across and up from their feet: what is kept clear of the trees
## and of one another, the bench included for who sits on one. It is a size of its own and not the size of a
## picture, so a new picture moves nobody.
const ROOM_FOR := {
	Pose.SITTING: Vector2(32.0, 31.0),
	Pose.STANDING: Vector2(18.0, 38.0),
	Pose.CHILD: Vector2(14.0, 26.0),
}

## One figure: where they are placed, their coat, who they are and the way they face, and the number their
## clock runs by.
class Placed extends RefCounted:
	var _at: Vector2
	var _coat: Color
	var _look: ParkPersonLook
	var _roll: int

	func _init(at: Vector2, coat: Color, look: ParkPersonLook, roll: int) -> void:
		_at = at
		_coat = coat
		_look = look
		_roll = roll

	## Whether they sit, stand or play.
	func pose() -> ParkPeople.Pose:
		return _look.kind()

	## Where they are: the feet, and for who sits the foot of the bench.
	func at() -> Vector2:
		return _at

	## The colour their coat is tinted with, one of the crowd's own (`Palette.COATS`).
	func coat() -> Color:
		return _coat

	## Who they are and the way they face, as they are drawn.
	func look() -> ParkPersonLook:
		return _look

	## What their clock is drawn from (`ParkPersonClock`): the run's city and the place, so no two in a city
	## share one and each is the same every morning.
	func roll() -> int:
		return _roll

## The room somebody of `pose` at `at` is given (`ROOM_FOR`), as world ground.
static func _room_at(pose: Pose, at: Vector2) -> Rect2:
	var room: Vector2 = ROOM_FOR[pose]
	return Sprites.standing_rect(at, room)

## The ground the bench of somebody who sits at `at` is given.
static func bench_at(at: Vector2) -> Rect2:
	return _room_at(Pose.SITTING, at)

## The pictures the park carved as `layout` stands before its people come: its swing frame and `trees`, each the ground it is
## drawn over.
static func pictures_round(map: CityMap, layout: BlockLayout, trees: Array[ParkTrees.Planted]) -> Array[Rect2]:
	var found: Array[Rect2] = []
	if layout.has_playground():
		found.append(Sprites.standing_rect(map.swing_position(layout.playground_rect()), Vector2(AtlasTable.baked().native_size(Prop.SWING_FRAME))))
	for tree in trees:
		found.append(Sprites.standing_rect(tree.at(), TreePictures.drawn_size(tree.variant(), tree.scale())))
	return found

## **The people of the park on `block`**, laid out as `layout` carves it on `map`, kept clear of
## `standing`, the pictures the park already stands (its trees and its swing frame, each the
## ground it is drawn over): the grown-ups first, on the grass, then the children on the
## playground's sand where it has one. The same answer for the same city every time it is asked.
##
## **Who they are and the way they face move nobody**: both are worked out from the place, after it is found
## and on no stream of the city's, so where people are and in which coat is what the placing alone decides.
static func placed(map: CityMap, block: Vector2i, layout: BlockLayout,
		standing: Array[Rect2]) -> Array[Placed]:
	var found: Array[Placed] = []
	if not layout or not layout.has_open_ground():
		return found
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("park_people:%d:%d:%d" % [map.city_seed(), block.x, block.y])
	var taken: Array[Rect2] = standing.duplicate()
	var open := layout.open_ground()
	var block_area := float(map.lattice().block_size().x * map.lattice().block_size().y)
	var lots := maxf(1.0, float(open.size.x * open.size.y) / block_area)
	var park := map.tile_rect_to_world(open)
	var off_the_sand := _off_the_sand(map, layout)
	var grass := park.grow(-EDGE_INSET)
	var adults := roundi(ADULTS_PER_BLOCK * lots)
	var bench_places := map.park_layout(block).bench_places(ROOM_FOR[Pose.SITTING])
	var benches: Array[Rect2] = []
	var spots: Array[Vector2] = []
	var coats: Array[Color] = []
	var poses: Array[Pose] = []
	var tries := 0
	while spots.size() < adults and tries < adults * TRIES:
		tries += 1
		# Whoever comes first sits, while every place beside the paths is still free, so that a small park has its bench.
		var pose := Pose.SITTING if rng.randf() < SITTING_SHARE or tries == 1 else Pose.STANDING
		var at := Vector2(rng.randf_range(grass.position.x, grass.end.x),
				rng.randf_range(grass.position.y, grass.end.y))
		if pose == Pose.SITTING:
			# All that is asked of a spot is asked here, so that no place is picked and then refused.
			var free := _sittable(map, bench_places, park, taken, off_the_sand).filter(func(place: Vector2) -> bool:
					var bench := bench_at(place)
					return not benches.any(func(other: Rect2) -> bool: return other.grow(BETWEEN_BENCHES).intersects(bench)))
			var pick := rng.randf()
			if free.is_empty():
				continue
			at = free[int(pick * free.size())]
		var coat := _coat(rng)
		# One number of the stream goes unused, so that everybody after this one is where they are.
		rng.randf()
		var rect := _room_at(pose, at)
		if not _may_stand(map, at, rect, park, taken, off_the_sand):
			continue
		if pose == Pose.SITTING:
			benches.append(rect)
		taken.append(rect)
		spots.append(at)
		coats.append(coat)
		poses.append(pose)
	var dealt := _dealt(spots, ParkPersonLook.GROWN_UPS, _first_dealt(map, block))
	for number in spots.size():
		var roll := _roll_of(map, spots[number])
		var way := ParkPersonLook.SOUTH if poses[number] == Pose.SITTING \
				else ParkPersonLook.WAYS[absi(roll) % ParkPersonLook.WAYS.size()]
		found.append(Placed.new(spots[number], coats[number],
				ParkPersonLook.new(poses[number], dealt[number], way), roll))
	if not layout.has_playground():
		return found
	var sand := map.tile_rect_to_world(layout.playground_rect()).grow(-SAND_INSET)
	var children := CHILDREN + rng.randi_range(0, 1)
	spots.clear()
	coats.clear()
	tries = 0
	while spots.size() < children and tries < children * TRIES:
		tries += 1
		var at := Vector2(rng.randf_range(sand.position.x, sand.end.x),
				rng.randf_range(sand.position.y, sand.end.y))
		var coat := _coat(rng)
		# One number of the stream goes unused, so that everybody after this one is where they are.
		rng.randf()
		if map.tile_type_at_world(at) != GameEnums.TileType.PLAYGROUND:
			continue
		var rect := _room_at(Pose.CHILD, at)
		if _crowds(rect, taken):
			continue
		taken.append(rect)
		spots.append(at)
		coats.append(coat)
	# The way each child faces waits for all of them to be placed, so that nobody's sand is under another.
	dealt = _dealt(spots, ParkPersonLook.CHILDREN, _first_dealt(map, block))
	var whole_sand := map.tile_rect_to_world(layout.playground_rect())
	for number in spots.size():
		var roll := _roll_of(map, spots[number])
		var way := _way_to_play(spots[number], roll, whole_sand, taken)
		var play_ground: Rect2 = ParkPersonLook.PLAY_GROUND[way]
		taken.append(Rect2(spots[number] + play_ground.position, play_ground.size))
		found.append(Placed.new(spots[number], coats[number], ParkPersonLook.new(Pose.CHILD, dealt[number], way,
				ParkPersonClock.PLAYS[absi(roll / 8) % ParkPersonClock.PLAYS.size()]), roll))
	return found

## **The ground each bench that could stand in the park on `block` keeps to itself before anybody is there**, with
## `standing` the pictures the park already stands (`pictures_round()`): for every place the first grown-up may sit at
## (`placed()`), the bench's ground with `ROOM` round it. The first grown-up placed sits, so the park has its bench unless
## what else is stood clear of (`standing` to `placed()`) reaches into every one of these. None where no people stand.
static func bench_room(map: CityMap, block: Vector2i, layout: BlockLayout, standing: Array[Rect2]) -> Array[Rect2]:
	var found: Array[Rect2] = []
	if not layout or not layout.has_open_ground():
		return found
	var places := map.park_layout(block).bench_places(ROOM_FOR[Pose.SITTING])
	for place: Vector2 in _sittable(map, places, map.tile_rect_to_world(layout.open_ground()), standing, _off_the_sand(map, layout)):
		found.append(bench_at(place).grow(ROOM))
	return found

## The ground a grown-up's picture stays off besides what stands there: the playground's, which is the children's.
static func _off_the_sand(map: CityMap, layout: BlockLayout) -> Array[Rect2]:
	var found: Array[Rect2] = []
	if layout.has_playground():
		found.append(map.tile_rect_to_world(layout.playground_rect()))
	return found

## Those of `places` (`ParkLayout.bench_places()`) a grown-up of the open `park` may sit at with `taken` standing and off
## the sand. A place as far in as `EDGE_INSET` is far enough in from the east and south edges too, which `has_point()` would
## leave out.
static func _sittable(map: CityMap, places: Array[Vector2], park: Rect2, taken: Array[Rect2], off_the_sand: Array[Rect2]) -> Array:
	var grass := park.grow(-EDGE_INSET)
	return places.filter(func(place: Vector2) -> bool:
			return place == place.clamp(grass.position, grass.end) and _may_stand(map, place, bench_at(place), park, taken, off_the_sand))

## Whether a grown-up may be at `at` with `room` kept for them: on the grass of the open `park`, with their room inside
## it, clear of what is `taken` and off the sand.
static func _may_stand(map: CityMap, at: Vector2, room: Rect2, park: Rect2, taken: Array[Rect2], off_the_sand: Array[Rect2]) -> bool:
	return map.tile_type_at_world(at) == GameEnums.TileType.PARK and map.is_open(map.world_to_tile(at)) \
			and park.encloses(room) and not _crowds(room, taken) and not _crowds(room, off_the_sand)

## Which of `models` each of the people at `spots` is, in the order of `spots`, so that nobody is the double
## of the one nearest them: of two who look alike somebody else always stands nearer to each.
##
## Whoever is nearest somebody is dealt before them, and each is dealt the model whose nearest bearer is
## farthest away, one nobody bears yet before any other. So the nearest one's is the last they would get, and
## nobody is there twice before everybody is there once. `first` is the model the dealing begins with. Worked
## out from the places alone.
static func _dealt(spots: Array[Vector2], models: Array[StringName], first: int) -> Array[StringName]:
	var dealt: Array[StringName] = []
	dealt.resize(spots.size())
	dealt.fill(&"")
	var number := 0
	for start in spots.size():
		# From somebody to whoever is nearest them, and on, until one who is dealt or two who are each other's.
		var chain: Array[int] = []
		var next := start
		while next >= 0 and dealt[next] == &"" and not chain.has(next):
			chain.append(next)
			next = _nearest_to(spots, next)
		chain.reverse()
		for somebody in chain:
			var best := -1.0
			var who := &""
			for turn in models.size():
				var model := models[(first + number + turn) % models.size()]
				var away := INF
				for other in spots.size():
					if dealt[other] == model:
						away = minf(away, spots[somebody].distance_squared_to(spots[other]))
				if away > best:
					best = away
					who = model
			dealt[somebody] = who
			number += 1
	return dealt

## The one of `spots` nearest the one numbered `somebody`, or -1 where there is no other.
static func _nearest_to(spots: Array[Vector2], somebody: int) -> int:
	var nearest := -1
	for other in spots.size():
		if other != somebody and (nearest < 0 or spots[somebody].distance_squared_to(spots[other])
				< spots[somebody].distance_squared_to(spots[nearest])):
			nearest = other
	return nearest

## Where the dealing of the modelled people begins on `block`, so two parks do not begin with the same one.
static func _first_dealt(map: CityMap, block: Vector2i) -> int:
	return absi(hash("park_people_dealt:%d:%d:%d" % [map.city_seed(), block.x, block.y])) \
			% ParkPersonLook.GROWN_UPS.size()

## The number everything of one person's own is drawn from: the run's city and the place they are in.
static func _roll_of(map: CityMap, at: Vector2) -> int:
	return hash("park_person:%d:%s" % [map.city_seed(), at])

## The way a child at `at` faces: the first from the child's own `roll` on whose play (`PLAY_GROUND`) lies
## wholly on the `sand` and under nothing of `taken`, or the first that lies on the sand, or simply the first.
static func _way_to_play(at: Vector2, roll: int, sand: Rect2, taken: Array[Rect2]) -> StringName:
	var ways := ParkPersonLook.WAYS
	var on_the_sand := &""
	for turn in ways.size():
		var way := ways[(absi(roll) + turn) % ways.size()]
		var ground: Rect2 = ParkPersonLook.PLAY_GROUND[way]
		var there := Rect2(at + ground.position, ground.size)
		if not sand.encloses(there):
			continue
		if on_the_sand == &"":
			on_the_sand = way
		var own := _room_at(Pose.CHILD, at)
		if taken.all(func(other: Rect2) -> bool: return other == own or not there.intersects(other)):
			return way
	return on_the_sand if on_the_sand != &"" else ways[absi(roll) % ways.size()]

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
