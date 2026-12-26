extends RefCounted
## Residency is presentation only: coverage, hysteresis, reconstruction, stable identity and RNG.
## The three ground modes schedule the same lazy, nearby preparation; the rest of the suite runs
## in the default.
##
## **A combined suite, for a stated reason**: the guarantee is residency over everything registered
## with it. What `SceneryResidency` keeps resident is a decision about every consumer at once (its
## ground chunks, the buildings' windows and roofs, its water), and the claims are about what a
## view's movement does to all of them together: coverage with no duplicate owner, identity and
## collision kept across eviction, the ground's clock shared by new chunks, no global RNG consumed.
## A stand-in for each consumer would only restate what the residency hands them, so the real
## ground and a real building on every lot of a cached map are what is observed. **No `City` is
## built**: the residency is handed its parts as `City.build()` hands them (`Scene`: the map, a
## ground configured from a callable that answers each tile's source, and shadows and decals that
## draw nothing), every building is registered with it, and the suite reads the parts it made. What
## each consumer does with its own residency (a roof's units, where a water surface's cells take
## their picture from) is its own suite's (`tests/test_scenery_animation.gd`,
## `tests/test_harbor_water.gd`, `tests/test_ground_floor.gd`); what the city does
## with a dawn is `tests/test_city_buildings.gd`'s.
##
## **Its maps come from the cache of generated cities** (`tests/city_map_cache.gd`): each seed's
## map is generated once in the test process and every case is handed a copy of its own, the same
## map `CityGenerator.generate()` builds for the seed.

const MapCache := preload("res://tests/city_map_cache.gd")
const GroundCells := preload("res://tests/ground_cells.gd")
const RecordingRoofDrawer := preload("res://tests/recording_roof_drawer.gd")
const RoofReads := preload("res://tests/roof_reads.gd")
const RecordingFrontDrawer := preload("res://tests/recording_front_drawer.gd")
const AUTHORED_GROUND: TileSet = preload("res://assets/ground_tileset.tres")

## The building shadows the residency is handed, asked for a view and drawing none: the shadows'
## own streaming is `tests/test_building_shadows.gd`'s.
class IdleShadows extends BuildingShadows:
	## Overrides BuildingShadows.update_view.
	func update_view(_load_view: Rect2, _retained: Rect2, _enqueue := Callable()) -> void:
		pass

## The decals the residency is handed, asked for a view and drawing none.
class IdleDecals extends CityDecals:
	## Overrides CityDecals.update_view.
	func update_view(_load_view: Rect2, _retained: Rect2, _enqueue := Callable()) -> void:
		pass

## What the residency is handed, stood the way `City.build()` stands it: a world the residency
## follows, the map, the ground configured to take each tile's source from `source_at()`, and a
## building on every lot of the map, each registered with it.
class Scene extends RefCounted:
	var world := Node2D.new()
	var entities := Node2D.new()
	var map: CityMap
	var atlas := AtlasLibrary.new()
	var ground := SceneryGround.new()
	var scenery := SceneryResidency.new()
	var shadows := IdleShadows.new()
	var decals := IdleDecals.new()
	var buildings: Array[Building] = []

	## What each tile of the ground is painted from: the map's own answer inside it, water past its
	## south edge and grass past the others, the shape the city's border has without its bands.
	func source_at(tile: Vector2i) -> int:
		var size := map.size_in_tiles()
		if tile.y >= size.y:
			return GroundTiles.WATER
		if tile.x < 0 or tile.y < 0 or tile.x >= size.x:
			return GroundTiles.GRASS
		return GroundTiles.source_for(map, tile, 1)

	## The view from her doorstep, which is the one a run with no camera keeps.
	func home_view() -> Rect2:
		return Rect2(map.doorstep_world_position() - Tuning.VIEW_HALF_EXTENT,
				Tuning.VIEW_HALF_EXTENT * 2.0)

	## Frees the world and the shadows and decals, which the residency asks and the tree never holds.
	func free_all() -> void:
		world.free()
		shadows.free()
		decals.free()

## The recording drawer each building was handed, building to drawer: what a building drew is read
## off its own, since a building's roof is placed by its own rolls and drawn through
## the drawer `Building.equip()` handed it, as the city hands it.
var _drawers := {}
## What each building was told to draw its front with, by building.
var _fronts := {}

func run(t: TestRunner) -> void:
	for seed_value: int in [4243, 4244]:
		await _test_all_mode(t, seed_value)
		await _test_all_mode_budget(t, seed_value)
		await _test_one_mode(t, seed_value)
		await _test_frame_record(t, seed_value)
		await _test_pending(t, seed_value)
		await _test_residency_follows_the_view(t, seed_value)
		await _test_roof_phase(t, seed_value)
	_test_a_crane_is_resident_while_only_its_arm_is_in_view(t, 4243)

func _view(at: Vector2) -> Rect2:
	return Rect2(at - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2)

