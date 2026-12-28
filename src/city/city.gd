class_name City
extends CityDressing
## Turns a CityMap into a scene: ground, buildings, props, boundary, and the answers the
## baby needs about the ground it is standing on.
##
## The `Ground` child owns the freeable ground chunks; with the decals and the buildings' shadows it
## draws on `DrawLayer.Layer.GROUND`, under every other layer the city hosts (`add_entity()`).
##
## **A building stands among the entities at the south edge of its lot, walls and roof as one
## picture** (docs/CITY.md, "Rendering"). Whoever stands with their feet north of that edge, beside
## the building or behind it, is hidden by it as far as their picture reaches over the lot, and so
## is their shadow, since the shadows lie on a layer under every entity; whoever stands south of it,
## in front of the wall, is drawn over the wall and the roof both. Nothing walkable lies in a lot
## (`tests/test_generator.gd`), so nobody's feet are ever between the two, and one foot at the south
## edge is right on every side of the building. What reaches over a lot's edge from the ground
## beside it is what is wide: a lorry's picture (60px, against the 16px from a tile's centre to the
## edge), her pram drawn 24px out in front of her, a shadow cast to the west. A person's picture
## (18px) from a tile's centre does not. **Behind the building it is the roof that reaches over the
## ground**, `CitySizes.roof_reach()` px over the sidewalk there (`_roof_reach_over()`), and hides the feet of
## whoever walks along it.
##
## **What warns is drawn over the buildings**: her own marks and the thought over her are on
## `DrawLayer.Layer.WARNING`. Roof equipment and the power station's two stacks are children of
## their building, so they sort with it.

## How many floors a building rolls, by its district: one to three for every house and public building
## *(inbox #2568: "I think one to three floors are okay. four might be too much")*. The lot's depth takes floors
## from it, never the roof's rows (`LEAST_ROOF_ROWS`).
const _FLOORS := {
	GameEnums.BlockPurpose.RESIDENTIAL: Vector2i(2, 3),
	GameEnums.BlockPurpose.COURTYARD: Vector2i(2, 3),
	GameEnums.BlockPurpose.COMMERCIAL: Vector2i(2, 3),
	GameEnums.BlockPurpose.INDUSTRIAL: Vector2i(1, 2),
	GameEnums.BlockPurpose.CIVIC: Vector2i(3, 3),
	# The tallest thing in the city, and it is meant to be: a big building is what a player
	# navigates by, so its lowest is higher than any other district's highest.
	GameEnums.BlockPurpose.BIG_BUILDING: Vector2i(5, 6),
	GameEnums.BlockPurpose.PARK: Vector2i(1, 1),
	GameEnums.BlockPurpose.FOREST: Vector2i(1, 1),
	GameEnums.BlockPurpose.QUIET_SQUARE: Vector2i(1, 1),
}
## **The fewest rows of roof a building keeps**, whatever height its district rolls: a house is as deep as its
## roof, and three rows are 5.5 m, a room and a hallway behind the front *(inbox #2506: "the block sizes need
## to be bigger to fit some reasonable house size")*. The wall gives way, but never its one floor,
## so a lot of four rows keeps two of each.
const LEAST_ROOF_ROWS := 3
## How many floors her own building has, fixed rather than rolled, so the block looks the same on every seed,
## and one for each floor of the escape's building from the street up: the lobby and the two hallways over it
## (`tests/test_home_block.gd` counts them off the escape's own plan), the top one hers, where the escape
## begins (PLAYTEST-131), and the neighbor's (`Building.neighbor_window_floor()`).
const HOME_BUILDING_FLOORS := 3
const BOUNDARY_THICKNESS := 64.0

const EXCITEMENT_DECAY_ALLEY_MULTIPLIER := 0.58

## Layered on top of the ground's own multiplier for the rest of a day once the resistance's
## package is picked up (`run.resistance().is_carrying_package()`) — the one cost in the subquest
## that is deferred and total rather than local, so it changes the afternoon's routing rather than
## one minute of it. It sits between an alley's multiplier
## (`EXCITEMENT_DECAY_ALLEY_MULTIPLIER`, 0.58) and a main road's
## (`EXCITEMENT_DECAY_MAIN_ROAD_MULTIPLIER`, 0.02), harsher than an alley's because this is a
## decision she made, not ground she has to cross. Nothing re-derives it when the ground
## multipliers move.
const RESISTANCE_PACKAGE_DECAY_MULTIPLIER := 0.5

const EXCITEMENT_DECAY_PRECINCT_MULTIPLIER := 1.5

## What the **ground** does to the decay, best to worst: calm, precinct, ordinary street, alley,
## main road.
##
## This is what makes a route a **recovery rate** rather than only a set of things to walk past,
## and what makes a precinct worth walking to although it is loud: a retail street is busy, and it
## is still the best place in the city that is not a park to bring a meter down.
##
## **The multipliers are ratios and the absolute rates are the design**, so a change to the walking
## rate above moves every one of these to keep its own ground where it was put:
##
##     calm 12.0/s   precinct 9.0/s   street 6.0/s   alley 3.5/s   main road 0.12/s
##
## The park has to read on *both* bars, not just the sleepiness one — half of "this is working" is
## the excitement visibly falling away as she walks in under the trees. **Its floor is that a park
## must stay a place rather than a switch**: at 12.0/s a full meter takes eight and a third seconds
## to clear, which is long enough to be somewhere she walks to and stays in. Much faster and the
## park is a button she taps.
##
## The main road is the same sentence inverted, and nearly all the way there: it is the one ground
## in the city that gives back next to nothing, at any density, which is most of what "a main road
## is crossed, not walked" means arithmetically — walking it for any stretch is walking ground that
## does not recover rather than ground that merely recovers slowly. `tests/probes/m117_decay.gd`'s
## main-road leg reads +5.69/s net on day 1 and +1.36/s on day 9, three seeds each: even where the
## spine has thinned to the lightest traffic of the run, it still costs rather than gives anything
## back.
##
## **It is the lever that holds the spine's own price**, because it is the one number exclusive to
## this corridor — the pedestrian field above only reaches `Tuning.PEDESTRIAN_OUTER_RADIUS` now, short
## enough that the arterial's own crowd noise cannot carry that price alone, and a louder car would
## be loud on every street it also drives down rather than only this one. Crossing the road stays a
## soft block rather than a wall: `tests/crowd_rig.gd`'s worst-of-eight crossing reads 27.76 of a
## hundred-point meter, comfortably under half, because the same short pedestrian reach that costs
## the ground its own recovery also lightens what a crossing itself loads.
##
## **An alley sits between the two** — pressured ground rather than a shortcut to recovery, which
## is what keeps `Baby.EXCITEMENT_FROM_ALLEY` (3.0/s of constant dread) meaning something: it sits just
## under the 3.5/s an alley gives back, so an empty alley is very nearly flat and is never quite
## recovery.
const EXCITEMENT_DECAY_CALM_ZONE_MULTIPLIER := 2.0

const EXCITEMENT_DECAY_MAIN_ROAD_MULTIPLIER := 0.02

@onready var _entities: Node2D = $Entities
@onready var _buildings_layer: Node2D = $Buildings
## The ground layer the residency prepares and evicts region by region (`SceneryResidency.update()`
## reads it to do so), and the clock the buildings' animation phase follows.
@onready var scenery_ground: SceneryGround = $Ground
@onready var _decals: CityDecals = $Decals
@onready var _building_shadows: BuildingShadows = $BuildingShadows
## What lies in shadow on the roofs and falls from them onto the street, or null under
## `--skip shadows`; made by `_spawn_buildings()`.
var _roof_shadows: RoofShadows = null

var _map: CityMap
## How everything that moves over `map` moves (`Navigator`): built over the map by `build()` and
## held here for as long as the city stands, so the events, the crowd and whatever else moves over
## the map share the one (`navigator()`).
var _navigator: Navigator

## The map `build()` was handed: the streets, blocks and tiles this city stands on.
func map() -> CityMap:
	return _map

## How everything that moves over `map` moves: the navigator `build()` made, which the builder hands
## to the events and the crowd, and `main` to the resistance.
func navigator() -> Navigator:
	return _navigator

## Today's streets as dawn left them (`DayStreets`): the route tree, the region wall and doors, the
## closures and the region a siting reads. Made with the city, written only by the city's dawn
## (`_close_streets()`, `start_recipe_day()`), and handed to whoever asks (`streets()`).
var _streets := DayStreets.new()
## How every building's front is divided into bays and floors: the city's one grid, handed to each
## building as it is made (`Building._init()`).
var _front_grid := FrontGrid.new()
## The run's laid tutorial walks, worked out once for the run's city in the composition root and handed
## in before `build()` (`use_tutorial_walks()`), or null for a city handed none.
var _tutorial_walks: TutorialWalks = null
## The run's catalogue (`EventCatalogue`), handed to `build()`: the rows the region wall's doors
## and the day's closures are planned with (`RegionPlanner.plan_day()`,
## `ClosurePlanner.plan_day()`).
var _rows: EventCatalogue = null
## Where the city and the day's closures write their own account for the run log — handed in by
## `equip()` before `build()`, which hands it on to the fronts; silent until then.
var _trace := RunTrace.new()

# ------------------------------------------------- handed in before build() reads them ---
## How this city draws and schedules its own ground and scenery, handed in by whoever builds it —
## `main`, from the run's configuration — before `build()` reads them (`equip()`,
## `use_ground_recipe()`, `use_run()`, `schedule_scenery()`, `leave_out()`). The defaults are an
## ordinary run's, which is what a test's own city gets. What moves on the city is stood by
## `SimulationBuilder`, which `main` equips the same way.

## How a needed nearby ground region is scheduled (`--ground-mode`). See `SceneryGround.Mode`.
var _ground_mode := SceneryGround.Mode.ONE
## A scripted recipe's frame-locked playback, handed on to the residency
## (`SceneryResidency.lock_to_frames()`).
var _frame_locked := false
## How strongly lit windows shine (`let_windows_shine()`).
var _window_shine := 0.0
## `--skip shadows`: what a frame reading leaves out of the city's own drawing. See
## `DevFlags.skip_words()`.
var _skip_shadows := false
## Where the scenery queue charges its time to the frame record, handed in by `equip()`; the null
## sink until then.
var _timing := FrameTiming.new()
## The lights on the spine. Held here because both the traffic and the signal heads read it, and
## advanced by `Crowd`, which is the thing a rig steps — see `Crowd.step()`.
var _signals: TrafficSignals
var _daylight: CanvasModulate
## How many times a day more of the city's windows light up, and the step of the light they last did at.
const _LIGHT_STEPS := 12.0
var _windows_lit_for := -1.0
## Whether the street lamps are lit and how strong their light is, which each of them hears
## (`_spawn_street_lamps()`).
var _street_lamps := StreetLamps.new()
## The light of the day (`set_daylight()`) and how far a blast lifts it (`light_the_sky()`), which
## the daylight's colour is made of (`_show_the_light()`).
var _light_of_the_day := Color.WHITE
var _sky_lit := 0.0
var _act := 1
## Today's day number, read by `_paint_ground()` for the crack level `GroundTiles` picks —
## `Tuning.degradation_for(_day)`. 1 (no degradation) until `start_day()` sets it, which happens
## before a player ever sees the city `build()` painted it with.
var _day := 1
## The scene's TileSet is the immutable source for every daily repaint. Reusing the Ground layer's
## current TileSet would feed a prior day's composed grass atlas back into the compositor.
var _authored_ground_tile_set: TileSet
var scenery: SceneryResidency
## The walk whose kerbs are tinted (`tint_the_route()`): the day's tree, or the escape's chains once
## they are planned. Null until one is handed in, and again after every repaint of the ground.
var _tinted_route: RouteSource = null
## Rebuilt every day from the block purposes; freed and replaced wholesale.
var _props: Array[Node2D] = []
## Today's garbage, null until it is put out (`put_out_the_garbage()`), and the prop each sack and heap of it is drawn as.
var _sacks: GarbageSacks = null
var _garbage: Dictionary[GarbageSacks.Placed, Prop] = {}
## Whether this city holds the garbage's page.
var _holds_garbage := false
## Today's park's people (`ParkFigure`), stood by `people_the_parks()` once the day's plan is made
## and taken down with yesterday's props (`_dress_blocks()`).
var _park_people: Array[ParkFigure] = []
## The parks dressed today, each with its benches and its swings by where who sits there is placed (`ParkThing`).
## Rebuilt with the props.
var _park_seats: Dictionary[Vector2i, Dictionary] = {}
## The barriers and wreckage that say which streets today closed (`_streets.closures()`). Rebuilt
## daily.
var _closure_nodes: Array[Node] = []
## The ground under today's barriers, roads dug up and cranes, which the garbage keeps off (`put_out_the_garbage()`).
var _ground_shut_off: Array[Rect2] = []
## Fixed for the run — only their condition changes.
var _buildings: Array[Building] = []
## What moves behind their windows, null in a city with no house.
var _room_runner: RoomRunner = null
## The run the city stands in, handed in rather than reached for through a global: what is
## pasted on the walls (`posters`), the scars and block arcs a lost day gives back
## (`attempt_spend`), whether the pram carries the package (`resistance`), and the seed and day
## streams the walls are pasted from, which `PosterWalls` is handed in turn. Whoever builds the city
## hands it over before `build()` (`use_run()`, from `main._new_city()` or `RunCity` in a test);
## `build()` refuses a city without it.
var _run: RunState = null
## The ground's composition recipe, read from disk once per process: `main._new_city()` hands the
## one the sitting holds (`use_ground_recipe()`), so every day's city composes from the same read. A
## city nobody handed one (a suite's) reads the file itself, once.
var _ground_recipe := GroundRecipe.new()
## The baked atlas pages this city and everything it builds draw from (`AtlasLibrary`):
## `equip()` hands the sitting's, and the city hands it on to its buildings, props,
## exits, lights, markers, ground and decals. `main` and `RunCity` hand it in; `build()` refuses a
## city never equipped.
var _atlas: AtlasLibrary = null
## What the screen shows, for what of the city moves on its own (`use_the_drawn_view()`).
var _drawn_view := DrawnView.new()
## What the decals, every vent's turning rotor, every closure piece and the park's people lay their
## pictures through (`SceneryDrawer`): the one drawer, handed to the decals, to every closure piece, to
## each of those people and, inside the roof drawer, to every building.
var _scenery_drawer := SceneryDrawer.new()
## What every shadow of the buildings and the roofs is filled through. See `draw_shadows_through()`.
var _shadow_drawer := ShadowDrawer.new()
## Fixed for the run, from the map's fixtures (`CityMap.fixtures()`) — unlike `_props`, never rebuilt daily: a
## street tree is frontage, not a block's own purpose, so it stands whatever the block behind it
## becomes.
var _street_trees: Array[Prop] = []
## The same props, keyed by the pit tile they stand in — what `refresh_street_trees()` looks a
## fallen tree's own pit up in. Keyed by tile rather than by world position because that is what
## the planners hand back, and a float position is not a key.
var _street_tree_pits := {}

## The main road's traffic lights' heads, keyed by where each stands: a day's region wall may take one down
## (`_show_the_signal_heads()`).
var _signal_heads: Dictionary[Vector2, TrafficLight] = {}

