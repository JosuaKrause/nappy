class_name EventVehicleLook
extends EventLook
## A row drawn as a vehicle: the parked vans and trucks, the cars that drive (the patrol car, the
## fire engine and the unmarked van, drawn over their own bodies on wheels that stay on the ground),
## and the stationary wrecks, the moving van and the repair van at its manhole.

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
		EventDef.Look.DELIVERY_VAN:
			# Headed along its street with the traffic beside it (`PlanBuilder.parked_heading()`), so
			# it is seen from the side, from in front or from behind. `delivery_van.svg` faces west, so
			# `side_faces_west` (see `docs/evidence/svg-vehicles-2026-09-10/README.md`).
			_draw_eight_view(EventPictures.DELIVERY_VAN_BY_VIEW, event.facing_now(), canvas, true)
		EventDef.Look.FIRE_ENGINE:
			# Drawn over its own body like the patrol car (`body_anchor()`): the body is the
			# truck's `shape`, and the shadow, which is that shape, stays under the node.
			var engine_view := select_view(event.facing_now())
			_draw_body_shadow(canvas, Vector2(0.0, -current_bob()))
			_draw_eight_view(EventPictures.FIRE_ENGINE_BY_VIEW, event.facing_now(), canvas, true,
					{}, false,
					body_anchor(engine_view))
			# The side's picture faces west, as `side_faces_west` says above.
			var shining := _shining_on(canvas)
			var lit: Array[Lit] = []
			for lamp in shining:
				var picture := EventPictures.fire_engine_lamp(lamp, engine_view)
				if not picture.is_empty():
					lit.append(Lit.new(picture, body_anchor(engine_view),
							is_mirrored() != (engine_view == "side"), shining[lamp]))
			_shine_over(canvas, lit)
		EventDef.Look.ICE_CREAM_VAN:
			# Headed along its street as `DELIVERY_VAN` above is, but `ice_cream_van.svg` is one of
			# the sources that face east, so no `side_faces_west`.
			_draw_eight_view(EventPictures.ICE_CREAM_VAN_BY_VIEW, event.facing_now(), canvas)
		EventDef.Look.LORRY:
			# `reversing_lorry`'s own facing is always exactly east or west — `AGAINST_THE_BUILDING`
			# sets it to `-pavement_inward`, which `RowGround._wants_this_side()` already refuses unless it is
			# purely horizontal — so the diagonal and front/back views this table adds are never
			# actually reachable; the row draws its side view.
			_draw_eight_view(EventPictures.LORRY_BY_VIEW, event.facing_now(), canvas)
		EventDef.Look.UNMARKED_VAN:
			# West-authored, like `delivery_van` and `fire_engine` above — see
			# `_draw_eight_view()`'s own doc comment on `side_faces_west` — and drawn over its own
			# body like the patrol car: the van drives, so its body is its `shape` and its
			# shadow, which is that shape, stays under the node.
			var van_view := select_view(event.facing_now())
			_draw_body_shadow(canvas, Vector2(0.0, -current_bob()))
			_draw_eight_view(EventPictures.UNMARKED_VAN_BY_VIEW, event.facing_now(), canvas, true,
					{}, false, body_anchor(van_view))
		EventDef.Look.RIOT_VAN:
			# West-authored, like `unmarked_van` and `army_truck` — see
			# `EventPictures.RIOT_VAN_BY_VIEW`'s own doc comment for why the side view needs the
			# `side_faces_west` override to match `facings.csv`.
			_draw_eight_view(EventPictures.RIOT_VAN_BY_VIEW, event.facing_now(), canvas, true)
		EventDef.Look.ARMY_TRUCK:
			_draw_eight_view(EventPictures.ARMY_TRUCK_BY_VIEW, event.facing_now(), canvas, true)
		EventDef.Look.MOVING_VAN:
			# `moving_van.svg` faces west, its ramp down at the east end; end on it is seen from its
			# front headed down the screen and from its ramp headed up.
			_draw_stationary_vehicle(_body.drawn_width(), canvas, true)
		EventDef.Look.BURNT_OUT_CAR:
			_draw_stationary_vehicle(_body.drawn_width(), canvas)
		EventDef.Look.REPAIR_VAN:
			# The crew its event is drawn as (`EventInstance.picture_variant()`), side on or end on
			# as every stationary vehicle is; its contact shadows are in the pictures. The side
			# pictures face west, the manhole behind the van.
			_draw_stationary_vehicle(_body.drawn_width(), canvas, true)

## A vehicle rendered from a model, on `canvas`: the body of the way it heads, lifted by the bob the
## canvas is lifted by, its wheels over it and drawn back down by as much, and its long shadow. **No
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