## The residency over the map of `seed_value`, handed the parts as the city hands them, every
## building handed a recording roof drawer that also stands each unit through the real one, so what
## each draws from here on is recorded. Every test builds its own, so none reads what another left.
func _scene_for(t: TestRunner, seed_value: int) -> Scene:
	var scene := Scene.new()
	scene.map = MapCache.of(seed_value)
	t.add_child(scene.world)
	scene.world.add_child(scene.entities)
	scene.ground.name = "Ground"
	scene.world.add_child(scene.ground)
	scene.scenery.setup(scene.world, scene.map, scene.ground, scene.shadows, scene.decals)
	scene.world.add_child(scene.scenery)
	scene.ground.use_mode(SceneryGround.Mode.ONE)
	scene.ground.configure(scene.map, scene.source_at,
			GroundLayers.build_tile_set(AUTHORED_GROUND, GroundRecipe.new(), scene.atlas))
	for key in scene.ground.keys_in(scene.home_view().grow(SceneryResidency.LOAD_MARGIN)):
		scene.ground.prepare(key)
	_drawers.clear()
	for rect: Rect2i in scene.map.building_lots():
		var lot := scene.map.tile_rect_to_world(rect)
		var drawer := RecordingRoofDrawer.new()
		drawer.real = RoofDrawer.new(scene.atlas)
		var building := Building.new(FrontGrid.new())
		var front := RecordingFrontDrawer.new()
		building.equip(scene.atlas, drawer, front)
		building.use_scenery_clock(scene.ground)
		# At dusk, when most windows are lit.
		building.show_daylight(0.0)
		building.position = Vector2(lot.get_center().x, lot.end.y)
		building.stand_on(rect, lot.size,
				absi(hash("%d:%d:%d" % [scene.map.city_seed(), rect.position.x, rect.position.y])),
				scene.map.starting_purpose(Lattices.game().block_of(rect.position)),
				float(mini(2 * FrontGrid.FLOOR_TILES, maxi(1, rect.size.y - 1)) * Tuning.TILE_SIZE))
		scene.entities.add_child(building)
		scene.buildings.append(building)
		scene.scenery.register(building.residence())
		_drawers[building] = drawer
		_fronts[building] = front
	scene.scenery.update(scene.home_view(), true)
	return scene

func _free(scene: Scene) -> void:
	_drawers.clear()
	_fronts.clear()
	scene.free_all()

func _test_residency_follows_the_view(t: TestRunner, seed_value: int) -> void:
	var scene := _scene_for(t, seed_value)
	var map := scene.map
	var home := _view(map.doorstep_world_position())
	var initial := GroundCells.used_cells(scene.ground).size()
	t.check(initial > 0 and initial < map.size_in_tiles().x * map.size_in_tiles().y / 8,
			"boot prepares a nonempty neighborhood, not the entire map")
	_check_coverage(t, scene, home)
	var unloaded := 0
	for building in scene.buildings:
		if not building.residence().is_resident():
			unloaded += 1
			t.check(not building.is_processing(), "unprepared roofs run no animation callbacks")
			t.check(_drawer_of(building).standing().is_empty() and _lit_windows(building) == 0,
					"a distant building has no window/roof preparation")
			t.check(_collision_shape(building) != null,
					"a distant building keeps its complete collision")
	t.check(unloaded > scene.buildings.size() / 2, "most buildings are unprepared at home")
	var lit_in_view := 0
	for resident in scene.buildings:
		if resident.residence().is_resident():
			lit_in_view += _lit_windows(resident)
	t.check(lit_in_view > 0, "the prepared buildings show lit windows, so an unprepared one showing"
			+ " none says something")
	var building := _a_building_with_a_roof(scene)
	var identity := building.get_instance_id()
	var collision := _collision_shape(building)
	var target := _view(building.residence().bounds().get_center())
	scene.scenery.update(target, true)
	# Lived in and powered, so the pictures say which windows the roll lit.
	building.show_condition(Building.Condition.LIVED_IN)
	building.switch_power(true)
	var windows := _window_pictures(building)
	t.check(_lit_windows(building) > 0, "the building watched has lit windows to compare")
	var roof := _drawer_of(building).drawn()
	t.check(not roof.is_empty(), "a prepared building draws a roof")
	var none: Array[int] = []
	t.check(_drawer_of(building).layout().map(_cell_and_picture) == RoofReads.units_of(building, none).map(_cell_and_picture),
			"the roof a prepared building tells its drawer to draw is the roof that stands on it")
	var layers: Array[Building.RoofObject] = []
	for entry in _drawer_of(building).standing():
		layers.append(entry.object)
	var cells := GroundCells.used_cells(scene.ground)
	var chunk_ids := _chunk_ids(scene.ground)
	# Moving the boundary repeatedly by a tile never crosses the wider eviction boundary.
	scene.scenery.update(Rect2(target.position + Vector2(32, 0), target.size), true)
	var resident_ids := _chunk_ids(scene.ground)
	for i in 12:
		scene.scenery.update(Rect2(target.position + Vector2(32 if i % 2 else 0, 0), target.size), true)
	t.check(_chunk_ids(scene.ground) == resident_ids,
			"repeated load-boundary reversals inside retention cause no allocation or eviction")
	for key: Vector2i in chunk_ids:
		t.check(_resident_layer(scene.ground, key).get_instance_id() == chunk_ids[key],
				"retained chunks preserve their actual allocation")
	var far := _view(map.world_size() - Vector2(100, 100))
	scene.scenery.update(far, true)
	t.check(not building.residence().is_resident(), "leaving the retention boundary evicts the building")
	for layer in layers:
		t.check(not is_instance_valid(layer), "eviction frees roof nodes and their texture references")
	t.check(resident_ids.values().any(func(id: int) -> bool: return not is_instance_valid(instance_from_id(id))),
			"leaving retention frees actual ground chunks")
	for tile in cells:
		if not far.grow(SceneryResidency.RETAIN_MARGIN).intersects(
				SceneryGround.bounds(SceneryGround.key_for(tile), scene.map.grid())):
			t.check(GroundCells.source_id(scene.ground, tile) == -1, "distant cells have no resident owner")
	building.show_day(12)
	building.show_condition(Building.Condition.BOARDED)
	building.switch_power(false)
	building.board_neighbor_window_at(2)
	building.hand_over_posters({_a_place_on(building): {"kind": 1, "tear": 0, "under": -1, "under_tear": 0, "side": 1}}, false)
	seed(91234)
	var expected_rng := randi()
	seed(91234)
	scene.scenery.update(target, true)
	t.check(randi() == expected_rng, "scenery reconstruction consumes no global gameplay RNG")
	t.check(building.get_instance_id() == identity and _collision_shape(building) == collision,
			"residency preserves building identity and its collision resource")
	building.show_condition(Building.Condition.LIVED_IN)
	building.switch_power(true)
	building.show_day(1)
	# The neighbor's window, boarded while the building was away, shows no room any more; every other does.
	var returned := _window_pictures(building)
	var same := returned.size() == windows.size()
	for i in mini(returned.size(), windows.size()):
		same = same and returned[i] in [windows[i], CityKit.window(CityKit.WindowLook.SEALED, false).picture()]
	t.check(same and _drawer_of(building).drawn() == roof,
			"returning artwork reconstructs the same seeded window and furniture layout")
	building.show_day(12)
	building.show_condition(Building.Condition.BOARDED)
	building.switch_power(false)
	_check_roof_ownership(t, scene)
	for cycle in 3:
		scene.scenery.update(far, true)
		await _run_the_city_clock(t, scene, Building.VENT_FRAME_INTERVAL * 1.25)
		scene.scenery.update(target, true)
		_check_roof_ownership(t, scene)
	await _redraw(t, scene)
	t.check(building.condition() == Building.Condition.BOARDED and building.neighbor_window_bay() == 2
			and _fronts_of(building).pictures().any(_is_a_sheet), "changes while unloaded survive reconstruction: boarded, the "
			+ "neighbor's window column, a sheet drawn")
	# The power was switched off while the building stood loaded, and every eviction since leaves it
	# off: lived in again (a boarded block draws no lit window whatever the power), no window is lit.
	building.show_condition(Building.Condition.LIVED_IN)
	await _redraw(t, scene)
	t.check(not _fronts_of(building).pictures().any(_is_lit),
			"and the power switched off survives it: every window stays dark")
	_check_coverage(t, scene, target)
	scene.scenery.update(far, true)
	_check_coverage(t, scene, far)
	scene.scenery.update(home, true)
	_check_coverage(t, scene, home)
	t.check(building.get_instance_id() == identity and _collision_shape(building) == collision,
			"relocation does not replace persistent building collision")
	await _check_what_the_front_is_told_survives_eviction(t, scene, far)
	# Clock belongs to the city, so a newly entered shoreline resumes its neighbors' phase: every
	# water chunk draws from the ground's one water, which runs on the city clock.
	await _run_the_city_clock(t, scene, 3.75)
	var shore := _view(Vector2(map.world_size().x * 0.5, map.world_size().y + 100))
	scene.scenery.update(shore, true)
	var water_count := 0
	for chunk: SceneryRegion in scene.ground.chunks().values():
		for child in chunk.get_children():
			if child is SceneryWater:
				water_count += 1
				t.check(not (child as SceneryWater).is_processing(),
						"a water surface runs no clock of its own")
	t.check(water_count > 1, "the phase check covers multiple water chunks")
	var waters: Array[HarborWater] = []
	for child in scene.ground.get_children():
		if child is HarborWater:
			waters.append(child)
	t.check(waters.size() == 1, "the ground stands one water for every chunk (%d)" % waters.size())
	var camera := Camera2D.new()
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.position = shore.get_center()
	scene.world.add_child(camera)
	camera.make_current()
	t.check(await _water_drawn(t, scene, 8) >= HarborWater.SIZES.size(), "the water is drawn on while the view stands at the shore")
	# Far to the north the shore is released, and the water is drawn no more.
	camera.position.y = 0.0
	camera.reset_smoothing()
	scene.scenery.update(_view(camera.position), true)
	t.check(GroundCells.used_cells(scene.ground).size() > 0 and await _water_drawn(t, scene, 6) == 0, "far from the shore no water is drawn")
	_free(scene)

