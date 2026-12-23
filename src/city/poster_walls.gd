class_name PosterWalls
extends Node
## The posters on the city's walls: where they can go, what goes up each dawn, what a crew pastes
## while she watches, and the sheet she tears down by pushing against it.
##
## **A poster hangs where `Building.sheet_places()` has a place for one**, one row to a front: side by side on the
## bare brick between windows and doors, on a shop's shutter or its boards, on an open shop's glass, and over the boards of
## a house's window that is boarded up, never on a window with glass or a door of a house and never on her own home block. A front is the south
## face of a lot, the only face the city draws, so every poster faces an east-west street and is
## pasted and torn from the sidewalk tile directly in front of it. That tile is what names a cell
## everywhere: `PosterState` keys by it, a crew is sited on it, she pushes from it.
##
## **What is on the walls is run state, and this only reads and writes it.** the run's `PosterState` (`RunState.posters()`)
## holds it, so it survives a save and a lost day gives it back; this node is stood with every city
## (`SimulationBuilder`), handed the run, and hands each `Building`
## the cells it draws and whether the neighbor was taken (`Building.hand_over_posters()`). It
## draws nothing itself — the sheets are part of the front, drawn in the building's own `_draw()`,
## so a crew and she, whose feet are south of the wall, stand in front of them.
##
## What puts a sheet up:
##
## - **Dawn.** From `FIRST_DAY` (day 4, the first day crews appear) every morning pastes a share
##   of the walls from the day's own `posters` stream, so some are already up that first morning
##   and each day's walls add to the last. What kind goes up, and how much of a wall, follows the
##   progression in the poster paragraph of `docs/CITY.md` (`KIND_FIRST_DAY`, `KIND_WEIGHTS`, `_sheets_for()`).
## - **A crew on her way.** `poster_crew` is sited on her walk, in front of such a place
##   (`WalkSiting`, `fronts()`), and pastes its wall a sheet at a time while it is in
##   her view — see `_work_the_crews()`.
## - **Pasting over.** A new sheet on an old one covers it exactly most of the time and shows it
##   beneath, offset enough to read, the rest (`OVERPASTE_SHARE`).
##
## **Soon after the first posters a place is pasted two sheets high** (`_is_two_high()`): an upper sheet over the lower, the same
## notice, which is no sheet of its own here, only drawn with it.
##
## What takes one down is her, and nothing else: **pushing against the wall** — see
## `_push_to_tear()`. A torn sheet stays torn until a crew or a dawn pastes that wall again.
##
## **The resistance's tags are worn on the same cells** (`wear()`, `Graffiti`): this hands each
## front the tags that stand on its cells with its sheets, and says whether each lies over its
## sheet or beneath it, by one rule of paint and paper. The paint lies over bare wall and over a
## sheet that is whole and hung at dawn, and beneath a sheet that is torn or a crew pasted today:
## sprayed in the night, it is over what the night found on the wall, and a sheet pasted since or
## torn since shows the wall behind. A tag pastes nothing and tears nothing, and the policeman a
## tear may bring minds the tearing, not the paint.

## The first day any poster is on a wall — the first day `poster_crew` is in the catalogue.
const FIRST_DAY := 4

