class_name EventVehicleLook
extends EventLook
## A row drawn as a vehicle: what stands on its own footprint, drawn from the pictures of its model (`VehicleKit`: the
## parked vans and trucks, the truck backed into a house, the burnt-out cars), and the cars that drive (the patrol car,
## the fire engine and the unmarked van, drawn over their own bodies on wheels that stay on the ground).

## One lamp that shines, as it is laid: its picture, its foot, whether it is mirrored and how brightly it shines.
class Lit:
	extends RefCounted
	var _picture: String
	var _foot: Vector2
	var _mirrored: bool
	var _brightness: float

	func _init(picture: String, foot: Vector2, mirrored: bool, brightness: float) -> void:
		_picture = picture
		_foot = foot
		_mirrored = mirrored
		_brightness = brightness

	func stand_on(canvas: CanvasItem, drawer: EventDrawer) -> void:
		drawer.stand(canvas, _picture, _foot, Vector2.ZERO, _mirrored, Color(1.0, 1.0, 1.0, _brightness))

## The lamps that shine, on a canvas item of their own: a child of the canvas the body is drawn on, so over the
## body, **with the material a lit street lamp's glass has** (`LampShine.laid_material()`), so dusk and a dark day
## leave a shining lamp its color while the body, its dark lenses with it, dims. It draws what it was last handed.
class Shine:
	extends Node2D
	## The name it has under its canvas, which is what it is found by.
	const NODE := ^"Shine"
	var _drawer: EventDrawer
	var _lift := Transform2D.IDENTITY
	var _lamps: Array[Lit] = []

	func _init(drawer: EventDrawer) -> void:
		_drawer = drawer
		name = "Shine"
		material = LampShine.laid_material()

	## Shows `lamps`, lifted by `bob` as the body under them is, and nothing else.
	func show_lamps(lamps: Array[Lit], bob: float) -> void:
		_lamps = lamps
		_lift = Transform2D(0.0, Vector2(0.0, bob))
		queue_redraw()

	func _draw() -> void:
		# Told to `Sprites` as well, for a mirrored lamp (`EventLook.draw()`).
		Sprites.set_base_transform(self, _lift)
		draw_set_transform_matrix(_lift)
		for lamp in _lamps:
			lamp.stand_on(self, _drawer)
		Sprites.set_base_transform(self, Transform2D.IDENTITY)

## The pictures of the model this vehicle is drawn from, null for one drawn another way.
var _modelled: ModelledVehicle
## The vehicle a parked row stands as, at its real size (`BodySpec.vehicles()`, the one its plan's place picked), or all
## it may be, picked by `EventInstance.picture_variant()`, where no plan placed it; empty for a row that does not stand on its own footprint (`BodySpec.vehicle()`).
var _parked: Array[VehicleKit] = []
## What the person who works at it does when, made the first time it is asked (`_crew_step()`); null for a vehicle nobody
## works at.
var _crew: VanCrewClock
## The lamps it flashes on a call (`EventInstance.is_on_a_call()`), null for a vehicle with none.
var _lamps: VehicleLamps

## Handed, as its event is set up, what every look is handed.
func _init(owner: EventInstance, look: LookSpec, body: BodySpec, drawer: EventDrawer,
		skip_draw: bool, drawn_view: DrawnView) -> void:
	super(owner, look, body, drawer, skip_draw, drawn_view)
	_modelled = EventPictures.modelled_vehicle(look.picture())
	for named in body.vehicles():
		_parked.append(VehicleKit.of(named))
	_lamps = VehicleLamps.of(look.picture())

## With nothing drawn of the event, its lamps go too: they stand on a canvas of their own, which would keep them.
##
## Overrides EventLook.draw.
func draw() -> void:
	if _lamps != null and _draws_nothing_now():
		_shine_over(event, [])
	super()

## Overrides EventLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	if not _parked.is_empty():
		_draw_parked_vehicle(canvas)
		return
	if _modelled != null:
		_draw_modelled_vehicle(canvas)
		return
	match _look.picture():
		EventDef.Look.UNMARKED_VAN:
			# West-authored — see
			# `_draw_eight_view()`'s own doc comment on `side_faces_west` — and drawn over its own
			# body like the patrol car: the van drives, so its body is its `shape` and its
			# shadow, which is that shape, stays under the node.
			var van_view := select_view(event.facing_now())
			_draw_body_shadow(canvas, Vector2(0.0, -current_bob()))
			_draw_eight_view(EventPictures.UNMARKED_VAN_BY_VIEW, event.facing_now(), canvas, true,
					{}, false, body_anchor(van_view))
		EventDef.Look.ARMY_TRUCK:
			_draw_eight_view(EventPictures.ARMY_TRUCK_BY_VIEW, event.facing_now(), canvas, true)

