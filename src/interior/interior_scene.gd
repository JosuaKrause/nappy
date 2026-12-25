class_name InteriorScene
extends WorldContext
## The escape scene's building, as one persistent map — `art/interior`'s floor plan and stair
## kit made walkable. Built once by `main` as the escape's building section first begins, for the
## escape a won day 14 hands the run over to and for `--start-escape` alike; absent from the
## fourteen days. It has no crowd of its own, and its excitement is its events' — `WorldContext`'s own
## defaults (1.0 recovery, no excitement sources) are exactly "meters idle" without them.
##
## **The scene draws the building's map and reads it** (`map()`, an `InteriorMapPlan`, the building's
## `WorldMap`): where she may stand, where its flights run, what a door leads to and where its events
## are sited are the map's, and this paints them, puts up the walls she collides with, lights the part
## she is in and fades her through a door.
##
## Ground is a `TileMapLayer` built from `InteriorTileSet`, on the ground layer, with the stairwell
## walls behind it (`DrawLayer.Layer.BACKDROP`); walls, the lift door, the entrance, the barricade
## and the brick stand in elevation on the buildings layer, not y-sorted, since nothing on
## a floor can ever legitimately stand *behind* a wall, so nothing needs to sort against one. **Every door is drawn under her**, on the doors layer between the
## walls and her *(minty-lemur #789: "the escape doors should be in a way that the graphics is
## always under her")*: the stairwell doors, the open and the apartments' thresholds and the
## emergency exit. Sorted by its foot against hers a threshold, standing at its tile's south edge,
## would be drawn over her whenever she stood on it. **The ground decals (puddle, debris, rat) lie flat
## on the floor, so they go in the ground layer after the floor tiles, as the vent's grate does**, and
## are never sorted against her. **The chandeliers hang from the ceiling, so they are drawn over her
## wherever she stands** (`DrawLayer.Layer.OVERHEAD`) *(inbox #1980 in woolly-gecko: "the hanging
## chandelier should always be in front of her since it is hanging from the ceiling")*: sorted at
## their feet in the entity layer they were over her only while she stood north of them. **A wall
## lamp is part of the wall** and stays in its layer under her. The stair-side roles
## are ground cells: the TileMap paints exactly the grammar the collision pass reads instead of
## placing a second visual assembly over another walkable map.
##
## **One map, six parts, no loading.** `InteriorMap.build()` lays all six parts at once, `64`
## tiles apart from each other — comfortably more than the 20×11.25 tiles a 640×360 view at zoom 2
## can ever show, so no part is in view from another. A door does not rebuild anything: it fades to
## black, says she arrived at the counterpart door's own tile (`arrived_through_a_door`, which whoever
## builds the building connects to what puts her there), and fades back in — see
## `_start_door_transition()`. There is no "current part" in this class.
##
## **She sets off once the picture is there**: the signal says how long the black takes to lift, and she is
## held where she was put down for as long, whatever is pressed. So what waits behind a door is met by somebody who
## sees it, and nobody gains or loses a step in the dark on the stairs the masked man comes down.
##
## **A door tile is both where she leaves from and where she arrives**, but for the one door whose plan puts her
## down below it (`InteriorMapPlan.comes_out_at()`). Nothing here has to keep the two apart, because arrival arms a `ReleaseLatch`
## (`src/world/release_latch.gd`) where she is put down — the same "just spawned" flag the
## checkpoint hut and the crowd's own door hold use — and no door fires while it holds. Standing on
## the tile she arrived on, or stepping off it and straight back within the latch's radius, costs
## her nothing; leaving that radius clears it and every door, including the one she came through,
## can take her again. A door that puts her down below its tile reaches as much further, so the tile is
## inside its area and she has to leave it first there too. **With somebody after her the door takes her back at once**
## (`let_her_turn_back_while()`): a player who comes out, sees him and turns round is not caught at a door
## that ignores her.