## The day each kind joins the walls. A kind that has arrived stays in the mix.
const KIND_FIRST_DAY := {
	PosterArt.Kind.LEADER: 4,
	PosterArt.Kind.RULES: 4,
	PosterArt.Kind.CURFEW: 6,
	PosterArt.Kind.UNIFORM: 8,
	PosterArt.Kind.WANTED: 12,
}
## How often each kind is chosen, per act (index `act - 1`), among the kinds that have arrived.
## Act III is the dark uniform sheets' act; act IV puts the portrait everywhere beside the wanted
## notice. Taste, open to overturn.
const KIND_WEIGHTS := [
	{},
	{PosterArt.Kind.LEADER: 1.0, PosterArt.Kind.RULES: 1.0, PosterArt.Kind.CURFEW: 1.0},
	{PosterArt.Kind.UNIFORM: 3.0, PosterArt.Kind.LEADER: 1.0, PosterArt.Kind.RULES: 1.0,
		PosterArt.Kind.CURFEW: 1.0},
	{PosterArt.Kind.LEADER: 3.0, PosterArt.Kind.WANTED: 2.0, PosterArt.Kind.UNIFORM: 1.0,
		PosterArt.Kind.RULES: 0.5, PosterArt.Kind.CURFEW: 0.5},
]
## Share of the walls each dawn works, per act, on the streets the day's routes run along and off
## them. Denser towards the end, and weighted to "the streets she uses most" — which are the day's
## own routes, the one reading of that a morning can make. A front faces an east-west street and
## the main road runs north-south, so act IV's "most walls on a main street" is read as the routes
## too. Raised after a playtest ("on the first day with posters it's very hard to find one --
## increase the probability throughout"): measured along the routes she walks (`tests/probes/
## merry_elk_poster_density.gd`), a sheet is in view along about two fifths of the way, pooled over
## the routes, on the first poster day (one route can pass as few as one sheet); the probe prints
## that figure for every city it reads, and no test holds it. Taste, open to overturn.
const DAWN_SHARE_ON_ROUTES := [0.0, 0.65, 0.90, 0.95]
const DAWN_SHARE_OFF_ROUTES := [0.0, 0.40, 0.65, 0.70]
## Extra share of the walls the first morning of each act beyond the first works, on top of the
## above: day 4 is the city's first posters ("some are already up that first morning"), day 8 the
## uniform sheets going up edge to edge, day 12 the wanted notice. On the routes and off them alike.
const ACT_MORNING_SHARE := 0.25
## Share of new sheets pasted over an older one that leave it showing, offset, rather than
## covering it exactly. The exception: "if it's visibly over pasted for all of them then it will
## look weird" (PLAYTEST-123, statement 33). Taste, open to overturn.
const OVERPASTE_SHARE := 0.25

## The day the first fronts are pasted two sheets high, and the day all of them are: each front begins on a day of its
## own between the two, told by the run's seed (`_is_two_high()`), so the walls fill up over the first days of the posters
## rather than in one night. The player: "the poster density should be higher ... even the end doesn't have many
## posters" (busy-quail), where the gaps between the windows hold one sheet beside another nowhere. Taste, open to overturn.
const FIRST_TWO_HIGH := 4
const ALL_TWO_HIGH := 7

## A crew pastes one sheet this often while it is in her view, and its first one this soon after
## she first sees it — so the sheets go up while she watches, which is what "the crew is seen
## pasting" asks for.
const PASTE_EVERY := 2.0
const FIRST_PASTE_AFTER := 0.8

## How long her heading has to press into a postered wall before the sheet tears — long enough that
## brushing past does not tear, short enough that a push made by accident does, which is how the
## gimmick is found (it is taught nowhere). Only the first sheet of a push waits this long; see
## `_push_to_tear()`. Taste, open to overturn.
const PRESS_TO_TEAR := 0.4
## How far into the wall her heading has to point to be a push: the sine of the angle it makes with
## the wall's line. A half is thirty degrees, so a diagonal into the wall (forty-five) pushes, and
## walking along the sidewalk with a drift toward the wall does not.
const PRESS_INTO := 0.5
## How near the wall her feet have to be for a heading into it to be a push rather than a walk
## toward it. Facing the wall, the pram's own body stops her `PLAYER_BODY_RADIUS +
## Stroller.PRAM_BODY_RADIUS` (22px) from the face; a few pixels past that, so a push is a push
## whatever her facing has turned to by the time she arrives.
const PRESS_REACH := Tuning.PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS + 4.0

## The marble bag a tear draws from, which says whether it brings a pursuer (PLAYTEST-125): a
## pre-bag of one "no pursuit" marble, so the run's first tear is always safe, then bags of one
## "pursuit" and nine "no pursuit", each refilled when empty — one tear in ten over every bag.
## `true` is a pursuit marble. See `MarbleBag`.
const TEAR_PRE_BAG: Array[bool] = [false]
const TEAR_BAG: Array[bool] = [true, false, false, false, false, false, false, false, false, false]

## How many tiles round a wall's own tile hold no alley ground for a tag to stand there
## (`cells_for_tags()`): the 7 by 7 round it. An alley's ground, a courtyard's passage included, is
## where the chalk mark tells a task, and the chalk stays the one sign of the resistance at an
## alley's mouth, so a tag never reads as a second way to find one.
const GRAFFITI_ALLEY_CLEARANCE := 3

