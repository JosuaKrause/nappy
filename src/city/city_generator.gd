class_name CityGenerator
extends RefCounted
## Builds a CityMap deterministically from a run seed. See docs/CITY.md.
##
## Pure data, no nodes, so a test can hammer it across hundreds of seeds headlessly.
##
## The street lattice is cut in exactly two places and both are deliberate: a calm zone absorbs the
## streets between its own blocks, and a hard blocker takes one. Everything else — alleys, plazas,
## the home — is carved *inside* a block, so the grid a player learns is the grid.
##
## **A full lattice guarantees two distinct routes to every park by construction**, because it
## cannot be disconnected by removing any single corridor — and the two cuts above are what take
## that guarantee away, so it is checked by search instead. What is checked is deliberately weaker:
## **every calm area stays reachable**, with the second route an offer rather than a promise. See
## `ClosurePlanner.MIN_CALM_AREAS_REACHABLE`.

## How many seeds to try before accepting a map that fails the soft guarantees.
const MAX_ATTEMPTS := 64

## How many of the non-calm blocks get each built purpose. Whatever is left over is
## residential, which is what most of a city is.
const _BUILT_TARGETS := {
	GameEnums.BlockPurpose.CIVIC: 2,
	GameEnums.BlockPurpose.COMMERCIAL: 8,
	GameEnums.BlockPurpose.INDUSTRIAL: 6,
}

## The calm kinds a whole block can be. A courtyard is not here: it is a residential block
## with a court cut into it, which is what makes it *hidden* calm — you have to know it is
## there, and that is exactly the knowledge a fixed city is supposed to reward.
const _OPEN_CALM: Array[GameEnums.BlockPurpose] = [
	GameEnums.BlockPurpose.PARK,
	GameEnums.BlockPurpose.FOREST,
	GameEnums.BlockPurpose.QUIET_SQUARE,
]

## Every purpose that makes a block a **calm area**, which is what the spread guarantee is stated
## over and what `map.calm_blocks_now()` contains.
##
## **It is not `_OPEN_CALM`, and reading one for the other is a bug this project has shipped.**
## `_OPEN_CALM` is the list of purposes laid as *open ground*, which is a fact about what a
## generator paints; the spread rule is about what the player can see from a pavement, and a
## courtyard is calm she can settle in like any other. A spread rule stated over `_OPEN_CALM`
## checks three of the four kinds of calm and lets a quarter of cities come out with a pair of
## courtyards touching.
const _CALM_PURPOSES: Array[GameEnums.BlockPurpose] = [
	GameEnums.BlockPurpose.PARK,
	GameEnums.BlockPurpose.FOREST,
	GameEnums.BlockPurpose.QUIET_SQUARE,
	GameEnums.BlockPurpose.COURTYARD,
]

## Per-purpose chance a block is split by a through-alley.
const ALLEY_CHANCE := {
	GameEnums.BlockPurpose.RESIDENTIAL: 0.25,
	# Commercial blocks already have a plaza carved out; a second hole through the same
	# lot leaves slivers of building and an alley that opens onto a square.
	GameEnums.BlockPurpose.COMMERCIAL: 0.0,
	GameEnums.BlockPurpose.INDUSTRIAL: 0.5,
	GameEnums.BlockPurpose.CIVIC: 0.0,
	# A courtyard block has a court cut out of it already, and an alley through that court
	# would open the one piece of calm that is supposed to be hidden.
	GameEnums.BlockPurpose.COURTYARD: 0.0,
	GameEnums.BlockPurpose.PARK: 0.0,
	GameEnums.BlockPurpose.FOREST: 0.0,
	GameEnums.BlockPurpose.QUIET_SQUARE: 0.0,
	# A big building is chosen after the blocks are carved and replaces whatever was cut into
	# it, so this is never actually read. It is here because the table is a statement about
	# every purpose, and a purpose missing from it would be a crash rather than a default the
	# day somebody assigns one earlier.
	GameEnums.BlockPurpose.BIG_BUILDING: 0.0,
}

## How many tiles a side the footing of a quiet square's statue or fountain covers: two by two, as
## near the lot's middle as whole tiles let it stand (`_raise_the_monument()`). On a side of even length
## (a lot of one block, 10 tiles, or of two blocks and a street running across, 26) the footing's shared
## corner is the lot's centre; on a side of odd length (two blocks and a street running up,
## 27) no whole-tile footing of two has an exact middle, so it stands half a tile
## to the low side of it. `Prop.MONUMENT_FOOTING_RADIUS` is the circle on it that stops her body, drawn
## as the base's own ground circle, and it covers the middle of each of the four tiles, so the tiles
## the map records as solid and the body she meets agree.
const MONUMENT_FOOTING_TILES := 2

## A commercial block goes dark before anything else happens to it.
const BOARDING_CHANCE := 0.5

const BOARDING_FIRST_DAY := 8

## Chance a built block's arc ends in ashes. Event-caused, so it only happens if something
## actually burns there — most of these never fire, which is the point.
const BURN_CHANCE := 0.45

const BURN_FIRST_DAY := 3

## Courtyards are cut into residential blocks rather than taking a block of their own.
const COURTYARD_CHANCE := 0.35

const COURTYARD_SIZE_TILES := 4

## **How many archways each courtyard is cut with**, one tile wide each and onto a street of its own: the
## number `generate()` lays a city by unless it is handed another, one or two. With one, a court is a pocket
## with one door; with two it is a way through the block, in by one street and out by the one across it
## (`_archway_sides()`). It is handed down to the carve of each block (`_build_block()`) and kept nowhere:
## what a court has is asked of its layout (`BlockLayout.passage_rects()`).
const COURTYARD_ARCHWAYS := 1

## **The one number of the rows a building needs**: the fewest rows deep a building piece is, every one
## a row of wall and the rest roof. At 2 a piece is one row of wall and one row of roof, and at 4 it is
## one floor (two rows of wall) and two rows of roof. `generate()` takes the number it lays a city by,
## this one unless it is handed another; an even number of two or more.
##
## Every cut is written over it. An alley across a block is cut on a multiple of half of it, at least
## that many rows from the lot's north and south edges (`_alley_rect()`); a court inside one block
## keeps its size and leaves the same rows of building north and south of it, what the block leaves
## and never more than this (`_court_rect()`); the pieces a cut leaves are joined until each is as
## deep as its own lot's least (`_least_rows_in()`, asked by `_without_shallow_pieces()` and by
## `validation_problems()`); a piece beside her doorstep that cannot hold that many rows is a front
## yard (`_carve_home()`); and the wall across a dead end is that many rows deep on a street running
## up the screen (`_wall_off_one_end()`).
const MIN_BUILDING_ROWS := 2

## Chance a calm block that *may* be taken is scheduled to be, and the earliest day it can
## happen. Act III, when the vans start: the parks go at the same time the people do.
const REQUISITION_CHANCE := 0.55

const REQUISITION_FIRST_DAY := 8

## Tiles per side of the plaza carved out of a commercial block.
const SQUARE_SIZE_TILES := 4

## Calm **areas**, not calm blocks: an area may be a single block or a multi-block zone, and what
## these count is places to go rather than lots. The name is what `calm_blocks_now()` returns — one entry
## per area — and renaming it would touch every guarantee stated over it without changing what any
## of them mean.
##
## **The floor is an act's worth plus one.** A day spoils every calm area she has used so far this
## act, so an act of four days burns four, and the plus one is what stops the last day of an act
## being unwinnable rather than merely hard. It is derived from the act lengths below rather than
## authored beside them, because the two would otherwise drift the first time either moved:
## `Tuning.calm_areas_needed()`, which `tests/test_tuning_fairness.gd` holds this floor to.
const MIN_CALM_BLOCKS := 5

## The **apartment complex**: a courtyard lot four blocks across, with the streets between them
## built over and frontages all the way round.
##
## **It is a calm zone's mechanism with the opposite ground.** A zone absorbs the streets between
## four blocks and paints park over them; this absorbs them and builds over them, so what comes out
## is a mass 27 tiles by 26 with a court in the middle and its archways in (`COURTYARD_ARCHWAYS`). That is what makes it calm
## you have to *find* rather than calm you can see from the street — the courtyard's whole idea, at
## the size where the block around it is a landmark.
##
## The court is a block's side and two tiles (`_apartment_court_tiles()`) rather than the four a
## single-block courtyard gets, because a hole four tiles wide in a mass that wide is a light
## well rather than somewhere to stand. On blocks of 10 that is twelve tiles, which leaves fifteen tiles of
## building across the mass and fourteen down it, the court's place among them rolled (`_court_rect()`). A walk
## straight across it is a little over 4s and the meter fills in 7.4s there, so she fills it in under two traverses.
##
## One per city at most. It is a landmark and a secret, and two of them in a city is neither.
##
## **How many tiles a side the court is on `lattice`**: a block's side and two tiles, so that the mass
## round it holds a period less two tiles of building from side to side whatever the block's size.
static func _apartment_court_tiles(lattice: StreetLattice) -> int:
	return lattice.block() + 2

## How deep the wall across a dead end is, in tiles. Two rather than one: a one-tile slab is a
## line rather than a building, and what has to read from the far end of the street is *this does
## not go through* rather than *something is painted here*.
const CUL_DE_SAC_WALL_TILES := 2

## Big buildings: two neighbouring blocks plus the one street between them, built as a single mass
## twenty-seven tiles long, or twenty-six where one stands above the other. Every other street around the pair stays — it takes one road out of the
## lattice, not the ring. One or two per city, because this is a **landmark** — a thing a player
## says "past the big grey one" about — and a city with five of them has landmarks the way a forest
## has notable trees. **The count includes the power station**, which every city has and which is
## one of these: the rest are ordinary landmarks.
const MIN_BIG_BUILDINGS := 1

## The hard floor: this many blocks must still be calm on the last day. A day can only be
## won on calm ground, so an arc set that takes all of it makes an unwinnable run rather
## than a hard one. `CityGenerator._validate()` enforces it.
const MIN_CALM_BLOCKS_AT_END := 2

## How many of a city's calm areas are multi-block. At least one, because a city of nothing but
## single blocks is a city of laps; and the first one placed is always the **square**, so *"every
## city has a big park"* stays true word for word while the rest may be rectangles. The remainder of
## the calm stays single-block, which is what keeps *which* calm area to head for a real question —
## a small quiet square close by against a big park further out is the decision spoiling exists to
## make matter.
const MIN_CALM_ZONES := 1

## How many streets in a city genuinely stop. A handful of a few hundred: enough that a run has a
## shape somebody could describe, few enough that the lattice is still a lattice — the number is
## what separates "this city has dead ends in it" from "this city is a maze", and a maze is the
## thing the reachability gate exists to prevent.
##
## Measured rather than derived, like every other count in this file.
const MIN_CUL_DE_SACS := 4

const MAX_BIG_BUILDINGS := 2

## Walking distance in tiles, not straight-line: the calm has to be earned. **Thirty on a lattice whose
## mean period is `HOME_TO_PARK_REFERENCE_PERIOD_TILES`**, and on any other the same number of
## periods (`_min_home_to_park_tiles()`), since the walk is measured against the streets it crosses.
const MIN_HOME_TO_PARK_TILES := 30

## The mean of the two periods (a block and the street after it, up and across) of the lattice
## `MIN_HOME_TO_PARK_TILES` is set on: blocks of 8 on streets of 6.
const HOME_TO_PARK_REFERENCE_PERIOD_TILES := 14

## The least walk from her doorstep to calm ground on `lattice`, in tiles: `MIN_HOME_TO_PARK_TILES` over
## the reference period, taken over the lattice's mean period and rounded up, so that the walk is the
## same number of periods whatever the block and the streets are (30 on the game's lattice, 36 on
## blocks of 10 on streets of 7 and 6).
static func _min_home_to_park_tiles(lattice: StreetLattice) -> int:
	var periods := lattice.up().period() + lattice.across().period()
	var reference := 2 * HOME_TO_PARK_REFERENCE_PERIOD_TILES
	return (MIN_HOME_TO_PARK_TILES * periods + reference - 1) / reference

## The home is a notch in the south edge of a residential block.
const HOME_SIZE_TILES := Vector2i(2, 2)

## How far the power station's front door stands from the home, as the lattice (Manhattan) distance
## in blocks from the home block to the block the door is on. A reasonable walk rather than the
## far edge of the map: her routes need not pass it before the day she is sent there, and the
## narrative has a region door between the two, which `CityGenerator._place_power_station` checks
## beside this floor. Set by the orchestrator, open to overturn.
const POWER_STATION_MIN_BLOCKS_FROM_HOME := 4

## Generates a city, retrying with adjacent seeds until the guarantees hold. `least_rows` is the one
## number of the rows a building needs (`MIN_BUILDING_ROWS`), handed in so that a city on another
## lattice can be laid by another; `archways` is the number of archways each courtyard is cut with
## (`COURTYARD_ARCHWAYS`), handed in the same way.
static func generate(seed_value: int, lattice: StreetLattice,
		least_rows: int = MIN_BUILDING_ROWS, archways: int = COURTYARD_ARCHWAYS) -> CityMap:
	var last: CityMap = null
	for attempt in MAX_ATTEMPTS:
		var map := _attempt(seed_value + attempt, lattice, {}, least_rows, archways)
		last = map
		if _validate(map) == "":
			return map
	push_warning("CityGenerator: no seed near %d satisfied every guarantee (%s)"
			% [seed_value, _validate(last)])
	return last

static func _attempt(seed_value: int, lattice: StreetLattice,
		choices: Dictionary = {}, least_rows: int = MIN_BUILDING_ROWS,
		archways: int = COURTYARD_ARCHWAYS) -> CityMap:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var map := CityMap.new(lattice)
	map.generated_from(seed_value)
	map.lay_least_building_rows(least_rows)

	_assign_street_kinds(map, choices)
	StreetLayout.lay(map)
	var purposes := _assign_purposes(map, rng, choices)
	var block_rects := _build_blocks(map, purposes, rng, choices, archways)
	# **Again, now the blocks are built**: a quiet square's statue or fountain stands in the post
	# record beside the precincts' posts, and its footing exists only once its block is carved.
	map.index_posts()
	_place_home(map, block_rects)
	_plan_arcs(map, purposes, rng)
	_plan_the_swing_park(map)

	# The map starts on day 1, which is every block at step 0 of its arc.
	var state := CityState.new()
	map.repaint(state)
	# **After the repaint, and that is not an ordering detail.** Hard blockers are placed against
	# where the calm is, which is what `repaint` works out, and they close street ground — which
	# `repaint` never touches, so no later day can undo one. A big building also *replaces* a
	# block's carved rects, which is why the buildings are collected afterwards rather than before.
	_place_hard_blockers(map, purposes, block_rects, rng, choices)
	# **After the hard blockers, and for the same reason they run after the repaint.** A region may
	# never grow across a street a dead end or a big building just built over, and the absent
	# streets (`CityMap.has_street()`) only carry that once the blockers are placed — growing
	# regions any earlier would let a region's own growth cross ground the run is about to take
	# away.
	_assign_regions(map)
	for block: Vector2i in block_rects:
		var rects: Array[Rect2i] = block_rects[block]
		map.add_building_lots(_without_shallow_pieces(rects, _least_rows_in(map, block)))
	# **Last**: what stands on a street reads which streets there are, what each is and what the
	# blocks beside it were built as, and the hard blockers above decide the first.
	map.lay_fixtures()
	return map

