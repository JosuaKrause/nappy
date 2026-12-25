extends RefCounted
## What an event's shadow is, as its look puts it down: the level ovals of what it draws on its own
## canvas are cast to a shadow node (`GroundShadow`) built through the drawer, one per figure of a
## row's body and per wheel pair of a vehicle, and a shape no oval is (a barrier's capsule or
## rectangle) stays a polygon its look fills. Which pictures a look draws is
## `tests/test_event_views.gd`'s, and how the node draws its ovals is `tests/test_ground_shadow.gd`'s;
## this suite hands each event a recording drawer, which builds a node that remembers what it was
## cast (`tests/recording_ground_shadow.gd`), lets real frames draw it and reads that. The lost day's
## copy of an event (`LossCauseCopy`) is built as it is, since what it must not show is decided by the event's look
## and the canvas the copy hands it.

const DrawnEvent := preload("res://tests/drawn_event.gd")
const RecordingGroundShadow := preload("res://tests/recording_ground_shadow.gd")
const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")
const HoldingMan := preload("res://tests/holding_man.gd")
const STEP := 1.0 / 60.0

func run(t: TestRunner) -> void:
	await _test_a_figure_casts_the_oval_its_outline_traces(t)
	await _test_a_walker_and_the_dog_he_leads_cast_a_long_shadow_each(t)
	await _test_a_drawn_vehicle_casts_one_oval_per_wheel_pair(t)
	await _test_a_barrier_casts_no_oval_and_keeps_its_polygon(t)
	await _test_polygon_shadows_and_no_atlas_leave_an_event_no_node(t)
	await _test_polygon_shadows_are_still_filled(t)
	await _test_a_figures_oval_is_lifted_with_it(t)
	await _test_a_vehicles_oval_stays_on_the_ground(t)
	await _test_a_modelled_man_casts_his_own_long_shadow(t)
	await _test_a_mirrored_man_casts_a_shadow_that_is_not(t)
	await _test_the_thief_and_the_policeman_cast_a_long_shadow_each(t)
	await _test_a_copy_of_its_picture_puts_no_shadow_down(t)
	await _test_what_stands_on_a_node_of_the_looks_own_keeps_its_shadow(t)
	await _test_the_far_guard_walks_off_over_his_shadow(t)
	await _test_the_guard_of_a_hut_casts_his_from_where_he_stands(t)

## An atlas with the pages an event is drawn from held, or null while one is not wanted.
func _atlas() -> AtlasLibrary:
	var atlas := AtlasLibrary.new()
	atlas.acquire(&"events")
	# A vehicle's shadow is on its own page (`VehicleKit`), and the cases stand every row the catalogue has.
	for page in EventPictures.VEHICLE_PAGES + ResistanceHappenings.pages_of(ResistanceSteps.NEIGHBOR_DAY):
		atlas.acquire(page)
	return atlas

func _shadow_of(instance: EventInstance) -> RecordingGroundShadow:
	return DrawnEvent.drawer_of(instance).shadow_of(instance) as RecordingGroundShadow

## The box round every outline.
func _bounds(outlines: Array[PackedVector2Array]) -> Rect2:
	var box := Rect2()
	var first := true
	for outline in outlines:
		for point in outline:
			box = Rect2(point, Vector2.ZERO) if first else box.expand(point)
			first = false
	return box

## **A figure's shadow is the one oval the debug view traces for it**: cast once per draw to its
## node, as large and where the polygon it replaces was, and cast again each time it is drawn.
func _test_a_figure_casts_the_oval_its_outline_traces(t: TestRunner) -> void:
	var atlas := _atlas()
	var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("cat_dash"), false, atlas)
	var shadow := _shadow_of(instance)
	t.check(shadow != null, "a figure on its own canvas has a shadow node")
	if shadow != null:
		var traced := _bounds(instance.shadow_outlines(Vector2.ZERO))
		t.check(shadow.shown().size() == 1, "it casts one oval (%d)" % shadow.shown().size())
		if shadow.shown().size() == 1:
			var oval := shadow.shown()[0]
			t.check(oval.position.distance_to(traced.position) < 0.5
					and oval.size.distance_to(traced.size) < 0.5,
					"as large and where the polygon it replaces was (%s against %s)" % [oval, traced])
		t.check(shadow.casts() >= 1, "cast in the draw (%d)" % shadow.casts())
	instance.free()
	atlas.release(&"events")