## **The meter does not fall in the escape's basement** *(inbox #765 in minty-lemur: "let's not replenish the meter
## in the basement it's a tense situation")*: walking there earns no decay, awake or asleep, so a
## blow's 40 to 50 points stay on the meter and the blows add up. It is the ground's
## multiplier like the others, `InteriorScene.decay_multiplier()`.
const EXCITEMENT_DECAY_BASEMENT_MULTIPLIER := 0.0
## **The lobby calms the baby faster than any other ground**, so that the run from the masked man and a
## bang on the way are off the meter before the basement, where nothing comes off. It is the last ground
## before the basement that gives anything back, and a walk across it takes off what 9.5s of walking a
## hallway would: enough for the 26 points the run costs somebody who stood on his stairs before she ran, and the
## first explosion outside after it. **A longer or shorter way through the lobby moves this by as much.**
const EXCITEMENT_DECAY_LOBBY_MULTIPLIER := 3.8
const FINALE_DISTANT_FLASH_MAX_SECONDS := 5.0
## The wait between two **distant** flashes in the hallway windows, as a bounded distribution
## rather than a period. *(2026-09-19: "the flashing lights in the window are too rare"; and, on
## how often: "do a biased random distribution between 100ms and 5s between flashes where the mean
## is 1.3s and the rest of the curve is smooth.")*
##
## **Light without noise, and that is the whole of why these exist.** A flash was only ever the
## near bang's own cue, one every `EventCatalogue.FINALE_EXPLOSION_INTERVAL` (22s), which is eight over the
## whole clock — and an explosion is loud: shortening that interval would have made the windows
## flash more often and made the building cost more in the same stroke, which the player did not
## ask for. A distant flash is a picture and nothing else: no instance, no field, nothing on the
## meter. So the night outside reads as a city being shelled, while what she is *charged* for is
## still only the bangs close enough to shake the building.
##
## **A scaled Kumaraswamy draw**, because it is the short-biased smooth curve on a closed interval
## whose inverse CDF is one line — no rejection loop, no table, and a draw that cannot fall outside
## the bounds. With `u` uniform in `[0, 1)` from the section's own seeded stream:
##
##     t = MIN + (MAX − MIN) · sqrt(1 − (1 − u)^(1 / B))
##
## The `sqrt` is the first shape parameter fixed at 2, which is what makes the density zero at both
## ends rather than piling up against them; **`FINALE_DISTANT_FLASH_SHAPE_B` is the only thing that
## sets the mean**, solved numerically so that the mean lands on
## `Tuning.FINALE_DISTANT_FLASH_MEAN_SECONDS` — so moving the mean means solving `B` again, not editing it
## by feel. At `B = 12.343` the curve measures out at a mean of 1.298s, a median of 1.24s, a mode
## near 1.1s and a 95th percentile of 2.37s: mostly quick double-taps with the occasional long
## dark gap, and no step anywhere in it.
##
## **The interval runs start to start**, so a 0.1s draw against a
## `FINALE_WINDOW_FLASH_SECONDS` (0.12s) flash means two of them overlap. That is wanted — it reads
## as a double flash — and the lit state is a single countdown that the second flash simply
## restarts, so an overlap never blinks dark for a frame and never leaves a window lit.
##
## **How often is the only thing that separates a far flash from a near one.** Both light every
## window in the building together (`InteriorScene._flash_windows()`); what a bang adds is the
## charge on the meter.
const FINALE_DISTANT_FLASH_MIN_SECONDS := 0.1
const FINALE_DISTANT_FLASH_SHAPE_B := 12.343
## How long **every** hallway window holds its lit picture when something goes off outside — *"one
## or two frames"* at 60fps, taken as a span in seconds so it does not depend on the frame rate.
## The same length for the near bang and the far ones, and they light and go dark together:
## *(2026-09-19: "all windows always need to flash together. a single window cannot flash by
## itself.")*
const FINALE_WINDOW_FLASH_SECONDS := 0.12

signal exit_requested

## She has come through a door, under the black: she stands at `at`, facing `look`, and the picture is
## fully there `seconds_of_black` later. Whoever builds the building connects it to what puts her there and
## holds her still until then (`main` connects her own `come_out_of_a_door()`), since the building is the
## world's and does not name her class.
signal arrived_through_a_door(at: Vector2, look: Vector2, seconds_of_black: float)

## Every picture below is a region name on the `interior` atlas group; `_enter_tree()`/
## `_exit_tree()` acquire and release it, and every draw site fetches its texture through
## `atlas.region()` — a live `AtlasTexture` over the group's shared page, whose own
## `.atlas`/`.region` a test can read directly, unlike a `resource_path` a region-backed texture
## does not carry.
const HALLWAY_WALL := &"interior/hallway_wall"
const HALLWAY_WINDOW := &"interior/hallway_wall_window"
## The same window with the street outside it lit. Swapped in for a fraction of a second whenever
## an explosion goes off — see `_flash_windows()`.
const HALLWAY_WINDOW_FLASH := &"interior/hallway_wall_window_flash"
const WALL_LAMP_TEXTURE := &"interior/wall_lamp"
const LIFT_DOOR_TEXTURE := &"interior/lift_door_dead"
const ENTRANCE_DOOR_TEXTURE := &"interior/entrance_door"
const ENTRANCE_BARRICADE_TEXTURE := &"interior/entrance_barricade"
const HALLWAY_RUBBLE_TEXTURE := &"interior/hallway_rubble"
const BRICK_WALL := &"interior/basement_wall_brick"
const DOOR_TEXTURE := &"interior/stairwell_door"
const APARTMENT_THRESHOLD_TEXTURE := &"interior/apartment_threshold"
const OPEN_THRESHOLD_TEXTURE := &"interior/open_threshold"
const EMERGENCY_EXIT_TEXTURE := &"interior/emergency_exit_door"
const PUDDLE_TEXTURE := &"interior/puddle"
const DEBRIS_TEXTURE := &"interior/basement_debris"
const RAT_TEXTURE := &"interior/rat"
const CHANDELIER_TEXTURE := &"interior/chandelier"
const STAIRWELL_SEGMENT_BACKDROP := &"interior/stairwell_segment_backdrop"
const STAIRWELL_SHAFT_CAP_TOP := &"interior/stairwell_shaft_cap_top"

const TILE := float(Tuning.TILE_SIZE)
## How long the fade to black takes, each way — brisk, since it stands in for a flight of stairs
## rather than for a whole day changing.
const FADE_SECONDS := 0.35

