class_name CityMap
extends WorldMap
## The generated city as data: a tile grid plus the derived features the renderer, the
## event scheduler and the tests all need. No nodes, no drawing — so it can be generated
## and validated headlessly across hundreds of seeds.
##
## Where its streets and blocks lie is its `StreetLattice`'s (`lattice()`), handed to it when it is
## made: how wide a street of each direction is, which street a tile is in and where across it.
##
## **The city's `WorldMap`**: the line walk, the wall's depth, the blocked record (the
## base's) and the tile conversions are the interface's; this map answers for its own ground
## (`_ground_lets()`, `_open()`) and for the streets (`pavement_inward()`, `corridor_offsets()`, ...).

## Distance between adjacent bollards' centres across a precinct's mouth, in px. The row shuts the
## carriageway band to her *(2026-10-10, the player, azure-puffin: "it will make the middle of the
## road impassable when going from street to pedestrian road. that's okay. this is intended")*, so
## every gap has to be narrower than her body alone: her circle is 28px across (14px radius) at
## whatever facing, so a gap of 28px or more lets her through sideways-on, and the pram circle
## only makes that harder. 14px less two posts' 4.8px radii leaves a 4.4px slit, and puts seven
## posts on a 96px band, 6px in from either edge, and ten on one of 128, 1px in. The pavements either side of the band stay
## open. Open to overturn; `tests/test_bollards.gd` holds the walks.
const BOLLARD_SPACING := 14.0

var _tiles: PackedByteArray
## A recipe keeps its construction witness for global placement checks. Only this declared
## rectangle is presented; the exterior is experimental ground, never a generated street.
var _recipe_bounds := Rect2i()
var _recipe_exterior := false
var _recipe_diagnostics: Array[String] = []
var _recipe_closures: Array[RoadClosure] = []
var _recipe_tree_moves := {}
## Saved dawn ground and tree positions for an authored scene. Empty dawn ground means ordinary
## generated play. Repainting the authored day never replaces manual placement with block carves.
var _recipe_dawn_tiles := PackedByteArray()
var _recipe_trees: Array[Vector2i] = []
## A task scene's **stretch**: the tiles of the streets she walks, read off the recipe
## (`docs/SCENE_RECIPES.md`, "The task scenes"), one byte per tile, 1 inside it. Empty for every
## other city. While `_stretch_active` is on, every single-tile question — `tile_at()`,
## `is_street()`, `is_walkable()` — answers a tile outside it as `BUILDING`: the void, which is
## drawn as nothing and walked into by nobody, so whatever is placed while she walks stands on the
## streets the scene has. A distance measured by walking (`walk_field_from()`) and the dawn's plans
## (`witness_only()`: the route tree, the regions, the task's mark) read the explicit saved context
## underneath, with authored placements overlaid — questions such as how far day 10's neighbor
## walks home need the topology beyond the visible stretch too.
var _stretch := PackedByteArray()
## Whether the stretch is what the single-tile questions answer. On for the scene; switched off by
## `witness_only()` while a whole-city rule is stated.
var _stretch_active := false
## The recipe's own cracks, tile -> `Vector2i(level, pattern)`, which `GroundTiles` draws in a
## stretch in place of its seeded roll; a tile not listed is uncracked.
var _stretch_cracks := {}
## The recipe's buildings, lot `Rect2i` -> `{"district", "variant", "height", "condition"}`: the
## only buildings a stretch builds, each drawn as the recipe says rather than as the seed rolls it.
var _stretch_buildings := {}
## The recipe's props, `[{"kind", "at", "variant", "scale"}]`, which a stretch stands in place of
## the dressing a day's blocks and streets would roll.
var _stretch_props: Array[Dictionary] = []
## The recipe's litter, `[{"at", "texture"}]`, in place of `Litter.placed()`'s roll.
var _stretch_litter: Array[Dictionary] = []

func has_stretch() -> bool:
	return not _stretch.is_empty()

## Whether `tile` is one of the stretch's own tiles, whatever `_stretch_active` says.
func in_stretch(tile: Vector2i) -> bool:
	return in_bounds(tile) and _stretch[tile.y * _size.x + tile.x] == 1

## Whether `tile` is the void round a stretch: outside it while the stretch is what is shown.
func is_void(tile: Vector2i) -> bool:
	return _stretch_active and not in_stretch(tile)

## Whether `tile` is ground the stretch cut off: walkable in its saved context, void in the
## scene — the end of one of its streets rather than a wall it runs into.
func is_cut_off(tile: Vector2i) -> bool:
	return _stretch_active and in_bounds(tile) and not in_stretch(tile) \
			and _WALKABLE[_tiles[tile.y * _size.x + tile.x]] == 1

## Switches the scene's own edges off — a bounded recipe's exterior and a stretch's void — so a
## rule stated over the whole lattice reads the saved spatial context, and answers what to hand
## `restore_edges()` once it is done.
func witness_only() -> Array[bool]:
	var was: Array[bool] = [_recipe_exterior, _stretch_active]
	_recipe_exterior = false
	_stretch_active = false
	_tiles_by_type.clear()
	return was

func restore_edges(was: Array[bool]) -> void:
	_recipe_exterior = was[0]
	_stretch_active = was[1]
	_tiles_by_type.clear()
## Block coordinate -> BlockPlan. The arc each block may travel, fixed at generation.
##
## Keyed by the block that **anchors a lot**, which is not always one block: a four-block calm zone
## is a single entry whose ground covers all four of its blocks and the streets that used to run
## between them. The other three appear in `_zone_anchor` and nowhere else, so everything stated over
## `_block_plans` — how many calm areas there are, which one is least spoiled, which one she settled
## in yesterday — counts a zone once, which is what it is.
var _block_plans := {}
## Block coordinate -> BlockLayout. The carves, also fixed at generation. Anchors only, for the
## same reason as `_block_plans`: an absorbed block has no ground of its own.
var _block_layouts := {}
## What may stand in the middle of a park, by how often (`_middle_of_the_park()`).
const _PARK_MIDDLES: Array[StringName] = [&"fountain", &"fountain", &"statue", &"round_bed", &""]
## How each park asked for so far is laid out (`park_layout()`), by its block.
var _park_layouts: Dictionary = {}
## What stands in each park asked for so far (`park_furniture()`), by its block.
var _park_furniture: Dictionary = {}
## Anchor block -> the rect of *blocks* its lot spans. Only multi-block lots appear here; a
## plain block's lot is itself and is not worth a dictionary entry. See `lot_blocks()`.
var _zone_rects := {}
## Every block of a multi-block lot -> that lot's anchor, the anchor included. The inverse of
## `_zone_rects`, kept rather than searched because `block_at()` asks it per event.
var _zone_anchor := {}
## The street lattice as a graph, this city's own: every planner, placement and mover handed the
## map reads its streets here. Built with the map and never replaced; the same streets on every
## city of one lattice, since which streets there are follows from `Tuning.CITY_BLOCKS` alone and
## where they lie from the lattice (`StreetNetwork`).
var _network: StreetNetwork
## The layout of its streets and blocks, as it was handed (`lattice()`).
var _lattice: StreetLattice
## The cells the route search walks on, the lattice's bands (`route_cells()`).
var _route_cells: RouteCells
## Segment keys this city does not have at all: the streets a four-block calm zone was painted
## straight over. Fixed for the run, unlike `_closed_tiles`, and a fact about the **lattice**
## rather than about a day — the tiles are park, and the player walks on them quite happily.
##
## **`StreetNetwork` assumes a full grid and still enumerates one.** This is the set that is not
## really there, so the graph half — route counting, the invariant, the doorway exemptions — needs
## no special case and simply gets a bigger `closed` set. See `blocked_segments()`.
var _absent_segments := {}
## The streets a **hard blocker** built over, as segment key -> the tile rect that is now solid.
## A subset of `_absent_segments`, kept apart because the two are absent for opposite reasons and
## anything reasoning about *why* a street is not there has to tell them apart.
##
## A calm zone's absorbed corridor is **ground you walk over** — the tiles are park and the lattice
## losing the street is the whole point of a shortcut. A hard blocker is the reverse: the lattice
## loses the street *and the ground stops*, because one that could be walked through would not be
## one.
##
## Anything asking "can a route go this way" wants `blocked_segments()`, which is both and does not
## care. This is for the things that do: the telemetry map's legend, and any test whose sentence is
## about zones.
var _built_over := {}
## The landmarks, each as the **pair of blocks** it joins. A big building builds over the one street
## between two neighbouring blocks and leaves every other street around them alone; a type that
## closes all four is a different type and does not exist yet. See
## `CityGenerator._place_big_buildings`.
var _big_buildings: Array[Rect2i] = []

## The one big building that is the city's power station, as its pair of blocks — also in
## `_big_buildings`, which is every landmark including this one. `Rect2i()` on a map that has none,
## which `CityGenerator.validation_problems()` refuses, so only a hand-built map ever reads it
## empty. Always two blocks wide and one deep: the front door is on its long south side, the one
## face the 2.5D view draws (see `Building`). See `CityGenerator._place_power_station`.
var _power_station := Rect2i()
## The street the power station's front door opens onto, as a `StreetNetwork.Segment.key()` — the
## real street south of one of its two blocks. See `power_station_door_street()`.
var _power_station_door_key := Vector3i(-1, -1, -1)
## The pavement tiles directly in front of the power station's front door: `POWER_STATION_DOOR_TILES`
## wide, one deep, on the first sidewalk row of `_power_station_door_key`'s street. Where she stands
## to reach the door. See `power_station_door_position()`.
var _power_station_door := Rect2i()

## How wide the power station's front door is, in tiles.
const POWER_STATION_DOOR_TILES := 2

## Whether this city has its power station — false only on a map
## `CityGenerator.validation_problems()` would refuse.
func has_power_station() -> bool:
	return _power_station.size != Vector2i.ZERO

## The street the power station's front door faces, or null when there is no station.
func power_station_door_street() -> StreetNetwork.Segment:
	if not has_power_station():
		return null
	return _network.by_key(_power_station_door_key)

## The world point in front of the power station's front door: the middle of the pavement tiles
## `_power_station_door` names, which is where she stands to reach it and what an arrow aims at.
func power_station_door_position() -> Vector2:
	return tile_rect_to_world(_power_station_door).get_center()

## Whether a street is missing because something was built over it rather than because a calm zone
## painted a park across it. The question every rule about *zones* actually wants to ask, now that
## `_absent_segments` has two kinds of thing in it.
func is_hard_blocker(key: Vector3i) -> bool:
	return _built_over.has(key)

## Which of `Tuning.REGION_COUNT` regions each junction belongs to, indexed by `StreetNetwork.
## node_of()`. `-1` before generation and for a junction no real segment ever touches. Set once by
## `RegionPlanner.assign()`, called from `CityGenerator._assign_regions` after the hard blockers
## have taken their streets — fixed for the run, the way the lattice itself is. See
## `docs/CITY.md`, "Regions and the wall".
var _region_of_junction := PackedInt32Array()
## Which regions held a calm area on the morning generation decided the partition — one byte per
## region, `1` or `0`. A generation-time fact and not a per-day one: which region a calm *area* is
## in never changes, only whether today's tree can still reach it. See `RegionPlanner.
## regions_with_calm()`, and its own doc for why this no longer decides which boundary segments get
## doors — the day's tree does, unconditionally.
var _region_has_calm := PackedByteArray()

## Which end of a boundary segment the wall stands at, keyed by `StreetNetwork.Segment.key()`:
## `true` for the `a` end, `false` for `b`. Decided once at generation
## (`RegionPlanner._assign_wall_ends`) so that as few through-alleys as possible end up as
## **crossings** — see `RegionPlanner.ground_region_of()`, which reads this to say which region a
## boundary segment's whole ground belongs to. Absent for an interior segment, which has no wall
## and therefore no end to choose.
var _boundary_wall_at_a := {}

## The corridor index of the one main road, which runs north to south. `-1` before generation.
##
## One of it, and only on this axis. A spine that crosses itself is two spines; what makes a main
## road the main road is that there is nowhere else it could be.
var _main_road := -1

## Where day 1's tutorial stands, laid before anything else of the city is placed: the route's
## junctions, the park, the blocks kept plain and the marked streets. Null for a map generated
## without one, such as an authored scene's recipe city. See `TutorialGround`.
var _tutorial_ground: TutorialGround