## The events, whose poster crews paste and whose pursuer a tear sends, handed over once they stand
## (`watch_events()`), after `setup()`.
var _events: EventManager
var _map: CityMap
## Where the walls write their own account for the run log — a crew pasting, a sheet torn and the
## marble it draws; the run's, handed in before `setup()` (`equip()`).
var trace := RunTrace.new()
## One entry per front with a place for a sheet: `{"building": Building, "cols": Array[int],
## "tiles": Array[Vector2i], "signs": Array[bool], "glass": Array[bool],
## "for_two": Array[bool]}`, the cells in column order, west to east,
## with whether a sign may go on each, whether it is an open shop's glass and whether a second sheet fits over the first.
var _walls: Array[Dictionary] = []
## Front tile -> `Vector2i(wall index, cell index)`.
var _by_tile: Dictionary = {}
## The city's buildings, asked each dawn where a sheet may hang on them.
var _buildings: Array[Building] = []
var _day := 0
## Whether a day is being played, rather than the escape or nothing at all. Crews and tears only
## run inside one.
var _day_running := false
## Crew front tile -> its job: `{"queue": Array[Vector2i], "kind", "next_in", "pasted", "total",
## "rng"}`. A day's, keyed by where the crew stands, so a crew streamed out and back in carries on.
var _jobs: Dictionary = {}
## Her, whose push tears a sheet: handed in once the world is live and she walks it
## (`use_player()`); none before, and no crew pastes and nothing tears without her.
var _player: Stroller = null
## Today's streets (`DayStreets`), whose route tree a dawn's pasting reads (`dress_for()`).
var _streets: DayStreets
## The signals the walls report on (`EventBus`'s script), so the bus they are handed has a class.
const _BUS := preload("res://src/autoload/event_bus.gd")
## The bus a torn sheet is said on, handed in by `use_bus()`; none, and the walls tell nobody.
var _bus: _BUS
## Seconds her heading has pressed into a postered sheet without a break. See `_push_to_tear()`.
var _pressed_for := 0.0
## Whether the push held now has already torn a sheet, so every intact sheet she slides in front of
## tears at once. See `_push_to_tear()`.
var _sliding := false
## The run the walls belong to, handed in by `setup()`: its seed and day streams decide every paste
## and tear, and whether the neighbor was taken decides which wanted notice a front draws.
var _run: RunState = null
## What is on the walls: the run's `PosterState`, taken off the run by `setup()`.
var posters: PosterState = null

## Hands the walls the run log they write to, before `setup()`.
func equip(sink: RunTrace) -> void:
	trace = sink

## The bag the run's tears draw from, rebuilt from `PosterState.tears_made()` whenever it disagrees with
## the run — a save loaded, a lost day given back, a new run. See `_the_bag()`.
var _bag: MarbleBag = null
var _bag_seed := 0

## The resistance's tags the walls wear, handed in by `wear()`; none until then. Kept here because
## the city's signal that counts it holds only a callable, which keeps no `RefCounted` alive.
var _graffiti := Graffiti.none()
## The cells a crew pasted since the day was dressed, front tile -> true: a tag lies beneath a
## sheet pasted today (see the class's rule of paint and paper). Emptied each dawn.
var _pasted_today: Dictionary = {}

## Hands the walls the resistance's tags they wear (`Graffiti`), counted at each dawn before the
## walls are dressed (`SimulationBuilder`). **What it hands decides the pasting as well as the
## tags**: the dawn leaves the wall places free of a first sheet (`Graffiti.keeps_bare()`), so it
## comes before the first `dress_for()`.
func wear(graffiti: Graffiti) -> void:
	_graffiti = graffiti

## The events the crews are read from and a tear's pursuer is sent through.
func watch_events(events: EventManager) -> void:
	_events = events

## Hands the walls the bus a torn sheet is said on.
func use_bus(bus: _BUS) -> void:
	_bus = bus

## Hands the walls her, from the moment the world is live and she walks it
## (`WorldSimulation.meet_her()`).
func use_player(player: Stroller) -> void:
	_player = player

