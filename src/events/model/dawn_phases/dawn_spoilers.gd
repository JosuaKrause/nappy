class_name DawnSpoilers
extends DawnPhase
## **The park spoilers' dawn phase.**
##
## Puts something on a calm area she has already settled in this act.
##
## Not because repetition is boring, but because **the game's only verb stops being a decision on
## day two**: a player who finds a good park on day 1 has no question left to answer, and route
## planning is the whole game. It is the same problem as a calm area being a lap rather than a
## route, one scale up: that one is about the destination, this is about *which* destination.
##
## **And the day's route tree plans around the same area** (`ClosurePlanner.calm_to_shut()`, checked
## before it is accepted the way a street closure is): the tree neither grows a branch to a used area
## it can spare nor routes through it, so a spoiler standing here is never somewhere the tree was
## going to send her regardless. *(PLAYTEST-140, statement 8: "a used park is shut by the events
## placed in it, as before... and no route of the day goes through it".)*
##
## **One used area, at most once a run, is fenced instead** — `CityMap.fenced_park_block()`, the first used
## area whose exclusion the guarantees allow on a day in act III or later (`Tuning.ACT_START_DAYS`),
## fenced for the rest of that act and never chosen again. *(PLAYTEST-140: "doing it for one park,
## sure, more towards the later stages of the game once but not for regular".)* It is never in
## `map.calm_blocks_now()`, so it is skipped here by the same test that skips anywhere no longer calm —
## its fence is the whole of what it shows, and a spoiler behind it would be noise on the pavement
## beside a park nobody can enter.
##
## **A spoiler is asked her line and a way across the street** like any row that counts against a line
## (`DawnContext.keeps_the_routes()`, inbox #2139 in curly-bison): where it would take the last of either at a
## junction her routes cross it stands on the nearest tile of its cell that does not, and a cell with no such tile
## stands without one.
##
## **And in a park it keeps off what stands there** (`ParkGroundRule`, the rule everything a day stands in a park is asked): it
## leaves her way past every bench, and no tree hides it. Where the trees hide every tile its cell has, it stands on the one that
## hides it least, and where only benches stand in the way of all of them, on the nearest ground of the park outside the cell
## (`_stand_beside_its_cell()`), since a used park is shut by what is seen and heard in it.
##
## Three things keep it from being a punishment for playing well, and all three are load-bearing:
##
## - **It spoils with events, not by taking the ground away.** The park is still there, still
##   calm ground, still walkable. Things are standing in it, and she can see that from
##   the street and decide. An event that could seal or end the day is never chosen for this.
## - **One area is kept clean by construction** (`DawnCalmKeptClean`): the spoilers pass over it and
##   its ground joins what nothing may reach, so the day it creates is still winnable and the
##   alternative is still real rather than nominal.
## - **They are ordinary events, placed like any other.** They have no count of their own
##   and are drawn from the same day's pool, so day 2 is not "day 1 plus a punishment", it is a day
##   whose noise happens to be somewhere she was counting on.
##
## **It has to cover the ground, not stand in it**, and one event does not.
##
## What denies calm ground is holding the meter above `EXCITEMENT_CALM_THRESHOLD` against
## `CALM_ZONE_DENIAL_RATE`, 7.7/s — so a busker at intensity 19.3 has a *useful* radius of
## 157px whatever his 190px reach says, in a lot 928px by 1008. That is a small share of one, and a
## day that rolls one spoiler for the block she used is still a day she settles in that same block.
## **The rate is fixed and the intensity is not**, so raising a row's intensity is the one thing
## that widens this: the busker's own reach grew by half when it was raised to clear the ground it
## stands on.
##
## So a spoiler is a **crowd**: one thing per cell of a grid laid over the calm ground, sized from
## what each of them can actually deny, capped by `SPOILERS_TO_DENY_A_PARK`. Each cell rolls its own
## def rather than repeating one — the fiction is that a park which is busy today is busy with
## several different things, and nine copies of one sprite in a field read as a duplicate, which is
## exactly what the spacing rule at `StreetInvalidation.room_around` prevents everywhere else.
##
## **Every area she has used this act, not just last night.** One night's memory makes day 2 a fresh
## decision and day 3 the same decision as day 1; an act's memory is what turns *find a different
## park* into *find your way around the city*. The city forgets at the act boundary, which is the
## only good news a run ever gets.
##
## One is always left alone whatever the memory says: the guarantee that a day is winnable outranks
## the guarantee that it is a fresh decision, and `MIN_CALM_BLOCKS` is sized so that the two do not
## have to fight — an act's worth of days plus one in reserve.
##
## Silent for anywhere she did not settle, that is no longer calm, or that is `CityMap.fenced_park_block()`
## today — the last because it is left out of `map.calm_blocks_now()`, and said again here so the reason
## is next to the loop. A merely-`shut_calm` area is not skipped: it is still calm ground, and this
## is exactly what stands in it.
##
## **One thing more stands in sight of a park she is to see spoiled** (`DawnContext.seen_from()`: the
## remembered park of day 2's tutorial route, seen from the junction box at its corner as she
## arrives): the grid of a one-block park asks one to four things, and the nearest can stand out of
## view of the far side of that box, so the lawn she remembers would not read as spoiled where she
## walks. The extra spoiler is rolled from the same pool on the same stream after the grid's rolls,
## so the grid is the grid it would be without it, and it stands on the open tile of the park nearest
## the box that the day's routes allow (`_stand_one_in_sight()`). It is left out where a spoiler of
## the grid already stands within `SIGHT_STRIP` of that tile.
##
## Model: no node.