## The precincts, as stretches rather than corridors: `(axis, corridor, first block, last block)`
## with axis 1 for north-south. Three blocks long and two of them, so a precinct is a place you
## can be told how to find rather than a kind of street. See `CityGenerator._place_precincts`.
##
## A span covers its blocks' frontages and the junctions **between** them, and its paving reaches
## the road edge of the crossroads at either end: the box's own carriageway still crosses a real
## street, so a car reaching the precinct has an ordinary T to turn at, but the box's precinct-side
## sidewalk band is paving too, which is what keeps the crossing street from painting a zebra over
## a road that stops a pavement's width later. That is where the bollards stand.
var _precinct_spans: Array[Vector4i] = []
var _building_rects: Array[Rect2i] = []
## The pieces beside her doorstep that are too shallow to hold a floor and a roof: solid ground in no building lot, a
## front yard (`front_yard_lots()`).
var _front_yard_rects: Array[Rect2i] = []
## Blocks that are calm ground *right now*. Recomputed by `repaint()`, because which ground
## is calm is the thing that changes over a run.
var _calm_blocks: Array[Vector2i] = []
## Tile rect of each playground currently in the city. A requisitioned park has none.
var _playgrounds: Array[Rect2i] = []
var _home_block := Vector2i.ZERO
var _alley_rects: Array[Rect2i] = []
var _square_rects: Array[Rect2i] = []
var _courtyard_rects: Array[Rect2i] = []
var _home_rect := Rect2i()
var _seed_used := 0
## The streets closed today, as a set of tiles. Everything else here is fixed for the run or
## derived from a block's purpose, and neither of those may move a walkable tile. A closure is one
## of the two things that change where the player may walk, which is why it is a set that is
## cleared every morning rather than an edit to `_tiles`. See `RoadClosure` and docs/CITY.md, "Road
## closures".
##
## **`_fenced_park`'s ground is in here too**, the one calm area barriers ever stand around: she
## cannot get into it, so everything that asks "is this tile open today" — the resistance's own
## siting, the catalogue's placement, the day's own reachability sums — gets the same answer about
## it a closed street already gets. **A merely-`_shut_calm` area is not**: its ground stays exactly
## as open as any other calm ground, because nothing there blocks her — see `_shut_calm`.
##
## Held on the map's blocked record, the one every mover asks through `passable()`.
var _closed_tiles: Dictionary:
	get:
		return _blocked.todays_closed_tiles()
	set(value):
		_blocked.replace_closed_tiles(value)

## Block -> the edge of its open ground (`CalmEdge`), laid when the map is finished
## (`lay_calm_edges()`) and held for the run, whatever part of itself the map shows. Empty on a map
## still being built, and once ground is written over (`restore_tiles()`, `add_stretch_tile()`)
## until the edges are laid again.
var _calm_edges := {}

## The calm areas taken off today's route tree, as the blocks that anchor them — the ones she has
## already used this act (`set_spent_calm()`) that `ClosurePlanner.calm_to_shut()` found could be
## excluded without breaking a guarantee. *(PLAYTEST-140, statement 8: "a used park is shut by the
## events placed in it, as before... and no route of the day goes through it".)* Decided by
## `repaint()`, before anything grows the day's route tree, from candidates that stay in
## `_calm_blocks` and stay walkable: **the tree simply never plans a route to or through one**, so a
## used area is a place she is not sent rather than a place she cannot reach. She is stopped by what
## `DawnSpoilers` places there, not by the ground.
##
## `_fenced_park` is the one exception, and it is in this list too (a fenced area is also off the
## tree) but carries the extra, physical closure `_closed_tiles` and `ParkClosure` give it.
var _shut_calm: Array[Vector2i] = []
## Every walkable tile of every area in `_shut_calm`, as a set — `is_shut()`, what keeps the route
## tree off all of them, `_fenced_park` included.
var _shut_tiles := {}
## The streets closed today whose road is dug up (`RoadDugUp`), by lattice key, as a set (`is_dug_up()`).
var _dug_up_streets: Dictionary[Vector3i, bool] = {}
## Every walkable tile of `_fenced_park` alone, as a set — merged into `_closed_tiles` on top of
## `_shut_tiles`'s wider reach, and kept apart from it so a plain `_shut_calm` area's ground is never
## marked closed by the same pass that fences the one area that actually is.
var _fenced_tiles := {}
## What `set_spent_calm()` handed over, waiting for the next `repaint()` to read it.
var _spent_for_the_next_repaint: Array[Vector2i] = []

## The one calm area barriers stand around today, or `Vector2i(-1, -1)` — `run.facts().fenced_park()`
## as `set_fenced_park_state()` handed it over, carried unchanged for the rest of the act it was
## chosen in, or the first area today's `_shut_calm` accepts if none has been chosen yet and today
## is act III or later. See docs/CITY.md, "Shutting a spent park".
var _fenced_park := Vector2i(-1, -1)
## The act today's active `_fenced_park` was chosen in, or 0 when none stands today.
## The run (`RunFacts`) remembers the first choice even after these daily fields return to none.
var _fenced_park_act := 0
## What `set_fenced_park_state()` handed over: what the run already remembers, and today's own
## act, both waiting for the next `repaint()` to read them.
var _fenced_park_state := Vector2i(-1, -1)
var _fenced_park_state_act := 0
var _act_for_the_next_repaint := 0

## The calm areas she has used this act (`RunCalendar.settled_this_act()`), for the **next**
## `repaint()` to shut where it can. `DayDirector.start()` hands them over just before
## `City.start_day()` repaints the city, and the repaint reads them once and forgets them: the
## escape's own repaint (`City.start_day()` under the city section's spec) comes with no handover and shuts nothing, and a
## rig that never calls this plans the day exactly as a city with no used parks. See `_shut_calm`.
func set_spent_calm(blocks: Array[Vector2i]) -> void:
	_spent_for_the_next_repaint = blocks.duplicate()

## What the run remembers about the one park barriers ever stand around this run — the block
## (`Vector2i(-1, -1)` for none yet) and the act it was fenced in — plus today's own act, all for
## the next `repaint()` to read. `DayDirector.start()` hands this over the same way it hands over
## `set_spent_calm()`, and remembers the first `_fenced_park`/`_fenced_park_act` choice after repaint.
## A choice from an earlier act prevents a new fence but does not stand physically today.
func set_fenced_park_state(existing_block: Vector2i, existing_act: int, today_act: int) -> void:
	_fenced_park_state = existing_block
	_fenced_park_state_act = existing_act
	_act_for_the_next_repaint = today_act

## Whether a tile is ground of a calm area today's route tree has been told to leave alone. See
## `_shut_calm`. Never a reason her body, or the crowd's, treats the tile any differently —
## `is_walkable()` and `is_open()` answer the same for it as for any other calm ground, unless it is
## also `_fenced_park`'s, which is `is_closed()` too.
func is_shut(tile: Vector2i) -> bool:
	return _shut_tiles.has(tile)

## Street segments a catalogue row may never be offered as ground today, and why each is held
## (`HeldStreets`). Filled by `EventManager.start_day`, before `EventScheduler.
## build_day` runs, from four sources: today's closures, every hard-sealed segment (`SealPlanner.
## plan_day`'s own `held` out-param — a soft seal is deliberately not covered, since its
## carriageway is still walkable and a café on it is the price of that route), every region wall
## and door segment (`RegionPlanner.plan_day`'s `walls` and `doors`), and every segment bordering
## the home block. See `docs/DECISIONS.md`, M100, "Events spawn inside a fully blocked street" and "Nothing
## on the home block".
##
## **Two readers, and the docstring is for both.** `RowGround.tiles_for()` refuses any
## candidate tile on a held segment, the fix this exists for. `CarStrategy.cannot_go_on()` (M110,
## "The crowd goes round a seal") wants the identical fact for the same reason a car should not
## queue across a seal it cannot see through — read it with `is_held_at()`, and the reason
## through `held_streets()`, rather than keeping a list of one's own.
var _held := HeldStreets.new()

## Today's held streets and why each is held, the one answer every reader asks. See `_held`.
func held_streets() -> HeldStreets:
	return _held

## Every write to the three per-day records above and below — the holds, the soft seals and the
## closures — bumps the base's `day_record_version()`. **One reader, and it exists because the
## record can move under something that has already read it.** `CrowdPockets` floods the day's open
## lanes once and hands the same answer to every agent for the rest of the day, and a seal planned
## — or a test standing one — after that flood would otherwise be invisible to the crowd until
## tomorrow.

## Clears today's held segments. Called once per day, before anything is added — see
## `held_streets()`.
func clear_day_holds() -> void:
	_held.clear()
	_day_record_version += 1

## Marks one segment as held for today, for `why`. See `held_streets()`.
func hold_segment(key: Vector3i, why: HeldStreets.Why) -> void:
	_held.hold(key, why)
	_day_record_version += 1

## Whether `segment` is held today. Null answers false, so a caller need not check for a real
## street first.
func _is_held(segment: StreetNetwork.Segment) -> bool:
	return segment != null and _held.has(segment.key())

## Whether the street segment a tile stands on is held today. False for a tile inside a junction
## or a block interior, where `StreetNetwork.segment_containing` names no segment at all.
func is_held_at(tile: Vector2i) -> bool:
	return _is_held(_network.segment_containing(tile))

## Whether the street segment a tile stands on is held today for a body across it — a closure, a
## region wall or a hard seal, even where the street is also held for the home block — rather than only
## for the catalogue, as a region door and the streets round the home block are
## (`HeldStreets.has_a_body_across()`). False inside a junction or a block. The turn-back bubble's way
## back asks it of a street (`WayBack`).
func is_barred_at(tile: Vector2i) -> bool:
	var segment := _network.segment_containing(tile)
	return segment != null and _held.has_a_body_across(segment.key())

## Whether a tile is inside the home block's own lot — the ground `_place_home` carves the notch
## out of. Distinct from `is_held_at`, which is about the streets *around* the block: a catalogue
## row or a resistance mark placed inside the block itself (its building interior, or an alley if
## one were ever carved there) is the other half of "nothing on the home block", `docs/DECISIONS.md`, M100's
## own words for playtest 11's reopened finding.
func is_on_home_block(tile: Vector2i) -> bool:
	return lot_rect(_home_block).has_point(tile)

## Whether `tile` lies inside one of `walled_alleys` — today's crossing alleys where the region
## wall stands rather than a door (`RegionPlan.walled_alleys()`). **A fourth refusal
## beside `is_closed()`, `is_held_at()` and `is_on_home_block()`, and the one none of those three
## can ever stand in for**: an alley is carved into a block interior, never a `StreetNetwork`
## segment, so `is_held_at()`'s `StreetNetwork.segment_containing()` answers null for every tile of
## it and the alley is invisible to it regardless of what stands at its mouths; and a region wall
## is not a `RoadClosure`, so `is_closed()` never sees it either.
##
## Whole-rect rather than a flood from the doorstep: `RegionPlanner`'s own doc says a crossing
## alley off today's tree is walled at **both** mouths at once ("an alley has two mouths and, when
## it is a crossing, both are walled"), one tile deep and spanning the alley's full width the same
## way a street door's three bodies span a carriageway (`StreetSpread.by_bands()`) — so there
## is no third opening and no tile of the rect is reachable from either street it borders. That
## makes membership in the rect itself the exact answer a reachability flood would give, without
## paying for one. See `docs/DECISIONS.md`, M100, "A blocked-off alley has no chalk mark".
func is_in_walled_alley(tile: Vector2i, walled_alleys: Array[Rect2i]) -> bool:
	for rect in walled_alleys:
		if rect.has_point(tile):
			return true
	return false

## Tiles a soft seal's own body stands on, shut to walkers only for today — the carriageway
## underneath a soft seal is untouched, so a car still drives straight through it. Deliberately
## apart from `held_streets()`: that record is about which whole *segment* no catalogue row may be
## offered, and a soft seal's own carriageway is still walkable and still open to a catalogue row,
## so it was never held there — folding this into it would shut the carriageway too. Keyed on the
## tile rather than the segment for the same reason: a soft seal takes one pavement or the other,
## never the whole street, and the thinning pass may drop one body of a pair and leave that
## pavement's tiles out of this set entirely. Filled by `SealPlanner.plan_day`, which clears and
## refills it fresh on every call, the same as the holds are cleared and refilled once a day.
func soft_sealed_tiles() -> Dictionary:
	return _blocked.todays_soft_sealed_tiles()

## Clears today's soft seals. See `soft_sealed_tiles()`.
func clear_day_soft_seals() -> void:
	soft_sealed_tiles().clear()
	_day_record_version += 1

## Marks one tile as soft-sealed to walkers for today. See `soft_sealed_tiles()`.
func seal_soft_tile(tile: Vector2i) -> void:
	soft_sealed_tiles()[tile] = true
	_day_record_version += 1

# The day's stationary solid bodies are the base's record (`WorldMap.obstructed_tiles`,
# `obstruct_tiles()`), filled by `EventManager.start_day` from the dawn's plan, by each unit of the
# day's locations as it draws (`EventStreaming.add()`) and by `EventSpawner.create` for anything
# placed later, and read by `CrowdAgent` so the crowd goes round
# a body instead of through it. A hard seal's own body and a region wall's are in it like any other:
# the hold on their segment is what turns a *car* at the last junction, since a car cannot turn round
# against a barrier, while a walker walks up to the body and turns where it stands.

## The street-tree pits today's fallen trees stand in, so the tree that fell is the one that is
## missing. The map's fixtures (`fixtures()`) are never touched: where a city's trees stand is a fact about
## the run, and which one is lying in the road is a fact about the day, so the day's answer lives
## here beside `_closed_tiles` and `soft_sealed_tiles()` rather than in the planting.
##
## **Two dictionaries because two passes write them at two different moments.**
## `ClosurePlanner.plan_day` runs inside `City.start_day`; `SealPlanner.plan_day` runs later, in
## `EventManager.start_day`. Each hands over its *whole* answer through the setter below rather
## than adding to a shared set, so neither has to clear anything, neither can accumulate yesterday's
## pits, and a rig that runs one pass without the other gets exactly the pits that pass emptied.
var _closure_tree_pits := {}
var _seal_tree_pits := {}

## Today's fallen-tree **closures**' pits, replacing whatever was there. See `_closure_tree_pits`.
func set_closure_tree_pits(tiles: Array[Vector2i]) -> void:
	_closure_tree_pits = _tile_set(tiles)

