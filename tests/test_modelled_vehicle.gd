extends RefCounted
## An event vehicle drawn from a model (`ModelledVehicle`, `EventVehicleLook._draw_modelled_vehicle()`): which of
## its pictures is stood for each of the eight ways it can head, that none is mirrored, that it stands
## on its body's southern edge, and that it casts the long shadow of its own shape from there. Asked of
## every row whose look has a model, so the next vehicle is held to the same the day it gets one. That no copy
## of it, the halo's or the lost day's, puts a shadow down is `tests/test_event_shadows.gd`'s, asked of every row.
##
## Each row's event drives along the heading asked about, a real instance stepped by hand over real
## frames and drawn through a recording drawer; the pictures' pixels are read off the baked pages.

const BakedRegions := preload("res://tests/baked_regions.gd")
const DrawnEvent := preload("res://tests/drawn_event.gd")
const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")
const RecordingGroundShadow := preload("res://tests/recording_ground_shadow.gd")
const LongShadowPoints := preload("res://tests/long_shadow_points.gd")
const STEP := 1.0 / 60.0
## The pages of the rows drawn from a model as they drive.
const PAGES: Dictionary[EventDef.Look, StringName] = {
	EventDef.Look.POLICE_CAR: &"vehicle_police_car", EventDef.Look.FIRE_ENGINE: &"vehicle_fire_truck",
	EventDef.Look.ARMY_TRUCK: &"vehicle_army_truck",
}

