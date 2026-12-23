class_name DevRig
extends RefCounted
## Everything that acts on a developer flag by reading the live city's parts: the half of the
## dev-flag surface that needs the live map, events, streets, `ResistanceDirector` or `Baby` turns a
## flag's value — handed in by `main` from the run's configuration — into camera positions and
## meters. `DevFlags` does
## the parsing; nothing here reads a flag itself.
##
## A `RefCounted`, not a `Node`. The only state that has to survive between calls is the follow
## camera and the event id it tracks, and neither needs this object to have a place of its own in
## the tree: the camera is a real `Camera2D`, parented on whichever node the caller passes in (`main`
## for an ordinary run, a test's own rig node for a suite), and this object just keeps the
## reference. Every other method is `static`, since it has nothing to remember between calls and
## nothing to gain from an instance — a lookup against a city built on a fixed seed answers the
## same way whoever asks it, which is what makes it headless-testable without booting `main`.

## The follow camera, once `setup_follow_camera()` has built one — `null` until `--follow` asks
## for one, and for the rest of a run that never does.
var _follow_camera: Camera2D
## The event id `--follow` named, so `update_follow_camera()` knows which live instance to chase.
var _follow_id := ""

## `--follow <event id>` (`follow_id`, "" for none) parks a camera on an event wherever it is.
## Needed for anything that does not exist when the day starts — a mobile event mid-route, or the
## fire a fire engine leaves behind when it stops. `parent` is whatever node the camera should live
## under — `main` for an ordinary run.
##
## **It is also where `--zoom` (`zoom`) is applied**, because this is the one dev-rig call `main`
## makes once the day's camera is current: whichever camera that is — hers, `--overview`'s, or the
## one built here for `--follow` — has its own zoom scaled by the factor. See `apply_zoom()`.
func setup_follow_camera(parent: Node, follow_id: String, zoom: float) -> void:
	_setup_follow(parent, follow_id)
	apply_zoom(parent.get_viewport().get_camera_2d() if parent.is_inside_tree() else null, zoom)

## Scales `camera`'s own zoom by `factor` — relative to whatever zoom the camera is authored with, so
## `0.5` on her camera is half her normal zoom whatever that is. A no-op for a factor of one or no
## camera.
##
## **The camera is then made to draw it.** Her camera smooths its position under physics
## interpolation, and once it is settled on a spot the viewport takes a new zoom from it only when
## something moves it: a day she stands still through (a rig's day 3 on, with no `--walk`) leaves
## the picture at the zoom she plays at while the camera's own `zoom` already says otherwise.
## Updating the scroll alone leaves the old zoom drawn on that frame and blends the new one in over
## the next ticks; resetting the interpolation alone has it a tick late. Both together put the
## zoom on the viewport at once.
static func apply_zoom(camera: Camera2D, factor: float) -> void:
	if not camera or is_equal_approx(factor, 1.0):
		return
	camera.zoom *= factor
	camera.reset_physics_interpolation()
	camera.force_update_scroll()

func _setup_follow(parent: Node, follow_id: String) -> void:
	_follow_id = follow_id
	if _follow_id == "":
		return
	_follow_camera = Camera2D.new()
	parent.add_child(_follow_camera)
	_follow_camera.make_current()
	# `update_follow_camera()` snaps this every `_process` frame rather than on the physics tick,
	# so physics interpolation would draw it a tick behind whatever it is chasing.
	_follow_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

## Called once a frame with the city's events (null in a world with no city); a no-op until
## `setup_follow_camera()` has actually built a camera.
func update_follow_camera(events: EventManager) -> void:
	if not _follow_camera or not events:
		return
	for instance in events.instances():
		if instance.row_id() == _follow_id:
			_follow_camera.position = instance.global_position
			return