## Partitions the lattice's junctions into `Tuning.REGION_COUNT` regions — see `RegionPlanner`'s
## own class doc for what a region is and how the growth works. Seeded from the map's own seed with
## an RNG of its own, the same trick `_assign_street_kinds` uses: the partition is a property of the
## city, and taking it out of the shared stream means adding regions moves nothing else a seed
## already decided.
static func _assign_regions(map: CityMap) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("regions:%d" % map.city_seed())
	RegionPlanner.assign(map, rng)

# ------------------------------------------------------------------ streets ---

## Decides where the main road and the precincts are, before a tile is laid.
##
## Seeded from the map seed with an RNG of its own rather than drawn from the generator's, the
## same trick `CrowdLanes._busyness` uses: the hierarchy is a property of the city, and taking it
## out of the shared stream means adding it moves nothing else that a seed already decided.
##
## There is **only** one main road and it is the north-south one.
##
## **Where it runs is rolled.** Fixing it to the centre of the map puts the one landmark the city
## has in the same place relative to the home in every run anybody plays — a fixed city is worth
## learning, a city that is the same city every time is not, and the spine is the largest single
## thing a player navigates by.
##
## Kept **three corridors clear of either boundary**, which is the one constraint here that is not
## taste. The spine divides the city in two and both halves have to be worth being in, so a main
## road near the edge is a wall with a corner behind it rather than a division. It also cannot be a
## boundary corridor at all: those have buildings on one side only, and the tunnel and the bridge
## are holes punched through the ring of frontages.
##
## **Two corridors of clearance is too near**, measured rather than judged: at corridor 9 of eleven
## the city east of the spine is two block-columns, and `tests/crowd_rig.gd` sees it before a
## player could — 256 overlapping crossing-axis pairs in a junction box over a minute against a
## tolerance of 180, where a central spine gives well under it. A sliver has the spine's whole
## traffic funnelling through junctions that have nowhere to spread to.
##
## `map.main_road_corridor()` is the answer everywhere. `CrowdLanes.arterial_index` is only the *default* the
## map is built from, and **asking it which corridor is the main road is a fact about a city
## answered from a constant** — it answers for both axes, which is how a phantom east-west arterial
## gets into a busyness curve.
static func _assign_street_kinds(map: CityMap, choices: Dictionary = {}) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("street:%d" % map.city_seed())
	var corridors := CrowdLanes.corridor_count(Tuning.CITY_BLOCKS.x)
	map.lay_main_road(rng.randi_range(3, corridors - 4))
	if choices.has("main_road"):
		map.lay_main_road(int(choices.main_road))
	# **The tutorial's ground is laid here, after the main road and before anything else is placed**,
	# so every lasting placement after it can refuse the ground (inbox #1838 in merry-wombat). A
	# recipe city, which is made from exact pins, lays none and is what it always was.
	if choices.is_empty():
		map.lay_tutorial(TutorialGround.for_city(map.main_road_corridor(), map.city_seed(),
				home_block(), map.lattice()))
	_place_precincts(map, rng)
	if choices.has("precincts"):
		map.clear_precincts()
		for span: Array in choices.precincts:
			map.add_precinct(Vector4i(int(span[0]), int(span[1]), int(span[2]), int(span[3])))
	map.index_posts()

## The two precincts, three blocks each: one at the shore, like a seaside promenade, and one inland.
## Three blocks and no more, because a precinct has to be a **place** rather than a kind of street.
##
## One is always the **shore**: the southern boundary street, which is the one corridor in the
## city with buildings on a single side, so a promenade there has a front and a back the way a
## sea front does. The other is inland and may be on either axis.
##
## They are stretches rather than corridors because that is what makes a precinct a *place*. A
## whole corridor of it is a kind of street, and a kind of street you meet every third block is
## simply what a street is — which is the version this replaced.
##
## **Neither lies across the main road** (`lies_across_the_main_road()`): paved over one of its
## junctions, the main road is a dead end for cars there, and they turn on the spot into a full lane
## and stand on one another. One that ends at the main road is fine, since the junction keeps the
## main road's carriageway.
static func _place_precincts(map: CityMap, rng: RandomNumberGenerator) -> void:
	map.clear_precincts()
	var length := Tuning.PRECINCT_BLOCKS

	var shore := CrowdLanes.corridor_count(Tuning.CITY_BLOCKS.y) - 1
	var along := rng.randi_range(0, Tuning.CITY_BLOCKS.x - length)
	# A shore span rolled across the main road moves along the shore until it ends at it, to the
	# nearer side, rather than being rolled again: it takes no number from `rng`, so the inland
	# roll of every city is what the seed says.
	var spine := map.main_road_corridor()
	if lies_across_the_main_road(Vector4i(0, shore, along, along + length - 1), spine):
		along = spine - length if along - (spine - length) < spine - along else spine
	map.add_precinct(Vector4i(0, shore, along, along + length - 1))

	# Inland: never the spine, never beside it — a car diverted off the main road needs the
	# street next to it to be a street — and never the boundary, which is either the shore itself
	# or the far side of the city from it.
	for _attempt in 24:
		var vertical := rng.randf() < 0.5
		var blocks: int = Tuning.CITY_BLOCKS.x if vertical else Tuning.CITY_BLOCKS.y
		var across: int = Tuning.CITY_BLOCKS.y if vertical else Tuning.CITY_BLOCKS.x
		var corridor := rng.randi_range(1, CrowdLanes.corridor_count(blocks) - 2)
		if vertical and absi(corridor - map.main_road_corridor()) <= 1:
			continue
		var start := rng.randi_range(0, across - length)
		var span := Vector4i(1 if vertical else 0, corridor, start, start + length - 1)
		if lies_across_the_main_road(span, spine) or _paves_the_tutorial(map, span):
			continue
		map.add_precinct(span)
		return
	push_error("no inland precinct span found in 24 attempts for seed %d; city has one precinct" \
			% map.city_seed())

# ----------------------------------------------------------------- purposes ---

## Decides what each block starts as. **Four-block calm zones first**, because they are the
## only thing here that needs a shape rather than a slot and every later choice can work round
## one; then single calm blocks, never side by side with anything calm, so the calm is spread
## across the map; then the built kinds; then courtyards, cut into residential blocks that are
## not already next to open calm.
##
## The dictionary that comes back is keyed by **lot anchors**, not by blocks: the three blocks a
## zone absorbed are removed at the end and reach their anchor through `map.anchor_of()` instead. They carry the
## zone's purpose while this function runs, though, because that is what makes the "never side
## by side" rule see a zone as calm ground without a special case for it.
static func _assign_purposes(map: CityMap, rng: RandomNumberGenerator, choices: Dictionary = {}) -> Dictionary:
	var blocks: Array[Vector2i] = []
	for y in Tuning.CITY_BLOCKS.y:
		for x in Tuning.CITY_BLOCKS.x:
			blocks.append(Vector2i(x, y))

	var shuffled := blocks.duplicate()
	_shuffle(shuffled, rng)

	var purposes := {}
	var zones := {}
	# **The middle block is claimed for the home before anything else is decided.** Claiming it
	# rather than preferring it is what makes the home central *mandatorily*: a claimed block cannot
	# be swallowed by a calm zone (`_zone_fits` requires a wholly unclaimed footprint), cannot be
	# rolled as calm below, and is not in `remaining`, so no courtyard is cut into it either.
	purposes[home_block()] = GameEnums.BlockPurpose.RESIDENTIAL
	# **The tutorial's blocks are claimed the same way, right after the home's**: both walks' parks,
	# and the blocks round the walks as plain residential (`TutorialGround`). A claimed block cannot be
	# swallowed by a calm zone or the apartment complex, cannot be rolled calm, is handed no built
	# kind and gets no courtyard, so no open ground, square or archway opens onto a walk. Both parks
	# count toward the city's calm areas, so a city rolls that many calm blocks fewer elsewhere.
	var ground := map.tutorial_ground()
	var tutorial_parks := 0
	if ground:
		for block in ground.plain_blocks():
			purposes[block] = GameEnums.BlockPurpose.RESIDENTIAL
		for park in ground.park_blocks():
			purposes[park] = GameEnums.BlockPurpose.PARK
			tutorial_parks += 1
	var pinned_calm := 0
	var pinned_courts := 0
	var pinned_complexes := 0
	var pinned_zones := 0
	var pinned_square := false
	for pin: Dictionary in choices.get("lots", []):
		var footprint := Rect2i(int(pin.blocks[0]), int(pin.blocks[1]), int(pin.blocks[2]), int(pin.blocks[3]))
		var purpose: GameEnums.BlockPurpose = GameEnums.BlockPurpose[str(pin.purpose).to_upper()]
		var multi := footprint.size != Vector2i.ONE
		var eligible := true
		if BlockPlan.is_calm(purpose):
			eligible = _zone_fits(purposes, footprint, map) if multi \
					else _calm_may_sit_here(footprint, map) and not _has_calm_neighbour(purposes, footprint)
		for block in _blocks_in(footprint):
			if purposes.has(block) and not (block == home_block() and purpose == GameEnums.BlockPurpose.RESIDENTIAL):
				eligible = false
		if not eligible:
			map.note_diagnostic("lot.ineligible:%s" % [footprint])
			continue
		for block in _blocks_in(footprint):
			purposes[block] = purpose
		if multi:
			zones[footprint.position] = footprint
		if _OPEN_CALM.has(purpose):
			pinned_calm += 1
			if multi:
				pinned_zones += 1
				pinned_square = pinned_square or footprint.size == Vector2i.ONE * Tuning.CALM_ZONE_BLOCKS
		elif purpose == GameEnums.BlockPurpose.COURTYARD:
			if multi:
				pinned_complexes += 1
			else:
				pinned_courts += 1

	var areas := _place_calm_zones(purposes, zones, shuffled, rng, map, pinned_zones,
			pinned_square) + pinned_calm + tutorial_parks
	_place_apartment_complexes(purposes, zones, shuffled, rng, map, pinned_complexes)

	var calm_target := rng.randi_range(MIN_CALM_BLOCKS, Tuning.MAX_CALM_BLOCKS)
	for block: Vector2i in shuffled:
		if areas >= calm_target:
			break
		if purposes.has(block) or _has_calm_neighbour(purposes, Rect2i(block, Vector2i.ONE)):
			continue
		if not _calm_may_sit_here(Rect2i(block, Vector2i.ONE), map):
			continue
		purposes[block] = _OPEN_CALM[rng.randi_range(0, _OPEN_CALM.size() - 1)]
		areas += 1

	var remaining: Array[Vector2i] = []
	for block: Vector2i in shuffled:
		if not purposes.has(block):
			remaining.append(block)

	var index := 0
	for purpose: GameEnums.BlockPurpose in _BUILT_TARGETS:
		var already := 0
		for current: int in purposes.values():
			if current == purpose:
				already += 1
		for i in maxi(0, int(_BUILT_TARGETS[purpose]) - already):
			if index >= remaining.size():
				break
			purposes[remaining[index]] = purpose
			index += 1
	while index < remaining.size():
		purposes[remaining[index]] = GameEnums.BlockPurpose.RESIDENTIAL
		index += 1

	_cut_courtyards(purposes, remaining, rng, map, pinned_courts)
	_record_zones(map, purposes, zones)
	return purposes

# ------------------------------------------------------- four-block calm zones ---

## Picks the multi-block calm zones and marks every block of each. Returns how many calm areas it
## made, which is what the single-block pass counts on from.
##
## **The first one is the square and the rest are rolled from `Tuning.CALM_ZONE_SHAPES`.** That
## ordering is what lets the shapes exist without weakening anything: every city has a four-block
## zone, because the lap is what a zone exists to remove, and **rolling a shape for the *first* zone
## makes that guarantee a matter of luck**. So the square is placed first and unconditionally, and
## every zone after it may be a 2x1 either way up.
##
## A shape that fits nowhere falls through to the next one rather than costing the city a zone — the
## rectangles are two thirds of the list and the square is the hardest thing to fit, so a run of
## unlucky rolls would otherwise show up as a slower generator.
##
## Two constraints beyond "does it fit", and both are the same rules a single calm block obeys,
## asked of the whole footprint:
##
## - **Somewhere calm ground may go at all** — `_calm_may_sit_here`, which is the home clearance,
##   the boundary ring and the two columns beside the spine. The last of those is also what keeps a
##   zone from swallowing a stretch of the main road, which used to be a guard of its own here.
## - **Never beside other calm.** A four-block park with a quiet square across the road from it is
##   one calm area with an awkward middle, and the point of several is that they are somewhere else.
static func _place_calm_zones(purposes: Dictionary, zones: Dictionary,
		shuffled: Array[Vector2i], rng: RandomNumberGenerator, map: CityMap,
		existing: int = 0, square_exists: bool = false) -> int:
	var wanted := rng.randi_range(MIN_CALM_ZONES, Tuning.MAX_CALM_ZONES)
	var made := 0
	for index in maxi(0, wanted - existing):
		var shapes := _shapes_to_try(index + (1 if square_exists else 0), rng)
		for shape in shapes:
			if _place_one_zone(purposes, zones, shuffled, rng, map, shape):
				made += 1
				break
	return made

## The footprints this zone will try, in order. The first zone of a city tries the square and
## nothing else; every later one tries all of them, starting from a rolled shape.
static func _shapes_to_try(index: int, rng: RandomNumberGenerator) -> Array[Vector2i]:
	var square := Vector2i.ONE * Tuning.CALM_ZONE_BLOCKS
	if index == 0:
		var only: Array[Vector2i] = [square]
		return only
	var shapes := Tuning.CALM_ZONE_SHAPES.duplicate()
	_shuffle(shapes, rng)
	return shapes