## A vehicle rendered from a model, on `canvas`: the body of the way it heads, lifted by the bob the
## canvas is lifted by with whoever sits in it, its wheels over it and drawn back down by as much, and its long shadow. **No
## picture is mirrored**: each of the eight ways has its own. What it draws stands on its ground line
## (`_ground_line()`), a car that drives over its body and any other on its node. The shadow is cast only
## where the vehicle stands in the world (`_stands_on()`), never from a copy of it, which lies over the
## shadow that is there already.
func _draw_modelled_vehicle(canvas: CanvasItem) -> void:
	var at := Vector2(0.0, _ground_line()
			+ float(_modelled.canvas_margins()[select_view(event.facing_now())]))
	var back_down := Vector2(0.0, -current_bob())
	if not _casts_a_long_shadow():
		_draw_body_shadow(canvas, back_down)
	elif _stands_on(canvas):
		_shadow.cast_picture_more(_modelled.shadow(_view_sector),
				Vector2(0.0, _ground_line()) - _modelled.ground_point_on_the_shadow())
	_drawer.stand(canvas, _modelled.body(_view_sector), at)
	var size := EventPictures.native_size(_modelled.body(_view_sector))
	for person in _modelled.people(_view_sector):
		_drawer.paint(canvas, person.picture(), Rect2(at - Vector2(size.x * 0.5, size.y) + person.at(),
				EventPictures.native_size(person.picture())))
	_drawer.stand(canvas, _modelled.wheels(_view_sector, event.path_travelled()), at + back_down)
	var shining := _shining_on(canvas)
	var lit: Array[Lit] = []
	for lamp in shining:
		if _modelled.shows_lamp(_view_sector, lamp):
			lit.append(Lit.new(_modelled.lamp(_view_sector, lamp), at, false, shining[lamp]))
	_shine_over(canvas, lit)

## Lays `lit` over what `canvas` draws of it, on the `Shine` under that canvas, made for the first lamp that
## shines there: the event's own canvas, or the lost day's copy of it.
func _shine_over(canvas: CanvasItem, lit: Array[Lit]) -> void:
	var shine := canvas.get_node_or_null(Shine.NODE) as Shine
	if shine == null:
		if lit.is_empty():
			return
		shine = Shine.new(_drawer)
		canvas.add_child(shine)
	shine.show_lamps(lit, current_bob())

## The lamps to lay over it on `canvas` now, and how brightly each shines: none while it is on no call,
## and none on the canvas its rim is traced on (`EntityHalo`), since the light round a lamp is not part
## of the vehicle's silhouette. Its copy on the lost day has them, standing as they stood.
func _shining_on(canvas: CanvasItem) -> Dictionary[StringName, float]:
	if _lamps == null or canvas is EntityHalo or not event.is_on_a_call():
		return {}
	return _lamps.shining_at(event.clock())

## Overrides EventLook._lamps_in_key.
func _lamps_in_key() -> int:
	if _lamps == null or not event.is_on_a_call():
		return 0
	return _lamps.drawing_at(event.clock())

## A vehicle rendered from a model rides the bob of its wheels with spokes (`RollingWheels.lift()`),
## which moves where the wheels take a step and nowhere between, and is back down on them the tick it
## stops; every other vehicle rides its own.
##
## Overrides EventLook.current_bob.
func current_bob() -> float:
	if _modelled == null:
		return super()
	return RollingWheels.lift(event.path_travelled(), _share_of_its_bob())

## The drawing the wheels and the bob of a vehicle rendered from a model owe together
## (`RollingWheels.drawing()`): one for each step its wheels take, and one as it stops or sets off.
##
## Overrides EventLook._step_in_key.
func _step_in_key() -> int:
	if _look.picture() in WITH_A_CREW:
		_crew_step()
		return _crew.begun()
	if _modelled == null:
		return super()
	return RollingWheels.drawing(event.path_travelled(), _share_of_its_bob())

## The looks somebody works at: the seller at his window and the repair crews at their sites.
const WITH_A_CREW: Array[EventDef.Look] = [EventDef.Look.ICE_CREAM_VAN, EventDef.Look.REPAIR_VAN]

## What the person who works at it does now, a step of `VanCrewClock`; nobody for a vehicle without one.
func _crew_step() -> String:
	if _look.picture() not in WITH_A_CREW:
		return VanCrewClock.GONE
	if _crew == null:
		var set_round: Array[VehicleKit.Beat] = []
		if not _parked.is_empty():
			set_round = _parked_kit().worker_round()
		_crew = VanCrewClock.new(_look.picture() == EventDef.Look.ICE_CREAM_VAN, hash(event.idle_offset()), set_round)
	return _crew.step_at(event.clock())