## Her street door, shut.
const DOOR_TEXTURE := &"illustrated/house-fronts/her_door_shut"
## The same door sealed after the raid, on the same canvas (`CityKit.her_door()`).
const SEALED_DOOR_TEXTURE := &"illustrated/house-fronts/her_door_sealed"
## It standing open.
const OPEN_DOOR_TEXTURE := &"illustrated/house-fronts/her_door_open"
## The sealed one standing open for her to step out of, in its own state.
const SEALED_OPEN_DOOR_TEXTURE := &"illustrated/house-fronts/her_door_sealed_open"
## `run.attempt_spend().scars()` id for the sealed street door, recorded at the doorstep by
## `ResistanceHappenings._maybe_raid()` once the raid actually arrives. No `since_day` comparison
## is needed the way `DawnMasts.SILENCED_MAST` reads one: `_spawn_home()` and `start_day()`'s
## `_sync_home_door()` both run after `RunCalendar.begin_day()`'s dawn photograph, so the
## scar's mere presence already answers "sealed as of this dawn" for every day after the one it
## was added on, and the moment it happens on its own day is `CityFronts.seal_home_door()`'s,
## called live.
const SEALED_DOOR_SCAR := "sealed_door"
## The street door sprite `_spawn_home()` built, kept so the dawn can put it right
## (`_sync_home_door()`) and handed to the fronts, which swap its texture live the moment day 10's
## raid actually arrives (`CityFronts.seal_home_door()`), instead of waiting for a day that never
## rebuilds it — `build()` runs once for the whole run (see the class doc).
var _home_door: HomeDoor
## The fronts the run's story changes (`CityFronts`), over `_buildings` and `_home_door`: built in
## `build()` once both stand, asked by the city's own dawn dressing, and handed to whoever asks
## (`fronts()`). Null before `build()`.
var _fronts: CityFronts

## The sealed/unsealed fact survives unloading; only the Sprite's texture reference is resident.
class HomeDoor extends Sprite2D:
	## How much of the opening in the wall the window over the leaf takes, in px, which nobody comes out through.
	const LIGHT_OVER_IT := 7.0
	## The city's library, handed before `picture` is first set.
	var atlas: AtlasLibrary
	## Its standing with the scenery residency, which the city registers it with (`residence()`).
	var _residence := SceneryResidence.new(self, _scenery_bounds, _apply_residence)
	## Which of its four states it stands in, named by that state's lit picture; with the power out it shows the
	## same state's dark one (`switch_power()`).
	var picture: StringName:
		set(value):
			picture = value
			_apply_residence(_residence.is_resident())
	var _powered := true

	## What the scenery residency asks of the door: whether its picture is resident, the ground it
	## covers, and the switch between the two.
	func residence() -> SceneryResidence:
		return _residence

	## Takes the door's picture back from the atlas when it turns resident, and drops it when it
	## stops being.
	func _apply_residence(resident: bool) -> void:
		texture = atlas.region(_shown()) if resident else null

	func _scenery_bounds() -> Rect2:
		return Rect2(global_position + offset, Vector2(AtlasTable.baked().native_size(picture)))

	## Puts the lamps behind its panes out, or back on.
	func switch_power(on: bool) -> void:
		_powered = on
		_apply_residence(_residence.is_resident())

	## The way through its open leaf, in world px, from under the light over it down to the foot of the wall it is in.
	func doorway() -> Rect2:
		var opening: Rect2 = CityKit.her_door(true, false).openings()[0].grow_side(SIDE_TOP, -LIGHT_OVER_IT)
		return Rect2(global_position + opening.position - Vector2(CityKit.BAY * 0.5, 0.0), opening.size)

	func _shown() -> StringName:
		return CityKit.her_door(picture in [OPEN_DOOR_TEXTURE, SEALED_OPEN_DOOR_TEXTURE],
				picture in [SEALED_DOOR_TEXTURE, SEALED_OPEN_DOOR_TEXTURE], not _powered).picture()

	## Shows the door standing open for her to step out of: the ordinary door as `OPEN_DOOR_TEXTURE`,
	## the sealed one as `SEALED_OPEN_DOOR_TEXTURE`, so the raid's seal is never lost to a swing.
	func swing_open() -> void:
		if picture == DOOR_TEXTURE:
			picture = OPEN_DOOR_TEXTURE
		elif picture == SEALED_DOOR_TEXTURE:
			picture = SEALED_OPEN_DOOR_TEXTURE

	## Shuts the door she stepped out of, back to the picture it was opened from, from an open one only.
	func swing_shut() -> void:
		if picture == OPEN_DOOR_TEXTURE:
			picture = DOOR_TEXTURE
		elif picture == SEALED_OPEN_DOOR_TEXTURE:
			picture = SEALED_DOOR_TEXTURE

## Hands the scene's `Buildings` and `Entities` over as the city's nodes for those draw layers
## (`add_entity()`), both y-sorted: everything on the ground sorts at its feet, the buildings
## included, in `Entities`; `Buildings` holds the bridge, which is ground under all of them
## (`_spawn_exit()`).
func _ready() -> void:
	layers().hold(DrawLayer.Layer.BUILDINGS, _buildings_layer, true)
	layers().hold(DrawLayer.Layer.ENTITIES, _entities, true)

## What the city and everything it builds is equipped with, before `build()`: the run log's trace,
## the baked atlas pages and the frame record the scenery queue charges its time to. The same three,
## in the same order, as `SimulationBuilder.equip()`, so `main` equips both alike.
func equip(run_trace: RunTrace, library: AtlasLibrary, frame_timing: FrameTiming) -> void:
	_trace = run_trace
	_atlas = library
	_timing = frame_timing

## The library this city draws from and hands on to what it builds (`equip()`). The game never
## asks it back; tests/test_atlas_boot.gd reads it to hold that the city draws from the sitting's.
func atlas() -> AtlasLibrary:
	return _atlas

## The ground's composition recipe the city composes every day's ground from, in place of the file
## it reads itself.
func use_ground_recipe(recipe: GroundRecipe) -> void:
	_ground_recipe = recipe

## Hands the city the run's tutorial walks (`TutorialWalks.on()`), before `build()`: the
## dawn of a day whose spec walks one grows the day's tree with its route and hands it on in the
## day's `DayStreets` (`_tutorial_route_for()`). A city handed none (a rig, a suite not about the
## tutorial) carries none.
func use_tutorial_walks(walks: TutorialWalks) -> void:
	_tutorial_walks = walks

## The run the city stands in; `build()` refuses a city never handed one.
func use_run(the_run: RunState) -> void:
	_run = the_run

## Hands in the one drawn view of the screen (`DrawnView`), which the park's people ask before they draw a
## motion, before `people_the_parks()`. A city handed none has no screen, and everything of it moves.
func use_the_drawn_view(view: DrawnView) -> void:
	_drawn_view = view

## The two ways the scenery's preparation is scheduled: how a needed ground region is scheduled
## (`--ground-mode`), and whether a scripted recipe's playback is locked to frames.
func schedule_scenery(mode: SceneryGround.Mode, frame_locked: bool) -> void:
	_ground_mode = mode
	_frame_locked = frame_locked

## How strongly lit windows shine where the day's light would dim them, 0 to 1 (`--window-shine`), 0 for not at all;
## before `build()`.
func let_windows_shine(strength: float) -> void:
	_window_shine = strength

## Whether the city's own shadow drawing is left out (`--skip shadows`), named as
## `SimulationBuilder.leave_out()` is.
func leave_out(shadows: bool) -> void:
	_skip_shadows = shadows

## What the decals, every vent's turning rotor, every closure piece and the park's people lay their
## pictures through, in place of the one the city makes; before `build()`. The game uses the default, a
## suite hands a recording drawer.
func draw_scenery_through(drawer: SceneryDrawer) -> void:
	_scenery_drawer = drawer

## What the shadows on the street and on the roofs are filled through, in place of the one the city
## makes; before `build()`. The game uses the default, a suite hands a recording drawer.
func draw_shadows_through(drawer: ShadowDrawer) -> void:
	_shadow_drawer = drawer

## Everything that is fixed for the whole run. What a block *is* changes day to day, and
## that lives in `start_day()`. `rows` is the run's catalogue, which every dawn plans the region
## wall and the closures with.
func build(rows: EventCatalogue, city_map: CityMap) -> void:
	if _run == null:
		push_error("City.build(): the run must be handed in first")
		return
	assert(_atlas != null, "City.build(): equip() must hand the city its library first")
	_rows = rows
	_map = city_map
	_navigator = Navigator.new(_map)
	scenery = SceneryResidency.new()
	scenery.use_frame_timing(_timing)
	scenery.lock_to_frames(_frame_locked)
	scenery.setup(self, _map, scenery_ground, _building_shadows, _decals)
	add_child(scenery)
	scenery_ground.use_mode(_ground_mode)
	_decals.use_grid(_map.grid())
	_decals.use_atlas(_atlas)
	_decals.draw_through(_scenery_drawer)
	scenery_ground.draw_through(_scenery_drawer)
	_decals.stream_in_chunks()
	_building_shadows.stream_in_chunks()
	_building_shadows.use_grid(_map.grid())
	_building_shadows.draw_through(_shadow_drawer)
	_building_shadows.skip_drawing(_skip_shadows)
	# The street's decoration, acquired before the first day is drawn. The baked "decoration" page
	# loads synchronously on `acquire()`, so every draw below already has a region to ask for —
	# see `AtlasLibrary`.
	_atlas.acquire(CityDecals.DECORATION_ATLAS)
	# And the bollards' (`Prop.BOLLARD`), which the street's fixtures hold only where there is one.
	_atlas.acquire(FixtureSprite.GROUP)
	_atlas.acquire(ParkThing.PARK_ATLAS)
	# Her door, its steps and its gardens are the city's own nodes, whatever buildings it stands.
	_atlas.acquire(CityKit.ATLAS_GROUP)
	# And the garbage's where a recipe's stretch lists any: it may be of a day `main` holds no garbage for, and
	# this is inside the boot's loading window, which the day's dressing is not.
	_hold_the_garbage_page()
	_paint_ground()
	# Buildings first: the door sits in the wall of the building above the notch, at exactly
	# the same y. A y-sort tie is broken by tree order, so the door has to be added second
	# or the wall draws over it.
	_spawn_buildings()
	if _roof_shadows != null:
		_building_shadows.catch_from(_roof_shadows)
	# Footprints are fixed for the run (`docs/DECISIONS.md`, M61); streamed shadow chunks derive
	# their geometry from this source as they become resident.
	var shown_rects: Array[Rect2i] = []
	for footprint in _map.building_lots():
		if _recipe_shows_building(footprint):
			shown_rects.append(footprint)
	if _map.has_stretch():
		_building_shadows.use_falls_on(_map.in_stretch)
	_building_shadows.set_buildings(shown_rects)
	if _recipe_contains(_map.home_world_position()):
		_spawn_home()
	_fronts = CityFronts.over(_buildings, _home_door, _door_world_x_range(), _map, _run, _trace)
	_spawn_street_trees()
	_spawn_street_lamps()
	_spawn_boundary()
	if _map.has_stretch():
		_spawn_the_void_edge()
	elif not _map.has_recipe_exterior():
		_spawn_the_edge_of_the_city()
	_signals = TrafficSignals.new(_map)
	_spawn_signal_heads()
	_daylight = CanvasModulate.new()
	_daylight.name = "Daylight"
	add_child(_daylight)
	set_daylight(1.0)
	scenery.update(_home_scenery_view(), true)
	queue_redraw()

## Hands the decoration atlas, the fronts' and the parks' page back. `build()`'s `acquire()` is the city's one
## reference on each group, so a city freed without the matching `release()` here would leave the page counted,
## and resident, for a city that no longer exists. The event families are `EventManager`'s own and are
## released by its own `_exit_tree()`.
func _exit_tree() -> void:
	if _atlas != null:
		if _room_runner != null:
			_atlas.release(RoomMoves.ATLAS_GROUP)
		_atlas.release(CityKit.ATLAS_GROUP)
		_atlas.release(CityDecals.DECORATION_ATLAS)
		_atlas.release(FixtureSprite.GROUP)
		_atlas.release(ParkThing.PARK_ATLAS)
		if _holds_garbage:
			_atlas.release(TrashKit.ATLAS_GROUP)

## Which act's cast the city is under. See Palette.act_tint.
##
## Overrides CityDressing.set_act.
func set_act(act: int) -> void:
	_act = act

## 1.0 at dawn, 0.0 at dusk. The day timer is shown as the light going, with the clock in
## the HUD as the precise version for anyone who wants it.
##
## Overrides CityDressing.set_daylight.
func set_daylight(fraction: float) -> void:
	if not _daylight:
		return
	var light := Palette.LIGHT_MIDDAY.lerp(Palette.LIGHT_DUSK, 1.0 - fraction)
	var tint := Palette.act_tint(_act)
	_light_of_the_day = Color(light.r * tint.r, light.g * tint.g, light.b * tint.b)
	_show_the_light()
	# The windows' lights go on in steps, since a front that changes is drawn again.
	var step := ceilf(fraction * _LIGHT_STEPS) / _LIGHT_STEPS
	if step != _windows_lit_for:
		_windows_lit_for = step
		for building in _buildings:
			building.show_daylight(step)
	_street_lamps.use_daylight(fraction)

## **The sky lit by a blast**, `level` of the way from the day's own light to
## `Palette.ESCAPE_FLASH_LIGHT`, the light a hallway of the escape's building lifts to while its
## windows flash, so a blast lights the street as it lights the corridor (`BlastLight`). 0 is the
## day's light alone.
##
## Overrides CityDressing.light_the_sky.
func light_the_sky(level: float) -> void:
	_sky_lit = clampf(level, 0.0, 1.0)
	_show_the_light()

## The day's light, lifted toward the blast's by how lit the sky is.
func _show_the_light() -> void:
	if _daylight:
		_daylight.color = _light_of_the_day.lerp(Palette.ESCAPE_FLASH_LIGHT, _sky_lit)

# ------------------------------------------------------------ WorldContext ---

## How much faster the sleepiness meter fills on this ground.
##
## 1.0 off calm ground, and `Tuning.sleepiness_calm_multiplier` on it — which is a function of **how
## many blocks the lot has**, not of the tile. A single park block and one corner of a four-block
## zone are the same grass, so this is the one ground question that cannot be answered from the tile
## type alone. It is asked of the lot the tile lies in (`CityMap.lot_holding()`), so that a long park fills at one
## rate from end to end: the lot with the nearest middle is, along its rim, a house block across the street.
##
## Overrides WorldContext.sleepiness_multiplier.
func sleepiness_multiplier(world_position: Vector2) -> float:
	if not _map or not Tile.is_calm(_map.tile_type_at_world(world_position)):
		return 1.0
	return Tuning.sleepiness_calm_multiplier(_map.calm_lot_blocks(_map.lot_holding(world_position)))

## What the ground she is standing on does to her recovery: calm, precinct, ordinary, alley, main
## road, best to worst — and then, for the rest of a day she is carrying the resistance's package,
## worse again.
##
## A precinct beats a main road even where the two cross, and that is not an oversight: standing
## on brick is standing on brick, and the tile she is on is the whole of what this question is
## about. A main road's *pavement* is main road, though — the thing that makes it bad ground is
## the road beside it, not the surface under her.
##
## Overrides WorldContext.decay_multiplier.
func decay_multiplier(world_position: Vector2) -> float:
	var ground := _ground_decay_multiplier(world_position)
	if _run.resistance().is_carrying_package():
		# The one cost in the game that is not a field at a place: picking the package up makes
		# every street after it dearer for the rest of the day, rather than the street it was
		# picked up on.
		ground *= RESISTANCE_PACKAGE_DECAY_MULTIPLIER
	return ground

