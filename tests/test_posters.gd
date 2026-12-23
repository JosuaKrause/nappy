extends RefCounted
## The posters on the walls: where a sheet may go, how the walls fill day by day, the pasting-over
## rule, what a save and a lost day do to them.
##
## What a picture of a front can judge — whether the sheets read at walking distance — is the
## stills' job; this holds what a picture cannot: that every sheet is on a place of its own off her own block, that nothing is up before day 4 and each day's walls add to the last,
## that a kind never arrives before its day, and that the whole thing is the same from the same
## seed and given back whole by a lost day. And the tears: that a push tears and walking past does
## not, that the marble bag's shares are exact and its draws reproducible, and that a pursuit marble
## sends the pursuer on foot (`tests/test_pursuer_on_foot.gd` holds what he is and how he comes).
##
## **Every test makes a run of its own and hands it to the city** (`RunCity.started_run()`), and
## the tears are made the way the game makes them: a real `Stroller` in the city, a held movement
## key (`Input.action_press()`) and real physics ticks (`tests/physics_ticks.gd`, one tick a
## frame), the city's buildings stopping her at the wall. What a test reads is what the game
## exposes: the run's `PosterState`, what the fronts are handed to draw
## (`Building.hand_over_posters()`) and the sheets they draw, the
## signals the counter listens to and the pursuer the events hold.
##
## **The walls' own rules are tested on drawn walls** (`_DrawnWalls`): a street map with nothing but
## streets (`FakeStreetMap`), a wall of fake fronts on it (`_Front`, each answering the places for a sheet it
## is told) and a real `PosterWalls` over them, so where a sheet may stand and how many cells one
## working of a wall takes are exact, and no seed has to be found for them. How many sheets a
## generated city gets is a measurement and not a test, so it is not here: `tests/probes/
## merry_elk_poster_density.gd` reads it over the generated cities.
##
## **The resistance's tags are worn on the same cells, and the walls own where each lies against the
## paper**: which cells a tag may stand on and that a tag pastes and tears nothing are held on drawn
## walls, each front recording the tags it is handed (`_Front`); over or beneath a sheet a crew pasted
## and a sheet she tore is held in a generated city on the real fronts, each watched through a
## drawer that records what it paints, its sheets among the rest (`tests/sheets_in_the_record.gd`),
## since only the order a front draws in says which lies over which. How many tags stand is `Graffiti`'s (`tests/test_graffiti.gd`), and how a front draws a tag
## it is handed is `tests/test_front_graffiti.gd`'s.
##
## **Its generated cities come from the cache of generated cities** (`tests/city_map_cache.gd`): each
## seed's city is generated once in the test process and every case is handed a copy of its own,
## the same city `CityGenerator.generate()` builds for the seed. They stand for the cases that
## need the real buildings: the pushes (a real `Stroller` stopped by a real wall) and the place for
## a sheet every front is before (`Building.sheet_places()`, the buildings' own).

const MapCache := preload("res://tests/city_map_cache.gd")
const FrontReads := preload("res://tests/front_reads.gd")
const SheetsInTheRecord := preload("res://tests/sheets_in_the_record.gd")
const UI := preload("res://tests/ui_screens.gd")
const CITY_SCENE := preload("res://scenes/world/city.tscn")
const STROLLER_SCENE := preload("res://scenes/player/stroller.tscn")
const SEEDS := [4248, 90215]
## The day the pushes are made on: a day whose crews and tears run (`FIRST_DAY` on).
const DAY := 5
## How much faster than real time the long stretches run (`Engine.time_scale`), so a wait takes fewer
## ticks. Every time a check compares is in seconds, counted in ticks at this scale.
const SCALE := 2.0
## The held movement keys a push is made with.
const KEYS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]

var _map: CityMap
var _city: City
var _run: RunState
## The library the city and its parts draw from, which the fronts' pictures are read against.
var _library: AtlasLibrary
var _her: Stroller
var _walls: PosterWalls
var _seen := {"torn": 0, "pursuit": 0}

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	_test_the_wanted_notice_crosses_out_a_taken_neighbor(t)
	await _test_the_wall_draws_the_crossed_notice_from_the_run(t)
	_test_the_state_survives_a_round_trip_and_a_lost_day(t)
	_test_a_front_is_only_where_a_lot_faces_a_street(t)
	_test_a_working_takes_the_cells_its_kind_takes(t)
	_test_the_walls_fill_day_by_day_and_a_retry_pastes_the_same_dawn(t)
	_test_a_burnt_wall_takes_nothing_and_the_walls_before_it_are_unmoved(t)
	_test_the_last_days_walls_are_pasted_two_sheets_high(t)
	_test_every_front_of_a_generated_city_is_a_sheets_place(t)
	_test_the_marble_bag_is_exact_and_reproducible(t)
	await _test_a_push_tears_and_walking_past_does_not(t)
	await _test_a_push_held_off_the_wall_does_not_tear(t)
	await _test_the_tears_draw_the_marbles(t)
	await _test_a_held_push_tears_every_sheet_she_slides_past(t)
	await _test_a_door_in_the_wall_does_not_end_the_slide(t)
	await _test_a_crew_under_a_covered_corner_does_not_paste(t)
	_test_a_tag_keeps_clear_of_a_wall_end_and_of_alley_ground(t)
	_test_a_tag_pastes_and_tears_nothing(t)
	await _test_a_crew_pastes_over_a_tag_until_the_next_dawn(t)
	await _test_a_torn_sprayed_sheet_draws_its_marble_and_shows_the_tag(t)
	_test_the_dawn_leaves_the_wall_places_bare_and_moves_no_other_sheet(t)
	_test_a_dawn_pastes_over_a_sheet_on_a_wall_place(t)
	await _test_a_crew_pastes_a_wall_place_like_any_cell(t)

# ----------------------------------------------------------------- the rig ---

## A real city on `seed_value`'s map in the tree, over a run of its own on day `day`, and a real `Stroller`
## in it that the events and the walls are handed, as `main` hands them (`EventManager.use_player()`,
## `WorldSimulation.meet_her()`), the crowd keeping out of it. The day is started with every dawn
## already pasted, so the walls hold what a test puts on them.
func _open(t: TestRunner, seed_value: int, day := DAY) -> void:
	_map = MapCache.of(seed_value)
	_run = RunCity.started_run(seed_value)
	_library = AtlasLibrary.new()
	_city = RunCity.new_city(CITY_SCENE)
	t.add_child(_city)
	RunCity.build(_city, _run, _map, RunCity.new_builder(), false, _library)
	_run.header().set_day(day)
	GivenRun.pasted_through(_run, day)
	_walls = RunCity.poster_walls(_city)
	_walls.dress_for(day, DaySpec.for_day(day))
	_her = STROLLER_SCENE.instantiate()
	t.add_child(_her)
	RunCity.events(_city).use_player(_her)
	RunCity.show_her_to_the_walls_and_the_blackout(_city, _her)
	_seen = {"torn": 0, "pursuit": 0}

func _close() -> void:
	_steer(Vector2.ZERO)
	_her.free()
	_city.free()

func _count_a_tear() -> void:
	_seen["torn"] += 1

func _count_a_pursuit() -> void:
	_seen["pursuit"] += 1

## Holds the movement keys for a heading, as a player holds them: each axis pressed with the
## strength of its component, all four let go for `Vector2.ZERO`.
func _steer(heading: Vector2) -> void:
	for key in KEYS:
		Input.action_release(key)
	if heading.x != 0.0:
		Input.action_press(&"move_right" if heading.x > 0.0 else &"move_left", minf(1.0, absf(heading.x)))
	if heading.y != 0.0:
		Input.action_press(&"move_down" if heading.y > 0.0 else &"move_up", minf(1.0, absf(heading.y)))

## Lets `seconds` of game time pass on real ticks.
func _wait(t: TestRunner, seconds: float) -> void:
	await PhysicsTicks.pass_ticks(t, PhysicsTicks.ticks_for(seconds, SCALE), Callable(), SCALE)

## Lets ticks pass one at a time until `done` answers true, at most `seconds` of game time; answers
## whether it did.
func _wait_until(t: TestRunner, done: Callable, seconds: float) -> bool:
	for i in PhysicsTicks.ticks_for(seconds, SCALE):
		if done.call():
			return true
		await PhysicsTicks.pass_ticks(t, 1, Callable(), SCALE)
	return done.call()

