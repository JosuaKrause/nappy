class_name ParkPeople
extends RefCounted
## **Where a park's people are, and who they are**: about half of the grown-ups sit on its benches and the others stand where
## there is a reason to, a parent at the sand, two talking beside a path, somebody alone at the open place, and children play in
## the sand, so a park has people in it as everywhere else in the city does (inbox #2077 in dappled-otter: "when starting the
## park should have people around as anywhere else"). Placed from the *city* seed, as the park's benches and trees are, so a
## retried day stands the same people where they stood, and so does every morning on which the same things stand in the park.
## Where a day's animals keep some ground, somebody is placed elsewhere, or a bench there stays empty.
##
## **Silent scenery, which is what keeps a park the quiet place it is**: a figure has no body, no
## field, no noise and is no crowd agent (`ParkFigure`), so the noise floor a park answers with, the
## crowd's sum, is what it was with nobody in it.
##
## **Checked before it is accepted, never thinned out afterwards**: somebody stands only where the room
## they keep (`ROOM_FOR`) is clear of every picture already standing in the park (`ParkFurniture.pictures()`) and of everybody
## else's room, on the park's grass off its paths; a child kneels on the playground's sand. A spot that fails is rolled again,
## a bounded number of times, and a park with too few reasons to stand holds fewer.
##
## Pure: handed the map and the block, it answers where each figure is, with no node and no scene, so a suite asks it of a
## generated map.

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
## The most who stand alone, and the parents at the sand of a larger park; a park of one block has one.
const ALONE := 2
const PARENTS := 2
## How far beside a path, the open place or the sand somebody stands, and how far apart two who talk are.
const BESIDE := Vector2(8.0, 14.0)
const BETWEEN_TWO := 22.0
## How far a child's feet stand in from the playground's own edge.
const SAND_INSET := 6.0
## The room a figure's picture keeps from every other picture in the park, in px each way, so no
## two read as one shape.
const ROOM := 4.0
## How many spots are rolled for each figure a park is owed before it makes do with fewer.
const TRIES := 12
## How many are rolled for somebody who stands beside a path: more, since crowns, benches, lamps and beds stand there too, and the
## first two who find no room are the last that are looked for.
const TRIES_BESIDE := 60