func _ground_decay_multiplier(world_position: Vector2) -> float:
	if not _map:
		return 1.0
	var type := _map.tile_type_at_world(world_position)
	if Tile.is_calm(type):
		return EXCITEMENT_DECAY_CALM_ZONE_MULTIPLIER
	# An alley is cut through a block rather than laid out as a corridor, so no street kind answers
	# for it and it would otherwise read as an ordinary street. It is asked before the corridors
	# for that reason and not by precedence: the two cannot overlap.
	if Tile.is_alley(type):
		return EXCITEMENT_DECAY_ALLEY_MULTIPLIER
	var tile := _map.world_to_tile(world_position)
	var across := _map.street_kind_at(true, tile)
	var along := _map.street_kind_at(false, tile)
	if across == GameEnums.StreetKind.PEDESTRIAN or along == GameEnums.StreetKind.PEDESTRIAN:
		return EXCITEMENT_DECAY_PRECINCT_MULTIPLIER
	if across == GameEnums.StreetKind.MAIN or along == GameEnums.StreetKind.MAIN:
		return EXCITEMENT_DECAY_MAIN_ROAD_MULTIPLIER
	return 1.0

## Overrides WorldContext.is_alley.
func is_alley(world_position: Vector2) -> bool:
	return _map.is_alley(world_position) if _map else false

# ------------------------------------------------------------------ spawning ---

## The front door. A sprite in the y-sorted layer rather than part of the ground, so she
## passes in front of it the way she passes in front of any other wall.
func _spawn_home() -> void:
	var stoop := _map.tile_rect_to_world(_map.home_tile_rect())
	_home_door = HomeDoor.new()
	_home_door.atlas = _atlas
	# Sealed already on a boot that resumes on day 11 or later, or reloads a save written after
	# the raid — `_door_texture_for_today()` reads the run's scars (`run.attempt_spend()`), already loaded by the
	# time `main.gd` calls `City.build()`. Day 10 itself is `CityFronts.seal_home_door()`'s, called
	# live the moment the raid actually arrives.
	_home_door.picture = _door_texture_for_today()
	# Feet-anchored like everything else: the NODE sits on the ground plane at the back of
	# the notch and the art is offset upward from there. Putting the node at the sprite's
	# top instead makes y-sort compare the wrong edge, and the player walks in front of a
	# door she is standing north of. It shares its feet with the building behind it, whose wall it
	# is in, and is drawn over it by being added second (`build()`).
	_home_door.centered = false
	# Both door pictures share one canvas (`SEALED_DOOR_TEXTURE`'s own doc), so this size and
	# offset stay correct whichever one is showing, today or after a live swap.
	_home_door.offset = -CityKit.her_door(false, false).ground_point() - Vector2(CityKit.BAY * 0.5, 0.0)
	# Same centre-x `_door_world_x_range()` hands the building behind it, so the sprite and the
	# bays without a window can never disagree about where the door actually is.
	var x_range := _door_world_x_range()
	_home_door.position = Vector2((x_range.x + x_range.y) * 0.5, stoop.position.y)
	add_entity(_home_door)
	scenery.register(_home_door.residence())
	_lay_the_shadow_of_her_yards(stoop)

## The shadow her two front yards throw on the sidewalk, on the ground under whoever walks there. The yards
## themselves are the lots' own (`Building.show_as_a_front_yard()`), and the steps between them the ground's
## (`GroundPaving`).
func _lay_the_shadow_of_her_yards(stoop: Rect2) -> void:
	if _map.front_yard_lots().is_empty():
		return
	var part := CityKit.her_gardens_shadow()
	var laid := Sprite2D.new()
	laid.name = "ShadowOfHerYards"
	laid.texture = _atlas.region(part.picture())
	laid.centered = false
	laid.position = Vector2(stoop.get_center().x - CityKit.BAY * 2.5, stoop.end.y) - part.ground_point()
	laid.modulate = Palette.SHADOW
	add_entity(laid, DrawLayer.Layer.GROUND_MARKS)

## Her street door, which opens for her to step out of at the start of every day and shuts behind her
## (`DoorOpening`, handed it by `main`).
func home_door() -> HomeDoor:
	return _home_door

## `SEALED_DOOR_TEXTURE` once the scar it leaves is on record, `DOOR_TEXTURE` before then.
func _door_texture_for_today() -> StringName:
	if _run.attempt_spend().has_scar(SEALED_DOOR_SCAR):
		return SEALED_DOOR_TEXTURE
	return DOOR_TEXTURE

## Puts the street door where the run's scars say it belongs, for the dawn `start_day()`
## already runs every day: sealed from day 11 on and after a save/load, ordinary again the dawn a
## lost day 10 gives its own scar back (`run.run_parts().give_back()`), since
## `_spawn_home()` itself only ever runs once, at boot, for the whole run.
func _sync_home_door() -> void:
	if _home_door:
		_home_door.picture = _door_texture_for_today()

## The door's own world-space x-span, `[min, max)`: the width of the opening in its picture (`CityKit.her_door()`),
## centred on `map.home_tile_rect()` the way `_spawn_home()`'s own sprite is. Read before the door itself
## exists (`_spawn_buildings()` runs first, see `build()`), so it stands on the map and the kit's table rather
## than on the door node, and handed to every home-block `Building` so it can leave the window out of the
## ground-floor bays standing behind the door.
func _door_world_x_range() -> Vector2:
	var centre_x := _map.tile_rect_to_world(_map.home_tile_rect()).get_center().x
	var half_width := CityKit.her_door(false, false).openings()[0].size.x * 0.5
	return Vector2(centre_x - half_width, centre_x + half_width)

## The street trees among the map's fixtures, drawn as `Prop`s once for the whole run — never
## rebuilt in `_dress_blocks()`, unlike a park's trees, because a street tree belongs to the
## street's own frontage rather than to what the block behind it currently is.
func _spawn_street_trees() -> void:
	var trees := _map.fixtures().of_kind(Fixture.Kind.STREET_TREE)
	if _map.has_stretch():
		# Only the stretch's own trees and their pits: a pit drawn out in the void is ground. The
		# authored tree positions supply drawing, pits and clearance from one list.
		var shown: Array[Fixture] = []
		for standing in trees:
			if _recipe_contains(standing.place()):
				shown.append(standing)
		trees = shown
	_decals.set_street_tree_pits(trees, _map)
	for standing in trees:
		if not _recipe_contains(standing.place()):
			continue
		var tree := Prop.new()
		tree.dress(_atlas, Prop.Kind.STREET_TREE, hash(standing.place()))
		tree.position = standing.place()
		add_entity(tree)
		scenery.register(tree.residence())
		_street_trees.append(tree)
		_street_tree_pits[standing.tile()] = tree

## The lamps among the map's fixtures (`StreetFixturePlan`), each drawn as a `FixtureSprite` once for the whole
## run: a lamp belongs to its crossing, whatever the blocks round it become.
func _spawn_street_lamps() -> void:
	for standing in _map.fixtures().of_kind(Fixture.Kind.STREET_LAMP):
		if not _recipe_contains(standing.place()):
			continue
		var lamp := FixtureSprite.new(standing, FixtureKinds.of(standing.kind()), _atlas, _scenery_drawer)
		add_entity(lamp)
		scenery.register(lamp.residence())
		_street_lamps.glowing.connect(lamp.shine)

## Overrides CityDressing.street_lamps.
func street_lamps() -> StreetLamps:
	return _street_lamps

## Hides the street tree in every pit today's plan emptied, and shows every other one — so the
## tree lying across a closed street is the one missing from the row beside it.
##
## **Called twice a day, and both times are load-bearing.** `start_day` below runs it once the
## closures are planned, which is where a `FALLEN_TREE` closure's own pit is decided; the day's
## start (`DayDirector.start()`) runs it again once `EventManager.start_day` has planned the seals,
## because a `fallen_tree_seal` is chosen later and takes a pit of its own. Reading
## `CityMap.is_tree_pit_emptied` rather than keeping a list here is what lets the second call be a
## plain refresh rather than a second bookkeeping path.
##
## Overrides CityDressing.refresh_street_trees.
func refresh_street_trees() -> void:
	for tile: Vector2i in _street_tree_pits:
		var tree: Prop = _street_tree_pits[tile]
		tree.visible = not _map.is_tree_pit_emptied(tile)
	_decals.refresh_street_tree_pits()

## Sets a recipe's roof furniture on the building standing on `lot`
## (`Building.author_roof_furniture()`), or answers the one problem that no building stands there. The
## shadows on the roofs and what falls from them are worked out anew with it.
##
## Overrides CityDressing.furnish_a_roof.
func furnish_a_roof(lot: Rect2i, fixtures: Array) -> Array[String]:
	var errors: Array[String] = []
	var found := false
	for building in _buildings:
		if building.lot_rect() == lot:
			found = true
			errors.append_array(building.author_roof_furniture(fixtures))
	if not found:
		errors.append(NO_BUILDING_ON_THE_LOT)
	elif _roof_shadows != null:
		_roof_shadows.forget()
		for building in _buildings:
			building.relight()
		_building_shadows.prepare_again()
	return errors

## Restarts the signals' cycle, runs it on `into_the_cycle` seconds and cuts their power when `dark`.
##
## Overrides CityDressing.start_the_signals.
func start_the_signals(into_the_cycle: float, dark: bool) -> void:
	_signals.restart_cycle()
	_signals.advance(into_the_cycle)
	if dark:
		_signals.use_power(false)
		_street_lamps.switch_power(false)

## What is on the far side of the streets that run along the boundary.
##
## **Something has to be**: the outermost corridor is a whole street, every interior street runs
## into it and stops, and with nothing beyond its far pavement the edge reads as a road with a void
## along one side.
##
## **And it may not be a row of buildings.** A frontage out there says *more city, going on for
## ever*, which is the one thing the edge of the map must not say: a city with no end to it has no
## shape, and the boundary wall then has nothing to be.
##
## The land says it instead, and says something different on each side: water to the south, open
## country east and west, a mountain to the north. See `_paint_outside_the_map`, which paints that
## ground. What stands on it is put in here: the exits, and the rail and lanterns on the bulkhead.
func _spawn_the_edge_of_the_city() -> void:
	_spawn_spine_exits()
	_fit_out_the_bulkhead()

## A guard rail along the bulkhead the south side ends at, and lanterns standing in its line, so the
## promenade ends at a railed quay rather than at a bare course of stone and then water *(2026-10-03,
## minty-hedgehog: "the water front just goes directly into a short wall and then water. it should
## be improved")*.
##
## **Nothing here is walkable and nothing here is solid**: both stand on the sea wall's coping, the
## top of the bulkhead row outside the map, and rise over the promenade's last row only in the
## picture, and `CityMap` is untouched, so the walkable set and every guarantee stated over it are
## identical tile for tile and the route decision is the one it was. The boundary wall is still
## what stops her; the rail is what shows it.
##
## **The rail runs as far as anything can be seen from her**: past each end of the map by
## `Tuning.OUT_OF_SIGHT`, further than her camera looks from the corner of the promenade and
## further than the border band `camera_bounds()` frames, so no view finds the rail stopping short.
## It is laid in two runs, one each side of the stone the bridge comes ashore on, and ends at it on either side.
##
## **A lantern stands opposite the axis of every street and the middle of every block**, half a
## lattice period apart, so the ones opposite a street end line up with the street; the spine's own
## axis is the bridge, and has none.
func _fit_out_the_bulkhead() -> void:
	var edge := _map.world_size().y
	var reach := ceilf(Tuning.OUT_OF_SIGHT)
	var up := _map.lattice().up()
	var bridge := _spine_centre_x()
	var runs: Array[Vector2] = [Vector2(-reach, bridge - CityEdge.BRIDGE_ENDS_HALF),
		Vector2(bridge + CityEdge.BRIDGE_ENDS_HALF, _map.world_size().x + reach)]
	for run in runs:
		var rail := QuayRail.new()
		rail.dress(_atlas, _scenery_drawer, run.y - run.x)
		rail.position = Vector2(run.x, edge + QuayRail.FOOT_BELOW_EDGE)
		add_entity(rail)
		scenery.register(rail.residence())
	var spacing := up.period_px() * 0.5
	var axis := up.middle_px(0)
	var first := ceili((-reach - axis) / spacing)
	var last := floori((_map.world_size().x + reach - axis) / spacing)
	for step in range(first, last + 1):
		var x := axis + step * spacing
		if is_equal_approx(x, _spine_centre_x()):
			continue
		var lantern := QuayLantern.new()
		lantern.dress(_atlas, _scenery_drawer)
		lantern.position = Vector2(x, edge + QuayLantern.ANCHOR_BELOW_EDGE)
		add_entity(lantern)
		_add_overhang(lantern.position, lantern.covered_area())
		scenery.register(lantern.residence())
		_street_lamps.glowing.connect(lantern.shine)
		lantern.shine(_street_lamps.strength())

## The two ways the spine leaves: a tunnel under the mountain to the north, a bridge over the water
## to the south.
##
## **Two, and not four.** An east-west exit would be a carriageway running out into a wood, which
## is a road to nowhere now that east and west are a fence, grass and forest — and it would not be
## a main road anyway: there is one spine, it runs north to south, so an east-west exit sits on a
## corridor that is an arterial in no other part of the game.
##
## What makes them worth having: the exits are the last stretch of the spine as it already exists,
## lethal for the same reason every other carriageway is. See `CityEdge` — *the city goes on and
## this is how you would leave it*.
func _spawn_spine_exits() -> void:
	for piece: CityEdge.Piece in [CityEdge.Piece.TUNNEL, CityEdge.Piece.TUNNEL_INSIDE, CityEdge.Piece.TUNNEL_OVER]:
		_spawn_exit(piece, tunnel_world_position())
	for piece: CityEdge.Piece in [CityEdge.Piece.BRIDGE, CityEdge.Piece.BRIDGE_ENDS, CityEdge.Piece.BRIDGE_OVER]:
		_spawn_exit(piece, bridge_world_position())

## The spine's own centre line, in world space — where both exits are anchored, and the one place
## that arithmetic lives now that the finale asks where the ways out are as well as drawing them.
func _spine_centre_x() -> float:
	return _map.lattice().up().middle_px(_map.main_road_corridor())

## The tunnel mouth, at the north end of the spine.
func tunnel_world_position() -> Vector2:
	return Vector2(_spine_centre_x(), 0.0)

## The bridge deck, at the south end of the spine.
func bridge_world_position() -> Vector2:
	return Vector2(_spine_centre_x(), _map.world_size().y)

## Tells the world what of its frame stands over the street (`Overhangs`): `area`, in the space of a node at `at`,
## or nothing for an empty one, and `dark` the part of it where nothing can be seen, if any.
func _add_overhang(at: Vector2, area: Rect2, dark: Rect2 = Rect2()) -> void:
	if area.has_area():
		overhangs().add(Rect2(at + area.position, area.size), Rect2(at + dark.position, dark.size))