## The building's map (`InteriorMapPlan`), the one everything standing in the building is handed:
## built by `build()` and drawn by this scene, and asked through `map()`.
var _map: InteriorMapPlan
## How everything that moves over `_map` moves (`Navigator`): built with the map by `build()` and
## held here for as long as the building stands, so the events and whatever else moves over the map
## share the one (`navigator()`), which `main` hands on.
var _navigator: Navigator
## The baked atlas pages the building draws from (`AtlasLibrary`), handed by `main` before the
## scene is added (`use_atlas()`); a scene nobody handed one (a suite's) makes its own when it first
## enters the tree.
var _atlas: AtlasLibrary = null
var _tile_set: TileSet
var _ground: TileMapLayer
var _backdrops: Node2D
var _walls: Node2D
## Every door picture but the lift's and the entrance's, which are wall sprites: under her always —
## see this class's own doc.
var _doors: Node2D
var _entities: Node2D
## Plain `StaticBody2D` blockers, one per non-walkable cell in a margin around the building's own
## footprint — the physical half of `InteriorMapPlan.is_walkable()`. A `TileMapLayer` only gives
## collision to a cell that holds a tile, and the gaps between parts and everything off the whole
## footprint hold none at all, so without this she could walk clean through a wall she can see, or
## off the map's own edge, or straight across a gap from one part into another.
var _collision: Node2D
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
## True from the first fade-to-black frame of a transition until she is put down, so
## `process_player()` cannot fire a second one out from under the first while the teleport is still in
## flight. From there on the latch below is what keeps the door shut.
var _transitioning := false
## The fade running now or last, stopped where the next one starts from (`_fade_to_black()`).
var _fade: Tween = null
## Armed on every arrival through a door, centred on where it put her down — see this class's own
## doc for why that is what lets the arrival tile and the trigger tile be the same tile. Updated
## every `process_player()` call; no door fires while it holds.
var _door_release_latch := ReleaseLatch.new()
## How far the latch reaches from a door's tile when she is put down on it — one tile and a half, comfortably past
## the trigger tile itself (`transition_at()` matches only the door's own tile) plus her body
## (`Tuning.PLAYER_BODY_RADIUS`, 14px), so a step that only grazes the tile's edge still counts as
## staying rather than as leaving and re-entering. It is centred where she is put down, with as much added as
## that lies below the tile (`InteriorMapPlan.Door.lower_by`).
const _DOOR_RELEASE_RADIUS := TILE * 1.5
## Whether somebody is after her (`let_her_turn_back_while()`); invalid for nobody ever.
var _is_chased := Callable()
## Where she stood the last time the building looked (`process_player()`), or was put down.
var _was_at := Vector2.INF
## How far off its tile's middle, toward its opening, she stands to be going back in at a door she has not
## left yet, in px: pressed against the wall behind it she is 2px off.
const _GOING_BACK_IN := 1.0

## The building's map (`InteriorMapPlan`), built by `build()`; null before the scene is first
## built.
func map() -> InteriorMapPlan:
	return _map

## How everything that moves over the building's map moves: the navigator `build()` made, which
## `main` hands to the builder and the builder to the events; null before the scene is first built.
func navigator() -> Navigator:
	return _navigator

## Hands the scene the baked atlas pages it draws from: `main` hands the sitting's library, before
## the scene is added.
func use_atlas(library: AtlasLibrary) -> void:
	_atlas = library

## Acquires the `interior` atlas group before `_ready()` builds anything that draws from it, and
## releases it on the matching exit — see `Building._enter_tree()`'s own doc for why this is
## paired with `_exit_tree()` rather than folded into `_ready()`.
func _enter_tree() -> void:
	if _atlas == null:
		_atlas = AtlasLibrary.new()
	_atlas.acquire(&"interior")

func _exit_tree() -> void:
	_atlas.release(&"interior")

func _ready() -> void:
	build()

## Builds the whole building and paints the scene for it. Idempotent: a second call does nothing,
## since the map never changes after the first — there is nothing left to rebuild once every part
## is laid out and painted, only her position to move.
func build() -> void:
	if _map:
		return
	_ground = TileMapLayer.new()
	_ground.name = "Ground"
	add_child(_ground)
	_backdrops = _layer_node(DrawLayer.Layer.BACKDROP, "StairwellBackdrops")
	_walls = _layer_node(DrawLayer.Layer.BUILDINGS, "Walls")
	_doors = _layer_node(DrawLayer.Layer.DOORS, "Doors")
	_entities = _layer_node(DrawLayer.Layer.ENTITIES, "Entities", true)
	_collision = Node2D.new()
	_collision.name = "Collision"
	add_child(_collision)
	_fade_layer = CanvasLayer.new()
	_fade_layer.name = "FadeLayer"
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.name = "Fade"
	_fade_rect.color = Color.BLACK
	_fade_rect.modulate.a = 0.0
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade_rect)

	_map = InteriorMap.build()
	_navigator = Navigator.new(_map)
	_tile_set = InteriorTileSet.build(_atlas)
	_ground.tile_set = _tile_set
	for tile: Vector2i in _map.floor_tiles():
		var source := InteriorTileSet.source_id_for(_map.floor_kind_at(tile))
		if source >= 0:
			_ground.set_cell(tile, source, Vector2i.ZERO)
	_rebuild_walls()
	_rebuild_stairwell_backdrops()
	_rebuild_overlays()
	_rebuild_collision()
	modulate = _lighting_at(_map.start_position())

