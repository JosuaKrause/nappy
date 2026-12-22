extends RefCounted
## A used calm area is shut by the events placed in it, as before, and no route of the day goes
## through it. One used area, at most once a run and no earlier than act III, is fenced instead.
## *(PLAYTEST-140, statement 8: "a used park is shut by the events placed in it, as before... and no
## route of the day goes through it"; statement 9: "doing it for one park, sure, more towards the
## later stages of the game once but not for regular".)*
##
## `ClosurePlanner.calm_to_shut()` decides which used areas come off today's route tree at
## `CityMap.repaint()`; `RouteTree` plans around all of them; `DawnSpoilers`
## spoils every one of them except `CityMap.fenced_park_block()`, the one the run
## ever fences (`ClosurePlanner.plan_day` hands `City` its `ParkClosure`). This suite asks all of
## that over a sweep of seeds and days, with the used areas an act would actually have, and once
## with every calm area used to make the guarantee's refusals happen.
##
## **A combined suite, for a stated reason**: the guarantee spans the closure planner (which used areas
## come off the route), the route tree (nothing routes through one) and the dawn's spoilers (the
## events spoil every one but the fenced park), so the real maps of a sweep of seeds are asked all
## three at once.

const SEEDS := 6
const BASE_SEED := 14040
## The sweep `_test_a_carried_fence_keeps_two_calm_areas_on_the_tree` walks, on the same seed
## spacing: a carried fence needs a fence chosen first, so it takes more seeds than the others.
const CARRIED_SEEDS := 40
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const RecordingSceneryDrawer := preload("res://tests/recording_scenery_drawer.gd")

var _maps: Array[CityMap] = []

## The run's mast sites on each city as it was built, worked out once and kept for the run as
## the game does (`EventWorld.work_out_mast_sites()`), by the city's seed.
var _mast_sites := {}

func _masts_of(map: CityMap) -> Array[MastSites.Site]:
	var sites: Array[MastSites.Site] = _mast_sites[map.city_seed()]
	return sites

func run(t: TestRunner) -> void:
	for i in SEEDS:
		_maps.append(CityGenerator.generate(BASE_SEED + i * 37, Lattices.game()))
		_mast_sites[_maps[i].city_seed()] = MastSites.compute(Shipped.rows(),
				_maps[i])
	_test_a_used_area_is_taken_off_the_tree_and_stays_open(t)
	_test_the_one_fence_is_remembered_after_its_act(t)
	_test_the_fenced_park_closes_every_entrance(t)
	_test_the_fence_turns_each_corner_on_one_post(t)
	_test_the_guarantees_hold_with_the_fenced_park(t)
	_test_a_never_used_park_is_unaffected(t)
	_test_the_day_spoils_every_shut_area_but_the_fenced_one(t)
	_test_with_every_area_used_one_stays_clean(t)
	_test_a_used_courtyard_keeps_what_was_put_in_it(t)
	_test_a_row_her_walk_sites_is_not_offered_as_a_park_spoiler(t)
	_test_shutting_is_refused_rather_than_breaking_a_guarantee(t)
	_test_a_carried_fence_keeps_two_calm_areas_on_the_tree(t)
	_test_the_swing_park_is_never_shut_or_fenced_on_its_day(t)
	_test_shutting_is_deterministic_and_forgotten_by_the_next_repaint(t)
	await _test_the_city_stands_a_barrier_body_along_the_fenced_park(t)

# ------------------------------------------------------------------------ setup ---

## Repaints `map` for `day` with `used` handed over the way `DayDirector.start()` hands
## `RunState.calendar().settled_this_act()` over, and `fenced`/`fenced_act` the way it hands over
## `RunState.facts().fenced_park()`/`fenced_park_act` — both defaulting to "nothing fenced yet", the shape
## every test but the ones about the fence itself wants. Returns the pair to feed the same map's
## next call, the way `DayDirector.start()` reads them back into the run for tomorrow, so a fence
## chosen on one day of the sweep carries into the next rather than being re-decided.
func _repaint(map: CityMap, day: int, used: Array[Vector2i],
		fenced: Vector2i = Vector2i(-1, -1), fenced_act: int = 0) -> Array:
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	map.set_spent_calm(used)
	map.set_fenced_park_state(fenced, fenced_act, Tuning.act_for_day(day))
	map.repaint(state)
	# Exercise the director's actual read-back policy on a run of its own, thrown away after.
	var run := RunState.new()
	run.start_run(BASE_SEED)
	GivenRun.fenced_park(run, fenced, fenced_act)
	run.facts().remember_fenced_park(map.fenced_park_block(), map.fenced_park_act())
	var remembered := [run.facts().fenced_park(), run.facts().fenced_park_act()]
	return remembered

## The calm areas today's repaint leaves calm with nothing handed over.
func _calm_on(map: CityMap, day: int) -> Array[Vector2i]:
	var none: Array[Vector2i] = []
	_repaint(map, day, none)
	return map.calm_blocks_now().duplicate()

## What an act would have used by `day`: one area a day since the act began, most recent first,
## drawn from today's calm in an order rolled from the seed — the shape `RunState.calendar().
## settled_this_act()` has, without playing the days. A block chosen as `CityMap.fenced_park_block()` on an
## earlier day may still be here on a later one, the same way the run's `SettledState` still carries
## the day she used it before it was fenced — fencing does not erase the past.
func _used_by(map: CityMap, day: int) -> Array[Vector2i]:
	var calm := _calm_on(map, day)
	var act_start := 1
	for start: int in Tuning.ACT_START_DAYS:
		if start <= day:
			act_start = start
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("spent:%d:%d" % [map.city_seed(), act_start])
	var order: Array[Vector2i] = calm.duplicate()
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held := order[i]
		order[i] = order[j]
		order[j] = held
	var used: Array[Vector2i] = []
	for i in mini(day - act_start, order.size()):
		used.push_front(order[i])
	return used

## The days the sweeps below walk: every day of the run.
func _days() -> Array[int]:
	var days: Array[int] = []
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		days.append(day)
	return days

