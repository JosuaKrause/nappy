extends RefCounted
## M226's missing non-pursuer measurement. Run through tools/test.sh by this file's path.
## It measures the current game: M207Lead's encounters, the game's PendingWarning and
## EventInstance, and a real DangerEdge reading them. No placement bound participates in entry
## detection: drawing_parts() reads each part separately: the selected sprite frame and the
## wheels from EventPictures, the shadow polygon from the row's own parts (def.body().pieces(), then
## shape.shadow_outline()), the loose leash as this probe's own 26px rectangle, and the live
## caret from a look's mark_rect(), flashing at EventPictures.MARK_FLASHES_PER_SECOND.
## See the retained evidence README.

const STEP := 1.0 / 60.0
const LIMIT := 30.0
const IDS := ["cyclist", "loose_dog", "fire_truck", "military_convoy"]

## The day's events, holding the instances and the warnings the probe hands it. Its view is the
## manager's own (`visible_view()`), which the probe looks through from her each frame, as the
## manager's own tick does (`EventManager._look_through_the_camera()`).
class Source extends EventManager:
	var live: Array[EventInstance] = []
	var pending: Array[PendingWarning] = []

	## Overrides EventManager.instances.
	func instances() -> Array[EventInstance]:
		return live

	## Overrides EventManager.pending_warnings.
	func pending_warnings() -> Array[PendingWarning]:
		return pending

func run(t: TestRunner) -> void:
	var encounters: Array[Dictionary] = M207Lead.encounters()
	# The engine can use either road axis; the column's actual main-road lane is vertical.
	for encounter: Dictionary in encounters.duplicate():
		var row: EventDef = encounter["def"]
		if row.id() != "fire_truck":
			continue
		encounter["how"] += ", vertical"
		# Rotate the factory's (-48,150) kerb and southbound travel through a quarter turn.
		var kerb := Vector2(-150.0, -Tuning.TILE_SIZE * 1.5)
		var where := func(her: Vector2) -> Vector2:
			return PendingWarning.on_its_route(null, row, her, RoadToAStop.straight(kerb, Vector2.LEFT, 4000.0))
		var route := func(place: Vector2, _her: Vector2) -> PackedVector2Array:
			return PackedVector2Array([place, kerb])
		encounters.append(M207Lead._warned(row, "warned, on its road to the fire, horizontal",
				where, route, Vector2.RIGHT))
	print("| row | geometry | answer | badge start | created | drawn entry | badge removed | entry minus creation |")
	print("|---|---|---|---|---|---|---|---|")
	var count := 0
	for encounter: Dictionary in encounters:
		var def: EventDef = encounter["def"]
		if def.id() not in IDS or (def.id() == "military_convoy" and not encounter.get("warned", false)):
			continue
		var variants := [false, true] if def.id() == "cyclist" else [false]
		for pelican: bool in variants:
			for answer in 3:
				var row := collect(t, encounter, answer, pelican)
				print("| %s | %s | %s | %s | %s | %s | %s | %s |" % [
						"pelican" if pelican else def.id(), encounter["how"],
						["toward", "standing", "away"][answer], seconds(row.badge_start),
						seconds(row.created), seconds(row.entry), seconds(row.badge_removed),
						seconds(float(row.entry) - float(row.created)) if row.entry != INF else "never"])
				t.check(row.created != INF, "arrival collector actually creates %s" % def.id())
				count += 1
	t.check(count == 27, "both variants, both road axes and the vertical column cover 27 encounters")

static func seconds(value: float) -> String:
	return "—" if not is_finite(value) else "%.3f" % value