## **Today's walls, as the city's dressing says the day** (`CityDressing.day_dressed`): pasted
## against today's route tree where the walk pastes (`_start_day()`), and only shown where it does
## not (`show_only()`, the escape's city).
func dress_for(day: int, spec: DaySpec) -> void:
	_pasted_today.clear()
	_day = day
	_read_the_places()
	if spec.pastes_the_posters():
		_start_day(day, _streets.route_tree())
	else:
		show_only()
	var standing := _graffiti.standing()
	# How many, because nothing else records it: the count is the dawn's, and a tag is drawn, never
	# met, so no other line names one.
	if standing > 0:
		trace.note("scar", "%d tags of the resistance stand" % standing)

## Hands over the city's buildings and reads where a sheet may hang on each. Called once by whoever stands the
## city's simulation (`SimulationBuilder`), the buildings being fixed for the run; `streets` are today's,
## whose route tree a dawn's pasting reads (`dress_for()`).
func setup(buildings: Array[Building], map: CityMap, run: RunState,
		streets: DayStreets) -> void:
	_streets = streets
	_run = run
	posters = run.posters()
	_map = map
	_buildings = buildings
	_read_the_places()

## Reads every place a sheet may hang today, each dawn before anything is pasted: a shop that shut or was boarded
## up overnight has its places before its door and no longer on its glass (`Building.sheet_places()`). A sheet
## whose place is gone went with it: it is drawn nowhere and cannot be torn.
func _read_the_places() -> void:
	_walls.clear()
	_by_tile.clear()
	for building in _buildings:
		var cols: Array[int] = []
		var tiles: Array[Vector2i] = []
		var signs: Array[bool] = []
		var glass: Array[bool] = []
		var for_two: Array[bool] = []
		for place in building.sheet_places():
			var col := place.column()
			var front := _map.world_to_tile(Vector2(building.front_x(place.at().x), building.global_position.y + Building.TILE * 0.5))
			# Over a street a park took in, a tile is wider than a column, and two places can lie before one tile.
			if not _is_a_front(_map, front) or tiles.has(front):
				continue
			cols.append(col)
			tiles.append(front)
			signs.append(place.takes_a_sign())
			glass.append(place.ground() == CityKit.Ground.GLASS)
			for_two.append(place.holds_two())
		if cols.is_empty():
			continue
		for i in tiles.size():
			_by_tile[tiles[i]] = Vector2i(_walls.size(), i)
		_walls.append({"building": building, "cols": cols, "tiles": tiles, "signs": signs, "glass": glass,
				"for_two": for_two})

## Whether `tile` is the sidewalk directly in front of a building's front: the frontage lane of an
## east-west street's north sidewalk, with the building's lot just north of it. A lot's south edge
## can face an alley, a park or a courtyard instead, and nobody pastes or tears from there.
static func _is_a_front(map: CityMap, tile: Vector2i) -> bool:
	return map.pavement_inward(tile) == Vector2i.UP \
			and map.tile_at(tile + Vector2i.UP) == GameEnums.TileType.BUILDING

## Every front tile a crew may stand on to paste, as a set — what `SitedGround`
## narrows `poster_crew`'s ground to.
func fronts() -> Dictionary:
	var found := {}
	for tile: Vector2i in _by_tile:
		found[tile] = true
	return found

## **The cells a tag of the resistance may stand on**, each named by its front tile, read once when
## the city is stood (`SimulationBuilder`, for `GraffitiPlaces`): the places of a sheet that have room for a sign
## (`Building.SheetPlace.takes_a_sign()`), on bare brick and on a shop, with no alley ground within
## `GRAFFITI_ALLEY_CLEARANCE` tiles of the wall's own tile.
func cells_for_tags() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for wall in _walls:
		var signs: Array[bool] = wall["signs"]
		var tiles: Array[Vector2i] = wall["tiles"]
		for i in tiles.size():
			if signs[i] and _clear_of_alleys(tiles[i] + Vector2i.UP):
				found.append(tiles[i])
	return found