func _closure_rng(map: CityMap, day: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("closures:%d:%d" % [map.city_seed(), day])
	return rng

func _shut_rect_tiles(map: CityMap) -> Dictionary:
	var found := {}
	for block in map.shut_calm():
		for tile in map.rect_tiles(ClosurePlanner.calm_area_rect(map, block)):
			found[tile] = true
	return found

## Repaints as if nothing had ever been fenced this run, so today's own act (every call site below
## is act III or later) is free to choose a fresh one if `calm_to_shut()` accepts a candidate — for
## the tests about the fence itself, which cannot wait for the sweep in
## `_test_a_used_area_is_taken_off_the_tree_and_stays_open` to reach one on its own.
func _force_a_fence(map: CityMap, day: int, used: Array[Vector2i]) -> void:
	_repaint(map, day, used, Vector2i(-1, -1), 0)

# ------------------------------------------------------------------ the rule ---

## The physical fence lasts one act; the fact this run chose one lasts across the boundary.
## Used areas in the later act still come off the route tree without another physical fence.
func _test_the_one_fence_is_remembered_after_its_act(t: TestRunner) -> void:
	var map := _maps[0]
	var fenced := Vector2i(-1, -1)
	var fenced_act := 0
	var first := Vector2i(-1, -1)
	for day in range(8, 15):
		var used := _used_by(map, day)
		var remembered := _repaint(map, day, used, fenced, fenced_act)
		fenced = remembered[0]
		fenced_act = remembered[1]
		if day == 9:
			first = map.fenced_park_block()
			t.check(first.x >= 0 and fenced_act == 3, "the fixture chooses its fence in act III")
		if day >= 9:
			t.check(fenced == first and fenced_act == 3,
					"day %d remembers the original fence after the director's read-back" % day)
		if day >= 12:
			t.check(map.fenced_park_block() == Vector2i(-1, -1)
					and map.closed_tile_set().is_empty(),
					"day %d has no physical fence after the chosen act" % day)
		elif day >= 9:
			t.check(map.fenced_park_block() == first, "the original fence stands for the rest of act III")
		if day == 13:
			t.check(not map.shut_calm().is_empty(), "act IV still excludes used areas from its routes")
	# A run with no earlier choice is still allowed its first fence in act IV.
	var used := _used_by(map, 13)
	_repaint(map, 13, used)
	t.check(map.fenced_park_block().x >= 0, "act IV can choose the run's first fence")

## The whole point, over the sweep: every area taken off the tree is one she used, its ground stays
## walkable and calm — open unless it is `fenced_park`, closed only if it is — and the day's tree
## neither grows a branch to it nor runs through it. Also counts how often a used area is refused —
## printed, since it is a measurement.
func _test_a_used_area_is_taken_off_the_tree_and_stays_open(t: TestRunner) -> void:
	var offered := 0
	var shut := 0
	var fenced_days := 0
	for map in _maps:
		var fenced := Vector2i(-1, -1)
		var fenced_act := 0
		for day in _days():
			var used := _used_by(map, day)
			var result := _repaint(map, day, used, fenced, fenced_act)
			fenced = result[0]
			fenced_act = result[1]
			offered += used.size()
			shut += map.shut_calm().size()
			if map.fenced_park_block().x >= 0:
				fenced_days += 1
			for block in map.shut_calm():
				var is_fenced := block == map.fenced_park_block()
				# The fenced park stays off the tree by carrying over from the day it was chosen
				# (`CityMap._shut_the_spent_calm()`), not by being in every later day's own `used` —
				# once fenced she cannot settle there again, but a day she did before it was fenced
				# is still one the run remembers (`SettledState`). Every other shut area is
				# recomputed fresh from `used` each day, so it has to be in it.
				t.check(is_fenced or block in used,
						"seed %d day %d takes %s off the tree, which she used"
						% [map.city_seed(), day, block])
				t.check(is_fenced != (block in map.calm_blocks_now()),
						"seed %d day %d: %s is calm today unless it is the one fenced park"
						% [map.city_seed(), day, block])
				for tile in map.rect_tiles(ClosurePlanner.calm_area_rect(map, block)):
					if not map.is_walkable(tile):
						continue
					if is_fenced:
						t.check(map.is_closed(tile) and not map.is_open(tile),
								"seed %d day %d: %s of fenced %s is closed"
								% [map.city_seed(), day, tile, block])
					else:
						t.check(not map.is_closed(tile) and map.is_open(tile),
								"seed %d day %d: %s of shut-but-not-fenced %s stays open"
								% [map.city_seed(), day, tile, block])
			var tree := RouteTree.for_day(map, day, null)
			var shut_tiles := _shut_rect_tiles(map)
			var through := 0
			for cell in tree.cells():
				for tile in map.rect_tiles(map.route_cells().rect_of(cell)):
					if shut_tiles.has(tile):
						through += 1
			t.check(through == 0, "seed %d day %d: no route of the day runs through a used area "
					% [map.city_seed(), day] + "taken off the tree (%d tiles)" % through)
			for branch in tree.branches():
				t.check(not branch.area in map.shut_calm(),
						"seed %d day %d: no branch goes to shut %s" % [map.city_seed(), day, branch.area])
	t.check(shut > 0, "the sweep took some used areas off the tree (%d of %d used)"
			% [shut, offered])
	t.check(fenced_days > 0, "the sweep fenced a park on at least one day (%d)" % fenced_days)
	# `shut` can exceed `offered`: the one fenced park stays in `shut_calm` every day of the act it
	# was chosen in (see `_shut_the_spent_calm()`'s own carry-forward), while `used` only ever counts
	# the day she actually settled there — so the two are not a split of one total to subtract.
	print(("  spent parks: %d used-area day-checks taken off the tree (of %d used-area day-checks "
			+ "offered), over %d seeds x %d days; a park stood fenced on %d of those day-checks")
			% [shut, offered, SEEDS, Tuning.RUN_LENGTH_DAYS, fenced_days])

## The one fenced park's fence closes it: every edge tile with walkable ground outside it is covered
## by a barrier line lying along that edge, and every line stands on the area's own ground, never on
## the pavement beside it or past its own corner. `City._spawn_barrier()` stands a line
## `ParkClosure.barrier_width()` wide and `CLOSURE_BARRIER_DEPTH` deep at every `mouth_centres()`
## point — this is that geometry, asked of the plan rather than of a scene.
func _test_the_fenced_park_closes_every_entrance(t: TestRunner) -> void:
	var checked := 0
	var half_depth := Tuning.CLOSURE_BARRIER_DEPTH * 0.5
	for map in _maps:
		for day: int in [9, 13]:
			var used := _used_by(map, day)
			if used.is_empty():
				continue
			_force_a_fence(map, day, used)
			if map.fenced_park_block().x < 0:
				continue
			checked += 1
			var block := map.fenced_park_block()
			var rect := ClosurePlanner.calm_area_rect(map, block)
			var world := map.tile_rect_to_world(rect)
			var closures := ClosurePlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day),
					_closure_rng(map, day), RouteTree.for_day(map, day, null))
			var boxes: Array[Rect2] = []
			for closure in closures:
				# Every fence that comes back is the fenced park's: `ClosurePlanner` fences no other.
				var fence := closure as ParkClosure
				if not fence:
					continue
				t.check(fence.kind() == RoadClosure.Kind.PARK and
						map.street_network().by_key(fence.street_key()) == null,
						"seed %d day %d: a fence is a PARK closure holding no real street"
						% [map.city_seed(), day])
				var half_width := fence.barrier_width() * 0.5
				for at in fence.mouth_centres(map):
					var size := Vector2(half_width * 2.0, half_depth * 2.0) \
							if fence.barrier_runs_across() \
							else Vector2(half_depth * 2.0, half_width * 2.0)
					var box := Rect2(at - size * 0.5, size)
					boxes.append(box)
					t.check(world.grow(0.01).encloses(box),
							"seed %d day %d: a barrier of fenced %s stands on its own ground"
							% [map.city_seed(), day, block])
			for out: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				for tile in _edge_tiles(rect, out):
					if not (map.is_walkable(tile) and map.is_walkable(tile + out)):
						continue
					# The middle of the tile's outer edge, a hair inside the area: the point a
					# pram crossing from the pavement onto this tile has to pass.
					var centre := map.tile_to_world(tile)
					var crossing := centre + Vector2(out) * (Tuning.TILE_SIZE * 0.5 - 1.0)
					var covered := false
					for box in boxes:
						if box.has_point(crossing):
							covered = true
							break
					t.check(covered, "seed %d day %d: the way in at %s of fenced %s is fenced"
							% [map.city_seed(), day, tile, block])
	t.check(checked > 0, "the sweep had a fenced park to check (%d)" % checked)