## Each piece says which layer it is in (`CityEdge.layer()`, which says why), and its lamps hear the city's switch.
func _spawn_exit(piece: CityEdge.Piece, at: Vector2) -> void:
	var exit := CityEdge.new()
	exit.dress(_atlas, _scenery_drawer, piece)
	exit.position = at
	add_entity(exit, exit.layer())
	_add_overhang(at, exit.covered_area(), exit.full_dark())
	scenery.register(exit.residence())
	if exit.has_lanterns():
		_street_lamps.glowing.connect(exit.shine)
		exit.shine(_street_lamps.strength())
	_street_lamps.powered.connect(exit.use_power)

## A signal head on every arm of every junction the spine passes through.
##
## Four per junction rather than one. A single light in the middle of a crossroads would be asking
## the reader to work out which arm it means, and from directly above a head has no face to point
## with — so **where it stands is what says which road it is talking about**: each one is on the
## kerb *beside the carriageway it stops*, one junction-mouth back on the approach side and on
## that approach's right, which is where a driver would look for it and where a person waiting to
## cross that road is already standing.
##
## `TrafficSignals.heads()` answers the places, measured **from the kerb and not from the frontage**: a
## head standing against the frontage is the full width of the footway away from the road it is
## talking about, which is a light that has stopped saying which road it means. Half a tile of
## pavement out from the carriageway, the post stands on the footway rather than in the gutter.
##
## Only the spine's junctions are signalled, so these are the lights of one road, each redrawn only when
## the lamp it shows changes, a few times a minute. Fixed for the run: a light is part of the lattice,
## not part of the day.
##
## **And the lights for people on foot** (`WalkLight`), four to a junction, where the map's fixtures say.
func _spawn_signal_heads() -> void:
	# One drawer for every light: it holds nothing but the atlas the lights draw from.
	var drawer := TrafficLightDrawer.new(_atlas)
	for head in _signals.heads():
		if not _recipe_contains(head.place()):
			continue
		var light := TrafficLight.new()
		light.mount(_atlas, drawer, head.junction(), _signals)
		light.faces(head.heading())
		light.position = head.place()
		_signal_heads[head.place()] = light
		add_entity(light)
		scenery.register(light.residence())
	for standing in _map.fixtures().of_kind(Fixture.Kind.WALK_LIGHT):
		if not _recipe_contains(standing.place()):
			continue
		var walk := WalkLight.new()
		walk.mount(_atlas, drawer, _map.lattice().junction_at(standing.tile()), _signals)
		walk.faces(standing.faces())
		walk.shines_through(_scenery_drawer)
		walk.position = standing.place()
		add_entity(walk)
		scenery.register(walk.residence())

## **The lots a `Building` stands on**: the map's building lots, and after them the front yards beside her doorstep, which
## have no picture of their own, so a low building stands there as it does on sizes whose pieces hold one, and the
## ground nobody walks on is solid and drawn.
func _lots_with_a_building() -> Array[Rect2i]:
	return _map.building_lots() + _map.front_yard_lots()

func _spawn_buildings() -> void:
	# A stretch's buildings are measured against the city they were cut from — which of their
	# columns a neighbouring roof covers, how far a roof reaches over an alley — rather than
	# against the void round the stretch, which would read every edge of it as more building.
	var edges := _map.witness_only()
	# One drawer for every roof and one for every front: each holds nothing but the atlas the
	# buildings draw from, and the roof's also the scenery drawer its vents' rotors lay their frames
	# through.
	var roof_drawer := RoofDrawer.new(_atlas, _scenery_drawer)
	var front_drawer := FrontDrawer.new(_atlas)
	var glass: WindowGlass = WindowGlass.reading(_atlas, _window_shine) if _window_shine > 0.0 else null
	if not _skip_shadows:
		_roof_shadows = RoofShadows.new(RoofSilhouettes.new(_atlas, Building.CASTS_ITS_OUTLINE), _map.grid())
	var buildings: Array[Building] = []
	var lots := _lots_with_a_building()
	for rect in lots:
		var world := _map.tile_rect_to_world(rect)
		var building := Building.new(_front_grid)
		building.equip(_atlas, roof_drawer, front_drawer)
		if glass != null:
			building.let_its_windows_shine(glass)
		building.use_scenery_clock(scenery_ground)
		# Origin is the south edge centre of the lot (see building.gd).
		building.position = Vector2(world.get_center().x, world.end.y)
		building.stand_on(rect, world.size, _variant_for(rect), _map.starting_purpose(_block_of(rect)),
				_height_for(rect, _rows_of_wall_and_roof(rect)))
		# A stretch's authored values are the inputs to its geometry, not a repaint after it: the
		# height decides the roof extension a touching lot needs, and the variant decides the tint
		# shared by pieces of one courtyard. Ordinary generated cities have no listed values, so
		# this changes nothing for them.
		_draw_as_the_recipe_says(building)
		# Every lot on the home block is hers — the door's own notch carves no `Building` of its
		# own, so this is every wall standing around it. The wall across a dead end beside her block stands
		# in the street and is not.
		building.stand_on_home_block(_map.is_on_home_block(rect.position))
		if building.is_on_home_block():
			# Only the one lot the door notch's own footprint overlaps is hers — every other
			# home-block lot's world x sits entirely outside the door's span, since
			# `CityGenerator._subtract_all()` cuts the notch's own columns out of them.
			building.mark_as_her_building(_is_door_lot(rect), _door_world_x_range())
		# Dressed here, before coverage and the roof extension below are computed, since
		# `assign_roof_extensions()` needs to know which buildings are the power station to keep an
		# extension off its yard (no roof stands there to extend).
		_dress_the_power_station(building, rect)
		if _map.front_yard_lots().has(rect):
			building.show_as_a_front_yard(world.get_center().x > _door_world_x_range().y)
		buildings.append(building)
	# Coverage and the roof extension it needs both read every lot's own `wall_tiles()`, fixed by
	# the generated or authored values above, so both run before any of them enters the tree — see
	# `_covered_ground_cols()` and `assign_roof_extensions()`. Never asked of her own building
	# (`Building.covered_ground_cols()` stays empty) — her own building's front is the one the player knows
	# as home and stays as it is, and the home block's own doorstep already exempts it from the
	# route-redundancy guarantee the same way.
	for i in buildings.size():
		buildings[i].stand_at_an_alley(_alley_cols(buildings[i]))
		if not buildings[i].is_on_home_block():
			buildings[i].mark_covered_ground_cols(
					_covered_ground_cols(buildings[i], lots[i]))
	var courtyard_of := _courtyard_lot_of(lots)
	assign_roof_extensions(buildings, courtyard_of)
	_share_courtyard_tint(buildings, courtyard_of)
	for building in buildings:
		building.reach_over_the_sidewalk(_roof_reach_over(building))
	_dress_the_public_buildings(buildings)
	_map.restore_edges(edges)
	_deal_the_fronts_that_may_fall(buildings)
	_let_rooms_move(buildings)
	for i in buildings.size():
		var building := buildings[i]
		if not _recipe_shows_building(building.lot_rect()):
			building.free()
			continue
		if _roof_shadows != null and not building.is_a_front_yard():
			_roof_shadows.add(building.as_a_roof(courtyard_of[i]))
			building.stand_in_the_light(_roof_shadows, _shadow_drawer)
		# Among the entities, at the south edge of its lot — see the note at the top of this file.
		add_entity(building)
		_buildings.append(building)
		scenery.register(building.residence())
		var feet := building.stack_feet()
		for at in feet.size():
			var stack := Building.StationStack.new()
			stack.atlas = _atlas
			stack.name = "StationStack%d" % at
			building.stand_on_roof(stack, feet[at])
			scenery.register(stack.residence())
	if not _buildings.is_empty():
		_atlas.acquire(RoomMoves.ATLAS_GROUP)
		_room_runner = RoomRunner.new(_buildings, scenery.view, front_drawer, RoomRunner.begins_in(_map.city_seed()), glass)
		add_child(_room_runner)

## **Picks one house above every street running across whose front can fall one day** and has its door and its fire escapes dealt so that
## the front can carry it (`Building.deal_for_a_fall()`). Without it such a front is so rare that a wall seldom falls there. It is
## decided once, here, before any of them has a window, so nothing on a front changes in the run; a house of shops is never picked, so a street with
## nothing else above it has none. By the street alone, so that every day of a run finds the same house.
func _deal_the_fronts_that_may_fall(buildings: Array[Building]) -> void:
	var by_foot: Dictionary[int, Array] = {}
	for building in buildings:
		var beside_it: Array = by_foot.get_or_add(roundi(building.position.y), [])
		beside_it.append(building)
	for segment in _map.street_network().segments():
		if not segment.horizontal or not _map.has_street(segment.key()):
			continue
		var street := WallFall.ground_for_a_heap(_map.tile_rect_to_world(segment.tile_rect()), false)
		var offered: Array[Vector2i] = []
		var above: Array = by_foot.get(roundi(street.position.y), [])
		for n in above.size():
			var building: Building = above[n]
			for bay in building.piers_to_fall_at():
				var x := building.pier_at(bay)
				if x > street.position.x and x < street.end.x:
					offered.append(Vector2i(n, bay))
		if not offered.is_empty():
			var pick := offered[posmod(hash("fall:%d:%s" % [_map.city_seed(), segment.key()]), offered.size())]
			(above[pick.x] as Building).deal_for_a_fall(pick.y)

## Lets something move in the rooms of `buildings`, each knowing the one wall to wall with it on the west.
func _let_rooms_move(buildings: Array[Building]) -> void:
	var by_foot: Dictionary[Vector2i, Building] = {}
	for building in buildings:
		if _recipe_shows_building(building.lot_rect()):
			by_foot[building.lot_rect().end] = building
	for building in buildings:
		var lot := building.lot_rect()
		building.let_rooms_move(by_foot.get(Vector2i(lot.position.x, lot.end.y)))

## `Building.covered_ground_cols()` for `building` on `rect`: true at column `col` where any tile
## under it (`_tiles_under()`) directly south of `rect`'s own front row — one row below its south edge, the row a passer-by would stand on — is
## `GameEnums.TileType.BUILDING` rather than walkable ground. `map.is_walkable()` is the fixed
## lattice fact the **city** skill asks for — "no purpose change may move a walkable tile" — never
## `is_open()`'s per-day closures, so this is computed once here rather than in `start_day()`. This
## is the candidate set only: `assign_roof_extensions()` keeps a column covered only where a roof
## actually reaches it, so a south tile past the map's own edge (`CityMap.tile_at()` reads it as
## `BUILDING`) or a power station's yard leaves its front's facade standing.
func _covered_ground_cols(building: Building, rect: Rect2i) -> Array[bool]:
	var result: Array[bool] = []
	var south_row := rect.position.y + rect.size.y
	for col in building.columns():
		var covered := false
		for x in _tiles_under(building, col):
			covered = covered or not _map.is_walkable(Vector2i(x, south_row))
		result.append(covered)
	return result

## `Building.stand_at_an_alley()` for `building`: true at each column of its front where any tile right before it is
## alley ground, a through-alley's or a courtyard's passage, which are one kind of tile. The court itself is
## another, so a wall on it stays a front.
func _alley_cols(building: Building) -> Array[bool]:
	var result: Array[bool] = []
	var before := building.lot_rect().end.y
	for col in building.columns():
		result.append(_tiles_under(building, col).any(
				func(x: int) -> bool: return Tile.is_alley(_map.tile_at(Vector2i(x, before)))))
	return result

## **How far `building`'s roof reaches over what lies right behind it**, in px for each column of its front
## (`Building.reach_over_the_sidewalk()`): the city's own reach (`CitySizes.roof_reach()`) where a sidewalk lies behind all of the column, and
## nothing over an alley, a courtyard, a square, a park, another building or the map's edge. **A lot with a
## road anywhere behind it**, the wall that shuts a street at its far end, has no reach at all, so its roof
## ends in one straight line across the street and its sidewalks.
func _roof_reach_over(building: Building) -> Array[float]:
	var lot := building.lot_rect()
	var behind := lot.position.y - 1
	var past := float(_map.lattice().sizes().roof_reach())
	var road := false
	for x in range(lot.position.x, lot.end.x):
		road = road or _map.is_carriageway(Vector2i(x, behind))
	var reach: Array[float] = []
	for col in building.columns():
		var sidewalk := not road
		for x in _tiles_under(building, col):
			sidewalk = sidewalk and _map.tile_at(Vector2i(x, behind)) == GameEnums.TileType.SIDEWALK
		reach.append(past if sidewalk else 0.0)
	return reach

## The columns of the map's tiles that front cell `col` of `building` stands over, any part of them: one
## for one over a block, whose tiles are as wide as a cell, and over a street, whose tiles are wider
## (`StreetLattice.grid()`), the one or two it lies across.
func _tiles_under(building: Building, col: int) -> Array[int]:
	var span := building.column_span(col)
	var tiles: Array[int] = []
	var south := building.position.y - 1.0
	var last := _map.world_to_tile(Vector2(span.y - 1.0, south)).x
	for x in range(_map.world_to_tile(Vector2(span.x + 1.0, south)).x, last + 1):
		tiles.append(x)
	return tiles