## Today's fallen-tree **seals**' pits, replacing whatever was there. See `_closure_tree_pits`.
func set_seal_tree_pits(tiles: Array[Vector2i]) -> void:
	_seal_tree_pits = _tile_set(tiles)

## Whether the street tree that stands in this pit is missing today, because the day put a fallen
## tree there. `City` reads it to decide which of its street-tree props to draw.
func is_tree_pit_emptied(tile: Vector2i) -> bool:
	return _closure_tree_pits.has(tile) or _seal_tree_pits.has(tile)

static func _tile_set(tiles: Array[Vector2i]) -> Dictionary:
	var found := {}
	for tile in tiles:
		found[tile] = true
	return found

# ------------------------------------------------------------------ layout ---

## The layout of this city's streets and blocks: how wide a street of each direction is, where each
## lies, and the rect of a block or a junction box.
##
## Overrides WorldMap.lattice.
func lattice() -> StreetLattice:
	return _lattice

# ------------------------------------------------------------ street kinds ---

# --------------------------------------------------- what the generated city answers ---
# One method for each fact the generator fixed, so a caller asks the map and never reads the field
# it is kept in: a fact worked out from other data later changes nowhere but here.

## The street lattice as a graph (`_network`).
func street_network() -> StreetNetwork:
	return _network

## The cells the route search walks on (`RouteCells`): which cell a tile is in, and a cell as tiles.
## The one every reader of a route's cells asks, whether it holds the day's tree, its grid or neither.
func route_cells() -> RouteCells:
	return _route_cells

## The corridor index of the main road, `-1` before generation (`_main_road`).
func main_road_corridor() -> int:
	return _main_road

## Where day 1's tutorial stands, or null on a map generated without one (`_tutorial_ground`).
func tutorial_ground() -> TutorialGround:
	return _tutorial_ground

## The seed this city was generated from (`_seed_used`), which every placement keyed on the city
## rather than on the day hashes in.
func city_seed() -> int:
	return _seed_used

## The tile rect of her own front-door notch (`_home_rect`).
func home_tile_rect() -> Rect2i:
	return _home_rect

## The coordinate of the block she lives on (`_home_block`).
func home_block_coordinate() -> Vector2i:
	return _home_block

## The lot of every building the city stands, in the order the buildings are built (`_building_rects`).
func building_lots() -> Array[Rect2i]:
	return _building_rects

## The tile rect of each front yard: a piece of the home block beside her doorstep that cannot hold a
## floor and a roof, so it is a lot of its own kind (`_front_yard_rects`). Its tiles are solid, as a building's are, and
## no `building_lots()` entry holds them, so whoever puts a body or a picture over every solid tile asks for these too, as
## the city does when it stands its buildings (`City._lots_with_a_building()`).
func front_yard_lots() -> Array[Rect2i]:
	return _front_yard_rects

## The fewest rows deep a building piece of this city is, one of the sizes its lattice is laid out by
## (`CitySizes.house_rows()`). A piece of a lot with a court inside its block may be shallower
## (`CityGenerator._least_rows_in()`).
func least_building_rows() -> int:
	return _lattice.sizes().house_rows()

## The blocks that are calm ground right now, anchor blocks only (`_calm_blocks`).
func calm_blocks_now() -> Array[Vector2i]:
	return _calm_blocks

## The one calm area barriers stand around today, or `Vector2i(-1, -1)` (`_fenced_park`).
func fenced_park_block() -> Vector2i:
	return _fenced_park

## Whether `tile` is ground of today's fenced park (`_fenced_tiles`), and so shut by the park's fence and not by a closed street.
func is_in_the_fenced_park(tile: Vector2i) -> bool:
	return _fenced_tiles.has(tile)

## Whether the road of the street `key` is dug up today: closed for roadworks from wall to wall, with room for nothing else.
func is_dug_up(key: Vector3i) -> bool:
	return _dug_up_streets.has(key)

## The act today's fenced park was chosen in, or 0 when none stands today (`_fenced_park_act`).
func fenced_park_act() -> int:
	return _fenced_park_act

## The calm areas taken off today's route tree, as the blocks that anchor them (`_shut_calm`).
func shut_calm() -> Array[Vector2i]:
	return _shut_calm

## The precincts as `(axis, corridor, first block, last block)` stretches (`_precinct_spans`).
func precinct_stretches() -> Array[Vector4i]:
	return _precinct_spans

## The tile rect of every through-alley (`_alley_rects`).
func alley_lots() -> Array[Rect2i]:
	return _alley_rects

## The tile rect of every plaza (`_square_rects`).
func square_lots() -> Array[Rect2i]:
	return _square_rects

## The region the junction `node` (`StreetNetwork.node_of()`) belongs to, or `-1` for one past the
## regions recorded or never claimed (`_region_of_junction`).
func region_of_node(node: int) -> int:
	if node < 0 or node >= _region_of_junction.size():
		return -1
	return _region_of_junction[node]

## Which regions held a calm area when generation drew them, one byte per region, `1` or `0`
## (`_region_has_calm`).
func region_has_calm() -> PackedByteArray:
	return _region_has_calm

## Whether the wall of the boundary segment `key` stands at its `a` end, or `otherwise` for a
## segment with no wall end recorded (`_boundary_wall_at_a`).
func wall_stands_at_a(key: Vector3i, otherwise: bool) -> bool:
	return _boundary_wall_at_a.get(key, otherwise)

## The tile rect of every courtyard's open ground (`_courtyard_rects`).
func courtyard_lots() -> Array[Rect2i]:
	return _courtyard_rects

## The tile rect of each playground currently in the city (`_playgrounds`).
func playground_rects() -> Array[Rect2i]:
	return _playgrounds

## The tile rects the city's streets were built over, by segment key (`_built_over`).
func streets_built_over() -> Dictionary:
	return _built_over

## The tiles of the streets closed today, as a set (`_closed_tiles`).
func closed_tile_set() -> Dictionary:
	return _closed_tiles

## The pair of blocks the power station stands over, `Rect2i()` on a map that has none
## (`_power_station`).
func power_station_blocks() -> Rect2i:
	return _power_station

## The pavement tiles in front of the power station's door (`_power_station_door`).
func power_station_door_tiles() -> Rect2i:
	return _power_station_door

## Every block's arc by block, anchors only (`_block_plans`): what `CityState` is asked through.
func plans_by_block() -> Dictionary:
	return _block_plans

## What calm ground today has, by kind, as the run log and the console print it: `arcs` (the run's
## block arcs) says what each calm block is for. Cheap, and the thing most worth knowing about a day
## now that a day can only be won on calm ground. `none` when no block is calm.
func calm_summary(arcs: CityState) -> String:
	var counts := {}
	for block in calm_blocks_now():
		var purpose := arcs.purpose_of(plans_by_block(), block)
		var kind := String(GameEnums.BlockPurpose.keys()[purpose]).to_lower()
		counts[kind] = int(counts.get(kind, 0)) + 1
	var parts: Array[String] = []
	for kind: String in counts:
		parts.append("%d %s" % [counts[kind], kind])
	parts.sort()
	return ", ".join(parts) if not parts.is_empty() else "none"

## Whether `block` anchors a lot and so has an arc (`_block_plans`).
func has_plan_for(block: Vector2i) -> bool:
	return _block_plans.has(block)

## The blocks that anchor a lot, each with an arc (`_block_plans`).
func blocks_with_plans() -> Array:
	return _block_plans.keys()

## The carves of `block`, or null for a block that is not an anchor (`_block_layouts`).
func layout_of(block: Vector2i) -> BlockLayout:
	return _block_layouts.get(block)

## **How the park of the lot anchored at `block` is laid out**: its paths, its playground, and where they leave room. Worked out
## the first time it is asked, which is while the generator carves the block, and the same object from then on; a playground
## the block was given otherwise (an authored scene's) stays where it is. Asked of a block that is or begins as a park; null for
## one without open ground.
func park_layout(block: Vector2i) -> ParkLayout:
	if not _park_layouts.has(block):
		var layout := layout_of(block)
		if layout == null or not layout.has_open_ground():
			return null
		var none: Array[ParkLayout.Entrance] = []
		_park_layouts[block] = ParkLayout.new(grid(), layout.open_ground(), hash("park_layout:%d:%d:%d" % [city_seed(), block.x,
				block.y]), none, ParkLayout.Style.SWINGING, layout.playground_rect(),
				_middle_of_the_park(block))
	return _park_layouts[block]

## What should stand in the middle of the park at `block`, drawn from the city's seed: two parks of five a fountain, one a statue,
## one a round bed and one nothing. `ParkLayout` says whether there is room.
func _middle_of_the_park(block: Vector2i) -> StringName:
	return _PARK_MIDDLES[posmod(hash("park_middle:%d:%d:%d" % [city_seed(), block.x, block.y]), _PARK_MIDDLES.size())]

## **What stands in the park of the lot anchored at `block`** (`ParkFurniture`), worked out the first
## time it is asked and the same object from then on. Null for a block without open ground.
func park_furniture(block: Vector2i) -> ParkFurniture:
	if not _park_furniture.has(block):
		var park := park_layout(block)
		if park == null:
			return null
		var open := layout_of(block).open_ground()
		var size := lattice().block_size()
		_park_furniture[block] = ParkFurniture.new(park, hash("park_furniture:%d:%d:%d" % [city_seed(), block.x, block.y]),
				float(open.get_area()) / float(size.x * size.y), park.laid_out() if layout_of(block).has_playground() else null)
	return _park_furniture[block]

## Overrides WorldMap.has_something_of_its_own_on.
func has_something_of_its_own_on(ground: Rect2) -> bool:
	if super(ground):
		return true
	var middle := ground.get_center()
	if not tile_at(world_to_tile(middle)) in [GameEnums.TileType.PARK, GameEnums.TileType.PLAYGROUND]:
		return false
	var park := park_furniture(lot_holding(middle))
	return park != null and park.stands_on(ground)

## The blocks that have a layout (`_block_layouts`).
func blocks_with_layouts() -> Array:
	return _block_layouts.keys()

## Whether a scripted recipe shows its declared rectangle and nothing round it (`_recipe_exterior`).
func has_recipe_exterior() -> bool:
	return _recipe_exterior

## The rectangle a recipe declares, the only part of the map shown when `has_recipe_exterior()`
## (`_recipe_bounds`).
func recipe_window() -> Rect2i:
	return _recipe_bounds

## The road closures a recipe lists (`_recipe_closures`).
func recipe_road_closures() -> Array[RoadClosure]:
	return _recipe_closures

## A stretch's building on `lot`, `{"district", "variant", "height", "condition"}`, or an empty
## dictionary where the recipe lists none (`_stretch_buildings`).
func stretch_building_on(lot: Rect2i) -> Dictionary:
	return _stretch_buildings.get(lot, {})

## Whether a stretch lists a building on `lot` (`_stretch_buildings`).
func has_stretch_building_on(lot: Rect2i) -> bool:
	return _stretch_buildings.has(lot)

## The lot of every building a stretch lists (`_stretch_buildings`).
func stretch_building_lots() -> Array:
	return _stretch_buildings.keys()

## Whether an authored scene saved its dawn ground (`_recipe_dawn_tiles`), as opposed to ordinary
## generated play.
func has_recipe_dawn_ground() -> bool:
	return not _recipe_dawn_tiles.is_empty()

## The tiles of the street trees an authored scene lists (`_recipe_trees`).
func recipe_tree_tiles() -> Array[Vector2i]:
	return _recipe_trees

## Whether an authored scene moves the street tree on `tile` to the other curb (`_recipe_tree_moves`).
func has_tree_move_from(tile: Vector2i) -> bool:
	return _recipe_tree_moves.has(tile)

## The tile the street tree on `tile` is moved to, where `has_tree_move_from(tile)`.
func tree_move_from(tile: Vector2i) -> Vector2i:
	return _recipe_tree_moves[tile]

## The crack a stretch lists for `tile`, `Vector2i(level, pattern)`, or null where it lists none
## (`_stretch_cracks`).
func stretch_crack_at(tile: Vector2i) -> Variant:
	return _stretch_cracks.get(tile)

## A stretch's props, `[{"kind", "at", "variant", "scale"}]` (`_stretch_props`).
func stretch_prop_list() -> Array[Dictionary]:
	return _stretch_props

## A stretch's litter, `[{"at", "texture"}]` (`_stretch_litter`).
func stretch_litter_list() -> Array[Dictionary]:
	return _stretch_litter

## The pinned choices the generator could not honor, as the recipe reports them
## (`_recipe_diagnostics`).
func recipe_diagnostics() -> Array[String]:
	return _recipe_diagnostics

## The tile of every street tree an authored scene moves to the other curb (`_recipe_tree_moves`).
func tree_move_sources() -> Array[Vector2i]:
	var sources: Array[Vector2i] = []
	sources.assign(_recipe_tree_moves.keys())
	return sources

# ------------------------------------------------------ what an authored scene fixes in it ---
# The scene recipes' city builder fills a map in as it reads each fact off a recipe; each fact has a
# method of its own here, so the builder writes none of the fields they are kept in.

## Shows the rectangle `window` and nothing round it: ground off the map reads as alley
## (`_recipe_bounds`, `_recipe_exterior`).
func show_recipe_window(window: Rect2i) -> void:
	_recipe_bounds = window
	_recipe_exterior = true
	_tiles_by_type.clear()