## Two runs that meet at a corner of the area turn on it as one fence: each line ends exactly at
## the corner of the two fence lines (neither stops short of it nor runs past it), one post stands
## there and only one, and an end that turns no corner ends on a post of its own on its own ground.
## Asked of every calm area of every map, whether or not the sweep ever fences it, since which one
## is fenced is a matter of the day and the corners are a matter of the ground.
func _test_the_fence_turns_each_corner_on_one_post(t: TestRunner) -> void:
	var corners := 0
	var open_ends := 0
	for map in _maps:
		var none: Array[Vector2i] = []
		_repaint(map, 9, none)
		for block in map.calm_blocks_now():
			var fences := ParkClosure.fence(map, block)
			var posts := {}
			for fence in fences:
				for at in fence.posts(map):
					t.check(not posts.has(at), "seed %d %s: one post at %s, not two"
							% [map.city_seed(), block, at])
					posts[at] = true
			for fence in fences:
				t.check(fence.barrier_width() > 0.0, "seed %d %s: a run of %s has length"
						% [map.city_seed(), block, fence.mouth_rects()[0]])
				# Where the line ends, worked out from its middle and its length alone (not from
				# `rail_ends()`, which the posts are built from): a joined end stands on the corner it
				# turns, an open end's post `ParkClosure.POST_HALF` in from it.
				var line := _line_ends(fence, map)
				var inward := _along(fence)
				for end: Array in [[fence.start_turns_a_corner(), line[0], inward],
						[fence.end_turns_a_corner(), line[1], -inward]]:
					var joined: bool = end[0]
					var point: Vector2 = end[1]
					if not joined:
						open_ends += 1
						var post: Vector2 = point + (end[2] as Vector2) * ParkClosure.POST_HALF
						t.check(posts.has(post),
								"seed %d %s: the open end at %s ends on its own post"
								% [map.city_seed(), block, point])
						continue
					corners += 1
					var meets := 0
					for other in fences:
						var other_line := _line_ends(other, map)
						if other != fence and (other_line[0] == point or other_line[1] == point):
							meets += 1
					t.check(meets == 1, "seed %d %s: the run ending at %s meets exactly one "
							% [map.city_seed(), block, point] + "other run there (%d)" % meets)
					t.check(posts.has(point), "seed %d %s: a post stands at the corner %s"
							% [map.city_seed(), block, point])
	t.check(corners > 0, "the sweep had corners to turn (%d)" % corners)
	print("  fence corners: %d run ends turn a corner, %d end on a post of their own"
			% [corners, open_ends])

## The direction a fence's line runs in: across the screen along a north or south edge, down it along
## a west or east one.
func _along(fence: ParkClosure) -> Vector2:
	return Vector2.RIGHT if fence.outward().y != 0 else Vector2.DOWN

## A fence's two line ends, start first: half its length either side of its middle (`mouth_centres()`).
func _line_ends(fence: ParkClosure, map: CityMap) -> Array[Vector2]:
	var middle := fence.mouth_centres(map)[0]
	var half := _along(fence) * fence.barrier_width() * 0.5
	var found: Array[Vector2] = [middle - half, middle + half]
	return found