## **A man drawn from a model casts the one long shadow rendered from it**, of the picture he is drawn in,
## and no oval; drawn as polygons he keeps the oval's outline (`--polygon-shadows`). A man who holds a
## passer-by, who is drawn by hand, casts their oval beside it.
func _test_a_modelled_man_casts_his_own_long_shadow(t: TestRunner) -> void:
	var row := Shipped.rows().by_id("policeman_giving_chase")
	var atlas := _atlas()
	var instance := await DrawnEvent.stand(t, row, false, atlas)
	var shadow := _shadow_of(instance)
	t.check(shadow != null and shadow.pictures() == 1 and shadow.shown().is_empty(),
			"the policeman casts one rendered shadow and no oval")
	t.check(shadow != null and String(shadow.picture()).get_file() == "policeman_"
			+ _stood(instance).get_file(), "of the picture he is drawn in")
	t.check(shadow != null and instance.shadow_outlines(Vector2.ZERO) == shadow.outlines(Vector2.ZERO),
			"which the debug view traces")
	instance.free()
	var drawer := RecordingEventDrawer.new(atlas)
	var man := HoldingMan.holding(HoldingMan.row_on(Tuning.REGION_WALL_FIRST_DAY - 1), Color.WHITE, drawer)
	t.add_child(man)
	await DrawnEvent.frames(t)
	var pair := drawer.shadow_of(man) as RecordingGroundShadow
	t.check(man.is_holding_someone() and pair != null and pair.pictures() == 1 and pair.shown().size() == 1,
			"holding a passer-by he casts his own, and they cast their oval")
	man.free()
	atlas.use_polygon_shadows(true)
	var polygons := RecordingEventDrawer.new(atlas)
	var filled := EventInstance.new()
	filled.setup(row, DrawnEvent.AT, PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).on(WorldMap.open_ground()).drawn_from(atlas) \
			.drawing_through(DrawnEvent.recording(filled, polygons)))
	t.add_child(filled)
	await DrawnEvent.frames(t)
	t.check(not polygons.filled.is_empty(), "drawn as polygons his shadow is filled")
	filled.free()
	atlas.release(&"events")

## **A man whose picture is mirrored casts the shadow of the way he goes**, as it was rendered: going west
## the robber is drawn in his picture going east, over the shadow of him going west.
func _test_a_mirrored_man_casts_a_shadow_that_is_not(t: TestRunner) -> void:
	var atlas := _atlas()
	var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("alley_robbery"), false, atlas, null,
			DrawnEvent.AT, Vector2.LEFT)
	var stood := DrawnEvent.shown(instance).filter(func(entry: Dictionary) -> bool:
			return entry.canvas == instance and entry.kind == &"stand")
	t.check(stood.size() == 1 and stood[0].picture == "illustrated/robber/stand_east" and stood[0].mirrored,
			"the robber facing west is drawn once, in his picture facing east, mirrored (%s)" % [stood])
	var shadow := _shadow_of(instance)
	t.check(shadow != null and shadow.pictures() == 1 and shadow.shown().is_empty()
			and shadow.picture() == &"illustrated/long-shadows/robber_stand_west",
			"over the one shadow rendered of him facing west, and no oval")
	t.check(shadow != null and shadow.picture_middle().x < 0.0 and shadow.picture_middle().y > 0.0,
			"which falls to the south-west")
	instance.free()
	atlas.release(&"events")

## **The thief and the policeman behind him each cast the long shadow rendered from him**, and no oval.
func _test_the_thief_and_the_policeman_cast_a_long_shadow_each(t: TestRunner) -> void:
	var atlas := _atlas()
	var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("street_chase"), false, atlas)
	var shadow := _shadow_of(instance)
	t.check(shadow != null and shadow.pictures() == 2 and shadow.shown().is_empty(),
			"the street chase casts two rendered shadows and no oval")
	t.check(shadow != null and instance.shadow_outlines(Vector2.ZERO) == shadow.outlines(Vector2.ZERO),
			"which the debug view traces")
	instance.free()
	atlas.release(&"events")