## The rate a source has to beat before it is counted as denying the calm ground near it —
## `_denial_radius()`, and `EventCatalogue`'s own reasoning for the one ambient row
## that stands in a park.
##
## **Its own number rather than the calm ground's live decay, and the decoupling is the point.**
## Read off the decay, every rise in the walking rate would quietly admit louder rows beside parks:
## the pram settling faster is a statement about the pram, and *which events may stand next to a
## park* is a statement about the parks. Tying the two put the second decision inside the first,
## where nobody making it would see it.
const CALM_ZONE_DENIAL_RATE := 7.7
## The widest body an event may have and still be allowed to stand on calm ground.
##
## A spoiler has to make the park loud rather than take the ground away. **Refusing *anything* with
## a body is the reading to avoid**: once every stationary row is solid, a person is 18px across and
## that rule empties the pool, so nothing can be put in a park at all.
##
## So it is stated as what it means. A body you can walk around does not close a lot 928px by 1008; one you
## have to route around does. Sized to sit above a person and well under `construction`, which is
## exactly the thing it is there to keep out.
const OBSTRUCTION_A_PARK_CAN_HOLD := 16.0
## The most things the day will put in the park she used yesterday.
##
## **One spoiler is three percent of a four-block calm zone** — see `_denial_radius()`
## for the arithmetic — so a single event does not spoil a park, it stands in one. A cap rather than
## a target: the grid asks for as many as it takes to cover the ground and this is where it stops
## asking, because the events come from the day's own pool and a park with a dozen things in it is
## not a spoiled park, it is a different kind of city.
##
## Nine is a 3x3 grid, and it is measured: over twenty lots and five seeds it denies **99%** of a
## four-block calm zone and 91% of a one-block courtyard, against 8-12% for the same lot on an
## ordinary day. A 3x2 grid leaves 15% of the biggest zones standing, which is a hundred tiles of
## usable park — enough to settle in, so the spoiling would not have happened.
##
## A small lot never asks for nine: the grid is sized from what one of them actually denies, so a
## 46-tile courtyard takes one or two and this cap is never reached. What it costs is a day with
## nine more events in it, all of them inside the one lot she is being asked not to use.
const SPOILERS_TO_DENY_A_PARK := 9
## The phase's stream salt off the day's seed (`DawnContext.stream()`).
const SALT := 3
## How near, in tiles, a spoiler of the grid has to stand to the tile of a park nearest the ground she
## is to see it from for the park to count as spoiled in sight (`_stand_one_in_sight()`): a thing
## standing in the corner strip beside her is seen from the box, and a thing four tiles in is not
## seen from the far side of it.
const SIGHT_STRIP := 2.0