func _edge_tiles(rect: Rect2i, out: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var on_the_edge := (out == Vector2i.UP and y == rect.position.y) \
					or (out == Vector2i.DOWN and y == rect.end.y - 1) \
					or (out == Vector2i.LEFT and x == rect.position.x) \
					or (out == Vector2i.RIGHT and x == rect.end.x - 1)
			if on_the_edge:
				found.append(Vector2i(x, y))
	return found

## The guarantees hold with the one fenced park closed and the day's street closures down: at least
## `MIN_CALM_AREAS_REACHABLE` open calm areas reachable from the doorstep, and nothing that was
## reachable before the fencing cut off by it but its own ground.
func _test_the_guarantees_hold_with_the_fenced_park(t: TestRunner) -> void:
	var checked := 0
	for map in _maps:
		for day: int in [9, 12, 13, 14]:
			var used := _used_by(map, day)
			if used.is_empty():
				continue
			var home := map.world_to_tile(map.doorstep_world_position())
			var none: Array[Vector2i] = []
			_repaint(map, day, none)
			var before := map.walk_field(home)
			_force_a_fence(map, day, used)
			if map.fenced_park_block().x < 0:
				continue
			checked += 1
			var fenced_tiles := {}
			for tile in map.rect_tiles(ClosurePlanner.calm_area_rect(map, map.fenced_park_block())):
				fenced_tiles[tile] = true
			var after := map.walk_field(home, map.closed_tile_set())
			var cut := 0
			var width := map.size_in_tiles().x
			for index in before.size():
				var tile := Vector2i(index % width, index / width)
				if before[index] >= 0 and after[index] < 0 and not fenced_tiles.has(tile):
					cut += 1
			t.check(cut == 0, "seed %d day %d: fencing cuts nothing off but its own ground (%d tiles)"
					% [map.city_seed(), day, cut])
			var closures := ClosurePlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day),
					_closure_rng(map, day), RouteTree.for_day(map, day, null))
			map.close_streets(closures)
			var barriers := map.closed_tile_set().duplicate()
			for closure in closures:
				if closure is ParkClosure:
					continue
				for mouth: Rect2i in closure.mouth_rects():
					for tile in map.rect_tiles(mouth):
						barriers[tile] = true
			var field := map.walk_field(home, barriers)
			var reachable := 0
			for block in map.calm_blocks_now():
				for tile in map.rect_tiles(ClosurePlanner.calm_area_rect(map, block)):
					if Tile.is_calm(map.tile_at(tile)) and map.reaches(field, tile):
						reachable += 1
						break
			t.check(reachable >= ClosurePlanner.MIN_CALM_AREAS_REACHABLE,
					"seed %d day %d: %d open calm areas reachable with the park fenced and the "
					% [map.city_seed(), day, reachable] + "streets closed, need %d"
					% ClosurePlanner.MIN_CALM_AREAS_REACHABLE)
	t.check(checked > 0, "the sweep had a fenced park to check guarantees against (%d)" % checked)

## A calm area she has not used is untouched: still calm, none of its ground touched by the
## shutting or the fencing, and the tree still grows it a branch wherever the tree with nothing
## shut did.
func _test_a_never_used_park_is_unaffected(t: TestRunner) -> void:
	var compared := 0
	for map in _maps:
		for day in _days():
			var none: Array[Vector2i] = []
			_repaint(map, day, none)
			var plain := {}
			for branch in RouteTree.for_day(map, day, null).branches():
				plain[branch.area] = true
			var used := _used_by(map, day)
			_repaint(map, day, used)
			if map.shut_calm().is_empty():
				continue
			var shut_tree := {}
			for branch in RouteTree.for_day(map, day, null).branches():
				shut_tree[branch.area] = true
			var all_calm: Array[Vector2i] = map.calm_blocks_now().duplicate()
			if map.fenced_park_block().x >= 0:
				all_calm.append(map.fenced_park_block())
			all_calm.append_array(map.shut_calm())
			for block in all_calm:
				if block in used:
					continue
				compared += 1
				t.check(block in map.calm_blocks_now(),
						"seed %d day %d: unused %s is still calm"
						% [map.city_seed(), day, block])
				for tile in map.rect_tiles(ClosurePlanner.calm_area_rect(map, block)):
					t.check(not map.is_shut(tile) and not map.is_closed(tile),
							"seed %d day %d: %s of unused %s is open" % [map.city_seed(), day, tile,
							block])
				if plain.has(block):
					t.check(shut_tree.has(block),
							"seed %d day %d: unused %s still has its branch" % [map.city_seed(), day,
							block])
	t.check(compared > 0, "the sweep compared unused parks on days with a park shut (%d)"
			% compared)

## The scheduler's calm-ground pass spoils every used area the tree has taken off the route —
## the day still has a clean open calm area, which dawn keeps clean before any spoiler is placed
## (`DawnCalmKeptClean`) — and places nothing inside `CityMap.fenced_park_block()`, whose fence is the whole of
## what it shows.
func _test_the_day_spoils_every_shut_area_but_the_fenced_one(t: TestRunner) -> void:
	var offered := 0
	var spoiled := 0
	var in_a_square := 0
	for map in _maps:
		var fenced := Vector2i(-1, -1)
		var fenced_act := 0
		for day: int in [3, 6, 10, 13]:
			var used := _used_by(map, day)
			var result := _repaint(map, day, used, fenced, fenced_act)
			fenced = result[0]
			fenced_act = result[1]
			var tree := RouteTree.for_day(map, day, null)
			var closures := ClosurePlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day), _closure_rng(map, day), tree)
			map.close_streets(closures)
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("events:%d:%d" % [map.city_seed(), day])
			var no_one_shots: Array[String] = []
			var no_scars: Array[Dictionary] = []
			var calm := CalmAreas.of(map, used)
			var events := GameDawn.of(DaySpec.for_day(day), rng, map).masts(_masts_of(map)) \
					.calm(calm).spent(no_one_shots).scars(no_scars).on(tree).plan()
			var planned := events.placements()
			var footings := {}
			var squares := {}
			for block: Vector2i in map.blocks_with_plans():
				var layout: BlockLayout = map.layout_of(block)
				if layout != null and layout.has_monument():
					for tile in map.rect_tiles(layout.monument_rect()):
						footings[tile] = true
					for tile in map.rect_tiles(layout.open_ground()):
						squares[tile] = true
			for plan in planned:
				if plan.is_placed():
					in_a_square += int(squares.has(map.world_to_tile(plan.placed_at())))
					t.check(not footings.has(map.world_to_tile(plan.placed_at())),
							"seed %d day %d: '%s' does not stand on a square's statue or fountain"
							% [map.city_seed(), day, plan.row_id()])
			if map.fenced_park_block().x >= 0:
				var fenced_tiles := {}
				for tile in map.rect_tiles(ClosurePlanner.calm_area_rect(map, map.fenced_park_block())):
					fenced_tiles[tile] = true
				for plan in planned:
					if not plan.is_placed():
						continue
					t.check(not fenced_tiles.has(map.world_to_tile(plan.placed_at())),
							"seed %d day %d: '%s' is not placed inside the fenced park"
							% [map.city_seed(), day, plan.row_id()])
			for block in used:
				if block == map.fenced_park_block() or not block in calm.blocks():
					continue
				offered += 1
				if events.is_spoiled(block):
					spoiled += 1
				t.check(events.is_spoiled(block), "seed %d day %d: the used area %s is spoiled"
						% [map.city_seed(), day, block])
				t.check(_a_body_stands_inside(map, events, calm, block),
						"seed %d day %d: something stands inside the used area %s at the end of the plan"
						% [map.city_seed(), day, block])
			var clean := 0
			for block in calm.blocks():
				if not events.is_spoiled(block):
					clean += 1
			t.check(clean >= 1, "seed %d day %d leaves an open calm area clean"
					% [map.city_seed(), day])
	t.check(offered > 0, "the sweep had used, open areas to spoil (%d)" % offered)
	t.check(in_a_square > 0,
			"the sweep put plans in a square with a statue or a fountain, so the footing check asked something (%d)"
			% in_a_square)
	print("  spent parks: %d of %d used-and-open areas were spoiled with events" % [spoiled, offered])