## `--spawn <target>` drops the player onto a tile type or next to something live, so the
## WorldContext answers can be checked without walking across the city to find one. The targets are
## `park`, `alley`, `square`, `playground`, `arterial`, `closure[:n]`, `zone[:n]`, `landmark`,
## `power_station`, `signal`, `edge[:s|e|w]`, `precinct`, `corner[:nw|ne|sw|se]`, `contact`,
## `door[:n]`, `statue`, `fountain` and `event[:id]`; "" is where her door puts her (`CityMap.stepping_out_position()`), and anything else warns and starts her there —
## this is the one list, one branch per target. `header` is the run's, whose day a warning names.
static func for_spawn_target(target: String, map: CityMap, events: EventManager,
		streets: DayStreets, resistance: ResistanceDirector, header: RunHeader,
		trace: RunTrace) -> Vector2:
	if target == "":
		return map.stepping_out_position()

	# `event` takes the first non-ambient event; `event:<id>` targets a specific one.
	if target.begins_with("event"):
		return first_event_position(events, map, trace, target.get_slice(":", 1))
	# The busiest pavement in the city, for looking at the crowd's noise floor without
	# walking there. The arterial is where the floor is highest, so it is where the
	# question "can a day be won on an ordinary street" is actually answered.
	if target == "arterial":
		return _nearest_walkable(map, CrowdLanes.arterial_pavement(map))
	# A closed street, from the junction outside its barrier — the place the closure is
	# supposed to be readable from, which is the thing worth looking at.
	# `closure:<n>` picks one of the day's closures, since only one of them is a street
	# running the way you wanted to look at.
	if target.begins_with("closure"):
		var closures := streets.closures()
		if closures.is_empty():
			push_warning("no streets are closed on day %d" % header.day())
			return map.home_world_position()
		var which := clampi(int(target.get_slice(":", 1)), 0, closures.size() - 1)
		var mouth: Vector2 = closures[which].mouth_centres(map)[0]
		var junction := closures[which].cause_centre(map)
		return _nearest_walkable(map, mouth + (mouth - junction).normalized() * 64.0)
	# The north-west corner of a multi-block calm zone, a couple of tiles outside it, which puts
	# both of the things a zone has to get right in one frame: the T-junction where the absorbed
	# street stops, and the calm behind it.
	#
	# `zone:<n>` picks which one, the way `closure:<n>` does, and it is not a convenience. A zone
	# has a **shape** and the square is always placed first, so `keys()[0]` is always the square
	# and no other shape can be looked at without the index.
	if target.begins_with("zone"):
		if map.zone_anchors().is_empty():
			push_warning("this city has no multi-block calm zone")
			return map.home_world_position()
		var keys := map.zone_anchors()
		var which := clampi(int(target.get_slice(":", 1)), 0, keys.size() - 1)
		var anchor: Vector2i = keys[which]
		var corner := map.lattice().blocks_rect(map.zone_footprint(anchor)).position
		return _nearest_walkable(map, map.tile_to_world(corner - Vector2i.ONE * 2))
	# Just north of the first quiet square's statue or fountain, past its footing and her own body,
	# so the picture stands in front of her and is drawn over her: the one view that shows both its
	# solid base and the rest of it standing above her.
	if target == "statue" or target == "fountain":
		var kind := BlockLayout.Monument.STATUE if target == "statue" else BlockLayout.Monument.FOUNTAIN
		for block: Vector2i in map.blocks_with_plans():
			var layout: BlockLayout = map.layout_of(block)
			if layout.has_monument() and layout.monument() == kind:
				var centre := map.tile_rect_to_world(layout.monument_rect()).get_center()
				return centre + Vector2.UP * (Prop.MONUMENT_FOOTING_RADIUS
						+ Tuning.PLAYER_BODY_RADIUS + 10.0)
		push_warning("no quiet square with a %s in this city" % target)
		return map.home_world_position()
	# A big building, stood on the street running along the joined side of it, level with the
	# street it was built over. The whole claim of a landmark is that it reads as **one mass**
	# rather than as two blocks with the road missing between them, and this flag is the only way
	# to point a camera at one.
	if target == "landmark":
		if map.big_building_pairs().is_empty():
			push_warning("this city has no big building")
			return map.home_world_position()
		var pair: Rect2i = map.big_building_pairs()[0]
		var mass := map.lattice().blocks_rect(pair)
		# Off the **long** side, which is the one the joined seam runs the width of: a mass two
		# blocks wide is looked at from the north, a mass two blocks deep from the west. Two tiles
		# out and not three, because a corridor is `sidewalk | road | sidewalk` and three tiles off
		# a frontage is the carriageway — `_nearest_walkable` will happily leave her standing on it,
		# and a shot taken from there is a shot of the day ending.
		# And a little off the middle of that side, because the middle of the mass is where the
		# built-over street was, so the tile facing it across the corridor is a junction — which is
		# somewhere a camera may stand and a pram should not.
		var beside := Vector2i(mass.get_center().x - map.lattice().up().width(), mass.position.y - 2) \
				if pair.size.x == 2 \
				else Vector2i(mass.position.x - 2,
						mass.get_center().y - map.lattice().across().width())
		return _nearest_walkable(map, map.tile_to_world(beside))
	# The power station's front door, stood on its own pavement a door's width east of it so the
	# door is in frame beside her rather than behind the pram. The door is on the station's south
	# face, which is the one the camera sees, so this is also where its picture is judged from.
	if target == "power_station":
		if not map.has_power_station():
			push_warning("this city has no power station")
			return map.home_world_position()
		var door := map.power_station_door_position()
		return _nearest_walkable(map,
				door + Vector2.RIGHT * CityMap.POWER_STATION_DOOR_TILES * Tuning.TILE_SIZE)
	# The way in of a public building, stood on the sidewalk a little west of its door; `public:<n>` picks which, in
	# the order of the map's lots, since each of a city's wears another front (`PublicFront`).
	if target.begins_with("public"):
		var ways_in: Array[Vector2] = []
		for lot in map.building_lots():
			if map.starting_purpose(map.lattice().block_of(lot.position)) == GameEnums.BlockPurpose.CIVIC:
				var ground := map.tile_rect_to_world(lot)
				ways_in.append(Vector2(ground.get_center().x, ground.end.y))
		if ways_in.is_empty():
			push_warning("this city has no public building")
			return map.home_world_position()
		var which := clampi(int(target.get_slice(":", 1)), 0, ways_in.size() - 1)
		return _nearest_walkable(map, ways_in[which] + Vector2(-4.5, 1.0) * Tuning.TILE_SIZE)
	# A signalled junction on the spine, stood a little back down the side street, so that the
	# main road, its lights and one of its zebras are all in the same frame. The lights
	# are the only cue in the game whose whole content is *when*, so they cannot be judged from a
	# still of one — take several seconds apart, or use `--walk` and watch the cycle.
	if target == "signal":
		var spine := map.main_road_corridor()
		var down := clampi(Tuning.CITY_BLOCKS.y / 2, 1, Tuning.CITY_BLOCKS.y - 1)
		# On the side street's own pavement, a couple of tiles east of the junction: the block
		# east of corridor `spine` is block `spine`, and offset 1 of a corridor is footway.
		var corner := Vector2i(map.lattice().block_rect(Vector2i(spine, 0)).position.x + 2,
				map.lattice().across().start_of(down) + 1)
		return _nearest_walkable(map, map.tile_to_world(corner))
	# The mouth of the tunnel the main road leaves by, from a few tiles down the spine. `edge:s`
	# is the bridge at the other end and `edge:e` / `edge:w` the road simply running out.
	if target.begins_with("edge"):
		var side := target.get_slice(":", 1)
		var up := map.lattice().up()
		var street := map.lattice().across()
		var spine_x := up.start_of(map.main_road_corridor()) + up.width() / 2
		var spine_y := street.start_of(CrowdLanes.arterial_index(Tuning.CITY_BLOCKS.y)) \
				+ street.width() / 2
		# Beside the carriageway, not on it: the exits are lethal, which is the point of them.
		var at := Vector2i(spine_x - 2, 1)
		match side:
			"s": at = Vector2i(spine_x - 2, map.size_in_tiles().y - 2)
			"e": at = Vector2i(map.size_in_tiles().x - 2, spine_y - 2)
			"w": at = Vector2i(1, spine_y - 2)
		return _nearest_walkable(map, map.tile_to_world(at))
	# The middle of a pedestrianised street, which is the other end of the same trade: paving
	# frontage to frontage, no kerb, no asphalt and nothing on it that can kill you.
	if target == "precinct":
		if map.precinct_stretches().is_empty():
			push_warning("this city has no precinct")
			return map.home_world_position()
		var span: Vector4i = map.precinct_stretches()[0]
		var street := map.lattice().streets(span.x == 1)
		var across := street.start_of(span.y) + street.width() / 2
		var along := map.lattice().cross_streets(span.x == 1).end_of((span.z + span.w) / 2)
		return _nearest_walkable(map, map.tile_to_world(
				Vector2i(across, along) if span.x == 1 else Vector2i(along, across)))
	# A corner of the map, stood a couple of tiles inside it, so that two of the border's four
	# bands and the join between them are in the same frame — the seam is where the mountain and
	# the sea have to go on being themselves rather than turning diagonal. `corner:nw` is the
	# default and `ne`, `sw`, `se` are the other three.
	#
	# It exists for the same reason `landmark` does: it is the only way to point a camera at the
	# place where two bands meet, and nothing in the suite looks there.
	if target.begins_with("corner"):
		var which := target.get_slice(":", 1)
		# The outermost pavement and not the outermost tile: the corridor is `sidewalk | road |
		# sidewalk`, so anything past the sidewalk's width is the carriageway of the boundary street
		# and `_nearest_walkable` will happily leave her standing on it — a shot taken from there
		# is a shot of the day ending, which is the trap the `landmark` target has too.
		var near := map.lattice().sidewalk() - 1
		var far := map.size_in_tiles() - Vector2i.ONE * map.lattice().sidewalk()
		var at := Vector2i(near, near)
		match which:
			"ne": at = Vector2i(far.x, near)
			"sw": at = Vector2i(near, far.y)
			"se": at = far
		return _nearest_walkable(map, map.tile_to_world(at))
	if target == "contact":
		# A pickup's mark may not stay where this puts the camera: if she then walks away from
		# it without it ever being seen, the re-placement rule in `ResistanceDirector` moves it
		# to the next alley she comes near. Reading `contact_position()` again after the spawn
		# answers wherever it currently is, not wherever this call found it.
		var contact := resistance.contact_position()
		if contact == Vector2.INF:
			push_warning("no resistance contact on day %d" % header.day())
			return map.home_world_position()
		# Off to one side, so the chalk mark is not hidden under the pram.
		return contact + Vector2(70.0, 30.0)
	# A region-wall checkpoint's own hut, stood back a few tiles on the approach side so a
	# `--walk` in the direction it faces (`faces()`) closes the distance toward it — the trailer's
	# "walking towards a gatehouse" shot. Doors exist only from `Tuning.REGION_WALL_FIRST_DAY`;
	# `door:<n>` picks which one of the day's, the way `closure:<n>` and `zone:<n>` already do.
	# `checkpoint_gate` (the boom over the road) and `checkpoint_post` (an alley mouth) are
	# skipped: the hut is the picture, standing on the pavement rather than the carriageway.
	if target.begins_with("door"):
		var huts: Array[EventPlan] = []
		var plan := streets.region_plan()
		if plan:
			for body in plan.door_plans():
				if body.row_id() == "checkpoint_hut":
					huts.append(body)
		if huts.is_empty():
			push_warning("no region-wall checkpoint on day %d (doors start on day %d)"
					% [header.day(), Tuning.REGION_WALL_FIRST_DAY])
			return map.home_world_position()
		var which := clampi(int(target.get_slice(":", 1)), 0, huts.size() - 1)
		var hut: EventPlan = huts[which]
		return _nearest_walkable(map, hut.placed_at() - hut.faces() * Tuning.TILE_SIZE * 4.0)

	var wanted: int = {
		"park": GameEnums.TileType.PARK,
		"alley": GameEnums.TileType.ALLEY,
		"square": GameEnums.TileType.SQUARE,
		"playground": GameEnums.TileType.PLAYGROUND,
	}.get(target, -1)
	if wanted == -1:
		push_warning("unknown --spawn target '%s'" % target)
		return map.home_world_position()

	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			if map.tile_at(Vector2i(x, y)) == wanted:
				return map.tile_to_world(Vector2i(x, y))
	push_warning("no %s tile in this city" % target)
	return map.home_world_position()