## Whether no tile within `GRAFFITI_ALLEY_CLEARANCE` of `wall_tile`, across or down, is alley ground.
func _clear_of_alleys(wall_tile: Vector2i) -> bool:
	var reach := GRAFFITI_ALLEY_CLEARANCE
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			if _map.tile_at(wall_tile + Vector2i(dx, dy)) == GameEnums.TileType.ALLEY:
				return false
	return true

## Today's walls. Pastes every dawn from `FIRST_DAY` up to `day` not yet pasted — one on an
## ordinary morning, all of them on a run started later under `--day`. `tree` is the day's route
## tree, what "the streets she uses most" is read against. Called on the city's word that the day
## is dressed (`dress_for()`), after the day's closures, which is after
## `RunState.calendar().begin_day()` photographed the walls, so a retry pastes the same dawn again.
func _start_day(day: int, tree: RouteTree) -> void:
	_day_running = true
	_jobs.clear()
	_pressed_for = 0.0
	_sliding = false
	var state := posters
	var corridor := Corridor.of(tree) if tree else null
	for dawn in range(maxi(state.pasted_through() + 1, FIRST_DAY), day + 1):
		_paste_the_dawn(dawn, corridor)
	state.mark_pasted_through(day)
	refresh()

## The escape, or anything else that shows the city without playing a day in it: the walls as the
## run left them, with no crew working and nothing to tear.
func show_only() -> void:
	_day_running = false
	_jobs.clear()
	refresh()

## Hands every front the cells it draws, and whether the neighbor was taken, which its wanted notices
## are drawn by, and the tags that stand on its cells, over or beneath the paper. Asked here, at each
## dawn, each crew's sheet and each tear, because a front holds no run; the answer moves only with
## the calendar, so what a front was last handed is today's.
func refresh() -> void:
	for i in _walls.size():
		_refresh_wall(i)

func _refresh_wall(index: int) -> void:
	var wall := _walls[index]
	var state := posters
	var taken := _run.neighbor_was_taken()
	var cells := {}
	var over := {}
	var under := {}
	var two_high := {}
	for i in (wall["tiles"] as Array).size():
		var tile: Vector2i = wall["tiles"][i]
		var col: int = wall["cols"][i]
		var hangs := state.has_sheet(tile)
		if hangs:
			cells[col] = state.sheet_at(tile)
			if _is_two_high(wall, i):
				two_high[col] = true
		var tag := _graffiti.tag_at(tile)
		if tag == null:
			continue
		if hangs and (state.is_torn(tile) or _pasted_today.has(tile)):
			under[col] = tag
		else:
			over[col] = tag
	var building := wall["building"] as Building
	building.hand_over_posters(cells, taken, two_high)
	building.hand_over_graffiti(over, under)

## Whether the `i`th place of `wall` is pasted two sheets high today: on brick, a shutter and a shop's boards, from the front's
## own day on, and never where the run's list has a sign, which stands where it was sprayed. The upper sheet belongs to
## the place and to its one sheet in `PosterState`: it goes up with it and shows the same notice, and since it hangs out
## of her reach, a tear takes the lower one alone.
func _is_two_high(wall: Dictionary, i: int) -> bool:
	var tiles: Array[Vector2i] = wall["tiles"]
	if not wall["for_two"][i] or _graffiti.has_a_place_at(tiles[i]):
		return false
	var spread := ALL_TWO_HIGH - FIRST_TWO_HIGH + 1
	return _day >= FIRST_TWO_HIGH + posmod(hash([_run.header().run_seed(), tiles[0], "stacked"]), spread)

# ------------------------------------------------------------------- dawn ---