## **An event's picture copied to another canvas brings no shadow with it**: the halo traces the body, and the
## lost day's picture of what ended it (`LossCauseCopy`) stands over the shadow the event still casts. Asked
## of **every row the catalogue draws in the street** (the burnt shell is drawn on its building), so that a
## look which puts its shadow down a way of its own is asked too, lying across the street and along it, with a
## shadow node and without one. A shadow is filled (`EventDrawer.fill_shadow()`) or painted in the shadow's
## color (the crash's own picture of it). The copy is made as `LossFocus` makes it, from the halo of the
## event's lit rim. What shuts a street and never stands still (`StreetLoop`) is left out: it is silent, so it never has a halo nor ends a
## day, and its picture is numbers that only its own node turns into colors. Everything either canvas was ever drawn is read, not what it shows now: a halo draws
## inside its own `draw` signal, before the drawer counts it (`RecordingEventDrawer.shown_on()`).
func _test_a_copy_of_its_picture_puts_no_shadow_down(t: TestRunner) -> void:
	for as_polygons: bool in [false, true]:
		var named := "as polygons" if as_polygons else "with a shadow node"
		var atlas := _atlas()
		atlas.use_polygon_shadows(as_polygons)
		var events: Array[EventInstance] = []
		for row in CatalogueRows.every():
			if row.look().is_drawn_in_the_world() and row.id() != EventCatalogue.BURNT_SHELL_ID \
					and StreetLoop.drawn_as(row.picture()) == null:
				for vertical: bool in [false, true]:
					events.append(DrawnEvent.build(t, row, vertical, atlas))
		await DrawnEvent.frames(t)
		var copies: Array[LossCauseCopy] = []
		for event in events:
			event.source().rim().set_strength(EntityHalo.MAX_ALPHA, Color.WHITE)
			copies.append(LossCauseCopy.new(event.source().rim().held_halo(), DrawnEvent.AT))
			t.add_child(copies.back())
		await DrawnEvent.frames(t)
		var blank := {"the lost day's copy": [], "the halo": []}
		var shadowed := {"the lost day's copy": [], "the halo": []}
		for i in events.size():
			var drawer := DrawnEvent.drawer_of(events[i])
			var canvases := {"the lost day's copy": copies[i].get_child(0),
					"the halo": events[i].source().rim().held_halo()}
			for which: String in canvases:
				var canvas: CanvasItem = canvases[which]
				var pictures := drawer.draws.filter(func(drawn: Dictionary) -> bool:
						return drawn["canvas"] == canvas)
				var painted := pictures.any(func(drawn: Dictionary) -> bool:
						return drawn["colour"] == Palette.SHADOW)
				if pictures.is_empty():
					(blank[which] as Array).append(events[i].row_id())
				if painted or canvas in drawer.shaded():
					(shadowed[which] as Array).append(events[i].row_id())
			copies[i].free()
			events[i].free()
		for which: String in blank:
			t.check(not events.is_empty() and (blank[which] as Array).is_empty(),
					"%s: %s shows a picture of each of %d events (not of %s)"
					% [named, which, events.size(), blank[which]])
			t.check((shadowed[which] as Array).is_empty(), "%s: %s has no shadow on it (%s)"
					% [named, which, shadowed[which]])
		atlas.release(&"events")

## **What a look draws on nodes of its own keeps its shadow in play** (`SpreadLook.Slice`,
## `RoadblockLook.PostedGuard`): the slices of a barrier and a protest fill the ground under them, a roadblock's row casts
## the long shadow rendered of each of its pieces from the row's own node, and each of the two guards posted at a roadblock casts the long one rendered of him to the
## shadow node of his own node, on the shadows' layer.
func _test_what_stands_on_a_node_of_the_looks_own_keeps_its_shadow(t: TestRunner) -> void:
	var atlas := _atlas()
	for id: String in ["barricade", "protest", "roadblock"]:
		var instance := await DrawnEvent.stand(t, Shipped.rows().by_id(id), false, atlas)
		var under_slices := 0
		var under_guards := 0
		var under_the_row := 0
		for canvas in DrawnEvent.drawer_of(instance).shaded():
			var filled := DrawnEvent.drawer_of(instance).filled_on(canvas).size()
			under_slices += filled if canvas is SpreadLook.Slice else 0
		for sibling in instance.get_parent().get_children():
			if sibling is RoadblockLook.PostedGuard:
				var shadow := DrawnEvent.drawer_of(instance).shadow_of(sibling) as RecordingGroundShadow
				under_guards += shadow.pictures() if shadow != null and shadow.shown().is_empty() else 0
			elif sibling is RoadblockLook.RoadblockBand:
				var its := DrawnEvent.drawer_of(instance).shadow_of(sibling) as RecordingGroundShadow
				under_the_row += its.pictures() if its != null and its.shown().is_empty() else 0
		t.check(under_slices > 0 if id != "roadblock" else under_slices == 0 and under_the_row == 2,
				"'%s' has its shadow under its slices (%d ovals), or under each of its two pieces (%d)" % [id, under_slices, under_the_row])
		t.check(id != "roadblock" or under_guards == 2,
				"and each guard posted at it has his (%d)" % under_guards)
		instance.free()
	atlas.release(&"events")