## Lists the road closure `closure` among those a recipe hands the city (`_recipe_closures`).
func add_recipe_closure(closure: RoadClosure) -> void:
	_recipe_closures.append(closure)

## Records the street trees a recipe moves to the other curb, source tile -> destination tile
## (`_recipe_tree_moves`).
func set_recipe_tree_moves(moves: Dictionary) -> void:
	_recipe_tree_moves = moves

## Starts the stretch: no tile is its own yet (`_stretch`). `add_stretch_tile()` follows it, since
## it indexes the tiles this sizes, and `show_stretch()` follows the tiles.
func begin_stretch() -> void:
	_stretch.resize(_size.x * _size.y)

## Makes `tile` one of the stretch's own, standing as `type` (`_stretch`, `_tiles`).
func add_stretch_tile(tile: Vector2i, type: GameEnums.TileType) -> void:
	var index := tile.y * _size.x + tile.x
	_stretch[index] = 1
	_tiles[index] = type
	_tiles_by_type.clear()
	_calm_edges.clear()

## Replaces the lots of buildings the city stands (`_building_rects`).
func set_building_lots(lots: Array[Rect2i]) -> void:
	_building_rects = lots

## Lists the building a stretch stands on `lot`, `{"district", "variant", "height", "condition"}`
## (`_stretch_buildings`).
func add_stretch_building(lot: Rect2i, look: Dictionary) -> void:
	_stretch_buildings[lot] = look

## Replaces the tiles of the street trees an authored scene lists (`_recipe_trees`).
func set_recipe_trees(trees: Array[Vector2i]) -> void:
	_recipe_trees = trees

## Lists a prop a stretch stands, `{"kind", "at", "variant", "scale"}` (`_stretch_props`).
func add_stretch_prop(prop: Dictionary) -> void:
	_stretch_props.append(prop)

## Lists a piece of litter a stretch lays, `{"at", "texture"}` (`_stretch_litter`).
func add_stretch_litter(litter: Dictionary) -> void:
	_stretch_litter.append(litter)

## Lists the crack on `tile`, `Vector2i(level, pattern)` (`_stretch_cracks`).
func add_stretch_crack(tile: Vector2i, crack: Vector2i) -> void:
	_stretch_cracks[tile] = crack

## Keeps the ground as it stands as the authored scene's dawn ground, which repainting puts back
## in place of the block carves (`_recipe_dawn_tiles`).
func keep_dawn_ground() -> void:
	_recipe_dawn_tiles = _tiles.duplicate()

## Makes the stretch what the single-tile questions answer (`_stretch_active`).
func show_stretch() -> void:
	_stretch_active = true
	_tiles_by_type.clear()

## Empties the stretch and stops showing it, so the single-tile questions answer the whole map
## again (`_stretch`, `_stretch_active`).
func drop_the_stretch() -> void:
	_stretch_active = false
	_stretch = PackedByteArray()
	_tiles_by_type.clear()

# ------------------------------------------------------ what the generator fixes in it ---
# The generator and the recipe builders fill a map in as they decide each fact; each fact has a
# method of its own here, so none of them writes the field it is kept in.

## Records the seed the city is generated from (`_seed_used`).
func generated_from(seed_value: int) -> void:
	_seed_used = seed_value

## Records the block she lives on (`_home_block`).
func record_home_block(block: Vector2i) -> void:
	_home_block = block

## Records which corridor is the main road (`_main_road`).
func lay_main_road(corridor: int) -> void:
	_main_road = corridor

## Records where day 1's tutorial stands (`_tutorial_ground`).
func lay_tutorial(ground: TutorialGround) -> void:
	_tutorial_ground = ground

## Records the tile rect of her own front-door notch (`_home_rect`).
func lay_home(rect: Rect2i) -> void:
	_home_rect = rect

## Records one more courtyard's open ground, as a tile rect (`_courtyard_rects`).
func add_courtyard(rect: Rect2i) -> void:
	_courtyard_rects.append(rect)

## Forgets every precinct (`_precinct_spans`).
func clear_precincts() -> void:
	_precinct_spans.clear()

## Records a precinct, `(axis, corridor, first block, last block)` (`_precinct_spans`).
func add_precinct(span: Vector4i) -> void:
	_precinct_spans.append(span)

## Records the lots of buildings the city stands (`_building_rects`).
func add_building_lots(rects: Array[Rect2i]) -> void:
	_building_rects.append_array(rects)

## Records the lot of one more building (`_building_rects`).
func add_building_lot(rect: Rect2i) -> void:
	_building_rects.append(rect)

## Records one more front yard, a tile rect (`_front_yard_rects`).
func add_front_yard(rect: Rect2i) -> void:
	_front_yard_rects.append(rect)

## Notes a pinned choice the generator could not honor, for the recipe to report
## (`_recipe_diagnostics`).
func note_diagnostic(text: String) -> void:
	_recipe_diagnostics.append(text)

## Records a multi-block lot: the rect of blocks it spans, by its anchor block (`_zone_rects`).
func record_zone(anchor: Vector2i, footprint: Rect2i) -> void:
	_zone_rects[anchor] = footprint

## Records that `block` belongs to the lot anchored at `anchor` (`_zone_anchor`).
func record_zone_member(block: Vector2i, anchor: Vector2i) -> void:
	_zone_anchor[block] = anchor

## The anchor block of every multi-block lot (`_zone_rects`).
func zone_anchors() -> Array:
	return _zone_rects.keys()

## The rect of blocks the multi-block lot anchored at `anchor` spans (`_zone_rects`).
func zone_footprint(anchor: Vector2i) -> Rect2i:
	return _zone_rects[anchor]

## Takes a street out of the lattice for good, as a four-block calm zone or a dead end does
## (`_absent_segments`).
func mark_street_absent(key: Vector3i) -> void:
	_absent_segments[key] = true

## Puts a street back in the lattice (`_absent_segments`).
func restore_street(key: Vector3i) -> void:
	_absent_segments.erase(key)

## Records that a hard blocker built over the street `key`, now solid on `rect`
## (`_built_over`).
func record_built_over(key: Vector3i, rect: Rect2i) -> void:
	_built_over[key] = rect

## Forgets that the street `key` was built over (`_built_over`).
func forget_built_over(key: Vector3i) -> void:
	_built_over.erase(key)

## Plans `block`'s arc (`_block_plans`).
func plan_block(block: Vector2i, plan: BlockPlan) -> void:
	_block_plans[block] = plan

## The arc planned for `block` (`_block_plans`).
func plan_of(block: Vector2i) -> BlockPlan:
	return _block_plans[block]

## Gives `block` its carves (`_block_layouts`).
func carve_block(block: Vector2i, layout: BlockLayout) -> void:
	_block_layouts[block] = layout
	_park_layouts.erase(block)
	_park_furniture.erase(block)

## Records a plaza (`_square_rects`).
func add_square(rect: Rect2i) -> void:
	_square_rects.append(rect)

## Records a through-alley (`_alley_rects`).
func add_alley(rect: Rect2i) -> void:
	_alley_rects.append(rect)

## Records which region each junction belongs to, indexed by `StreetNetwork.node_of()`
## (`_region_of_junction`).
func record_junction_regions(regions: PackedInt32Array) -> void:
	_region_of_junction = regions

## Records which regions held a calm area, one byte per region (`_region_has_calm`).
func record_calm_regions(calm: PackedByteArray) -> void:
	_region_has_calm = calm

## Records the end each boundary segment's wall stands at, segment key -> `true` for its `a` end
## (`_boundary_wall_at_a`).
func record_wall_ends(ends: Dictionary) -> void:
	_boundary_wall_at_a = ends

## The landmarks, each as the pair of blocks it joins (`_big_buildings`).
func big_building_pairs() -> Array[Rect2i]:
	return _big_buildings

## Records a landmark over the pair of blocks `pair` (`_big_buildings`).
func add_big_building(pair: Rect2i) -> void:
	_big_buildings.append(pair)

## Forgets the landmark recorded last (`_big_buildings`).
func drop_last_big_building() -> void:
	_big_buildings.pop_back()

## Records the power station: the pair of blocks it stands over, the street its door opens onto and
## the pavement tiles in front of the door (`_power_station`, `_power_station_door_key`,
## `_power_station_door`).
func record_power_station(pair: Rect2i, door_key: Vector3i, door_rect: Rect2i) -> void:
	_power_station = pair
	_power_station_door_key = door_key
	_power_station_door = door_rect

## A copy of the tile bytes, to put back with `restore_tiles()` (`_tiles`).
func tiles_snapshot() -> PackedByteArray:
	return _tiles.duplicate()

## Puts back the tile bytes `tiles_snapshot()` copied (`_tiles`).
func restore_tiles(snapshot: PackedByteArray) -> void:
	_tiles = snapshot
	_tiles_by_type.clear()
	_calm_edges.clear()

## Whether `corridor` on the given axis is the spine — a fact about this city, read off the map
## rather than re-derived. There is one main road and it runs north to south, so `vertical` has to
## be true as well as the index matching; a phantom arterial on the other axis, weighted like the
## real one but with no lights and no dark asphalt, is what computing this per axis instead makes.
## Every site that used to spell "is this the main road" out by hand — the signals, the crowd's
## lanes and its agents, the seal planner — asks this instead, so a per-axis spine or a horizontal
## one on some seed changes one answer rather than six.
func is_main_road(vertical: bool, corridor: int) -> bool:
	return vertical and corridor == _main_road

## Whether a lattice segment runs along the spine: `is_main_road()` asked of the segment's own axis
## and corridor, so the seal planner, the closure planner and the region plan read one answer.
## False for null.
func is_main_road_segment(segment: StreetNetwork.Segment) -> bool:
	return segment != null and is_main_road(not segment.horizontal, segment.a.x)

## **Whether any of `tiles` is a tile of the main road's carriageway or crossing paint**, asked of the tiles a body shuts
## (`ShutGround.tiles_within()`). The one answer the main road's keepers ask: `MainRoadOpenRule` for a placed row and the
## seal planner for the site of a seal. False for a city with no main road.
func main_road_has_any_of(tiles: Array[Vector2i]) -> bool:
	if _main_road < 0:
		return false
	var spine := _lattice.up()
	var left := spine.start_of(_main_road)
	for tile in tiles:
		if tile.x >= left and tile.x < left + spine.width() and (is_carriageway(tile) or is_crossing(tile)):
			return true
	return false

## What kind of street a stretch of corridor is: the axis, the corridor index, and how far along
## it in tiles. `ORDINARY` for anything outside the lattice, which is what every caller means by
## "not a street I know about".
##
## It takes the **along** coordinate as well as the corridor because a precinct is three blocks of
## a street rather than the whole of it. Callers that genuinely have no along coordinate — a car
## choosing which corridor to drive down — want `is_driveable_street` instead.
func street_kind(vertical: bool, index: int, along_tile: int) -> GameEnums.StreetKind:
	if is_main_road(vertical, index):
		return GameEnums.StreetKind.MAIN
	for span in _precinct_spans:
		if (span.x == 1) != vertical or span.y != index:
			continue
		var crossing := _lattice.cross_streets(vertical)
		# Widened by a sidewalk's width at each end so the range reaches the crossroads' own road
		# edge rather than the block's: the box's precinct-side sidewalk band is precinct ground
		# too, which is what removes the zebra a crossing street would otherwise paint over a
		# road that stops a pavement's width later (see docs/CITY.md and PLAYTEST-37.md).
		if along_tile >= crossing.start_of(span.z) + crossing.road_end() \
				and along_tile < crossing.start_of(span.w + 1) + crossing.road_start():
			return GameEnums.StreetKind.PEDESTRIAN
	return GameEnums.StreetKind.ORDINARY

## The kind of street at a tile, asked about one of the two corridors it may belong to. The along
## coordinate is the *other* axis, which is what a stretch is measured along.
##
## Overrides WorldMap.street_kind_at.
func street_kind_at(vertical: bool, tile: Vector2i) -> GameEnums.StreetKind:
	var across: int = tile.x if vertical else tile.y
	var index := _lattice.street_at(vertical, across)
	if index < 0:
		return GameEnums.StreetKind.ORDINARY
	return street_kind(vertical, index, tile.y if vertical else tile.x)

## A tile of walk as long as it is on average over a block and the street beside it, both ways, in the px a mover covers
## (`GroundRule.travel()`): what a walk through the city is counted in tiles by. A street's tiles are longer than a
## block's, so a block's own tile would count a walk shorter than it is.
func mean_tile_of_walk() -> float:
	var up := _lattice.up()
	var across := _lattice.across()
	var ground := ground_rule().travel()
	return (ground.length(Vector2(up.period_px(), 0.0)) + ground.length(Vector2(0.0, across.period_px()))) \
			/ (up.period() + across.period())

## How deep the framed border band outside the finite map is, in tiles: a block's longer side, on every side. The
## southern bridge's road and the unwalkable landscape beneath and beyond that band are drawn wherever
## the view asks for them, the player's camera included.
func outside_depth() -> int:
	return maxi(_lattice.block_size().x, _lattice.block_size().y)