## Puts her, facing north, `depth` px below the face of the wall `dx` px in from the west edge of
## the front tile `tile`, standing, and holds `heading`. At 22px (`PLAYER_BODY_RADIUS` and
## `Stroller.PRAM_BODY_RADIUS`) the pram's body is against the face.
func _stand_at(tile: Vector2i, dx: float, heading: Vector2, depth := 24.0) -> void:
	var rect := _map.tile_rect_to_world(Rect2i(tile, Vector2i.ONE))
	_her.reset_at(Vector2(rect.position.x + dx, rect.position.y + depth), Vector2.UP)
	_steer(heading)

## Every front tile by the building it is in front of, from the buildings' own places for a
## sheet, each building's tiles west to east: the same cells `PosterWalls` reads, found without it.
func _fronts_by_building() -> Array[Array]:
	var fronts := _walls.fronts()
	var found: Array[Array] = []
	for building in _city.buildings():
		var tiles: Array[Vector2i] = []
		for place in building.sheet_places():
			var front := _front_of(building, place, _map)
			if fronts.has(front):
				tiles.append(front)
		if not tiles.is_empty():
			tiles.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x)
			found.append(tiles)
	return found

## The building whose front is `tile`, or null.
func _building_of(tile: Vector2i) -> Building:
	for building in _city.buildings():
		for place in building.sheet_places():
			if _front_of(building, place, _map) == tile:
				return building
	return null

## The sidewalk tile before `place` on `building`.
static func _front_of(building: Building, place: Building.SheetPlace, map: CityMap) -> Vector2i:
	return map.world_to_tile(Vector2(building.front_x(place.at().x), building.global_position.y + Building.TILE * 0.5))

## The longest stretch of touching front cells in one building, at most `most` of them, west to east.
func _longest_run(most: int) -> Array[Vector2i]:
	var best: Array[Vector2i] = []
	for tiles in _fronts_by_building():
		var run: Array[Vector2i] = []
		for tile: Vector2i in tiles:
			if not run.is_empty() and tile.x != run[-1].x + 1:
				run = []
			run.append(tile)
			if run.size() > best.size():
				best.assign(run)
	return best.slice(0, most)

func _paste_all(run: Array[Vector2i]) -> void:
	_run.posters().reset()
	for tile in run:
		_run.posters().paste(tile, PosterArt.Kind.RULES, false, 1)

func _torn_in(run: Array[Vector2i]) -> int:
	var n := 0
	for tile in run:
		if _run.posters().is_torn(tile):
			n += 1
	return n

# --------------------------------------------------------------- the sheets ---

## The wanted notice is the one-X copy until the neighbor has been taken — day 10 behind her and
## its warning not among the steps she completed — and the two-X copy after, intact or torn.
func _test_the_wanted_notice_crosses_out_a_taken_neighbor(t: TestRunner) -> void:
	var run := RunState.new()
	run.start_run(SEEDS[0])
	run.header().set_day(ResistanceSteps.NEIGHBOR_DAY + 2)
	GivenRun.completed_steps(run, [ResistanceSteps.warning_step().index])
	t.check(_sheet_of(PosterArt.Kind.WANTED, run) == CityKit.sheet(CityKit.Sheet.WANTED).picture(),
			"a warned neighbor's face is not crossed out")
	GivenRun.completed_steps(run, [])
	t.check(_sheet_of(PosterArt.Kind.WANTED, run) == CityKit.sheet(CityKit.Sheet.WANTED_CROSSED).picture(),
			"a taken neighbor's face is crossed out")
	t.check(_sheet_of(PosterArt.Kind.LEADER, run) == CityKit.sheet(CityKit.Sheet.LEADER).picture(),
			"and no other kind changes")

## The picture of a whole sheet of `kind` in `run`.
func _sheet_of(kind: PosterArt.Kind, run: RunState) -> StringName:
	return PosterArt.part_for(kind, PosterState.INTACT, run.neighbor_was_taken()).picture()

## **The crossed notice reaches the wall from the run's state.** No front holds a run:
## `PosterWalls` asks the run whether the neighbor was taken and hands each `Building` the answer
## with its cells, at dawn and after a tear, and the building lays its sheets by it. So a taken neighbor in the run is
## a crossed notice on the wall, intact at dawn and torn after a tear, and a warned one is the plain notice. The tear
## is made by a push, on real ticks. That late every place is pasted two sheets high, the second over the first.
func _test_the_wall_draws_the_crossed_notice_from_the_run(t: TestRunner) -> void:
	var day := ResistanceSteps.NEIGHBOR_DAY + 2
	await _open(t, SEEDS[0], day)
	var tiles: Array = _walls.fronts().keys()
	tiles.sort()
	t.check(not tiles.is_empty(), "there is a front to paste the wanted notice on")
	if tiles.is_empty():
		_close()
		return
	var tile: Vector2i = tiles[0]
	var building := _watch_the_front_of(tile)
	_run.posters().paste(tile, PosterArt.Kind.WANTED, false, 1)

	GivenRun.completed_steps(_run, [])
	_walls.dress_for(day, DaySpec.for_day(day))
	await UI.frames(t, 2)
	t.check(_sheets_on(building) == ["poster_wanted_crossed", "poster_wanted_crossed"],
			"at dawn, a taken neighbor in the run is the crossed notice on the front (%s)" % [_sheets_on(building)])

	GivenRun.completed_steps(_run, [ResistanceSteps.warning_step().index])
	_walls.dress_for(day, DaySpec.for_day(day))
	await UI.frames(t, 2)
	t.check(_sheets_on(building) == ["poster_wanted", "poster_wanted"],
			"a warned neighbor's front has the plain notice at dawn (%s)" % [_sheets_on(building)])

	GivenRun.completed_steps(_run, [])
	_stand_at(tile, 1.0, Vector2.UP)
	var torn := await _wait_until(t, func() -> bool: return _run.posters().is_torn(tile), 3.0)
	t.check(torn, "a push tears the wanted notice")
	await UI.frames(t, 2)
	var which := int(_run.posters().sheet_at(tile)["tear"])
	var scrap := String(CityKit.torn_sheet(CityKit.Sheet.WANTED_CROSSED, which).picture()).get_file()
	t.check(_sheets_on(building) == [scrap, "poster_wanted_crossed"],
			"after a tear, the torn sheet is the crossed notice torn, and the one over it is whole (%s)" % [_sheets_on(building)])
	_close()

## The names of the sheets `building` last drew, in order.
func _sheets_on(building: Building) -> Array[String]:
	var names: Array[String] = []
	for entry in SheetsInTheRecord.drawn(building):
		var picture: StringName = entry.picture
		if SheetsInTheRecord.is_a_sheet(picture):
			names.append(String(picture).get_file())
	return names

func _test_the_state_survives_a_round_trip_and_a_lost_day(t: TestRunner) -> void:
	var state := PosterState.new()
	state.paste(Vector2i(3, 4), PosterArt.Kind.RULES, false, 1)
	state.paste(Vector2i(3, 4), PosterArt.Kind.LEADER, true, -1)
	state.mark_pasted_through(5)
	state.photograph()
	state.tear(Vector2i(3, 4), 2)
	state.paste(Vector2i(9, 4), PosterArt.Kind.CURFEW, false, 1)
	for _tear in 3:
		state.count_a_tear()
	var cell: Dictionary = state.sheet_at(Vector2i(3, 4))
	t.check(int(cell["under"]) == PosterArt.Kind.RULES and int(cell["kind"]) == PosterArt.Kind.LEADER,
			"a sheet pasted over with an offset keeps the old one beneath it")
	var data := JSON.parse_string(JSON.stringify(state.to_data())) as Dictionary
	var loaded := PosterState.new()
	loaded.restore(data)
	t.check(loaded.to_data() == state.to_data(), "the walls survive a trip through a save file")
	loaded.give_back()
	t.check(loaded.cells().size() == 1 and loaded.has_intact_sheet(Vector2i(3, 4)) \
			and loaded.tears_made() == 0 and loaded.pasted_through() == 5,
			"a lost day gives back the morning's walls: the tear, the crew's sheet and the count go")
	state.paste(Vector2i(3, 4), PosterArt.Kind.UNIFORM, false, 1)
	t.check(int(state.sheet_at(Vector2i(3, 4))["under"]) == PosterState.NONE \
			and not state.is_torn(Vector2i(3, 4)),
			"a sheet pasted exactly over a torn one replaces it")

# ----------------------------------------------------------------- the walls ---

# ------------------------------------------------------------ the drawn walls ---

