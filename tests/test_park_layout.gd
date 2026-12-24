extends RefCounted
## `ParkLayout`, how a park is laid out, on ground drawn here: its paths, its open place and the playground beside a path, for
## open parks of every size, for ways in handed to it, for a playground that already lies there and where
## there is no room. It is handed plain numbers and needs no map. Every park of generated cities is `tests/test_generator.gd`'s.

const FIRST := Vector2i(40, 60)
## A park of the smallest block a run is started on, one of the game's, one of a deeper block, the long ones and one of four blocks, in tiles.
const SIZES: Array[Vector2i] = [Vector2i(8, 8), Vector2i(10, 10), Vector2i(10, 12), Vector2i(27, 10), Vector2i(10, 26), Vector2i(27, 26)]
const NUMBERS := 40

func run(t: TestRunner) -> void:
	_test_every_open_park_is_laid_out(t)
	_test_the_paths_come_out_where_the_ways_in_are(t)
	_test_a_park_two_blocks_wide_has_the_large_playground(t)
	_test_a_playground_that_lies_there_stays_and_a_path_runs_along_it(t)
	_test_straight_paths_have_no_curve(t)
	_test_a_bench_stands_before_a_path_and_not_on_it(t)
	_test_a_middle_moves_no_path_and_no_playground(t)
	_test_ground_with_no_room_has_no_paths(t)

func _ground(size: Vector2i) -> Rect2i:
	return Rect2i(FIRST, size)

func _entrance(side: Vector2i, at := INF) -> ParkLayout.Entrance:
	return ParkLayout.Entrance.new(side, at)

func _park(size: Vector2i, number: int, ways_in: Array[ParkLayout.Entrance] = [],
		style := ParkLayout.Style.SWINGING, lies := Rect2i(), middle := &"") -> ParkLayout:
	return ParkLayout.new(TileGrid.even(), _ground(size), number, ways_in, style, lies, middle)

## What is wrong with `park` on `lawn`, empty where nothing is: it has an open place on the lawn and off its middle, its ways
## turn no corner and end at the lawn's edge, its playground lies along one of them, and gravel leads from there to its floor.
static func faults(park: ParkLayout, lawn: Rect2, sand: Rect2) -> Array[String]:
	var found: Array[String] = []
	var paths := park.paths()
	if paths.place() == &"":
		found.append("no paths")
		return found
	var half: Vector2 = ParkPaths.PLACES[paths.place()]
	if not lawn.grow(-8.0).encloses(Rect2(paths.meets() - half, half * 2.0)):
		found.append("the open place is not on the lawn")
	if paths.meets().distance_to(lawn.get_center()) < 4.0:
		found.append("the open place is the middle itself")
	for way in paths.runs():
		var points := way.points()
		var side := Vector2(way.toward())
		if points[0] != paths.meets() or lawn.grow(-0.5).has_point(points[-1]) or not lawn.grow(0.5).has_point(points[-1]):
			found.append("a way does not run from the open place to the edge")
		for index in range(1, points.size()):
			var gone := points[index] - points[index - 1]
			var along := gone.dot(side)
			var aside := absf(gone.dot(Vector2(side.y, side.x)))
			if along <= 0.0 or aside > 0.0 and ParkPaths.CURVES.get(int(aside)) != int(along):
				found.append("a way turns a corner")
	for ground in paths.ground():
		if ground.intersects(sand.grow(-2.5)):
			found.append("gravel under the playground")
			break
	if not _borders(paths, sand):
		found.append("the playground borders on no path")
	if not paths.ground().any(park.way_in().intersects) or not sand.grow(0.5).intersects(park.way_in()) or sand.intersects(park.way_in()):
		found.append("no gravel leads to the playground's floor")
	return found

## Whether a straight length of a way runs along one whole side of `sand`, a strip of grass between them that a lamp has room on.
static func _borders(paths: ParkPaths, sand: Rect2) -> bool:
	for way in paths.runs():
		var up := way.toward().x == 0
		var points := way.points()
		for index in range(1, points.size()):
			var run := Rect2(points[index - 1], Vector2.ZERO).expand(points[index])
			if up and run.size.x == 0.0 and run.position.y <= sand.position.y and run.end.y >= sand.end.y:
				var gap := maxf(sand.position.x - run.position.x, run.position.x - sand.end.x) - 20.0
				if absf(gap - 18.0) <= 2.0:
					return true
			if not up and run.size.y == 0.0 and run.position.x <= sand.position.x and run.end.x >= sand.end.x:
				var gap := maxf(sand.position.y - run.position.y, run.position.y - sand.end.y) - 21.0
				if absf(gap - 18.0) <= 2.0:
					return true
	return false