## **The far guard walks off over his own shadow** (`RoadblockLook.FarGuard`), once the guard on her side has
## chased her, been shaken off and walks away.
func _test_the_far_guard_walks_off_over_his_shadow(t: TestRunner) -> void:
	var atlas := _atlas()
	var where := WhereSheIs.nowhere()
	var row := Shipped.rows().heated(Shipped.rows().by_id("roadblock"), EventDef.HEAT_HUNTS_LEVEL)
	var roadblock := DrawnEvent.build(t, row, false, atlas, null, DrawnEvent.AT, Vector2.RIGHT, where)
	await DrawnEvent.frames(t)
	where.tell(DrawnEvent.AT + Vector2(0.0, row.notice_within() - 10.0))
	for tick in int((row.pursuit().warns_for() + 1.0) / STEP):
		roadblock.step(STEP)
	for tick in int(10.0 / STEP):
		if roadblock.is_on_its_way_out():
			break
		where.tell(roadblock.global_position + Vector2(0.0, 300.0), Vector2.INF, null, true)
		roadblock.step(STEP)
	where.tell(where.at())
	await DrawnEvent.frames(t)
	var walking := DrawnEvent.shown(roadblock).filter(func(drawn: Dictionary) -> bool:
			return drawn["canvas"] is RoadblockLook.FarGuard)
	t.check(walking.size() == 1, "the far guard walks off on a node of his own (%d)" % walking.size())
	var shadow: RecordingGroundShadow = null
	if walking.size() == 1:
		shadow = DrawnEvent.drawer_of(roadblock).shadow_of(walking[0]["canvas"]) as RecordingGroundShadow
	t.check(shadow != null and shadow.pictures() == 1 and shadow.shown().is_empty(), "over his own long shadow")
	t.check(roadblock.shadow_outlines(Vector2.ZERO).size() == 4,
			"and the debug view traces it, his partner's and those of the barrier's two pieces (%d)"
			% roadblock.shadow_outlines(Vector2.ZERO).size())
	roadblock.free()
	atlas.release(&"events")

## **A checkpoint's guard casts the long shadow rendered of him from his own feet**, beside the booth, whose
## own long shadow stays under it.
func _test_the_guard_of_a_hut_casts_his_from_where_he_stands(t: TestRunner) -> void:
	var atlas := _atlas()
	for id: String in ["checkpoint_hut"]:
		var door := await DrawnEvent.stand(t, Shipped.rows().by_id(id), false, atlas)
		var shadow := _shadow_of(door)
		var feet := door.its_guards_feet() - door.global_position
		var his := RecordingGroundShadow.new(atlas)
		his.begin_cast()
		ModelledFigure.guard().cast_on(his, ModelledFigure.Pose.STANDING, 2, 0.0, feet)
		his.end_cast()
		t.check(shadow != null and shadow.picture() == &"illustrated/long-shadows/guard_stand_south"
				and shadow.pictures() == 2 and shadow.picture_box() == his.picture_box(),
				"'%s': the guard's long shadow starts at his feet (%s)" % [id, feet])
		his.free()
		t.check(shadow != null and EventFootprints.footprint_of(door.row()).encloses(shadow.picture_box()),
				"'%s': and all of it is in what the row can put on the screen" % id)
		t.check(shadow != null and shadow.shown().is_empty(), "'%s': with the booth's own under it and no oval" % id)
		door.raise_its_guards_hand(true)
		await DrawnEvent.frames(t)
		t.check(shadow != null and shadow.picture() == &"illustrated/long-shadows/guard_alert_south",
				"'%s': his hand raised, his shadow's is too" % id)
		door.free()
	atlas.release(&"events")

## The picture `instance` stands in on its own canvas.
func _stood(instance: EventInstance) -> String:
	for entry in DrawnEvent.shown(instance):
		if entry.canvas == instance and entry.kind == &"stand":
			return entry.picture
	return ""