## Overrides DawnPhase.run.
func run(context: DawnContext) -> void:
	var calm := context.calm()
	var rng := context.stream(SALT)
	var blocks := calm.blocks()
	var spoilable := blocks.size() - 1
	for block in calm.used():
		if spoilable <= 0:
			return
		if block.x >= 0 and block in blocks and block != context.kept_clean():
			spoilable -= 1
			_spoil_one_park(context, rng, block)

## Spoils the calm area `block`: one spoiler a cell of its grid, each rolled on `rng`.
static func _spoil_one_park(context: DawnContext, rng: RandomNumberGenerator,
		block: Vector2i) -> void:
	var map := context.map()
	var events := context.events()
	var calm := context.calm()
	var lot := calm.rect_of(block)
	# Open ground only: not a closed street, and not a quiet square's statue or fountain, whose
	# footing is solid all run (`CityMap.is_open()` asks both), so no spoiler stands inside one.
	var open: Array[Vector2i] = []
	for tile in map.rect_tiles(lot):
		if map.is_open(tile):
			open.append(tile)
	if open.is_empty():
		return

	var ground := calm.ground_of(block)
	var pool := _things_to_put_in_a_park(context.rows(), context.day(), ground, context.heat())
	if pool.is_empty():
		return

	var placed: Array[String] = []
	var standing: Array[Vector2i] = []
	var cells := _spoiling_grid(ground, pool)
	var park_ground := ParkGroundRule.new(map)
	var is_a_park := park_ground.is_a_parks(open[0])
	for cell in cells:
		var def := _pick_by_what_it_denies(pool, rng)
		# What stands in a park leaves a cell few tiles, and they may be the ones beside a neighbor's.
		var free := _apart_from(standing, open, map) if is_a_park else open
		var offers := park_ground.best_first(def, free)
		var plan := _stand_in_its_cell(def, cell, cells, offers, context)
		if plan == null and is_a_park and _beside_the_routes(def, cell, cells, open, context) != null:
			plan = _stand_beside_its_cell(def, cell, offers, context)
		if plan == null:
			continue
		events.add(plan)
		placed.append(def.id())
		standing.append(map.world_to_tile(plan.placed_at()))
	var in_sight := _stand_one_in_sight(context, rng, context.seen_from(block), pool, open, standing, park_ground)
	if in_sight != null:
		events.add(in_sight)
	if placed.is_empty() and in_sight == null:
		return
	var line := ""
	if not placed.is_empty():
		line = "%s " % ", ".join(placed)
	line += "in the park she used yesterday, %s" % RunTrace.tile(block)
	if in_sight != null:
		line += ", %s at %s in sight of the way on" % [in_sight.row_id(),
				RunTrace.tile(map.world_to_tile(in_sight.placed_at()))]
	context.note("roll", line)