## One blocker per non-walkable cell in a margin around the whole building's footprint, including
## every gap between parts — so a gap blocks her exactly the way a wall does, and the only way from
## one part to another is through a door. Godot 4.7 was not asked to give a `TileMapLayer` collision
## on cells with no tile, so this is built by hand the same way the outdoor city never needs to
## (its ground is one continuous walkable sheet).
const _MARGIN := 1
func _rebuild_collision() -> void:
	for child in _collision.get_children():
		child.queue_free()
	var box := _map.footprint().grow(_MARGIN)
	var bands := _map.flight_bands()
	for y in range(box.position.y, box.position.y + box.size.y):
		for x in range(box.position.x, box.position.x + box.size.x):
			var tile := Vector2i(x, y)
			if _map.is_walkable(tile):
				continue
			# A clearance is only for an absent pinch corner. Painted `c`, `C` and `b` cells stay
			# solid even if another diagonal elsewhere happens to name the same position.
			if not _map.has_floor_at(tile) and _map.has_collision_clearance_at(tile):
				continue
			var body := StaticBody2D.new()
			var shape := CollisionShape2D.new()
			var outline := _map.blocker_outline(tile, bands)
			if outline.is_empty():
				var rectangle := RectangleShape2D.new()
				rectangle.size = Vector2.ONE * TILE
				shape.shape = rectangle
			else:
				var polygon := ConvexPolygonShape2D.new()
				polygon.points = outline
				shape.shape = polygon
			body.position = _map.tile_to_world(tile)
			body.add_child(shape)
			_collision.add_child(body)

## A flight's blocker cells are cut to its band (`InteriorMapPlan.flight_bands()`,
## `blocker_outline()`), so she walks a flight's slope rather than a zigzag of its corners.

func _rebuild_walls() -> void:
	# Wide doors are drawn after the repeating 32px wall strips. Their own centre registration keeps
	# both leaves visible instead of letting a neighbouring wall crop one side.
	_window_sprites.clear()
	for at: Vector2i in _map.wall_tiles():
		var kind: InteriorTile.Kind = _map.wall_kind_at(at)
		if kind == InteriorTile.Kind.LIFT_DOOR or kind == InteriorTile.Kind.ENTRANCE_DOOR:
			continue
		var texture := _wall_texture(kind)
		var sprite := _add_wall_sprite(at, texture)
		if sprite and kind == InteriorTile.Kind.WINDOW:
			_window_sprites.append(sprite)
	for at: Vector2i in _map.wall_tiles():
		var kind: InteriorTile.Kind = _map.wall_kind_at(at)
		if kind != InteriorTile.Kind.LIFT_DOOR and kind != InteriorTile.Kind.ENTRANCE_DOOR:
			continue
		_add_wall_sprite(at, _wall_texture(kind))
	_add_rubble()
	for at: Vector2i in _map.entrance_positions():
		var barricade := Sprite2D.new()
		var texture := _atlas.region(ENTRANCE_BARRICADE_TEXTURE)
		barricade.texture = texture
		barricade.centered = false
		barricade.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
		barricade.position = Vector2((at.x + 0.5) * TILE, at.y * TILE + TILE * 0.5)
		add_entity(barricade, DrawLayer.Layer.BUILDINGS)

## The fallen ceiling on the top floor, drawn over exactly the cells `InteriorMapPlan.rubble_area()`
## closes. One picture registered at the patch's own top-left corner rather than one sprite per
## cell: a heap is a single mass, and four copies of the same tile would read as four crates.
##
## **In the wall layer, with the barricade and the plaster**, for the reason this class's own doc
## gives for putting elevation there — nothing can legitimately stand behind a thing that closes a
## corridor, so there is nothing for it to sort against.
func _add_rubble() -> void:
	if _map.rubble_area().size == Vector2i.ZERO:
		return
	var heap := Sprite2D.new()
	heap.texture = _atlas.region(HALLWAY_RUBBLE_TEXTURE)
	heap.centered = false
	heap.position = Vector2(_map.rubble_area().position) * TILE
	add_entity(heap, DrawLayer.Layer.BUILDINGS)

func _add_wall_sprite(at: Vector2i, name: StringName) -> Sprite2D:
	if name == &"":
		return null
	var texture := _atlas.region(name)
	if texture == null:
		return null
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
	sprite.position = Vector2((at.x + 0.5) * TILE, at.y * TILE)
	add_entity(sprite, DrawLayer.Layer.BUILDINGS)
	return sprite

# ------------------------------------------------------------------- the light ---

## The light in the part `tile` is in, multiplied over everything in the building — the floor, the
## walls, the events and her — as this scene's own `modulate`. **Not a `CanvasModulate`**: the
## building stays on the canvas under the city's own daylight for the whole of the escape's second
## section, and a canvas takes one of those at a time.
##
## **The building has no power, since the escape is the night of the blackout.** The hallways, the
## lobby and the basement are in the gloom, the basement darkest; the stairwells are on the red
## emergency lighting. One colour per part is enough because no part is ever in view from another
## (the 64-tile stride — see `InteriorMap`), and the colour changes only when she does, which is
## under a door's fade to black. A hallway and the lobby lift to `Palette.ESCAPE_FLASH_LIGHT` for as
## long as their windows are flashing, so a blast lights the room as well as the glass.
func _lighting_at(tile: Vector2i) -> Color:
	var part := InteriorMap.part_at(tile)
	if part.begins_with("stairwell"):
		return Palette.ESCAPE_EMERGENCY_RED
	if part == "basement":
		return Palette.ESCAPE_BASEMENT_GLOOM
	if (part.begins_with("hallway") or part == "lobby") and _windows_are_flashing():
		return Palette.ESCAPE_FLASH_LIGHT
	return Palette.ESCAPE_GLOOM

# ------------------------------------------------------------------ the flash ---