## Whether a plan that spoils `block`'s lot (`EventPlan.spoils()`: not a playground, not a scar) stands
## inside it as the day's plan ends: what shuts a used area is the events placed in it (PLAYTEST-140
## 8), not a field reaching in from outside.
func _a_body_stands_inside(map: CityMap, events: DayEvents, calm: CalmAreas, block: Vector2i) -> bool:
	var lot := map.tile_rect_to_world(calm.rect_of(block))
	for plan in events.placements():
		if plan.spoils(lot) and lot.has_point(plan.placed_at()):
			return true
	return false

## **A used area keeps what the spoil pass put in it.** The city is seed 61028 on day 14, with the
## 16-tile courtyard at block (6, 8) used yesterday: something stands inside it at the end of
## the day's plan. (That the pass never offers a row her walk sites is the case after the catalogue
## below.)
func _test_a_used_courtyard_keeps_what_was_put_in_it(t: TestRunner) -> void:
	var map := CityGenerator.generate(61028, Lattices.game())
	var day := 14
	var block := Vector2i(6, 8)
	var used: Array[Vector2i] = [block]
	# Repainted with the area handed over and nothing fenced before, the run as it stood that day.
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	map.set_spent_calm(used)
	map.repaint(state)
	var tree := RouteTree.for_day(map, day, null)
	map.close_streets(ClosurePlanner.plan_day(Shipped.rows(), map,
			DaySpec.for_day(day), _closure_rng(map, day), tree))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("events:%d:%d" % [map.city_seed(), day])
	var calm := CalmAreas.of(map, used)
	t.check(block in calm.blocks() and block != map.fenced_park_block(),
			"the courtyard is a counted, unfenced calm area that day")
	var no_one_shots: Array[String] = []
	var no_scars: Array[Dictionary] = []
	var events := GameDawn.of(DaySpec.for_day(day), rng, map).calm(calm).spent(no_one_shots) \
			.scars(no_scars).on(tree).plan()
	t.check(_a_body_stands_inside(map, events, calm, block),
			"something stands inside the used courtyard at the end of the plan")
	map.close_streets([])

## A catalogue whose recurring rows on a day are the ones handed to her walk (the sidewalk poster
## crew) and no others, so that a park's spoil pass has nothing to offer but a row her walk sites.
class OnlyWhatHerWalkSites extends EventCatalogue:
	func _init() -> void:
		super(EventCatalogue.shipped_charger_timing(), Lattices.game())

	## Overrides EventCatalogue.of_kind.
	func of_kind(kind: GameEnums.EventKind, day: int, heat: int = 0) -> Array[EventDef]:
		var found := super(kind, day, heat)
		if kind != GameEnums.EventKind.RECURRING:
			return found
		var sited_by_her_walk: Array[EventDef] = []
		for def in found:
			if def.is_handed_to_her_walk():
				sited_by_her_walk.append(def)
		return sited_by_her_walk

## **A row her walk sites is never a park's spoiler** (`DawnSpoilers._things_to_put_in_a_park()`):
## such a row stands where her walk puts it, so a used park it was meant to spoil would stand
## empty, against PLAYTEST-140 8 (a used park is shut by the events placed in it). The dawn's spoil
## pass runs on the used courtyard of seed 61028 on day 14 over a catalogue whose only recurring row
## is the poster crew, so the refusal is the one thing between the crew and the lot: with it, the
## pass stands nothing in the lot, and without it the crew would stand in it. The courtyard is held
## to be a counted, unfenced calm area that day first, so a lot no park stands on fails the case.
func _test_a_row_her_walk_sites_is_not_offered_as_a_park_spoiler(t: TestRunner) -> void:
	var map := CityGenerator.generate(61028, Lattices.game())
	var day := 14
	var block := Vector2i(6, 8)
	var used: Array[Vector2i] = [block]
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	map.set_spent_calm(used)
	map.repaint(state)
	var tree := RouteTree.for_day(map, day, null)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("events:%d:%d" % [map.city_seed(), day])
	var calm := CalmAreas.of(map, used)
	t.check(block in calm.blocks() and block != map.fenced_park_block(),
			"the courtyard is a counted, unfenced calm area that day, so the lot asked about is a park's")
	if block not in calm.blocks():
		return
	var rows := OnlyWhatHerWalkSites.new()
	t.check(not rows.of_kind(GameEnums.EventKind.RECURRING, day).is_empty(),
			"a recurring row is handed to her walk on day %d, so there is one to refuse" % day)
	var no_one_shots: Array[String] = []
	var no_scars: Array[Dictionary] = []
	var dawn := GameDawn.of(DaySpec.for_day(day), rng, map).calm(calm).spent(no_one_shots) \
			.scars(no_scars).on(tree).catalogue(rows).context()
	DawnSpoilers.new().run(dawn)
	var lot := map.tile_rect_to_world(calm.rect_of(block))
	var spoilers := 0
	for plan in dawn.events().placements():
		spoilers += 1 if plan.spoils(lot) else 0
	t.check(spoilers == 0, ("nothing stands in the used courtyard when only a row her walk sites is " +
			"on offer (%d do)") % spoilers)
	map.close_streets([])