## The dog walker draws two bodies, himself and the dog he leads, and so two shadows, each rendered from its
## model. One draw casts both.
func _test_a_walker_and_the_dog_he_leads_cast_a_long_shadow_each(t: TestRunner) -> void:
	var atlas := _atlas()
	var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("dog_walker"), false, atlas)
	var shadow := _shadow_of(instance)
	t.check(shadow != null and shadow.pictures() == 2 and shadow.shown().is_empty(),
			"he casts his own long shadow and the dog's, and no oval (%d)" % [0 if shadow == null else shadow.pictures()])
	instance.free()
	atlas.release(&"events")

## A drawn vehicle's shadow lies under its wheels (one rendered from a model casts its long shadow,
## `tests/test_modelled_vehicle.gd`): two ovals, one per wheel pair, which are the two
## outlines the debug view traces.
func _test_a_drawn_vehicle_casts_one_oval_per_wheel_pair(t: TestRunner) -> void:
	var atlas := _atlas()
	var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("fire_truck"), false, atlas)
	var shadow := _shadow_of(instance)
	t.check(shadow != null and shadow.shown().size() == 2,
			"a car casts an oval per wheel pair (%d)" % [0 if shadow == null else shadow.shown().size()])
	t.check(shadow != null and shadow.shown().size() == instance.shadow_outlines(Vector2.ZERO).size(),
			"the ones the debug view traces")
	instance.free()
	atlas.release(&"events")

## A barrier's shadow is a capsule or a rectangle, which no picture on the page is: it casts no oval
## and its look fills the polygon, which the debug view traces.
func _test_a_barrier_casts_no_oval_and_keeps_its_polygon(t: TestRunner) -> void:
	var atlas := _atlas()
	var instance := await DrawnEvent.stand(t, Shipped.rows().by_id("barricade"), false, atlas)
	var shadow := _shadow_of(instance)
	t.check(shadow == null or shadow.shown().is_empty(), "a barricade casts no oval")
	t.check(not instance.shadow_outlines(Vector2.ZERO).is_empty(), "but has a shadow: a polygon")
	instance.free()
	atlas.release(&"events")

## `--polygon-shadows` and a drawer with no atlas give an event no shadow node: it fills its own.
func _test_polygon_shadows_and_no_atlas_leave_an_event_no_node(t: TestRunner) -> void:
	var atlas := _atlas()
	atlas.use_polygon_shadows(true)
	var polygons := await DrawnEvent.stand(t, Shipped.rows().by_id("cat_dash"), false, atlas)
	t.check(_shadow_of(polygons) == null, "drawn as polygons an event has no shadow node")
	polygons.free()
	atlas.release(&"events")
	var bare := await DrawnEvent.stand(t, Shipped.rows().by_id("cat_dash"), false, null)
	t.check(_shadow_of(bare) == null, "and so has one drawn through a drawer with no atlas")
	bare.free()

## **`--polygon-shadows` still draws a shadow**: the figure's outline is filled through its drawer, as
## large and where its oval is cast without the switch, and with the node there is nothing to fill.
func _test_polygon_shadows_are_still_filled(t: TestRunner) -> void:
	var atlas := _atlas()
	var node_drawer := RecordingEventDrawer.new(atlas)
	var with_node := await _stand_through(t, node_drawer, atlas)
	var cast := _shadow_of(with_node)
	t.check(node_drawer.filled.is_empty(), "with a node an event fills no polygon for its oval")
	var oval := cast.shown()[0] if cast != null and not cast.shown().is_empty() else Rect2()
	with_node.free()
	atlas.use_polygon_shadows(true)
	var drawer := RecordingEventDrawer.new(atlas)
	var polygons := await _stand_through(t, drawer, atlas)
	t.check(not drawer.filled.is_empty(), "drawn as polygons an event fills its shadow")
	if not drawer.filled.is_empty():
		var last: PackedVector2Array = drawer.filled.back()
		var one: Array[PackedVector2Array] = [last]
		var box := _bounds(one)
		t.check(last.size() >= 3 and box.position.distance_to(oval.position) < 0.5
				and box.size.distance_to(oval.size) < 0.5,
				"as large and where the oval is cast (%s against %s)" % [box, oval])
	polygons.free()
	atlas.release(&"events")