## Whether there is a carriageway here. The one question a car asks about a street that a walker
## never does: a precinct is paved from frontage to frontage, so it is perfectly walkable ground
## with nowhere on it a car is allowed to be.
##
## Stated over a **point** rather than over a corridor, because a precinct is three blocks of a
## street and the eight either side of it are an ordinary road that ought to have traffic on it.
## A car meeting the end of the precinct diverts, which is what a driver meeting a bollarded
## street does.
func is_driveable(vertical: bool, index: int, along_tile: int) -> bool:
	return street_kind(vertical, index, along_tile) != GameEnums.StreetKind.PEDESTRIAN

## The same for a world tile, checked against **both** corridors that meet there. A junction box
## belongs to two corridors at once, and a precinct on either one paves the whole box — so a car
## travelling an ordinary street that happens to cross a precinct is told the truth about the tile
## it is on rather than only about the street it is following.
func is_driveable_at(vertical: bool, tile: Vector2i) -> bool:
	return street_kind_at(vertical, tile) != GameEnums.StreetKind.PEDESTRIAN \
			and street_kind_at(not vertical, tile) != GameEnums.StreetKind.PEDESTRIAN

# ------------------------------------------------------------------- tiles ---

## A map laid out on `street_lattice`, unpainted: the whole lattice's size unless `map_size` says
## another, which a rig drawing a few tiles by hand does.
func _init(street_lattice: StreetLattice, map_size: Vector2i = street_lattice.map_tiles()) -> void:
	_lattice = street_lattice
	_network = StreetNetwork.new(street_lattice)
	_route_cells = RouteCells.new(street_lattice, map_size)
	_size = map_size
	_tiles = PackedByteArray()
	_tiles.resize(_size.x * _size.y)

## **A map of its own that answers every question this one does**: the ground, the lattice and
## everything generation fixed (the block plans and layouts, the zones, the absent and built-over
## streets, the regions, the landmarks, the home), the calm and playgrounds the last repaint left,
## an authored scene's saved context and stretch, and today's records (the closures, the soft seals,
## the bodies, the holds, the shut and fenced calm, the emptied tree pits), with the handovers still
## waiting for the next `repaint()`. Nothing it holds is shared with this one, so whatever is painted,
## closed or stood on either map leaves the other as it was.
##
## **The world it was drawn in is not copied**: no world has taken the copy (`world` is null until a
## world's `build()` hands itself over), its movers' moves start empty, and its navigator is its own,
## made on the first ask. Its street network is its own too, built by the constructor on this
## map's lattice, which nothing writes and both share (`StreetNetwork`). An authored scene's closures are shared,
## since a `RoadClosure` is set once, at construction, and nothing writes it after, and so is the
## tutorial's ground (`TutorialGround`), worked out once at generation. The cache of tiles
## by type starts empty and fills on the first ask, as on any map.
##
## What the cities a test process generates are handed out as (`tests/city_map_cache.gd`): one
## generation per seed, a copy per user.
func copy() -> CityMap:
	var twin := CityMap.new(_lattice, _size)
	twin._tiles = _tiles.duplicate()
	twin._blocked = _blocked.copy()
	# The fixtures are shared: nothing writes them once they are laid (`CityFixtures`).
	twin._fixtures = _fixtures
	# And so are the edges (`CalmEdge`).
	twin._calm_edges = _calm_edges.duplicate()
	twin._day_record_version = _day_record_version
	twin._recipe_bounds = _recipe_bounds
	twin._recipe_exterior = _recipe_exterior
	twin._recipe_diagnostics = _recipe_diagnostics.duplicate()
	twin._recipe_closures = _recipe_closures.duplicate()
	twin._recipe_tree_moves = _recipe_tree_moves.duplicate()
	twin._recipe_dawn_tiles = _recipe_dawn_tiles.duplicate()
	twin._recipe_trees = _recipe_trees.duplicate()
	twin._stretch = _stretch.duplicate()
	twin._stretch_active = _stretch_active
	twin._stretch_cracks = _stretch_cracks.duplicate()
	twin._stretch_buildings = _stretch_buildings.duplicate(true)
	twin._stretch_props = _stretch_props.duplicate(true)
	twin._stretch_litter = _stretch_litter.duplicate(true)
	for block: Vector2i in _block_plans:
		twin._block_plans[block] = (_block_plans[block] as BlockPlan).copy()
	for block: Vector2i in _block_layouts:
		twin._block_layouts[block] = (_block_layouts[block] as BlockLayout).copy()
	# The parks' own layouts are shared: nothing writes one once it is made.
	twin._park_layouts = _park_layouts.duplicate()
	twin._park_furniture = _park_furniture.duplicate()
	twin._zone_rects = _zone_rects.duplicate()
	twin._zone_anchor = _zone_anchor.duplicate()
	twin._absent_segments = _absent_segments.duplicate()
	twin._built_over = _built_over.duplicate()
	twin._big_buildings = _big_buildings.duplicate()
	twin._power_station = _power_station
	twin._power_station_door_key = _power_station_door_key
	twin._power_station_door = _power_station_door
	twin._region_of_junction = _region_of_junction.duplicate()
	twin._region_has_calm = _region_has_calm.duplicate()
	twin._boundary_wall_at_a = _boundary_wall_at_a.duplicate()
	twin._main_road = _main_road
	twin._tutorial_ground = _tutorial_ground
	twin._precinct_spans = _precinct_spans.duplicate()
	twin._building_rects = _building_rects.duplicate()
	twin._front_yard_rects = _front_yard_rects.duplicate()
	twin._calm_blocks = _calm_blocks.duplicate()
	twin._playgrounds = _playgrounds.duplicate()
	twin._home_block = _home_block
	twin._alley_rects = _alley_rects.duplicate()
	twin._square_rects = _square_rects.duplicate()
	twin._courtyard_rects = _courtyard_rects.duplicate()
	twin._home_rect = _home_rect
	twin._seed_used = _seed_used
	twin._shut_calm = _shut_calm.duplicate()
	twin._shut_tiles = _shut_tiles.duplicate()
	twin._fenced_tiles = _fenced_tiles.duplicate()
	twin._dug_up_streets = _dug_up_streets.duplicate()
	twin._spent_for_the_next_repaint = _spent_for_the_next_repaint.duplicate()
	twin._fenced_park = _fenced_park
	twin._fenced_park_act = _fenced_park_act
	twin._fenced_park_state = _fenced_park_state
	twin._fenced_park_state_act = _fenced_park_state_act
	twin._act_for_the_next_repaint = _act_for_the_next_repaint
	twin._held = _held.duplicate()
	twin._closure_tree_pits = _closure_tree_pits.duplicate()
	twin._seal_tree_pits = _seal_tree_pits.duplicate()
	return twin

## **What generation fixed in this city, each fact under its name as a typed value**: what an
## authored scene saves as its spatial context (`RecipeCityContext`, which writes it into the
## recipe file and reads it back) and `restored()` builds the same map from. The facts:
##
## - `size` (`Vector2i`), `seed` and `main_road` (`int`);
## - the home, `home_block` (`Vector2i`) and `home_rect` (`Rect2i`);
## - the power station, `power_station` and `power_station_door` (`Rect2i`),
##   and `power_station_door_key` (`Vector3i`);
## - the ground, `tiles` (`PackedByteArray`, one byte per tile);
## - the lots, `building_rects`, `big_buildings`, `alley_rects`, `square_rects`,
##   `courtyard_rects` and `front_yard_rects`, and the multi-block lots, `zones`, each the rect of
##   blocks it spans (each an `Array[Rect2i]`);
## - each anchor block's arc, `_block_plans` (block -> `BlockPlan`), and its carves,
##   `block_layouts` (block -> `BlockLayout.capture()`);
## - the precincts, `precincts` (`Array[Vector4i]`);
## - the streets the lattice lacks, `absent_segments` (`Array[Vector3i]`), and `built_over`
##   (segment key -> `Rect2i`);
## - the regions, `region_of_junction` (`PackedInt32Array`), `region_has_calm`
##   (`PackedByteArray`) and `boundary_wall_at_a` (segment key -> `bool`);
## - the street trees where they stand, `trees` (`Array[Vector2i]`, the tiles of the trees among the
##   map's `fixtures()`).
##
## Nothing in it is shared with this map. The sizes the city is laid out on are not in it: `restored()` is handed the
## lattice, which has them. Today's records, the calm a repaint left and an authored
## scene's own stretch are not in it: they are a day's or a scene's, laid on the restored map by
## whatever plays it.
func capture() -> Dictionary:
	var plans := {}
	for block: Vector2i in _block_plans:
		plans[block] = (_block_plans[block] as BlockPlan).copy()
	var layouts := {}
	for block: Vector2i in _block_layouts:
		layouts[block] = (_block_layouts[block] as BlockLayout).capture()
	var zones: Array[Rect2i] = []
	for anchor: Vector2i in _zone_rects:
		zones.append(_zone_rects[anchor])
	var absent: Array[Vector3i] = []
	absent.assign(_absent_segments.keys())
	var trees: Array[Vector2i] = []
	for tree in fixtures().of_kind(Fixture.Kind.STREET_TREE):
		trees.append(tree.tile())
	return {"size": _size, "seed": _seed_used, "main_road": _main_road,
			"home_block": _home_block,
			"home_rect": _home_rect, "power_station": _power_station,
			"power_station_door": _power_station_door,
			"power_station_door_key": _power_station_door_key,
			"tiles": _tiles.duplicate(), "building_rects": _building_rects.duplicate(),
			"front_yard_rects": _front_yard_rects.duplicate(),
			"big_buildings": _big_buildings.duplicate(), "alley_rects": _alley_rects.duplicate(),
			"square_rects": _square_rects.duplicate(), "courtyard_rects": _courtyard_rects.duplicate(),
			"zones": zones, "block_plans": plans, "block_layouts": layouts,
			"precincts": _precinct_spans.duplicate(), "absent_segments": absent,
			"built_over": _built_over.duplicate(), "region_of_junction": _region_of_junction.duplicate(),
			"region_has_calm": _region_has_calm.duplicate(),
			"boundary_wall_at_a": _boundary_wall_at_a.duplicate(), "trees": trees}

## **The map `facts` describes**, `facts` being what `capture()` answers or the same facts read
## back from a saved scene. Its zones' members (`anchor_of()`) and its precincts' posts
## (`index_posts()`), its fixtures (`lay_fixtures()`) and the edges of its calm areas
## (`lay_calm_edges()`) are worked out from the facts as generation works them out; the trees
## become the scene's own list (`recipe_tree_tiles()`), which the fixtures
## are laid from once the scene keeps its dawn ground. Nothing in it is shared with `facts`.
## `street_lattice` is the layout the facts' streets were captured on.
static func restored(facts: Dictionary, street_lattice: StreetLattice) -> CityMap:
	var map := CityMap.new(street_lattice, facts["size"])
	map._seed_used = facts["seed"]
	map._main_road = facts["main_road"]
	map._home_block = facts["home_block"]
	map._home_rect = facts["home_rect"]
	map._power_station = facts["power_station"]
	map._power_station_door = facts["power_station_door"]
	map._power_station_door_key = facts["power_station_door_key"]
	map._tiles = (facts["tiles"] as PackedByteArray).duplicate()
	# Assigned into the typed arrays: an untyped `Array` put in an `Array[T]` field is dropped.
	map._building_rects.assign(facts["building_rects"])
	# A saved context that names none (a recipe file's context holds none) has no front yard.
	map._front_yard_rects.assign(facts.get("front_yard_rects", []))
	map._big_buildings.assign(facts["big_buildings"])
	map._alley_rects.assign(facts["alley_rects"])
	map._square_rects.assign(facts["square_rects"])
	map._courtyard_rects.assign(facts["courtyard_rects"])
	var plans: Dictionary = facts["block_plans"]
	for block: Vector2i in plans:
		map._block_plans[block] = (plans[block] as BlockPlan).copy()
	var layouts: Dictionary = facts["block_layouts"]
	for block: Vector2i in layouts:
		map._block_layouts[block] = BlockLayout.restored(layouts[block])
	var zones: Array = facts["zones"]
	for zone: Rect2i in zones:
		map._zone_rects[zone.position] = zone
		for block in map.rect_tiles(zone):
			map._zone_anchor[block] = zone.position
	map._precinct_spans.assign(facts["precincts"])
	map.index_posts()
	var absent: Array = facts["absent_segments"]
	for key: Vector3i in absent:
		map._absent_segments[key] = true
	map._built_over = (facts["built_over"] as Dictionary).duplicate()
	map._boundary_wall_at_a = (facts["boundary_wall_at_a"] as Dictionary).duplicate()
	map._region_of_junction = (facts["region_of_junction"] as PackedInt32Array).duplicate()
	map._region_has_calm = (facts["region_has_calm"] as PackedByteArray).duplicate()
	map._recipe_trees.assign(facts["trees"])
	map.lay_fixtures()
	map.lay_calm_edges()
	return map

## **Every tile's type as `tile_at()` answers it**, a byte a tile, row by row (a tile's place is
## `y * size_in_tiles().x + x`): what a whole-map reader that would ask `tile_at()` of every tile
## takes in one call. A map answering as its own grid hands the grid; one showing a stretch or a
## recipe's rectangle only is asked tile by tile, as the game asks it.
func tile_types() -> PackedByteArray:
	if not _stretch_active and not _recipe_exterior:
		return _tiles
	var types := PackedByteArray()
	types.resize(_size.x * _size.y)
	for y in _size.y:
		for x in _size.x:
			types[y * _size.x + x] = tile_at(Vector2i(x, y))
	return types