## Counts the pictures of the water each frame draws, once the residency has seen the frame's view, as the frame record does.
class WaterCount extends Node:
	var ground: SceneryGround
	var drawn := 0

	func _init(of: SceneryGround) -> void:
		ground = of
		# After the residency, which works once the camera has moved.
		process_priority = 2000

	func _process(_delta: float) -> void:
		drawn += ground.water_pictures()

## How many pictures of the water `frames` draw, the first of them left out, which prepares the view.
func _water_drawn(t: TestRunner, scene: Scene, frames: int) -> int:
	await _frames(t, 2)
	var count := WaterCount.new(scene.ground)
	scene.world.add_child(count)
	await _frames(t, frames)
	var drawn := count.drawn
	count.free()
	return drawn

func _test_roof_phase(t: TestRunner, seed_value: int) -> void:
	var scene := _scene_for(t, seed_value)
	var observed := 0
	for building in scene.buildings:
		if building.district() != GameEnums.BlockPurpose.INDUSTRIAL:
			continue
		var view := _view(building.residence().bounds().get_center())
		scene.scenery.update(view, true)
		if _rotors_of(building).is_empty():
			continue
		for cycle in 3:
			var old_rotors := _rotors_of(building)
			var old_objects := _objects_of(building)
			scene.scenery.update(_view(Vector2(-10000, -10000)), true)
			t.check(not building.residence().is_resident(), "the actual fan owner crosses the eviction boundary")
			for rotor in old_rotors:
				t.check(not is_instance_valid(rotor), "eviction frees the actual moving rotor owner")
			for object in old_objects:
				t.check(not is_instance_valid(object), "eviction frees the actual fan housing owner")
			await _run_the_city_clock(t, scene, Building.VENT_FRAME_INTERVAL * 1.25)
			scene.scenery.update(view, true)
			t.check(not _rotors_of(building).is_empty(), "returning fan owner reconstructs actual rotors")
			var expected_phase := int(scene.ground.elapsed() / Building.VENT_FRAME_INTERVAL) % 2 == 1
			# The phase a rotor is stood at is what the building tells its drawer; that the drawer
			# shows the phase it is told is `tests/test_roof_entities.gd`'s.
			for entry in _drawer_of(building).standing():
				if entry.texture != Building.VENT_HOUSING:
					continue
				observed += 1
				t.check(entry.rotor_frame_b == expected_phase,
						"reentered fan rotors resume the shared city clock's phase")
			_check_roof_ownership(t, scene)
		break
	t.check(observed > 0, "phase reconstruction checks actual generated city fan rotors")
	_free(scene)

