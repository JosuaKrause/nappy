class_name DawnAmbient
extends DawnPhase
## **The ambient rows' dawn phase**, the first of the city's fixed parts (the design's "the
## city's fixed parts have phases of their own", `docs/EVENTS.md`, "The three views and the
## placement order"): every ambient row of the day stands where its source is. Nothing is rolled
## into a bag; each source says where its row stands:
##
## - `EventDef.AmbientSource.PLAYGROUND`: one plan for each playground, at the playground's middle.
## - `EventDef.AmbientSource.PARK_LAWN`: one plan in each park she has not settled in this act
##   (`CalmAreas.used()`), on a lawn tile chosen on this phase's own stream (`_on_the_lawns()`).
##
## **A plan whose field would reach inside a door's clear ground is not made**
## (`DoorClearanceRule.clear_of_the_doors()`, what nothing the dawn places may do): a playground stands
## where the map put it and a door where the day's tree did, so the two meet on some days.
##
## **A part that takes its ground is recorded on the location holding it**
## (`DawnContext.hold_fixed_part()`), so the draw passes over it. One that takes none
## (`EventDef.takes_its_ground()`: no body, nothing charged, the squirrels) is held on nothing: it
## closes no ground and prices none, so keeping the draw off its location would move every
## placement round it for nothing. Model: no node.

## This phase's stream salt off the day's seed (`DawnContext.stream()`), one no other phase uses.
const SALT := 9

## **How far inside every edge of a park's calm ground a group of squirrels stands**, in tiles
## (`CalmAreas.rect_of()`). It is what keeps every other placement where it was: the day's ground
## refuses any candidate within `EventScheduler.EVENT_SPACING_ANY` (64px) of a plan it is judged
## among, and a group's middle three tiles in (112px from the edge at the tile's centre) puts that
## whole disc inside the calm ground the unused-calm rule already refuses to every row, so a
## group refuses nothing that was not refused. **The park the opening shot shows, on the days it plays
## one (`DaySpec.opens_on_a_shot()`), takes the least inset that still keeps the disc inside when its
## lawn is all inside the deeper tiles** (a small park's middle is its playground),
## `SQUIRRELS_LEAST_INSET_TILES`: a group two tiles in stands 80px from the edge at the tile's
## centre, the disc's 64px inside it, so the guarantee of the calm ground holds, and the park the
## player is shown has its group *(inbox #2088 in freckled-owl)*. Every other park keeps the inset of
## three, and has none where it has no lawn that far in.
const SQUIRRELS_INSET_TILES := 3
## The least inset a group stands at in the park the opening shot shows: the smallest whole number of
## tiles that keeps its 64px disc inside the calm ground (two tiles and half of one, 80px, is more
## than 64px; one and a half, 48px, is not).
const SQUIRRELS_LEAST_INSET_TILES := 2

## Overrides DawnPhase.run.
func run(context: DawnContext) -> void:
	var planned := _plans(context)
	context.events().add_all(planned)
	for part in planned:
		if part.row().takes_its_ground():
			context.hold_fixed_part(part)

## The day's ambient plans, one for each source of each ambient row.
static func _plans(context: DawnContext) -> Array[EventPlan]:
	var map := context.map()
	var planned: Array[EventPlan] = []
	for def in context.catalogue_rows(GameEnums.EventKind.AMBIENT):
		match def.ambient_source():
			EventDef.AmbientSource.PLAYGROUND:
				for rect in map.playground_rects():
					planned.append(EventPlan.new(def, map.tile_rect_to_world(rect).get_center()))
			EventDef.AmbientSource.PARK_LAWN:
				planned.append_array(_on_the_lawns(def, context))
			_:
				pass
	var clear: Array[EventPlan] = []
	for plan in planned:
		if DoorClearanceRule.clear_of_the_doors(plan.body_at(), plan.walks(), context.doors(),
				plan.field_reach()):
			clear.append(plan)
	return clear