func tile_at(tile: Vector2i) -> GameEnums.TileType:
	if _stretch_active and not in_stretch(tile):
		return GameEnums.TileType.BUILDING
	if _recipe_exterior and not _recipe_bounds.has_point(tile):
		return GameEnums.TileType.ALLEY
	if not in_bounds(tile):
		return GameEnums.TileType.BUILDING
	return _tiles[tile.y * _size.x + tile.x] as GameEnums.TileType

func set_tile(tile: Vector2i, type: GameEnums.TileType) -> void:
	if in_bounds(tile):
		var index := tile.y * _size.x + tile.x
		# Only the lists of the type the tile leaves and the type it becomes can change, so the
		# per-tile writers of a repaint drop two entries and rescan nothing.
		_tiles_by_type.erase(_tiles[index])
		_tiles_by_type.erase(type)
		_tiles[index] = type

func fill_rect(rect: Rect2i, type: GameEnums.TileType) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			set_tile(Vector2i(x, y), type)

## Whether the city as built lets anybody stand on `tile`: walkable ground with no post on it.
## `passable()` for `Mover.lattice()`, spelt out because it is the hottest question the map answers.
##
## Overrides WorldMap.is_walkable.
func is_walkable(tile: Vector2i) -> bool:
	return Tile.is_walkable(tile_at(tile)) and not _blocked.blocks(tile, Mover.POSTS)

## The tiles a precinct's posts stand on (`post_positions()`), the carriageway band at each
## mouth's two tiles at the row. The row shuts that band to her body *(2026-10-10, the player:
## "it will make the middle of the road impassable when going from street to pedestrian road")*,
## so every reader that asks where she or a pursuer can stand or step, and every flood that
## guarantees the city stays walkable (`is_walkable()`, `is_open()`, `walk_field_from()`,
## `ReachabilityGrid`, the red arrow's ground), sees these as blocked: the row is a detour by the
## pavement beside it, never a cut, and nothing walks through it that she could not. The tile's
## type stays `PEDESTRIAN`, so the ground, the street kinds and the crowd (which has no body) read
## it as paving. The footing of a quiet square's statue or fountain is in the same record, for the
## same readers: its base is solid and she walks round it *(minty-hedgehog 11: "fountain and statue
## should block at their footing")*. Built by `index_posts()`, which whatever fills
## `_precinct_spans` and the block layouts (the generator, a recipe's saved context) calls once they
## are final; `is_walkable()` is the hottest question
## the map answers, so the posts are a record and not worked out per call; this answers a copy of
## it, which nobody writes into.
func post_tiles() -> Dictionary:
	return _blocked.tiles_of(Mover.POSTS)

## Records the post tiles: the precincts' posts from `_precinct_spans` (`post_positions()`), and the
## footing of every quiet square's statue or fountain (`BlockLayout.monument_rect()`), which is solid
## ground she walks round for the whole run as a row of posts is. Call it again whenever the spans or
## the layouts change.
func index_posts() -> void:
	var tiles: Array[Vector2i] = []
	for at in post_positions():
		tiles.append(world_to_tile(at))
	for block: Vector2i in _block_layouts:
		var layout: BlockLayout = _block_layouts[block]
		if layout.has_monument():
			tiles.append_array(rect_tiles(layout.monument_rect()))
	_blocked.lay_posts(tiles)

## Lays the city's fixtures, the street trees and the crossings' lamps (`fixtures()`, `CityFixtures.laid_for()`),
## replacing whatever was laid before. Whatever finishes the map calls it once, last: the generator and
## `restored()`, when the streets, the blocks and the home are final, and the scene recipes' city
## builder again when it has changed which trees stand (`set_recipe_tree_moves()`, or
## `set_recipe_trees()` with `keep_dawn_ground()`). `kinds` are the ones the game lays (`FixtureKinds.laid()`), and a
## suite or a probe that asks what a kind does before the game shows it hands in its own.
func lay_fixtures(kinds: Array[Fixture.Kind] = FixtureKinds.laid()) -> void:
	_fixtures = CityFixtures.laid_for(self, kinds)

## Lays the edge of every block's open ground (`calm_edge()`). Whatever finishes the map calls it
## while the map shows itself whole, once the streets and the blocks are final: from there no tile's
## walkability changes, so an edge serves every day of the run. The scene recipes' city builder calls it
## again after it has written a stretch's ground.
func lay_calm_edges() -> void:
	_calm_edges.clear()
	for block: Vector2i in _block_layouts:
		var layout: BlockLayout = _block_layouts[block]
		if layout.has_open_ground():
			_calm_edges[block] = CalmEdge.of(self, layout.open_ground())

## **The edge of the calm area `block` anchors** (`CalmEdge`): the ground that touches it, its ways in
## and where a route to it ends. The one laid when the map was finished (`lay_calm_edges()`), handed to
## whoever asks; on a map still being built, or while it shows a part of itself (a recipe's window, a
## stretch), whose ground is not the whole map's, the edge as the ground shown stands now.
func calm_edge(block: Vector2i) -> CalmEdge:
	if not _recipe_exterior and not _stretch_active:
		var laid: CalmEdge = _calm_edges.get(block)
		if laid:
			return laid
	return CalmEdge.of(self, ClosurePlanner.calm_area_rect(self, block))

## Where each of a precinct's posts stands, in world space: a row of them across the carriageway
## band at each end of every precinct span, `BOLLARD_SPACING` apart and centred in the band. What
## `index_posts()` records and what the city draws its posts at, so the tiles that stop her and the
## posts she sees are one list.
func post_positions() -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for span in _precinct_spans:
		var vertical := span.x == 1
		var street := _lattice.streets(vertical)
		var crossing := _lattice.cross_streets(vertical)
		var band_px := street.road_px()
		var count := maxi(2, floori(band_px / BOLLARD_SPACING) + 1)
		var margin := (band_px - float(count - 1) * BOLLARD_SPACING) * 0.5
		var corridor: int = span.y
		# The paving reaches the crossroads' own road edge at each end — the same widened range
		# `street_kind()` reads paving from, so a post never stands short of or past where the
		# ground itself changes.
		var lo := crossing.start_of(span.z) + crossing.road_end()
		var hi := crossing.start_of(span.w + 1) + crossing.road_start()
		var band_start := street.px_of(street.start_of(corridor) + street.road_start())
		var along := _lattice.grid().axis(vertical)
		for along_tile: int in [lo, hi - 1]:
			var along_px := along.middle_of(along_tile)
			for i in count:
				var across_px := band_start + margin + i * BOLLARD_SPACING
				positions.append(Vector2(across_px, along_px) if vertical
						else Vector2(along_px, across_px))
	return positions

## Whether the city as built lets a mover stopped by `layers` onto `tile`: the ground's own type,
## a post, and street ground, as `layers` asks.
##
## Overrides WorldMap.has_ground.
func has_ground() -> bool:
	return true

## Overrides WorldMap.walk_tiles.
func walk_tiles() -> PackedByteArray:
	return _tiles

## Overrides WorldMap.walkable_lut.
func walkable_lut() -> PackedByteArray:
	return _WALKABLE

## Overrides WorldMap._ground_lets.
func _ground_lets(tile: Vector2i, layers: int) -> bool:
	if layers & Mover.GROUND != 0 and not Tile.is_walkable(tile_at(tile)):
		return false
	if _blocked.blocks(tile, layers & Mover.POSTS):
		return false
	return layers & Mover.STREETS == 0 or is_street(tile)

## The ground a sweep over the whole map runs on for `mover`: each tile `UNREACHED`, or `BLOCKED`
## where a layer `mover` names stands today, and outside an authored scene's stretch. The ground's
## own tile types are not laid out: a sweep reads them off `_tiles` itself (`walkable_lut()`),
## since that is a lookup per neighbour against a call. What the red arrow's sweep and day 13's
## guard's walk to her run on (`WalkField`), laid out once for each state of the record
## (`day_record_version()`, `obstruction_version()`).
##
## Overrides WorldMap.ground_for.
func ground_for(mover: Mover) -> PackedInt32Array:
	var ground := super(mover)
	# The authored scene's void is BUILDING to every single-tile question, while a sweep reads the
	# saved context's raw tile array, so the boundary goes into the ground.
	if _stretch_active and mover.is_blocked_by(Mover.GROUND):
		var width := _size.x
		for y in _size.y:
			for x in _size.x:
				if not in_stretch(Vector2i(x, y)):
					ground[y * width + x] = BLOCKED
	return ground

## `is_walkable()` less the posts for the tile at (`x`, `y`), read straight off the grid: `wall_between()`'s
## line walk above asks
## it for every tile a segment crosses, and most cross no building at all, so the one call stands
## for `is_walkable()`'s three. A recipe's exterior and a stretch's void still go through
## `tile_at()`.
##
## **It deliberately ignores the posts** (`post_tiles()`), the precincts' bollards and a quiet
## square's statue or fountain footing alike: `wall_between()` asks whether a segment is *seen*
## across, and a bollard or a footing blocks a body but not that sight, so a post tile is open here
## though no step or flood may enter it. `clear_line()`, the pursuers' notice and lunge line,
## asks `passable()` instead and is blocked by a post.
##
## Overrides WorldMap._open.
func _open(x: int, y: int) -> bool:
	if _recipe_exterior or _stretch_active:
		return Tile.is_walkable(tile_at(Vector2i(x, y)))
	return x >= 0 and y >= 0 and x < _size.x and y < _size.y \
			and _WALKABLE[_tiles[y * _size.x + x]] == 1

## Street ground: pavement, carriageway or crossing. Anything that travels the lattice asks
## this, because a corridor may simply not be there — a four-block calm zone is painted over the
## streets between its blocks, and those tiles are park somebody walks on rather than street anybody
## drives down. A crowd agent that only checked `is_walkable` would drive across the grass.
##
## Overrides WorldMap.is_street.
func is_street(tile: Vector2i) -> bool:
	if _recipe_exterior and not _recipe_bounds.has_point(tile):
		return false
	var type := tile_at(tile)
	return type == GameEnums.TileType.SIDEWALK or type == GameEnums.TileType.ROAD \
			or type == GameEnums.TileType.CROSSING

## A road or a crossing tile: where a car that drives at her strikes her.
##
## Overrides WorldMap.is_carriageway.
func is_carriageway(tile: Vector2i) -> bool:
	return Tile.is_road(tile_at(tile))

## Overrides WorldMap.is_crossing.
func is_crossing(tile: Vector2i) -> bool:
	return tile_at(tile) == GameEnums.TileType.CROSSING

## How far into a street the tile lies on each axis (`StreetLattice.offsets_at()`), whatever the tile's type, so a
## `ROAD` tile is asked exactly as a `SIDEWALK` one is.
##
## Overrides WorldMap.corridor_offsets.
func corridor_offsets(tile: Vector2i) -> Vector2i:
	return _lattice.offsets_at(tile)

## The way the street whose corridor holds `tile` alone runs on the screen, as a unit step: right for
## a street across the screen, down for one up it; zero in a junction box, an alley or a block.
## Read from the lattice, whatever the tile's type, so a carriageway tile answers as a sidewalk does.
func street_runs_along(tile: Vector2i) -> Vector2i:
	var offsets := corridor_offsets(tile)
	if offsets.x >= 0 and offsets.y < 0:
		return Vector2i.DOWN
	if offsets.y >= 0 and offsets.x < 0:
		return Vector2i.RIGHT
	return Vector2i.ZERO

## Overrides WorldMap.junction_box_at.
func junction_box_at(tile: Vector2i) -> Vector2i:
	return _lattice.junction_at(tile)

## The `_alley_rects` entry holding `tile`, or an empty rect.
##
## Overrides WorldMap.alley_at.
func alley_at(tile: Vector2i) -> Rect2i:
	for rect in _alley_rects:
		if rect.has_point(tile):
			return rect
	return Rect2i()

## Whether `tile` is walkable ground of a through-alley: an alley from one street to another
## (`alley_at()`), not a courtyard's archway, which is paved as an alley too, nor an alley a later
## pass of the generation built over. The ground no route the game plans for her goes through
## (`RouteTree`, `FinalePlanner`).
func is_in_a_through_alley(tile: Vector2i) -> bool:
	return tile_at(tile) == GameEnums.TileType.ALLEY and alley_at(tile).has_area()

## The `_building_rects` entry holding `tile`, or an empty rect.
##
## Overrides WorldMap.lot_at.
func lot_at(tile: Vector2i) -> Rect2i:
	for rect in _building_rects:
		if rect.has_point(tile):
			return rect
	return Rect2i()

func is_closed(tile: Vector2i) -> bool:
	return _closed_tiles.has(tile)

## Which way is *away from the carriageway* from a pavement tile, as a unit tile step. Zero
## where the question has no single answer.
##
## A corridor is sidewalk | road | sidewalk across its own axis, so a pavement tile has a kerb on
## one side and a frontage on the other, and which is which follows from the offset. Two cases
## deliberately answer zero rather than guessing:
##
## - **A junction**, where the tile is in both corridors at once and has a kerb on two sides. A
##   van parked in one is wrong whichever way it faces.
## - **Anything that is not pavement** — the carriageway itself, a park a calm zone painted over
##   the street, a closed tile. `is_street()` is not enough here: a corridor may not be there at
##   all, and a tile at a pavement offset can be grass.
##
## Overrides WorldMap.pavement_inward.
func pavement_inward(tile: Vector2i) -> Vector2i:
	if tile_at(tile) != GameEnums.TileType.SIDEWALK:
		return Vector2i.ZERO
	return _lattice.sidewalk_side_at(tile)