## `Building.extend_roof_over()` and the courtyard seams (`Building.mark_courtyard_seams()`) for every
## building in `buildings` (parallel to `_lots_with_a_building()`): wherever a building's own
## `covered_ground_cols()` marks a column covered, the tile directly south of it belongs to some
## other lot's rect — the one whose roof now has to reach up the covered building's wall — found by a
## tile lookup over every rect rather than a spatial search, since the whole set
## is small and built once per run. **How far up is the front house's own height**, a floor for each floor
## (`Building.rows_up_the_wall_of()`): to the world row the covered building's roof starts at, edge to
## edge, where that one is no higher, and to a floor line of a higher one, whose upper floors show above
## it. Each covered column is told how far up its own wall that is, so a front behind houses of several
## heights is right column by column. A power
## station's yard columns (`hall_cols()`, read after `_dress_the_power_station()` above has made
## it the station, `is_power_station()`) are skipped on both sides, since the yard is fenced ground and
## not a building mass: no roof stands there to extend, and no wall for the roof of a house south of it to
## run up, so that one ends with its own lot, in its raised edge.
##
## **A front column loses its ground floor only where a roof actually covers it.** Once every extension
## is placed, each building's `covered_ground_cols()` is narrowed to the columns an extension
## reached; a column nothing covers — a yard's, a tile past the map's edge, any south tile no lot
## owns — keeps its facade, since a column with neither a facade nor a roof over it shows the dark
## background where its wall would be (the player, shown one: "Keep its facade"). Nothing reads
## `covered_ground_cols()` before this, so the door and every other roll see only the final answer.
##
## **Seamless when both rectangles are cut from the same courtyard lot.** A single-block or
## apartment-complex courtyard is cut into up to four rectangles around its hole
## (`CityGenerator._build_block()`'s own `COURTYARD` branch, `_subtract_all()`), each its own
## `Building` — so a covered seam between two of them is two pieces of one physical building, not
## a front covering a genuinely separate one behind it, and the extension that fills it covers all of the
## wall and reads as the *same* roof continuing, with no lip between the two. `courtyard_of` maps each building
## index to whichever courtyard's own `map.lot_rect(block)` encloses it, or -1
## (`_courtyard_lot_of()`). The covered piece's column is marked (`Building.mark_courtyard_seams()`), and
## `Building._roof_cell_edges()` withholds its front lip there; an extension has none of its own anywhere.
func assign_roof_extensions(buildings: Array[Building], courtyard_of: Array[int]) -> void:
	var tile_to_index := {}
	# Per building, the cells of its front over each column of the map's tiles.
	var cells_over: Array[Dictionary] = []
	var lots := _lots_with_a_building()
	for i in lots.size():
		var rect := lots[i]
		cells_over.append(_cells_over_tiles(buildings[i]))
		for x in rect.size.x:
			for y in rect.size.y:
				tile_to_index[Vector2i(rect.position.x + x, rect.position.y + y)] = i
	var extensions: Array[Array] = []
	var seamless_below: Array[Array] = []
	for building in buildings:
		var zeros: Array[int] = []
		zeros.resize(building.columns())
		zeros.fill(0)
		extensions.append(zeros)
		var falses: Array[bool] = []
		falses.resize(building.columns())
		falses.fill(false)
		seamless_below.append(falses)
	var covered: Array[Array] = []
	var reached: Array[Array] = []
	var in_part: Array[Dictionary] = []
	# Per building and column of its front, how far up it the roofs in front go (`Building.mark_covered_ground_cols()`).
	var rows_up: Array[Array] = []
	# Per building, the columns of the map's tiles its roof runs on north over.
	var roofed_over: Array[Dictionary] = []
	for building in buildings:
		var cols := building.covered_ground_cols()
		covered.append(cols)
		var none: Array[bool] = []
		none.resize(cols.size())
		none.fill(false)
		reached.append(none)
		in_part.append({})
		var no_rows: Array[Vector2i] = []
		no_rows.resize(cols.size())
		no_rows.fill(Vector2i.ZERO)
		rows_up.append(no_rows)
		roofed_over.append({})
	for i in buildings.size():
		var back := buildings[i]
		var back_covered: Array[bool] = covered[i]
		if back_covered.is_empty():
			continue
		var rect := lots[i]
		var walled := back.hall_cols()
		for col in range(walled.x, mini(walled.y, back_covered.size())):
			if not back_covered[col]:
				continue
			var met: Array[int] = []
			var under := _tiles_under(back, col)
			var seam := courtyard_of[i] >= 0
			var least := back.wall_tiles()
			var most := 0
			for x in under:
				var front_index: int = tile_to_index.get(Vector2i(x, rect.end.y), -1)
				var over := Vector2i.ZERO
				if front_index >= 0:
					over = _roofed_cells(buildings[front_index], cells_over[front_index], x)
				if over.x >= over.y:
					continue
				met.append(x)
				roofed_over[front_index][x] = true
				var one_roof := courtyard_of[i] >= 0 and courtyard_of[i] == courtyard_of[front_index]
				seam = seam and one_roof
				var up := buildings[front_index].rows_up_the_wall_of(back, one_roof)
				least = mini(least, up)
				most = maxi(most, up)
				var front_extension: Array[int] = extensions[front_index]
				for cell in range(over.x, over.y):
					front_extension[cell] = maxi(front_extension[cell], up)
			var back_reached: Array[bool] = reached[i]
			back_reached[col] = met.size() == under.size()
			var back_rows: Array[Vector2i] = rows_up[i]
			back_rows[col] = Vector2i(least if back_reached[col] else 0, most)
			if not met.is_empty() and met.size() < under.size():
				in_part[i][col] = _back_from(back.column_span(col), met)
			var back_seamless: Array[bool] = seamless_below[i]
			back_seamless[col] = not met.is_empty() and seam
	for i in buildings.size():
		var shifts: Dictionary[int, float] = {}
		for col in buildings[i].columns():
			var bare: Array[int] = []
			for x in _tiles_under(buildings[i], col):
				if not roofed_over[i].has(x):
					bare.append(x)
			if not bare.is_empty() and extensions[i][col] > 0:
				shifts[col] = _back_from(buildings[i].column_span(col), bare)
		buildings[i].extend_roof_over(extensions[i], shifts)
		buildings[i].mark_courtyard_seams(seamless_below[i])
		var narrowed: Array[bool] = reached[i]
		var partly: Dictionary[int, float] = {}
		partly.assign(in_part[i])
		if not narrowed.is_empty():
			var up: Array[Vector2i] = rows_up[i]
			buildings[i].mark_covered_ground_cols(narrowed, partly, up)

## How far, in px, a cell that lies over `span` is moved along its front to stand clear of the columns of the
## map's tiles in `taken`, which lie under one end of it.
func _back_from(span: Vector2, taken: Array[int]) -> float:
	var columns := _map.grid().columns()
	var west := columns.start_of(taken[0])
	var east := columns.start_of(taken[-1] + 1)
	return east - span.x if west <= span.x else west - span.y

## The cells of `building`'s front over each column of the map's tiles it stands on, `[first, end)` by
## the tile's x: `_tiles_under()` read the other way.
func _cells_over_tiles(building: Building) -> Dictionary:
	var over := {}
	for col in building.columns():
		for x in _tiles_under(building, col):
			var first: int = over[x].x if over.has(x) else col
			over[x] = Vector2i(first, col + 1)
	return over

## The cells of `front` over tile column `x` that a roof stands on, `[first, end)`, none where it is a
## power station's yard.
func _roofed_cells(front: Building, over: Dictionary, x: int) -> Vector2i:
	var cells: Vector2i = over.get(x, Vector2i.ZERO)
	if not front.is_power_station():
		return cells
	var hall := front.hall_cols()
	return Vector2i(maxi(cells.x, hall.x), mini(cells.y, hall.y))

## Gives every piece of one courtyard lot one tint (`Building.share_tint()`), so the rectangles a
## courtyard is cut into read as the one building they are rather than as three or four neighbours.
## An ordinary city takes the first piece's variant, as before. A stretch may show only part of a
## complete-context courtyard, so its first authored piece in the same canonical rectangle order
## supplies the tint instead; a hidden witness piece must not choose the visible colour. A tint
## rather than a shared variant (`Building.look_variant()`), which would erase the other authored
## rolls the buildings keep.
## `courtyard_of` is `_courtyard_lot_of()`'s answer for `_lots_with_a_building()`.
func _share_courtyard_tint(buildings: Array[Building], courtyard_of: Array[int]) -> void:
	var first_variant := {}
	if _map.has_stretch():
		for i in buildings.size():
			var lot := courtyard_of[i]
			if lot < 0 or first_variant.has(lot) \
					or not _recipe_shows_building(buildings[i].lot_rect()):
				continue
			first_variant[lot] = buildings[i].look_variant()
	for i in buildings.size():
		var lot := courtyard_of[i]
		if lot < 0:
			continue
		if not first_variant.has(lot):
			first_variant[lot] = buildings[i].look_variant()
		buildings[i].share_tint(first_variant[lot])

## Which courtyard lot (an index into the courtyards found on `map`, or -1) each of `rects` was cut
## from — single-block and apartment-complex courtyards alike, a multi-block lot (`map.zone_anchors()`) or not, since both
## go through the same `COURTYARD` branch of `_build_block()` and both can split into more than one
## rectangle. `map.lot_rect(block)` is the whole lot a courtyard's rectangles were cut from, never
## smaller than any of them, so `encloses()` is exact rather than an overlap test.
func _courtyard_lot_of(rects: Array[Rect2i]) -> Array[int]:
	var courtyard_lots: Array[Rect2i] = []
	for block: Vector2i in _map.blocks_with_layouts():
		if _map.starting_purpose(block) == GameEnums.BlockPurpose.COURTYARD:
			courtyard_lots.append(_map.lot_rect(block))
	var result: Array[int] = []
	for rect in rects:
		var found := -1
		for i in courtyard_lots.size():
			if courtyard_lots[i].encloses(rect):
				found = i
				break
		result.append(found)
	return result

## Has every public building wear one of its seven fronts (`PublicFront`), no two alike to whoever stands before them.
func _dress_the_public_buildings(buildings: Array[Building]) -> void:
	var lots: Array[Rect2i] = []
	var choices: Array[Array] = []
	for building in buildings:
		lots.append(building.lot_rect())
		choices.append(building.looks_it_may_wear())
	var looks := PublicFront.dealt(lots, choices, _map.city_seed())
	for i in buildings.size():
		if looks[i] >= 0:
			buildings[i].wear(looks[i] as PublicFront.Look)

## Makes `building` the power station when `rect` is its mass: the door over the pavement
## `CityMap.power_station_door_tiles()` names, and the transformer yard over the other block — the hall is
## the door's block and the street the mass was built across.
func _dress_the_power_station(building: Building, rect: Rect2i) -> void:
	if not _map.has_power_station() or rect != _map.lattice().blocks_rect(_map.power_station_blocks()):
		return
	var door := _map.power_station_door_tiles().position.x
	var block := _map.lattice().block_size().x
	var yard := rect.position.x if door - rect.position.x >= block else rect.end.x - block
	var over := _cells_over_tiles(building)
	var door_cells: Vector2i = over[door]
	var yard_cells: Vector2i = over[yard]
	var last_yard_cells: Vector2i = over[yard + block - 1]
	building.dress_as_power_station(door_cells.x, Vector2i(yard_cells.x, last_yard_cells.y - yard_cells.x))

## The block a lot belongs to — the city's own lots and the fronts' (`CityFronts`).
func _block_of(rect: Rect2i) -> Vector2i:
	return _map.lattice().block_of(rect.position)

## A home-block building's own fixed choice, keyed on nothing but the lot's own tile position —
## never `map.city_seed()` — so its wall/roof colour and `Building._build_windows()`'s own window
## style and lit-window pattern (keyed on `Building.look_variant()` and the building's world position, itself fixed
## since `CityMap.home_block_coordinate()` and every constant the lattice is built from are the same on every
## seed) no longer depend on the seed either. A non-home building keeps the per-seed roll.
func _variant_for(rect: Rect2i) -> int:
	if _map.is_on_home_block(rect.position):
		return absi(hash("home:%d:%d" % [rect.position.x, rect.position.y]))
	return absi(hash("%d:%d:%d" % [_map.city_seed(), rect.position.x, rect.position.y]))

## How many rows of 32 px, the size of a wall's and a roof's picture, the depth of the lot `rect` is: its own rows of
## tiles where a tile is 32 px high, and never fewer than one of wall and one of roof.
func _rows_of_wall_and_roof(rect: Rect2i) -> int:
	return maxi(mini(rect.size.y, 2), roundi(rect.size.y * _map.lattice().sizes().tile().y / float(Tuning.TILE_SIZE)))

func _height_for(rect: Rect2i, lot_depth_tiles: int) -> float:
	if _map.is_on_home_block(rect.position):
		return _home_building_height(rect, lot_depth_tiles)
	var floors: Vector2i = _FLOORS[_map.starting_purpose(_block_of(rect))]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("h:%d:%d:%d" % [_map.city_seed(), rect.position.x, rect.position.y])
	return _wall_of(rng.randi_range(floors.x, floors.y), lot_depth_tiles)

## The height of a wall of `floors` floors on a lot of `rows` rows, in px: as many whole ones as leave
## `LEAST_ROOF_ROWS` of roof and never less than one, whose lot keeps what is left of it for a roof. A lot no floor
## and roof fit on (a front yard beside her door) stands one row high.
func _wall_of(floors: int, rows: int) -> float:
	if rows <= _front_grid.tiles_of_floors(1):
		return Building.TILE
	return mini(floors, maxi(1, _front_grid.floors_in(rows - LEAST_ROOF_ROWS))) * _front_grid.floor_height()

## Whether the lot `rect` is the one the door's own world-space span stands in front of, which is
## her building: the one place the city works that out, read by the height and handed to the
## building (`Building.mark_as_her_building()`). It reads only `_door_world_x_range()`, which needs
## `map.home_tile_rect()`, already fixed by the generator, so it is askable before
## `_spawn_home()` builds the door sprite (see `build()`'s own ordering note).
func _is_door_lot(rect: Rect2i) -> bool:
	var world := _map.tile_rect_to_world(rect)
	var door_x_range := _door_world_x_range()
	return world.position.x < door_x_range.y and world.end.x > door_x_range.x

## `HOME_BUILDING_FLOORS` for the lot her door stands in front of, one for the home block's others: fixed, so
## `_height_for()`'s home branch moves no RNG stream at all.
func _home_building_height(rect: Rect2i, lot_depth_tiles: int) -> float:
	return _wall_of(HOME_BUILDING_FLOORS if _is_door_lot(rect) else 1, lot_depth_tiles)

## The city today. Repaints the ground from the block purposes `state` currently holds,
## then re-dresses it: the props a block has and the condition its buildings are in both
## follow from what the block now is.
##
## This is the per-day half: the city is built once and reused, and the between-days screen
## only has to restart the events. Rebuilding the block interiors is cheap (the buildings and the lattice are untouched) and it is the
## only way a requisitioned park can stop having swings in it.
##
## **The escape's city is the same call with its section's spec** (`DaySpec`), since what
## differs is settings rather than steps: `spec.closes_the_streets()` says whether the day grows its
## route tree and closes streets off it (`_close_streets()`) or has its walk handed in once it
## is planned (`tint_the_route()` — the escape's chains, planned after the city is dressed, are
## not a tree for `ClosurePlanner` or `RegionPlanner` to be stated against, so
## `streets().route_tree()` and `streets().region_plan()` answer `null` and
## `streets().closures()` is empty, which is what their own contract says about a city whose day
## has grown none); `spec.pastes_posters` says whether the crews paste at dawn
## (`PosterWalls.dress_for()`) or the walls only show what the run left
## (`PosterWalls.show_only()`). The repaint, the door, the ground, the litter, the block
## dressing and the street trees happen either way, because the parks she walks through have to
## be the parks the run's seed built. The run flow hands `spec` in on every day and every
## section (`DayDirector.start()`, the same object the day's event manager is handed); left out, as a rig that
## builds a city with no run flow leaves it, it is a day's (`DaySpec.for_day()`). `day` is the
## calendar's — the escape is walked on the last day's — and `rng` the closures' stream.
##
## Overrides CityDressing.start_day.
func start_day(state: CityState, day: int, rng: RandomNumberGenerator,
		spec: DaySpec = null) -> void:
	if spec == null:
		spec = DaySpec.for_day(day)
	_dress(state, day)
	if spec.closes_the_streets():
		# Last, and after the repaint: which blocks are calm is what the closure invariant is
		# stated over, and a requisitioned park is not one of them.
		_close_streets(spec, rng)
	else:
		_show_the_signal_heads(null)
	# And after the closures, since a `FALLEN_TREE` closure is what empties a pit. The day's start
	# runs it once more after the day's seals are planned — see `refresh_street_trees()`.
	refresh_street_trees()
	# After the tree is grown, which is what the dawn's pasting reads "the streets she uses most"
	# off, and after `_dress_blocks()`, which is what says a front has burnt: the walls paste on
	# this word (`PosterWalls.dress_for()`).
	day_dressed.emit(day, spec)
	scenery.update(_home_scenery_view(), true)

## Everything a day does to the city before its streets are closed: the repaint, the door, the
## ground, the litter and the block dressing.
func _dress(state: CityState, day: int) -> void:
	scenery.use_view(_home_scenery_view())
	_map.repaint(state, _trace)
	_day = day
	# After `RunCalendar.begin_day()`'s own dawn photograph (`main.gd` calls this after
	# that), so a lost day 10's scar is already given back by the time this reads the run's
	# scars.
	_sync_home_door()
	_paint_ground()
	_hold_the_garbage_page()
	_decals.set_placed(_recipe_litter(day))
	_dress_blocks(state)