func _check_all(t: TestRunner, named: String, size: Vector2i, laid: Callable) -> void:
	var grid := TileGrid.even()
	var wrong: Array[String] = []
	for number in NUMBERS:
		var park: ParkLayout = laid.call(number)
		var why := faults(park, grid.rect_of(_ground(size)), grid.rect_of(park.playground()))
		if not _ground(size).grow(-1).encloses(park.playground()):
			why.append("the playground lies on the park's edge")
		if not why.is_empty():
			wrong.append("%d: %s" % [number, why])
	t.check(wrong.is_empty(), "%s of %s tiles is laid out for every number (not %s)" % [named, size, wrong.slice(0, 4)])

func _test_every_open_park_is_laid_out(t: TestRunner) -> void:
	for size in SIZES:
		_check_all(t, "an open park", size, func(number: int) -> ParkLayout: return _park(size, number))
		var sides := {}
		var places := {}
		for number in NUMBERS:
			var park := _park(size, number)
			sides[park.paths().runs().size()] = true
			places[park.playground()] = true
			t.check(_park(size, number).playground() == park.playground() and _park(size, number).paths().meets() == park.paths().meets(),
					"the same number lays the same park")
		t.check(sides.keys() == ([3] if maxi(size.x, size.y) <= 12 else [4]),
				"a park of %s tiles has a way in on each side, one of one block leaves a side out (%s)" % [size, sides.keys()])
		t.check(places.size() > 1, "and the playground is not always in one place (%d)" % places.size())

## The gaps of a hedge, 64 px wide, so that a path 40 px wide lies in one while it comes out no more than 12 px off its middle:
## near the middle of their sides, and not on one line with each other.
func _test_the_paths_come_out_where_the_ways_in_are(t: TestRunner) -> void:
	var size := Vector2i(27, 26)
	var lawn := TileGrid.even().rect_of(_ground(size))
	var middle := lawn.get_center()
	for gaps: Array in [[_entrance(Vector2i.UP, middle.x - 48.0), _entrance(Vector2i.LEFT, middle.y + 32.0)],
			[_entrance(Vector2i.UP, middle.x + 16.0), _entrance(Vector2i.DOWN, middle.x + 16.0),
			_entrance(Vector2i.LEFT, middle.y), _entrance(Vector2i.RIGHT, middle.y)]]:
		var ways_in: Array[ParkLayout.Entrance] = []
		ways_in.assign(gaps)
		_check_all(t, "a park with %d ways in" % ways_in.size(), size, func(number: int) -> ParkLayout: return _park(size, number, ways_in))
		var missed := 0
		for number in NUMBERS:
			var paths := _park(size, number, ways_in).paths()
			for way_in in ways_in:
				var end := Vector2.INF
				for way in paths.runs():
					if way.toward() == way_in.side():
						end = way.points()[-1]
				missed += int(absf((end.x if way_in.side().x == 0 else end.y) - way_in.at()) > 12.0)
			missed += absi(paths.runs().size() - ways_in.size())
		t.check(missed == 0, "a path comes out at each of the %d ways in and nowhere else (%d miss)" % [ways_in.size(), missed])

## Every piece has its place where the park is wide enough for that and all its paths, on every number, and the swings alone
## elsewhere.
func _test_a_park_two_blocks_wide_has_the_large_playground(t: TestRunner) -> void:
	for size in SIZES:
		var found := {}
		for number in NUMBERS:
			found[_park(size, number).playground().size] = true
		t.check(found.keys() == [ParkLayout.LARGE if size.x > 20 and size.y >= 12 else ParkLayout.SMALL],
				"a park of %s tiles has the playground it has room for (%s)" % [size, found.keys()])

## Where an authored scene's playground lies in a park of one block, and of four.
func _test_a_playground_that_lies_there_stays_and_a_path_runs_along_it(t: TestRunner) -> void:
	var none: Array[ParkLayout.Entrance] = []
	for given: Array in [[Vector2i(10, 10), Rect2i(1, 1, 4, 4)], [Vector2i(10, 10), Rect2i(3, 3, 3, 3)],
			[Vector2i(27, 26), Rect2i(5, 4, 4, 3)]]:
		var size: Vector2i = given[0]
		var there: Rect2i = given[1]
		there.position += FIRST
		var park := _park(size, 7, none, ParkLayout.Style.SWINGING, there)
		var grid := TileGrid.even()
		t.check(park.playground() == there, "the playground at %s stays" % there)
		var why := faults(park, grid.rect_of(_ground(size)), grid.rect_of(there))
		t.check(why.is_empty(), "and a path runs along it (%s)" % [why])

