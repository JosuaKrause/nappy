class_name VehicleKit
extends RefCounted
## **The vehicles of the events at their real size, one row a vehicle** (`all()`): its pictures, the page that holds
## them, the point its shadow is laid by, and where its doors and the person who moves in it lie on
## it. The pictures are modelled, 25 px to a metre beside her (`art/illustrated/event-vehicles/`, their long shadows in
## `art/illustrated/long-shadows/`; `docs/GRAPHICS.md`, "The vehicles at real size").
##
## **Data, with no scene and no choice**: the pictures are named and never loaded. A row is drawn once the step of
## golden-pelican's plan that brings its vehicle to real size takes it (`docs/todo/2026-12-14-golden-pelican/plan.md`,
## section 8: I, J and K); until then its page is loaded by nothing and the game draws what its event's look draws.
##
## **A row is what `ModelledVehicle` is made from** (`name()`, `canvas_margins()`, `ground_point_on_the_shadow()`,
## `stands_as()`), and both name a body, its wheels and its shadow by this class (`body_picture()`, `wheels_picture()`,
## `shadow_picture()`).
##
## **`EventPictures.MODELLED_VEHICLES` is the other table of the same kind, and the two become one**: it holds the police
## car alone, the vehicle drawn from a model. The step that installs the vehicles that drive (J of golden-pelican's plan)
## moves the police car into this table as a row, `EventPictures.modelled_vehicle()` builds from the rows, and
## `MODELLED_VEHICLES` goes.
##
## **No size of the ground is written here.** The plan asks for one table of the vehicles' sizes (golden-pelican's plan,
## section 4.1), which the step that brings it fills from the models' measures (`tools/decisions.sh golden-pelican`).
##
## **Where a door is in a wall, when it opens and where whoever gets out stands is `VehicleDoor`'s**
## (`VehicleDoor.of()`): a row only names the pictures of its door and where each lies on the vehicle's.
##
## The pictures' own numbers lie beside them (`<name>_places.json`, and `long-shadows/shadows.json`), and the suite
## holds this table to them.

## The eight ways a vehicle can head, in the order of `EightDirection`'s sectors, and the four of them a street takes
## one that only parks.
const EIGHT_WAYS: Array[String] = ["east", "south-east", "south", "south-west", "west", "north-west", "north",
		"north-east"]
const STREET_WAYS: Array[String] = ["east", "south", "west", "north"]

const _FOLDER := "illustrated/event-vehicles/"
const _SHADOWS := "illustrated/long-shadows/"

## The empty rows under what is drawn, by the view a heading is seen in: a van or truck seen from the side stands on its
## canvas's bottom row and from every other view two above it. The repair van and its cones stand on the bottom row
## whichever way they head.
const _MARGINS: Dictionary = {"side": 0.0, "front": 2.0, "back": 2.0}
const _EIGHT_MARGINS: Dictionary = {"side": 0.0, "front": 2.0, "back": 2.0, "front_diagonal": 2.0,
		"back_diagonal": 2.0}
const _BOTTOM_ROW: Dictionary = {"side": 0.0, "front": 0.0, "back": 0.0}

## **How big the game takes each to be, seen from the side**, by name (`ModelledVehicle.standing_size()`): the box it is
## in her view by, its length by the side of its body without the roof the picture shows over it, in whole px.
const _STANDS_AS: Dictionary[String, Vector2] = {
	"unmarked_van": Vector2(138.0, 44.0),
	"army_truck": Vector2(172.0, 55.0),
	"riot_van": Vector2(148.0, 53.0),
	"delivery_van": Vector2(142.0, 48.0),
	"boxy_truck": Vector2(148.0, 61.0),
	"mail_truck": Vector2(158.0, 54.0),
	"moving_van": Vector2(220.0, 59.0),
	"ice_cream_truck": Vector2(145.0, 55.0),
	"repair_van": Vector2(196.0, 57.0),
	"repair_van_cones": Vector2(192.0, 13.0),
	"backing_truck": Vector2(176.0, 63.0),
	"burnt_out_car_shut": Vector2(89.0, 27.0),
	"burnt_out_car_hood": Vector2(89.0, 27.0),
	"burnt_out_car_trunk": Vector2(89.0, 27.0),
	"burnt_out_car_rusted": Vector2(89.0, 27.0),
}

## The pictures of the ice cream truck's seller seen beside the window, and those of the arm that comes out on either side
## of the truck seen from an end.
const _SELLING: Array[String] = ["still", "blink", "looks", "holds_out", "puts_away", "digs_near", "digs_far", "lifts",
		"fills"]
const _SELLING_END_ON: Array[String] = ["still", "holds_out"]
## The pictures of the man in the sewer crew's manhole, from the first rung up to a look round.
const _WORKING: Array[String] = ["up_00", "up_01", "up_02", "up_03", "up_04", "up_05", "up_06", "up_07", "up_08",
		"up_09", "up_10", "up_11", "up_12", "still", "brings", "over", "lays", "lets_go", "grips", "pushes", "rises",
		"top", "looks_left", "looks_right"]