func _check_roof_ownership(t: TestRunner, scene: Scene) -> void:
	var owned := {}
	var count := 0
	for building in scene.buildings:
		if not building.residence().is_resident():
			t.check(_objects_of(building).is_empty() and _rotors_of(building).is_empty(),
					"unloaded buildings retain no roof objects or rotor textures")
		for object in _objects_of(building):
			owned[object] = true
			t.check(object.get_parent() == building,
					"resident roof art is rebuilt on its own building")
		for child in building.get_children():
			if child is Building.RoofObject:
				count += 1
				t.check(owned.has(child), "every roof object on a building is one its drawer stood")
	t.check(count > 0 and count == owned.size(), "the ownership check covers actual roof objects")

## The first prepared building whose roof draws units, so what it draws is something to compare.
func _a_building_with_a_roof(scene: Scene) -> Building:
	for building in scene.buildings:
		if building.residence().is_resident() and not _drawer_of(building).standing().is_empty():
			return building
	return scene.buildings[0]

## One roof unit as its cell and its picture, the shape two reads of a roof are compared in.
func _cell_and_picture(unit: Dictionary) -> Array:
	return [unit.cell, unit.texture]

func _drawer_of(building: Building) -> RecordingRoofDrawer:
	return _drawers[building]

## What `building`'s front last painted of `picture`, in the order it was painted.
func _painted_of(building: Building, picture: StringName) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry in _fronts_of(building).shown():
		if entry.canvas == building and entry.picture == picture and not entry.standing:
			found.append(entry)
	return found

## The recording front drawer `building` was equipped with.
func _fronts_of(building: Building) -> RecordingFrontDrawer:
	return _fronts[building]

## The roof objects the building has standing: its draws whose object it has not freed.
func _objects_of(building: Building) -> Array[Building.RoofObject]:
	var objects: Array[Building.RoofObject] = []
	for entry in _drawer_of(building).standing():
		objects.append(entry.object)
	return objects

## The turning rotors the building's standing roof objects carry (the vent housings').
func _rotors_of(building: Building) -> Array[SceneryLayer]:
	var rotors: Array[SceneryLayer] = []
	for object in _objects_of(building):
		if object.rotor != null:
			rotors.append(object.rotor)
	return rotors

## The picture each of the front's windows shows, in the order they are laid: what each room is and which are lit in one list.
func _window_pictures(building: Building) -> Array[StringName]:
	var pictures: Array[StringName] = []
	if not building.residence().is_resident():
		return pictures
	for laid in building.front().laid():
		if String(laid.part().picture()).get_file().begins_with("window_"):
			pictures.append(laid.part().picture())
	return pictures

## Whether `picture` is a window with a light in it.
static func _is_lit(picture: StringName) -> bool:
	return String(picture).get_file().begins_with("window_lit") or String(picture).get_file().begins_with("window_tall_lit")

static func _is_a_sheet(picture: StringName) -> bool:
	return String(picture).get_file().begins_with("poster_")

## The tile column of the first place a sheet may hang on `building`, or -1 for a front with none.
static func _a_place_on(building: Building) -> int:
	return building.sheet_places()[0].column() if not building.sheet_places().is_empty() else -1

## How many of the building's windows are lit.
func _lit_windows(building: Building) -> int:
	var count := 0
	for picture in _window_pictures(building):
		count += int(_is_lit(picture))
	return count

## The physics shape the building keeps for its complete collision, found among its children.
func _collision_shape(building: Building) -> Shape2D:
	for child in building.get_children():
		if child is CollisionShape2D:
			return (child as CollisionShape2D).shape
	return null

## Lets real process frames pass until the ground's clock has run `seconds` more, under a high
## `Engine.time_scale` so few frames do it. The residency's own per-frame maintenance is paused for
## the stretch, so the view the caller chose is the view it finds again; a clock that stops short fails.
func _run_the_city_clock(t: TestRunner, scene: Scene, seconds: float) -> void:
	var ground := scene.ground
	var until := ground.elapsed() + seconds
	var clock := Engine.time_scale
	scene.scenery.set_process(false)
	Engine.time_scale = 1000.0
	var frames := 0
	while ground.elapsed() < until and frames < 600:
		await t.get_tree().process_frame
		frames += 1
	Engine.time_scale = clock
	scene.scenery.set_process(true)
	t.check(ground.elapsed() >= until,
			"the ground's clock ran its %.2f s within 600 frames (it reached %.2f of %.2f)"
			% [seconds, ground.elapsed(), until])

## Lets two frames pass, which is how long a changed front takes to redraw, with the residency's own
## per-frame work paused as `_run_the_city_clock()` pauses it: its `_process()` would otherwise move the
## camera-less view back to her doorstep.
func _redraw(t: TestRunner, scene: Scene) -> void:
	scene.scenery.set_process(false)
	await _frames(t, 2)
	scene.scenery.set_process(true)