## No picture of a vehicle rendered from a model has a second frame for a stride, so the stride asks
## for no drawing between two steps of its wheels.
##
## Overrides EventLook._stride_in_key.
func _stride_in_key() -> bool:
	return _modelled == null and super()

## How much of its bob a vehicle rendered from a model rides: all of it on a tick that covered road,
## and none on one that did not.
func _share_of_its_bob() -> float:
	return 1.0 if event.gait_is_moving() else 0.0

## Whether the shadow it casts is the long one of its model: a vehicle that has a model, casts a
## shadow and draws it from the shadow page. Under `--polygon-shadows` there is no shadow node and it
## fills its wheel pairs' ovals, as a car of the crowd's does.
func _casts_a_long_shadow() -> bool:
	if not _parked.is_empty():
		return _shadow != null
	return _modelled != null and _shadow != null and _look.casts_a_shadow()

## The vehicle this one is, of those its row may stand as.
func _parked_kit() -> VehicleKit:
	return _parked[event.picture_variant() % _parked.size()]

## **The box a parked `kit`'s body picture fills where it stands** (`stance`), heading along `facing`, from its
## event's own place: what its picture for that way holds, standing where `_draw_parked_vehicle()` stands it, off the
## atlas's trimmed rect. The body alone: what `_draw_parked_vehicle()` draws beside it, the repair van's cones and the
## person who works at a vehicle, is not in the box. What the day's placement asks, so nobody is stood where it is
## drawn over him.
static func parked_picture_box(stance: BodyStance, kit: VehicleKit, facing: Vector2) -> Rect2:
	var body := stance.row().body()
	var across := body.lies() == BodySpec.Lie.ACROSS
	var way := _way_of(body, kit, EightDirection.nearest(facing))
	var line := VehicleFootprint.of(StringName(kit.name())).southern_reach(Vector2.DOWN if across else facing)
	var foot := Vector2(_middle_of_a_backed_in_one(stance.backs_in_over(), kit, way),
			line + float(kit.canvas_margins()[VIEW_OF_A_WAY[way]]))
	var table := AtlasTable.baked()
	var picture := StringName(kit.body(way))
	var corner := foot - Vector2(EventPictures.native_size(kit.body(way)).x * 0.5, EventPictures.native_size(kit.body(way)).y)
	return Rect2(corner + Vector2(table.part_at(picture)), Vector2(table.region_rect(picture).size))

## The view each way a standing vehicle heads is seen in, as `VehicleKit.canvas_margins()` names them.
const VIEW_OF_A_WAY := {"east": "side", "west": "side", "south": "front", "north": "back"}

## The way a standing vehicle's picture heads: the way it is parked, and for a wreck, which lies up and down the screen
## on every street, the one of its ends it has a picture of.
func _parked_way() -> String:
	return _way_of(_body, _parked_kit(), _view_sector)

## `_parked_way()` of a vehicle of `kit` on `body`, seen in `sector`.
static func _way_of(body: BodySpec, kit: VehicleKit, sector: int) -> String:
	if body.lies() == BodySpec.Lie.ACROSS:
		return "north" if "north" in kit.headings() else "south"
	return GroundShadow.WAYS[sector]

## How far along the screen from its node the middle of a vehicle lies that stands across `house`
## (`BodyStance.backs_in_over()`) with its nose at the curb; 0 for every other.
static func _middle_of_a_backed_in_one(house: Rect2, kit: VehicleKit, way: String) -> float:
	if not house.has_area():
		return 0.0
	var half := VehicleFootprint.of(StringName(kit.name())).half_length(false)
	return house.position.x + half if way == "west" else house.end.x - half

## A parked vehicle at real size: its one picture for the way it heads, the nearest edge of its ground on the footprint's
## own, whoever moves in it over that, and its long shadow.
func _draw_parked_vehicle(canvas: CanvasItem) -> void:
	var kit := _parked_kit()
	var way := _parked_way()
	# What lies further down the screen is drawn over the other: the row in front of a vehicle on an upper sidewalk.
	var row := _stance.row_on_the_road()
	if row.has_area() and row.get_center().y <= 0.0:
		_draw_the_row_on_the_road(canvas, row, way)
	var house := _stance.backs_in_over()
	var middle := _middle_of_a_backed_in_one(house, kit, way)
	var foot := Vector2(middle, _ground_line() + float(kit.canvas_margins()[VIEW_OF_A_WAY[way]]))
	if _shadow != null and _stands_on(canvas):
		_shadow.cast_picture_more(kit.shadow(way), Vector2(middle, _ground_line()) - kit.ground_point_on_the_shadow())
	var picture := kit.body(way)
	var size := EventPictures.native_size(picture)
	if house.has_area():
		# The house has what is behind the wall's line.
		var whole := Rect2(foot - Vector2(size.x * 0.5, size.y), size)
		var cut := whole.position.x if way == "west" else house.position.x
		var ends := house.end.x if way == "west" else whole.end.x
		_drawer.paint_band(canvas, picture, whole, Rect2(cut, whole.position.y, ends - cut, size.y))
	else:
		_drawer.stand(canvas, picture, foot)
	var corner := foot - Vector2(size.x * 0.5, size.y)
	var person := VanCrewClock.shown(kit.people(way), way, _crew_step())
	if person != null:
		_drawer.paint(canvas, person.picture(),
				Rect2(corner + person.at(), EventPictures.native_size(person.picture())))
	if row.has_area() and row.get_center().y > 0.0:
		_draw_the_row_on_the_road(canvas, row, way)