## The nearest road tile across the kerb from the sidewalk point `at`, as the point straight across
## the corridor from it: from either of the two sidewalk tiles beside one kerb it is the road tile
## against that kerb, the carriageway's first tile on that side, so the block-side tile and the
## kerb-side tile of a corridor's sidewalk answer the same tile. `Vector2.INF` where `at` is not on
## a sidewalk beside a carriageway, a point with no kerb in front of it.
##
## `pavement_inward()` points away from the carriageway, so the road lies the other way; how many
## tiles away it is follows from the point's offset in its corridor (`corridor_offsets()`): the
## tiles of the sidewalk band that remain between the point and the carriageway.
func kerb_across_from(at: Vector2) -> Vector2:
	var tile := world_to_tile(at)
	var inward := pavement_inward(tile)
	if inward == Vector2i.ZERO:
		return Vector2.INF
	var offsets := corridor_offsets(tile)
	var street := _lattice.streets(inward.x != 0)
	var offset := offsets.x if inward.x != 0 else offsets.y
	var tiles_to_the_road := (street.road_start() - offset if offset < street.road_start()
			else offset - (street.road_end() - 1))
	return at + (tile_to_world(tile - inward * tiles_to_the_road) - tile_to_world(tile))

## Walkable *and* open: what the player can actually use today. Anything choosing a place to
## put something — an event, a crowd agent, a resistance contact — wants this rather than
## `is_walkable`, or it will put it somewhere nobody can reach.
func is_open(tile: Vector2i) -> bool:
	return not _closed_tiles.has(tile) and is_walkable(tile)

## The lattice as a route search must see it: the streets this city never had, plus whatever
## today has shut on top of them.
##
## Every `StreetNetwork` call that takes a `closed` set wants this rather than the day's
## closures alone. Passing the closures by themselves lets a route run down the middle of a
## park, which overstates the redundancy — and route redundancy is not true by construction in a
## lattice with holes in it, so an overstatement is the whole of how it goes wrong.
func blocked_segments(closed_today: Dictionary = {}) -> Dictionary:
	if closed_today.is_empty():
		return _absent_segments.duplicate()
	var blocked := _absent_segments.duplicate()
	for key: Vector3i in closed_today:
		blocked[key] = true
	return blocked

## Whether the lattice really has this street. False for the ones a calm zone absorbed.
func has_street(key: Vector3i) -> bool:
	return not _absent_segments.has(key)

## **Every street this city's lattice really has**, in the lattice's own order: the network's
## segments less the ones a calm zone absorbed (`has_street()`). What the day's locations are laid out
## over (`DayLocations.lay_out()`).
func street_segments() -> Array[StreetNetwork.Segment]:
	var found: Array[StreetNetwork.Segment] = []
	for segment in _network.segments():
		if has_street(segment.key()):
			found.append(segment)
	return found

# ---------------------------------------------------------------------- lots ---

## The rect of *blocks* one lot covers — one block for almost everything, and a `CALM_ZONE_SHAPES`
## footprint for a zone. `block` may be any member of the lot; the answer is the same for all of
## them.
func lot_blocks(block: Vector2i) -> Rect2i:
	var anchor := anchor_of(block)
	return _zone_rects.get(anchor, Rect2i(anchor, Vector2i.ONE))

## How many blocks' worth of **calm ground** this lot has, which is what the sleepiness curve is a
## function of.
##
## It is the lot for open calm and **one** for a courtyard, however big the lot is, because what a
## courtyard offers is its court: a four-block apartment complex is 27 tiles by 30 of building
## with a court of twelve tiles by fourteen in the middle of it, and paying it the rate of a four-block park would
## make the smallest calm area in the city the slowest one in it.
##
## The answer is unchanged for every lot that existed before apartment complexes did — a
## single-block courtyard's lot is one block either way — so this generalises the old question
## rather than repricing anything. That is the same move `sleepiness_multiplier` itself was: the new
## question has to contain the old answer.
func calm_lot_blocks(block: Vector2i) -> int:
	if starting_purpose(anchor_of(block)) == GameEnums.BlockPurpose.COURTYARD:
		return 1
	var lot := lot_blocks(block)
	return lot.size.x * lot.size.y

## The tile rect one lot covers, streets between its blocks included.
func lot_rect(block: Vector2i) -> Rect2i:
	return _lattice.blocks_rect(lot_blocks(block))

## The block that stands for the lot this one belongs to. Identity for the 45 lots that are one
## block, and the anchor for the members of a zone.
func anchor_of(block: Vector2i) -> Vector2i:
	return _zone_anchor.get(block, block)

## Takes today's closed streets out of the network — the tiles genuinely cut off by the barriers,
## not the whole street on the assumption that they are. The barriers stand at the two mouths, and
## a street with an alley mouth or a courtyard archway opening onto its middle is still reachable
## from that side, whichever end the barriers seal; a street with no such opening is unreachable
## end to end exactly as it always was. `ReachabilityGrid` is what tells the two apart: flood the
## day's tiles from the doorstep with every barrier tile added on top, and whatever a closed
## street's own ground the flood never reaches is what goes in `_closed_tiles`.
##
## **A road dug up in one of them (`dug_up`) is barrier as well**: nobody walks over it, or on the ground between it and the
## street's end that nothing else opens on.
##
## Built once for every closure of the day together, not one at a time: whether a bypass survives
## can depend on ground a *different* closure also touches, so the barrier tiles of the whole set
## have to be down before any of them is judged.
##
## **Today's fenced park stays closed through it** (`_fenced_park`, `_fenced_tiles`), and counts as
## barrier for the flood like a street's mouths do. A `ParkClosure` among `closures` is the drawing
## of that ground's fence, not a street, so it adds nothing here: its ground is already in. A
## `_shut_calm` area that is not `_fenced_park` is not: its ground stays open, so it is not a barrier
## anything needs to route around.
func close_streets(closures: Array[RoadClosure], dug_up: Array[RoadDugUp] = []) -> void:
	_closed_tiles.clear()
	_dug_up_streets.clear()
	_day_record_version += 1
	_closed_tiles.merge(_fenced_tiles)
	var streets: Array[RoadClosure] = []
	for closure in closures:
		if not closure is ParkClosure:
			streets.append(closure)
	if streets.is_empty():
		return
	var barrier_tiles := _fenced_tiles.duplicate()
	for closure in streets:
		for mouth in closure.mouth_rects():
			for tile in rect_tiles(mouth):
				barrier_tiles[tile] = true
	for road in dug_up:
		_dug_up_streets[road.street_key()] = true
		for tile in road.tiles():
			barrier_tiles[tile] = true
	var grid := ReachabilityGrid.build(self)
	var reached := grid.flood([world_to_tile(doorstep_world_position())], barrier_tiles)
	for closure in streets:
		for tile in closure.tiles(self):
			if not grid.reaches(tile, barrier_tiles, reached):
				_closed_tiles[tile] = true

# --------------------------------------------------------------- conversion ---

## Where the swings of the park at `block` stand, the middle of the ground they cover, so that a caller can point at them rather
## than at the whole playground: what the park's own playground says (`ParkLayout.laid_out()`), INF where it has none.
func swing_position(block: Vector2i) -> Vector2:
	var park := park_layout(block)
	return park.laid_out().place_of(&"swing") if park != null and park.laid_out() != null else Vector2.INF

func tile_type_at_world(world_position: Vector2) -> GameEnums.TileType:
	return tile_at(world_to_tile(world_position))

## Whether `world_position` is calm ground at all — park, forest, quiet square, courtyard or
## playground — for the run log's arrivals and the debug readout, which want the yes or no. The baby
## asks how fast the sleepiness fills instead (`City.sleepiness_multiplier()`), because calm ground
## is a rate to it rather than a kind of place.
func is_calm_zone(world_position: Vector2) -> bool:
	return Tile.is_calm(tile_type_at_world(world_position))

## Whether `world_position` is on an alley tile, for the baby's decay (`City.is_alley()`) and the
## debug readout, which want the yes or no.
func is_alley(world_position: Vector2) -> bool:
	return Tile.is_alley(tile_type_at_world(world_position))

## The home's first tile (`_home_rect`'s corner): where a flood from home starts.
func home_tile() -> Vector2i:
	return _home_rect.position

func home_world_position() -> Vector2:
	return tile_rect_to_world(_home_rect).get_center()

## Where a day starts and ends: the pavement outside the front door, not the doorway
## itself. Spawning in the doorway drew her standing on top of the door.
func doorstep_world_position() -> Vector2:
	var tile := Vector2i(_home_rect.position.x, _home_rect.end.y)
	var beside := tile + Vector2i.RIGHT
	if is_walkable(beside):
		return (tile_to_world(tile) + tile_to_world(beside)) * 0.5
	return tile_to_world(tile)

## The sidewalk tiles below the notch her door stands in, the ones she comes out onto.
func doorstep_tiles() -> Array[Vector2i]:
	var tile := Vector2i(_home_rect.position.x, _home_rect.end.y)
	var found: Array[Vector2i] = [tile]
	if is_walkable(tile + Vector2i.RIGHT):
		found.append(tile + Vector2i.RIGHT)
	return found

## **Where stepping out of her front door, facing south, puts her**: centred under the door (the door
## stands at the middle of the notch's back wall, the notch being two tiles wide), half a tile below
## its foot, on the notch's first row. Where she is put down on every day that starts at her door; the
## day's end, the flood from home and everything else that anchors on her door's street keep
## `doorstep_world_position()`, the sidewalk below the notch.
func stepping_out_position() -> Vector2:
	var notch := tile_rect_to_world(_home_rect)
	return Vector2(notch.get_center().x, notch.position.y + Tuning.TILE_SIZE * 0.5)

# ------------------------------------------------------------ block purpose ---

## What a block was generated as. Fixed for the run — building heights, alley chances and
## the resistance's placements all key off this rather than off today's purpose.
func starting_purpose(block: Vector2i) -> GameEnums.BlockPurpose:
	var plan: BlockPlan = _block_plans.get(block)
	return plan.starting_purpose() if plan else GameEnums.BlockPurpose.RESIDENTIAL

## The lot nearest a world position, named by one of its blocks. Events happen on streets,
## between blocks, so "which block did this happen to" is nearest-centre rather than
## containment — and it is nearest *lot* centre, so a fire on the edge of a four-block park is
## attributed to the park rather than to one quarter of it that has no arc of its own.
func block_at(world_position: Vector2) -> Vector2i:
	var best := Vector2i.ZERO
	var closest := INF
	for block: Vector2i in _block_plans:
		var centre := tile_rect_to_world(lot_rect(block)).get_center()
		var distance := centre.distance_squared_to(world_position)
		if distance < closest:
			closest = distance
			best = block
	return best

## The lot whose ground `world_position` is on, named by its anchor block: what asks which park she is in asks this.
## `block_at()` names the lot with the nearest middle, which along the rim of a park of several blocks is a house block
## across the street. A place on a street answers the block before it, which for a street a zone absorbed is the
## zone's own.
func lot_holding(world_position: Vector2) -> Vector2i:
	return anchor_of(_lattice.block_of(world_to_tile(world_position)))

## Repaints every block interior for the purposes `state` currently holds, and re-derives
## the things that follow from them.
##
## **The one thing about a `CityMap` that is not fixed for the run.** The street lattice, the block
## boundaries, the carves and the building footprints all are — this only ever swaps the *ground*
## inside a block's open rect, so no repaint can disconnect the city or make a wall appear where a
## route used to be. What changes is what a place is worth walking to.
##
## **And which of the calm areas she has used are taken off today's route tree** (`_shut_calm`),
## last, from whatever `set_spent_calm()` handed over: `ClosurePlanner.calm_to_shut()` decides it
## against the ground just painted, so the route tree, the region plan and the closures that follow
## all plan around it. A shut area's ground is left exactly as its purpose paints it — it stays
## calm, walkable ground; only `_fenced_park`, if one is chosen today, is actually closed.
func repaint(state: CityState, trace: RunTrace = null) -> void:
	# Yesterday's closures and ground are replaced below, so what has read the per-day records
	# (`CrowdPockets`, `ClearGround`) reads them again, whether or not today closes a street.
	_day_record_version += 1
	_dug_up_streets.clear()
	if not _recipe_dawn_tiles.is_empty():
		_tiles = _recipe_dawn_tiles.duplicate()
		_tiles_by_type.clear()
		_closed_tiles.clear()
		_shut_calm.clear()
		_shut_tiles.clear()
		_fenced_tiles.clear()
		_fenced_park = Vector2i(-1, -1)
		_fenced_park_act = 0
		_recompute_calm(state)
		_shut_the_spent_calm(state, trace)
		return
	# Two passes, and the split is what makes a four-block calm zone possible: one lot's ground
	# now covers blocks that are not its own, so a single pass that cleared each lot immediately
	# before painting it would have whichever block came later in the dictionary punch a
	# building-shaped hole in the park next door. Clear everything, then paint everything.
	for y in Tuning.CITY_BLOCKS.y:
		for x in Tuning.CITY_BLOCKS.x:
			fill_rect(_lattice.block_rect(Vector2i(x, y)), GameEnums.TileType.BUILDING)
	for block: Vector2i in _block_plans:
		_repaint_block(block, state.purpose_of(_block_plans, block))
	# The home notch is carved out of a block interior, so it has to go back on top.
	if _home_rect.size != Vector2i.ZERO:
		fill_rect(_home_rect, GameEnums.TileType.HOME)
	_tiles_by_type.clear()
	# Yesterday's closures are gone before today's are planned; the planner needs to see the
	# whole lattice to decide what it can afford to take out of it.
	_closed_tiles.clear()
	_shut_calm.clear()
	_shut_tiles.clear()
	_fenced_tiles.clear()
	_fenced_park = Vector2i(-1, -1)
	_fenced_park_act = 0
	_recompute_calm(state)
	_shut_the_spent_calm(state, trace)