## Every window in the building, the hallways' and the lobby's, kept so a flash can light all of them at once.
var _window_sprites: Array[Sprite2D] = []
## Seconds of lit window left, or 0 for none. Counted down in `_process()` rather than handed to a
## `SceneTreeTimer`, so the flash freezes with the rest of the game behind a pause screen instead
## of burning down while nothing is being played.
var _window_flash_left := 0.0

## **The cue for something going off outside, near or far.** *"The hallway windows that flash when
## an explosion goes off"* — there is no burst on the street to see and no arc drawn for the noise
## yet, so what says a bomb has gone off somewhere out there is every window in the building going
## white at once for a frame or two.
##
## **Every one of them, together, always.** *(2026-09-19: "all windows always need to flash
## together. a single window cannot flash by itself.")* There is one call for a near bang and a far
## flash alike and no way to light a subset, which is the point: a window lighting while the one
## beside it stays dark does not read as a city being shelled, it reads as a broken sprite. That
## also makes "which hallway she is standing in" a question this never has to ask — the building is
## one map with two hallways 128 tiles apart, and the one she is not in is off screen and cost
## two texture assignments.
func _flash_windows() -> void:
	_window_flash_left = FINALE_WINDOW_FLASH_SECONDS
	var texture := _atlas.region(HALLWAY_WINDOW_FLASH)
	for sprite in _window_sprites:
		sprite.texture = texture

## **The least gap between two flashes' starts, in seconds**, `0` for none, the building's own
## timing. The city's flashes keep `FlashRhythm.LEAST_GAP`; `--building-flash-gap S` lets the
## building be played with a gap of its own, so the two can be compared before the player decides
## whether the building takes the city's limit (inbox #1787 in gentle-beaver). A flash that comes
## sooner waits for the gap, a bang's included.
var _flash_gap := 0.0
## Seconds since the night began, on the physics tick: every flash's start is stated on it.
var _flash_clock := 0.0
## When the last flash began, on `_flash_clock`.
var _last_flash_start := -INF
## A flash that came inside the gap and waits for it to run, however many came.
var _flash_waiting := false

## Plays the building's flashes with at least `seconds` between two starts, `0` for none.
func use_flash_gap(seconds: float) -> void:
	_flash_gap = maxf(0.0, seconds)

## A flash is asked for: it begins now, or as soon as the gap after the last one allows.
func _ask_for_a_flash() -> void:
	if _flash_clock - _last_flash_start >= _flash_gap:
		_last_flash_start = _flash_clock
		_flash_windows()
	else:
		_flash_waiting = true

## Whether a flash is on screen right now: the light of a hallway and of the lobby follows it (`_lighting_at()`).
func _windows_are_flashing() -> bool:
	return _window_flash_left > 0.0

## **A bang outside** (`WorldContext.bang_outside()`): the explosion outside, as the day's events
## bring it, lights every window at once.
##
## Overrides WorldContext.bang_outside.
func bang_outside() -> void:
	_ask_for_a_flash()

# ------------------------------------------------------------------ the night ---
# *(2026-09-19: "the flashing lights in the window are too rare.")* Between the bangs she is charged
# for, something goes off far enough away that only the light reaches her: a picture and nothing
# else. No event, no field, nothing on the meter — which is why it is not simply a shorter
# `EventCatalogue.FINALE_EXPLOSION_INTERVAL`: the player asked for the light and said nothing about the
# noise, and an explosion is loud by definition. The same call a near bang makes, so every window
# lights together and goes dark together; what separates the far flashes from the near ones is how
# often they happen and what they cost, never which windows they reach. Nothing is logged for one:
# the run log records what the code cannot recompute, and the loud bangs are visible in it through
# what they charge.

## Seconds until the next distant flash, and the stream the waits are drawn from. **Its own stream,
## seeded from the run's**, so a seed replays the same night and no draw here can move a placement.
var _until_the_next_distant_flash := 0.0
var _flashes := RandomNumberGenerator.new()
var _night_running := false

## Starts the night over, its waits drawn from `seed` — the same seed the building's placements are
## drawn from (`BuildingPlan.plan()`), on a stream of its own. Called on every entry into the
## building's section, fresh or retried, so a retry is the same night again.
func start_the_night(seed: int) -> void:
	_flashes.seed = seed
	_until_the_next_distant_flash = distant_flash_wait(_flashes.randf())
	_night_running = true

## Stops the night, because she is not in the building any more: she has walked out of the service
## exit. Without this the windows of a building nobody is in would go on flashing to an empty map.
func stop_the_night() -> void:
	_night_running = false

## Counted on the physics tick, as everything that keeps the game's time does, so it freezes behind
## a pause screen.
func _physics_process(delta: float) -> void:
	_flash_clock += delta
	if _flash_waiting and _flash_clock - _last_flash_start >= _flash_gap:
		_flash_waiting = false
		_ask_for_a_flash()
	if not _night_running:
		return
	_until_the_next_distant_flash -= delta
	if _until_the_next_distant_flash > 0.0:
		return
	_until_the_next_distant_flash = distant_flash_wait(_flashes.randf())
	_ask_for_a_flash()