## The row that stands on the road beside it, over the ground `row`: its picture's middle is on the edge of the road
## where the street runs up, beside the vehicle's own middle where it runs across, and its last px row on the ground's
## near edge.
func _draw_the_row_on_the_road(canvas: CanvasItem, row: Rect2, way: String) -> void:
	var kit := VehicleKit.of(_body.row_on_the_road())
	var foot := Vector2(clampf(0.0, row.position.x, row.end.x), row.end.y)
	if _shadow != null and _stands_on(canvas):
		_shadow.cast_picture_more(kit.shadow(way), foot - kit.ground_point_on_the_shadow())
	_drawer.stand(canvas, kit.body(way), foot)

## A vehicle's shadow lies where its wheels meet the ground (minty-hedgehog 1; azure-koala 10): one
## oval per wheel pair of the body its wheels stand under (`event.ground_shape()`,
## `GroundShape.paired_shadow_outlines()`), laid along the way its picture faces
## (`_wheel_axis()`), the nearer pair on the picture's own ground line — the bottom of its body
## for a car drawn over its body (`_ground_line()`), its node for every other vehicle — so no
## shadow shows above a roof or behind a body with nothing under its tyres. One that casts the long
## shadow of its model is traced as the crowd's are, by the box of its picture
## (`GroundShadow.outlines()`).
##
## Overrides EventLook.shadow_outlines.
func shadow_outlines(origin := Vector2.ZERO) -> Array[PackedVector2Array]:
	if _casts_a_long_shadow():
		return _shadow.outlines(origin)
	var shape := _shape_on_its_wheels()
	if not _look.casts_a_shadow() or shape == null or not shape.casts_a_shadow():
		var none: Array[PackedVector2Array] = []
		return none
	return shape.paired_shadow_outlines(origin, _wheel_axis(), _ground_line())

## What its wheel pairs stand at the two ends of: its row's shape, and for a car at its real size, whose ground is a
## rectangle, a capsule as long and as wide as that is at its heading, as under the crowd's cars (`CarLook.shadow_ovals()`).
func _shape_on_its_wheels() -> GroundShape:
	if event.vehicle_ground() == null:
		return event.ground_shape()
	var half := event.vehicle_ground().half_extents(event.solid_axis())
	var rounding := minf(half.x, half.y)
	return GroundShape.segment(half.x - rounding, rounding)

## The ovals under its wheel pairs, what the shadow node draws for a vehicle that casts no long shadow.
##
## Overrides EventLook.shadow_ovals.
func shadow_ovals(origin := Vector2.ZERO) -> Array[Rect2]:
	var shape := _shape_on_its_wheels()
	if not _look.casts_a_shadow() or shape == null or not shape.casts_a_shadow():
		var none: Array[Rect2] = []
		return none
	return shape.paired_shadow_ovals(origin, _wheel_axis(), _ground_line())

## What of the shadow is no wheel oval: a vehicle whose body is a rectangle has no wheels and casts
## its ordinary outline.
##
## Overrides EventLook.shadow_polygons.
func shadow_polygons(origin := Vector2.ZERO) -> Array[PackedVector2Array]:
	var shape := _shape_on_its_wheels()
	var none: Array[PackedVector2Array] = []
	if not _look.casts_a_shadow() or shape == null or not shape.casts_a_shadow() \
			or not shadow_ovals(origin).is_empty():
		return none
	return shape.paired_shadow_outlines(origin, _wheel_axis(), _ground_line())

## How far below its node the nearer wheel pair stands: the near edge of its ground for a parked vehicle, the picture's
## bottom row for every other.
##
## Overrides EventLook._ground_line.
func _ground_line() -> float:
	if not _parked.is_empty():
		return VehicleFootprint.of(StringName(_parked_kit().name())).southern_reach(
				Vector2.DOWN if _body.lies() == BodySpec.Lie.ACROSS else event.facing_now())
	return super()

## The axis its wheel pairs lie along, the way its picture faces: the heading of one that drives and the way a parked one
## was sited facing.
func _wheel_axis() -> Vector2:
	return event.facing_now()