static func collect(t: Node, encounter: Dictionary, answer: int, pelican: bool) -> Dictionary:
	var def: EventDef = encounter["def"]
	var her: Vector2 = encounter["her"]
	var heading: Vector2 = encounter["heading"]
	var velocity: Vector2 = heading * Tuning.WALK_SPEED * [1.0, 0.0, -1.0][answer]
	var source := Source.new(Shipped.rows(), EventSurroundings.new())
	t.add_child(source)
	var where := WhereSheIs.nowhere()
	var player := Node2D.new()
	t.add_child(player)
	var edge := DangerEdge.new()
	t.add_child(edge)
	edge.size = Vector2(1280.0, 720.0)
	edge.setup(source, player)
	var viewport := t.get_viewport()
	var saved_transform := viewport.canvas_transform
	var result := {"badge_start": INF, "created": INF, "entry": INF, "badge_removed": INF}
	var clock := 0.0
	var arrive := func(place: Vector2, at: Vector2) -> bool:
		var route_of: Callable = encounter["route"]
		var route: PackedVector2Array = route_of.call(place, at)
		var instance := EventInstance.new()
		instance.setup(def, place, route, Vector2.RIGHT,
				EventSurroundings.new().reading(Shipped.rows()).hearing(where))
		instance.arrive_from_its_warning()
		if pelican:
			instance.be_drawn_as_the_pelican()
		# Created at the age the game creates a warned row at: its telegraph spent, and a pulsing
		# row's beat kept.
		instance.restore(EventSave.new(EventSpawner.age_when_warned(def), 0.0))
		source.add_child(instance)
		source.live.append(instance)
		return true
	if encounter.get("warned", false):
		var warning := PendingWarning.new(def, encounter["where"], arrive)
		if pelican:
			warning.be_logged_as_the_pelican()
		if warning.put_up(her):
			source.pending.append(warning)
	else:
		var route: PackedVector2Array = encounter["path"]
		var instance := EventInstance.new()
		instance.setup(def, route[0], route, Vector2.RIGHT,
				EventSurroundings.new().reading(Shipped.rows()).hearing(where))
		instance.restore(EventSave.new(float(encounter.get("age", 0.0)), 0.0))
		source.add_child(instance)
		source.live.append(instance)
		result.created = 0.0
	var had_badge := false
	while clock <= LIMIT:
		player.position = her
		viewport.canvas_transform = Transform2D(Vector2(2.0, 0.0), Vector2(0.0, 2.0),
				Vector2(640.0, 360.0) - her * 2.0)
		where.tell(her)
		for instance in source.live:
			if result.created == INF:
				result.created = clock
			if result.entry == INF:
				var view := Rect2(her - Tuning.VIEW_HALF_EXTENT, Tuning.VIEW_HALF_EXTENT * 2.0)
				for part in drawing_parts(instance):
					if view.intersects(Rect2(instance.position + part.position, part.size)):
						result.entry = clock
		source.visible_view().look_from(Stroller.view_centre_of(player))
		edge._measure(STEP)
		var badged := not edge.badges().announcing().is_empty()
		if badged and result.badge_start == INF:
			result.badge_start = clock
		if had_badge and not badged and result.badge_removed == INF:
			result.badge_removed = clock
		had_badge = badged
		if result.entry != INF and (result.badge_removed != INF or result.badge_start == INF):
			break
		her += velocity * STEP
		clock += STEP
		# Existing instances move first; a callback creates the new one for this frame's observation.
		where.tell(her)
		for instance in source.live:
			instance.step(STEP)
		for warning: PendingWarning in source.pending.duplicate():
			if warning.tick(STEP, her):
				source.pending.erase(warning)
	viewport.canvas_transform = saved_transform
	edge.free()
	player.free()
	source.free()
	return result

## Drawing geometry for precisely this probe's four looks. Reads the same selected frame and
## native texture size as EventLook._draw_eight_view(), and for a dog what its model's picture and shadow fill, never
## footprint_of/drawn_box.
## Texture quads include transparent padding; this is geometric entry, not pixel-alpha sampling.
## No halo is enabled in the isolated encounter. Each primitive is tested separately, so empty
## space between a tall caret and a body cannot count as an entry.
static func drawing_parts(instance: EventInstance) -> Array[Rect2]:
	var parts: Array[Rect2] = []
	var def := instance.row()
	var fake := FakeEvent.answering_as(instance)
	var look := fake.look_for(def)
	var view: String = look.select_view(instance.facing_now())
	var bob: float = look.current_bob()
	var picture := ""
	match def.picture():
		EventDef.Look.CYCLIST:
			var rider := [EventPictures.PELICAN_BY_VIEW, EventPictures.PELICAN_BY_VIEW_B] \
					if instance.is_drawn_as_a_pelican() \
					else [EventPictures.CYCLIST_BY_VIEW, EventPictures.CYCLIST_BY_VIEW_B]
			picture = rider[1 if look.gait_is_stepping() else 0][view]
		EventDef.Look.LOOSE_DOG:
			var dog := ModelledFigure.loose_dog()
			var running := ModelledFigure.Pose.RUNNING
			var sector := EightDirection.nearest(instance.facing_now())
			parts.append(dog.filled(running, sector, instance.path_travelled()))
			parts.append(dog.shadow_filled(running, sector, instance.path_travelled()))
			# The leash LooseDogLook lays along the ground it ran, EventCatalogue.LOOSE_LEAD_REACH (26px) long.
			parts.append(Rect2(-instance.facing_now() * 26.0, Vector2.ZERO).expand(Vector2.ZERO).grow(1.0))
		EventDef.Look.FIRE_ENGINE:
			picture = EventPictures.FIRE_ENGINE_BY_VIEW[view]
		EventDef.Look.ARMY_TRUCK:
			picture = EventPictures.ARMY_TRUCK_BY_VIEW[view]
		EventDef.Look.CHARGING_DOG:
			parts.append(look._modelled_box(0.0))
			parts.append(look._long_shadow_box(0.0))
		_:
			assert(false, "arrival collector has no drawing observer for this look")
	if not picture.is_empty():
		parts.append(_picture_rect(picture, bob))
	var wheels: Dictionary = EventPictures.WHEELS_BY_LOOK.get(def.picture(), {})
	if not wheels.is_empty():
		parts.append(_picture_rect(wheels[view], 0.0))
	if def.look().casts_a_shadow() and not picture.is_empty():
		for piece in def.body().pieces():
			var points: PackedVector2Array = piece.ground_shape().shadow_outline(Vector2.ZERO)
			var shadow := Rect2(points[0], Vector2.ZERO)
			for point in points:
				shadow = shadow.expand(point)
			shadow.position.y += 0.0 if not wheels.is_empty() else bob
			parts.append(shadow)
	var mark: Rect2 = look.mark_rect()
	fake.free()
	if mark.has_area() and not (instance.is_telegraphing() \
			and fmod(instance.age() * EventPictures.MARK_FLASHES_PER_SECOND, 1.0) > 0.55):
		parts.append(mark)
	return parts

static func _picture_rect(picture: String, bob: float) -> Rect2:
	var size: Vector2 = EventPictures.native_size(picture)
	return Rect2(-size.x * 0.5, -size.y + bob, size.x, size.y)