## Recipe activity is installed by its runtime after this shared day presentation. The
## explicit construction witness supplies global route/region context without randomly
## scheduling new closures over the authored composition.
##
## **A stretch pastes no dawn**: its posters are the recipe's own (`setup.posters`), so the walls are
## marked pasted through today before the day starts and nothing the seed would paste appears.
##
## `spec` is the walk's, as `start_day()` takes it (whether the region wall stands is its answer);
## left out, it is a day's (`DaySpec.for_day()`).
##
## Overrides CityDressing.start_recipe_day.
func start_recipe_day(state: CityState, day: int, _rng: RandomNumberGenerator,
		spec: DaySpec = null) -> void:
	if spec == null:
		spec = DaySpec.for_day(day)
	_dress(state, day)
	scenery.update(_home_scenery_view(), true)
	var edges := _map.witness_only()
	var walk := _tutorial_route_for(spec)
	var tree := RouteTree.for_day(_map, day, walk)
	var plan := RegionPlanner.plan_day(_rows, _map, spec, tree, _fronts.house_doors())
	_map.restore_edges(edges)
	var closures: Array[RoadClosure] = _map.recipe_road_closures().duplicate()
	_streets.begin_day(tree, plan, closures, walk)
	_show_the_signal_heads(plan)
	var dug_up := _roads_dug_up(closures)
	_map.close_streets(closures, dug_up)
	_stand_what_shuts_the_streets(closures, dug_up)
	if _map.has_stretch():
		_run.posters().mark_pasted_through(day)
	day_dressed.emit(day, spec)

## **The tutorial route the day `spec` walks, handed only while its park is one she has not settled in
## this act**: the route of the walk the spec names (`DaySpec.tutorial_walk()`), and null for a day
## that walks none, for a city handed no walks, and for a route whose park she settled in. Day 2's
## route ends at the second park, so a player who settled there on day 1 finds it spoiled and off
## day 2's tree: no branch could be grown along the route while the seals still closed its mouths,
## so that day 2 is an ordinary day and the park she remembers is shown spoiled as any is. Day 1's
## list of parks settled in is empty.
func _tutorial_route_for(spec: DaySpec) -> TutorialRoute:
	if _tutorial_walks == null:
		return null
	var route := _tutorial_walks.route_for(spec.tutorial_walk())
	if route == null or _run == null:
		return route
	return null if route.has_its_park_among(_run.calendar().settled_this_act()) else route

## Shows every traffic light's head but those `plan` takes down for the day (`RegionPlan.lights_taken_down()`); every
## head on a day with no region plan.
func _show_the_signal_heads(plan: RegionPlan) -> void:
	var down: Array[Vector2] = []
	if plan != null:
		down = plan.lights_taken_down()
	for place: Vector2 in _signal_heads:
		_signal_heads[place].visible = not down.has(place)

## The closed streets of the day `spec` describes. The whole street comes out of the network; the
## barriers stand at its two mouths, where they can be seen from the junction rather than found half
## way down.
func _close_streets(spec: DaySpec, rng: RandomNumberGenerator) -> void:
	var day := spec.day_number()
	for node in _closure_nodes:
		node.queue_free()
	_closure_nodes.clear()
	# Before the closures, because they are placed off it. See `ClosurePlanner._shuffled_candidates`.
	# Tinted before the region plan or the closures, so a tree a closure has not yet touched is what
	# the tint answers for.
	var walk := _tutorial_route_for(spec)
	var tree := RouteTree.for_day(_map, day, walk)
	# Every day's tree is tinted, day 1's included, so the player can learn the yellow
	# (inbox #1953 in misty-panda).
	tint_the_route(tree)
	# Before the closures too: a closure may not land on a region boundary (wall or door), which
	# `ClosurePlanner.plan_day` needs handed to it rather than recomputing — see its own doc.
	var plan := RegionPlanner.plan_day(_rows, _map, spec, tree, _fronts.house_doors())
	_trace.note("plan", "regions: %d boundary, %d wall, %d door, calm by region: %s"
			% [plan.wall_segments().size() + plan.door_segments().size(), plan.wall_segments().size(),
			plan.door_segments().size(), RegionPlanner.regions_with_calm(_map)])
	# Before anything shuts a street: where a house may burn today, and the streets its engine comes by, which the closures
	# here and the seals and the day's rows after them leave open.
	var fires := FireStreets.plan_day(_rows, _map, spec, tree, plan)
	if not fires.is_empty():
		_trace.note("plan", fires.summary_words())
	var closures := ClosurePlanner.plan_day(_rows, _map, spec, rng, tree, plan, _trace, fires)
	_streets.begin_day(tree, plan, closures, walk, fires)
	_show_the_signal_heads(plan)
	var dug_up := _roads_dug_up(closures)
	_map.close_streets(closures, dug_up)
	_stand_what_shuts_the_streets(closures, dug_up)

## Stands what is seen of the closed streets and of the roads dug up in them, with the bodies that stop her.
func _stand_what_shuts_the_streets(closures: Array[RoadClosure], dug_up: Array[RoadDugUp]) -> void:
	_ground_shut_off.clear()
	for closure in closures:
		_spawn_closure(closure)
	for road in dug_up:
		_dig_up(road)

## The route's own curbstones, tinted — a trial of whether a faint hint on the ground can stay under
## the threshold of being noticed as one; see `docs/CITY.md`, "Guiding her to the calm". **One tint
## for every walk**: the day's tree, handed in by `_close_streets()` as soon as it is grown, and the
## escape's two chains, handed in by `DayDirector.start()` after every plan of the section, a restart's included.
## *(Inbox #747: "yes, of course the yellow tint. we spent the whole game establishing that why would
## it be different in the last section?")*
##
## No second layer: `GroundLayers.build_tile_set()` already gave every kerb source
## (`GroundTiles.ROUTE_KERB_SOURCES`) a tinted twin (`GroundTiles.route_twin_of`), and every curb picture
## one whose three px along the road (`GroundKit.tinted_part()`) are blended toward
## `Palette.ROUTE_KERB_TINT` by `GroundLayers.ROUTE_KERB_TINT_ALPHA` — so the paving around the stone is
## untouched. This only ever decides *which* cells qualify and re-sets each straight onto `scenery_ground`
## at its twin, same atlas coordinates: the two can never disagree about a cell's coordinates,
## because there is only the one layer. A twin that was never registered (an incomplete art drop)
## leaves the tile on its plain source, the same graceful fallback `GroundLayers` gives everywhere
## else. Alpha zero is the trial's off switch, with nothing else to change.
##
## **A kerb tile qualifies when the walk marks it** (`RouteSource.marks_the_kerb_at()`) **— the mark
## says *this street*, not *this sidewalk*.** Both pavements of every street the walk runs along are
## tinted, from intersection to intersection, whichever of the street's own cells the walk actually
## used: a tree that only uses part of a segment — leaving it over a square, say — still tints the
## whole segment (but past a courtyard's archway that no route walks past, on trial:
## `ArchwayTintEnd`; no route leaves a street by an alley: `RouteTree`), and a chain tints every
## street it walks
## (`SealPlanner.runs_through()`), the same set the escape's events stand on and its seals spare.
##
## **Never the street a route to a park ends beside** (the end cell on it is route ground, not a route
## street: the yellow stops at the box on the park's corner), **never a street the walk only crosses
## at a junction, and never an unwalked stretch of the main road.** A junction cell resolves to no segment at all (`StreetNetwork.segment_containing`), so
## crossing one — a route switching pavements, or cutting through from a square — marks
## no street; `RouteTree.junctions()`'s own doc says the same thing from the other side, that such a
## crossing "contributes a junction no on-tree street names", and a chain's street it only turns at
## is sealed and carries no tint. And the main road's own cells, anywhere but at a junction, are off
## the tree's growth graph entirely (`RouteTree._is_off_the_growths_graph`), so no segment of the
## spine is marked on a day unless the tree's trunk genuinely had to walk it.
##
## **The placement rules keep the narrower question.** `RouteSource.carries_a_route(tile)` — whether
## the walk runs along *this cell* — is what a wall, a piece of friction or a set piece still asks;
## only the paint here asks the wider one, so nothing about where a body may stand moves with the
## mark. `_paint_ground()` paints every kerb cell its plain source first, so a twin from yesterday's
## walk cannot survive into today's.
##
## Overrides CityDressing.tint_the_route.
func tint_the_route(route: RouteSource) -> void:
	_tinted_route = route
	scenery_ground.repaint()

## The scenery's residency (`SceneryResidency.update()`) brought to `view` at once, every chunk and
## building within it prepared now: the day's start asks it round where she is put down, so the
## first frame there draws a whole street.
##
## Overrides CityDressing.prepare_scenery_in.
func prepare_scenery_in(view: Rect2) -> void:
	scenery.update(view, true)

## How many of the harbor's pictures this frame has the renderer draw (`SceneryGround.water_pictures()`), for the frame record.
func water_pictures() -> int:
	return scenery_ground.water_pictures()

## Whether a kerb tile is on today's tinted walk.
func _is_on_the_tinted_route(tile: Vector2i) -> bool:
	return _tinted_route != null and _tinted_route.marks_the_kerb_at(tile)

## Every building this city built, fixed for the run — read by `DebugLayers` so its bounding-box
## layer can trace each one's own `shape` rather than a second list of them.
##
## Overrides CityDressing.buildings.
func buildings() -> Array[Building]:
	return _buildings

## The lights on the spine (`TrafficSignals`), for whoever reads which junction shows red.
func traffic_signals() -> TrafficSignals:
	return _signals

## Which way the ground is scheduled this run (`schedule_scenery()`, the `--ground-mode` flag).
func ground_mode_in_force() -> SceneryGround.Mode:
	return _ground_mode

## Today's trees, bollards and playground frames (rebuilt daily by `_dress_blocks`), plus the
## street trees fixed for the whole run — read by `DebugLayers` so its shadow layer can trace
## each one's own `shape` the same way, and by `tests/test_blocks.gd`'s spacing check.
##
## Overrides CityDressing.props.
func props() -> Array[Node2D]:
	var all: Array[Node2D] = []
	all.append_array(_props)
	all.append_array(_street_trees)
	return all

## Today's streets as dawn left them (`DayStreets`): the route tree, the region wall and doors, the
## closures and the region a siting reads. The same object for the city's whole life; its answers
## change only at a dawn that closes streets, or when a rig or a scene recipe replaces the plan.
func streets() -> DayStreets:
	return _streets

## The fronts the run's story changes (`CityFronts`): the burnt frontage, the way in behind a
## sidewalk, a block shown during the day, the neighbor's window and her sealed door. Built once in
## `build()`, over the buildings and her door, which are fixed for the run.
##
## Overrides CityDressing.fronts.
func fronts() -> CityFronts:
	return _fronts

func _spawn_closure(closure: RoadClosure) -> void:
	# Supports precede the rails mounted on them. The sign's panel draws its composite
	# after the rail, at the run midpoint rather than at a panel endpoint.
	for feet in closure.posts(_map):
		var post := ParkFenceMarker.new()
		post.use_atlas(_atlas)
		post.draw_through(_scenery_drawer)
		post.stand_as(ClosureMarker.Piece.POST, closure.kind(), true)
		post.position = feet
		_add_closure_node(post, true)
	var mouths := closure.mouth_centres(_map)
	for n in mouths.size():
		_spawn_barrier(closure, mouths[n], n == 0)
	if closure.kind() == RoadClosure.Kind.CRANE:
		_stand_the_crane(closure.cause_centre(_map))
	elif ClosureMarker.cause_picture(closure.kind(), closure.barrier_runs_across()) != &"":
		_stand_the_cause(closure)

## Stands the crane on the middle of its street, `middle`, with what hangs from it (`CraneLoad`): the tank right behind the crane,
## and what it shades of the street. It needs no body, since no way opens on its street between the barriers
## (`RoadClosure.takes_a_crane()`).
func _stand_the_crane(middle: Vector2) -> void:
	var crane := StreetFilling.crane()
	var begins_at := fposmod(middle.x + middle.y, CraneLoad.lasts())
	var foot := crane.pieces()[-1].foot()
	var tank := CraneLoadSprite.new(CraneLoad.tank(), foot, Color.WHITE, begins_at, _atlas, _scenery_drawer, _drawn_view)
	tank.position = middle + Vector2(0.0, foot)
	_add_closure_node(tank, true)
	if not _atlas.draws_shadows_as_polygons():
		var shade := CraneLoadSprite.new(CraneLoad.shadow(), 0.0, Palette.SHADOW, begins_at, _atlas, _scenery_drawer, _drawn_view)
		shade.position = middle
		_add_closure_node(shade, true)
		DrawLayer.draw_on(shade, DrawLayer.Layer.SHADOWS)
	_fill_the_street(crane, middle)
	_ground_shut_off.append(crane.ground_at(middle))

## Lays `shown` across a closed street, the middle of the street at `middle`: each of its pieces at its own foot
## (`DrawLayer.add_slices()`), the furthest with the shadow of them all.
func _fill_the_street(shown: StreetFilling.Picture, middle: Vector2) -> void:
	var slices: Array[Node2D] = []
	var feet := PackedVector2Array()
	for piece in shown.pieces():
		slices.append(StreetFillingSprite.new(shown, piece, slices.is_empty(), _atlas, _scenery_drawer))
		feet.append(middle + Vector2(0.0, piece.foot()))
	DrawLayer.add_slices(self, slices, feet)
	for slice in slices:
		_track_closure_node(slice)

## The roads dug up in the streets `closures` closes for roadworks (`RoadDugUp`): each where it keeps clear of the doors of the
## houses above it, whose fronts the pictures of a street running across meet.
func _roads_dug_up(closures: Array[RoadClosure]) -> Array[RoadDugUp]:
	var found: Array[RoadDugUp] = []
	for closure in closures:
		if closure.kind() != RoadClosure.Kind.ROADWORKS:
			continue
		var middle := closure.cause_centre(_map)
		var wall := middle.y - closure.barrier_width() * 0.5
		var doors: Array[float] = []
		if not closure.barrier_runs_across():
			for building in _buildings:
				if absf(building.global_position.y - wall) < 2.0:
					doors.append(building.to_global(building.way_in_local_point(building.to_local(middle).x)).x)
		var dug_up := RoadDugUp.in_the_street(closure, _map, doors)
		if dug_up != null:
			found.append(dug_up)
	return found

## Digs a road up: its picture, and the body that stops her at it as its closed tiles stop everybody else.
func _dig_up(road: RoadDugUp) -> void:
	_fill_the_street(road.filling(), road.middle())
	var ground := road.filling().ground()
	_ground_shut_off.append(road.filling().ground_at(road.middle()))
	var body := Footprint.new().add(GroundShape.rect(ground.size * 0.5), ground.get_center()).body()
	body.position = road.middle()
	_add_closure_node(body, false)

## Lays what closed the street on the street's middle.
func _stand_the_cause(closure: RoadClosure) -> void:
	var marker := ClosureMarker.new()
	marker.use_atlas(_atlas)
	marker.draw_through(_scenery_drawer)
	marker.stand_as(ClosureMarker.Piece.CAUSE, closure.kind(), closure.barrier_runs_across())
	marker.position = closure.cause_centre(_map)
	_add_closure_node(marker, true)