## Decides today's `_shut_calm` — and, at most once a run, `_fenced_park` — from what
## `set_spent_calm()` and `set_fenced_park_state()` handed over, and forgets both handovers. The
## park day 12 sends her to is never shut or fenced on its day (`CityState.is_forced_open()`): the
## day's own task is in it.
##
## **An existing fence outlives the day that chose it.** If `run.facts().fenced_park()` already names a
## block fenced this act, `calm_to_shut()` is handed it as already off the tree and its ground as
## already closed, so every guarantee it asks of a used area is asked with the fence standing, and it
## is carried into `_shut_calm` and
## `_fenced_tiles` unconditionally, so the barriers stand every day of the act regardless of whether
## it is still in `spent`. **A new fence needs act III or later and nothing chosen yet**: the first
## area `calm_to_shut()` accepts is the one the run ever fences, and every other used area — today's
## and every later day's — is left to `DawnSpoilers` instead.
func _shut_the_spent_calm(state: CityState, trace: RunTrace = null) -> void:
	var spent := _spent_for_the_next_repaint
	_spent_for_the_next_repaint = []
	var has_fenced_this_run := _fenced_park_state.x >= 0
	var already_fenced := has_fenced_this_run \
			and _fenced_park_state_act == _act_for_the_next_repaint
	if already_fenced:
		_fenced_park = _fenced_park_state
		_fenced_park_act = _fenced_park_state_act
	if spent.is_empty() and not already_fenced:
		return
	var protected: Array[Vector2i] = []
	for block in _calm_blocks:
		if state.is_forced_open(block):
			protected.append(block)
	var carried := _fenced_park if already_fenced else Vector2i(-1, -1)
	_shut_calm = ClosurePlanner.calm_to_shut(self, spent, protected, trace, carried)
	if already_fenced:
		_shut_calm.append(_fenced_park)
	elif not has_fenced_this_run and _act_for_the_next_repaint >= 3 and not _shut_calm.is_empty():
		_fenced_park = _shut_calm[0]
		_fenced_park_act = _act_for_the_next_repaint
	if _shut_calm.is_empty():
		return
	for block in _shut_calm:
		for tile in rect_tiles(ClosurePlanner.calm_area_rect(self, block)):
			if is_walkable(tile):
				_shut_tiles[tile] = true
	if _fenced_park.x >= 0:
		for tile in rect_tiles(ClosurePlanner.calm_area_rect(self, _fenced_park)):
			if is_walkable(tile):
				_fenced_tiles[tile] = true
	_recompute_calm(state)
	_closed_tiles.merge(_fenced_tiles)
	_day_record_version += 1

func _repaint_block(block: Vector2i, purpose: GameEnums.BlockPurpose) -> void:
	var layout: BlockLayout = _block_layouts.get(block)
	if not layout:
		return
	if layout.has_open_ground():
		fill_rect(layout.open_ground(), open_tile_for(purpose))
	if purpose == GameEnums.BlockPurpose.PARK and layout.has_playground():
		fill_rect(layout.playground_rect(), GameEnums.TileType.PLAYGROUND)
	if layout.has_square():
		fill_rect(layout.square_rect(), GameEnums.TileType.SQUARE)
	if layout.has_alley():
		fill_rect(layout.alley_rect(), GameEnums.TileType.ALLEY)
	for archway in layout.passage_rects():
		fill_rect(archway, GameEnums.TileType.ALLEY)

## The ground a purpose puts in its open rect. Everything degraded lands on `SPOILED`,
## which is the whole idea: the same ground, no longer worth walking to.
static func open_tile_for(purpose: GameEnums.BlockPurpose) -> GameEnums.TileType:
	match purpose:
		GameEnums.BlockPurpose.PARK:
			return GameEnums.TileType.PARK
		GameEnums.BlockPurpose.FOREST:
			return GameEnums.TileType.FOREST
		GameEnums.BlockPurpose.QUIET_SQUARE:
			return GameEnums.TileType.QUIET_SQUARE
		GameEnums.BlockPurpose.COURTYARD:
			return GameEnums.TileType.COURTYARD
		_:
			return GameEnums.TileType.SPOILED

## Re-reads which blocks are calm and which playgrounds are open from `state`, after a block's
## purpose changed during the day — day 12's park, taken once she has reached its swing. No ground
## is repainted: the park stays grass while the police cordon it off (`ParkCordon`).
func recompute_calm(state: CityState) -> void:
	_recompute_calm(state)

## Only `_fenced_park` is left out of the calm, and so is its playground — a merely-`_shut_calm` area
## stays calm ground, spoiled rather than gone (see `_shut_calm`'s own doc).
func _recompute_calm(state: CityState) -> void:
	_calm_blocks = state.calm_blocks(_block_plans)
	if _fenced_park.x >= 0:
		_calm_blocks.erase(_fenced_park)
	_playgrounds.clear()
	for block in _calm_blocks:
		if state.purpose_of(_block_plans, block) != GameEnums.BlockPurpose.PARK:
			continue
		var layout: BlockLayout = _block_layouts.get(block)
		if layout and layout.has_playground():
			_playgrounds.append(layout.playground_rect())

# --------------------------------------------------------------- traversal ---

## `TileType -> 1` where the ground can be walked on, so the sweep below can ask by index
## rather than by call. `Tile.is_walkable` stays the one place that decides it.
static var _WALKABLE: PackedByteArray = _lut(Tile.is_walkable)
static var _CALM: PackedByteArray = _lut(Tile.is_calm)

## Sized by the largest value rather than by the count of them, so an enum that later gains an
## explicit value cannot quietly index past the end or read a gap as "no".
static func _lut(predicate: Callable) -> PackedByteArray:
	var highest := 0
	for value: int in GameEnums.TileType.values():
		highest = maxi(highest, value)
	var lut := PackedByteArray()
	lut.resize(highest + 1)
	for value: int in GameEnums.TileType.values():
		lut[value] = 1 if predicate.call(value as GameEnums.TileType) else 0
	return lut

## Walking distance in tiles from `from` to every reachable walkable tile, as a flat grid
## indexed `y * size.x + x`. Negative where the tile cannot be reached. Read it with
## `reaches()` and `distance_at()` rather than indexing it by hand.
##
## Flat rather than a `Vector2i -> int` dictionary because this is the most-run piece of arithmetic
## in the project: `CityGenerator.validation_problems()` sweeps it twice per generation attempt and
## `EventScheduler` once more for every day it plans. A dictionary hashes a Variant about fifty
## thousand times to answer a question the tile grid answers by index, and the four neighbour steps
## are written out rather than looped for the same reason — the loop's own bounds test costs more
## than the arithmetic it guards.
func walk_field(from: Vector2i, blocked: Dictionary = {}) -> PackedInt32Array:
	return walk_field_from([from], blocked)

## Multi-source version: distance to the nearest of `sources`. One sweep answers
## "how far is the nearest park from anywhere", which is how the home is placed.
func walk_field_from(sources: Array, blocked: Dictionary = {}) -> PackedInt32Array:
	var width := _size.x
	var cells := width * _size.y
	var field := PackedInt32Array()
	field.resize(cells)
	field.fill(UNREACHED)
	for tile: Vector2i in blocked:
		if in_bounds(tile):
			field[tile.y * width + tile.x] = BLOCKED
	for tile: Vector2i in post_tiles():
		if in_bounds(tile):
			field[tile.y * width + tile.x] = BLOCKED

	var queue := PackedInt32Array()
	queue.resize(cells)
	var tail := 0
	for tile: Vector2i in sources:
		if not in_bounds(tile) or _WALKABLE[_tiles[tile.y * width + tile.x]] == 0:
			continue
		var index := tile.y * width + tile.x
		if field[index] != UNREACHED:
			continue
		field[index] = 0
		queue[tail] = index
		tail += 1

	var head := 0
	while head < tail:
		var index := queue[head]
		head += 1
		var next_distance: int = field[index] + 1
		# The row's own ends for left and right — the grid is one array, so a step off the left
		# edge lands on the right end of the row above and would walk through the boundary wall.
		var x := index % width
		if x > 0 and field[index - 1] == UNREACHED and _WALKABLE[_tiles[index - 1]] == 1:
			field[index - 1] = next_distance
			queue[tail] = index - 1
			tail += 1
		if x < width - 1 and field[index + 1] == UNREACHED and _WALKABLE[_tiles[index + 1]] == 1:
			field[index + 1] = next_distance
			queue[tail] = index + 1
			tail += 1
		if index >= width and field[index - width] == UNREACHED \
				and _WALKABLE[_tiles[index - width]] == 1:
			field[index - width] = next_distance
			queue[tail] = index - width
			tail += 1
		if index + width < cells and field[index + width] == UNREACHED \
				and _WALKABLE[_tiles[index + width]] == 1:
			field[index + width] = next_distance
			queue[tail] = index + width
			tail += 1
	return field

## Whether a sweep reached a tile. Out of bounds is not reached rather than an error, which is
## what every caller means by it.
func reaches(field: PackedInt32Array, tile: Vector2i) -> bool:
	return in_bounds(tile) and field[tile.y * _size.x + tile.x] >= 0

## Whether a sweep reached a calm tile outside `besides`: the same as asking `reaches()` of each of
## `calm_tiles()` that `besides` does not hold, without listing them, so the scan ends at the first
## calm tile reached.
func reaches_calm_outside(field: PackedInt32Array, besides: Rect2i) -> bool:
	var width := _size.x
	for index in _tiles.size():
		if _CALM[_tiles[index]] == 1 and field[index] >= 0 \
				and not besides.has_point(Vector2i(index % width, index / width)):
			return true
	return false

## How far a sweep had to walk to a tile, or -1 if it never got there.
func distance_at(field: PackedInt32Array, tile: Vector2i) -> int:
	if not in_bounds(tile):
		return -1
	return maxi(-1, field[tile.y * _size.x + tile.x])

## How many tiles a sweep reached.
func reach_count(field: PackedInt32Array) -> int:
	var total := 0
	for distance in field:
		if distance >= 0:
			total += 1
	return total

func _count_walkable() -> int:
	var total := 0
	for type in _tiles:
		total += _WALKABLE[type]
	return total

## `_count_walkable()` less the tiles a post stands on, which are walkable ground nobody can stand
## on (`post_tiles()`): what a sweep from the home (`walk_field()`) can reach at most.
func count_standable() -> int:
	var total := _count_walkable()
	for tile: Vector2i in _blocked.tiles_of(Mover.POSTS):
		if in_bounds(tile):
			total -= _WALKABLE[_tiles[tile.y * _size.x + tile.x]]
	return total

## Every calm tile in the city right now. It is the only ground a day can be won on, so it is what
## "how hard is today" actually means.
func calm_tiles() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var width := _size.x
	for index in _tiles.size():
		if _CALM[_tiles[index]] == 1:
			result.append(Vector2i(index % width, index / width))
	return result

## Shortest walking distance from the home to any calm tile, or -1 if unreachable.
func home_to_nearest_calm() -> int:
	var field := walk_field_from(calm_tiles())
	var best := -1
	for tile in rect_tiles(_home_rect):
		var distance := distance_at(field, tile)
		if distance >= 0 and (best == -1 or distance < best):
			best = distance
	return best

## Walkable tiles immediately outside a lot — its pavement, effectively. Used to place
## things "at" a district when the district itself is solid building.
func perimeter_tiles(block: Vector2i) -> Array[Vector2i]:
	var lot := lot_rect(block)
	var found: Array[Vector2i] = []
	for x in range(lot.position.x - 1, lot.end.x + 1):
		for y: int in [lot.position.y - 1, lot.end.y]:
			var tile := Vector2i(x, y)
			if is_walkable(tile):
				found.append(tile)
	for y in range(lot.position.y, lot.end.y):
		for x: int in [lot.position.x - 1, lot.end.x]:
			var tile := Vector2i(x, y)
			if is_walkable(tile):
				found.append(tile)
	return found

## Every tile of a given type, as `tile_at()` answers it. Cached, since the scheduler samples these
## every day; each writer of the tiles drops the lists it can change, and each switch of the recipe
## window or the stretch drops them all, so a list is never the other state's.
func tiles_of_type(type: GameEnums.TileType) -> Array[Vector2i]:
	if _tiles_by_type.has(type):
		return _tiles_by_type[type]
	var found: Array[Vector2i] = []
	for y in _size.y:
		for x in _size.x:
			if tile_at(Vector2i(x, y)) == type:
				found.append(Vector2i(x, y))
	_tiles_by_type[type] = found
	return found

var _tiles_by_type := {}

func rect_tiles(rect: Rect2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			result.append(Vector2i(x, y))
	return result