## The wait a uniform draw `u` in `[0, 1)` gives: a scaled Kumaraswamy draw, short-biased and smooth,
## bounded by `FINALE_DISTANT_FLASH_MIN_SECONDS` and `_MAX_SECONDS` with its mean set by the shape
## constant — see that constant's own doc for the formula and for why `B` is not a number to edit by
## feel. **Its inverse CDF is closed form**, which is why this is one expression and not a rejection
## loop: a loop would draw a variable number of values from the stream and make how many times the
## windows flash depend on how many times the dice were rolled, so a seed would stop replaying the
## same night. Static and pure so that the curve is a function of the draw alone; the night's waits
## are this applied to each next draw of its own stream.
static func distant_flash_wait(u: float) -> float:
	var span := FINALE_DISTANT_FLASH_MAX_SECONDS - FINALE_DISTANT_FLASH_MIN_SECONDS
	return FINALE_DISTANT_FLASH_MIN_SECONDS \
			+ span * sqrt(1.0 - pow(1.0 - u, 1.0 / FINALE_DISTANT_FLASH_SHAPE_B))

func _process(delta: float) -> void:
	if _window_flash_left <= 0.0:
		return
	_window_flash_left = maxf(0.0, _window_flash_left - delta)
	if _window_flash_left > 0.0:
		return
	var texture := _atlas.region(HALLWAY_WINDOW)
	for sprite in _window_sprites:
		sprite.texture = texture

func _wall_texture(kind: InteriorTile.Kind) -> StringName:
	match kind:
		InteriorTile.Kind.WINDOW:
			return HALLWAY_WINDOW
		InteriorTile.Kind.WALL_LAMP:
			return WALL_LAMP_TEXTURE
		InteriorTile.Kind.LIFT_DOOR:
			return LIFT_DOOR_TEXTURE
		InteriorTile.Kind.ENTRANCE_DOOR:
			return ENTRANCE_DOOR_TEXTURE
		InteriorTile.Kind.WALL:
			return HALLWAY_WALL
		InteriorTile.Kind.BRICK_WALL:
			return BRICK_WALL
		_:
			return &""

## Doors, the chandeliers and every ground decal. The doors go in their own `Doors` layer under her,
## from here and from `_add_standing()` and `_add_threshold()`; the decals lie flat on the floor, so
## they go in the ground layer after the floor tiles and are never sorted against her; the
## chandeliers, which hang above her, go in the overhead layer, over her wherever she stands.
func _rebuild_overlays() -> void:
	for id: String in _map.door_ids():
		var door: InteriorMapPlan.Door = _map.door(id)
		if _is_edge_threshold(door.id):
			_add_threshold(door.tile, OPEN_THRESHOLD_TEXTURE)
		else:
			_add_standing(door.tile, DOOR_TEXTURE)
	for tile: Vector2i in _map.locked_threshold_positions():
		_add_threshold(tile, APARTMENT_THRESHOLD_TEXTURE)
	if _map.exit_position().x >= 0:
		_add_standing(_map.exit_position(), EMERGENCY_EXIT_TEXTURE)
	for tile: Vector2i in _map.decal_tiles():
		var kind: InteriorTile.Kind = _map.decal_kind_at(tile)
		var name := _decal_texture(kind)
		var sprite := Sprite2D.new()
		sprite.texture = _atlas.region(name)
		sprite.position = _map.tile_to_world(tile)
		# Lying flat, like the vent's grate: so she is never drawn under one on its northern half.
		add_entity(sprite, DrawLayer.Layer.GROUND)
	_add_chandeliers()

func _is_edge_threshold(door_id: String) -> bool:
	return door_id.begins_with("hallway_") or door_id.begins_with("lobby:") \
			or door_id == "basement:entry"

## Where a chandelier hangs from a hallway's waypoint (her door's column, opposite the lift): one row
## up and one column west, over the window beside the lift, so the lift door stays in view.
const CHANDELIER_OFFSET := Vector2i(-1, -1)

## A chandelier beside each hallway midpoint. The lobby's entrance has the same central column, so its
## chandelier would overlap the barricade that needs to read as the closed main way out.
func _add_chandeliers() -> void:
	for id: String in ["hallway_second", "hallway_first"]:
		if not _map.has_waypoint(id):
			continue
		var chandelier := Sprite2D.new()
		var texture := _atlas.region(CHANDELIER_TEXTURE)
		chandelier.texture = texture
		chandelier.centered = false
		chandelier.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
		chandelier.position = _map.tile_to_world(_map.waypoint(id) + CHANDELIER_OFFSET)
		add_entity(chandelier, DrawLayer.Layer.OVERHEAD)

func _decal_texture(kind: InteriorTile.Kind) -> StringName:
	match kind:
		InteriorTile.Kind.DEBRIS:
			return DEBRIS_TEXTURE
		InteriorTile.Kind.RAT:
			return RAT_TEXTURE
		_:
			return PUDDLE_TEXTURE

## A bottom-centre-anchored standing sprite at a tile's own centre — a stairwell door or the
## emergency exit, drawn the same way `Sprites.draw_standing()` draws every other feet-anchored
## actor, in the door layer under her.
func _add_standing(tile: Vector2i, name: StringName) -> void:
	var sprite := Sprite2D.new()
	var texture := _atlas.region(name)
	sprite.texture = texture
	sprite.centered = false
	sprite.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
	sprite.position = _map.tile_to_world(tile)
	add_entity(sprite, DrawLayer.Layer.DOORS)

## A threshold sits at a floor tile's south boundary. Its origin is intentionally lower than an
## upright stairwell door's: the opening belongs to the wall beyond the corridor, not the floor.
func _add_threshold(tile: Vector2i, name: StringName) -> void:
	var sprite := Sprite2D.new()
	var texture := _atlas.region(name)
	sprite.texture = texture
	sprite.centered = false
	sprite.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
	sprite.position = Vector2((tile.x + 0.5) * TILE, (tile.y + 1) * TILE)
	add_entity(sprite, DrawLayer.Layer.DOORS)