## **A small picture laid on a vehicle's**: a door open or on its way, or the person who moves in it at one step.
class Overlay extends RefCounted:
	var _picture := ""
	var _at := Vector2.ZERO

	func _init(named: String, corner: Vector2) -> void:
		_picture = named
		_at = corner

	func picture() -> String:
		return _picture

	## Where its top left corner lies, counted from the top left corner of the vehicle's picture of the same way.
	func at() -> Vector2:
		return _at


var _name := ""
var _look := EventDef.Look.NONE
var _page := &""
var _ways: Array[String] = []
var _drives := false
var _ground_point_on_the_shadow := Vector2.ZERO
var _canvas_margins: Dictionary = {}
var _doors: Dictionary[String, Array] = {}
var _people: Dictionary[String, Array] = {}


func _init(vehicle: String, look_of_it: EventDef.Look, page_of_it: StringName,
		headed: Array[String], margins: Dictionary, on_the_shadow: Vector2) -> void:
	_name = vehicle
	_look = look_of_it
	_page = page_of_it
	_ways = headed
	_canvas_margins = margins
	_ground_point_on_the_shadow = on_the_shadow


## Every vehicle whose pictures stand in the game's pages at real size. The delivery row has three bodies, one of which
## the game picks by where it parks, and the burnt-out cars are four wrecks of one row.
static func all() -> Array[VehicleKit]:
	var delivery := EventDef.Look.DELIVERY_VAN
	var wreck := EventDef.Look.BURNT_OUT_CAR
	var unmarked := EventDef.Look.UNMARKED_VAN
	var riot := EventDef.Look.RIOT_VAN
	var repair := EventDef.Look.REPAIR_VAN
	var wrecks := &"vehicle_burnt_out_cars"
	return [
		VehicleKit.new("unmarked_van", unmarked, &"vehicle_unmarked_van", EIGHT_WAYS, _EIGHT_MARGINS, Vector2(95.0, 79.0))._driving() \
				._with_sliding_doors(Vector2(27.0, 42.0), Vector2(61.0, 42.0), Vector2(4.0, 106.0)),
		VehicleKit.new("army_truck", EventDef.Look.ARMY_TRUCK, &"vehicle_army_truck",
				EIGHT_WAYS, _EIGHT_MARGINS, Vector2(120.0, 92.0))._driving(),
		VehicleKit.new("riot_van", riot, &"vehicle_riot_van", STREET_WAYS, _MARGINS, Vector2(104.0, 85.0)) \
				._with_sliding_doors(Vector2(38.0, 42.0), Vector2(62.0, 42.0), Vector2(0.0, 110.0)),
		VehicleKit.new("delivery_van", delivery, &"vehicle_delivery_and_moving",
				STREET_WAYS, _MARGINS, Vector2(100.0, 85.0)),
		VehicleKit.new("boxy_truck", delivery, &"vehicle_delivery_and_moving",
				STREET_WAYS, _MARGINS, Vector2(112.0, 85.0)),
		VehicleKit.new("mail_truck", delivery, &"vehicle_delivery_and_moving",
				STREET_WAYS, _MARGINS, Vector2(112.0, 91.0)),
		# The moving van's ground is the van's with its ramp down.
		VehicleKit.new("moving_van", EventDef.Look.MOVING_VAN, &"vehicle_delivery_and_moving",
				STREET_WAYS, _MARGINS, Vector2(125.0, 138.0)),
		VehicleKit.new("ice_cream_truck", EventDef.Look.ICE_CREAM_VAN, &"vehicle_ice_cream_truck", STREET_WAYS, _MARGINS, Vector2(106.0, 83.0))._with_seller(),
		# The van and its work site in one picture.
		VehicleKit.new("repair_van", repair, &"vehicle_repair_van",
				STREET_WAYS, _BOTTOM_ROW, Vector2(111.0, 123.0))._with_worker(),
		# The row of cones on the road beside the repair van: how far it reaches along the curb and out from it.
		VehicleKit.new("repair_van_cones", repair, &"vehicle_repair_van",
				STREET_WAYS, _BOTTOM_ROW, Vector2(102.0, 124.0)),
		# It backs across a sidewalk east or west into the building that takes its tail.
		VehicleKit.new("backing_truck", EventDef.Look.LORRY, &"vehicle_backing_truck",
				["east", "west"], _MARGINS, Vector2(129.0, 100.0)),
		# Each wreck has its side and one of its ends.
		VehicleKit.new("burnt_out_car_shut", wreck, wrecks, ["east", "north"],
				{"side": 1.0, "back": 9.0}, Vector2(52.0, 61.0)),
		VehicleKit.new("burnt_out_car_hood", wreck, wrecks, ["east", "south"],
				{"side": 0.0, "front": 8.0}, Vector2(52.0, 61.0)),
		VehicleKit.new("burnt_out_car_trunk", wreck, wrecks, ["west", "north"],
				{"side": 1.0, "back": 10.0}, Vector2(52.0, 61.0)),
		VehicleKit.new("burnt_out_car_rusted", wreck, wrecks, ["west", "south"],
				{"side": 4.0, "front": 7.0}, Vector2(52.0, 61.0)),
	]