## Just outside a planned event, on the nearest walkable tile — an offset straight down its
## radius lands inside a block as often as not.
##
## Reads the day's *plan* rather than what is live: nothing is live until the player is near it,
## so the whole point of this flag is to go and stand where one is going to be.
##
## **A row the director sites while she walks has no position at dawn** — `cat_dash`, `cyclist`,
## `loose_dog`, `charging_dog` on `Tuning.RUN_TAUGHT_DAY`, and day 3's `burning_building`, which
## the day plans and sites from her walk (`EventDef.is_sited_from_her_walk()`) — so `event:<id>`
## cannot find one. Rather than silently starting her on the doorstep as if nothing were wrong,
## this **refuses by name**: the row and the reason are written to the run log through the run's
## trace (`trace.note("spawn", …)`) and raised with `push_warning`, so both the log a capture is
## judged from and the terminal that launched it show the same failure — `push_warning` rather
## than `push_error` because a test that feeds this bad input on purpose has to reach a code
## path that reports it by return value rather than failing the run, the same reporting weight
## the neighbouring unrecognised-target case already carries. `--follow <id>` tracks such a row
## once it exists.
##
## **A row that waits for her** (`EventDef.waits_for_her()` — a `pigeon_flock`, an
## `alley_robbery`) is stood just *outside* its own trigger rather than inside it: the offset
## below is measured against whichever is larger of its field's reach
## (`EventPlan.heard_within()`) and its notice (`EventPlan.notice_within()`), plus a tile's
## width of clearance, so a rig can photograph the silence before it notices her rather than
## always finding it already noticing.
##
## **A row that detains her** (`EventPlan.detains_her()`, a checkpoint's hut or post) stands back
## along its facing axis, a tile outside the longest hold beside it: that is nearer than its
## field's step, and clear of the other bodies of its door.
##
## **Every unit of the day is drawn first** (`EventManager.draw_the_ground_round()`): a unit draws
## as she comes near it, so a row the target names may stand in a unit no walk has reached yet.
static func first_event_position(events: EventManager, map: CityMap, trace: RunTrace,
		wanted_id: String = "") -> Vector2:
	events.draw_the_ground_round(Vector2.ZERO, INF)
	var waits_for_her_walk := false
	for plan in events.plans():
		if not plan.is_placed():
			waits_for_her_walk = waits_for_her_walk or plan.row_id() == wanted_id
			continue
		if wanted_id != "" and wanted_id != "event":
			if plan.row_id() != wanted_id:
				continue
		elif plan.is_ambient():
			continue
		var at := plan.placed_at()
		if plan.notice_within() > 0.0:
			var reach := maxf(plan.heard_within(), plan.notice_within())
			var clearance := reach + Tuning.TILE_SIZE
			var stand_off := pavement_offset(map, at, clearance, 1.0)
			return _nearest_walkable(map, at + stand_off, at, reach)
		var offset := pavement_offset(map, at, plan.heard_within())
		# A detainer (a checkpoint's hut) takes her in from `detain_distance()`, nearer than the
		# step across its field, and the step across the street lands beside the door's other hut
		# and its boom, whose holds reach just as far. She stands back along the hut's own facing
		# axis (the street's), a tile clear of the hold, where no body of the door reaches her;
		# the snap to the pavement stays outside the hold.
		var hold := _hold_beside(events, plan)
		if hold > 0.0 and plan.faces() != Vector2.ZERO:
			var back := at - plan.faces() * (hold + Tuning.TILE_SIZE)
			return _nearest_walkable(map, back, at, hold)
		return _nearest_walkable(map, at + offset)
	if waits_for_her_walk:
		var reason := (("'%s' is planned today with no position: it is sited from her walk, so "
				% wanted_id) + "there is nowhere to stand at dawn. Use --follow %s once it exists"
				% wanted_id)
		trace.note("spawn", reason)
		push_warning(reason)
	else:
		push_warning("no non-ambient events planned today")
	return map.home_world_position()