## **With every calm area she could settle in used this act, one is still clean**: the day she has
## settled in all of them is the one the calm rule protects nothing on, so dawn keeps one clean by
## construction before the spoilers are placed (`DawnCalmKeptClean`), and the plan
## has some counted calm area nothing reaches. Days 5, 9 and 14, the used order the one an act
## would have.
func _test_with_every_area_used_one_stays_clean(t: TestRunner) -> void:
	var asked := 0
	for map in _maps:
		for day: int in [5, 9, 14]:
			var used := _calm_on(map, day)
			_repaint(map, day, used)
			var tree := RouteTree.for_day(map, day, null)
			map.close_streets(ClosurePlanner.plan_day(Shipped.rows(), map,
					DaySpec.for_day(day), _closure_rng(map, day), tree))
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("events:%d:%d" % [map.city_seed(), day])
			var no_one_shots: Array[String] = []
			var no_scars: Array[Dictionary] = []
			var calm := CalmAreas.of(map, used)
			if not calm.unused_ground().is_empty():
				continue
			asked += 1
			var events := GameDawn.of(DaySpec.for_day(day), rng, map).masts(_masts_of(map)) \
					.calm(calm).spent(no_one_shots).scars(no_scars).on(tree).plan()
			var clean := 0
			for block in calm.blocks():
				if block != calm.besides() and not events.is_spoiled(block):
					clean += 1
			t.check(clean >= 1, "seed %d day %d, every area used: one calm area is clean (%d)"
					% [map.city_seed(), day, clean])
	t.check(asked > 0, "the sweep had days with every calm area used (%d)" % asked)

## With every calm area handed over as used, the tree takes as many off as it may and no more: at
## least `MIN_CALM_AREAS_REACHABLE` of them are never excluded, and only the one fenced park, if any,
## actually leaves `calm_blocks_now()`.
func _test_shutting_is_refused_rather_than_breaking_a_guarantee(t: TestRunner) -> void:
	for map in _maps:
		for day: int in [1, 5, 9, 12, 14]:
			var calm := _calm_on(map, day)
			_repaint(map, day, calm, Vector2i(-1, -1), 0)
			t.check(calm.size() - map.shut_calm().size() >= ClosurePlanner.MIN_CALM_AREAS_REACHABLE,
					"seed %d day %d: %d of %d calm areas kept fully on the tree, need %d"
					% [map.city_seed(), day, calm.size() - map.shut_calm().size(), calm.size(),
					ClosurePlanner.MIN_CALM_AREAS_REACHABLE])
			var fenced_count := 1 if map.fenced_park_block().x >= 0 else 0
			t.check(map.calm_blocks_now().size() == calm.size() - fenced_count,
					"seed %d day %d: only the fenced park, if any, leaves the calm blocks (%d calm, "
					% [map.city_seed(), day, calm.size()] + "%d left, fenced %s)"
					% [map.calm_blocks_now().size(), map.fenced_park_block()])

## A fence carried into the days after the one that chose it is known before the day judges its
## used areas: its ground counts as closed and its area as not calm, so every carried day keeps at
## least `ClosurePlanner.MIN_CALM_AREAS_REACHABLE` calm areas the tree may grow a branch to, each
## reachable from the doorstep with the fenced ground shut, and the tree grows that many branches.
## Walked over act III with the fence carried day to day the way `DayDirector.start()` carries it,
## twice per seed on `CARRIED_SEEDS` seeds: one used area a day, and every calm area used. The
## tests above that force a fresh fence (`_force_a_fence`) never see a carried one.
func _test_a_carried_fence_keeps_two_calm_areas_on_the_tree(t: TestRunner) -> void:
	var carried := 0
	var short := 0
	var act_three := range(Tuning.ACT_START_DAYS[2], Tuning.ACT_START_DAYS[3])
	for i in CARRIED_SEEDS:
		var map := CityGenerator.generate(BASE_SEED + i * 37, Lattices.game())
		var home := map.world_to_tile(map.doorstep_world_position())
		for every_area_used: bool in [false, true]:
			var fenced := Vector2i(-1, -1)
			var fenced_act := 0
			for day: int in act_three:
				var used: Array[Vector2i] = _calm_on(map, day) if every_area_used \
						else _used_by(map, day)
				var carries := fenced.x >= 0 and fenced_act == Tuning.act_for_day(day)
				var result := _repaint(map, day, used, fenced, fenced_act)
				fenced = result[0]
				fenced_act = result[1]
				if not carries:
					continue
				carried += 1
				t.check(map.fenced_park_block() == fenced, "seed %d day %d carries the fence at %s"
						% [map.city_seed(), day, fenced])
				var field := map.walk_field(home, map.closed_tile_set())
				var growable := 0
				for area in ClosurePlanner.calm_areas(map):
					if area.block in map.shut_calm():
						continue
					for tile in map.rect_tiles(area.rect):
						if Tile.is_calm(map.tile_at(tile)) and map.reaches(field, tile):
							growable += 1
							break
				var branches := RouteTree.for_day(map, day, null).branches().size()
				if growable < ClosurePlanner.MIN_CALM_AREAS_REACHABLE:
					short += 1
				t.check(growable >= ClosurePlanner.MIN_CALM_AREAS_REACHABLE,
						"seed %d day %d (%s): %d calm areas left on the tree and reachable with the "
						% [map.city_seed(), day, "every area used" if every_area_used else "one a day",
						growable] + "fence at %s carried, need %d (off the tree %s)"
						% [fenced, ClosurePlanner.MIN_CALM_AREAS_REACHABLE, map.shut_calm()])
				t.check(branches >= ClosurePlanner.MIN_CALM_AREAS_REACHABLE,
						"seed %d day %d: the tree grows %d branches with the fence carried, need %d"
						% [map.city_seed(), day, branches, ClosurePlanner.MIN_CALM_AREAS_REACHABLE])
	t.check(carried > 0, "the sweep carried a fence into a later day (%d)" % carried)
	print("  spent parks: %d carried-fence days over %d seeds, %d with fewer than %d calm areas "
			% [carried, CARRIED_SEEDS, short, ClosurePlanner.MIN_CALM_AREAS_REACHABLE]
			+ "on the tree")