## **One plan of `def` on the lawn of each park she has not settled in this act**, at the middle of
## a tile drawn from the park's lawn (`_lawn_of()`; the park the opening shot shows reaches deeper for
## it, `SQUIRRELS_LEAST_INSET_TILES`). **One draw for every calm area, in the order
## the areas come, used or not and lawn or not**, so where a park's group stands depends on the day
## and the park and never on which other parks she has settled in. A park with no lawn tile has
## none; a courtyard, a forest or a quiet square has no park grass, so none either.
static func _on_the_lawns(def: EventDef, context: DawnContext) -> Array[EventPlan]:
	var map := context.map()
	var calm := context.calm()
	var used := calm.used()
	var rng := context.stream(SALT)
	var planned: Array[EventPlan] = []
	var shown := context.tutorial_route() if context.spec().opens_on_a_shot() else null
	for block in calm.blocks():
		var roll := rng.randf()
		if used.has(block):
			continue
		var least := SQUIRRELS_LEAST_INSET_TILES if shown != null and shown.park_block() == block \
				else SQUIRRELS_INSET_TILES
		var lawn := _lawn_of(map, calm.rect_of(block), least)
		if lawn.is_empty():
			continue
		var off_the_things := _off_the_parks_things(lawn, map, block)
		var plan := _standing(def, map, off_the_things, roll)
		if _takes_every_bench(plan, map.park_furniture(block)):
			for offered: Array[Vector2i] in [off_the_things, lawn]:
				var leaving: Array[Vector2i] = []
				leaving.assign(offered.filter(func(tile: Vector2i) -> bool:
					return not _takes_every_bench(_standing(def, map, [tile] as Array[Vector2i], 0.0), map.park_furniture(block))))
				if not leaving.is_empty():
					plan = _standing(def, map, leaving, roll)
					break
		planned.append(plan)
	return planned

## `def` at the middle of the one of `tiles` that `roll`, from 0 to 1, falls on.
static func _standing(def: EventDef, map: CityMap, tiles: Array[Vector2i], roll: float) -> EventPlan:
	return EventPlan.new(def, map.tile_rect_to_world(Rect2i(tiles[mini(int(roll * tiles.size()), tiles.size() - 1)], Vector2i.ONE)).get_center())

## Whether the ground `plan`'s animals keep reaches every bench of `park`, so that nobody could sit there.
static func _takes_every_bench(plan: EventPlan, park: ParkFurniture) -> bool:
	if park == null or park.benches().is_empty():
		return false
	var kept := plan.flock_ground(EventPlan.AMBIENT_ROOM).grow(ParkFurniture.ROOM)
	return park.benches().all(func(bench: ParkFurniture.Bench) -> bool: return bench.drawn().intersects(kept))

## Those of `lawn` on the open lawn of the park at `block`, where nothing else stands (`ParkFurniture`); where none is, those no
## path runs over and nothing stands on; and all of them where there is none of those either.
static func _off_the_parks_things(lawn: Array[Vector2i], map: CityMap, block: Vector2i) -> Array[Vector2i]:
	var park := map.park_furniture(block)
	if park == null:
		return lawn
	var open: Array[Vector2i] = []
	for tile in lawn:
		if park.is_on_the_open_lawn(Rect2(map.tile_to_world(tile), Vector2.ZERO)):
			open.append(tile)
	if not open.is_empty():
		return open
	var free: Array[Vector2i] = []
	for tile in lawn:
		if park.is_free(map.tile_rect_to_world(Rect2i(tile, Vector2i.ONE))):
			free.append(tile)
	return free if not free.is_empty() else lawn

## **The tiles of `calm_ground` a group may stand on**, in the map's order: park grass that is open
## ground (`CityMap.is_open()`, which leaves out a statue's or a fountain's footing), so no
## playground, `SQUIRRELS_INSET_TILES` inside every edge of the calm ground, or where
## that leaves no grass, one tile less at a time down to `least` (the inset itself for a park with no
## fallback).
static func _lawn_of(map: CityMap, calm_ground: Rect2i, least: int) -> Array[Vector2i]:
	var inset_tiles := SQUIRRELS_INSET_TILES
	while inset_tiles >= least:
		var lawn := _lawn_inside(map, calm_ground, inset_tiles)
		if not lawn.is_empty():
			return lawn
		inset_tiles -= 1
	var none: Array[Vector2i] = []
	return none

## The open park grass at least `inset_tiles` inside every edge of `calm_ground`.
static func _lawn_inside(map: CityMap, calm_ground: Rect2i, inset_tiles: int) -> Array[Vector2i]:
	var lawn: Array[Vector2i] = []
	var inset := calm_ground.grow(-inset_tiles)
	if inset.size.x <= 0 or inset.size.y <= 0:
		return lawn
	for tile in map.rect_tiles(inset):
		if map.tile_at(tile) == GameEnums.TileType.PARK and map.is_open(tile):
			lawn.append(tile)
	return lawn