## A front of a drawn street: the places for a sheet on one wall, a tile apart, and nothing else a building
## is asked by `PosterWalls` (those places, its width, whether it is burnt out) and nothing it
## is told but the sheets it is handed to draw, which it keeps for the case to read.
class _Front extends Building:
	var _drawn_places: Array[SheetPlace] = []
	var _drawn_burnt := false
	var handed: Dictionary = {}
	## The columns it was last told are pasted two sheets high.
	var handed_two_high: Dictionary = {}

	func _init() -> void:
		super(FrontGrid.new())

	## Stands the front's `count` cells with the wall's west edge at `west` and its row's top at
	## `top`, so the cell `PosterWalls` finds in front of each is the tile it names.
	func stand_as_a_wall(west: float, top: float, count: int, burnt_out: bool) -> void:
		position = Vector2(west + count * Building.TILE * 0.5, top)
		_drawn_burnt = burnt_out
		stand_on(Rect2i(), Vector2(count * Building.TILE, Building.TILE), 0,
				GameEnums.BlockPurpose.RESIDENTIAL, Building.TILE)
		for i in count:
			_drawn_places.append(SheetPlace.new(Vector2((i + 0.5) * Building.TILE, 0.0), CityKit.Ground.WALL,
					0.0 if i > 0 and i < count - 1 else SheetPlace.NO_SIGN))

	## Overrides Building.sheet_places.
	func sheet_places() -> Array[SheetPlace]:
		return _drawn_places

	## Overrides Building.is_burnt.
	func is_burnt() -> bool:
		return _drawn_burnt

	## Overrides Building.hand_over_posters.
	func hand_over_posters(cells: Dictionary, _taken: bool, two_high: Dictionary) -> void:
		handed = cells
		handed_two_high = two_high

	## The tags it was last handed, over the sheets and beneath them, column -> `GraffitiLook`.
	var tags_over: Dictionary = {}
	var tags_under: Dictionary = {}

	## Overrides Building.hand_over_graffiti.
	func hand_over_graffiti(over: Dictionary, under: Dictionary) -> void:
		tags_over = over
		tags_under = under

## Drawn walls: a street map with nothing but streets (`FakeStreetMap`), `STREETS` east-west streets
## of `BLOCKS` blocks each with one wall on every block's north-side frontage (the wall of block
## `b` of street `s` is `1 + (s + 2 * b) % 8` cells wide, from the block's west end), and a real
## `PosterWalls` over their fronts, on a run of its own. A last street holds four fronts that are
## not a front, the `decoys`: a lot facing the south sidewalk, one facing the sidewalk's inner lane,
## one facing a park and one in a junction.
class _DrawnWalls extends RefCounted:
	const STREETS := 8
	const BLOCKS := 5

	var map := FakeStreetMap.new()
	var run: RunState
	var walls := PosterWalls.new()
	## Every front, the walls first (row-major by street then block), then the decoys.
	var fronts: Array[_Front] = []
	## Each wall's tiles, west to east, by the wall's index.
	var tiles: Array[Array] = []
	## The tiles a front is on: the walls' and nobody else's.
	var wanted := {}
	var decoys: Array[Vector2i] = []
	## The run's tags the walls wear, once they are handed them (`wear_tags()`).
	var tags := Graffiti.none()

	## `burnt` is the index of a wall whose building is burnt out, or -1.
	func _init(run_seed: int, burnt := -1) -> void:
		run = RunCity.started_run(run_seed)
		var period := Lattices.up().period()
		for street in STREETS + 1:
			map.lay_a_street(Lattices.game().box_origin(Vector2i(1, street + 1)), period * (BLOCKS + 1), false)
		for street in STREETS:
			for block in BLOCKS:
				var first := Lattices.game().street_rect(Vector2i(block + 1, street + 1), true).position
				var cells := 1 + (street + 2 * block) % 8
				var wall: Array[Vector2i] = []
				for i in cells:
					wall.append(first + Vector2i(i, 0))
					wanted[first + Vector2i(i, 0)] = true
				_stand(first, cells, tiles.size() == burnt)
				tiles.append(wall)
		var last := Lattices.across().start_of(STREETS + 1)
		var inner := Vector2i(Lattices.up().end_of(1), last)
		_decoy(inner + Vector2i(0, Lattices.across().width() - 1))
		_decoy(inner + Vector2i(period, 1))
		map.lay(inner + Vector2i(2 * period, -1), GameEnums.TileType.PARK)
		_decoy(inner + Vector2i(2 * period, 0))
		_decoy(Vector2i(period * 4 + 1, last))
		var buildings: Array[Building] = []
		buildings.assign(fronts)
		walls.equip(RunTrace.new())
		walls.setup(buildings, map, run, DayStreets.new())

	func _decoy(tile: Vector2i) -> void:
		decoys.append(tile)
		_stand(tile, 1, false)

	func _stand(first: Vector2i, cells: int, burnt_out: bool) -> void:
		var rect := map.tile_rect_to_world(Rect2i(first, Vector2i(cells, 1)))
		var front := _Front.new()
		front.stand_as_a_wall(rect.position.x, rect.position.y, cells, burnt_out)
		fronts.append(front)

	## The morning `day`, as the calendar and the city's dressing do it: the walls photographed
	## for a retry, then dressed.
	func dawn(day: int) -> void:
		run.posters().photograph()
		walls.dress_for(day, DaySpec.for_day(day))

	## The indexes, west to east, of the cells of wall `wall` that hold a sheet.
	func papered(wall: int) -> Array[int]:
		var held: Array[int] = []
		for i in tiles[wall].size():
			if run.posters().has_sheet(tiles[wall][i]):
				held.append(i)
		return held

	## Hands the walls the run's tags at `tasks` done, from every cell they say a tag may stand on,
	## as the city's builder does, counted. Returns what it handed.
	func wear_tags(tasks: int) -> Graffiti:
		var resistance := ResistanceRunState.new()
		resistance.set_progress(tasks)
		var graffiti := Graffiti.new(GraffitiPlaces.of(walls.cells_for_tags(), Vector2i.ZERO,
				run.run_rng("graffiti")), resistance)
		graffiti.count_the_tasks()
		walls.wear(graffiti)
		tags = graffiti
		return graffiti

	## How many tags the fronts were last handed, over and beneath.
	func tags_handed() -> int:
		var count := 0
		for front in fronts:
			count += front.tags_over.size() + front.tags_under.size()
		return count

	func release() -> void:
		for front in fronts:
			front.free()
		walls.free()

## Whether a working of a wall of `cells` cells that pasted `count` of them took what its kind
## takes in `act`: the whole wall for the uniform sheet, two to four cells in acts II and III, at
## least half the wall in act IV, never more than the wall has.
func _took_what_its_kind_takes(kind: int, act: int, cells: int, count: int) -> bool:
	if kind == PosterArt.Kind.UNIFORM:
		return count == cells
	if act >= 4:
		return count >= ceili(cells * 0.5) and count <= cells
	return count >= mini(2, cells) and count <= mini(4, cells)

## **Where a sheet may stand**: on the sidewalk lane against a lot that faces an east-west street, and
## nowhere else: not a lot facing the south sidewalk, the sidewalk's inner lane, a park or a junction.
func _test_a_front_is_only_where_a_lot_faces_a_street(t: TestRunner) -> void:
	var drawn := _DrawnWalls.new(1)
	var fronts := drawn.walls.fronts()
	t.check(fronts.size() == drawn.wanted.size() and drawn.wanted.keys().all(
			func(tile: Vector2i) -> bool: return fronts.has(tile)),
			"the fronts are the lots' lanes against the street and no others (%d of %d)"
			% [fronts.size(), drawn.wanted.size()])
	t.check(drawn.decoys.size() == 4 and not drawn.decoys.any(
			func(tile: Vector2i) -> bool: return fronts.has(tile)),
			"a lot facing the south sidewalk, the inner lane, a park or a junction is no front")
	GivenRun.pasted_through(drawn.run, 11)
	drawn.dawn(12)
	var on_a_front := drawn.run.posters().cells().keys().all(
			func(tile: Vector2i) -> bool: return drawn.wanted.has(tile))
	t.check(not drawn.run.posters().cells().is_empty() and on_a_front,
			"a dawn pastes sheets, and only where a front is (%d sheets)" % drawn.run.posters().cells().size())
	drawn.release()