## The rows of the shaft one panel of its wall picture covers.
const STAIRWELL_PANEL_ROWS := 8

## Repeats the shaft wall behind the ten-column grammar, in as many panels as cover the whole
## stairwell (`InteriorMap.STAIRWELL_SIZE`), the final two-cell lobby approach included, but adds no
## floor: collision and walkability still come only from the parsed symbols.
func _rebuild_stairwell_backdrops() -> void:
	var segment_texture := _atlas.region(STAIRWELL_SEGMENT_BACKDROP)
	var cap_texture := _atlas.region(STAIRWELL_SHAFT_CAP_TOP)
	for side: String in ["left", "right"]:
		var top_landing: Vector2i = _map.waypoint("stairwell_%s" % side)
		var origin := top_landing - InteriorMap.STAIRWELL_TOP_LANDING_LOCAL
		for panel in ceili(InteriorMap.STAIRWELL_SIZE.y / float(STAIRWELL_PANEL_ROWS)):
			var backdrop := Sprite2D.new()
			backdrop.texture = segment_texture
			backdrop.centered = false
			backdrop.position = Vector2(origin + Vector2i(0, panel * STAIRWELL_PANEL_ROWS)) * TILE
			add_entity(backdrop, DrawLayer.Layer.BACKDROP)
		var cap := Sprite2D.new()
		cap.texture = cap_texture
		cap.centered = false
		cap.position = Vector2(origin + Vector2i(0, -2)) * TILE
		add_entity(cap, DrawLayer.Layer.BACKDROP)

# ------------------------------------------------------------------ placement and queries ---

## Where a fresh run starts (`InteriorMapPlan.start_world_position()`).
func start_world_position() -> Vector2:
	return _map.start_world_position()

## Where `--start-escape <part>` puts her (`InteriorMapPlan.part_world_position()`).
func part_world_position(part: String) -> Vector2:
	return _map.part_world_position(part)

## The whole building's own footprint, grown by a wide margin — **wider than it looks like it
## needs to be, on purpose.** `Stroller`'s `Camera2D` is authored at `zoom = Vector2(2, 2)`
## (`scenes/player/stroller.tscn`), so its own visible world footprint is 640×360, not the
## viewport's raw 1280×720 — and a `Camera2D` asked to keep its **whole view** inside a `limit_*`
## box **smaller** than that footprint cannot satisfy the constraint on that axis at all, which
## Godot resolves by pinning the camera to a fixed point derived from the limits alone rather than
## from wherever the tracked node actually is. `_CAMERA_MARGIN` is sized comfortably past half the
## zoomed-out footprint on every side; the whole-building footprint is already far bigger than that
## on its own, six parts 64 tiles apart, so this margin is a small addition on top rather than
## the difference between working and pinned.
const _CAMERA_MARGIN := 400.0
func camera_bounds() -> Rect2:
	var box := _map.footprint()
	return Rect2(Vector2(box.position) * TILE, Vector2(box.size) * TILE).grow(_CAMERA_MARGIN)

## The building's node for `layer`, named `name`, handed over as its node for that draw layer
## (`add_entity()`).
func _layer_node(layer: int, name: String, y_sorted := false) -> Node2D:
	var node := Node2D.new()
	node.name = name
	return layers().hold(layer, node, y_sorted)

# ------------------------------------------------------------------ the meters ---
# `InteriorScene` is a `WorldContext`, so the baby asks it how loud it is here: the answer of the
# events it is handed (`WorldContext.use_excitement_sources()`, the sources of the day's
# `EventManager` on the building's map, or none while the building is walked empty), and the
# basement's and the lobby's decay.

## **The basement gives nothing back**: the meter does not fall while she is in it, awake or asleep
## (`EXCITEMENT_DECAY_BASEMENT_MULTIPLIER`), so what a vent charges her with stays until she
## is out. **The lobby before it gives back the most** (`EXCITEMENT_DECAY_LOBBY_MULTIPLIER`). Every other
## part of the building is an ordinary 1.0.
##
## Overrides WorldContext.decay_multiplier.
func decay_multiplier(world_position: Vector2) -> float:
	match InteriorMap.part_at(_map.world_to_tile(world_position)):
		"basement":
			return EXCITEMENT_DECAY_BASEMENT_MULTIPLIER
		"lobby":
			return EXCITEMENT_DECAY_LOBBY_MULTIPLIER
	return 1.0

# ------------------------------------------------------------------ transitions ---

## What the building's ground does to her each frame she walks it (`WorldContext.process_player()`,
## asked by the run flow of the world she walks, `main`'s walking frame): the light of the part she
## is in, and a door or the service exit under her (`InteriorMapPlan.transition_at()`). Reads
## `player`'s own tile rather than being told about it — the question is "what is on this ground", not "what did somebody just do".
## Nothing here is a rate the fade `Tween` does not already own, so `_delta` is not read.
##
## Overrides WorldContext.process_player.
func process_player(player: Node2D, _delta: float) -> void:
	modulate = _lighting_at(_map.world_to_tile(player.global_position))
	_door_release_latch.update(player.global_position)
	var from := _was_at
	_was_at = player.global_position
	var tile := _map.world_to_tile(player.global_position)
	var result := _map.transition_at(tile)
	if result.is_empty() or _transitioning:
		return
	if _door_release_latch.holds() \
			and not (result["kind"] == "door" and _turns_back_in(result["door"], from, player.global_position)):
		return
	if result["kind"] == "door":
		_start_door_transition(result["door"])
	else:
		_start_exit()