## One morning's pasting, from that day's own `posters` stream, so no other roll moves. Every wall
## is asked in the same order every run, which is what makes the dawn reproducible from the seed.
func _paste_the_dawn(day: int, corridor: Corridor) -> void:
	var rng := _run.calendar().day_rng(day, "posters")
	var act := Tuning.act_for_day(day)
	var first_morning := day == FIRST_DAY or Tuning.ACT_START_DAYS.has(day)
	for i in _walls.size():
		var wall := _walls[i]
		var building := wall["building"] as Building
		var on_routes := corridor != null and corridor.carries_a_route(wall["tiles"][0])
		var share: float = DAWN_SHARE_ON_ROUTES[act - 1] if on_routes \
				else DAWN_SHARE_OFF_ROUTES[act - 1]
		if first_morning:
			share += ACT_MORNING_SHARE
		# Rolled for every wall, burnt or not. A burnt wall that the roll picks skips the draws its
		# working consumes (count, start, each sheet's offset and side), so every wall asked after
		# it draws from a moved stream: a burnt block changes how the later walls are pasted. A
		# retry and a save paste the same dawn because the burnt set is the same.
		var roll := rng.randf()
		var kind := _kind_for(day, rng)
		if building.is_burnt():
			continue
		# A tag on glass is painted on the sheet before it, so the first dawn hangs one there whatever the roll: like
		# the walls it keeps bare, this reads the run's list and never how many tags stand.
		for i_cell in (wall["tiles"] as Array).size():
			var tile: Vector2i = wall["tiles"][i_cell]
			if wall["glass"][i_cell] and _graffiti.has_a_place_at(tile) and not posters.has_sheet(tile):
				_paste_one(tile, kind, rng)
		if roll >= share:
			continue
		var tiles: Array = wall["tiles"]
		var count := _sheets_for(kind, act, tiles.size(), rng)
		var start := rng.randi_range(0, tiles.size() - count)
		for c in range(start, start + count):
			_paste_one(tiles[c], kind, rng, wall["glass"][c] or not _graffiti.keeps_bare(tiles[c]))
		# A wall worked again is worked whole: its torn sheets go under the new paste as well.
		for tile: Vector2i in tiles:
			if posters.is_torn(tile):
				_paste_one(tile, kind, rng)

## One kind for a wall being worked on `day`, weighted by its act among the kinds that have
## arrived. Always consumes one value.
static func _kind_for(day: int, rng: RandomNumberGenerator) -> int:
	var weights: Dictionary = KIND_WEIGHTS[Tuning.act_for_day(day) - 1]
	var total := 0.0
	for kind: int in weights:
		if day >= int(KIND_FIRST_DAY[kind]):
			total += float(weights[kind])
	var pick := rng.randf() * total
	var chosen := PosterArt.Kind.LEADER
	for kind: int in weights:
		if day < int(KIND_FIRST_DAY[kind]):
			continue
		chosen = kind
		pick -= float(weights[kind])
		if pick < 0.0:
			break
	return chosen

## How many of a wall's `cells` one working covers: two to four in acts II and III, the whole wall
## for the uniform sheet ("whole walls, edge to edge"), at least half of it in act IV ("dense"). Always consumes one value.
static func _sheets_for(kind: int, act: int, cells: int, rng: RandomNumberGenerator) -> int:
	var roll := rng.randi_range(0, 1 << 16)
	if kind == PosterArt.Kind.UNIFORM:
		return cells
	var low := 2
	var high := 4
	if act >= 4:
		low = ceili(cells * 0.5)
		high = cells
	low = clampi(low, 1, cells)
	high = clampi(high, low, cells)
	return low + roll % (high - low + 1)

## Pastes `kind` on one cell, over whatever is there: exactly, most of the time, and offset so the
## older sheet shows the rest — never a sheet over the same kind offset, which would read as one
## poster drawn twice. Always consumes two values.
##
## `may_hang_the_first` is false for the dawn's pasting of a wall place of the resistance's tags
## (`Graffiti.keeps_bare()`): the two values are still taken, so no later roll moves, and the cell
## is left alone where no sheet hangs on it. A sheet already there is pasted over as on any cell,
## and a crew's call is never refused.
func _paste_one(tile: Vector2i, kind: int, rng: RandomNumberGenerator,
		may_hang_the_first := true) -> void:
	var offset_roll := rng.randf()
	var side := 1 if rng.randf() < 0.5 else -1
	if not may_hang_the_first and not posters.has_sheet(tile):
		return
	var state := posters
	var old := state.sheet_at(tile)
	var offset := offset_roll < OVERPASTE_SHARE and not old.is_empty() \
			and int(old["kind"]) != kind
	state.paste(tile, kind, offset, side)

# ----------------------------------------------------------------- the day ---

func _physics_process(delta: float) -> void:
	if not _day_running or _walls.is_empty():
		return
	if not _player:
		return
	_work_the_crews(delta)
	_push_to_tear(delta, _player.global_position, _player.steering_direction())