## Puts one zone of exactly this shape down, at the first anchor that will take it. False when
## nowhere in the city will.
static func _place_one_zone(purposes: Dictionary, zones: Dictionary, shuffled: Array[Vector2i],
		rng: RandomNumberGenerator, map: CityMap, shape: Vector2i) -> bool:
	for anchor in shuffled:
		var footprint := Rect2i(anchor, shape)
		if not _zone_fits(purposes, footprint, map):
			continue
		var purpose := _OPEN_CALM[rng.randi_range(0, _OPEN_CALM.size() - 1)]
		for block in _blocks_in(footprint):
			purposes[block] = purpose
		zones[anchor] = footprint
		return true
	return false

## The apartment complexes: courtyard lots four blocks across.
##
## **The same pass as a calm zone and the opposite ground.** A zone absorbs the streets between its
## blocks and paints park over them; this absorbs them and *builds over* them, so what comes out is
## a mass 27 tiles by 26 with a court in the middle and its archways in. Nothing here is a
## new mechanism: the footprint test, the absorb, the lot rect and the daily repaint are a calm
## zone's.
##
## Three things about it that are decisions rather than consequences:
##
## - **It is a `COURTYARD` and not a purpose of its own.** What a block purpose says is what the
##   ground *is*, and this is a courtyard: buildings with a court cut into them. What is new is the
##   size of the lot, which is a fact about the footprint, and adding an enum value for it would be
##   the `EventDef.Look` mistake — a category is a thing you can always put one more row into.
## - **It does not count toward the calm target.** Like a single-block courtyard, it is *hidden*
##   calm placed on top of the 5–7 areas the player asked to keep, rather than one of them. Placing
##   it here rather than in `_cut_courtyards` is only because it needs a whole unclaimed footprint,
##   which is a thing to ask for before the single blocks are handed out.
## - **Its absorbed streets are hard blockers.** They are solid ground for the whole run, which is
##   exactly what a street built over (`CityMap.record_built_over()`) means, and saying so is what
##   makes the crowd, the telemetry map and the big-building placement all treat them correctly
##   without any of them learning about apartment complexes. See `_record_zones`.
static func _place_apartment_complexes(purposes: Dictionary, zones: Dictionary,
		shuffled: Array[Vector2i], rng: RandomNumberGenerator, map: CityMap,
		existing: int = 0) -> void:
	var span := Vector2i.ONE * Tuning.CALM_ZONE_BLOCKS
	for _made in maxi(0, Tuning.MAX_APARTMENT_COMPLEXES - existing):
		for anchor in shuffled:
			var footprint := Rect2i(anchor, span)
			if not _zone_fits(purposes, footprint, map):
				continue
			for block in _blocks_in(footprint):
				purposes[block] = GameEnums.BlockPurpose.COURTYARD
			zones[anchor] = footprint
			break

## The middle of the lattice, which is the home's block. Odd on both axes by constraint, so there
## is exactly one — see `Tuning.CITY_BLOCKS`.
static func home_block() -> Vector2i:
	return (Tuning.CITY_BLOCKS - Vector2i.ONE) / 2

## Whether a footprint is close enough to the home that putting calm ground in it would undo the
## thing the walk out is for.
##
## The two rules about the home compete — it is central, and it is `_min_home_to_park_tiles()` of
## walking from calm ground — and with the home pinned to the middle this is the only remaining
## place to settle that.
##
## Stated in blocks because the lattice is what it constrains, and **derived from the tile guarantee
## rather than authored beside it**, or the two drift apart the first time either moves. A block `d`
## away along an axis starts `d` of that axis's periods from the home block's own origin, of which one
## block's side is the home's lot — so the shortest walk to it is about `d` periods less a block, and
## the clearance is the smallest `d` that clears the guarantee.
##
## It is a floor rather than the guarantee itself: walking distance is not straight-line, and the
## home sits in the *south* edge of its block, so real distances come out longer. `_validate()`
## still checks the tile guarantee, which is what catches the case this approximation is wrong
## about.
static func _too_near_the_home(footprint: Rect2i, lattice: StreetLattice) -> bool:
	var home := home_block()
	var tiles := float(_min_home_to_park_tiles(lattice) + lattice.block())
	var clearance := Vector2i(ceili(tiles / float(lattice.up().period())),
			ceili(tiles / float(lattice.across().period())))
	for block in _blocks_in(footprint):
		var away: Vector2i = (block - home).abs()
		if away.x < clearance.x and away.y < clearance.y:
			return true
	return false

## Whether a precinct span paves one of the main road's junctions from side to side: a span
## across the city (axis 0) with blocks on both sides of the main road's corridor `spine`, which
## runs between blocks `spine - 1` and `spine`. A span up the screen is kept off the main road by
## its corridor. Asked of each span the generator rolls and of each one a recipe authors
## (`RecipeCityBuilder`).
static func lies_across_the_main_road(span: Vector4i, spine: int) -> bool:
	return span.x == 0 and span.z < spine and spine <= span.w

## Whether a precinct span's paving, its reach into the crossroads at each end included, touches
## ground the tutorial keeps (`TutorialGround.paving_kept_off()`). Asked of each rolled span before
## it is accepted, so the roll tries again as it does beside the main road. The paving carries a row
## of posts across the carriageway, which would stand in the lessons' way all run.
static func _paves_the_tutorial(map: CityMap, span: Vector4i) -> bool:
	var ground := map.tutorial_ground()
	if not ground:
		return false
	var reach := _precinct_rect(span, map.lattice())
	var box := map.lattice().box_size()
	reach = reach.grow_individual(0, box.y, 0, box.y) if span.x == 1 \
			else reach.grow_individual(box.x, 0, box.x, 0)
	for kept in ground.paving_kept_off():
		if kept.intersects(reach):
			return true
	return false

## The tile rect a precinct span owns: the full cross-section (sidewalk, road, sidewalk) across
## the blocks it covers, not the widened tail `CityMap.street_kind` reaches into a crossroads to
## kill that street's zebra. The same bounds `tests/test_generator.gd`'s own precinct check uses.
static func _precinct_rect(span: Vector4i, lattice: StreetLattice) -> Rect2i:
	var vertical := span.x == 1
	var street := lattice.streets(vertical)
	var crossing := lattice.cross_streets(vertical)
	var lo := crossing.end_of(span.z)
	var hi := crossing.start_of(span.w + 1)
	var band := street.start_of(span.y)
	return Rect2i(Vector2i(band, lo), Vector2i(street.width(), hi - lo)) if vertical \
			else Rect2i(Vector2i(lo, band), Vector2i(hi - lo, street.width()))

## Whether any tile of `footprint` lies on a precinct's own paving. A precinct is paved frontage to
## frontage, so nothing that takes ground for itself — a big building's mass, a calm zone's or an
## apartment complex's absorbed streets — may cover any of it. Checked at candidate time, before a
## footprint is accepted, never as a repair afterwards (`CLAUDE.md`, "Closures and events are
## checked before they are accepted, never repaired afterwards"): a hard blocker or an absorbed
## street that already covered precinct ground would have nothing left to check it against.
static func _touches_a_precinct(map: CityMap, footprint: Rect2i) -> bool:
	for span in map.precinct_stretches():
		if _precinct_rect(span, map.lattice()).intersects(footprint):
			return true
	return false

## Where calm ground may go, as one question asked of a **footprint**, so a single block, a
## multi-block zone and a courtyard obey one rule rather than three that drift apart.
##
## Three clauses:
##
## - **Never near the home**, which is the walk out being worth walking. See `_too_near_the_home`.
## - **Never in the outer ring of blocks.** A calm area against the boundary has the ring of
##   frontages behind it and half its approaches are a wall, so it is a destination you can only
##   arrive at from one side — and the density argument is almost all this clause: the ring is 40 of
##   the lattice's 121 blocks.
## - **Never in either block column beside the main road.** This one is not about density — it adds
##   only eight blocks on top of the ring, because the spine runs down the middle where the home
##   clearance has already taken a 5x5 out. It is about what crossing the spine is *for*:
##   `decay_multiplier` is 0.35 there, so a park you can hear the main road from is not calm ground,
##   and if calm never sits beside it then **crossing it always leads somewhere worth crossing
##   for**, which is what makes it a soft block rather than a wall. It is also **the expendable
##   clause**, by the player's decision: if the eligible field ever gets too tight, this comes out
##   before `MIN_CALM_BLOCKS` or the non-adjacency rule are touched.
##
## The spine clause is stated over **`map.main_road_corridor()`**, which is the only thing that knows where the
## spine is. `CrowdLanes.arterial_index` is a *default* a map is built from, and reaching for it to
## answer a question about a city answers for both axes — which is how a phantom east-west arterial
## gets into a busyness curve, and how a zone that would absorb the middle east-west corridor gets
## refused for no reason.
static func _calm_may_sit_here(footprint: Rect2i, map: CityMap) -> bool:
	if _too_near_the_home(footprint, map.lattice()):
		return false
	var outer := Rect2i(Vector2i.ONE, Tuning.CITY_BLOCKS - Vector2i.ONE * 2)
	if not outer.encloses(footprint):
		return false
	# A corridor runs between the block column of the same index and the one before it, so the two
	# columns beside corridor `main_road` are `main_road - 1` and `main_road`. Refusing both is also
	# what keeps a zone from *absorbing* a stretch of the spine, which is the guard this replaced.
	var main_road := map.main_road_corridor()
	return footprint.position.x > main_road or footprint.end.x <= main_road - 1

## Whether a calm zone's footprint is inside the map, somewhere calm ground may go, wholly
## unclaimed, clear of other calm, and clear of every precinct's own paving.
##
## **Precinct clearance applies to every zone, open or solid.** An open zone would only ever
## repaint a precinct's corridor as park, never as a wall — but a precinct is a place with its own
## paving, not ground a calm area may annex, and an apartment complex on the same footprint absorbs
## its streets *solid*: that is the shape that built over a precinct's own corridor on seed 24757,
## found by `tests/test_generator.gd` and left as a gap in `docs/TODO.md` until this refused it at
## the source rather than repairing it after.
static func _zone_fits(purposes: Dictionary, footprint: Rect2i, map: CityMap) -> bool:
	if footprint.end.x > Tuning.CITY_BLOCKS.x or footprint.end.y > Tuning.CITY_BLOCKS.y:
		return false
	if not _calm_may_sit_here(footprint, map):
		return false
	if _touches_a_precinct(map, map.lattice().blocks_rect(footprint)):
		return false
	for block in _blocks_in(footprint):
		if purposes.has(block):
			return false
	return not _has_calm_neighbour(purposes, footprint)