## The looks somebody works at: the seller at his window and the man in the manhole.
const WITH_A_CREW: Array[EventDef.Look] = [EventDef.Look.ICE_CREAM_VAN, EventDef.Look.REPAIR_VAN]

## What the person who works at it does now, a step of `VanCrewClock`; nobody for a vehicle without one.
func _crew_step() -> String:
	if _look.picture() not in WITH_A_CREW:
		return VanCrewClock.GONE
	if _crew == null:
		_crew = VanCrewClock.new(_look.picture() == EventDef.Look.ICE_CREAM_VAN, hash(event.idle_offset()))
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

## The view each way a standing vehicle heads is seen in, as `VehicleKit.canvas_margins()` names them.
const VIEW_OF_A_WAY := {"east": "side", "west": "side", "south": "front", "north": "back"}

## The way a standing vehicle's picture heads: the way it is parked, and for a wreck, which lies up and down the screen
## on every street, the one of its ends it has a picture of.
func _parked_way() -> String:
	if _body.lies() == BodySpec.Lie.ACROSS:
		return "north" if "north" in _parked_kit().headings() else "south"
	return GroundShadow.WAYS[_view_sector]

## How far along the screen from its node the middle of a vehicle lies that stands across `house`
## (`BodyStance.backs_in_over()`) with its nose at the curb; 0 for every other.
func _middle_of_a_backed_in_one(house: Rect2, way: String) -> float:
	if not house.has_area():
		return 0.0
	var half := VehicleFootprint.of(StringName(_parked_kit().name())).half_length(false)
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
	var middle := _middle_of_a_backed_in_one(house, way)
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
## oval per wheel pair of the body its wheels stand under (`_wheel_shape()`,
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
	var shape := _wheel_shape()
	if not _look.casts_a_shadow() or shape == null or not shape.casts_a_shadow():
		var none: Array[PackedVector2Array] = []
		return none
	return shape.paired_shadow_outlines(origin, _wheel_axis(), _ground_line())

## The ovals under its wheel pairs, what the shadow node draws for a vehicle that casts no long shadow.
##
## Overrides EventLook.shadow_ovals.
func shadow_ovals(origin := Vector2.ZERO) -> Array[Rect2]:
	var shape := _wheel_shape()
	if not _look.casts_a_shadow() or shape == null or not shape.casts_a_shadow():
		var none: Array[Rect2] = []
		return none
	return shape.paired_shadow_ovals(origin, _wheel_axis(), _ground_line())

## What of the shadow is no wheel oval: a vehicle whose body is a rectangle has no wheels and casts
## its ordinary outline.
##
## Overrides EventLook.shadow_polygons.
func shadow_polygons(origin := Vector2.ZERO) -> Array[PackedVector2Array]:
	var shape := _wheel_shape()
	var none: Array[PackedVector2Array] = []
	if not _look.casts_a_shadow() or shape == null or not shape.casts_a_shadow() \
			or not shadow_ovals(origin).is_empty():
		return none
	return shape.paired_shadow_outlines(origin, _wheel_axis(), _ground_line())

## The two vehicle looks whose ground shape is the scene round the vehicle rather than its own
## body, so it says nothing about where its wheels are: the night raid's riot van, whose 44px disc
## holds the officers round it, and the moving van, whose band runs along the street under its ramp
## and its boxes. Their wheels stand under a body of their own (`_wheel_shape()`), and the ground
## shape keeps what the scene needs it for.
const SCENE_SHAPED: Array[EventDef.Look] = [EventDef.Look.RIOT_VAN, EventDef.Look.MOVING_VAN]

## How far a scene-shaped vehicle's own body reaches from its centre, as a share of half the length
## its side picture is drawn: the share the other vehicles' bodies keep to their pictures (the
## delivery van's 22px under its 48px side picture, the lorry's 28 under 62, the army truck's 26
## under 60), so its wheel pairs stand `GroundShape.POINT_WHEEL_SHARE` of that from its centre, the
## riot van's 15px either side, round the tyres its 54px side picture draws 13px either side.
const SCENE_BODY_SHARE := 0.9

## The body a scene-shaped vehicle's wheels stand under, made the first time it is asked for
## (`_wheel_shape()`); null until then and for every other vehicle.
var _own_body: GroundShape = null