## **How many cells a working takes**, by kind and act, on every wall of a drawn street, one dawn at a
## time (a day before it is marked pasted, so nothing else is on the walls): one kind to a wall, in one
## run of cells, no kind before its day.
func _test_a_working_takes_the_cells_its_kind_takes(t: TestRunner) -> void:
	var wrong: Array[String] = []
	var worked := 0
	var uniform := 0
	for run_seed: int in [1, 2, 3]:
		for day: int in [4, 8, 12]:
			var drawn := _DrawnWalls.new(run_seed)
			GivenRun.pasted_through(drawn.run, day - 1)
			drawn.dawn(day)
			for wall in drawn.tiles.size():
				var held := drawn.papered(wall)
				if held.is_empty():
					continue
				worked += 1
				var cells: int = drawn.tiles[wall].size()
				var kind := int(drawn.run.posters().sheet_at(drawn.tiles[wall][held[0]])["kind"])
				var whole := held[-1] - held[0] + 1 == held.size()
				var one_kind := held.all(func(i: int) -> bool:
						return int(drawn.run.posters().sheet_at(drawn.tiles[wall][i])["kind"]) == kind)
				var named := "seed %d day %d wall %d (%d cells, %s, %d pasted)" % [run_seed, day, wall,
						cells, PosterArt.Kind.keys()[kind], held.size()]
				if not whole or not one_kind or day < int(PosterWalls.KIND_FIRST_DAY[kind]) \
						or not _took_what_its_kind_takes(kind, Tuning.act_for_day(day), cells, held.size()):
					wrong.append(named)
				if kind == PosterArt.Kind.UNIFORM:
					uniform += 1
			drawn.release()
	t.check(wrong.is_empty(), "a working takes one kind in one run of cells, as many as its kind takes (%s)"
			% ", ".join(wrong.slice(0, 4)))
	t.check(worked > 0 and uniform > 0, "the sweep had workings to check, uniform ones among them (%d, %d)"
			% [worked, uniform])

## **The walls fill day by day**: nothing is up before the first poster day, each day's walls hold
## yesterday's, no sheet shows an older one of its own kind, and a lost day's retry pastes the same
## dawn again.
func _test_the_walls_fill_day_by_day_and_a_retry_pastes_the_same_dawn(t: TestRunner) -> void:
	var drawn := _DrawnWalls.new(1)
	var before := 0
	var retried := true
	var first_day_up := 0
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		drawn.dawn(day)
		var cells := drawn.run.posters().cells()
		if day < PosterWalls.FIRST_DAY:
			t.check(cells.is_empty(), "nothing is on a wall on day %d" % day)
		for tile: Vector2i in cells:
			var kind := int(drawn.run.posters().sheet_at(tile)["kind"])
			t.check(day >= int(PosterWalls.KIND_FIRST_DAY[kind]), "day %d: no %s sheet before day %d"
					% [day, PosterArt.Kind.keys()[kind], PosterWalls.KIND_FIRST_DAY[kind]])
		t.check(cells.size() >= before, "day %d: the walls add to yesterday's (%d, %d)"
				% [day, before, cells.size()])
		before = cells.size()
		if day == PosterWalls.FIRST_DAY:
			first_day_up = before
		if day == 6:
			var first := drawn.run.posters().to_data()
			drawn.run.posters().give_back()
			GivenRun.pasted_through(drawn.run,
					mini(drawn.run.posters().pasted_through(), day - 1))
			drawn.walls.dress_for(day, DaySpec.for_day(day))
			retried = drawn.run.posters().to_data()["cells"] == first["cells"]
	t.check(first_day_up > 0, "some sheets are up on the first poster day's morning")
	t.check(retried, "a retried day pastes the same dawn")
	var beneath := 0
	var same_kind := 0
	for tile: Vector2i in drawn.run.posters().cells():
		var sheet := drawn.run.posters().sheet_at(tile)
		if int(sheet["under"]) != PosterState.NONE:
			beneath += 1
			same_kind += 1 if int(sheet["under"]) == int(sheet["kind"]) else 0
	t.check(beneath > 0 and same_kind == 0,
			"a sheet shows an older one beneath only where the older one is another kind (%d beneath, %d alike)"
			% [beneath, same_kind])
	drawn.release()

## **A burnt wall takes nothing**, and the walls the dawn asks before it hold exactly the sheets they
## held with none burnt. (The walls it asks after it are not held to that: a burnt wall that would
## have been worked skips the draws its working consumes, so the stream moves for every wall after
## it, as `PosterWalls._paste_the_dawn()`'s comment says.)
func _test_a_burnt_wall_takes_nothing_and_the_walls_before_it_are_unmoved(t: TestRunner) -> void:
	var whole := _DrawnWalls.new(1)
	GivenRun.pasted_through(whole.run, 11)
	whole.dawn(12)
	var burnt := -1
	for wall in whole.tiles.size():
		if not whole.papered(wall).is_empty():
			burnt = wall
	t.check(burnt > 0, "a wall is worked on the dawn it is burnt on, after others")
	var charred := _DrawnWalls.new(1, burnt)
	GivenRun.pasted_through(charred.run, 11)
	charred.dawn(12)
	t.check(burnt >= 0 and charred.papered(burnt).is_empty(), "a burnt wall takes no sheet")
	var moved: Array[int] = []
	for wall in burnt:
		for tile: Vector2i in whole.tiles[wall]:
			if whole.run.posters().sheet_at(tile) != charred.run.posters().sheet_at(tile):
				moved.append(wall)
				break
	t.check(moved.is_empty(), "no wall before the burnt one is pasted differently (%s)"
			% str(moved.slice(0, 5)))
	whole.release()
	charred.release()

## **The last days' walls are pasted two sheets high**: a front told so has a second sheet at each of its places with a
## sheet but where the run's list has a sign, goes on having it, and none of it is state: the run holds one sheet a
## place, as many as on a wall one sheet high. None before the first such day, all from the last on.
func _test_the_last_days_walls_are_pasted_two_sheets_high(t: TestRunner) -> void:
	var drawn := _DrawnWalls.new(1)
	drawn.wear_tags(8)
	var begun := {}
	var wrong: Array[String] = []
	var signs := 0
	var partly := 0
	for day in range(PosterWalls.FIRST_TWO_HIGH - 1, Tuning.RUN_LENGTH_DAYS + 1):
		drawn.dawn(day)
		var high := 0
		var hung := 0
		for wall in drawn.tiles.size():
			var front := drawn.fronts[wall]
			var may := {}
			for i in drawn.tiles[wall].size():
				if front.handed.has(i) and not drawn.tags.has_a_place_at(drawn.tiles[wall][i]):
					may[i] = true
				signs += 1 if front.handed.has(i) and drawn.tags.has_a_place_at(drawn.tiles[wall][i]) else 0
			var two_high := front.handed_two_high
			if may.is_empty():
				if not two_high.is_empty():
					wrong.append("day %d wall %d: a second sheet over no first" % [day, wall])
				continue
			hung += 1
			if two_high.is_empty():
				if begun.has(wall) or day >= PosterWalls.ALL_TWO_HIGH:
					wrong.append("day %d wall %d: one sheet high" % [day, wall])
				continue
			begun[wall] = true
			high += 1
			if two_high != may:
				wrong.append("day %d wall %d: %s two high of %s" % [day, wall, two_high.keys(), may.keys()])
		t.check(day >= PosterWalls.FIRST_TWO_HIGH or high == 0, "day %d: no wall is two sheets high yet" % day)
		partly += 1 if high > 0 and high < hung else 0
	t.check(wrong.is_empty(), "a front begins on a day of its own and has every place but a sign's two high (%s)"
			% ", ".join(wrong.slice(0, 4)))
	t.check(signs > 0 and partly > 0, "some sheets hung at a sign's place (%d) and some days had both kinds of front (%d)"
			% [signs, partly])
	drawn.release()

## Every front of a generated city is before a place its building has for a sheet, off her block and off the power
## station: a guarantee over real buildings, which no drawn front holds.
func _test_every_front_of_a_generated_city_is_a_sheets_place(t: TestRunner) -> void:
	for seed_value: int in SEEDS:
		var map := MapCache.of(seed_value)
		var run := RunCity.started_run(seed_value)
		var city := RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, map)
		var before: Dictionary[Vector2i, Building] = {}
		for building in city.buildings():
			for place in building.sheet_places():
				before[_front_of(building, place, map)] = building
		var fronts := RunCity.poster_walls(city).fronts()
		var wrong: Array[String] = []
		for tile: Vector2i in fronts:
			var building: Building = before.get(tile)
			if building == null or building.is_on_home_block() or building.is_power_station():
				wrong.append(str(tile))
		t.check(fronts.size() > 0 and wrong.is_empty(), "seed %d: every front is a sheet's place off her block (%d; %s)"
				% [seed_value, fronts.size(), ", ".join(wrong.slice(0, 5))])
		city.free()

# ------------------------------------------------------------- the marble bag ---