## What a lived-in commercial front is told survives its eviction, whether it was told while the front
## stood loaded or while it was unloaded (the game's usual path: the dawn tells every building its day,
## most of them out of view). The building is one whose front differs between day 1 and the last day
## and has lit windows with the power on, so the picture says the day and the power.
func _check_what_the_front_is_told_survives_eviction(t: TestRunner, scene: Scene, far: Rect2) -> void:
	var last := Tuning.RUN_LENGTH_DAYS
	for candidate in scene.buildings:
		if candidate.district() != GameEnums.BlockPurpose.COMMERCIAL:
			continue
		var view := _view(candidate.residence().bounds().get_center())
		scene.scenery.update(view, true)
		candidate.show_condition(Building.Condition.LIVED_IN)
		candidate.switch_power(true)
		candidate.show_day(1)
		await _redraw(t, scene)
		var on_day_one := _fronts_of(candidate).pictures()
		candidate.show_day(last)
		await _redraw(t, scene)
		var on_the_last_day := _fronts_of(candidate).pictures()
		if on_day_one == on_the_last_day or not on_the_last_day.any(_is_lit):
			continue
		candidate.switch_power(false)
		await _redraw(t, scene)
		var in_the_dark := _fronts_of(candidate).pictures()
		# Told while loaded: the front shows the last day's shutters after an eviction and a rebuild.
		candidate.switch_power(true)
		await _redraw(t, scene)
		scene.scenery.update(far, true)
		scene.scenery.update(view, true)
		await _redraw(t, scene)
		t.check(_fronts_of(candidate).pictures() == on_the_last_day,
				"the day survives eviction: a commercial front's shutters stay those of day %d" % last)
		# Told while unloaded: the day, the power and a sheet are handed to a front that is not resident.
		candidate.switch_power(true)
		candidate.show_day(1)
		await _redraw(t, scene)
		scene.scenery.update(far, true)
		t.check(not candidate.residence().is_resident(), "the commercial front is unloaded when it is told")
		candidate.show_day(last)
		candidate.switch_power(false)
		candidate.hand_over_posters({_a_place_on(candidate): {"kind": 1, "tear": 0, "under": -1, "under_tear": 0, "side": 1}}, false)
		scene.scenery.update(view, true)
		await _redraw(t, scene)
		var told := _fronts_of(candidate).pictures()
		t.check(told.any(_is_a_sheet), "the sheet handed to it hangs on the rebuilt front")
		told = told.filter(func(picture: StringName) -> bool: return not _is_a_sheet(picture))
		t.check(told == in_the_dark,
				"the day and the power told while unloaded show in the rebuilt front: last day, every window dark")
		# The tint and the roof's extension handed while the front is unloaded show in the rebuilt front too.
		var roof_cells_before := _painted_of(candidate, Building.ROOF).size()
		var extension: Array[int] = []
		extension.resize(candidate.columns())
		extension.fill(2)
		scene.scenery.update(far, true)
		candidate.share_tint(7)
		candidate.extend_roof_over(extension)
		scene.scenery.update(view, true)
		await _redraw(t, scene)
		var walls := _painted_of(candidate, CityKit.bricks().picture())
		t.check(not walls.is_empty() and walls[0].colour == Palette.building_wall(7),
				"the tint told while unloaded shows in the rebuilt front's walls")
		t.check(_painted_of(candidate, Building.ROOF).size() == roof_cells_before + 2 * candidate.columns(),
				"and the roof extension told while unloaded is drawn: two more rows over every column")
		return
	t.check(false, "a commercial front whose shutters follow the day, lit with the power on, was found to compare")

## Lets `count` process frames pass. The caller sits at the start of a frame, before that frame's
## `_process`, whenever it has just awaited one, so each await here is exactly one `_process` of
## every node.
func _frames(t: TestRunner, count := 1) -> void:
	for i in count:
		await t.get_tree().process_frame

## Switches an emptied ground to `mode` and prepares the home view again in it.
func _use_mode(scene: Scene, mode: SceneryGround.Mode) -> void:
	scene.ground.clear()
	scene.ground.use_mode(mode)
	scene.scenery.update(scene.home_view(), true)

## Releases up to `count` regions between the guard and the load boundary of `view`, so the next
## ordinary update has to prepare them: the residency's own view must already be `view`.
func _ring_keys(scene: Scene, view: Rect2, count: int) -> Array[Vector2i]:
	var keys: Array[Vector2i] = []
	for candidate in scene.ground.keys_in(view.grow(SceneryResidency.LOAD_MARGIN)):
		if view.grow(SceneryResidency.GUARD_MARGIN).intersects(SceneryGround.bounds(candidate, scene.map.grid())):
			continue
		if scene.ground.chunks().has(candidate):
			scene.ground.release(candidate)
		keys.append(candidate)
		if keys.size() == count:
			break
	return keys

## What ALL and ONE build: the region as one region, so one water surface.
func _all_prepared(ground: SceneryGround, keys: Array[Vector2i]) -> bool:
	return keys.all(func(key: Vector2i) -> bool: return ground.chunks().has(key))

func _check_whole_layout(t: TestRunner, scene: Scene, key: Vector2i) -> void:
	var layer: SceneryRegion = scene.ground.chunks()[key]
	var surfaces := 0
	for child in layer.get_children():
		surfaces += int(child is SceneryWater)
	t.check(surfaces <= 1, "a whole-region mode builds at most one water surface")

func _test_all_mode(t: TestRunner, seed_value: int) -> void:
	var scene := _scene_for(t, seed_value)
	_use_mode(scene, SceneryGround.Mode.ALL)
	var ground := scene.ground
	var view := scene.home_view()
	var keys := _ring_keys(scene, view, 3)
	t.check(keys.size() == 3, "the mode-1 check has three actual load-ring regions to prepare")
	# The soft budget is wall-clock time, and three whole regions take about that long on their
	# own, so under it the third region spills into the next frame whenever the machine is a
	# little slow (a cold start, another process on the cores). What this check is about is the
	# mode — a region is prepared whole, never stepped — so the update runs with room for all
	# three; the budget's own spill-over is `_test_all_mode_budget`'s, which a one-microsecond
	# budget makes countable without timing anything.
	scene.scenery.budget_usec = 1_000_000_000
	var prepared := ground.chunks().keys()
	scene.scenery.update(view)
	scene.scenery.budget_usec = SceneryResidency.BUDGET_USEC
	var all_whole := true
	for key in keys:
		all_whole = all_whole and ground.chunks().has(key)
	t.check(all_whole and _added(ground, prepared) == keys.size(),
			"mode 1 prepares every needed region whole in the update that needs it")
	# Nothing waiting: a real frame passes and the residency's own maintenance, which runs an
	# update whenever work waits, prepares nothing more.
	var after := ground.chunks().keys()
	await _frames(t)
	t.check(ground.pending().is_empty() and _added(ground, after) == 0,
			"mode 1 leaves nothing partly built and nothing waiting")
	for key in keys:
		_check_chunk(t, scene, key)
		_check_whole_layout(t, scene, key)
	_free(scene)