func run(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	for page_name: StringName in PAGES.values():
		atlas.acquire(page_name)
	var rows := _rows_with_a_model()
	t.check(not rows.is_empty(), "some row is drawn from a model")
	for def in rows:
		var page := AtlasLibrary.new().page_image(PAGES[def.picture()])
		_test_every_way_has_pictures_of_its_own(t, def)
		_test_the_picture_decides_nothing_about_her_view(t, def)
		await _test_each_heading_stands_its_own_pictures(t, def, atlas, page)
		await _test_each_heading_casts_its_own_long_shadow(t, def, atlas)
		await _test_the_shadow_stays_on_the_ground_under_a_risen_body(t, def, atlas)
		await _test_polygon_shadows_fill_its_wheel_pairs(t, def)
	for page_name: StringName in PAGES.values():
		atlas.release(page_name)

## Each row of the catalogue whose look is drawn from a model.
func _rows_with_a_model() -> Array[EventDef]:
	var rows: Array[EventDef] = []
	for def in CatalogueRows.every():
		if EventPictures.modelled_vehicle(def.picture()) != null:
			rows.append(def)
	return rows

func _heading(sector: int) -> Vector2:
	return Vector2.from_angle(deg_to_rad(sector * 45.0))

## `def`'s event on a straight route along `heading`, drawn through a recording drawer over `atlas`.
func _driving(t: TestRunner, def: EventDef, heading: Vector2, atlas: AtlasLibrary) -> EventInstance:
	var instance := EventInstance.new()
	instance.setup(def, Vector2.ZERO, PackedVector2Array([Vector2.ZERO, heading * 2000.0]), heading,
			EventSurroundings.new().reading(Shipped.rows()).on(WorldMap.open_ground()) \
			.drawn_from(atlas).hearing(WhereSheIs.nowhere()) \
			.drawing_through(DrawnEvent.recording(instance, RecordingEventDrawer.new(atlas))))
	t.add_child(instance)
	await DrawnEvent.frames(t)
	return instance

func _shadow_of(instance: EventInstance) -> RecordingGroundShadow:
	return DrawnEvent.drawer_of(instance).shadow_of(instance) as RecordingGroundShadow

## The pictures `instance` stands on its own canvas now, in order.
func _stood(instance: EventInstance) -> Array[Dictionary]:
	var stood: Array[Dictionary] = []
	for entry in DrawnEvent.drawer_of(instance).shown_on(instance):
		if entry.kind == &"stand":
			stood.append(entry)
	return stood

## How far below its node the body `def` drives on reaches along `heading`: the line its wheels
## stand on.
func _southern_edge(def: EventDef, heading: Vector2) -> float:
	if not def.drives():
		return 0.0
	return def.vehicle_ground().southern_reach(heading)

## A body, the pictures its wheels roll through on its canvas, and a shadow for each way, and no two
## ways share one, which a mirrored half would. `pictures()` lists every one but the shadows.
func _test_every_way_has_pictures_of_its_own(t: TestRunner, def: EventDef) -> void:
	var modelled := EventPictures.modelled_vehicle(def.picture())
	var table := AtlasTable.baked()
	var named := {}
	for sector in 8:
		var body := StringName(modelled.body(sector))
		named[body] = true
		named[modelled.shadow(sector)] = true
		t.check(table.group_of(body) == PAGES[def.picture()],
				"'%s' sector %d: the body is on its page" % [def.id(), sector])
		var steps := {}
		for step in RollingWheels.PICTURES:
			var wheels := StringName(modelled.wheels(sector, step * RollingWheels.STEP))
			steps[wheels] = true
			t.check(table.group_of(wheels) == PAGES[def.picture()]
					and table.native_size(body) == table.native_size(wheels),
					"'%s' sector %d: the wheels' step %d is on the same page and the body's canvas"
					% [def.id(), sector, step])
		t.check(steps.size() == (1 if sector in RollingWheels.SEEN_FROM_AN_END else RollingWheels.PICTURES),
				"'%s' sector %d rolls through %d picture(s)" % [def.id(), sector, steps.size()])
		named.merge(steps)
		t.check(table.group_of(modelled.shadow(sector)) == PAGES[def.picture()],
				"'%s' sector %d: the shadow is on the page of its pictures" % [def.id(), sector])
	# Eight bodies, eight shadows, and the wheels: one picture from each end and three from the others.
	t.check(named.size() == 36, "'%s' shares no picture between two ways (%d)" % [def.id(), named.size()])
	# And its lamps: each that a way shows, on the same page, on a canvas as much wider either side as higher.
	var lamps := {}
	var shining := {}
	# The army truck is on no call and has none.
	for tenth in 40 if VehicleLamps.of(def.picture()) else 0:
		shining.merge(VehicleLamps.of(def.picture()).shining_at((tenth + 0.5) * 0.1))
	for sector in 8:
		for named_lamp: StringName in shining:
			if not modelled.shows_lamp(sector, named_lamp):
				continue
			var lamp := StringName(modelled.lamp(sector, named_lamp))
			lamps[lamp] = true
			var grown := table.native_size(lamp) - table.native_size(StringName(modelled.body(sector)))
			t.check(table.group_of(lamp) == PAGES[def.picture()] and grown.x == 2.0 * grown.y,
					"'%s' sector %d: '%s' is on the page and lies on the body's foot" % [def.id(), sector, named_lamp])
	var sitting := 0
	for sector in 8:
		sitting += modelled.people(sector).size()
	t.check(modelled.pictures().size() == 28 + lamps.size() + sitting, "'%s' lists every one the street shows (%d)"
			% [def.id(), modelled.pictures().size()])

## The box the game asks about, for a badge going off or an investigating car stopping in her view,
## is the size the vehicle says it stands at, whatever canvas its picture is drawn on: a roof drawn
## higher is no taller a car.
func _test_the_picture_decides_nothing_about_her_view(t: TestRunner, def: EventDef) -> void:
	var modelled := EventPictures.modelled_vehicle(def.picture())
	var box := EventFootprints.box_of(def)
	t.check(box.size == modelled.standing_size() and is_zero_approx(box.end.y),
			"'%s' is taken to stand %s on its feet (%s)" % [def.id(), modelled.standing_size(), box])

## Heading along each of the eight ways it stands that way's body and then its wheels, neither
## mirrored, and the lowest ink of the two lands on its body's southern edge, so it neither hangs
## over the ground nor sinks into it.
func _test_each_heading_stands_its_own_pictures(t: TestRunner, def: EventDef, atlas: AtlasLibrary,
		page: Image) -> void:
	for sector in 8:
		var instance := await _driving(t, def, _heading(sector), atlas)
		var stood := _stood(instance)
		var way := "'%s' heading %s" % [def.id(), GroundShadow.WAYS[sector]]
		t.check(stood.size() == 2, "%s stands two pictures (%d)" % [way, stood.size()])
		if stood.size() == 2:
			t.check(str(stood[0].picture).ends_with("_" + GroundShadow.WAYS[sector]),
					"%s stands the body drawn for that way (%s)" % [way, stood[0].picture])
			t.check(str(stood[1].picture).ends_with("_" + GroundShadow.WAYS[sector] + "_wheels"),
					"%s stands that way's wheels over it (%s)" % [way, stood[1].picture])
			t.check(not stood[0].mirrored and not stood[1].mirrored, "%s mirrors neither" % way)
			var lowest := -INF
			for entry in stood:
				var rect: Rect2 = entry.rect
				var ink := BakedRegions.picture(page, StringName(str(entry.picture))).get_used_rect()
				lowest = maxf(lowest, rect.position.y + ink.end.y)
			var edge := _southern_edge(def, _heading(sector))
			t.check(absf(lowest - edge) <= 1.0, "%s touches the ground on its body's southern edge (%.1f against %.1f)"
					% [way, lowest, edge])
		instance.free()

## Each way casts its own rendered shadow: laid down by the point the render says it stands on, west
## and south of it whichever way it heads, and inside what `EventFootprints.footprint_of()` keeps out
## of her view when it arrives. The debug view traces that picture's box.
func _test_each_heading_casts_its_own_long_shadow(t: TestRunner, def: EventDef, atlas: AtlasLibrary) -> void:
	var kind := EventPictures.modelled_vehicle(def.picture()).body(0).get_file().trim_suffix("_east")
	var arrives_within := EventFootprints.footprint_of(def)
	for sector in 8:
		var instance := await _driving(t, def, _heading(sector), atlas)
		var shadow := _shadow_of(instance)
		var way := "'%s' heading %s" % [def.id(), GroundShadow.WAYS[sector]]
		t.check(str(shadow.picture()).ends_with("_" + GroundShadow.WAYS[sector]) and shadow.shown().is_empty(),
				"%s casts that way's long shadow and no oval (%s)" % [way, shadow.picture()])
		var box := shadow.picture_box()
		var stands := Vector2(0.0, _southern_edge(def, _heading(sector)))
		t.check((stands - box.position).is_equal_approx(LongShadowPoints.ground_point(kind))
				and box.size == LongShadowPoints.canvas(kind),
				"%s lays it down by the point the render wrote, %s (%s)"
				% [way, LongShadowPoints.ground_point(kind), stands - box.position])
		var dark := Rect2(stands, Vector2.ZERO)
		for at in shadow.dark_ground():
			dark = dark.expand(at)
		t.check(dark.position.x < -dark.end.x and dark.end.y > stands.y,
				"%s's shadow falls to the west and south (%s)" % [way, dark])
		t.check(arrives_within.encloses(dark), "%s's shadow is inside what arrives out of her sight (%s in %s)"
				% [way, dark, arrives_within])
		var traced := instance.shadow_outlines(Vector2.ZERO)
		t.check(traced.size() == 1 and traced[0][0].is_equal_approx(box.position),
				"%s is traced as that picture's box" % way)
		instance.free()

## Driving, the body rides up over its wheels while the wheels and the shadow stay where they are.
func _test_the_shadow_stays_on_the_ground_under_a_risen_body(t: TestRunner, def: EventDef,
		atlas: AtlasLibrary) -> void:
	if not def.drives():
		return
	var instance := await _driving(t, def, Vector2.RIGHT, atlas)
	var shadow := _shadow_of(instance)
	var at_rest := shadow.picture_box()
	var highest := 0.0
	var moved := 0.0
	var wheels_moved := 0.0
	var edge := _southern_edge(def, Vector2.RIGHT)
	for i in 120:
		instance.step(STEP)
		await t.get_tree().process_frame
		var lift := RollingWheels.lift(instance.path_travelled()) if instance.gait_is_moving() else 0.0
		var stood := _stood(instance)
		if stood.size() != 2:
			continue
		highest = minf(highest, lift)
		moved = maxf(moved, shadow.picture_box().position.distance_to(at_rest.position))
		# The canvas is lifted by the bob, so what stays on the ground is stood lower by as much.
		var wheels_foot: Vector2 = stood[1].foot
		wheels_moved = maxf(wheels_moved, absf(wheels_foot.y + lift - edge))
	t.check(highest < -0.7 * WheelBob.HEIGHT, "'%s' rode up over its wheels (%.2f)" % [def.id(), highest])
	t.check(moved < 0.01, "'%s's shadow stayed where it was (%.2f)" % [def.id(), moved])
	t.check(wheels_moved < 0.2, "and so did its wheels (%.2f)" % wheels_moved)
	instance.free()

## Where shadows are drawn as polygons there is no page to draw the long one from, and a vehicle fills
## the two ovals of its wheel pairs, as the crowd's cars do.
func _test_polygon_shadows_fill_its_wheel_pairs(t: TestRunner, def: EventDef) -> void:
	var atlas := AtlasLibrary.new()
	atlas.use_polygon_shadows(true)
	atlas.acquire(PAGES[def.picture()])
	var instance := await _driving(t, def, Vector2.RIGHT, atlas)
	t.check(_shadow_of(instance) == null, "'%s' has no shadow node as polygons" % def.id())
	t.check(DrawnEvent.drawer_of(instance).filled.size() >= 2 and _stood(instance).size() == 2,
			"'%s' fills an oval per wheel pair under its two pictures (%d)"
			% [def.id(), DrawnEvent.drawer_of(instance).filled.size()])
	t.check(instance.shadow_outlines(Vector2.ZERO).size() == 2, "and the debug view traces those")
	instance.free()
	atlas.release(PAGES[def.picture()])