## **One spoiler on the open tile of the park nearest `seen_from` that leaves the day's routes their
## ground** (`DawnContext.keeps_the_routes()`), rolled from `pool` on `rng`, or null: where `seen_from`
## is empty (every park but the remembered one), where a spoiler of the grid already stands within
## `SIGHT_STRIP` of the park's nearest tile (`standing`, the tiles the grid's spoilers stand on), or
## where no tile of the park allows its body. Where the rolled one finds no tile within `SIGHT_STRIP` of the
## nearest, the narrowest row of `pool` that does, and that no tree hides there, stands there instead. Nothing is rolled in the first two cases, so a park
## that is not seen from anywhere rolls exactly what it did. Tiles are asked nearest first, ties by
## row and then column, so the body is checked before it is accepted and nothing is repaired after.
static func _stand_one_in_sight(context: DawnContext, rng: RandomNumberGenerator,
		seen_from: Array[Vector2i], pool: Array[EventDef], open: Array[Vector2i],
		standing: Array[Vector2i], park_ground: ParkGroundRule) -> EventPlan:
	if seen_from.is_empty():
		return null
	var nearness := {}
	for tile in open:
		var nearest := INF
		for from in seen_from:
			nearest = minf(nearest, Vector2(tile - from).length_squared())
		nearness[tile] = nearest
	var order := open.duplicate()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if nearness[a] != nearness[b]:
			return nearness[a] < nearness[b]
		return a.y < b.y if a.y != b.y else a.x < b.x)
	var edge: Vector2i = order[0]
	for tile in standing:
		if Vector2(tile - edge).length() <= SIGHT_STRIP:
			return null
	var def := _pick_by_what_it_denies(pool, rng)
	var map := context.map()
	var in_order: Array[Vector2i] = []
	in_order.assign(order)
	var rolled: EventPlan = null
	for offered: Array[Vector2i] in park_ground.best_first(def, in_order):
		rolled = _first_that_stands(def, offered, context)
		if rolled != null:
			break
	if rolled != null and Vector2(map.world_to_tile(rolled.placed_at()) - edge).length() <= SIGHT_STRIP:
		return rolled
	# A bench or a tree near the edge can keep the rolled one out of sight of the way on: something narrower stands there then.
	var in_the_strip: Array[Vector2i] = []
	in_the_strip.assign(in_order.filter(func(tile: Vector2i) -> bool: return Vector2(tile - edge).length() <= SIGHT_STRIP))
	var narrowest_first := pool.duplicate()
	narrowest_first.sort_custom(func(a: EventDef, b: EventDef) -> bool:
		if a.obstructs_within() != b.obstructs_within():
			return a.obstructs_within() < b.obstructs_within()
		return a.id() < b.id())
	for other: EventDef in narrowest_first:
		var unhidden: Array[Vector2i] = park_ground.best_first(other, in_the_strip)[0]
		var plan := _first_that_stands(other, unhidden, context)
		if plan != null:
			return plan
	return rolled

## `def` on the first of `tiles` that leaves the day's routes their ground, or null.
static func _first_that_stands(def: EventDef, tiles: Array[Vector2i], context: DawnContext) -> EventPlan:
	for tile in tiles:
		var plan := EventPlan.new(def, context.map().tile_to_world(tile))
		if context.keeps_the_routes(plan):
			return plan
	return null

## **`def` stood for `cell` on the tile nearest its middle, of the first of `offers` that has one in the cell** (the lists of
## `ParkGroundRule.best_first()`), or null where no tile of any allows it. Snapped to an open tile of the lot, so nothing lands on a
## closed street or outside the calm ground the cell was measured from; a tile of another cell is taken only on ground that is no
## park, which has one list.
##
## **A body on a tile a route runs along stands beside the route instead, in its own cell**
## (`_beside_the_routes()`): the park is shut by what is placed in it (PLAYTEST-140 8), so a cell keeps its spoiler where
## any tile of it allows one; where none does (the two line questions also refuse a tile that takes
## her line or the last way across the street, inbox #2139 in curly-bison) the cell stands without.
static func _stand_in_its_cell(def: EventDef, cell: Vector2, cells: Array[Vector2], offers: Array[Array],
		context: DawnContext) -> EventPlan:
	var map := context.map()
	for offered: Array[Vector2i] in offers:
		if offered.is_empty():
			continue
		var at := map.tile_to_world(_nearest_of(offered, map.world_to_tile(cell)))
		if offers.size() == 1 or _is_nearest_to(cell, at, cells):
			var plan := EventPlan.new(def, at)
			if context.keeps_the_routes(plan):
				return plan
		var beside := _beside_the_routes(def, cell, cells, offered, context)
		if beside != null:
			return beside
	return null

## **`def` stood for a `cell` that what stands in the park leaves no tile**: on the tile of the park nearest its middle, of the first
## of `offers` that has one, that leaves the day's routes their ground, or null.
static func _stand_beside_its_cell(def: EventDef, cell: Vector2, offers: Array[Array], context: DawnContext) -> EventPlan:
	for offered: Array[Vector2i] in offers:
		var plan := _first_that_stands(def, _nearest_first(offered, context.map().world_to_tile(cell)), context)
		if plan != null:
			return plan
	return null