func _test_straight_paths_have_no_curve(t: TestRunner) -> void:
	var size := Vector2i(27, 26)
	var none: Array[ParkLayout.Entrance] = []
	_check_all(t, "a square", size, func(number: int) -> ParkLayout: return _park(size, number, none, ParkLayout.Style.STRAIGHT))
	var curves := [0, 0]
	for number in NUMBERS:
		for style: int in 2:
			for way in _park(size, number, none, style as ParkLayout.Style).paths().runs():
				curves[style] += way.curves()
	t.check(int(curves[ParkLayout.Style.STRAIGHT]) == 0 and int(curves[ParkLayout.Style.SWINGING]) > 0,
			"straight paths have no curve and swinging ones do (%s)" % [curves])

## A bench's front is at gravel or the playground and none of its foot is on it, whichever way it faces, and there are places for each way.
func _test_a_bench_stands_before_a_path_and_not_on_it(t: TestRunner) -> void:
	for size in SIZES:
		var ways := {}
		var without := 0
		var on_it := 0
		var away := 0
		for number in NUMBERS:
			var park := _park(size, number)
			var spots := park.bench_spots()
			without += int(spots.is_empty())
			for spot in spots:
				ways[spot.way()] = true
				var foot := ParkSeat.foot(spot.way())
				foot.position += spot.at()
				on_it += int(not park.is_clear(foot))
				away += int(park.is_clear(Rect2(foot.position + ParkSeat.FACES[spot.way()] * 10.0, foot.size)))
		t.check(without == 0 and on_it == 0 and away == 0,
				"every park of %s has places for benches, off gravel and playground and with one of them right before it (%d, %d, %d)"
				% [size, without, on_it, away])
		t.check(ways.size() == ParkSeat.FACES.size(), "facing every way (%s)" % [ways.keys()])

## **What stands in a park's middle changes no tile of a city**, so a run that is saved goes on in the same one: the playground and the
## paths lie where they lay with nothing there. And a bench at the open place leaves her way to the foot of what stands there.
func _test_a_middle_moves_no_path_and_no_playground(t: TestRunner) -> void:
	var none: Array[ParkLayout.Entrance] = []
	var moved := 0
	var tight := 0
	for size in SIZES:
		for middle: StringName in [&"fountain", &"statue", &"round_bed"]:
			for number in NUMBERS:
				var bare := _park(size, number)
				var park := _park(size, number, none, ParkLayout.Style.SWINGING, Rect2i(), middle)
				var runs := func(of: ParkLayout) -> Array: return of.paths().runs().map(
						func(way: ParkPaths.Way) -> PackedVector2Array: return way.points())
				moved += int(park.playground() != bare.playground() or park.paths().meets() != bare.paths().meets() or runs.call(park) != runs.call(bare)
						or park.paths().place() != bare.paths().place())
				t.check(park.middle() == middle, "a park with an open place has its %s" % middle)
				var foot: Rect2 = ParkThings.FEET[middle]
				foot.position += park.paths().meets()
				for spot in park.bench_spots():
					var bench := ParkSeat.foot(spot.way())
					bench.position += spot.at()
					var off := foot.get_center() - bench.get_center()
					var face: Vector2 = ParkSeat.FACES[spot.way()]
					# Straight before it, where nothing but the room between them keeps the two apart.
					if spot.is_by_the_place() and off.dot(face) > 0.0 and absf(off.dot(Vector2.ONE - face.abs())) < 24.0:
						tight += int(foot.grow(Tuning.PLAYER_BODY_RADIUS * 2.0 - 1.0).intersects(bench))
	t.check(moved == 0, "nothing in the middle moves a path or the playground (%d did)" % moved)
	t.check(tight == 0, "she passes between the middle and a bench before it (%d too near)" % tight)

func _test_ground_with_no_room_has_no_paths(t: TestRunner) -> void:
	for size: Vector2i in [Vector2i(3, 3), Vector2i(30, 3), Vector2i(5, 5)]:
		var park := _park(size, 3)
		t.check(park.paths().place() == &"" and park.paths().runs().is_empty(), "a lawn of %s tiles has no paths" % size)
		t.check(park.playground().has_area() == _ground(size).grow(-1).encloses(Rect2i(FIRST + Vector2i.ONE, ParkLayout.SMALL)),
				"and a playground where one fits")