## Mode 1 keeps the soft budget, and what does not fit is budgeted again in each following
## frame rather than prepared all at once in the next. *(2026-10-03: "if we keep the 2ms budget then
## it also should apply to the next frame and so on".)* A budget one microsecond long makes every
## update one job, so the spill-over is countable without timing anything.
func _test_all_mode_budget(t: TestRunner, seed_value: int) -> void:
	var scene := _scene_for(t, seed_value)
	_use_mode(scene, SceneryGround.Mode.ALL)
	var ground := scene.ground
	var scenery := scene.scenery
	var view := scene.home_view()
	var keys := _ring_keys(scene, view, 5)
	t.check(keys.size() == 5, "the budget check has five actual load-ring regions to prepare")
	scenery.budget_usec = 1
	var counts: Array[int] = []
	await _frames(t)
	# The first update is the one that finds the ring; the residency's own per-frame maintenance
	# then keeps going while work waits, one real frame at a time.
	var prepared := ground.chunks().keys()
	scenery.update(view)
	counts.append(_added(ground, prepared))
	for frame in keys.size() + 1:
		prepared = ground.chunks().keys()
		await _frames(t)
		if _added(ground, prepared) == 0:
			break
		counts.append(_added(ground, prepared))
	scenery.budget_usec = SceneryResidency.BUDGET_USEC
	var all_whole := true
	for key in keys:
		all_whole = all_whole and ground.chunks().has(key)
	prepared = ground.chunks().keys()
	await _frames(t)
	t.check(all_whole and _added(ground, prepared) == 0, "every spilled region is prepared in the end")
	t.check(counts.size() == keys.size() and counts.all(func(n: int) -> bool: return n == 1),
			"each frame's update prepares only what its own budget allows, frame after frame "
			+ "(regions per update: %s)" % [counts])
	_free(scene)

func _test_one_mode(t: TestRunner, seed_value: int) -> void:
	var scene := _scene_for(t, seed_value)
	_use_mode(scene, SceneryGround.Mode.ONE)
	var ground := scene.ground
	var scenery := scene.scenery
	var view := scene.home_view()
	var keys := _ring_keys(scene, view, 3)
	t.check(keys.size() == 3, "the mode-2 check has three actual load-ring regions to prepare")
	# A real frame since the ground was emptied, so the process frame is a new one.
	await _frames(t)
	var prepared := ground.chunks().keys()
	scenery.update(view)
	t.check(_added(ground, prepared) == 1 and ground.pending().is_empty()
			and not _all_prepared(ground, keys),
			"mode 2 prepares one whole region in a frame and the others wait, none half built")
	scenery.update(view)
	t.check(_added(ground, prepared) == 1,
			"repeating an update in the same process frame prepares no second region")
	for frame in keys.size() - 1:
		# The update above ran before this frame's own `_process`, in the same process frame, so
		# the fence holds that one back: the first region to follow comes a frame later.
		await _frames(t, 2 if frame == 0 else 1)
		t.check(_added(ground, prepared) == frame + 2,
				"each following frame prepares exactly one more waiting region")
	var all_whole := true
	for key in keys:
		all_whole = all_whole and ground.chunks().has(key)
		_check_chunk(t, scene, key)
		_check_whole_layout(t, scene, key)
	prepared = ground.chunks().keys()
	await _frames(t)
	t.check(all_whole and _added(ground, prepared) == 0, "every waiting region is prepared in turn")
	# A guard preparation spends the frame: the ring region waits rather than making it two.
	var waiting := _ring_keys(scene, view, 1)
	var close := SceneryGround.key_for(scene.map.world_to_tile(view.get_center()))
	ground.release(close)
	await _frames(t)
	prepared = ground.chunks().keys()
	scenery.update(view)
	t.check(ground.chunks().has(close), "a region about to come into view is prepared at once by the guard")
	t.check(_added(ground, prepared) == 1 and not ground.chunks().has(waiting[0]),
			"a frame that needed the guard prepares no second, ordinary region")
	await _frames(t, 2)
	t.check(ground.chunks().has(waiting[0]), "the waiting region follows in the next frame")
	# A relocation prepares its whole destination before it is seen, in every mode.
	var away := Rect2(view.position + Vector2(SceneryResidency.LOAD_MARGIN * 3, 0), view.size)
	scenery.update(away)
	var covered := true
	for key in ground.keys_in(away.grow(SceneryResidency.LOAD_MARGIN)):
		covered = covered and ground.chunks().has(key)
	t.check(covered, "a relocation in mode 2 prepares the whole destination before returning")
	_free(scene)