## The vehicle's name, which its pictures are named by.
func name() -> String:
	return _name


## The look of the row that is drawn with it.
func look() -> EventDef.Look:
	return _look


## The atlas group that holds its pictures and its shadows.
func page() -> StringName:
	return _page


## Whether it drives, its body and its wheels apart, or only stands, in one picture.
func drives() -> bool:
	return _drives


## The ways it has pictures for, as words of `EIGHT_WAYS`.
func headings() -> Array[String]:
	return _ways


## The box it is taken to be in her view by, seen from the side.
func stands_as() -> Vector2:
	return _STANDS_AS[_name]


## The body of the vehicle named `vehicle` heading `way`, or the whole of one that only stands.
static func body_picture(vehicle: String, way: String) -> String:
	return _FOLDER + vehicle + "_" + way


## The wheels of a vehicle that drives, on the body's canvas, heading along `sector` (`EightDirection`) once it has
## covered `travelled` px of road (`RollingWheels.picture()`).
static func wheels_picture(vehicle: String, sector: int, travelled: float) -> String:
	return RollingWheels.picture(body_picture(vehicle, EIGHT_WAYS[sector]) + "_wheels", sector, travelled)


## The long shadow of the vehicle named `vehicle` heading `way`.
static func shadow_picture(vehicle: String, way: String) -> StringName:
	return StringName(_SHADOWS + vehicle + "_" + way)


## Its picture heading `way`: the body of one that drives, the whole of one that stands.
func body(way: String) -> String:
	return body_picture(_name, way)


## The wheels under `body()` of one that drives, once it has covered `travelled` px of road (`RollingWheels.picture()`);
## nothing for one that stands, whose wheels are in its picture.
func wheels(way: String, travelled: float) -> String:
	if not _drives:
		return ""
	return wheels_picture(_name, EIGHT_WAYS.find(way), travelled)


## The long shadow it casts heading `way`.
func shadow(way: String) -> StringName:
	return shadow_picture(_name, way)


## The point of `shadow()`'s canvas that lies on the middle of the vehicle's ground line.
func ground_point_on_the_shadow() -> Vector2:
	return _ground_point_on_the_shadow


## The empty rows below what each view draws, by view, as `ModelledVehicle` takes them.
func canvas_margins() -> Dictionary:
	return _canvas_margins


## The pictures of its doors heading `way`, each door's in the order it opens, the open one last; none where it has no
## door or its door is turned away.
func doors(way: String) -> Array[Overlay]:
	var found: Array[Overlay] = []
	found.assign(_doors.get(way, []))
	return found


## The pictures of the person who moves in it, heading `way`: the ice cream truck's seller, or the man in the repair van's
## manhole.
func people(way: String) -> Array[Overlay]:
	var found: Array[Overlay] = []
	found.assign(_people.get(way, []))
	return found


func _driving() -> VehicleKit:
	_drives = true
	return self


## A van's doors: the sliding one in the side in view heading east or west, and the two at its back heading up the
## screen, one picture of both. Heading down the van hides them.
func _with_sliding_doors(east_at: Vector2, west_at: Vector2, back_at: Vector2) -> VehicleKit:
	_add_door("east", "right_side", VehicleDoor.SLIDE_PICTURES, east_at)
	_add_door("west", "left_side", VehicleDoor.SLIDE_PICTURES, west_at)
	_add_door("north", "both_back", 1, back_at)
	return self


func _add_door(way: String, door: String, pictures: int, corner: Vector2) -> void:
	var made: Array[Overlay] = []
	for n in pictures:
		made.append(Overlay.new("%s_door_%s_%d" % [body(way), door, n + 1], corner))
	_doors[way] = made


func _with_seller() -> VehicleKit:
	_add_person("east", "seller", Vector2(39.0, 49.0), _SELLING)
	_add_person("west", "seller", Vector2(86.0, 49.0), _SELLING)
	_add_person("south", "seller_left", Vector2(-5.0, 54.0), _SELLING_END_ON)
	_add_person("south", "seller_right", Vector2(60.0, 54.0), _SELLING_END_ON)
	_add_person("north", "seller_left", Vector2(-5.0, 82.0), _SELLING_END_ON)
	_add_person("north", "seller_right", Vector2(60.0, 82.0), _SELLING_END_ON)
	return self


func _with_worker() -> VehicleKit:
	_add_person("east", "worker", Vector2(16.0, 57.0), _WORKING)
	_add_person("west", "worker", Vector2(160.0, 70.0), _WORKING)
	_add_person("north", "worker", Vector2(13.0, 150.0), _WORKING)
	_add_person("south", "worker", Vector2(13.0, 150.0), _WORKING)
	return self


func _add_person(way: String, who: String, corner: Vector2, steps: Array[String]) -> void:
	var made := people(way)
	for step in steps:
		made.append(Overlay.new("%s_%s_%s" % [body(way), who, step], corner))
	_people[way] = made