## Those of `tiles` that are `EventScheduler.EVENT_SPACING_ANY` or more from the spoilers on `standing`.
static func _apart_from(standing: Array[Vector2i], tiles: Array[Vector2i], map: CityMap) -> Array[Vector2i]:
	var apart: Array[Vector2i] = []
	apart.assign(tiles.filter(func(tile: Vector2i) -> bool: return standing.all(func(other: Vector2i) -> bool:
		return map.tile_to_world(tile).distance_to(map.tile_to_world(other)) >= EventScheduler.EVENT_SPACING_ANY)))
	return apart

## `tiles`, those nearest `centre` first, and the same order on every run: ties go by row, then column.
static func _nearest_first(tiles: Array[Vector2i], centre: Vector2i) -> Array[Vector2i]:
	var order: Array[Vector2i] = tiles.duplicate()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var to_a := (a - centre).length_squared()
		var to_b := (b - centre).length_squared()
		if to_a != to_b:
			return to_a < to_b
		return a.y < b.y if a.y != b.y else a.x < b.x)
	return order

## **`def` stood on the open tile of `cell`'s own ground nearest its centre that leaves the day's
## routes their ground** (`DawnContext.keeps_the_routes()`), or null where every tile of the cell
## is refused. A spoiler whose first tile puts its body on a route stands beside the route rather
## than not at all, since a used park the day could not shut is shut by its spoilers alone
## (PLAYTEST-140 8: "a used park is shut by the events placed in it, as before"). The tiles are
## asked in order of distance from the cell's centre, so the body is checked before it is
## accepted and nothing is repaired after. A tile is the cell's own when no other cell of the grid
## (`cells`) has a centre nearer it, which keeps the spoilers spread as the grid spreads them. A
## route is a chain of cells two or three tiles wide and a grid cell is several times wider, so only a park the
## routes fill leaves a cell no such tile.
static func _beside_the_routes(def: EventDef, cell: Vector2, cells: Array[Vector2],
		open: Array[Vector2i], context: DawnContext) -> EventPlan:
	var map := context.map()
	for tile in _nearest_first(open, map.world_to_tile(cell)):
		var at := map.tile_to_world(tile)
		if not _is_nearest_to(cell, at, cells):
			continue
		var plan := EventPlan.new(def, at)
		if context.keeps_the_routes(plan):
			return plan
	return null

## Whether no point of `cells` is nearer `at` than `cell` is.
static func _is_nearest_to(cell: Vector2, at: Vector2, cells: Array[Vector2]) -> bool:
	var own := at.distance_squared_to(cell)
	for other in cells:
		if at.distance_squared_to(other) < own:
			return false
	return true

## Rolls one of the pool, weighted by how much ground it can actually take.
##
## Everywhere else in the scheduler a def's `weight` is how *common* it is, which is a statement
## about a city. Here the job is covering a lot, and what a row denies goes as the square of its
## reach — a busker covers several times the ground a market stall does — so the roll is by area
## as well as by weight, and the quiet rows become the garnish on a spoiled park rather than half
## of it. It stays a roll rather than becoming "always the
## loudest" for the reason the mix exists at all: a park that is busy today is busy with several
## different things, and one repeated sprite reads as a duplicated sprite.
static func _pick_by_what_it_denies(defs: Array[EventDef], rng: RandomNumberGenerator) -> EventDef:
	var weights: Array[float] = []
	var total := 0.0
	for def in defs:
		var reach := _denial_radius(def)
		var weight := def.drawn_as_often() * reach * reach
		weights.append(weight)
		total += weight
	var roll := rng.randf() * total
	for i in defs.size():
		roll -= weights[i]
		if roll <= 0.0:
			return defs[i]
	return defs[defs.size() - 1]

## The points a spoiler goes at: a grid over the calm ground, spaced by what one of them denies.
##
## The spacing is the **average** denial radius of the pool rather than any one row's, because which
## def lands in which cell is a roll and the grid has to be laid out before the rolls happen.
static func _spoiling_grid(ground: Rect2, pool: Array[EventDef]) -> Array[Vector2]:
	var reach := 0.0
	for def in pool:
		reach += _denial_radius(def)
	reach = maxf(reach / float(pool.size()), float(Tuning.TILE_SIZE))

	# Cells wide enough that two neighbours' fields just meet, then thinned until the cap is met:
	# a lot too big to be covered by `SPOILERS_TO_DENY_A_PARK` things is covered as evenly as that
	# many can manage rather than densely in one corner.
	var columns := maxi(1, ceili(ground.size.x / (reach * 2.0)))
	var rows := maxi(1, ceili(ground.size.y / (reach * 2.0)))
	while columns * rows > SPOILERS_TO_DENY_A_PARK:
		if columns >= rows:
			columns -= 1
		else:
			rows -= 1

	var points: Array[Vector2] = []
	for row in rows:
		for column in columns:
			points.append(ground.position + Vector2(
					ground.size.x * (column + 0.5) / float(columns),
					ground.size.y * (row + 0.5) / float(rows)))
	return points