## Every poster crew in the world pastes the wall it stands at, one sheet every `PASTE_EVERY`
## seconds while she can see it (`EventManager.sees()`, the one answer to what she can see: the
## camera's view less, in the joystick scheme, the corners its controls cover), starting with the
## cell in front of it and working outward,
## then any torn sheet on the same wall. One kind per crew, from its own stream: the day and where
## it stands. A crew that has finished stands and works on, and its wall keeps what it pasted.
func _work_the_crews(delta: float) -> void:
	for instance in _events.instances():
		if not is_instance_valid(instance) or instance.row_id() != "poster_crew":
			continue
		var tile := _map.world_to_tile(instance.global_position)
		if not _by_tile.has(tile):
			continue
		if not _events.sees(instance.global_position):
			continue
		if not _jobs.has(tile):
			_jobs[tile] = _job_for(tile)
		var job: Dictionary = _jobs[tile]
		var queue: Array = job["queue"]
		if queue.is_empty():
			continue
		job["next_in"] = float(job["next_in"]) - delta
		if float(job["next_in"]) > 0.0:
			continue
		job["next_in"] = PASTE_EVERY
		var cell: Vector2i = queue.pop_front()
		_paste_one(cell, int(job["kind"]), job["rng"])
		# Before the wall is handed over: a sheet pasted while she watches covers the paint.
		_pasted_today[cell] = true
		job["pasted"] = int(job["pasted"]) + 1
		_refresh_wall(_by_tile[tile].x)
		# Where and what, because nothing else records it: the crew was sited on her walk, and
		# whether it finished depends on how long she stayed in sight of it.
		var what: String = String(PosterArt.Kind.keys()[int(job["kind"])]).to_lower()
		if int(job["pasted"]) == 1:
			trace.note("scar", "a poster crew at %s starts pasting %s sheets on the wall, %d to go"
					% [RunTrace.tile(tile), what, int(job["total"])])
		elif queue.is_empty():
			trace.note("scar", "the poster crew at %s has pasted its wall: %d %s sheets"
					% [RunTrace.tile(tile), int(job["pasted"]), what])

## A crew's work: which kind it carries and which cells, in the order it pastes them.
func _job_for(tile: Vector2i) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d:%d:%d:poster-crew" % [_run.header().run_seed(), _day, tile.x, tile.y])
	var at: Vector2i = _by_tile[tile]
	var tiles: Array = _walls[at.x]["tiles"]
	var kind := _kind_for(_day, rng)
	var count := _sheets_for(kind, Tuning.act_for_day(_day), tiles.size(), rng)
	var queue: Array[Vector2i] = []
	for step in tiles.size() * 2:
		var index := at.y + ((step + 1) >> 1) * (1 if step % 2 == 1 else -1)
		if index < 0 or index >= tiles.size() or queue.has(tiles[index]):
			continue
		if queue.size() < count:
			queue.append(tiles[index])
	for other: Vector2i in tiles:
		if posters.is_torn(other) and not queue.has(other):
			queue.append(other)
	return {"queue": queue, "kind": kind, "next_in": FIRST_PASTE_AFTER, "pasted": 0,
			"total": queue.size(), "rng": rng}

# --------------------------------------------------------------- the tears ---