static func _blocks_in(footprint: Rect2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y in range(footprint.position.y, footprint.end.y):
		for x in range(footprint.position.x, footprint.end.x):
			found.append(Vector2i(x, y))
	return found

## Writes the zones onto the map and takes the absorbed blocks out of `purposes`, so that from
## here on a lot is one entry however many blocks of ground it owns.
##
## **Whether the streets it took are ground or wall is read off the purpose**, which is the one
## place that decides it: open calm walks over them and an apartment complex is built on them. Two
## multi-block lots, one absorb, and no caller anywhere else has to know which kind it is looking
## at — a solid one says so through `record_built_over()` and every rule about hard blockers picks
## it up for free.
static func _record_zones(map: CityMap, purposes: Dictionary, zones: Dictionary) -> void:
	for anchor: Vector2i in zones:
		var footprint: Rect2i = zones[anchor]
		map.record_zone(anchor, footprint)
		for block in _blocks_in(footprint):
			map.record_zone_member(block, anchor)
			if block != anchor:
				purposes.erase(block)
		_absorb_streets(map, footprint,
				purposes[anchor] == GameEnums.BlockPurpose.COURTYARD)

## Turns some residential blocks into courtyard blocks. Never one that touches open calm:
## a hidden court is worth finding, and a court across the street from a park is not.
##
## **And it obeys `_calm_may_sit_here` like every other calm area**, boundary ring included: a
## courtyard is hidden calm, but it is still one of the outlines on the map and still somewhere she
## can settle, so a court in the outer ring is a calm area at the edge of the map. The home
## clearance comes with it for a plainer reason: a courtyard is calm ground, so
## `_validate()`'s `_min_home_to_park_tiles()` check can fail a whole city for one cut beside the front
## door — refusing the block is cheaper than rolling the map again.
static func _cut_courtyards(purposes: Dictionary, remaining: Array[Vector2i],
		rng: RandomNumberGenerator, map: CityMap, existing: int = 0) -> void:
	var cut := existing
	for block in remaining:
		if cut >= Tuning.MAX_COURTYARD_BLOCKS:
			return
		if purposes[block] != GameEnums.BlockPurpose.RESIDENTIAL:
			continue
		if not _calm_may_sit_here(Rect2i(block, Vector2i.ONE), map):
			continue
		if _has_calm_neighbour(purposes, Rect2i(block, Vector2i.ONE)):
			continue
		if rng.randf() >= COURTYARD_CHANCE:
			continue
		purposes[block] = GameEnums.BlockPurpose.COURTYARD
		cut += 1

## Whether any calm area sits anywhere around this footprint. Stated over a rect of blocks rather
## than one block so that a single block and a four-block zone are the same question asked twice,
## rather than one rule and one special case.
##
## **The whole ring, corners included.** Walking the four edges and skipping the four corners lets
## two calm areas meet at a junction — not across a street from each other but across a
## *crossroads*, which from the pavement is the same sight and is exactly what the rule exists to
## stop.
##
## Grown by one and tested by containment, rather than by four loops with the corners bolted on:
## the shape being asked about is a ring, and a ring is what `grow(1)` makes.
##
## **And every calm purpose, which is the half that is easy to leave out.** Asked over `_OPEN_CALM`
## a courtyard is invisible to it, and two courtyards can meet at a corner — the same sight from the
## pavement. The only caller that distinguishes them is `_cut_courtyards`: zones and open calm are
## placed before a courtyard exists, so for them the two lists are the same list.
static func _has_calm_neighbour(purposes: Dictionary, footprint: Rect2i) -> bool:
	var ring := footprint.grow(1)
	for y in range(ring.position.y, ring.end.y):
		for x in range(ring.position.x, ring.end.x):
			var block := Vector2i(x, y)
			if footprint.has_point(block):
				continue
			if _CALM_PURPOSES.has(purposes.get(block, -1)):
				return true
	return false

## Takes the streets inside a zone out of the lattice: the two horizontal segments between its
## rows and the two vertical ones between its columns.
##
## That is the whole of it, and the graph half of `StreetNetwork` needs no other change —
## `map.blocked_segments()` adds the absent streets to the closed set of every route search, the
## four junctions around the removed cross become T-junctions for free, and the one in the middle
## of the zone is left with nothing reaching it at all.
##
## Then the **stub**, which every hard blocker shares and states once: see
## `_seal_stub_crossings`.
##
## `solid` is the apartment complex: the same streets leave the lattice, and the ground where they
## were is building rather than park. Saying so through `record_built_over()` is what tells every
## rule about hard blockers — the crowd's walls, the telemetry legend, where a big building may go —
## that this is not a park to walk across, without any of them learning what an apartment complex
## is.
static func _absorb_streets(map: CityMap, footprint: Rect2i, solid := false) -> void:
	for y in range(footprint.position.y + 1, footprint.end.y):
		for x in range(footprint.position.x, footprint.end.x):
			_absorb_one(map, Vector3i(x, y, 0), solid)
	for x in range(footprint.position.x + 1, footprint.end.x):
		for y in range(footprint.position.y, footprint.end.y):
			_absorb_one(map, Vector3i(x, y, 1), solid)

	_seal_stub_crossings(map, map.lattice().blocks_rect(footprint))

static func _absorb_one(map: CityMap, key: Vector3i, solid: bool) -> void:
	map.mark_street_absent(key)
	if solid:
		map.record_built_over(key, map.street_network().by_key(key).tile_rect())

## Seals the **stub** an arm leaves behind wherever it stops being a street: a zone's absorbed
## corridor, a dead end's plug and a big building's mass all call this over `gone` — the ground
## that just stopped being a street — rather than each restating it for its own case.
##
## The surviving junction next to `gone` is a T now, and the quarter of it on `gone`'s side is a
## two-tile spur of carriageway and zebra that leads out of the junction and stops at a wall or in
## the grass. Nothing drives there — a car diverting turns on the junction's own road band, a whole
## tile before it — and nothing has to be crossed there either, so it becomes pavement and the road
## visibly ends at the junction rather than poking into ground that is no longer a street.
##
## Growing by a sidewalk's width is exactly that spur and nothing else: the band it adds is one pavement
## deep, which alongside a block is pavement already and inside a junction is precisely the quarter
## beyond the crossroads. It only ever turns a **crossing** to pavement — never a road tile, because
## the stub is always the surviving corridor's own sidewalk band crossed by the vanished corridor's
## road, and a sidewalk band is never typed `ROAD`.
static func _seal_stub_crossings(map: CityMap, gone: Rect2i) -> void:
	for tile in map.rect_tiles(gone.grow(map.lattice().sidewalk())):
		if gone.has_point(tile):
			continue
		if map.tile_at(tile) == GameEnums.TileType.CROSSING:
			map.set_tile(tile, GameEnums.TileType.SIDEWALK)

# --------------------------------------------------------------------- arcs ---

## Plans every block's arc, up front, for the whole run.
##
## The one hard rule: at least `MIN_CALM_BLOCKS_AT_END` blocks must still be calm on the
## last day. A day can only be won on calm ground, so an arc set that requisitions
## everything is not a hard run, it is an unwinnable one — and because arcs are planned here
## rather than rolled day by day, that is a property this function can simply guarantee
## instead of a property the scheduler has to keep rescuing.
static func _plan_arcs(map: CityMap, purposes: Dictionary,
		rng: RandomNumberGenerator) -> void:
	var calm: Array[Vector2i] = []
	for block: Vector2i in purposes:
		if BlockPlan.is_calm(purposes[block]):
			calm.append(block)
	calm.sort()
	_shuffle(calm, rng)
	var may_be_taken := maxi(0, calm.size() - MIN_CALM_BLOCKS_AT_END)

	var taken := 0
	for block: Vector2i in purposes:
		var purpose: GameEnums.BlockPurpose = purposes[block]
		var plan := BlockPlan.of(purpose)
		if BlockPlan.is_calm(purpose):
			var index := calm.find(block)
			if index >= 0 and index < may_be_taken and rng.randf() < REQUISITION_CHANCE:
				plan.then(GameEnums.BlockPurpose.REQUISITIONED,
						rng.randi_range(REQUISITION_FIRST_DAY, Tuning.RUN_LENGTH_DAYS - 1),
						GameEnums.BlockCause.SCHEDULED)
				taken += 1
		else:
			_plan_built_arc(plan, purpose, rng)
		map.plan_block(block, plan)

## **The park day 12's task sends her to**, chosen once for the run: *"we can just force open the
## park she needs to go to that day … *then* the park starts to close"* (PLAYTEST-119). Its plan
## carries its day (`BlockPlan.force_open_on()`), so on that day it is a park whatever its arc has reached
## (`CityState.purpose_of()`), and its arc ends requisitioned, so that once she has reached the
## swing it stays taken for the rest of the run (`CityState.take()`).
##
## **A park whose arc already requisitions it is preferred**, so the taking is a step the generator
## had planned anyway and the calm left at the end of the run is what `_plan_arcs()` decided. Only
## a city whose arcs take no park gives one a step of its own, `REQUISITIONED` from the task's day
## on `BlockCause.TAKEN`, which waits for her to reach the swing and happens on no other cause;
## `_validate()` then counts that park out of the calm that lasts, as it counts every requisition.
##
## **Drawn from the seed without touching the generator's stream**, so every draw after this one
## lands where it always did: the candidates in the lattice's own order, one picked by the seed's
## hash. A city with no park at all has no swing to send her to and `_validate()` refuses it.
static func _plan_the_swing_park(map: CityMap) -> void:
	var day := ResistanceSteps.swing_day()
	if day <= 0:
		return
	var parks: Array[Vector2i] = []
	var taken: Array[Vector2i] = []
	for y in Tuning.CITY_BLOCKS.y:
		for x in Tuning.CITY_BLOCKS.x:
			var block := Vector2i(x, y)
			var plan: BlockPlan = map.plans_by_block().get(block)
			if not plan or plan.starting_purpose() != GameEnums.BlockPurpose.PARK:
				continue
			var layout: BlockLayout = map.layout_of(block)
			if not layout or not layout.has_playground():
				continue
			parks.append(block)
			for step in plan.steps_in_order():
				if step.purpose == GameEnums.BlockPurpose.REQUISITIONED:
					taken.append(block)
					break
	var pool := taken if not taken.is_empty() else parks
	if pool.is_empty():
		return
	var chosen: Vector2i = pool[posmod(hash("swing park:%d" % map.city_seed()), pool.size())]
	var plan: BlockPlan = map.plan_of(chosen)
	plan.force_open_on(day)
	if taken.is_empty():
		plan.then(GameEnums.BlockPurpose.REQUISITIONED, day, GameEnums.BlockCause.TAKEN)

## The park `_plan_the_swing_park()` chose, or `(-1, -1)` on a city with none.
static func swing_park(map: CityMap) -> Vector2i:
	for block: Vector2i in map.blocks_with_plans():
		if map.plan_of(block).is_swing_park():
			return block
	return Vector2i(-1, -1)

## A built block goes dark before it burns, and only a commercial one goes dark at all.
## The fire step is event-caused: it waits for something to actually burn there, so a block
## whose arc ends in ashes may finish the run untouched.
static func _plan_built_arc(plan: BlockPlan, purpose: GameEnums.BlockPurpose,
		rng: RandomNumberGenerator) -> void:
	if purpose == GameEnums.BlockPurpose.COMMERCIAL and rng.randf() < BOARDING_CHANCE:
		plan.then(GameEnums.BlockPurpose.BOARDED_UP,
				rng.randi_range(BOARDING_FIRST_DAY, Tuning.RUN_LENGTH_DAYS - 1),
				GameEnums.BlockCause.SCHEDULED)
	if rng.randf() < BURN_CHANCE:
		plan.then(GameEnums.BlockPurpose.BURNT_OUT, BURN_FIRST_DAY,
				GameEnums.BlockCause.FIRE)

static func _shuffle(array: Array, rng: RandomNumberGenerator) -> void:
	for i in range(array.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: Variant = array[i]
		array[i] = array[j]
		array[j] = swap

# ------------------------------------------------------------------- blocks ---

## Carves every block and returns the building rects it left behind, keyed by block, so the
## home can be carved out of its block afterwards without re-deriving anything.
##
## The carves are recorded in a `BlockLayout` as well as painted, because the painting is
## redone every day from the block's current purpose and must not re-roll anything. The
## tiles this lays down are day 1's; `CityMap.repaint()` owns every day after that.
static func _build_blocks(map: CityMap, purposes: Dictionary,
		rng: RandomNumberGenerator, choices: Dictionary = {},
		archways: int = COURTYARD_ARCHWAYS) -> Dictionary:
	var block_rects := {}
	# Iterate in a fixed order; `purposes` is keyed by an unordered shuffle. Blocks a calm zone
	# absorbed are not in it at all — their ground belongs to the anchor and is built with it.
	for y in Tuning.CITY_BLOCKS.y:
		for x in Tuning.CITY_BLOCKS.x:
			var block := Vector2i(x, y)
			if purposes.has(block):
				var layout_rng := rng
				for pin: Dictionary in choices.get("layouts", []):
					if block == Vector2i(int(pin.block[0]), int(pin.block[1])):
						layout_rng = RandomNumberGenerator.new()
						layout_rng.seed = int(pin.seed)
				block_rects[block] = _build_block(map, block, purposes[block], layout_rng, archways)
	return block_rects

## **A statue or a fountain at the quiet square's centre** *(minty-hedgehog 11: "the parks with
## concrete flooring need some variety. maybe statues or fountains in the center")*, its footing the
## middle `MONUMENT_FOOTING_TILES` square of `lot`, solid ground she walks round ("fountain and statue
## should block at their footing"). Which of the two is rolled from the city's seed on a stream of its
## own, the same trick `_assign_street_kinds` uses, so a square keeps its monument every run of the
## seed and adding it moves nothing else a seed already decided.
##
## **Checked before it is accepted**, never repaired afterwards (`_the_square_stays_crossable()`): a
## footing that would leave the square uncrossable is not raised at all. No route the day needs runs
## across a square's middle: the routes travel the lattice, and a zone's absorbed streets are absent
## from it (`CityMap.blocked_segments()`), so the check that the square stays one piece of ground,
## reached from every side, is the whole of what the footing can take from a day.
##
## *Proposed, not asked for:* one per square, at its centre, and which of the two by the seed
## (the speckled-lemur entry's proposal), open to the player's overturn.
static func _raise_the_monument(map: CityMap, block: Vector2i, lot: Rect2i,
		layout: BlockLayout) -> void:
	# The whole-tile division rounds toward the lot's low edge: half a tile off the middle on an odd side.
	var side := Vector2i.ONE * MONUMENT_FOOTING_TILES
	var footing := Rect2i(lot.position + (lot.size - side) / 2, side)
	if not _the_square_stays_crossable(map, lot, footing):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("monument:%d:%d:%d" % [map.city_seed(), block.x, block.y])
	layout.carve_monument(footing, BlockLayout.Monument.FOUNTAIN if rng.randf() < 0.5
			else BlockLayout.Monument.STATUE)

## Whether `footing` leaves the square `lot` crossable: it stands clear of the lot's edge ring, where
## the square meets the streets round it and every way in arrives, and the rest of the lot's walkable
## ground is one piece, so every way in still reaches every other and the whole square. A flood over
## the lot's own tiles in a flat array (the **city** skill's `references/sweeps.md`), each marked
## `_OPEN`, `_SHUT` or `_REACHED`.
static func _the_square_stays_crossable(map: CityMap, lot: Rect2i, footing: Rect2i) -> bool:
	if not lot.grow(-1).encloses(footing):
		return false
	var width := lot.size.x
	var cells := PackedByteArray()
	cells.resize(width * lot.size.y)
	var open := 0
	var start := -1
	for y in lot.size.y:
		for x in width:
			var tile := lot.position + Vector2i(x, y)
			if footing.has_point(tile) or not map.is_walkable(tile):
				cells[y * width + x] = _SHUT
				continue
			cells[y * width + x] = _OPEN
			open += 1
			if start < 0:
				start = y * width + x
	if start < 0:
		return false
	var queue := PackedInt32Array([start])
	cells[start] = _REACHED
	var head := 0
	while head < queue.size():
		var index := queue[head]
		head += 1
		var x := index % width
		for next: int in [index - 1 if x > 0 else -1, index + 1 if x < width - 1 else -1,
				index - width, index + width]:
			if next >= 0 and next < cells.size() and cells[next] == _OPEN:
				cells[next] = _REACHED
				queue.append(next)
	return queue.size() == open

## The marks `_the_square_stays_crossable()` floods with.
const _OPEN := 0
const _SHUT := 1
const _REACHED := 2

static func _build_block(map: CityMap, block: Vector2i, purpose: GameEnums.BlockPurpose,
		rng: RandomNumberGenerator, archways: int = COURTYARD_ARCHWAYS) -> Array[Rect2i]:
	# The whole lot, which for a four-block calm zone is 27 tiles by 26 and takes in the
	# corridors between its own blocks. Everything below is written against the lot rather than
	# the block, so a zone is a big park and not a special case.
	var lot := map.lot_rect(block)
	var layout := BlockLayout.new()
	map.carve_block(block, layout)

	if _OPEN_CALM.has(purpose):
		layout.carve_open_ground(lot)
		map.fill_rect(lot, CityMap.open_tile_for(purpose))
		# Only a park has a playground: a forest with a swing frame in it is a park, and a
		# quiet square with one is not quiet.
		if purpose == GameEnums.BlockPurpose.PARK:
			layout.carve_playground(_inset_rect(lot, 3, rng))
			map.fill_rect(layout.playground_rect(), GameEnums.TileType.PLAYGROUND)
		if purpose == GameEnums.BlockPurpose.QUIET_SQUARE:
			_raise_the_monument(map, block, lot, layout)
		return []

	map.fill_rect(lot, GameEnums.TileType.BUILDING)
	var rects: Array[Rect2i] = [lot]

	if purpose == GameEnums.BlockPurpose.COURTYARD:
		# The court is sized from the **lot**, not from a constant: a four-block apartment complex
		# is a mass 27 tiles by 26, and a hole four tiles wide in it is a light well
		# rather than somewhere to stand. See `_apartment_court_tiles()`.
		var one_block := lot.size.x <= map.lattice().block()
		var court := COURTYARD_SIZE_TILES if one_block else _apartment_court_tiles(map.lattice())
		layout.carve_open_ground(_court_rect(lot, court, one_block, map.least_building_rows(), rng))
		# The first archway's side is the roll every court has always had, so a city of one archway is
		# the city it was; the others are worked out from it and draw nothing.
		var first_side := rng.randi_range(0, 3)
		for side in _archway_sides(first_side, archways):
			layout.carve_passage(_archway_rect(lot, layout.open_ground(), side))
		map.fill_rect(layout.open_ground(), GameEnums.TileType.COURTYARD)
		map.add_courtyard(layout.open_ground())
		rects = _subtract_all(rects, layout.open_ground())
		for archway in layout.passage_rects():
			map.fill_rect(archway, GameEnums.TileType.ALLEY)
			rects = _subtract_all(rects, archway)

	if purpose == GameEnums.BlockPurpose.COMMERCIAL:
		layout.carve_square(_corner_rect(lot, SQUARE_SIZE_TILES, rng))
		map.fill_rect(layout.square_rect(), GameEnums.TileType.SQUARE)
		map.add_square(layout.square_rect())
		rects = _subtract_all(rects, layout.square_rect())

	# The home block is exempt from the through-alley roll, the same way a commercial block's own
	# `ALLEY_CHANCE` entry is 0 — except the home shares `RESIDENTIAL`'s purpose and its 0.25 with
	# every other block of it, so the exemption has to be asked here rather than carried by the
	# table. An alley through it would be a second, unguarded way onto ground playtest 11 asked to
	# keep clear of every hazard (`docs/DECISIONS.md`, M100, "Nothing on the home block"), and it is asked
	# before the roll rather than discarded after: `_home_rect` no longer has anything to slide
	# the notch off of.
	#
	# **The roll is still drawn for the home block, and only the result is discarded.** `and`
	# short-circuits, so `block != home_block() and rng.randf() < ...` would skip the draw
	# entirely for the one block the whole lattice visits in the middle of its iteration —
	# reseeding every block built after it with a shifted stream for a reason that has nothing to
	# do with any of them. Drawing first and gating after costs one throwaway `randf()` on the
	# home block and leaves everyone else's layout exactly what it already was for this seed.
	var wants_an_alley := rng.randf() < float(ALLEY_CHANCE[purpose])
	if block != home_block() and wants_an_alley:
		layout.carve_alley(_alley_rect(lot, map.least_building_rows(), rng))
		map.fill_rect(layout.alley_rect(), GameEnums.TileType.ALLEY)
		map.add_alley(layout.alley_rect())
		rects = _subtract_all(rects, layout.alley_rect())

	return _keep_nonempty(rects)

## The court of a courtyard lot: `_inset_rect()`'s, moved to leave `_rows_beside_court()` rows of building
## along the lot's north edge and as many along its south edge, when the roll left fewer.
##
## **A building is never shallower than its lot's least** (`_least_rows_in()`), and the bands north and south of
## the court are the cuts no other piece can take over: each spans the whole lot, with the court on one
## side and a street on the other. **A court inside one block keeps its size and leaves the same rows
## north and south of it**, what the block leaves (`(rows - size) / 2`) and never more than the least:
## two on blocks of 8, three on blocks of 10 with a least of 4, so the court's two cuts fall on the
## block's third and seventh rows, the only cuts on an odd row, where a piece of three rows is one floor
## and one row of roof. **The court of an apartment complex keeps the least itself and lies on a
## multiple of half of it from the lot's north edge**, so its cuts fall on even rows at a least of 4.
## The draw is made as it always was, so no other court of any seed moves.
static func _court_rect(lot: Rect2i, size: int, one_block: bool, least: int,
		rng: RandomNumberGenerator) -> Rect2i:
	var court := _inset_rect(lot, size, rng)
	var keeps := _rows_beside_court(least, lot.size.y, size)
	var first := lot.position.y + keeps
	var last := maxi(first, lot.end.y - size - keeps)
	var y := clampi(court.position.y, first, last)
	if not one_block:
		y -= (y - lot.position.y) % maxi(1, least / 2)
	court.position.y = maxi(y, first)
	return court

## The rows of building a court of `size` rows leaves north of itself and south of itself in a lot `rows`
## deep: what the lot leaves on each side, and never more than `least`.
static func _rows_beside_court(least: int, rows: int, size: int = COURTYARD_SIZE_TILES) -> int:
	return mini(least, (rows - size) / 2)

## A rect of `size` tiles somewhere inside `lot`, never touching its edge.
##
## **Both spans are the lot's own**, and rolling the offset twice against `lot.size.x` is the trap:
## it is the same number on both axes for exactly as long as every lot is square. A 2x1 calm zone is
## 27 tiles by 10, so a playground would land up to seventeen tiles south of a lot ten tiles deep.
static func _inset_rect(lot: Rect2i, size: int, rng: RandomNumberGenerator) -> Rect2i:
	var span := lot.size - Vector2i.ONE * (size + 2)
	var offset := Vector2i(rng.randi_range(1, maxi(1, span.x)), rng.randi_range(1, maxi(1, span.y)))
	return Rect2i(lot.position + offset, Vector2i.ONE * size)

## The sides of its lot a court is cut an archway through: the first the roll's (`first`) and, where
## `count` is two, the side opposite it. A side is 0 north, 1 south, 2 west or 3 east, so `side ^ 1` is
## the opposite one, and two sides of a lot never open onto the same street.
##
## **The side opposite always has room, so no other side is tried.** The court's bands north and south
## keep `_rows_beside_court()` rows, which is the lot's own least, and the second archway goes through
## the same middle of the court from the other side, so the north and the south archways leave the same
## pieces, mirrored, and the west and the east archways likewise. The strips west and east of the court
## are only as deep as the court, so an archway through one can leave a piece shallower than the lot's
## least: that is joined to its neighbor by `_without_shallow_pieces()`, as beside any archway or any
## other hole, and `validation_problems()` still refuses a city with a shallow piece left.
## `tests/test_generator.gd` holds on today's lattice and on the plan's (blocks of 8 at a least of 2, of 10 at
## a least of 4), single and joined into an apartment complex, that a seed's city valid with one archway is the
## seed's own city and valid with two. The first side is the roll every court has always had, so a city of
## one archway is the city it was.
static func _archway_sides(first: int, count: int) -> Array[int]:
	var sides: Array[int] = [first]
	if count >= 2:
		sides.append(first ^ 1)
	return sides

## The archway out of a courtyard on `side` (0 north, 1 south, 2 west, 3 east): one tile wide, from the
## court to the nearest point on that edge of the lot. Without one the court is a sealed hole in the
## map — which is how the first version of courtyards failed, on every seed, at the connectivity check.
static func _archway_rect(lot: Rect2i, court: Rect2i, side: int) -> Rect2i:
	var middle := court.position + court.size / 2
	match side:
		0:  # north
			return Rect2i(Vector2i(middle.x, lot.position.y),
					Vector2i(1, court.position.y - lot.position.y))
		1:  # south
			return Rect2i(Vector2i(middle.x, court.end.y),
					Vector2i(1, lot.end.y - court.end.y))
		2:  # west
			return Rect2i(Vector2i(lot.position.x, middle.y),
					Vector2i(court.position.x - lot.position.x, 1))
		_:  # east
			return Rect2i(Vector2i(court.end.x, middle.y),
					Vector2i(lot.end.x - court.end.x, 1))

## A rect of `size` tiles pinned to one of the lot's four corners, so it opens onto the
## streets on two sides.
static func _corner_rect(lot: Rect2i, size: int, rng: RandomNumberGenerator) -> Rect2i:
	var right := rng.randf() < 0.5
	var bottom := rng.randf() < 0.5
	var position := lot.position
	if right:
		position.x = lot.end.x - size
	if bottom:
		position.y = lot.end.y - size
	return Rect2i(position, Vector2i.ONE * size)

## A through-alley spanning the lot, leaving at least two tiles of building either side, and across the
## lot (east to west) at least `least` rows from its north edge and from its south edge, on a multiple
## of half of `least`.
##
## **The offset is even, and that is not a style choice.** The lot is a whole block, and a block's
## route cells are two tiles each, counted from the block's own edge (`RouteCells`), wherever that
## edge lies: its origin is even on the game's streets and odd and even in turn on streets seven wide. `ALLEY_WIDTH_TILES`
## is 2, so an even offset from the lot's edge lands the alley exactly on a cell boundary and it
## comes out one cell wide, always. An odd offset would straddle two cell columns and the alley
## would be two cells wide one time in three, which is not the "two connections instead of four"
## a two-tile alley is supposed to be.
static func _alley_rect(lot: Rect2i, least: int, rng: RandomNumberGenerator) -> Rect2i:
	var width := Tuning.ALLEY_WIDTH_TILES
	var offset := _even_offset(rng, 2, maxi(2, lot.size.x - width - 2))
	if rng.randf() < 0.5:
		return Rect2i(Vector2i(lot.position.x + offset, lot.position.y),
				Vector2i(width, lot.size.y))
	var rows := clampi(offset, least, maxi(least, lot.size.y - width - least))
	rows -= rows % maxi(1, least / 2)
	return Rect2i(Vector2i(lot.position.x, lot.position.y + rows),
			Vector2i(lot.size.x, width))

## An even integer rolled from `low` to `high` inclusive, both ends pulled inward to the nearest
## even value first so the range is never wider than what was asked for.
static func _even_offset(rng: RandomNumberGenerator, low: int, high: int) -> int:
	var lo := low + (low % 2)
	var hi := high - (high % 2)
	if hi <= lo:
		return lo
	return lo + rng.randi_range(0, (hi - lo) / 2) * 2

## Every non-degenerate piece is kept. Dropping one would leave BUILDING tiles with no Building
## node over them — an invisible wall the player walks straight through. A piece shallower than its
## lot's least rows is not dropped either but joined to its neighbor, `_without_shallow_pieces()`.
static func _keep_nonempty(rects: Array[Rect2i]) -> Array[Rect2i]:
	var kept: Array[Rect2i] = []
	for rect in rects:
		if rect.size.x > 0 and rect.size.y > 0:
			kept.append(rect)
	return kept

# ---------------------------------------------------------- rect subtraction ---

static func _subtract_all(rects: Array[Rect2i], hole: Rect2i) -> Array[Rect2i]:
	var result: Array[Rect2i] = []
	for rect in rects:
		result.append_array(_subtract(rect, hole))
	return result

## `outer` minus `hole`, as up to four rects: a band above, a band below, then the left and
## right slivers of the row the hole occupies.
static func _subtract(outer: Rect2i, hole: Rect2i) -> Array[Rect2i]:
	if not outer.intersects(hole):
		return [outer]
	var overlap := outer.intersection(hole)
	var pieces: Array[Rect2i] = []

	if overlap.position.y > outer.position.y:
		pieces.append(Rect2i(outer.position,
				Vector2i(outer.size.x, overlap.position.y - outer.position.y)))
	if overlap.end.y < outer.end.y:
		pieces.append(Rect2i(Vector2i(outer.position.x, overlap.end.y),
				Vector2i(outer.size.x, outer.end.y - overlap.end.y)))
	if overlap.position.x > outer.position.x:
		pieces.append(Rect2i(Vector2i(outer.position.x, overlap.position.y),
				Vector2i(overlap.position.x - outer.position.x, overlap.size.y)))
	if overlap.end.x < outer.end.x:
		pieces.append(Rect2i(Vector2i(overlap.end.x, overlap.position.y),
				Vector2i(outer.end.x - overlap.end.x, overlap.size.y)))
	return pieces

## `rects` with every piece shallower than `least` rows joined to the piece beside it, the same tiles
## in fewer or recut pieces. `least` is the block's own (`_least_rows_in()`).
##
## **A building is never shallower than its lot's least**: a roof with no wall on the screen, or a wall
## with no roof, is a strip, not a building. A hole cut through a piece leaves one when it lands
## fewer rows than that from the piece's edge, and `_subtract()` cuts every piece on its own, so a
## row left beside an archway has no say in what lies beyond it. This is the cut laid differently
## rather than a piece dropped (dropping one leaves solid tiles with no building over them):
## `_join_shallow_piece()`. The pass runs once, over a block's finished pieces, so no source of a hole
## needs its own rule. A piece it cannot join stays, and `validation_problems()` names it, so
## `generate()` takes the next seed.
static func _without_shallow_pieces(rects: Array[Rect2i], least: int) -> Array[Rect2i]:
	var pieces: Array[Rect2i] = []
	pieces.append_array(rects)
	var again := true
	while again:
		again = false
		for i in pieces.size():
			if pieces[i].size.y >= least:
				continue
			if _join_shallow_piece(pieces, i, least):
				again = true
				break
	return pieces

## Joins `pieces[index]`, shallower than `least` rows, to a piece above or below it, and says whether
## it did.
##
## **Two ways, the plainer first.** A piece of exactly the same columns merges whole. Otherwise a piece
## above or below that spans its columns and shares an edge with them, and is itself at least `least`
## rows deep, gives it that strip of its own rows: the shallow piece and the strip become one piece of
## the shallow piece's columns, and the neighbor loses those columns. A piece the shallow one sits in
## the middle of the span of would be cut in three by that, so it is left.
static func _join_shallow_piece(pieces: Array[Rect2i], index: int, least: int) -> bool:
	var row := pieces[index]
	for strip_only: bool in [false, true]:
		for other_index in pieces.size():
			var other := pieces[other_index]
			if other_index == index or not (other.end.y == row.position.y or other.position.y == row.end.y):
				continue
			if not strip_only and other.position.x == row.position.x and other.end.x == row.end.x:
				pieces[other_index] = other.merge(row)
				pieces.remove_at(index)
				return true
			var aligned_west := other.position.x == row.position.x and other.end.x > row.end.x
			var aligned_east := other.end.x == row.end.x and other.position.x < row.position.x
			if not strip_only or not (aligned_west or aligned_east) or other.size.y < least:
				continue
			var strip := Rect2i(Vector2i(row.position.x, other.position.y), Vector2i(row.size.x, other.size.y))
			var rest_x := other.position.x + row.size.x if aligned_west else other.position.x
			pieces[other_index] = Rect2i(Vector2i(rest_x, other.position.y),
					Vector2i(other.size.x - row.size.x, other.size.y))
			pieces[index] = row.merge(strip)
			return true
	return false

# --------------------------------------------------------------------- home ---

## Notches the home into the south edge of the middle block.
##
## **The middle, not the most central block that happens to work.** A doorstep at the boundary
## leaves only a few directions into the rest of the city — half the ways out of a corner block are
## a wall — so the home sits at the centre of the odd-numbered lattice, unconditionally.
##
## The `_min_home_to_park_tiles()` distance guarantee is settled in `_assign_purposes` instead, by
## keeping calm ground away from the middle (`_too_near_the_home`) — so the guarantee holds because
## of where calm ground is allowed to go, not because of where the home goes. `_validate()` still
## checks it, because a clearance stated in blocks is an approximation of a guarantee stated in
## tiles.
static func _place_home(map: CityMap, block_rects: Dictionary) -> void:
	var block := home_block()
	_carve_home(map, block_rects, block, _home_rect(block, map.lattice()))

## The home notch: `HOME_SIZE_TILES` centred on the south edge of the lot.
##
## **No longer slid sideways to clear an alley** — the home block is exempt from the through-alley
## roll (`_build_block`), so every tile of its lot is `BUILDING` here and the centred notch always
## clears. Checking that and sliding when it did not was a repair for a case the roll no longer
## creates; removed rather than left standing as dead ground to reason about.
static func _home_rect(block: Vector2i, lattice: StreetLattice) -> Rect2i:
	var lot := lattice.block_rect(block)
	var size := HOME_SIZE_TILES
	return Rect2i(Vector2i(lot.position.x + (lot.size.x - size.x) / 2, lot.end.y - size.y), size)

## **The two pieces beside her doorstep are buildings where each can hold a floor and a roof, and
## front yards where it cannot**: a piece of the block's cut, in the doorstep's own rows and against it
## to the west or the east, that is shallower than the block's least rows (`_least_rows_in()`) is a lot of
## its own kind (`CityMap.front_yard_lots()`) and no building. Its tiles stay unwalkable on the map, but
## the map does not stop her: the body that does is the `Building` `City` stands over a lot, and a yard
## has none until the step that draws it stands one (on today's lattice no piece is a yard, so the
## body stands). It is kept out of the block's pieces, so the join pass does not recut it into the
## band above. On the game's lattice, where the pieces are two rows and the
## least is two, every one of them stays the building it is.
static func _carve_home(map: CityMap, block_rects: Dictionary, block: Vector2i,
		home: Rect2i) -> void:
	map.fill_rect(home, GameEnums.TileType.HOME)
	map.lay_home(home)
	map.record_home_block(block)
	var least := _least_rows_in(map, block)
	var kept: Array[Rect2i] = []
	for piece in _keep_nonempty(_subtract_all(block_rects[block], home)):
		var beside := piece.position.y >= home.position.y and piece.end.y <= home.end.y \
				and (piece.end.x == home.position.x or piece.position.x == home.end.x)
		if beside and piece.size.y < least:
			map.add_front_yard(piece)
		else:
			kept.append(piece)
	block_rects[block] = kept

# ----------------------------------------------------------- hard blockers ---

## The streets this city does not go down, fixed for the whole run.
##
## **The soft blockers re-cut the map every morning; these are what the player learns.** A route
## to a calm area is not stable across days and that is the mechanism rather than a side effect —
## a city worth knowing plus a day worth reading — so the permanent half has to exist before the
## per-day half can mean anything.
##
## **They are placed against a tree, not before one**, so that no combination of them can seal a
## region off. The
## reference tree is a **witness**: it reaches every calm area the run will ever use, so a blocker
## that takes no street off it cannot have made any of them unreachable. That is why the candidate
## list excludes the tree rather than the gate below merely checking afterwards — a gate that
## rejects most of what it is offered is a slow way of getting a worse answer.
##
## Day 1's calm is *all* the calm, which is worth stating because it is not obvious and it is what
## makes "every calm area the run will ever use" a thing this function can hold in its hand: arcs
## only ever take calm ground away (`REQUISITIONED`), never add it, so the set only shrinks.
static func _place_hard_blockers(map: CityMap, purposes: Dictionary, block_rects: Dictionary,
		rng: RandomNumberGenerator, choices: Dictionary = {}) -> void:
	var home := ClosurePlanner.home_street(map)
	var areas := ClosurePlanner.calm_areas(map)
	if not home or areas.is_empty():
		return
	# Grown once, before either kind is placed, and used by both. It is the *initial* map's tree,
	# which is the whole idea: a witness taken before anything was taken away.
	var reference := RouteTree.for_the_run(map)
	var calm := _calm_blocks_set(map)
	_place_dead_ends(map, home, areas, reference, calm, rng, choices)
	_place_big_buildings(map, purposes, block_rects, home, areas, reference, calm, rng, choices)

## Every block of every calm lot, as a set. A four-block zone is four entries: what the rules
## below are about is *ground you could step onto*, not which block anchors a lot.
static func _calm_blocks_set(map: CityMap) -> Dictionary:
	var calm := {}
	for anchor in map.calm_blocks_now():
		for block in _blocks_in(map.lot_blocks(anchor)):
			calm[block] = true
	return calm

## Streets that stop. One segment out of the lattice, one end of it built over.
static func _place_dead_ends(map: CityMap, home: StreetNetwork.Segment,
		areas: Array[ClosurePlanner.CalmArea], reference: RouteTree, calm: Dictionary,
		rng: RandomNumberGenerator, choices: Dictionary = {}) -> void:
	var wanted := rng.randi_range(MIN_CUL_DE_SACS, Tuning.MAX_CUL_DE_SACS)
	var made := 0
	var candidates := _dead_end_candidates(map, home, reference, calm, rng)
	var ends := {}
	if choices.has("dead_ends"):
		var pinned: Array[StreetNetwork.Segment] = []
		for pin: Dictionary in choices.dead_ends:
			var key := Vector3i(int(pin.segment[0]), int(pin.segment[1]), int(pin.segment[2]))
			var found := false
			for candidate in candidates:
				if candidate.key() == key:
					pinned.append(candidate)
					found = true
			if not found:
				map.note_diagnostic("dead_end.ineligible:%s" % [key])
			ends[key] = 1 if pin.end == "a" else 0
		for candidate in candidates:
			if not pinned.has(candidate):
				pinned.append(candidate)
		candidates = pinned
		wanted = maxi(wanted, ends.size())
	for segment in candidates:
		if made >= wanted:
			break
		map.mark_street_absent(segment.key())
		if _the_calm_survives(map, home, areas):
			map.record_built_over(segment.key(), _wall_off_one_end(map, segment, rng, ends.get(segment.key(), -1)))
			made += 1
		else:
			map.restore_street(segment.key())
			if ends.has(segment.key()):
				map.note_diagnostic("dead_end.calm_unreachable:%s" % [segment.key()])

## Every street a dead end could be made of, in the order this city will try them.
##
## Four exclusions, and each is a thing that would stop being itself:
##
## - **The street outside the front door**, which is the oldest exemption in the project: the home
##   is a notch with one exit, so sealing that street seals the player in.
## - **The main road.** There is one of it, it is the thing that has to be crossed and the first
##   landmark anybody learns, and a spine with a hole in it is not a spine.
## - **A precinct**, which is a *place* — three blocks of paving somebody can be told how to find —
##   rather than a stretch of road, and a dead end in the middle of one is a broken place.
## - **Anything on the reference tree.** See above: this is what makes the gate a formality rather
##   than a search.
## - **Anything running alongside calm ground**, and this one was found by building it. A dead end
##   is a claim about where you can get to, and the claim is made on the **lattice** while the
##   player walks on **tiles** — so a street with a park down one side of it is a street you walk
##   into and then step sideways out of, whatever the graph says. It is the absorbed-street rule
##   read backwards: an absorbed street is calm ground rather than a closure, so calm ground beside
##   a dead end makes the dead end a doorway. `tests/test_routes_lattice.gd` states it as *"the
##   way in is a real street"*.
static func _dead_end_candidates(map: CityMap, home: StreetNetwork.Segment, reference: RouteTree,
		calm: Dictionary, rng: RandomNumberGenerator) -> Array[StreetNetwork.Segment]:
	var pool: Array[StreetNetwork.Segment] = []
	var ground := map.tutorial_ground()
	for segment in map.street_network().segments():
		if not map.has_street(segment.key()) or segment.key() == home.key():
			continue
		if reference.is_on_the_tree(segment.key()) or _runs_beside_calm(segment, calm):
			continue
		if ground and ground.marks(segment.key()):
			continue
		var rect := segment.tile_rect()
		if map.street_kind_at(not segment.horizontal, rect.position + rect.size / 2) \
				!= GameEnums.StreetKind.ORDINARY:
			continue
		pool.append(segment)
	_shuffle(pool, rng)
	return pool

## Whether either of the two blocks a street runs between is calm ground.
##
## A segment key names the block it runs along the **north or west edge of**, so the other side is
## one step back along the crossing axis.
static func _runs_beside_calm(segment: StreetNetwork.Segment, calm: Dictionary) -> bool:
	var key := segment.key()
	var block := Vector2i(key.x, key.y)
	var opposite := block + (Vector2i.UP if segment.horizontal else Vector2i.LEFT)
	return calm.has(block) or calm.has(opposite)

## Two blocks built together as one mass, with the street between them gone.
##
## **The bigger of the two hard blockers, and the one that is a landmark.** A dead end takes a
## street out of the lattice and walls one end of it; this takes one out and builds over the whole
## of it, joining the blocks either side into a mass twenty-six or twenty-seven tiles long that a player navigates
## by and walks round. Everything else about the grid there is untouched: the four streets round
## each block, and every junction, still exist and still turn.
##
## **It joins two blocks, and a building that closes all four of its streets is a different kind of
## thing.** Taking the whole ring makes every landmark an island in the lattice and puts four
## streets' worth of hard blocking behind a single roll. The four-sided one is recorded in
## `docs/TODO.md` as its own type and is not this one.
##
## It is a `BlockPurpose` so that the blocks stay solid for the whole run: an empty `BlockLayout`
## means `CityMap._repaint_block` has nothing to paint, so every later day's repaint leaves the lot
## exactly as the clearing pass left it, which is building. The arc is the trivial one — a
## landmark has nowhere to go — and that is the shape the recipe asks for rather than a special
## case beside it.
##
## **Chosen late and converted, rather than assigned with the other purposes.** The choice needs
## the reference tree, and the tree needs the calm areas, and those need the block layouts — so by
## the time this can be decided the blocks have already been carved. Converting them is a few lines
## and keeps the ordering honest; deciding it early would have meant deciding it blind.
##
## **One of them is the power station, and it is placed last.** The rolled count includes it, so the
## ordinary landmarks are one fewer than the roll and go down first, from the same shuffled pool;
## then `_place_power_station` takes the station from what is left. Last because the station's own
## guarantee is a question about regions, and regions are grown over whatever streets the hard
## blockers left — so the station can only be asked about once every other street it could depend on
## has been decided.
static func _place_big_buildings(map: CityMap, purposes: Dictionary, block_rects: Dictionary,
		home: StreetNetwork.Segment, areas: Array[ClosurePlanner.CalmArea], reference: RouteTree,
		calm: Dictionary, rng: RandomNumberGenerator, choices: Dictionary = {}) -> void:
	var wanted := rng.randi_range(MIN_BIG_BUILDINGS, MAX_BIG_BUILDINGS)
	var pool := _big_building_candidates(map, purposes, home, reference, calm, rng)
	var made := 0
	var station_pair := Rect2i()
	if choices.has("power_station"):
		var station: Dictionary = choices["power_station"]
		var p: Array = station["blocks"]
		station_pair = Rect2i(int(p[0]), int(p[1]), int(p[2]), int(p[3]))
	for pair in pool:
		if made >= wanted - 1:
			break
		if station_pair.has_area() and pair.intersects(station_pair):
			continue
		# Asked **again**, here, and not only when the pool was built. The pool is enumerated
		# before anything is placed, so the first big building's blocks are news to the second
		# one's check — which is how two of them ended up sharing a street and drawing two
		# buildings on the same tiles. A candidate list is a snapshot; a placement is a change.
		if not _the_pair_is_free(map, purposes, pair, home, reference, calm):
			continue
		var between := _street_between(map, pair)
		map.mark_street_absent(between.key())
		if _the_calm_survives(map, home, areas):
			_make_the_pair_solid(map, purposes, block_rects, pair, between)
			made += 1
		else:
			map.restore_street(between.key())
	if station_pair.has_area():
		# An authored pair is the candidate, not a tie-breaker in industrial ranking.
		pool.clear()
		pool.append(station_pair)
	_place_power_station(map, purposes, block_rects, home, areas, reference, calm, pool, choices)
	if station_pair.has_area() and map.power_station_blocks() != station_pair:
		map.note_diagnostic("power_station.ineligible")
	elif station_pair.has_area():
		var station: Dictionary = choices["power_station"]
		var door: Array = station["door_block"]
		if map.power_station_door_tiles() != _door_rect(Vector2i(int(door[0]), int(door[1])),
				map.lattice()):
			map.note_diagnostic("power_station.door_ineligible")

# ------------------------------------------------------------- power station ---

## The one big building that is the power station, guaranteed on every city that passes
## `_validate()`. The last day's task is its front door, so what is guaranteed is not only that it
## stands but where, and every clause is **checked when the footprint is accepted, never repaired
## afterwards**:
##
## - **A pair two blocks wide**, never two deep, so its long side is the south face the 2.5D view
##   draws and the front door on it can be seen (`Building` draws no east or west face at all).
## - **Every rule an ordinary landmark obeys** — `_the_pair_is_free` and the calm-reachability gate.
## - **A front door on a real street**: the south street of one of its two blocks, still in the
##   lattice, at least `POWER_STATION_MIN_BLOCKS_FROM_HOME` blocks from the home block in
##   lattice distance. See `_door_blocks`.
## - **Not in the home's region.** The narrative has a region door between the home and the station,
##   so the door's street ground (`RegionPlanner.ground_region_of`) must belong to another region
##   than the home street does.
##
## The last clause is the one with an ordering problem: regions are grown over the streets the hard
## blockers left, and never across one a big building took, so the station's own street changes the
## answer. **So each candidate is built, the regions are grown on the city it makes, and the
## candidate is accepted only if its door comes out in another region** — otherwise the city is put
## back exactly as it was and the next candidate is tried. That is the same tentative-then-check
## shape `_place_dead_ends` and the landmark loop already use for the street they remove, widened to
## the tiles because the region growth reads tiles as well as streets; nothing that was accepted is
## ever taken back. `_attempt` grows the regions once more afterwards, which gives the same answer
## for the accepted station since both growths see the same city.
##
## **Industrial where it can be.** Candidates are tried in `power_station_rank` order — both blocks
## `INDUSTRIAL`, then one, then the pair nearest industrial ground — and the pool's own shuffle
## breaks ties, so a seed with an eligible industrial pair gets one.
##
## A city where no candidate passes has no station, which `_validate()` refuses, so `generate` rolls
## the next seed — the failure direction every other guarantee here already has.
static func _place_power_station(map: CityMap, purposes: Dictionary, block_rects: Dictionary,
		home: StreetNetwork.Segment, areas: Array[ClosurePlanner.CalmArea], reference: RouteTree,
		calm: Dictionary, pool: Array[Rect2i], choices: Dictionary = {}) -> void:
	var industrial := _industrial_blocks(purposes)
	for pair in _power_station_candidates(pool, industrial):
		if not _the_pair_is_free(map, purposes, pair, home, reference, calm):
			continue
		var door_blocks := _door_blocks(map, pair)
		if choices.has("power_station"):
			var station: Dictionary = choices["power_station"]
			var door: Array = station["door_block"]
			var requested := Vector2i(int(door[0]), int(door[1]))
			# Keep the ordinary street/distance filter and the region gate below. A pin
			# selects among eligible doors; it never permits a fallback to another one.
			var eligible := door_blocks.has(requested)
			door_blocks.clear()
			if eligible:
				door_blocks.append(requested)
		if door_blocks.is_empty():
			continue
		var between := _street_between(map, pair)
		map.mark_street_absent(between.key())
		if not _the_calm_survives(map, home, areas):
			map.restore_street(between.key())
			continue
		var before := _Undo.new(map, purposes, block_rects, pair)
		_make_the_pair_solid(map, purposes, block_rects, pair, between)
		_assign_regions(map)
		var home_region := RegionPlanner.home_region(map)
		for block in door_blocks:
			var street := map.street_network().beside_block(block, StreetNetwork.Side.SOUTH)
			if RegionPlanner.ground_region_of(map, street) == home_region:
				continue
			map.record_power_station(pair, street.key(), _door_rect(block, map.lattice()))
			return
		before.restore(map, purposes, block_rects, between)

## The pool's horizontal pairs, in the order the station tries them: `power_station_rank` first and
## the pool's own shuffled order after it, so the preference is strict and the tie is the seed's.
static func _power_station_candidates(pool: Array[Rect2i], industrial: Dictionary) -> Array[Rect2i]:
	var ranked: Array = []
	for index in pool.size():
		var pair := pool[index]
		if pair.size != Vector2i(2, 1):
			continue
		ranked.append([power_station_rank(pair, industrial), index, pair])
	# Sorted on (rank, index) so the order does not rest on `sort_custom` being stable.
	ranked.sort_custom(func(x: Array, y: Array) -> bool:
		return x[0] < y[0] or (x[0] == y[0] and x[1] < y[1]))
	var found: Array[Rect2i] = []
	for entry: Array in ranked:
		found.append(entry[2])
	return found

## How far a pair is from being industrial ground, lower being better: `0` when both blocks are
## `INDUSTRIAL`, `1` when one is, and `1 + d` when neither is, `d` being the lattice distance from
## the pair to the nearest `INDUSTRIAL` block — so a pair beside the industrial district beats one
## across the city from it. A city with no industrial block at all ranks every pair the same.
## `industrial` is a set of blocks (`_industrial_blocks`). Public so a test can hold the ordering.
static func power_station_rank(pair: Rect2i, industrial: Dictionary) -> int:
	var count := _industrial_count(pair, industrial)
	if count > 0:
		return 2 - count
	var nearest := -1
	for other: Vector2i in industrial:
		for block in _blocks_in(pair):
			var away := absi(other.x - block.x) + absi(other.y - block.y)
			if nearest < 0 or away < nearest:
				nearest = away
	return 1 + maxi(nearest, 1)

static func _industrial_count(pair: Rect2i, industrial: Dictionary) -> int:
	var count := 0
	for block in _blocks_in(pair):
		if industrial.has(block):
			count += 1
	return count

## Every block whose starting purpose is `INDUSTRIAL`, as a set.
static func _industrial_blocks(purposes: Dictionary) -> Dictionary:
	var found := {}
	for block: Vector2i in purposes:
		if purposes[block] == GameEnums.BlockPurpose.INDUSTRIAL:
			found[block] = true
	return found

## The blocks of `pair` the front door may be on, best first: those whose south street is still in
## the lattice and whose lattice distance from the home block is at least
## `POWER_STATION_MIN_BLOCKS_FROM_HOME`, the nearer to the home first and then west before
## east — an order and nothing more, since either one is a door on the same south face.
static func _door_blocks(map: CityMap, pair: Rect2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for block in _blocks_in(pair):
		var street := map.street_network().beside_block(block, StreetNetwork.Side.SOUTH)
		if not street or not map.has_street(street.key()):
			continue
		if _blocks_from_home(block) < POWER_STATION_MIN_BLOCKS_FROM_HOME:
			continue
		found.append(block)
	found.sort_custom(func(x: Vector2i, y: Vector2i) -> bool:
		var dx := _blocks_from_home(x)
		var dy := _blocks_from_home(y)
		return dx < dy or (dx == dy and x.x < y.x))
	return found

## The lattice (Manhattan) distance in blocks from the home block to `block`.
static func _blocks_from_home(block: Vector2i) -> int:
	var away := (block - home_block()).abs()
	return away.x + away.y

## The pavement in front of the door on `block`'s south frontage: `CityMap.POWER_STATION_DOOR_TILES`
## wide, centred on the block, on the first sidewalk row of the street below it.
static func _door_rect(block: Vector2i, lattice: StreetLattice) -> Rect2i:
	var lot := lattice.block_rect(block)
	var width := CityMap.POWER_STATION_DOOR_TILES
	return Rect2i(Vector2i(lot.position.x + (lot.size.x - width) / 2, lot.end.y), Vector2i(width, 1))

## Everything `_make_the_pair_solid` changes for one pair, held so a station candidate that fails
## its region check can put the city back exactly as it found it. A candidate is only ever built
## tentatively and undone before anything else is placed, so this never has to reason about a
## later change sitting on top of the one it reverts.
class _Undo extends RefCounted:
	var tiles: PackedByteArray
	var purposes := {}
	var plans := {}
	var layouts := {}
	var rects := {}

	func _init(map: CityMap, purpose_of: Dictionary, block_rects: Dictionary, pair: Rect2i) -> void:
		tiles = map.tiles_snapshot()
		for block in CityGenerator._blocks_in(pair):
			purposes[block] = purpose_of[block]
			plans[block] = map.plan_of(block)
			layouts[block] = map.layout_of(block)
			rects[block] = block_rects[block]

	func restore(map: CityMap, purpose_of: Dictionary, block_rects: Dictionary,
			between: StreetNetwork.Segment) -> void:
		map.restore_tiles(tiles)
		for block: Vector2i in purposes:
			purpose_of[block] = purposes[block]
			map.plan_block(block, plans[block])
			map.carve_block(block, layouts[block])
			block_rects[block] = rects[block]
		map.drop_last_big_building()
		map.forget_built_over(between.key())
		map.restore_street(between.key())

## Every pair of neighbouring blocks that could be one, in the order this city will try them.
##
## Each block is offered with the neighbour to its east and the one to its south, so every
## adjacent pair is enumerated exactly once.
static func _big_building_candidates(map: CityMap, purposes: Dictionary,
		home: StreetNetwork.Segment, reference: RouteTree, calm: Dictionary,
		rng: RandomNumberGenerator) -> Array[Rect2i]:
	var pool: Array[Rect2i] = []
	for y in range(1, Tuning.CITY_BLOCKS.y - 1):
		for x in range(1, Tuning.CITY_BLOCKS.x - 1):
			for size: Vector2i in [Vector2i(2, 1), Vector2i(1, 2)]:
				var pair := Rect2i(Vector2i(x, y), size)
				if _the_pair_is_free(map, purposes, pair, home, reference, calm):
					pool.append(pair)
	_shuffle(pool, rng)
	return pool

## Whether two neighbouring blocks and the street between them are something a landmark may be
## built out of.
##
## The exclusions are the dead end's, restated over a pair, plus three that only a big building
## needs:
##
## - **Interior blocks only.** A block on the outer ring has boundary corridors round it, and the
##   edge of the world is a ring of frontages with a tunnel and a bridge punched through it — not
##   somewhere to put a wall.
## - **Single-block lots.** A four-block calm zone is already a lot of its own, and there is no
##   sense in which a zone could also be a building.
## - **Never on a precinct's own paving.** The `between` street's own kind already refuses a
##   footprint whose removed street *is* a precinct corridor; this refuses the whole mass — both
##   block interiors and the street between them — against every precinct span's tile rect, which
##   is the same check a calm zone's footprint makes (`_zone_fits`) and for the same reason: a
##   precinct is paved frontage to frontage, and nothing that takes ground for itself may cover any
##   of it.
##
## The "nothing beside calm" rule applies here too, and for a *different* reason than it does to a
## dead end. There the worry is that the blocker is a lie — you step sideways into the park. Here
## the ground really is solid, and what a big building beside a zone would do is take one of the
## zone's ways in **away**, frontage and all. That is legitimate city and it is also a narrowing of
## the route guarantee, so it is not something to acquire by accident while placing landmarks.
## `tests/test_routes_lattice.gd` says so out loud: *"the way in is a real street."*
static func _the_pair_is_free(map: CityMap, purposes: Dictionary, pair: Rect2i,
		home: StreetNetwork.Segment, reference: RouteTree, calm: Dictionary) -> bool:
	if pair.end.x > Tuning.CITY_BLOCKS.x - 1 or pair.end.y > Tuning.CITY_BLOCKS.y - 1:
		return false
	if _too_near_the_home(pair, map.lattice()):
		return false
	if _touches_a_precinct(map, map.lattice().blocks_rect(pair)):
		return false
	var ground := map.tutorial_ground()
	for block in _blocks_in(pair):
		if ground and ground.claims(block):
			return false
		if map.lot_blocks(block) != Rect2i(block, Vector2i.ONE):
			return false
		if BlockPlan.is_calm(purposes.get(block, GameEnums.BlockPurpose.RESIDENTIAL)):
			return false
		if purposes.get(block) == GameEnums.BlockPurpose.BIG_BUILDING:
			return false

	var between := _street_between(map, pair)
	if not between or not map.has_street(between.key()) or between.key() == home.key():
		return false
	if reference.is_on_the_tree(between.key()) or map.is_hard_blocker(between.key()):
		return false
	if _runs_beside_calm(between, calm):
		return false
	var rect := between.tile_rect()
	return map.street_kind_at(not between.horizontal, rect.position + rect.size / 2) \
			== GameEnums.StreetKind.ORDINARY

## The one street a pair of neighbouring blocks has between them. A segment key names the block it
## runs along the north or west edge of, so it is the far block's own western or northern street.
static func _street_between(map: CityMap, pair: Rect2i) -> StreetNetwork.Segment:
	var far := pair.position + pair.size - Vector2i.ONE
	return map.street_network().beside_block(far,
			StreetNetwork.Side.WEST if pair.size.x == 2 else StreetNetwork.Side.NORTH)

## Turns two carved blocks and the street between them into one solid mass.
##
## The blocks' carved rects are **replaced** rather than added to: whatever plaza or alley they had
## is gone, and leaving the old rects behind would draw buildings inside a building. The mass goes
## down as **one** rect covering both lots and the street, so what gets built is a single landmark
## rather than two buildings with a seam where the road used to be.
static func _make_the_pair_solid(map: CityMap, purposes: Dictionary, block_rects: Dictionary,
		pair: Rect2i, between: StreetNetwork.Segment) -> void:
	for block in _blocks_in(pair):
		purposes[block] = GameEnums.BlockPurpose.BIG_BUILDING
		map.plan_block(block, BlockPlan.of(GameEnums.BlockPurpose.BIG_BUILDING))
		# Nothing carved, so nothing to repaint: the daily clearing pass leaves the lot as building
		# and `_repaint_block` returns having found no rects to fill.
		map.carve_block(block, BlockLayout.new())
		var nothing: Array[Rect2i] = []
		block_rects[block] = nothing
	map.add_big_building(pair)

	var mass := map.lattice().blocks_rect(pair)
	map.fill_rect(mass, GameEnums.TileType.BUILDING)
	var solid: Array[Rect2i] = [mass]
	block_rects[pair.position] = solid
	map.record_built_over(between.key(), between.tile_rect())
	# Every junction round the mass keeps three of its arms — see `_seal_stub_crossings`.
	_seal_stub_crossings(map, mass)

## The gate: **every calm area the run will ever use can still be walked to.**
##
## **Reachability rather than redundancy, and that is a decision with a reason of its own**:
## cul-de-sacs are the *point* of a hard blocker, and a two-routes gate fights them, because every
## dead end takes one of an area's ways in — the strong gate refuses exactly the interesting
## candidates. What a hard blocker may never do is make a calm area unreachable, because it holds
## for the whole run: a day can be bad, a run cannot be dead. See
## `ClosurePlanner.MIN_CALM_AREAS_REACHABLE` for the day-level half.
##
## It stays stated over **every** area rather than over a count, unlike the day-level invariant,
## for the same reason: a closure is gone tomorrow and this is not.
static func _the_calm_survives(map: CityMap, home: StreetNetwork.Segment,
		areas: Array[ClosurePlanner.CalmArea]) -> bool:
	var blocked := map.blocked_segments()
	for area in areas:
		if map.street_network().route_count(home, area.access, blocked, 1) < 1:
			return false
	return true

## Builds the wall that makes an absent street a *dead end* rather than a hole in the map.
##
## **The ground has to stop, and that is the whole difference from an absorbed street.** A calm
## zone's absorbed corridor is park: gone from the lattice and walked over quite happily, which is
## right for a shortcut and wrong for a hard blocker — a cul-de-sac must be a street that genuinely
## stops, not a park to walk through. So one end is built over, and the street
## keeps its pavement, its kerbs and its buildings: you can walk in, and then you have to come
## back out.
##
## Which end is rolled. A dead end that always faced the same way would be a rule the player
## learns once instead of a city they learn.
static func _wall_off_one_end(map: CityMap, segment: StreetNetwork.Segment,
		rng: RandomNumberGenerator, pinned_end: int = -1) -> Rect2i:
	var at_a := rng.randf() < 0.5
	if pinned_end >= 0:
		at_a = pinned_end == 1
	var wall := segment.mouth_rect(at_a)
	# Grown *into* the street, never into the junction: the crossroads keeps its zebras and its
	# lights, and what is walled is the road beyond it. A wall inside the junction would take the
	# crossing with it, which is a pedestrian route that has nothing to do with this street.
	var into := _dead_end_wall_tiles(segment.horizontal, map.least_building_rows()) - 1
	var along := Vector2i.RIGHT if segment.horizontal else Vector2i.DOWN
	if not at_a:
		wall.position -= along * into
	wall.size += along * into
	map.fill_rect(wall, GameEnums.TileType.BUILDING)
	map.add_building_lot(wall)
	# The wall sits right at the junction's mouth, so the junction beside it loses an arm the
	# same way a zone's edge does — see `_seal_stub_crossings`.
	_seal_stub_crossings(map, wall)
	return wall

## How many tiles deep the wall across a dead end is: `CUL_DE_SAC_WALL_TILES` columns on a street
## running across, and on a street running up at least `least` rows, since the wall is a building
## and a building is that many rows deep. A street running across is as many rows deep as it is wide.
static func _dead_end_wall_tiles(horizontal: bool, least: int) -> int:
	return CUL_DE_SAC_WALL_TILES if horizontal else maxi(CUL_DE_SAC_WALL_TILES, least)

# --------------------------------------------------------------- validation ---

## **The fewest rows deep a building piece of `block`'s lot is, the one place that asks it**: the cut
## and the join (`_without_shallow_pieces()`, `_carve_home()`) and `validation_problems()`.
## It is the city's own number (`CityMap.least_building_rows()`), except in a lot of one block that
## holds a court, where the pieces beside the court are what the block leaves (`_rows_beside_court()`):
## three rows on blocks of 10 at a least of 4. An apartment complex's lot has the city's number, since
## its court keeps that many rows.
static func _least_rows_in(map: CityMap, block: Vector2i) -> int:
	var least := map.least_building_rows()
	if map.starting_purpose(block) != GameEnums.BlockPurpose.COURTYARD \
			or map.lot_blocks(block).size != Vector2i.ONE:
		return least
	return _rows_beside_court(least, map.lot_rect(block).size.y)

## The same for the lot `lot` of a built city: the block's own where the lot stands inside one block,
## and the city's number for a lot that spans streets or blocks (a dead end's wall, a landmark).
static func _least_rows_of_lot(map: CityMap, lot: Rect2i) -> int:
	var block := map.lattice().block_of(lot.position)
	if map.lattice().block_rect(block).encloses(lot):
		return _least_rows_in(map, block)
	return map.least_building_rows()

## Returns "" when the map satisfies every guarantee in docs/CITY.md, else why it does not.
static func _validate(map: CityMap) -> String:
	var problems := validation_problems(map, false)
	return problems[0] if not problems.is_empty() else ""

## Fixtures need every independently observable failure, rather than waiving the first
## diagnostic while silently hiding another. Ordinary generation keeps its fast first failure.
static func validation_problems(map: CityMap, all_problems: bool = true) -> Array[String]:
	var problems: Array[String] = []
	if map.home_tile_rect().size == Vector2i.ZERO:
		problems.append("no home was placed")
		return problems # Remaining route checks require an actual home.

	# A piece the join pass could not join is shallower than its lot's least, and the seed moves on
	# (`generate()`): a strip is not a building, and dropping it would leave solid tiles bare.
	for lot in map.building_lots():
		var least := _least_rows_of_lot(map, lot)
		if lot.size.y < least:
			problems.append("building lot %s is %d row deep, a building here needs %d: a wall and a roof"
					% [lot, lot.size.y, least])
			if not all_problems:
				return problems

	# A front yard is solid ground no building stands over: a walkable tile in one is a hole in a wall, and
	# a building over one is a building where a floor and a roof do not fit.
	for yard in map.front_yard_lots():
		var walkable := false
		for tile in map.rect_tiles(yard):
			walkable = walkable or map.is_walkable(tile)
		var built_over := false
		for lot in map.building_lots():
			built_over = built_over or lot.intersects(yard)
		if walkable or built_over:
			problems.append("front yard %s is %s" % [yard,
					"walkable ground" if walkable else "built over"])
			if not all_problems:
				return problems

	if map.calm_blocks_now().size() < MIN_CALM_BLOCKS:
		problems.append("only %d calm blocks, need %d" % [
			map.calm_blocks_now().size(), MIN_CALM_BLOCKS])
		if not all_problems:
			return problems

	# Stated over every block of every calm lot, not over the anchors: two four-block zones whose
	# anchors are three apart can still have their footprints touching.
	#
	# **It asks about every calm purpose and about all eight neighbours**, and both halves are easy
	# to get narrower than the rule they guard: skipping lots that are not `_OPEN_CALM` makes a
	# courtyard invisible to the guarantee, and stepping `RIGHT` and `DOWN` only never looks at a
	# diagonal. **A guarantee narrower than its rule agrees with the rule for exactly as long as the
	# rule is right, and says nothing on the day it is not.**
	var owner := {}
	for block in map.calm_blocks_now():
		for member in _blocks_in(map.lot_blocks(block)):
			owner[member] = block
	for member: Vector2i in owner:
		for step: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
			var neighbour: Vector2i = member + step
			if owner.has(neighbour) and owner[neighbour] != owner[member]:
				problems.append("calm areas %s and %s are in each other's ring" % [
					owner[member], owner[neighbour]])
				if not all_problems:
					return problems

	# **The open ones only, and one of them is the square.** `CityMap.zone_anchors()` is every multi-block lot,
	# which is not the same thing as every multi-block *park* — an apartment complex is four blocks
	# of building — so counting the dictionary lets a city satisfy the guarantee with a thing you
	# cannot walk across. And the guarantee is not "multi-block calm" in general: it is that every
	# city has somewhere with a *route* through it
	# rather than a lap round it, which is what the four-block open footprint is for. The placement
	# pass makes both true by placing the square first; this asks the city that came out, which is
	# the only way either survives that ordering being changed.
	var square := Vector2i.ONE * Tuning.CALM_ZONE_BLOCKS
	var open_zones := 0
	var squares := 0
	for anchor: Vector2i in map.zone_anchors():
		if not _OPEN_CALM.has(map.starting_purpose(anchor)):
			continue
		open_zones += 1
		if map.zone_footprint(anchor).size == square:
			squares += 1
	if open_zones < MIN_CALM_ZONES:
		problems.append("only %d open multi-block calm zones, need %d" % [
			open_zones, MIN_CALM_ZONES])
		if not all_problems:
			return problems
	if squares < 1:
		problems.append("no open calm zone is %d blocks square" % Tuning.CALM_ZONE_BLOCKS)
		if not all_problems:
			return problems

	# The arcs are planned for the whole run, so the end of it can be checked here rather
	# than hoped for. A run that requisitions its way to nothing is unwinnable, not hard.
	var lasting := 0
	for block: Vector2i in map.blocks_with_plans():
		if map.plan_of(block).stays_calm():
			lasting += 1
	if lasting < MIN_CALM_BLOCKS_AT_END:
		problems.append("only %d blocks stay calm for the whole run, need %d" % [
			lasting, MIN_CALM_BLOCKS_AT_END])
		if not all_problems:
			return problems

	# Day 12's task is the swing in one park, forced open that day whatever its arc has reached;
	# a city with no park has no swing to send her to.
	if ResistanceSteps.swing_day() > 0 and swing_park(map).x < 0:
		problems.append("no park with a playground for day 12's swing")
		if not all_problems:
			return problems

	# The two sweeps of the map come last, and the order is the whole reason this is affordable:
	# `generate` calls it on every attempt and about a third of them fail, so a rejection that
	# can be seen by counting calm blocks must not first walk eleven thousand tiles twice.
	# Which reason comes back when several are true changes; whether a map is accepted does not.
	var reached := map.reach_count(map.walk_field(map.home_tile_rect().position))
	if reached != map.count_standable():
		problems.append("%d of %d walkable tiles are cut off from the home" % [
			map.count_standable() - reached, map.count_standable()])
		if not all_problems:
			return problems

	var calm_distance := map.home_to_nearest_calm()
	var least_walk := _min_home_to_park_tiles(map.lattice())
	if calm_distance < least_walk:
		problems.append("home is only %d tiles from calm ground, need %d" % [
			calm_distance, least_walk])
		if not all_problems:
			return problems

	# The hard blockers' own condition. They are the only thing in generation that
	# takes a street out of the lattice for a reason of its own, and the placement gate is what
	# stops one cutting the calm off — so this is the same guarantee asked a second time, by
	# something that did not place it. A gate is a promise about each candidate; this is a
	# statement about the city that came out, and the two are only the same while the gate is
	# right. `route_count` is capped at one here because reachability is the floor that must never
	# fail; the two-routes half is a property of the day and lives in `ClosurePlanner`.
	var home := ClosurePlanner.home_street(map)
	if not home:
		problems.append("the front door does not open onto a street")
		return problems
	for area in ClosurePlanner.calm_areas(map):
		if map.street_network().route_count(home, area.access, map.blocked_segments(), 1) < 1:
			problems.append("calm area %s cannot be reached from the home street" % area.block)
			if not all_problems:
				return problems

	# The power station, asked of the city that came out rather than trusted to the placement that
	# made it — the same second opinion the calm gets above. Its absence is the one failure the
	# placement can end with, since every clause is a refusal of a candidate rather than a repair.
	var station := _power_station_problem(map)
	if station != "":
		problems.append(station)
		if not all_problems:
			return problems

	# The tutorial's ground, asked of the city that came out as the calm and the station are: a
	# placement rule is a promise about each candidate, and this is a statement about the whole.
	var tutorial := _tutorial_ground_problem(map)
	if tutorial != "":
		problems.append(tutorial)

	return problems

## Why the city's tutorial ground does not hold, or "" when it does (or when the map was generated
## without one): every marked street is a real street still standing and ordinary along the whole
## of it; every junction box either walk passes, and both park streets' far ones, is unpaved on both
## its corridors; every claimed block is a single plain residential block, with no calm ground or
## square in it; each walk's park stands where calm ground may go and is a single-block park with a
## playground; each walk's route is read off the map; and from the doorstep's street a calm area is
## reached that is not the walk's park, with the walk's kept ground out and, for day 2's walk, day 1's
## park taken as closed and not counted, since on day 2 it is spoiled and off the tree. See
## `TutorialGround`.
static func _tutorial_ground_problem(map: CityMap) -> String:
	var ground := map.tutorial_ground()
	if not ground:
		return ""
	for key in ground.marked_streets():
		var segment := map.street_network().by_key(key)
		if not segment or not map.has_street(key):
			return "the tutorial's street %s is not a street of the city" % [key]
		# The whole of the street, not its middle: a precinct's paving may reach in from one end.
		for tile in map.rect_tiles(segment.tile_rect()):
			if map.street_kind_at(not segment.horizontal, tile) != GameEnums.StreetKind.ORDINARY:
				return "the tutorial's street %s is not an ordinary street at %s" % [key, tile]
	for block in ground.plain_blocks():
		if map.lot_blocks(block) != Rect2i(block, Vector2i.ONE) \
				or map.starting_purpose(block) != GameEnums.BlockPurpose.RESIDENTIAL:
			return "the tutorial's block %s is not plain residential" % [block]
	var names: Array[String] = ["first", "second"]
	var walks := ground.walks()
	for index in walks.size():
		var problem := _tutorial_walk_problem(map, walks[index])
		if problem != "":
			return "the tutorial's %s walk: %s" % [names[index], problem]
	return ""

## Why one walk of the tutorial's ground does not hold, or "" when it does: its junction boxes and
## its park street's far one unpaved, its park a one-block park with a playground where calm ground
## may go, its route read off the map, and a calm area other than its park reached with its kept
## ground out (`TutorialRoute.reaches_a_second_area()`). See `_tutorial_ground_problem`.
static func _tutorial_walk_problem(map: CityMap, walk: TutorialGround.Walk) -> String:
	# Every junction box the walk passes, on both of the corridors that cross in it: paving on
	# either one stands a row of posts across the carriageway.
	var boxes: Array[Vector2i] = walk.junctions()
	boxes.append(walk.park_street_far_junction())
	for junction in boxes:
		var box := map.lattice().box_rect(junction)
		for tile in map.rect_tiles(box):
			if not map.is_driveable_at(true, tile):
				return "its junction %s is paved at %s" % [junction, tile]
	var park := walk.park_block()
	if not _calm_may_sit_here(Rect2i(park, Vector2i.ONE), map):
		return "its park %s stands where calm ground may not" % [park]
	var layout := map.layout_of(park)
	if map.lot_blocks(park) != Rect2i(park, Vector2i.ONE) \
			or map.starting_purpose(park) != GameEnums.BlockPurpose.PARK \
			or not layout or not layout.has_playground():
		return "its park %s is not a one-block park with a playground" % [park]
	var route := TutorialRoute.on(map, walk)
	if not route:
		return "its route has a street or a park missing, or no doorstep to start from"
	if not route.reaches_a_second_area():
		return "no other calm area is reached from the doorstep with its ground out"
	return ""

## Why the city's power station breaks its guarantee, or "" when it keeps it: one of the big
## buildings, two blocks wide, its door on a real street at the distance floor, and that street's
## ground in a region other than the home's. See `_place_power_station`.
static func _power_station_problem(map: CityMap) -> String:
	if not map.has_power_station():
		return "no power station was placed"
	if not map.big_building_pairs().has(map.power_station_blocks()) or map.power_station_blocks().size != Vector2i(2, 1):
		return "the power station %s is not a two-block-wide landmark" % map.power_station_blocks()
	var street := map.power_station_door_street()
	if not street or not map.has_street(street.key()):
		return "the power station's door does not open onto a street"
	# A segment key names the block it runs along the north edge of, so the block the door is on —
	# the one the street runs along the south edge of — is one step north of it.
	var door_block := Vector2i(street.key().x, street.key().y - 1)
	if _blocks_from_home(door_block) < POWER_STATION_MIN_BLOCKS_FROM_HOME:
		return "the power station's door is %d blocks from the home, need %d" % [
			_blocks_from_home(door_block), POWER_STATION_MIN_BLOCKS_FROM_HOME]
	if RegionPlanner.ground_region_of(map, street) == RegionPlanner.home_region(map):
		return "the power station's door is in the home's region"
	return ""