## The pre-bag's one marble is the run's first tear and it is safe; every bag after it holds exactly
## one pursuit in ten, whatever order the draws come out in; the same seed draws the same marbles;
## and a bag brought forward by `skip()` draws on exactly as the one that was drawn from.
func _test_the_marble_bag_is_exact_and_reproducible(t: TestRunner) -> void:
	var bags := 20
	var a := MarbleBag.new(PosterWalls.TEAR_PRE_BAG, PosterWalls.TEAR_BAG, 4242)
	var first: Array[bool] = []
	for i in PosterWalls.TEAR_PRE_BAG.size() + bags * PosterWalls.TEAR_BAG.size():
		first.append(a.draw())
	t.check(not first[0], "the run's first tear never brings a pursuer")
	var per_bag := PosterWalls.TEAR_BAG.count(true)
	var uneven: Array[String] = []
	var positions := {}
	for b in bags:
		var start := PosterWalls.TEAR_PRE_BAG.size() + b * PosterWalls.TEAR_BAG.size()
		var bag := first.slice(start, start + PosterWalls.TEAR_BAG.size())
		if bag.count(true) != per_bag:
			uneven.append("bag %d: %d" % [b, bag.count(true)])
		positions[bag.find(true)] = true
	t.check(uneven.is_empty(), "every bag after the pre-bag holds exactly %d pursuit(s) (%s)"
			% [per_bag, ", ".join(uneven)])
	t.check(positions.size() > 3, "and where in its bag the pursuit comes is drawn, not fixed (%d places)"
			% positions.size())
	var again := MarbleBag.new(PosterWalls.TEAR_PRE_BAG, PosterWalls.TEAR_BAG, 4242)
	var same := true
	for drawn in first:
		same = same and again.draw() == drawn
	t.check(same, "the same seed draws the same marbles")
	var skipped := MarbleBag.new(PosterWalls.TEAR_PRE_BAG, PosterWalls.TEAR_BAG, 4242)
	skipped.skip(17)
	var resumed := true
	for i in range(17, first.size()):
		resumed = resumed and skipped.draw() == first[i]
	t.check(resumed, "a bag skipped forward draws on exactly as the drawn one does")

# ---------------------------------------------------------------- the push ---

## **A crew under a corner the joystick's controls cover does not paste** (dappled-swan's
## the-sightings, the filer's reading that a crew's pasting is a sighting): a `poster_crew` standing on
## a front, with the day's own visible area laid so the crew is only under the left corner, pastes
## nothing in the joystick scheme over several of `PosterWalls.PASTE_EVERY`, and pastes in the tap
## scheme with the same view. The walls work the crews on the ticks they have a player to watch for,
## so a real `Stroller` stands in the city.
func _test_a_crew_under_a_covered_corner_does_not_paste(t: TestRunner) -> void:
	await _open(t, SEEDS[0])
	var tiles: Array = _walls.fronts().keys()
	tiles.sort()
	t.check(not tiles.is_empty(), "there is a front for a crew to stand at")
	if tiles.is_empty():
		_close()
		return
	var tile: Vector2i = tiles[0]
	var at := _map.tile_to_world(tile)
	var crew := RunCity.events(_city).spawn_extra(Shipped.rows().by_id("poster_crew"),
			at)
	# She stands where the camera's view puts the crew only under the left corner the controls cover.
	var corner := TouchCover.joystick().left_corner().get_center() - ScreenOrientation.DESIGN_SIZE * 0.5
	_her.teleport_to(at - corner * 0.5)
	await _wait(t, 0.5)
	for joystick: bool in [true, false]:
		# A day started again clears what the crews were working at.
		_walls.dress_for(DAY, DaySpec.for_day(DAY))
		_run.posters().reset()
		GivenRun.pasted_through(_run, DAY)
		RunCity.events(_city).use_controls(TouchCover.joystick() if joystick else null)
		await _wait(t, 0.2)
		t.check(RunCity.events(_city).sees(at) != joystick,
				"%s scheme: the crew is %s from where she stands" % ["joystick" if joystick else "tap",
				"under the corner" if joystick else "in view"])
		# The tap scheme's crew is done with its first sheet at `FIRST_PASTE_AFTER`; the joystick's is
		# given two `PASTE_EVERY` more than that to paste nothing.
		await _wait(t, PosterWalls.FIRST_PASTE_AFTER + 2.0 * PosterWalls.PASTE_EVERY if joystick
				else PosterWalls.FIRST_PASTE_AFTER + 0.5)
		var pasted := _run.posters().cells().size()
		t.check((pasted == 0) == joystick,
				"%s scheme: a crew only under the left corner pasted %d sheets"
				% ["joystick" if joystick else "tap", pasted])
	RunCity.events(_city).retire(crew)
	_close()

## A push tears nothing that is not a push: walking along the wall, even drifting into it, along a
## wall of intact sheets. Her heading has to point into the wall (`PosterWalls.PRESS_INTO`).
func _test_a_push_tears_and_walking_past_does_not(t: TestRunner) -> void:
	await _open(t, SEEDS[0])
	var tiles: Array = _walls.fronts().keys()
	t.check(tiles.size() > 25, "there are fronts to push against (%d)" % tiles.size())
	var run := _longest_run(6)
	t.check(run.size() >= 3, "there is a wall of at least three cells to walk along (%d)" % run.size())
	if tiles.size() <= 25 or run.size() < 3:
		_close()
		return
	var span := float(run.size()) * Tuning.TILE_SIZE / Tuning.WALK_SPEED
	_paste_all(run)
	_stand_at(run[0], 1.0, Vector2.RIGHT)
	await _wait(t, span)
	t.check(_torn_in(run) == 0, "walking along the wall tears nothing")
	_stand_at(run[0], 1.0, Vector2(1.0, -0.2))
	await _wait(t, span)
	t.check(_torn_in(run) == 0 and _her.global_position.x > _map.tile_to_world(run[1]).x,
			"and drifting into it while walking along it tears nothing")

	_paste_all(run)
	var tile := run[0]
	_stand_at(tile, 1.0, Vector2.UP)
	await _wait(t, PosterWalls.PRESS_TO_TEAR * 0.75)
	_steer(Vector2.ZERO)
	await _wait(t, 0.2)
	_stand_at(tile, 1.0, Vector2.UP)
	await _wait(t, PosterWalls.PRESS_TO_TEAR * 0.75)
	t.check(_run.posters().has_intact_sheet(tile), "letting go before the time is up starts it again")
	await _wait(t, PosterWalls.PRESS_TO_TEAR * 0.5 + 0.1)
	t.check(_run.posters().is_torn(tile), "a push held for the time tears the sheet")
	t.check(_run.posters().tears_made() == 1, "and counts one tear")

	# The diagonal slides her along the wall at walking speed, so the sheet she stands before when
	# the time is up is the one she has slid to: a wall of sheets, one of them comes down.
	_steer(Vector2.ZERO)
	await _wait(t, 0.2)
	_paste_all(run)
	_stand_at(tile, 1.0, Vector2(1.0, -1.0))
	var torn := await _wait_until(t, func() -> bool: return _torn_in(run) > 0,
			PosterWalls.PRESS_TO_TEAR + 0.4)
	t.check(torn, "a diagonal into the wall is a push too")
	_run.posters().paste(tile, PosterArt.Kind.CURFEW, false, 1)
	t.check(_run.posters().has_intact_sheet(tile), "a torn sheet pasted again is whole")
	_close()

## A heading into the wall from back on the sidewalk is a walk toward it, not a push: a bollard
## across the front tile holds her past `PosterWalls.PRESS_REACH` of the face, pressing north.
func _test_a_push_held_off_the_wall_does_not_tear(t: TestRunner) -> void:
	await _open(t, SEEDS[0])
	var tile: Vector2i = _longest_run(1)[0]
	var rect := _map.tile_rect_to_world(Rect2i(tile, Vector2i.ONE))
	var bollard := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(Tuning.TILE_SIZE * 1.5, 8.0)
	shape.shape = box
	bollard.add_child(shape)
	bollard.position = Vector2(rect.get_center().x, rect.position.y + 2.0)
	_city.add_child(bollard)
	_run.posters().paste(tile, PosterArt.Kind.RULES, false, 1)
	_stand_at(tile, rect.size.x * 0.5, Vector2.UP, rect.size.y - 1.0)
	await _wait(t, 2.0)
	var back := _her.global_position.y - rect.position.y
	t.check(back > PosterWalls.PRESS_REACH and back < rect.size.y,
			"she is held on the front tile, back of the push's reach (%.1fpx from the face)" % back)
	t.check(_run.posters().has_intact_sheet(tile),
			"a heading into the wall from back on the sidewalk tears nothing")
	bollard.free()
	await _wait(t, PosterWalls.PRESS_TO_TEAR + 0.2)
	t.check(_run.posters().is_torn(tile), "and the same push at the face tears it")
	_close()