## She tears a poster down by pushing against its wall: no button, and more than walking past.
## Her heading has to point into the wall (`PRESS_INTO`, a diagonal included) while her feet are at
## its face (`PRESS_REACH`), on the sidewalk tile in front of an intact sheet, for `PRESS_TO_TEAR`
## seconds; the sheet she is in front of then tears. `steering` is the input she is being steered
## by rather than her velocity, because a wall stops the second and not the first.
##
## A diagonal slides her along the wall. The first sheet of a push takes `PRESS_TO_TEAR` seconds,
## the count running only while she is in front of an intact sheet; once it has torn, every next
## intact sheet she comes in front of tears at once while the push is held, so a push held along a
## papered wall strips every sheet she slides past. Letting go, turning out of the wall or stepping
## back from its face (or off its sidewalk) ends the push, and the next one takes the time again.
## A door, portico or fire escape in the wall does not: she is still on the building's front, so a
## push held across the gap goes on and the next sheet tears at once.
##
## A tear costs nothing and counts for nothing; what it can do is bring a pursuer — see `_tear()`.
func _push_to_tear(delta: float, at: Vector2, steering: Vector2) -> void:
	var tile := _map.world_to_tile(at)
	if not _by_tile.has(tile):
		# A door, a portico or a fire escape's column is part of the building's front but carries
		# no sheet: a push held across it goes on (crossing one takes under 0.4s, and starting the
		# count again there would let the next sheet escape). Only leaving the front ends it.
		if _is_a_front(_map, tile) and _presses_into_the_front(tile, at, steering):
			return
		_pressed_for = 0.0
		_sliding = false
		return
	if not _presses_into_the_wall(tile, at, steering):
		_pressed_for = 0.0
		_sliding = false
		return
	if not posters.has_intact_sheet(tile):
		return
	if _sliding:
		_tear(tile)
		return
	_pressed_for += delta
	if _pressed_for < PRESS_TO_TEAR:
		return
	_pressed_for = 0.0
	_sliding = true
	_tear(tile)

## Whether a heading `steering` from `at`, on the front tile `tile`, pushes into its wall. Every
## front is a south face, so into the wall is north.
func _presses_into_the_wall(tile: Vector2i, at: Vector2, steering: Vector2) -> bool:
	if steering.normalized().y > -PRESS_INTO:
		return false
	var wall := _walls[_by_tile[tile].x]
	var face := (wall["building"] as Building).global_position.y
	return at.y - face <= PRESS_REACH

## Whether a heading `steering` from `at` pushes into the front on `tile`, a front tile with no
## sheet (a door, a portico, a fire escape's column): the same test as `_presses_into_the_wall()`,
## against the face of the tile's own row.
func _presses_into_the_front(tile: Vector2i, at: Vector2, steering: Vector2) -> bool:
	if steering.normalized().y > -PRESS_INTO:
		return false
	var face := _map.tile_rect_to_world(Rect2i(tile, Vector2i.ONE)).position.y
	return at.y - face <= PRESS_REACH

## Tears the sheet on `tile`, one of the three tears, and draws a marble for whether a pursuer on
## foot comes after her (`EventManager.send_a_pursuer()`, at once). Which tear is a hash of the run, the cell and the count rather than a roll, so nothing
## draws from any stream; the marble comes from the bag's own.
func _tear(tile: Vector2i) -> void:
	var state := posters
	var kind := int(state.sheet_at(tile)["kind"])
	var which := posmod(hash("%d:%d:%d:%d:tear" % [_run.header().run_seed(), tile.x, tile.y,
			state.tears_made()]), PosterArt.TEARS)
	var bag := _the_bag()
	if not state.tear(tile, which):
		return
	var pursuit: bool = bag.draw()
	state.count_a_tear()
	_refresh_wall(_by_tile[tile].x)
	# `VisitCounter`'s own "poster-torn" — see docs/TELEMETRY.md, "The page counts visits".
	if _bus:
		_bus.poster_torn.emit()
	var what: String = String(PosterArt.Kind.keys()[kind]).to_lower()
	# Where and which, because nothing else records it: a tear depends on where she pushed.
	trace.note("scar", "she tears down the %s sheet at %s, tear %d of the run"
			% [what, RunTrace.tile(tile), state.tears_made()])
	trace.note("roll", "poster tear %d draws a %s marble, %d left in the bag"
			% [state.tears_made(), "pursuit" if pursuit else "no-pursuit", bag.left()])
	if pursuit and _events:
		_events.send_a_pursuer()

## The run's marble bag, brought to where the run is: `PosterState.tears_made()` marbles already drawn,
## from the bag's own stream off the run's seed, so a save, a lost day's give-back and a retry all
## draw the same marbles the run would have drawn.
func _the_bag() -> MarbleBag:
	var tears := posters.tears_made()
	var seed_value := hash("%d:poster-tears" % _run.header().run_seed())
	if _bag == null or _bag_seed != seed_value or _bag.draws_made() != tears:
		_bag = MarbleBag.new(TEAR_PRE_BAG, TEAR_BAG, seed_value)
		_bag_seed = seed_value
		_bag.skip(tears)
	return _bag