## How far from a source calm ground stops being usable.
##
## **Not the outer radius**, which is where it stops reaching at all. Anywhere a source emits less
## than `CALM_ZONE_DENIAL_RATE` (7.7/s) is somewhere she can still settle — and for every
## act I row that is most of its own field. Getting this wrong is how one busker was ever thought
## to spoil a park.
##
## **The rate is its own constant rather than the calm ground's live decay**, because *which rows
## may stand beside a park* is a decision about the parks and not about how fast the pram settles.
## Read off the decay, every rise in the walking rate would admit louder rows here as a side
## effect of a change nobody made about parks.
##
## **The zero case is not the line rules' zero case.** `EventDef.reach_above()` answers nothing at all for a
## row quieter than the rate it is asked about, which is right there — ground a walk nets the meter
## down in is not denied — and wrong here: a source she is standing on top of keeps her awake
## whatever its rate does further out, so the floor is its own core radius (`core_within()`, the field's inner radius).
static func _denial_radius(def: EventDef) -> float:
	return maxf(def.core_within(), def.reach_above(CALM_ZONE_DENIAL_RATE))

## The tile of `tiles` nearest `to`.
static func _nearest_of(tiles: Array[Vector2i], to: Vector2i) -> Vector2i:
	var best := tiles[0]
	var best_distance := INF
	for tile in tiles:
		var distance := Vector2(tile - to).length_squared()
		if distance < best_distance:
			best_distance = distance
			best = tile
	return best

## The things that may be put in the park she used yesterday.
##
## Deliberately narrow: nothing lethal, nothing that closes the ground, nothing mobile. A spoiled
## park has to be a park she can *see* is spoiled and walk away from — a firefight sitting in it
## would be a punishment for having settled there, and a barricade would be the ground taken
## away rather than made noisy, which is the thing this rule promises not to do.
##
## **The body test is a width, not `obstructs_within() > 0`.** Once everything that stands still has a
## body the two stop meaning the same thing: a busker is 18px across in a lot 928px wide, so he is
## loud and he is walked around, which is the whole job. `OBSTRUCTION_A_PARK_CAN_HOLD` is where that
## stops being true.
##
## **And the allowance depends on the ground.** A body that is nothing in a four-block calm zone is
## a wall across a four-tile courtyard, and a fixed number cannot be both — so it is a sixteenth of
## the shortest side of the calm ground, floored at that constant. That is what lets a market take
## over a whole park and keeps it out of a back yard.
##
## **And it has to stay where it was put.** A row handed to her walk
## (`EventDef.is_handed_to_her_walk()`, the sidewalk `poster_crew`) stands where her walk sites it,
## never where the dawn would put it, so a park it was meant to spoil would stand empty, against
## PLAYTEST-140 8 (a used park is shut by the events placed in it). None is offered.
static func _things_to_put_in_a_park(rows: EventCatalogue, day: int, ground: Rect2,
		heat: int = 0) -> Array[EventDef]:
	var allowed := maxf(OBSTRUCTION_A_PARK_CAN_HOLD,
			minf(ground.size.x, ground.size.y) / 16.0)
	var suitable: Array[EventDef] = []
	for def in rows.of_kind(GameEnums.EventKind.RECURRING, day, heat):
		if def.ends_the_day() or def.moves():
			continue
		if def.obstructs_within() > allowed:
			continue
		if def.spawn_mode_on(day) != EventDef.SpawnMode.MAP:
			continue
		if def.is_handed_to_her_walk():
			continue
		suitable.append(def)
	return suitable