## The tears' marbles, one push to a fresh sheet each: the pre-bag and two whole bags after it. The
## run's first tear sends nobody, two whole bags send exactly two pursuers, every tear and every
## pursuer tells the counter once, a lost day gives the tears back so the retry draws the same
## marbles again, and a marble drawn while a pursuer is on his way sends nobody more.
func _test_the_tears_draw_the_marbles(t: TestRunner) -> void:
	await _open(t, SEEDS[0])
	var tiles: Array = _walls.fronts().keys()
	tiles.sort()
	var tears := PosterWalls.TEAR_PRE_BAG.size() + 2 * PosterWalls.TEAR_BAG.size()
	t.check(tiles.size() > tears, "there are fronts to tear (%d)" % tiles.size())
	if tiles.size() <= tears:
		_close()
		return
	EventBus.poster_torn.connect(_count_a_tear)
	EventBus.poster_pursuit_sent.connect(_count_a_pursuit)
	_run.posters().photograph()
	var first_marbles := await _tear_one_sheet_each(t, tiles, tears)
	t.check(_run.posters().tears_made() == tears, "every push tore its sheet (%d of %d)"
			% [_run.posters().tears_made(), tears])
	t.check(not first_marbles[0], "the run's first tear sends nobody")
	t.check(first_marbles.count(true) == 2, "two whole bags of tears send exactly two pursuers (%d)"
			% first_marbles.count(true))
	t.check(_seen["torn"] == tears, "every tear tells the counter (%d of %d)" % [_seen["torn"], tears])
	t.check(_seen["pursuit"] == first_marbles.count(true),
			"and every pursuer a tear sent tells it too, once each (%d)" % _seen["pursuit"])
	_run.posters().give_back()
	var again := await _tear_one_sheet_each(t, tiles, tears)
	t.check(again == first_marbles, "a lost day gives the tears back and the retry draws the same marbles")
	await _let_the_pursuer_go(t)
	var before: int = _seen["pursuit"]
	RunCity.events(_city).send_a_pursuer()
	RunCity.events(_city).send_a_pursuer()
	t.check(_seen["pursuit"] == before + 1,
			"a second marble while the pursuer is on his way sends nobody, told to the counter once")
	EventBus.poster_torn.disconnect(_count_a_tear)
	EventBus.poster_pursuit_sent.disconnect(_count_a_pursuit)
	_close()

## Pushes `count` fresh sheets down one at a time, her held north against each wall, and answers for
## each whether its tear sent a pursuer. A pursuer sent is let go once he is in the world, so the
## next marble is asked about on its own.
func _tear_one_sheet_each(t: TestRunner, tiles: Array, count: int) -> Array[bool]:
	var sent: Array[bool] = []
	for i in count:
		var tile: Vector2i = tiles[i]
		_run.posters().paste(tile, PosterArt.Kind.RULES, false, 1)
		var pursuits: int = _seen["pursuit"]
		_stand_at(tile, Tuning.TILE_SIZE * 0.5, Vector2.UP)
		await _wait_until(t, func() -> bool: return _run.posters().is_torn(tile), 2.0)
		sent.append(_seen["pursuit"] > pursuits)
		if sent[-1]:
			await _let_the_pursuer_go(t, true)
	return sent

## Waits for the pursuer a tear sent to be in the world, takes him out of it, and lets a tick pass.
## `expected` says one was sent, so that he must come into the world within the wait.
func _let_the_pursuer_go(t: TestRunner, expected := false) -> void:
	var def := Shipped.rows().on_foot_on(DaySpec.for_day(
			RunCity.events(_city).world.day()))
	var found: Array[EventInstance] = []
	await _wait_until(t, func() -> bool:
		found.assign(RunCity.events(_city).instances().filter(func(e: EventInstance) -> bool:
				return e.row() == def))
		return not found.is_empty(), 3.0)
	if expected:
		t.check(not found.is_empty(), "the pursuer a tear sent comes into the world")
	for pursuer in found:
		RunCity.events(_city).retire(pursuer)
	await PhysicsTicks.pass_ticks(t, 2, Callable(), SCALE)

# ---------------------------------------------------------------- the slide ---

## A push held along a wall of intact sheets: the first takes `PRESS_TO_TEAR`, then every next sheet
## tears as she comes in front of it, at the speed a diagonal slides her (the old once-per-timer
## rule skipped a sheet in two at this speed: each tear left the next cell's count to start from
## zero). Letting go re-arms the wait; walking past without a push tears nothing; and each sheet
## torn draws its own marble.
func _test_a_held_push_tears_every_sheet_she_slides_past(t: TestRunner) -> void:
	await _open(t, SEEDS[0])
	var run := _longest_run(6)
	t.check(run.size() >= 3, "there is a wall of at least three cells to slide along (%d)" % run.size())
	if run.size() < 3:
		_close()
		return
	var sheets := run.size()
	var diagonal := Vector2(1.0, -1.0)
	var last_left := _map.tile_rect_to_world(Rect2i(run[-1], Vector2i.ONE)).position.x
	var reached_the_last := func() -> bool: return _her.global_position.x > last_left + 8.0
	var guard := float(sheets) * Tuning.TILE_SIZE / 40.0 + PosterWalls.PRESS_TO_TEAR

	# She stops against the first sheet until it gives (a heading straight into the wall), then
	# slides on with the push held (the diagonal).
	_paste_all(run)
	_stand_at(run[0], 1.0, Vector2.UP)
	await _wait_until(t, func() -> bool: return _run.posters().is_torn(run[0]),
			PosterWalls.PRESS_TO_TEAR + 0.2)
	_steer(diagonal)
	await _wait_until(t, reached_the_last, guard)
	t.check(reached_the_last.call(), "she slid along the whole run")
	t.check(_torn_in(run) == sheets, "a diagonal held along %d adjacent sheets tears all of them (%d)"
			% [sheets, _torn_in(run)])
	t.check(_run.posters().tears_made() == sheets, "and draws one marble for each (%d)" % _run.posters().tears_made())

	# The first sheet of a push still waits for the time.
	_steer(Vector2.ZERO)
	await _wait(t, 0.1)
	_paste_all(run)
	_stand_at(run[0], 1.0, Vector2.UP)
	await _wait(t, PosterWalls.PRESS_TO_TEAR * 0.75)
	t.check(_torn_in(run) == 0, "the first sheet of a push still waits for the time")
	var passed := await _wait_until(t, func() -> bool: return _torn_in(run) > 0,
			PosterWalls.PRESS_TO_TEAR)
	t.check(passed and _torn_in(run) == 1 and _run.posters().is_torn(run[0]),
			"and tears once it has passed")

	# The push a player makes: a diagonal held while walking into the wall, never stopping, slides
	# her along at walking speed (the wall keeps her speed along it), so the 0.4s covers about 37px,
	# more than a 32px cell. Entering the wall 20px into the first cell, that sheet is slid past before it elapses and
	# escapes, the second tears, and every sheet after it comes down as she reaches it (the old rule
	# restarted the count after each tear and so skipped every second one).
	_steer(Vector2.ZERO)
	await _wait(t, 0.1)
	_paste_all(run)
	_stand_at(run[0], 20.0, diagonal)
	await _wait_until(t, reached_the_last, guard)
	t.check(_run.posters().has_intact_sheet(run[0]),
			"the sheet she was already past when the time elapsed escapes the first tear")
	var rest_torn := true
	for i in range(1, sheets):
		rest_torn = rest_torn and _run.posters().is_torn(run[i])
	t.check(rest_torn, "and every sheet after the first tear comes down as she reaches it")
	t.check(_run.posters().tears_made() == sheets - 1, "one marble each (%d)" % _run.posters().tears_made())

	# Letting go re-arms the wait: the next sheet she stands before takes the time again.
	_steer(Vector2.ZERO)
	await _wait(t, 0.2)
	_run.posters().paste(run[0], PosterArt.Kind.RULES, false, 1)
	_stand_at(run[0], 1.0, Vector2.UP)
	await _wait(t, PosterWalls.PRESS_TO_TEAR * 0.75)
	t.check(_run.posters().has_intact_sheet(run[0]),
			"after letting go the next push waits for the time again")
	_close()