## Under the frame record the scenery queue's update is charged to `scenery`, counts the jobs it
## ran by kind and the guard's preparations apart, and keeps what it spent past its budget.
func _test_frame_record(t: TestRunner, seed_value: int) -> void:
	var scene := _scene_for(t, seed_value)
	_use_mode(scene, SceneryGround.Mode.ALL)
	var scenery := scene.scenery
	var view := scene.home_view()
	var keys := _ring_keys(scene, view, 2)
	var close := SceneryGround.key_for(scene.map.world_to_tile(view.get_center()))
	scene.ground.release(close)
	var record := FrameRecord.new()
	var ledger := FrameLedger.new(4)
	record.start(ledger)
	scenery.use_frame_timing(record)
	ledger.process_start(Time.get_ticks_usec())
	scenery.budget_usec = 1
	scenery.update(view)
	scenery.budget_usec = SceneryResidency.BUDGET_USEC
	# The frame is kept, then the next one begins: the ledger hands a kept frame out as a row.
	ledger.keep_this_frame()
	ledger.process_end(Time.get_ticks_usec())
	record.stop()
	scenery.use_frame_timing(FrameTiming.new())
	ledger.process_start(Time.get_ticks_usec())
	var rows := ledger.rows()
	t.check(keys.size() == 2, "the record check has two actual load-ring regions to prepare")
	t.check(rows.size() == 1, "the kept frame is one row of the ledger")
	var row: PackedInt64Array = rows[0] if rows.size() == 1 else PackedInt64Array()
	row.resize(FrameLedger.WIDTH)
	var counter := func(which: int) -> int: return row[FrameLedger.FIRST_COUNTER + which]
	t.check(counter.call(FrameLedger.GUARD_PREPARATIONS) >= 1,
			"the guard's synchronous preparation is counted apart")
	t.check(counter.call(FrameLedger.JOBS_GROUND) == 1,
			"a one-microsecond budget lets the queue run its one job, counted as ground")
	t.check(counter.call(FrameLedger.SCENERY_UPDATES) == 1
			and counter.call(FrameLedger.SCENERY_OVER_BUDGET) > 0,
			"the update says how far past its budget it ran")
	var scenery_usec := row[FrameLedger.FIRST_BUCKET + FrameRecord.SCENERY]
	t.check(scenery_usec > 0 and scenery_usec >= counter.call(FrameLedger.SCENERY_OVER_BUDGET),
			"the update's time is charged to scenery, and covers its spill-over")
	scenery.update(view)
	_free(scene)

func _test_pending(t: TestRunner, seed_value: int) -> void:
	var scene := _scene_for(t, seed_value)
	_use_mode(scene, SceneryGround.Mode.STEPPED)
	var ground := scene.ground
	var key := SceneryGround.key_for(scene.map.size_in_tiles() - Vector2i(8, 8))
	if ground.chunks().has(key):
		ground.release(key)
	var used := GroundCells.used_cells(ground).size()
	t.check(not ground.prepare_step(key), "one step leaves a ground region unfinished")
	var layer: SceneryRegion = _unfinished_layer(ground, key)
	var identity := layer.get_instance_id()
	t.check(not ground.chunks().has(key) and GroundCells.used_cells(ground).size() == used,
			"unfinished ground is excluded from every resident-cell query")
	t.check(layer.is_visible_in_tree(), "off-screen preparation keeps renderer commands alive")
	ground.prepare_step(key)
	t.check(_unfinished_layer(ground, key).get_instance_id() == identity,
			"resuming preparation keeps one owner for the unfinished region")
	# The residency cancels a job whose region leaves the retention ring; cancelling frees the
	# unfinished layer rather than publishing its cells.
	ground.cancel(key)
	t.check(not ground.pending().has(key) and not is_instance_valid(layer),
			"cancelling an unfinished region frees its state rather than publishing stale cells")
	ground.prepare_step(key)
	var owner := _unfinished_layer(ground, key)
	ground.prepare(key)
	t.check(ground.chunks().has(key) and not ground.pending().has(key)
			and ground.chunks()[key] == owner,
			"synchronous guard completion promotes the existing pending owner")
	_check_chunk(t, scene, key)
	ground.release(key)
	ground.prepare_step(key)
	layer = _unfinished_layer(ground, key)
	ground.repaint()
	t.check(ground.pending().is_empty() and not is_instance_valid(layer),
			"route-tint repaint discards pending jobs with old ground inputs")
	ground.prepare_step(key)
	layer = _unfinished_layer(ground, key)
	scene.scenery.update(scene.home_view(), true)
	t.check(not ground.pending().has(key) and not is_instance_valid(layer),
			"out-of-range movement cancels and frees unfinished regions")
	# Choose an actual load-ring region and remove it so ordinary maintenance must step it.
	var view := scene.home_view()
	for candidate in ground.keys_in(view.grow(SceneryResidency.LOAD_MARGIN)):
		if view.grow(SceneryResidency.GUARD_MARGIN).intersects(SceneryGround.bounds(candidate, scene.map.grid())):
			continue
		if ground.chunks().has(candidate):
			ground.release(candidate)
		key = candidate
		break
	scene.scenery.update(view)
	t.check(ground.pending().has(key), "ordinary approach starts a stepped job")
	if ground.pending().has(key):
		var progress: int = _step_of(ground, key)
		var pending_id: int = _unfinished_layer(ground, key).get_instance_id()
		scene.scenery.update(view)
		t.check(_step_of(ground, key) == progress,
				"repeated updates in one process frame cannot drain the ground job")
		var away := view
		# Put this candidate between the load and retention boundaries, while preserving size.
		away.position.x = SceneryGround.bounds(key, scene.map.grid()).end.x + SceneryResidency.LOAD_MARGIN + 1
		scene.scenery.use_view(away)
		scene.scenery.update(away)
		t.check(ground.pending().has(key) and _step_of(ground, key) == progress \
				and _unfinished_layer(ground, key).get_instance_id() == pending_id,
				"unfinished regions pause with the same allocation inside the retention ring")
		scene.scenery.use_view(view)
		ground.cancel(key)
		scene.scenery.update(view)
		t.check(not ground.pending().has(key) and not ground.chunks().has(key),
				"canceling a job cannot bypass its region's process-frame step fence")
	# The destination is pending when the camera arrives, which is the state a half-built region
	# must not be drawn in: the relocation finishes that same layer rather than skipping it.
	var destination := Rect2(SceneryGround.bounds(key, scene.map.grid()).get_center() - view.size / 2, view.size)
	ground.prepare_step(key)
	layer = _unfinished_layer(ground, key)
	scene.scenery.update(destination, true)
	t.check(not ground.pending().has(key) and ground.chunks().has(key)
			and ground.chunks()[key] == layer,
			"camera relocation completes pending destination ground before returning")
	_check_chunk(t, scene, key)
	# The same without a relocation: the view is already there, so the update is an ordinary one,
	# and the region inside its guard margin is completed all the same.
	ground.release(key)
	ground.prepare_step(key)
	layer = _unfinished_layer(ground, key)
	scene.scenery.use_view(destination)
	scene.scenery.update(destination)
	t.check(not ground.pending().has(key) and ground.chunks().has(key)
			and ground.chunks()[key] == layer,
			"the safety guard completes a pending region inside its margin without a relocation")
	_check_chunk(t, scene, key)
	ground.release(key)
	ground.prepare_step(key)
	layer = _unfinished_layer(ground, key)
	ground.configure(scene.map, scene.source_at, ground.tile_set())
	t.check(ground.pending().is_empty() and not is_instance_valid(layer),
			"day/reset configuration discards every unfinished allocation")
	scene.scenery.update(scene.home_view(), true)
	_free(scene)