## What stands across one end of a closed street or along one run of a shut park's edge, `at_a` the upper or left end of a street:
## its picture, and one static body behind the whole line, which is what she and everybody else is stopped by.
func _spawn_barrier(closure: RoadClosure, at: Vector2, at_a: bool) -> void:
	var footprint := _barrier_footprint(closure)
	if closure is ParkClosure:
		_stand_the_fence(closure as ParkClosure, at)
	else:
		_fill_the_street(StreetFilling.barrier(closure.barrier_runs_across(), at_a), at)
	var body := footprint.body()
	body.position = at
	_add_closure_node(body, false)
	var size := _barrier_size(closure)
	_ground_shut_off.append(Rect2(at - size * 0.5, size))

## The panels of one run of a shut park's fence, with the sign on the middle one. The panels are the run's slices
## (`DrawLayer.add_slices()`), each standing at its own feet, so a run going away from the camera y-sorts panel by panel against
## her. They run post to post (`ParkClosure.rail_ends()`), edge to edge across the run's real length.
func _stand_the_fence(fence: ParkClosure, at: Vector2) -> void:
	var across := fence.barrier_runs_across()
	# An open end's post is inset on its own ground. Rails end on that post, while
	# the collision continues to cover the entire entrance as planned.
	var start_inset := 0.0 if fence.start_turns_a_corner() else ParkClosure.POST_HALF
	var end_inset := 0.0 if fence.end_turns_a_corner() else ParkClosure.POST_HALF
	var width := fence.barrier_width() - start_inset - end_inset
	var middle := at + (Vector2.RIGHT if across else Vector2.DOWN) * (start_inset - end_inset) * 0.5
	var ends := fence.rail_ends()
	var pitch := float(AtlasTable.baked().native_size(ClosureMarker.FENCE_ACROSS).x) if across else 44.0
	var panels := maxi(1, roundi(width / pitch))
	var span := width / panels
	var sign_panel := panels / 2
	if not across:
		# This is the nearest panel whose elevated rail can cross the sign. Draw the
		# composite after that rail; later panels start at or below the sign's feet.
		var sign_from_start := at.y - (middle.y - width * 0.5)
		sign_panel = mini(panels - 1,
				ceili((sign_from_start + ParkFenceMarker.UPPER_RISE) / span) - 1)
	var feet := DrawLayer.slice_feet(ends[0], ends[1], panels)
	var slices: Array[Node2D] = []
	for i in panels:
		var panel := ParkFenceMarker.new()
		panel.use_atlas(_atlas)
		panel.draw_through(_scenery_drawer)
		panel.stand_as(ClosureMarker.Piece.SIGN if i == sign_panel else ClosureMarker.Piece.FENCE,
				fence.kind(), across)
		panel.cover_slice(span)
		panel.mount_rail(i < panels - 1, -fence.outward().x * 4.0)
		panel.mount_sign(at - feet[i])
		slices.append(panel)
	DrawLayer.add_slices(self, slices, feet)
	for panel in slices:
		_track_closure_node(panel)

## **A closure's barrier line as a solid**: one box `barrier_width()` long and
## `Tuning.CLOSURE_BARRIER_DEPTH` deep, laid across the street or along the park's edge, its origin
## at the line's middle. Its body stops her (`_spawn_barrier()`); its tiles are closed ground, since
## the line stands on a mouth the closure takes (`CityMap.close_streets()`), so every other mover is
## stopped by the same line.
static func _barrier_footprint(closure: RoadClosure) -> Footprint:
	return Footprint.of(GroundShape.rect(_barrier_size(closure) * 0.5))

static func _barrier_size(closure: RoadClosure) -> Vector2:
	var width := closure.barrier_width()
	return Vector2(width, Tuning.CLOSURE_BARRIER_DEPTH) if closure.barrier_runs_across() \
			else Vector2(Tuning.CLOSURE_BARRIER_DEPTH, width)

func _add_closure_node(node: Node, y_sorted: bool) -> void:
	if y_sorted:
		add_entity(node)
	else:
		add_child(node)
	_track_closure_node(node)

## Keeps a closure's node for the day, to be taken down with it, and hands a picture to the scenery.
func _track_closure_node(node: Node) -> void:
	_closure_nodes.append(node)
	if node is ScenerySprite:
		scenery.register((node as ScenerySprite).residence())

func _dress_blocks(state: CityState) -> void:
	for prop in _props:
		prop.queue_free()
	_props.clear()
	# Yesterday's went with the props; today's is put out once the day is planned.
	_garbage.clear()
	_sacks = null
	_take_down_the_park_people()
	_park_seats.clear()
	if _map.has_stretch():
		_dress_the_stretch()
	else:
		for block: Vector2i in _map.blocks_with_plans():
			var purpose := state.purpose_of(_map.plans_by_block(), block)
			_dress_block(block, purpose)
		_dress_precincts()
	for building in _buildings:
		var listed: Dictionary = _map.stretch_building_on(building.lot_rect())
		building.show_condition(int(listed.condition) as Building.Condition if not listed.is_empty() \
				else condition_for(state.purpose_of(_map.plans_by_block(), _block_of(building.lot_rect()))))
		building.show_day(_day)
	_fronts.mark_the_burnt_frontage()

## A stretch's props are its recipe's (`CityMap.stretch_prop_list()`): every tree and bollard where the
## recipe puts it, in place of the rolls a day's blocks and streets would make, and its sacks with the garbage
## (`put_out_the_garbage()`). A playground on it has its
## pieces, since where they stand is told by its ground.
func _dress_the_stretch() -> void:
	for listed in _map.stretch_prop_list():
		if int(listed.kind) in [Prop.Kind.SACK, Prop.Kind.SACK_PILE]:
			continue
		var prop := Prop.new()
		prop.dress(_atlas, int(listed.kind) as Prop.Kind, int(listed.variant), float(listed.scale))
		prop.position = listed.at
		_add_prop(prop)
	for block: Vector2i in _map.blocks_with_plans():
		var layout := _map.layout_of(block)
		if layout != null and layout.has_playground() \
				and _map.tile_type_at_world(_map.swing_position(block)) == GameEnums.TileType.PLAYGROUND:
			for piece in _map.park_furniture(block).pieces():
				_stand_in_the_park(piece)

## **Today's garbage put out** (`GarbageSacks`): on the tiles the day rolls, or on a stretch where the recipe lists it,
## clear of what `plans` stand there, of the street's fixtures, of the houses' ways in and of what shuts a street. Asked once the day's plan is
## made, before the first frame of the day, as the parks' people are. Asked again it is put out anew.
##
## Overrides CityDressing.put_out_the_garbage.
func put_out_the_garbage(plans: Array[EventPlan]) -> void:
	for placed: GarbageSacks.Placed in _garbage:
		_take_away(placed)
	_garbage.clear()
	var kept_open: Array[Rect2] = []
	if _day >= GarbageSacks.LARGE_DAY:
		kept_open = _fronts.sheet_ground()
	_sacks = GarbageSacks.new(_map, _day,
			TakenGround.new(_map, plans, _fronts.doorways() + _ground_shut_off, kept_open))
	for placed in _sacks.put_out(_garbage_sites()):
		_add_garbage(placed)

## Asked once the city is built. A stretch leaves none bare: its garbage and its posters are its recipe's.
##
## Overrides CityDressing.before_a_large_heap.
func before_a_large_heap() -> Array[Vector2i]:
	if _map.has_stretch():
		return []
	return GarbageSacks.before_a_large_heap(_map, TakenGround.new(_map, [] as Array[EventPlan], _fronts.doorways()))

## **The garbage on the ground of `plan`, a row of the day put down after it, stands elsewhere** (`GarbageSacks`). She sees
## neither go nor come: a unit's rows are put down outside the radius the events stream in, and a row put on her way out of
## her sight.
##
## Overrides CityDressing.make_way_for.
func make_way_for(plan: EventPlan) -> void:
	if _sacks == null:
		return
	var moved := _sacks.make_way_for(plan)
	for placed: GarbageSacks.Placed in moved:
		if _garbage.has(placed):
			_take_away(placed)
			_garbage.erase(placed)
		if moved[placed] != null:
			_add_garbage(moved[placed])

func _garbage_sites() -> Array[GarbageSacks.Site]:
	if not _map.has_stretch():
		return GarbageSacks.sites_on(_map, _day)
	var sites: Array[GarbageSacks.Site] = []
	for listed in _map.stretch_prop_list():
		if int(listed.kind) in [Prop.Kind.SACK, Prop.Kind.SACK_PILE]:
			sites.append(GarbageSacks.site_at(_map, listed.at, int(listed.kind) == Prop.Kind.SACK_PILE))
	return sites

func _add_garbage(placed: GarbageSacks.Placed) -> void:
	if not _recipe_contains(placed.at()):
		return
	var sack := Prop.new()
	sack.dress_as_garbage(_atlas, placed)
	_garbage[placed] = sack
	_add_prop(sack)
	if placed.stops_her():
		_map.obstruct_tiles(placed.get_instance_id(), placed.tiles_under(_map.grid()), true)

## Takes `placed` out of the city, and a large heap off the map's record of solid bodies, where `_add_garbage()` put it so
## that the crowd, whoever chases her, the red arrow and a task's place all go by it.
func _take_away(placed: GarbageSacks.Placed) -> void:
	_map.release_obstruction(placed.get_instance_id())
	var prop := _garbage[placed]
	_props.erase(prop)
	prop.queue_free()

## The page of the garbage held on a day that has any and let go on one that has none, a recipe's stretch by what it lists.
func _hold_the_garbage_page() -> void:
	var has_any := TrashKit.is_out_on(_day) or not _map.stretch_litter_list().is_empty() \
			or (_map.has_stretch() and not _garbage_sites().is_empty())
	if has_any == _holds_garbage:
		return
	_holds_garbage = has_any
	if has_any:
		_atlas.acquire(TrashKit.ATLAS_GROUP)
	else:
		_atlas.release(TrashKit.ATLAS_GROUP)

## What a block's buildings look like now. A boarded-up street and a burnt-out one are the
## same footprints and very different places. The dawn dressing's and the fronts' own
## (`CityFronts.present_block()`), so a block shown during the day looks as a dawn would show it.
static func condition_for(purpose: GameEnums.BlockPurpose) -> Building.Condition:
	match purpose:
		GameEnums.BlockPurpose.BOARDED_UP:
			return Building.Condition.BOARDED
		GameEnums.BlockPurpose.BURNT_OUT:
			return Building.Condition.BURNT
		_:
			return Building.Condition.LIVED_IN

## A park's things, trees and a quiet square's statue or fountain, placed from the *city* seed rather than
## the day's, so a park looks the same every morning. A fixed city the player can learn has to include
## its trees. The statue or the fountain stands wherever the layout carved its footing, whatever the
## block is today: its footing is solid for the whole run (`CityMap.index_posts()`), so a requisitioned
## square keeps it standing on the churned ground.
func _dress_block(block: Vector2i, purpose: GameEnums.BlockPurpose) -> void:
	var layout: BlockLayout = _map.layout_of(block)
	if not layout or not layout.has_open_ground():
		return
	if purpose == GameEnums.BlockPurpose.PARK:
		_furnish_the_park(block, layout)
	if layout.has_monument():
		var monument := Prop.new()
		monument.dress(_atlas, Prop.Kind.FOUNTAIN
				if layout.monument() == BlockLayout.Monument.FOUNTAIN else Prop.Kind.STATUE)
		monument.position = _map.tile_rect_to_world(layout.monument_rect()).get_center()
		_add_prop(monument)

	for planted in ParkTrees.planted(_map, block, purpose):
		var tree := Prop.new()
		tree.dress(_atlas, Prop.Kind.TREE, planted.variant(), planted.scale())
		tree.position = planted.at()
		_add_prop(tree)

## Stands the park's benches, its trees and everything else of it where its one owner has them (`CityMap.park_furniture()`); in the park this run fences,
## only the trees clear of the fence.
func _furnish_the_park(block: Vector2i, layout: BlockLayout) -> void:
	var furniture := _map.park_furniture(block)
	var seats: Dictionary[Vector2, ParkThing] = {}
	for bench in furniture.benches():
		if not _recipe_contains(bench.at()):
			continue
		var stands := ParkThing.bench(_atlas, _scenery_drawer, bench.way())
		stands.position = bench.at()
		seats[bench.at()] = stands
		_add_prop(stands)
	_park_seats[block] = seats
	for standing in furniture.others():
		var thing := _stand_in_the_park(standing)
		if standing.thing() == ParkThing.SWINGS and _recipe_contains(standing.at()):
			seats[Playground.seat_at(standing.at())] = thing
	var is_fenced := _map.fenced_park_block() == block and ClosurePlanner.calm_area_rect(_map, block) == layout.open_ground()
	for planted in furniture.trees_within_a_fence(Tuning.CLOSURE_BARRIER_DEPTH) if is_fenced else furniture.trees():
		_stand_in_the_park(planted)

## Stands one thing of a park: a lamp hears the street lamps, and a sandbox has its front plank apart.
func _stand_in_the_park(standing: ParkFurniture.Standing) -> ParkThing:
	var thing := ParkThing.of(_atlas, _scenery_drawer, standing)
	thing.position = standing.at() + thing.sorts_at()
	if standing.thing() == ParkThing.LAMP and _recipe_contains(standing.at()):
		_street_lamps.glowing.connect(thing.shine)
		thing.shine(_street_lamps.strength())
	_add_prop(thing)
	if standing.thing() == ParkThing.SANDBOX:
		var plank := ParkThing.front_of_the_sandbox(_atlas, _scenery_drawer)
		plank.position = standing.at() + plank.sorts_at()
		_add_prop(plank)
	return thing

# ----------------------------------------------------------- the park's people ---

## **The park's people stood in every park the day leaves open** (`ParkPeople`, `ParkFigure`):
## every park dressed today (`_dress_block()`), on its benches and beside its paths, unless
## it is the park this run fences, whose fence is the whole of what it shows, or calm ground today's
## dawn spoils (`spoiled`, tile rects: `EventManager.spoiled_ground()`), whose things standing in
## it are what the park is busy with today, so the spoiler empties it from the first frame rather
## than in front of her. Asked once the day's plan is made, before the first frame of the day
## (`DayDirector._plan_the_walk()`), so from the opening shot's first frame to the end of the day
## nothing is added and nothing is taken away but by day 12's cordon (`park_people_within()`).
## **Every figure's picture keeps clear of `kept_clear`**, world rects of what the dawn stood in the
## parks before them (the squirrels' group: `EventManager.ambient_ground()`), so a person and an
## animal never share ground; the people yield because the animals' place is the day's and theirs is
## the city's, so what moves is a figure's spot, rolled again as for a tree.
## Yesterday's are taken down first, so asking again for the same day stands the same people.
##
## Overrides CityDressing.people_the_parks.
func people_the_parks(spoiled: Array[Rect2i], kept_clear: Array[Rect2] = []) -> void:
	_take_down_the_park_people()
	_record_the_monuments()
	for block in _park_seats:
		var layout: BlockLayout = _map.layout_of(block)
		if block == _map.fenced_park_block() or _is_spoiled(layout.open_ground(), spoiled):
			continue
		var seats := _park_seats[block]
		var who_swings: ParkFigure = null
		for placed in ParkPeople.placed(_map, block, layout, kept_clear):
			var sits := placed.pose() in [ParkPeople.Pose.SITTING, ParkPeople.Pose.CHILD_SWINGING]
			var pushes := placed.pose() == ParkPeople.Pose.CHILD_PUSHING
			# A recipe's edge may leave out the seat and not who is placed there, and nobody pushes an empty swing.
			if not _recipe_contains(placed.at()) or sits and not seats.has(placed.at()) or pushes and who_swings == null:
				continue
			var figure := ParkFigure.new()
			figure.dress(_atlas, placed, _drawn_view, _scenery_drawer)
			if sits:
				var seat: ParkThing = seats[placed.at()]
				seat.seat_somebody(true)
			if placed.pose() == ParkPeople.Pose.CHILD_SWINGING:
				who_swings = figure
			elif pushes:
				figure.keep_time_with(who_swings)
			_park_people.append(figure)
			add_entity(figure)
			scenery.register(figure.residence())