## **Hands in whether somebody is after her** (`EventManager.is_chased()`), a `func() -> bool`: while he is,
## the door she has just come out of takes her back as soon as she turns to it, rather than once she has been
## `_DOOR_RELEASE_RADIUS` away. `main` hands it with the building's events.
func let_her_turn_back_while(is_chased: Callable) -> void:
	_is_chased = is_chased

## Whether she, come from `from` to `at` on `door`'s tile before the latch has let go, is going back in with
## somebody after her: she steps back onto it toward its opening, behind her as she came out, or presses into
## that. Standing where she was put down is neither, and nor is crossing the tile on her way down, off the
## flight she took by mistake.
func _turns_back_in(door: InteriorMapPlan.Door, from: Vector2, at: Vector2) -> bool:
	if not _is_chased.is_valid() or not _is_chased.call():
		return false
	var opening := Vector2.DOWN if _is_edge_threshold(door.id) else Vector2.UP
	var steps_in := _map.world_to_tile(from) != door.tile and (at - from).dot(opening) > 0.0
	return steps_in or (at - _map.tile_to_world(door.tile)).dot(opening) > _GOING_BACK_IN

func _start_door_transition(door: InteriorMapPlan.Door) -> void:
	_transitioning = true
	var target_door: String = door.target_door
	_fade_to_black()
	_fade.tween_callback(func() -> void:
			_teleport_to_door(target_door)
			_transitioning = false)
	_fade.tween_property(_fade_rect, "modulate:a", 0.0, FADE_SECONDS)

func _start_exit() -> void:
	_transitioning = true
	_fade_to_black()
	_fade.tween_callback(func() -> void: exit_requested.emit())

## Starts a new fade (`_fade`) with the way to black, from however dark the last one had left the screen.
func _fade_to_black() -> void:
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_fade_rect, "modulate:a", 1.0, FADE_SECONDS)

## Lifts the black the service exit left over the screen, once whoever listened to
## `exit_requested` has finished building whatever is behind it. **The exit's own tween stops at
## full opacity on purpose** — a door fades back in by itself because its counterpart is already
## on this map, and the way out has to hold the black for however long the city takes to be
## assembled, or the first frame of it is seen being built.
##
## Also the way back in after a lost section: she is put at the hallway's own start, and a fade
## rect left opaque from a transition that was interrupted would leave the retry playing behind a
## black screen. A door's fade still running goes with it, so that a door she was caught in does not
## carry her off after the retry has put her at the start.
func clear_fade() -> void:
	_transitioning = false
	if _fade != null:
		_fade.kill()
	if _fade_rect.modulate.a <= 0.0:
		return
	_fade = create_tween()
	_fade.tween_property(_fade_rect, "modulate:a", 0.0, FADE_SECONDS)

## Takes the building's wall blockers out of the physics space for good, once she has walked out
## into the city. **The building shares the city's space and its coordinates:** both are laid out
## from the world origin, and the footprint's blockers reach city row 26, with the margin row
## solid along the city's whole width, so left in place they are a wall across the city that
## nothing draws (inbox #777 in minty-lemur). Only the blockers go here: its pictures go once the city
## stands (`put_the_pictures_away()`), and its fade stays, which `clear_fade()` still lifts over
## the street. Freed at once
## rather than queued, so nothing else in this same call, the city's build and its first streaming
## pass included, finds them in the space; the caller is the exit's own tween callback, never a
## physics query. Nothing walks the building again on this boot — a lost city section starts the
## city again — so nothing rebuilds them.
func take_the_walls_out() -> void:
	if _collision == null:
		return
	remove_child(_collision)
	_collision.free()
	_collision = null

## Hides everything the building draws, once she has walked out and the city stands where it was:
## its floor and every layer node it draws in (`layers()`), whose walls and doors stand on the
## city's top streets in the same canvas and would be drawn over the city's ground and buildings.
## Not its fade (`FadeLayer`), which `clear_fade()` still lifts over the street. Nothing walks the
## building again on this boot, so nothing shows them again.
func put_the_pictures_away() -> void:
	if _ground != null:
		_ground.hide()
	for node in layers().nodes():
		node.hide()

## Says she has come through the door named `door_id`, where the plan has it put her down
## (`InteriorMapPlan.comes_out_at()`: on its own tile, but for one) — and lights
## the part she arrives in. Whoever listens to `arrived_through_a_door` puts her there; `main`
## connects her `come_out_of_a_door()`, which also resets the camera's own smoothing
## (`Camera2D.reset_smoothing()`), which is what makes this a *snap* to the door rather
## than a slide across the empty ground between two parts — *(2026-09-10, playtest 55: "fade to
## black, teleport, then fade in again", and the camera "snapping with her, not sliding across the
## gap")*. Facing chosen as north on arrival: arbitrary, and open to revisit once the scene is
## actually played rather than stepped.
func _teleport_to_door(door_id: String) -> void:
	var door := _map.door(door_id)
	var at := _map.comes_out_at(door)
	_door_release_latch.arm(at, _DOOR_RELEASE_RADIUS + door.lower_by)
	_was_at = at
	# Under the black, so the part she arrives in is never seen in the light of the one she left.
	modulate = _lighting_at(door.tile)
	arrived_through_a_door.emit(at, Vector2.UP, FADE_SECONDS)