## The longest hold (`EventPlan.detain_distance()`) among the placed rows that detain her
## (`EventPlan.detains_her()`) within a few tiles of `plan`, its own included: a checkpoint's
## boom has none of its own, and stands between two huts whose holds reach over it. A solid row
## that holds nobody (a roadblock, a van) has a `detain_distance()` too and is left out.
static func _hold_beside(events: EventManager, plan: EventPlan) -> float:
	var longest := 0.0
	for other in events.plans():
		if other.detains_her() and other.is_placed() \
				and other.placed_at().distance_to(plan.placed_at()) <= Tuning.TILE_SIZE * 3.0:
			longest = maxf(longest, other.detain_distance())
	return longest

## The step from a found event's position to somewhere just off it, **across the street it stands
## on** rather than along local Y unconditionally. A fixed `Vector2(0.0, radius * scale)` is a step
## along the street's own length on a north-south street — which never leaves the carriageway a
## north-south corridor's width is measured across (`StreetLattice.offsets_at()`) — and only
## happens to clear the road on an east-west one, whose width runs the other way.
## `BodyStance.lies_vertically_at()` is the one place that already answers which axis a street's *width* is on — it is the same
## question `EventInstance.spread_at()` asks to lay an obstruction across the carriageway it blocks
## — so reusing it here is the same answer applied to the opposite side of the same obstruction,
## rather than a second guess about the street's orientation.
##
## `scale` defaults to 0.6 — comfortably clear of an ordinary event's own `radius` without
## wandering off toward the next thing down the street. `first_event_position()` passes `1.0` for
## a row that waits (`EventDef.waits_for_her()`), where `radius` already carries its own margin
## and the step has to reach the full distance rather than a fraction of it.
static func pavement_offset(map: CityMap, at: Vector2, radius: float, scale: float = 0.6) -> Vector2:
	var vertical := BodyStance.lies_vertically_at(map, at)
	return Vector2(0.0, radius * scale) if vertical else Vector2(radius * scale, 0.0)