## The body its wheel pairs stand under: its own ground shape for every vehicle but the two whose
## ground shape is their scene (`SCENE_SHAPED`), and for those a point reaching
## `SCENE_BODY_SHARE` of half the length its side picture is drawn (`_side_length()`), the way
## the other vehicles' bodies reach, since where its wheels are is in the picture and not in the
## ground its scene takes.
func _wheel_shape() -> GroundShape:
	if _look.picture() not in SCENE_SHAPED:
		return event.ground_shape()
	if _own_body == null:
		_own_body = GroundShape.point(_side_length() * 0.5 * SCENE_BODY_SHARE)
	return _own_body

## How long a scene-shaped vehicle's side picture is drawn: a stationary vehicle's fitted to its
## body's drawn width (`_draw_stationary_vehicle()`), the riot van's at its own size
## (`_draw_eight_view()` stands every view at its native size).
func _side_length() -> float:
	var side := EventPictures.stationary_vehicle_texture(_look.picture(), true,
			event.picture_variant())
	if not side.is_empty():
		return EventPictures.stationary_vehicle_extent(side, true, _body.drawn_width()).x
	return EventPictures.native_size(EventPictures.RIOT_VAN_BY_VIEW["side"]).x

## The row of each end-on picture of the moving van its nearer tyres stand on.
## `moving_van_vertical.svg` (38 by 56, from behind): the rear tyres fill rows 30 to 43, and the
## ramp runs on to the picture's bottom row 13px below them. `moving_van_front.svg` (34 by 50, from
## the front): the front tyres fill rows 36 to 45, the canvas running on 5px below them. The nearer
## pair's ovals lie on this row (`_ground_line()`), not on the picture's bottom row.
const MOVING_VAN_END_TYRE_FOOT_ROWS := {
	EventPictures.MOVING_VAN_VERTICAL: 43.0,
	EventPictures.MOVING_VAN_FRONT: 45.0,
}

## How far below its node the nearer wheel pair stands: the picture's bottom row for every vehicle
## (`EventLook._ground_line()`), except the moving van seen end on, whose tyres stand
## `MOVING_VAN_END_TYRE_FOOT_ROWS` down its picture, that many rows above the bottom row it is stood
## on.
##
## Overrides EventLook._ground_line.
func _ground_line() -> float:
	if not _parked.is_empty():
		return VehicleFootprint.of(StringName(_parked_kit().name())).southern_reach(
				Vector2.DOWN if _body.lies() == BodySpec.Lie.ACROSS else event.facing_now())
	if _look.picture() == EventDef.Look.MOVING_VAN and not event.stands_side_on():
		var picture := _stationary_picture()
		return float(MOVING_VAN_END_TYRE_FOOT_ROWS[picture]) - EventPictures.native_size(picture).y
	return super()

## The picture a stationary vehicle is drawn in now: side on or end on by its street, in its crew,
## and from its front where it heads down the screen and has a picture of that
## (`EventPictures.stationary_vehicle_texture()`).
func _stationary_picture() -> String:
	return EventPictures.stationary_vehicle_texture(_look.picture(), event.stands_side_on(),
			event.picture_variant(), event.facing_now().y > 0.0)

## The axis its wheel pairs lie along: the way its picture faces. A stationary vehicle — the
## burnt-out car, the moving van — shows its side along an east-west street and its end along a
## north-south one (`EventInstance.stands_side_on()`, `_draw_stationary_vehicle()`); every other
## vehicle is drawn facing `facing_now()`, the heading of one that drives and the way a parked one
## was sited facing.
func _wheel_axis() -> Vector2:
	if not EventPictures.stationary_vehicle_texture(_look.picture(), true,
			event.picture_variant()).is_empty():
		return Vector2.RIGHT if event.stands_side_on() else Vector2.DOWN
	return event.facing_now()

## A stationary vehicle projected along the axis of the street it occupies, in the picture its
## event is drawn in (`EventInstance.picture_variant()`, the repair van's crew). Its side silhouette
## mirrors with its facing, `side_faces_west` naming a picture authored facing west as
## `_draw_eight_view()`'s does, so a parked van's nose points the way it is headed; an end-on
## silhouette keeps its authored proportions and orientation, from the front where the vehicle has
## a front picture and heads down the screen.
## Its shadow is the ovals `shadow_outlines()` lays under its wheel pairs, along the street it
## occupies (`_wheel_axis()`).
func _draw_stationary_vehicle(side_width: float,
		canvas: CanvasItem, side_faces_west := false) -> void:
	var picture := _stationary_picture()
	var extent := EventPictures.stationary_vehicle_extent(picture, event.stands_side_on(),
			side_width)
	_draw_body_shadow(canvas)
	_drawer.stand(canvas, picture, Vector2.ZERO, extent,
			event.stands_side_on() and _heading_is_west() != side_faces_west)