## The park's people standing in `area` and not yet gone, for day 12's cordon, which walks them
## out (`ParkCordon`).
##
## Overrides WorldContext.park_people_within.
func park_people_within(area: Rect2) -> Array[ParkFigure]:
	var found: Array[ParkFigure] = []
	for figure in _park_people:
		if is_instance_valid(figure) and not figure.is_gone() and area.has_point(figure.position):
			found.append(figure)
	return found

## **The fountain, the statue and the slide of every park dressed today are on the map's record of solid bodies**
## (`CityMap.obstruct_tiles()`), as what the day stands is, so that whoever chases her comes round one and does not run across
## the water. Asked with the people, once the day's plan is made, since the plan begins by clearing that record; asked
## again it records them once.
func _record_the_monuments() -> void:
	for block in _park_seats:
		for thing in _map.park_furniture(block).solids():
			if thing.stops_a_chaser() and _recipe_contains(thing.at()):
				_map.release_obstruction(thing.get_instance_id())
				_map.obstruct_tiles(thing.get_instance_id(), thing.tiles_under(_map.grid()))

func _take_down_the_park_people() -> void:
	for figure in _park_people:
		if is_instance_valid(figure):
			figure.queue_free()
	_park_people.clear()
	for seats: Dictionary in _park_seats.values():
		for seat: ParkThing in seats.values():
			seat.seat_somebody(false)

## Whether `ground` overlaps any of `spoiled`, the calm areas the day's dawn spoiled.
static func _is_spoiled(ground: Rect2i, spoiled: Array[Rect2i]) -> bool:
	for rect in spoiled:
		if rect.intersects(ground):
			return true
	return false

## A line of posts across the carriageway at each mouth of every precinct, so a street that
## meets one reads as closed on purpose rather than as the road running out. Placed from the map
## alone, with no rng: a closed mouth is geometry, not a roll, so `CityMap.post_positions()` needs
## no seed and a test can call it without building a scene.
func _dress_precincts() -> void:
	for at in _map.post_positions():
		var bollard := Prop.new()
		bollard.dress(_atlas, Prop.Kind.BOLLARD)
		bollard.position = at
		_add_prop(bollard)

func _add_prop(prop: Node2D) -> void:
	if not _recipe_contains(prop.position):
		prop.free()
		return
	_props.append(prop)
	add_entity(prop)
	if prop is ScenerySprite:
		scenery.register((prop as ScenerySprite).residence())

## The framing of the whole city plus its border band, for the cameras that look at the city
## rather than follow her: the `--overview` view, the dev rig and the trailer's zoom-out. The
## player's own camera has no limits, so it follows her centered with the look-ahead wherever she
## stands, and the ground past the edge is painted for whatever view asks
## (`scenery_ground_source()`). The rectangle is the map grown by the band painted outside it,
## less `look_ahead`, the reach a glance toward a corner costs, which the caller hands in because it
## is the player camera's own number (`Tuning.CAMERA_LOOK_AHEAD`), not the city's.
func camera_bounds(look_ahead: float) -> Rect2:
	if _map.has_recipe_exterior() or _map.has_stretch():
		return Rect2(-100000000, -100000000, 200000000, 200000000)
	var depth := _map.outside_depth() * float(Tuning.TILE_SIZE)
	return Rect2(Vector2.ZERO, _map.world_size()).grow(depth - look_ahead)

## Walls just outside the map, so the player cannot walk off the edge of the world.
func _spawn_boundary() -> void:
	if _map.has_recipe_exterior() or _map.has_stretch():
		return
	var extent := _map.world_size()
	var t := BOUNDARY_THICKNESS
	var walls: Array[Rect2] = [
		Rect2(-t, -t, extent.x + t * 2.0, t),
		Rect2(-t, extent.y, extent.x + t * 2.0, t),
		Rect2(-t, 0.0, t, extent.y),
		Rect2(extent.x, 0.0, t, extent.y),
	]
	for wall in walls:
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		var rectangle := RectangleShape2D.new()
		rectangle.size = wall.size
		shape.shape = rectangle
		body.position = wall.get_center()
		body.add_child(shape)
		add_child(body)

# ------------------------------------------------------------------ ground ---

## Configures the ground from `assets/ground_tileset.tres` and prepares its initial nearby chunks.
##
## Which floor a cell has, whether it is cracked and which curb runs on it is GroundTiles'; the curbs,
## lines and crossings that lie on the floors are pictures laid by the px of the street (GroundPaving).
func _paint_ground() -> void:
	_tinted_route = null
	scenery_ground.configure(_map, scenery_ground_source, _composed_ground_tile_set())
	var initial := scenery.view() if scenery.view().has_area() else _home_scenery_view()
	for key in scenery_ground.keys_in(initial.grow(SceneryResidency.LOAD_MARGIN)):
		scenery_ground.prepare(key)

func _home_scenery_view() -> Rect2:
	return Rect2(_map.doorstep_world_position() - Tuning.VIEW_HALF_EXTENT,
			Tuning.VIEW_HALF_EXTENT * 2)

## Current source, independent of residency. Border and route paint use this same answer
## at boot, on approach, after a closure, and when a distant chunk returns.
func scenery_ground_source(tile: Vector2i) -> int:
	if _map.has_stretch() and not _map.in_stretch(tile):
		return -1
	if _map.has_recipe_exterior() and not _map.recipe_window().has_point(tile):
		return GroundTiles.ALLEY
	if tile.x < 0 or tile.y < 0 or tile.x >= _map.size_in_tiles().x or tile.y >= _map.size_in_tiles().y:
		return _paint_outside_the_map(tile)
	var source := GroundTiles.source_for(_map, tile, _day)
	if source in GroundTiles.ROUTE_KERB_SOURCES and _is_on_the_tinted_route(tile):
		return GroundTiles.route_twin_of(source)
	return source

func _recipe_contains(at: Vector2) -> bool:
	if _map.has_stretch():
		return _map.in_stretch(_map.world_to_tile(at))
	return not _map.has_recipe_exterior() \
			or _map.recipe_window().has_point(_map.world_to_tile(at))

## Whether a building on `lot` is shown: every one in a city, those inside a bounded recipe's
## rectangle, and in a stretch only the recipe's own (`CityMap.stretch_building_lots()`).
func _recipe_shows_building(lot: Rect2i) -> bool:
	if _map.has_stretch():
		return _map.has_stretch_building_on(lot)
	return not _map.has_recipe_exterior() or _map.recipe_window().encloses(lot)

## Applies a stretch building's listed district, variant and wall height before any derived
## geometry or shared tint is computed, so a change to the seed roll cannot change either the
## handcrafted building or a roof joined to it. Nothing for any other city.
func _draw_as_the_recipe_says(building: Building) -> void:
	var listed: Dictionary = _map.stretch_building_on(building.lot_rect())
	if listed.is_empty():
		return
	building.draw_as(int(listed.district) as GameEnums.BlockPurpose, int(listed.variant),
			float(listed.height) * Tuning.TILE_SIZE)

## The walls round a stretch, where the void meets one of its tiles and no building of its own
## stands: a body on every such tile, one row of them at a time, so she, a pursuer and a nudge from
## the crowd all stop at the edge of the scene the way they stop at a frontage. Nothing is drawn.
func _spawn_the_void_edge() -> void:
	var walled := {}
	for lot: Rect2i in _map.stretch_building_lots():
		for tile in _map.rect_tiles(lot):
			walled[tile] = true
	var edge := {}
	for y in _map.size_in_tiles().y:
		for x in _map.size_in_tiles().x:
			var tile := Vector2i(x, y)
			if not _map.in_stretch(tile):
				continue
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var beside := tile + Vector2i(dx, dy)
					if not _map.in_stretch(beside) and not walled.has(beside):
						edge[beside] = true
	var body := StaticBody2D.new()
	body.name = "VoidEdge"
	var rows := {}
	for tile: Vector2i in edge:
		if not rows.has(tile.y):
			rows[tile.y] = []
		(rows[tile.y] as Array).append(tile.x)
	for y: int in rows:
		var xs: Array = rows[y]
		xs.sort()
		var start: int = xs[0]
		var last: int = xs[0]
		for i in range(1, xs.size() + 1):
			if i < xs.size() and int(xs[i]) == last + 1:
				last = xs[i]
				continue
			var strip := _map.tile_rect_to_world(Rect2i(start, y, last - start + 1, 1))
			var shape := CollisionShape2D.new()
			var rectangle := RectangleShape2D.new()
			rectangle.size = strip.size
			shape.shape = rectangle
			shape.position = strip.get_center()
			body.add_child(shape)
			if i < xs.size():
				start = xs[i]
				last = xs[i]
	add_child(body)

func _recipe_litter(day: int) -> Array[Litter.Placed]:
	var shown: Array[Litter.Placed] = []
	if _map.has_stretch():
		for listed in _map.stretch_litter_list():
			var entry := Litter.Placed.new()
			entry.position = listed.at
			entry.texture_index = int(listed.texture)
			shown.append(entry)
		return shown
	for placed in Litter.placed(_map, day):
		if _recipe_contains(placed.position):
			shown.append(placed)
	return shown

## Starts each repaint from the scene's authored TileSet, so the composition stays stable when a
## new day chooses different damage or grass cells — the authored resource names each source's
## baked region and holds no picture, so composing it twice can never accumulate layers.
func _composed_ground_tile_set() -> TileSet:
	if _authored_ground_tile_set == null:
		_authored_ground_tile_set = scenery_ground.tile_set()
	return GroundLayers.build_tile_set(_authored_ground_tile_set, _ground_recipe, _atlas)

## What the city stops at, on each of its four sides.
##
## The resident ground covers only the current view. Outside the finite city, this continues the
## landscape far enough for that view without continuing the city itself: no roads, walkable cells
## or collision are added.
##
## **The border is the land, and each side says a different thing about why the city ends:**
##
## - **South — a sea wall, then open water.** The southern boundary street is already the *shore*
##   (`CityGenerator._place_precincts` puts a promenade there and says so), and this is the half of
##   that sentence the ground was never told. No buildings: the bulkhead row is the sea wall, its
##   coping at the promenade's level and its face dropping a tile to the water, which begins at its
##   foot on the row below *(2026-12-03: "the water currently goes all the way to the street. there
##   should be a wall ~one tile high")*, with a guard rail and lanterns standing on the coping
##   (`_fit_out_the_bulkhead`), which this does not paint.
## - **East and west — a fence, then grass going into forest.** The city runs out into open
##   country rather than stopping at anything, which is why the fence is palings and not a wall:
##   it has to say *the city ends here* without saying *you are shut in*.
## - **North — a low wall, then the mountainside.** The one side that is a wall, and it should read as
##   one: the city backs onto rock. One picture 640 px wide comes round along the edge, counted from the
##   tunnel's middle (`GroundPaving.floor_from()`), so the front's own piece of mountain takes the place of one.
##
## **Two exceptions, and they are the whole reason the exits exist.** The spine leaves by a tunnel
## north and a bridge south, so at the spine's own width the carriageway carries on through the
## border instead of being buried in it — see `_spawn_spine_exits`, and `CityEdge.Piece.TUNNEL_OVER`
## for the road going into the dark. Take the exceptions away and `CityEdge`'s whole sentence — *the
## city goes on and this is how you would leave it* — is a tunnel mouth set into a cliff with no
## road reaching it. **The two exceptions are not the same depth.** The bridge carries the road as
## far as any view asks (the deck is drawn over it, past `CityEdge.BRIDGE_DECK_PX`), because a deck is in the open; the tunnel carries it only as far as the
## portal's opening (`CityEdge.DARK_FROM_PX`), because past the mouth the road is inside the
## mountain and what is on top of it is rock.
##
## Nothing here is walkable and none of it has a `GameEnums.TileType`: this names the ground's
## pictures and where the separate animated water lies,
## and `CityMap` is untouched, so the walkable set and every guarantee stated over it are identical
## tile for tile. The boundary wall is still what stops her.
func _paint_outside_the_map(tile: Vector2i) -> int:
	return _border_source(tile.x, tile.y)

## Which border tile belongs at an outside cell. Each side is written as *what you meet, in order,
## walking away from the last kerb*, and how far out of the city a tile is is what indexes it.
##
## **The north and south bands own the corners outright, and each one keeps its own step.**
##
## **Giving a corner to whichever side it is further out of is the trap.** It reads as reasonable
## and it is a diagonal: *further out of* is a comparison between two distances, and the place where
## two distances are equal is a 45° line, so every corner of the map grows a stepped seam with
## mountain on one side and forest on the other. Nothing out there makes sense of a diagonal — there
## is no cliff face, no coastline and no reason for the woods to end at an angle.
##
## So **a band runs the full width of the map**, and the east and west bands are what is left in
## between. A mountain that carries on past the last street is a mountain; a fence that stops where
## the mountain starts is a fence meeting a hillside, which is what a fence does. What this cannot do,
## and deliberately does not, is anything *at* the corner: no headland, no bay, no new terrain.
##
## The order below is the whole rule. North first, then south, then whatever is left.
func _border_source(x: int, y: int) -> int:
	var north := -y
	var south := y - (_map.size_in_tiles().y - 1)
	var west := -x
	var east := x - (_map.size_in_tiles().x - 1)

	if _leaves_by_the_spine(x):
		var on_to_the_bridge := south > 0
		# The rows that lie under the portal's opening, whose depth is the picture's and not a count of the city's rows.
		var into_the_tunnel := north > 0 and _map.grid().rows().start_of(y + 1) \
				> -CityEdge.DARK_FROM_PX
		if on_to_the_bridge or into_the_tunnel:
			return GroundTiles.source_for(_map, Vector2i(x, clampi(y, 0, _map.size_in_tiles().y - 1)), _day)
	if north > 0:
		return GroundTiles.MOUNTAIN_FOOT if _map.grid().rows().start_of(y) >= -GroundPaving.MOUNTAIN_HIGH_PX else GroundTiles.MOUNTAIN
	if south > 0:
		return GroundTiles.BULKHEAD if south == 1 else GroundTiles.WATER
	var out := maxi(west, east)
	if out == 1:
		return GroundTiles.FENCE if west > east else GroundTiles.FENCE_EAST
	return GroundTiles.GRASS if out <= 3 else GroundTiles.FOREST

## Whether this column is the carriageway of the spine, which is the one thing that crosses the
## border rather than stopping at it. The kerbs either side stop with the city: a pavement running
## into a tunnel would be an invitation, and what is out there is lethal by design.
func _leaves_by_the_spine(x: int) -> bool:
	var up := _map.lattice().up()
	return up.is_road(x - up.start_of(_map.main_road_corridor()))