## **The room somebody who stands or plays is given**, in px across and up from their feet: what is kept clear of the trees
## and of one another. It is a size of its own and not the size of a picture, so a new picture moves nobody. Who sits has the
## bench's (`ParkSeat.drawn()`).
const ROOM_FOR := {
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

	## Where they are: the feet, and for who sits the middle of the bench.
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

## A grown-up who has a place: how they are there, and the way they face.
class _Stood extends RefCounted:
	var at: Vector2
	var pose: Pose
	var way: StringName

	func _init(there: Vector2, as_pose: Pose, facing: StringName) -> void:
		at = there
		pose = as_pose
		way = facing

## **The people of the park on `block`**, carved as `layout` on `map`, clear of what stands there and of `kept_clear`, the
## ground the day's animals keep: the grown-ups first, then the children on the playground's sand where it has one. The same
## answer for the same city every time it is asked.
##
## **Who they are moves nobody**: it is worked out from the place, after it is found and on no stream of the city's.
static func placed(map: CityMap, block: Vector2i, layout: BlockLayout, kept_clear: Array[Rect2]) -> Array[Placed]:
	var found: Array[Placed] = []
	if not layout or not layout.has_open_ground():
		return found
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("park_people:%d:%d:%d" % [map.city_seed(), block.x, block.y])
	var furniture := map.park_furniture(block)
	var taken := furniture.pictures()
	taken.append_array(kept_clear)
	var open := layout.open_ground()
	var lots := maxf(1.0, float(open.get_area()) / float(map.lattice().block_size().x * map.lattice().block_size().y))
	var adults := roundi(ADULTS_PER_BLOCK * lots)
	var stood := _seated(rng, furniture.benches(), ceili(adults * SITTING_SHARE), kept_clear)
	_stand_the_others(rng, map.park_layout(block), adults, lots, taken, stood)
	var spots: Array[Vector2] = []
	for somebody in stood:
		spots.append(somebody.at)
	var dealt := _dealt(spots, ParkPersonLook.GROWN_UPS, _first_dealt(map, block))
	for number in stood.size():
		found.append(Placed.new(spots[number], _coat(rng), ParkPersonLook.new(stood[number].pose, dealt[number],
				stood[number].way), _roll_of(map, spots[number])))
	if layout.has_playground():
		found.append_array(_at_play(rng, map, block, map.tile_rect_to_world(layout.playground_rect()), taken))
	return found

## Who sits: `many` at the most, each on a bench of their own, drawn on `rng`; nobody where the day's animals are.
static func _seated(rng: RandomNumberGenerator, benches: Array[ParkFurniture.Bench], many: int,
		kept_clear: Array[Rect2]) -> Array[_Stood]:
	var found: Array[_Stood] = []
	var free: Array[ParkFurniture.Bench] = []
	free.assign(benches.filter(func(bench: ParkFurniture.Bench) -> bool: return not _crowds(bench.drawn(), kept_clear)))
	while found.size() < many and not free.is_empty():
		var bench: ParkFurniture.Bench = free.pop_at(rng.randi_range(0, free.size() - 1))
		found.append(_Stood.new(bench.at(), Pose.SITTING, bench.way()))
	return found

## Stands grown-ups into `stood` until there are `adults`, each with a reason to be there: at the sand, talking in pairs beside a
## path, and at most `ALONE` at the open place. Their room goes into `taken`.
static func _stand_the_others(rng: RandomNumberGenerator, park: ParkLayout, adults: int, lots: float, taken: Array[Rect2],
		stood: Array[_Stood]) -> void:
	var sand: Array[Rect2] = []
	if park.sand().has_area():
		sand.append(park.sand_ground())
	var runs: Array[Rect2] = []
	for way in park.paths().runs():
		runs.append_array(way.straights())
	var place: Array[Rect2] = []
	if park.paths().place() != &"":
		var rim: Vector2 = ParkPaths.PLACES[park.paths().place()]
		place.append(Rect2(park.paths().meets() - rim, rim * 2.0))
	var parents := PARENTS if lots > 1.5 else 1
	for _parent in parents:
		if stood.size() < adults:
			_stand_beside(rng, park, sand, 1, taken, stood)
	while stood.size() + 2 <= adults and _stand_beside(rng, park, runs, 2, taken, stood):
		pass
	for _one in ALONE:
		if stood.size() < adults:
			_stand_beside(rng, park, place, 1, taken, stood)

## Stands `many`, one or two who talk, beside one of `grounds`. Whether there was room.
static func _stand_beside(rng: RandomNumberGenerator, park: ParkLayout, grounds: Array[Rect2], many: int, taken: Array[Rect2],
		stood: Array[_Stood]) -> bool:
	if grounds.is_empty():
		return false
	for _try in TRIES_BESIDE:
		var ground := grounds[rng.randi_range(0, grounds.size() - 1)]
		var off := rng.randf_range(BESIDE.x, BESIDE.y)
		var along := Vector2(rng.randf(), rng.randf())
		var at := ground.position + ground.size * along
		var way := ParkPersonLook.SOUTH
		match rng.randi_range(0, 3):
			0: at.y = ground.position.y - off
			1:
				at.y = ground.end.y + off
				way = ParkPersonLook.EAST if along.x < 0.5 else ParkPersonLook.WEST
			2:
				at.x = ground.position.x - off
				way = ParkPersonLook.EAST
			3:
				at.x = ground.end.x + off
				way = ParkPersonLook.WEST
		at = at.round()
		var there: Array[_Stood] = [_Stood.new(at, Pose.STANDING, way)]
		if many == 2:
			there = [_Stood.new(at, Pose.STANDING, ParkPersonLook.EAST),
					_Stood.new(at + Vector2(BETWEEN_TWO, 0.0), Pose.STANDING, ParkPersonLook.WEST)]
		if there.all(func(one: _Stood) -> bool: return _may_stand(park, one.at, taken)):
			stood.append_array(there)
			for one in there:
				taken.append(_room_at(Pose.STANDING, one.at))
			return true
	return false

## Whether a grown-up may stand at `at`: on the grass, with their room inside the park and clear of what is `taken`.
static func _may_stand(park: ParkLayout, at: Vector2, taken: Array[Rect2]) -> bool:
	var room := _room_at(Pose.STANDING, at)
	var feet := Rect2(at - Vector2(6.0, 4.0), Vector2(12.0, 8.0))
	return park.lawn().encloses(room.merge(feet)) and park.is_clear(feet) \
			and not _crowds(room, taken)

## The children on the playground's `whole_sand`, in its northern half, so that the way to the swing is free.
static func _at_play(rng: RandomNumberGenerator, map: CityMap, block: Vector2i, whole_sand: Rect2, taken: Array[Rect2]) -> Array[Placed]:
	var found: Array[Placed] = []
	var sand := whole_sand.grow(-SAND_INSET)
	var children := CHILDREN + rng.randi_range(0, 1)
	var spots: Array[Vector2] = []
	var coats: Array[Color] = []
	var tries := 0
	while spots.size() < children and tries < children * TRIES:
		tries += 1
		var at := Vector2(rng.randf_range(sand.position.x, sand.end.x), rng.randf_range(sand.position.y, sand.get_center().y))
		var coat := _coat(rng)
		var rect := _room_at(Pose.CHILD, at)
		if _crowds(rect, taken):
			continue
		taken.append(rect)
		spots.append(at)
		coats.append(coat)
	# The way each child faces waits for all of them to be placed, so that nobody's sand is under another.
	var dealt := _dealt(spots, ParkPersonLook.CHILDREN, _first_dealt(map, block))
	for number in spots.size():
		var roll := _roll_of(map, spots[number])
		var way := _way_to_play(spots[number], roll, whole_sand, taken)
		var play_ground: Rect2 = ParkPersonLook.PLAY_GROUND[way]
		taken.append(Rect2(spots[number] + play_ground.position, play_ground.size))
		found.append(Placed.new(spots[number], coats[number], ParkPersonLook.new(Pose.CHILD, dealt[number], way,
				ParkPersonClock.PLAYS[absi(roll / 8) % ParkPersonClock.PLAYS.size()]), roll))
	return found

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