## A door, a portico or a fire escape's column is a front tile with no sheet. Crossing one at
## walking speed takes under 0.4s, so a slide that ended there would start its count again and the
## sheet after the door would escape. The door is a real one: a front tile of the city between two
## cells of the same wall that carry no sheet. A push held across it tears the sheet beyond at once;
## turning out of the wall in the doorway, or walking off the front, ends the slide so that the next
## push waits for the time again.
func _test_a_door_in_the_wall_does_not_end_the_slide(t: TestRunner) -> void:
	await _open(t, SEEDS[0])
	var fronts := _walls.fronts()
	var run: Array[Vector2i] = []
	for tile: Vector2i in fronts:
		var door := tile + Vector2i.RIGHT
		# A front by the map's own reading (the sidewalk in front of a building) that no sheet goes on.
		if not fronts.has(door) and fronts.has(door + Vector2i.RIGHT) \
				and _map.pavement_inward(door) == Vector2i.UP \
				and _map.tile_at(door + Vector2i.UP) == GameEnums.TileType.BUILDING \
				and (run.is_empty() or tile < run[0]):
			run.assign([tile, door, door + Vector2i.RIGHT])
	t.check(run.size() == 3, "there are two cells with a door between them to push across")
	if run.size() != 3:
		_close()
		return
	var diagonal := Vector2(1.0, -1.0)
	var across := func() -> bool: return _run.posters().is_torn(run[2])
	_run.posters().paste(run[0], PosterArt.Kind.RULES, false, 1)
	_run.posters().paste(run[2], PosterArt.Kind.RULES, false, 1)
	# She stands against the first sheet until it gives, then slides across the door to the third.
	_stand_at(run[0], 1.0, Vector2.UP)
	var first := await _wait_until(t, func() -> bool: return _run.posters().is_torn(run[0]),
			PosterWalls.PRESS_TO_TEAR + 0.2)
	t.check(first, "the sheet before the door tears")
	_steer(diagonal)
	var crossed := await _wait_until(t, across, 3.0 * Tuning.TILE_SIZE / 40.0)
	t.check(crossed, "a push held across a door tears the next sheet at once")
	var tears: int = _run.posters().tears_made()
	var beyond_door := _map.tile_rect_to_world(Rect2i(run[2], Vector2i.ONE)).position.x
	t.check(_her.global_position.x > beyond_door and tears == 2,
			"she tore it as she came in front of it, not before the door (%d tears)" % tears)

	# Turning out of the wall in the doorway ends the slide: the next sheet waits for the time.
	_stand_at(run[1], 4.0, Vector2.RIGHT)
	await _wait(t, 0.1)
	# The diagonal is held before she is put in front of the sheet, so that the walls have read
	# the new heading by the first tick she is there.
	_steer(diagonal)
	await _wait(t, 0.1)
	_run.posters().paste(run[2], PosterArt.Kind.RULES, false, 1)
	_stand_at(run[2], 1.0, diagonal)
	await _wait(t, PosterWalls.PRESS_TO_TEAR * 0.75)
	t.check(_run.posters().has_intact_sheet(run[2]),
			"turning out of the wall in the doorway ends the slide")

	# Leaving the front altogether ends it too: a point far from the wall is no front tile.
	_run.posters().paste(run[0], PosterArt.Kind.RULES, false, 1)
	_stand_at(run[0], 1.0, Vector2.UP)
	await _wait_until(t, func() -> bool: return _run.posters().is_torn(run[0]),
			PosterWalls.PRESS_TO_TEAR + 0.2)
	_steer(diagonal)
	await _wait(t, 0.5)
	_stand_at(run[1], 4.0, diagonal, 5.0 * Tuning.TILE_SIZE)
	await _wait(t, 0.1)
	# The diagonal is held before she is put in front of the sheet, so that the walls have read
	# the new heading by the first tick she is there.
	_steer(diagonal)
	await _wait(t, 0.1)
	_run.posters().paste(run[2], PosterArt.Kind.RULES, false, 1)
	_stand_at(run[2], 1.0, diagonal)
	await _wait(t, PosterWalls.PRESS_TO_TEAR * 0.75)
	t.check(_run.posters().has_intact_sheet(run[2]), "walking off the front ends the slide")
	_close()

# --------------------------------------------------------------- the tags ---

## **A tag stands only on a cell with blank wall on both sides and no alley ground near**: every cell
## the walls give for a tag is a front whose two neighbors on the same wall are fronts too, with no
## alley tile within `GRAFFITI_ALLEY_CLEARANCE` of the wall's own tile, and every such cell is given.
## Alley ground is laid at three walls, one tile in from the street, as a courtyard's passage lies on
## a map that lists it among no alley lots; a wall end and a cell near that ground are each left out.
func _test_a_tag_keeps_clear_of_a_wall_end_and_of_alley_ground(t: TestRunner) -> void:
	var drawn := _DrawnWalls.new(1)
	var alleys: Array[Vector2i] = []
	for wall: Array in drawn.tiles:
		if wall.size() >= 7 and alleys.size() < 3:
			var at: Vector2i = wall[3]
			alleys.append(at + Vector2i(0, -1 - PosterWalls.GRAFFITI_ALLEY_CLEARANCE))
	for tile in alleys:
		drawn.map.lay(tile, GameEnums.TileType.ALLEY)
	var given := {}
	for tile in drawn.walls.cells_for_tags():
		given[tile] = true
	var wanted := {}
	var at_an_end := 0
	var near_an_alley := 0
	for wall: Array in drawn.tiles:
		for i in wall.size():
			var tile: Vector2i = wall[i]
			var inside := i > 0 and i < wall.size() - 1
			var clear := true
			for alley in alleys:
				var apart := (alley - (tile + Vector2i.UP)).abs()
				clear = clear and maxi(apart.x, apart.y) > PosterWalls.GRAFFITI_ALLEY_CLEARANCE
			at_an_end += 0 if inside else 1
			near_an_alley += 1 if inside and not clear else 0
			if inside and clear:
				wanted[tile] = true
	t.check(alleys.size() == 3 and at_an_end > 0 and near_an_alley > 0,
			"the drawn walls have wall ends and cells near alley ground to leave out (%d, %d)"
			% [at_an_end, near_an_alley])
	t.check(given.size() > 0 and given == wanted,
			"a tag's cells are the inside cells of a wall clear of alley ground, and all of them (%d of %d)"
			% [given.size(), wanted.size()])
	drawn.release()

## **A tag pastes nothing and tears nothing**: over every dawn from the first poster day to the last,
## the walls hold the same sheets with eight tasks' tags worn as with none (the wall places kept bare
## in both), the tags handed to the fronts all the while.
func _test_a_tag_pastes_and_tears_nothing(t: TestRunner) -> void:
	var bare := _DrawnWalls.new(1)
	bare.wear_tags(0)
	var sprayed := _DrawnWalls.new(1)
	sprayed.wear_tags(8)
	var differ: Array[int] = []
	var handed := 0
	for day in range(PosterWalls.FIRST_DAY, Tuning.RUN_LENGTH_DAYS + 1):
		bare.dawn(day)
		sprayed.dawn(day)
		handed = maxi(handed, sprayed.tags_handed())
		if bare.run.posters().to_data() != sprayed.run.posters().to_data():
			differ.append(day)
	t.check(handed > 0, "the fronts were handed tags (%d)" % handed)
	t.check(differ.is_empty(), "the walls hold the same sheets with tags as without (days %s differ)"
			% [differ])
	bare.release()
	sprayed.release()

## A run of the opened city's walls with eight tasks' tags worn, from every cell the walls say a tag
## may stand on, as the city's builder hands them; the front tiles that wear one, sorted.
func _wear_every_tag() -> Array[Vector2i]:
	var resistance := ResistanceRunState.new()
	resistance.set_progress(Tuning.GRAFFITI_AFTER_TASKS.size() - 1)
	var graffiti := Graffiti.new(GraffitiPlaces.of(_walls.cells_for_tags(), _map.home_tile(),
			_run.run_rng("graffiti")), resistance)
	graffiti.count_the_tasks()
	_walls.wear(graffiti)
	var tagged: Array[Vector2i] = []
	for tile: Vector2i in _walls.fronts():
		if graffiti.tag_at(tile) != null:
			tagged.append(tile)
	tagged.sort()
	return tagged

## Watches the front `tile` is in front of: what it paints and the sheets it draws, in one record.
func _watch_the_front_of(tile: Vector2i) -> Building:
	var building := _building_of(tile)
	FrontReads.watch(building, _library)
	return building