## Day 12's park is where the day's task is, so it is never taken off the tree or fenced on its day,
## even when she used it.
func _test_the_swing_park_is_never_shut_or_fenced_on_its_day(t: TestRunner) -> void:
	var day := ResistanceSteps.swing_day()
	t.check(day > 0, "the calendar has a swing day")
	if day <= 0:
		return
	for map in _maps:
		var park := CityGenerator.swing_park(map)
		var used: Array[Vector2i] = [park]
		_force_a_fence(map, day, used)
		t.check(not park in map.shut_calm() and park != map.fenced_park_block() and park in map.calm_blocks_now(),
				"seed %d: the swing park %s stays open and unfenced on day %d"
				% [map.city_seed(), park, day])

## The same handover shuts and fences the same areas, and a repaint with no handover shuts and
## fences nothing — the escape's own repaint, and every rig that never hands one over.
func _test_shutting_is_deterministic_and_forgotten_by_the_next_repaint(t: TestRunner) -> void:
	for map: CityMap in _maps.slice(0, 3):
		var cmap: CityMap = map
		for day: int in [3, 7, 11]:
			var used := _used_by(cmap, day)
			_repaint(cmap, day, used)
			var first: Array[Vector2i] = cmap.shut_calm().duplicate()
			var first_fenced := cmap.fenced_park_block()
			_repaint(cmap, day, used)
			t.check(first == cmap.shut_calm(), "seed %d day %d shuts the same parks twice"
					% [cmap.city_seed(), day])
			t.check(first_fenced == cmap.fenced_park_block(), "seed %d day %d fences the same park twice"
					% [cmap.city_seed(), day])
			var state := CityState.new()
			state.begin_day(cmap.plans_by_block(), day)
			cmap.repaint(state)
			t.check(cmap.shut_calm().is_empty() and cmap.closed_tile_set().is_empty() \
					and cmap.fenced_park_block() == Vector2i(-1, -1),
					"seed %d day %d: a repaint with nothing handed over shuts and fences nothing"
					% [cmap.city_seed(), day])

## A street closure's pieces keep the street barrier renderer: every piece standing at one of
## the day's street closures' mouths (within half the barrier's width of its centre) is no
## `ParkFenceMarker`, lays none of the park pictures and lays a street barrier picture (a panel,
## a sign or a cause; a street's line runs wall to wall and has no end posts). A street piece wrongly built as a park piece lays the park's
## pictures instead.
func _check_street_pieces_keep_their_own_renderer(t: TestRunner, city: City,
		markers: Array[ClosureMarker], recording: RecordingSceneryDrawer,
		library: AtlasLibrary) -> void:
	var street: Array[Texture2D] = []
	for picture: StringName in [ClosureMarker.FENCE_ACROSS, ClosureMarker.FENCE_ALONG,
			ClosureMarker.SIGN]:
		street.append(library.region(picture))
	var causes: Array = ClosureMarker.CAUSES.values() + ClosureMarker.CAUSES_VERTICAL.values()
	for picture: StringName in causes:
		street.append(library.region(picture))
	var park: Array[Texture2D] = []
	for picture: StringName in [ParkFenceMarker.JOINT, ParkFenceMarker.MOUNTED_SIGN,
			ParkFenceMarker.RAIL_ALONG]:
		park.append(library.region(picture))
	var checked := 0
	for closure in city.streets().closures():
		if closure is ParkClosure:
			continue
		for mouth in closure.mouth_centres(city.map()):
			for marker in markers:
				if marker.position.distance_to(mouth) > closure.barrier_width() * 0.5 + 1.0:
					continue
				checked += 1
				var laid_street := false
				var laid_park := false
				for entry in recording.shown_on(marker):
					laid_street = laid_street or entry.texture in street
					laid_park = laid_park or entry.texture in park
				t.check(not marker is ParkFenceMarker and laid_street and not laid_park,
						"a street closure's piece at %s keeps the street renderer" % [mouth])
	t.check(checked > 0, "the day has a street closure's pieces to check (%d)" % checked)

## Makes every marker resident, the way the scenery residency does for the ones near her, and
## lets a frame draw them, so the recording drawer holds what each laid.
func _let_them_draw(t: TestRunner, markers: Array[ClosureMarker]) -> void:
	for marker in markers:
		marker.residence().set_resident(true)
	await t.get_tree().process_frame
	await t.get_tree().process_frame

## What `marker` laid of `texture` the last time it drew, in order.
func _laid(recording: RecordingSceneryDrawer, marker: ClosureMarker,
		texture: Texture2D) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry in recording.shown_on(marker):
		if entry.texture == texture:
			found.append(entry)
	return found

## Whether `marker` is the post a run of fence ends on: the one piece whose only picture is the
## park's own joint.
func _is_a_post(recording: RecordingSceneryDrawer, marker: ClosureMarker,
		library: AtlasLibrary) -> bool:
	var shown := recording.shown_on(marker)
	return shown.size() == 1 and shown[0].texture == library.region(ParkFenceMarker.JOINT)

## Every closure picture the city stands, found the way any node is: down the city's own subtree,
## where `City` hands each piece to the entities layer (`add_entity()`) and to the scenery.
func _closure_markers(node: Node, into: Array[ClosureMarker]) -> Array[ClosureMarker]:
	for child in node.get_children():
		if child is ClosureMarker:
			into.append(child as ClosureMarker)
		_closure_markers(child, into)
	return into

## Whether the physics world holds anything solid at `point`, asked the way a mover is stopped by
## it. The world takes a body in on the physics tick after it enters the tree.
func _solid_at(node: Node2D, point: Vector2) -> bool:
	var probe := CircleShape2D.new()
	probe.radius = 0.5
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = probe
	query.transform = Transform2D(0.0, point)
	return not node.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