## The layer the ground holds for the resident region `key`.
func _resident_layer(ground: SceneryGround, key: Vector2i) -> SceneryRegion:
	return ground.chunks()[key]

## The layer the ground holds for the unfinished region `key`.
func _unfinished_layer(ground: SceneryGround, key: Vector2i) -> SceneryRegion:
	var job: Dictionary = ground.pending()[key]
	return job.region

## How many steps the ground has taken of the unfinished region `key`.
func _step_of(ground: SceneryGround, key: Vector2i) -> int:
	var job: Dictionary = ground.pending()[key]
	return job.step

## The instance id of each resident ground region's layer, by region key: what the ground has
## actually allocated, so a region freed and laid again shows a different id.
func _chunk_ids(ground: SceneryGround) -> Dictionary:
	var ids := {}
	for key: Vector2i in ground.chunks():
		ids[key] = _resident_layer(ground, key).get_instance_id()
	return ids

## How many regions the ground gained since `before` (its resident keys then), or -1000 when it also
## lost one, so an eviction in the same update cannot hide a missing or extra preparation.
func _added(ground: SceneryGround, before: Array) -> int:
	if not before.all(func(key: Vector2i) -> bool: return ground.chunks().has(key)):
		return -1000
	return ground.chunks().size() - before.size()

func _check_chunk(t: TestRunner, scene: Scene, key: Vector2i) -> void:
	for y in range(key.y * SceneryGround.CHUNK_TILES, (key.y + 1) * SceneryGround.CHUNK_TILES):
		for x in range(key.x * SceneryGround.CHUNK_TILES, (key.x + 1) * SceneryGround.CHUNK_TILES):
			var tile := Vector2i(x, y)
			var source := scene.source_at(tile)
			if source == GroundTiles.WATER:
				t.check(GroundWater.at(scene.ground, tile), "completed region preserves separate water cells")
			else:
				t.check(GroundCells.source_id(scene.ground, tile) == source,
						"completed region matches the current independent source lookup")
				if source >= 0:
					t.check(GroundCells.atlas_coords(scene.ground, tile) == GroundLayers.atlas_coords_for(
							source, scene.map.city_seed(), tile, scene.ground.tile_set()),
							"completed region preserves seeded atlas selection")

func _check_coverage(t: TestRunner, scene: Scene, view: Rect2) -> void:
	var lo := scene.map.grid().tile_at(view.position)
	var hi := scene.map.grid().tile_at(view.end) + Vector2i.ONE
	var wrong := 0
	var checked := 0
	for y in range(lo.y, hi.y):
		for x in range(lo.x, hi.x):
			var tile := Vector2i(x, y)
			var source := scene.source_at(tile)
			if source == GroundTiles.WATER:
				wrong += int(not GroundWater.at(scene.ground, tile))
			elif source >= 0:
				wrong += int(GroundCells.source_id(scene.ground, tile) != source)
				checked += 1
	t.check(checked > 0 and wrong == 0, "visible ground has its current source without gaps")
	for building in scene.buildings:
		if building.residence().bounds().intersects(view):
			t.check(building.residence().is_resident(), "every intersecting building is prepared")

## **A crane is resident while only the end of its arm is in the view.** The arm stands far over where the crane is sorted
## (`StreetFillingSprite`), and the tank that hangs from it is all there (`CraneLoadSprite`), so a residency that judged either by
## its feet would leave them undrawn. A view far from them leaves them unprepared, so the check is not true of everything.
func _test_a_crane_is_resident_while_only_its_arm_is_in_view(t: TestRunner,
		seed_value: int) -> void:
	var scene := _scene_for(t, seed_value)
	var middle := scene.map.doorstep_world_position() + Vector2(0.0, 2400.0)
	var crane := StreetFilling.crane()
	var truck := crane.pieces()[-1]
	var sprites: Array[ScenerySprite] = [
		StreetFillingSprite.new(crane, truck, false, scene.atlas, SceneryDrawer.new()),
		CraneLoadSprite.new(CraneLoad.tank(), truck.foot(), Color.WHITE, 0.0, scene.atlas, SceneryDrawer.new(), DrawnView.new()),
	]
	for sprite in sprites:
		sprite.position = middle + Vector2(0.0, truck.foot())
		scene.entities.add_child(sprite)
		scene.scenery.register(sprite.residence())
	scene.scenery.update(scene.home_view(), true)
	for sprite in sprites:
		t.check(not sprite.residence().is_resident(), "a crane far from the view is not resident")
	var top := middle.y - CraneLoad.tank().middle().y
	var size := Tuning.VIEW_HALF_EXTENT * 2.0
	var view := Rect2(Vector2(middle.x - size.x * 0.5, top + 24.0 - size.y), size)
	t.check(view.end.y < middle.y - 200.0, "the view holds the end of the arm and nothing of the street")
	scene.scenery.update(view, true)
	for sprite in sprites:
		t.check(sprite.residence().is_resident(), "the crane is resident with only the end of its arm in the view")
	_free(scene)