## **A sheet a crew pastes over a tag lies over the paint that day, and the paint over it from the
## next dawn**: a crew stood at a tagged cell, in her view, pastes the cell, and its front draws the
## tag beneath the sheet; the next morning's walls draw it over.
func _test_a_crew_pastes_over_a_tag_until_the_next_dawn(t: TestRunner) -> void:
	await _open(t, SEEDS[0])
	var tagged := _wear_every_tag()
	t.check(not tagged.is_empty(), "the city wears tags (%d)" % tagged.size())
	if tagged.is_empty():
		_close()
		return
	var tile: Vector2i = tagged[0]
	var building := _watch_the_front_of(tile)
	_walls.dress_for(DAY, DaySpec.for_day(DAY))
	var at := _map.tile_to_world(tile)
	RunCity.events(_city).use_controls(null)
	var crew := RunCity.events(_city).spawn_extra(Shipped.rows().by_id("poster_crew"), at)
	_her.teleport_to(at + Vector2(0.0, 3.0 * Tuning.TILE_SIZE))
	var pasted := await _wait_until(t, func() -> bool: return _run.posters().has_sheet(tile),
			PosterWalls.FIRST_PASTE_AFTER + 1.0)
	RunCity.events(_city).retire(crew)
	await UI.frames(t, 2)
	var col := SheetsInTheRecord.column_of(building, _map, tile)
	var that_day := SheetsInTheRecord.tag_against_sheets(building, col)
	t.check(pasted and that_day == "under",
			"the crew pasted the tagged cell (%s) and the tag lies beneath its sheet (%s)" % [pasted, that_day])
	_run.posters().photograph()
	_walls.dress_for(DAY + 1, DaySpec.for_day(DAY + 1))
	await UI.frames(t, 2)
	var next_day := SheetsInTheRecord.tag_against_sheets(building, col)
	t.check(next_day == "over", "the next dawn the tag lies over the sheet (%s)" % next_day)
	_close()

## **A sprayed sheet tears like any other, and the tag shows beneath the scrap**: torn one by one,
## the sheets on the tagged cells draw the same marbles and the same tears with the tags worn as with
## none, over the pre-bag and a whole bag, so a pursuer comes for one of them; and a torn sprayed
## sheet's front draws the tag beneath it.
func _test_a_torn_sprayed_sheet_draws_its_marble_and_shows_the_tag(t: TestRunner) -> void:
	await _open(t, SEEDS[0])
	var tagged := _wear_every_tag()
	var tears := PosterWalls.TEAR_PRE_BAG.size() + PosterWalls.TEAR_BAG.size()
	t.check(tagged.size() >= tears, "there are tagged cells to tear (%d)" % tagged.size())
	if tagged.size() < tears:
		_close()
		return
	EventBus.poster_pursuit_sent.connect(_count_a_pursuit)
	var building := _watch_the_front_of(tagged[0])
	_run.posters().photograph()
	var sprayed := await _tear_one_sheet_each(t, tagged, tears)
	var sprayed_tears: Array[int] = []
	for i in tears:
		sprayed_tears.append(int(_run.posters().sheet_at(tagged[i])["tear"]))
	await UI.frames(t, 2)
	var shown := SheetsInTheRecord.tag_against_sheets(building,
			SheetsInTheRecord.column_of(building, _map, tagged[0]))
	t.check(shown == "under", "a torn sprayed sheet's front draws the tag beneath it (%s)" % shown)
	_run.posters().give_back()
	_walls.wear(Graffiti.none())
	var bare := await _tear_one_sheet_each(t, tagged, tears)
	var bare_tears: Array[int] = []
	for i in tears:
		bare_tears.append(int(_run.posters().sheet_at(tagged[i])["tear"]))
	t.check(sprayed.count(true) == 1 and sprayed == bare and sprayed_tears == bare_tears,
			"the sprayed sheets draw the marbles and tears the bare ones do (%s, %s)" % [sprayed, bare])
	EventBus.poster_pursuit_sent.disconnect(_count_a_pursuit)
	_close()

# --------------------------------------------------------- the wall places ---

## Hands `drawn`'s walls the run's tags at `tasks` done, from every cell they say a tag may stand
## on as the city's builder does, and returns the cells the dawn keeps free of a first sheet
## (`Graffiti.keeps_bare()`), sorted.
static func _keep_the_wall_places(drawn: _DrawnWalls, tasks: int) -> Array[Vector2i]:
	var graffiti := drawn.wear_tags(tasks)
	var kept: Array[Vector2i] = []
	for tile in drawn.walls.cells_for_tags():
		if graffiti.keeps_bare(tile):
			kept.append(tile)
	kept.sort()
	return kept

## **The dawn never hangs the first sheet on a wall place, and no other cell's sheet moves**: over
## every dawn from the first poster day to the last, with no crew, a kept cell holds no sheet at
## no task and at eight, and every other cell holds the very sheet it holds with no places kept (the
## kept cell's own rolls are still taken, so no later cell is pasted from a moved stream).
func _test_the_dawn_leaves_the_wall_places_bare_and_moves_no_other_sheet(t: TestRunner) -> void:
	var plain := _DrawnWalls.new(1)
	var at_none := _DrawnWalls.new(1)
	var at_eight := _DrawnWalls.new(1)
	var kept := _keep_the_wall_places(at_none, 0)
	var kept_at_eight := _keep_the_wall_places(at_eight, 8)
	t.check(kept.size() >= 2 and kept == kept_at_eight,
			"the same cells are kept at no task and at eight (%d, %d)" % [kept.size(), kept_at_eight.size()])
	var hung := 0
	var held: Array[String] = []
	var moved: Array[String] = []
	for day in range(PosterWalls.FIRST_DAY, Tuning.RUN_LENGTH_DAYS + 1):
		plain.dawn(day)
		at_none.dawn(day)
		at_eight.dawn(day)
		var wanted: Dictionary = plain.run.posters().cells().duplicate()
		for tile in kept:
			hung += 1 if wanted.has(tile) else 0
			wanted.erase(tile)
		for drawn: _DrawnWalls in [at_none, at_eight]:
			var now: Dictionary = drawn.run.posters().cells()
			if kept.any(func(tile: Vector2i) -> bool: return now.has(tile)):
				held.append("day %d" % day)
			if now != wanted:
				moved.append("day %d" % day)
	t.check(hung > 0, "with no place kept the dawns do hang sheets on those cells (%d)" % hung)
	t.check(held.is_empty(), "no kept cell holds a sheet after a dawn (%s)" % [held])
	t.check(moved.is_empty(), "every other cell holds the sheet it holds with no place kept (%s)" % [moved])
	plain.release()
	at_none.release()
	at_eight.release()

## **A sheet already on a wall place is pasted over by a dawn like any cell's**: the rule keeps the
## first sheet off the cell and nothing more, so a sheet a crew hung there is covered, torn or
## whole, by a later working of its wall.
func _test_a_dawn_pastes_over_a_sheet_on_a_wall_place(t: TestRunner) -> void:
	var drawn := _DrawnWalls.new(1)
	var kept := _keep_the_wall_places(drawn, 0)
	for tile in kept:
		drawn.run.posters().paste(tile, PosterArt.Kind.LEADER, false, 1)
	var first: Dictionary = {}
	for tile in kept:
		first[tile] = drawn.run.posters().sheet_at(tile).duplicate()
	var covered := 0
	for day in range(PosterWalls.FIRST_DAY, Tuning.RUN_LENGTH_DAYS + 1):
		drawn.dawn(day)
	for tile in kept:
		covered += 0 if drawn.run.posters().sheet_at(tile) == first[tile] else 1
	t.check(kept.size() >= 2 and covered > 0,
			"a dawn pasted over a sheet a crew hung on a wall place (%d of %d)" % [covered, kept.size()])
	drawn.release()

## **A poster crew hangs a sheet on a wall place like on any cell**: in the opened city, which holds
## no sheet at all (`_open()` marks every dawn pasted, so no dawn has run), a crew stood at a wall
## place of the city's list pastes it. That the dawn leaves the wall places free is the drawn walls'
## check above and the builder's (`tests/test_simulation_builder.gd`), not this one's.
func _test_a_crew_pastes_a_wall_place_like_any_cell(t: TestRunner) -> void:
	await _open(t, SEEDS[0])
	var resistance := ResistanceRunState.new()
	var graffiti := Graffiti.new(GraffitiPlaces.of(_walls.cells_for_tags(), _map.home_tile(),
			_run.run_rng("graffiti")), resistance)
	var kept: Array[Vector2i] = []
	for tile in _walls.cells_for_tags():
		if graffiti.keeps_bare(tile) and not _run.posters().has_sheet(tile):
			kept.append(tile)
	kept.sort()
	t.check(not kept.is_empty(), "the opened city has wall places among its cells (%d)" % kept.size())
	if kept.is_empty():
		_close()
		return
	var tile: Vector2i = kept[0]
	_walls.dress_for(DAY, DaySpec.for_day(DAY))
	var at := _map.tile_to_world(tile)
	RunCity.events(_city).use_controls(null)
	var crew := RunCity.events(_city).spawn_extra(Shipped.rows().by_id("poster_crew"), at)
	_her.teleport_to(at + Vector2(0.0, 3.0 * Tuning.TILE_SIZE))
	var pasted := await _wait_until(t, func() -> bool: return _run.posters().has_sheet(tile),
			PosterWalls.FIRST_PASTE_AFTER + 1.0)
	RunCity.events(_city).retire(crew)
	t.check(pasted, "the crew hung a sheet on the wall place")
	_close()