## A cat dashing across open ground, drawn through `drawer`.
func _stand_through(t: TestRunner, drawer: RecordingEventDrawer, atlas: AtlasLibrary) -> EventInstance:
	var instance := EventInstance.new()
	instance.setup(Shipped.rows().by_id("cat_dash"), DrawnEvent.AT, PackedVector2Array(), Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).on(WorldMap.open_ground()).drawn_from(atlas) \
			.drawing_through(DrawnEvent.recording(instance, drawer)))
	t.add_child(instance)
	await DrawnEvent.frames(t)
	return instance

## **A figure's shadow rides the bob its draw lifts everything by**, so the oval lands where the
## polygon was filled: a cyclist stopped mid-stride casts his oval his bob above where he stands
## still (zero lift, and it would stand on the ground the polygon never did).
func _test_a_figures_oval_is_lifted_with_it(t: TestRunner) -> void:
	var atlas := _atlas()
	var def := Shipped.rows().by_id("cyclist")
	var where := WhereSheIs.nowhere()
	var instance := EventInstance.new()
	var drawer := RecordingEventDrawer.new(atlas)
	instance.setup(def, Vector2.ZERO, PackedVector2Array([Vector2.ZERO, Vector2(0.0, -600.0)]),
			Vector2.RIGHT, EventSurroundings.new().reading(Shipped.rows()).drawn_from(atlas) \
			.hearing(where).drawing_through(DrawnEvent.recording(instance, drawer)))
	t.add_child(instance)
	where.tell(Vector2(0.0, -400.0))
	var bob := 0.0
	for i in 60:
		instance.step(STEP)
		bob = -absf(sin(instance.path_travelled() * EventPictures.BOB_PER_PX)) * EventPictures.BOB_HEIGHT
		if absf(bob) > 0.8:
			break
	await DrawnEvent.frames(t)
	bob = -absf(sin(instance.path_travelled() * EventPictures.BOB_PER_PX)) * EventPictures.BOB_HEIGHT
	var shadow := _shadow_of(instance)
	t.check(shadow != null and not shadow.shown().is_empty() and absf(bob) > 0.3,
			"a cyclist on his way has a shadow and a bob to carry it (%.2f)" % bob)
	if shadow != null and not shadow.shown().is_empty():
		var traced := _bounds(instance.shadow_outlines(Vector2.ZERO))
		var lifted := shadow.shown()[0].position.y - traced.position.y
		t.check(absf(lifted - bob) < 0.2,
				"his oval stands his bob above its outline (%.2f against %.2f)" % [lifted, bob])
	instance.free()
	atlas.release(&"events")

## **A drawn vehicle's shadow never leaves the ground**: its look draws the body shadow lowered by its bob
## to meet the lift its draw adds, so the cast oval is the outline the debug view traces on every
## frame of its run, however high the body rides (zero lift, and it hangs the bob below the ground).
func _test_a_vehicles_oval_stays_on_the_ground(t: TestRunner) -> void:
	var atlas := _atlas()
	var def := Shipped.rows().by_id("fire_truck")
	var route := PackedVector2Array([Vector2.ZERO, Vector2(1200.0, 0.0)])
	var car := EventInstance.new()
	var drawer := RecordingEventDrawer.new(atlas)
	car.setup(def, Vector2.ZERO, route, Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).on(WorldMap.open_ground()).drawn_from(atlas) \
			.hearing(WhereSheIs.nowhere()).drawing_through(DrawnEvent.recording(car, drawer)))
	t.add_child(car)
	await DrawnEvent.frames(t)
	var shadow := _shadow_of(car)
	var lifted_frames := 0
	var worst := 0.0
	for i in 400:
		car.step(STEP)
		await t.get_tree().process_frame
		var bob := WheelBob.lift(car.path_travelled()) if car.gait_is_moving() else 0.0
		if absf(bob) > 0.7 and shadow != null and not shadow.shown().is_empty():
			lifted_frames += 1
			var traced := _bounds(car.shadow_outlines(Vector2.ZERO))
			worst = maxf(worst, absf(shadow.shown()[0].position.y - traced.position.y))
	t.check(shadow != null and lifted_frames > 0,
			"the engine rolled with its body lifted (%d frames)" % lifted_frames)
	t.check(worst < 0.2, "and its oval stayed on the ground (off by %.2f at worst)" % worst)
	car.free()
	atlas.release(&"events")