## The walkable tile nearest `near`, and further than `beyond` from `outside_of` where one is handed:
## a waiting row's stand-off snapped to the pavement must not snap back inside its own trigger, as it
## does where the step across the street lands on ground she cannot stand on (a row standing in a
## junction box or on a square, whose street axis `pavement_offset()` cannot read).
static func _nearest_walkable(map: CityMap, near: Vector2, outside_of := Vector2.INF,
		beyond := 0.0) -> Vector2:
	var start := map.world_to_tile(near)
	for radius in 12:
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var tile := start + Vector2i(dx, dy)
				if not map.is_walkable(tile):
					continue
				if outside_of != Vector2.INF \
						and map.tile_to_world(tile).distance_to(outside_of) <= beyond:
					continue
				return map.tile_to_world(tile)
	return map.home_world_position()

## `--overview` frames the whole city at once, so a generation bug that only shows up at map
## scale (a walled-off quarter, parks bunched together) is visible. `parent` is whatever node the
## camera should live under, and `viewport_size` is `get_viewport_rect().size` — passed in rather
## than read here so this stays callable from a rig with no viewport of its own.
static func make_overview_camera(parent: Node, bounds: Rect2, viewport_size: Vector2) -> void:
	var camera := Camera2D.new()
	# The frontages outside the map are in frame too: the ring is what makes the boundary a
	# street with two sides, and an overview that framed the walkable tiles alone would be a
	# picture of a grid stopping at a wall rather than of a city.
	camera.position = bounds.get_center()
	camera.zoom = Vector2.ONE * minf(viewport_size.x / bounds.size.x, viewport_size.y / bounds.size.y)
	# Physics interpolation is on project-wide (docs/DECISIONS.md, M141, "the physics tick at
	# thirty"), and the engine moves every interpolated `Camera2D` onto the physics tick, with a
	# warning if it had to. Said here so there is nothing to override.
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	parent.add_child(camera)
	camera.make_current()

## `--meters <sleepiness> <excitement>` (`override`, negative for "not given") seeds the bars, so a
## UI state can be screenshotted without having to play all the way to it.
static func apply_meter_override(baby: Baby, override: Vector2) -> void:
	if not baby:
		return
	if override.x < 0.0:
		return
	baby.seed_meters(override.x, override.y)
	# A full meter means "show me the walk home". Left to settle on its own it never would:
	# a stationary player drains sleepiness faster than the state check can fire.
	if baby.sleepiness_level() >= Tuning.METER_MAX:
		baby.force_sleep()