## The real `City` stands one static body behind every fence line, where `ParkClosure` says: the
## one fenced park has a body across every way in, the same body a closed street's mouth has. The
## bodies are asked of the physics world, which is what stops her.
func _test_the_city_stands_a_barrier_body_along_the_fenced_park(t: TestRunner) -> void:
	var run := RunState.new()
	run.start_run(BASE_SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	var recording := RecordingSceneryDrawer.new()
	city.draw_scenery_through(recording)
	var library := AtlasLibrary.new()
	t.add_child(city)
	RunCity.build(city, run, CityGenerator.generate(BASE_SEED, Lattices.game()), null, false, library)
	var day := 9
	var state := CityState.new()
	state.begin_day(city.map().plans_by_block(), day)
	city.map().repaint(state)
	var calm: Array[Vector2i] = city.map().calm_blocks_now().duplicate()
	t.check(calm.size() >= 1, "seed %d day %d has a calm area to use (%d)"
			% [city.map().city_seed(), day, calm.size()])
	if calm.is_empty():
		city.free()
		return
	var used: Array[Vector2i] = [calm[0]]
	city.map().set_spent_calm(used)
	city.map().set_fenced_park_state(Vector2i(-1, -1), 0, 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("spent-park:closures:%d" % day)
	city.start_day(state, day, rng)
	t.check(city.map().fenced_park_block().x >= 0, "the city fenced the park it was handed (%s)"
			% [city.map().fenced_park_block()])
	if city.map().fenced_park_block().x < 0:
		city.free()
		return
	var markers := _closure_markers(city, [])
	await _let_them_draw(t, markers)
	var fenced_rect := ClosurePlanner.calm_area_rect(city.map(), city.map().fenced_park_block())
	var near_the_park := Rect2(city.map().tile_to_world(fenced_rect.position),
			Vector2(fenced_rect.size) * Tuning.TILE_SIZE).grow(Tuning.TILE_SIZE)
	var park_pictures := 0
	for marker in markers:
		var drew_a_park_picture := false
		for picture: StringName in [ParkFenceMarker.JOINT, ParkFenceMarker.MOUNTED_SIGN,
				ParkFenceMarker.RAIL_ALONG]:
			drew_a_park_picture = drew_a_park_picture \
					or not _laid(recording, marker, library.region(picture)).is_empty()
		if drew_a_park_picture:
			park_pictures += 1
			t.check(marker is ParkFenceMarker,
					"the real city draws park pieces with the connected fence renderer")
		if marker is ParkFenceMarker:
			t.check(near_the_park.has_point(marker.position),
					"a connected-fence piece stands within a tile of the fenced park")
	t.check(park_pictures > 0, "the fenced park has runtime pictures to check")
	_check_street_pieces_keep_their_own_renderer(t, city, markers, recording, library)
	await PhysicsTicks.pass_ticks(t, 1)
	var block := city.map().fenced_park_block()
	var rect := ClosurePlanner.calm_area_rect(city.map(), block)
	var entrances := 0
	for out: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		for tile in _edge_tiles(rect, out):
			if not (city.map().is_walkable(tile) and city.map().is_walkable(tile + out)):
				continue
			entrances += 1
			var crossing := city.map().tile_to_world(tile) \
					+ Vector2(out) * (Tuning.TILE_SIZE * 0.5 - 1.0)
			t.check(_solid_at(city, crossing),
					"a body stands across the way in at %s of fenced %s" % [tile, block])
	t.check(entrances > 0, "fenced %s has ways in to stand bodies across" % block)
	var fenced: Array[RoadClosure] = city.streets().closures().duplicate()
	city.free()
	await _test_the_fence_pieces_stand_in_draw_order(t, fenced)

## The fence's pictures, drawn for the closures a recipe hands the city (`CityMap.recipe_road_closures()`, which
## `start_recipe_day()` stands): the park's own runs and a short archway besides. End-on terminal
## panels share the post's exact anchor: subpixel drift can reverse their draw order. The mounted
## sign has its own midpoint support on either axis.
func _test_the_fence_pieces_stand_in_draw_order(t: TestRunner,
		fenced: Array[RoadClosure]) -> void:
	var run := RunState.new()
	run.start_run(BASE_SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	var recording := RecordingSceneryDrawer.new()
	city.draw_scenery_through(recording)
	var library := AtlasLibrary.new()
	t.add_child(city)
	var map := CityGenerator.generate(BASE_SEED, Lattices.game())
	var short_run := ParkClosure.new(Lattices.game(), Vector2i.ZERO, Rect2i(117, 121, 4, 4),
			Rect2i(120, 122, 1, 1), Vector2i.RIGHT)
	for closure in fenced:
		map.add_recipe_closure(closure)
	map.add_recipe_closure(short_run)
	RunCity.build(city, run, map, null, false, library)
	var day := 9
	var state := CityState.new()
	state.begin_day(map.plans_by_block(), day)
	city.start_recipe_day(state, day, run.calendar().day_rng(day, "closures"))
	var shared_panel_posts := 0
	var short_end := short_run.posts(city.map()).back() as Vector2
	var short_end_checked := false
	var sign_centers := {}
	for closure in city.streets().closures():
		if closure is ParkClosure:
			for center in closure.mouth_centres(city.map()):
				sign_centers[center] = true
	var markers := _closure_markers(city, [])
	await _let_them_draw(t, markers)
	for marker in markers:
		if not marker is ParkFenceMarker:
			continue
		var fence_marker := marker as ParkFenceMarker
		var signs := _laid(recording, fence_marker, library.region(ParkFenceMarker.MOUNTED_SIGN))
		if not signs.is_empty():
			# The sign's ground is the foot of the rect it was laid in, on the panel's own feet.
			var laid: Rect2 = signs[0].rect
			var sign_ground := fence_marker.position + laid.position + Vector2(laid.size.x * 0.5,
					laid.size.y)
			t.check(sign_centers.has(sign_ground),
					"each park sign stands at one run's exact midpoint")
			sign_centers.erase(sign_ground)
		if not _laid(recording, fence_marker, library.region(ClosureMarker.FENCE_ACROSS)).is_empty() \
				or _is_a_post(recording, fence_marker, library):
			continue
		for other in markers:
			var post := other as ParkFenceMarker
			if not post or not _is_a_post(recording, post, library):
				continue
			if fence_marker.position.distance_to(post.position) < 0.01:
				shared_panel_posts += 1
				t.check(fence_marker.position == post.position,
						"an endpoint rail and its post share exactly one ground anchor")
				if post.position == short_end:
					short_end_checked = true
					t.check(post.get_index() < fence_marker.get_index(),
							"the unjoined archway support draws behind its rail and mounted sign")
	t.check(shared_panel_posts > 0, "the scene includes an end-on terminal panel and post")
	t.check(short_end_checked, "the short archway's support order is exercised")
	t.check(sign_centers.is_empty(), "every park fence run has exactly one centered mounted sign")
	city.free()
