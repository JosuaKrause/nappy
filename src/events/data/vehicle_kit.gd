class_name VehicleKit
extends RefCounted
## **The vehicles of the events at their real size, one row a vehicle** (`all()`): its pictures, the page that holds
## them, the point its shadow is laid by, and where its doors and the person who moves in it lie on
## it. The pictures are modelled, 25 px to a metre beside her (`art/illustrated/event-vehicles/`, their long shadows in
## `art/illustrated/long-shadows/`; `docs/GRAPHICS.md`, "The vehicles at real size").
##
## **Data, with no scene and no choice**: the pictures are named and never loaded. A vehicle that stands is drawn from its
## row where its event's body names it (`BodySpec.vehicles()`), its picture in a badge or a thought too
## (`icon()`), and one that drives where its row says that the game draws it (`driving_as()`). The others wait for the step of golden-pelican's plan that brings them to real size
## (`docs/todo/2026-12-14-golden-pelican/plan.md`, section 8: J and K); until then their pages are loaded by nothing and
## the game draws what their event's look draws.
##
## **No size of the ground is written here**: `VehicleFootprint` is the one table of the vehicles' sizes.
##
## **Where a door is in a wall, when it opens and where whoever gets out stands is `VehicleDoor`'s**
## (`VehicleDoor.of()`), and the ground every vehicle covers is `VehicleFootprint`'s: a row only names
## the pictures of its door and where each lies on the vehicle's.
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

## The pictures of the ice cream truck's seller seen beside the window, and those of the arm that comes out on either side
## of the truck seen from an end.
const _SELLING: Array[String] = ["still", "blink", "looks", "holds_out", "puts_away", "digs_near", "digs_far", "lifts",
		"fills"]
const _SELLING_END_ON: Array[String] = ["still", "holds_out"]
## The pictures of the man in the sewer crew's manhole, from the first rung up to a look round.
const _WORKING: Array[String] = ["up_00", "up_01", "up_02", "up_03", "up_04", "up_05", "up_06", "up_07", "up_08",
		"up_09", "up_10", "up_11", "up_12", "still", "brings", "over", "lays", "lets_go", "grips", "pushes", "rises",
		"top", "looks_left", "looks_right"]
## Where the pictures of the cable worker and of the power worker lie on their vans', in the order of `STREET_WAYS`.
const _CABLE_CORNERS: Array[Vector2] = [Vector2(17.0, 52.0), Vector2(15.0, 133.0), Vector2(144.0, 59.0),
		Vector2(15.0, 143.0)]
const _POWER_CORNERS: Array[Vector2] = [Vector2(22.0, 47.0), Vector2(14.0, 133.0), Vector2(160.0, 50.0),
		Vector2(15.0, 138.0)]


## **One step of the round somebody at a vehicle goes through** (`worker_round()`): the word of its picture, and the
## least and the most seconds it is held.
class Beat extends RefCounted:
	var _step := ""
	var _held := Vector2.ZERO

	func _init(word: String, least: float, most: float) -> void:
		_step = word
		_held = Vector2(least, most)

	func step() -> String:
		return _step

	## The least and the most seconds it is held.
	func held() -> Vector2:
		return _held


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
var _is_drawn_driving := false
var _ground_point_on_the_shadow := Vector2.ZERO
var _canvas_margins: Dictionary = {}
var _doors: Dictionary[String, Array] = {}
var _people: Dictionary[String, Array] = {}
## The round of the person who works at it, where it is a set one (`worker_round()`).
var _round: Array[Beat] = []
## Each lamp of `VehicleLamps` it has a picture of, with the ways that show it.
var _lamps: Dictionary[StringName, Array] = {}


func _init(vehicle: String, look_of_it: EventDef.Look, page_of_it: StringName,
		headed: Array[String], margins: Dictionary, on_the_shadow: Vector2) -> void:
	_name = vehicle
	_look = look_of_it
	_page = page_of_it
	_ways = headed
	_canvas_margins = margins
	_ground_point_on_the_shadow = on_the_shadow


## The row named `vehicle`, or null where the table has none.
static func of(vehicle: StringName) -> VehicleKit:
	return _by_name.get(vehicle)


## The vehicle the game draws a car that drives and looks like `look` from, or null for a look that is drawn another way.
static func driving_as(look_of_it: EventDef.Look) -> VehicleKit:
	return _by_look_of_a_driving_one.get(look_of_it)


## The vehicles the game draws as they stand from a look of theirs, the one that stands for it first; none for a look that
## drives or is drawn another way. What stands beside a vehicle in pictures of its own is one of them.
static func standing_as(look_of_it: EventDef.Look) -> Array[VehicleKit]:
	return _every.filter(func(kit: VehicleKit) -> bool: return kit._look == look_of_it and not kit._drives)


## Every vehicle rendered from a model. The delivery row has three bodies, one of which the game picks by where it parks,
## and the burnt-out cars are four wrecks of one row.
static func all() -> Array[VehicleKit]:
	return _every


static var _every: Array[VehicleKit] = _make_all()
static var _by_name: Dictionary[StringName, VehicleKit] = _named()
static var _by_look_of_a_driving_one: Dictionary[EventDef.Look, VehicleKit] = _that_drive()


static func _named() -> Dictionary[StringName, VehicleKit]:
	var found: Dictionary[StringName, VehicleKit] = {}
	for kit in _every:
		found[StringName(kit.name())] = kit
	return found


static func _that_drive() -> Dictionary[EventDef.Look, VehicleKit]:
	var found: Dictionary[EventDef.Look, VehicleKit] = {}
	for kit in _every:
		if kit._is_drawn_driving:
			found[kit.look()] = kit
	return found


static func _make_all() -> Array[VehicleKit]:
	var delivery := EventDef.Look.DELIVERY_VAN
	var wreck := EventDef.Look.BURNT_OUT_CAR
	var unmarked := EventDef.Look.UNMARKED_VAN
	var riot := EventDef.Look.RIOT_VAN
	var repair := EventDef.Look.REPAIR_VAN
	var wrecks := &"vehicle_burnt_out_cars"
	return [
		# Its side's wheels touch the bottom row of its canvas and every other view ends two rows above its own, as the
		# crowd's car's do (`CarLook.CANVAS_BOTTOM_MARGIN`).
		VehicleKit.new("police_car", EventDef.Look.POLICE_CAR, &"vehicle_police_car",
				EIGHT_WAYS, _EIGHT_MARGINS, Vector2(50.0, 45.0))._driving()._in_the_game()._with_a_police_cars_lamps() \
				._with_front_doors(),
		VehicleKit.new("fire_truck", EventDef.Look.FIRE_ENGINE, &"vehicle_fire_truck",
				EIGHT_WAYS, _EIGHT_MARGINS, Vector2(130.0, 109.0))._driving()._in_the_game()._with_a_fire_trucks_lamps() \
				._with_men_in_front()._with_a_fire_trucks_doors(),
		VehicleKit.new("unmarked_van", unmarked, &"vehicle_unmarked_van",
				EIGHT_WAYS, _EIGHT_MARGINS, Vector2(95.0, 79.0))._driving() \
				._with_sliding_doors(Vector2(27.0, 42.0), Vector2(61.0, 42.0), Vector2(4.0, 106.0)),
		VehicleKit.new("army_truck", EventDef.Look.ARMY_TRUCK, &"vehicle_army_truck",
				EIGHT_WAYS, _EIGHT_MARGINS, Vector2(120.0, 92.0))._driving()._in_the_game(),
		VehicleKit.new("riot_van", riot, &"vehicle_riot_van",
				STREET_WAYS, _MARGINS, Vector2(104.0, 85.0)) \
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
		VehicleKit.new("ice_cream_truck", EventDef.Look.ICE_CREAM_VAN, &"vehicle_ice_cream_truck",
				STREET_WAYS, _MARGINS, Vector2(106.0, 83.0))._with_seller(),
		# The van and its work site in one picture.
		VehicleKit.new("repair_van", repair, &"vehicle_repair_van",
				STREET_WAYS, _BOTTOM_ROW, Vector2(111.0, 123.0))._with_worker(),
		# The cable crew's and the power crew's vans stand on the sewer crew's ground, each with a worker who goes
		# through a round of his own.
		VehicleKit.new("repair_van_cable", repair, &"vehicle_repair_van",
				STREET_WAYS, _BOTTOM_ROW, Vector2(111.0, 123.0))._with_a_round(_CABLE_CORNERS, _the_cable_round()),
		VehicleKit.new("repair_van_power", repair, &"vehicle_repair_van",
				STREET_WAYS, _BOTTOM_ROW, Vector2(111.0, 123.0))._with_a_round(_POWER_CORNERS, _the_power_round()),
		# The row of cones on the road beside the repair van has pictures of its own.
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


## The vehicle's name, which its pictures are named by, and its ground in `VehicleFootprint.of()`.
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


## The picture that stands for it at any size, in a badge or a thought: its side.
func icon() -> String:
	return body("east" if "east" in _ways else "west")


## Every picture it is drawn from while it stands, whoever works at it included.
func standing_pictures() -> Array[String]:
	var found: Array[String] = []
	for way in _ways:
		found.append(body(way))
		for person in people(way):
			found.append(person.picture())
	return found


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


## The round of the person who works at it, one step after another and then over again, where it is a set one: the
## cable crew's and the power crew's. Empty for every other vehicle, the seller's and the sewer crew's included, whose
## rounds are drawn anew each time (`VanCrewClock`).
func worker_round() -> Array[Beat]:
	return _round.duplicate()


## The pictures of its doors heading `way`, each door's in the order it opens, the open one last; none where it has no
## door or its door is turned away.
func doors(way: String) -> Array[Overlay]:
	var found: Array[Overlay] = []
	found.assign(_doors.get(way, []))
	return found


## The pictures of the person who moves in it, heading `way`: the ice cream truck's seller, whoever works at the
## repair van's site, or the two in the fire truck's front seats.
func people(way: String) -> Array[Overlay]:
	var found: Array[Overlay] = []
	found.assign(_people.get(way, []))
	return found


## The lamps it has pictures of, by their names in `VehicleLamps`.
func lamps() -> Array[StringName]:
	return _lamps.keys()


## Whether the lamp `named` is seen on it heading `way`.
func shows_lamp(way: String, named: StringName) -> bool:
	return _lamps.has(named) and way in _lamps[named]


## The lamp `named` while it shines, with the light round it, to be laid over `body()` on the same foot: its canvas is
## higher and wider than the body's, by the same on both sides.
func lamp(way: String, named: StringName) -> String:
	return "%s_%s" % [body(way), named]


## The bar on its roof is seen from everywhere, the two lamps in its grille from in front.
func _with_a_police_cars_lamps() -> VehicleKit:
	for named: StringName in [&"bar_1_blue", &"bar_1_white", &"bar_2_red", &"bar_2_white", &"bar_3_red", &"bar_4_red",
			&"bar_4_white", &"bar_5_blue", &"bar_5_white"]:
		_lamps[named] = EIGHT_WAYS
	for named: StringName in [&"grille_left", &"grille_right"]:
		_lamps[named] = ["south-east", "south", "south-west"]
	return self


## The lamps on its roof and at its back are seen from everywhere, the two over its headlights from in front and from the
## side.
func _with_a_fire_trucks_lamps() -> VehicleKit:
	for named: StringName in [&"lamp_1", &"lamp_2", &"lamp_3", &"lamp_4", &"lamp_5", &"lamp_6", &"lamp_7", &"lamp_8",
			&"lamp_m_left", &"lamp_m_right", &"lamp_rear_red", &"lamp_rear_blue"]:
		_lamps[named] = EIGHT_WAYS
	for named: StringName in [&"lamp_front_left", &"lamp_front_right"]:
		_lamps[named] = ["east", "south-east", "south", "south-west", "west"]
	return self


func _driving() -> VehicleKit:
	_drives = true
	return self


## The game draws it driving (`driving_as()`): a car that drives and has not this is drawn from its look's old pictures.
func _in_the_game() -> VehicleKit:
	_is_drawn_driving = true
	return self


## A van's doors: the sliding one in the side in view heading east or west, and the two at its back heading up the
## screen, one picture of both. Heading down the van hides them.
func _with_sliding_doors(east_at: Vector2, west_at: Vector2, back_at: Vector2) -> VehicleKit:
	_add_door("east", "right_side", VehicleDoor.SLIDE_PICTURES, east_at)
	_add_door("west", "left_side", VehicleDoor.SLIDE_PICTURES, west_at)
	_add_door("north", "both_back", 1, back_at)
	return self


## The police car's front doors, shut or open: the one in the side in view heading east or west, and either side's heading
## up or down the screen.
func _with_front_doors() -> VehicleKit:
	_add_door("east", "right_front", 1, Vector2(34.0, 27.0))
	_add_door("west", "left_front", 1, Vector2(27.0, 26.0))
	_add_door("south", "left_front", 1, Vector2(45.0, 37.0))
	_add_door("south", "right_front", 1, Vector2(-6.0, 28.0))
	_add_door("north", "left_front", 1, Vector2(-6.0, 28.0))
	_add_door("north", "right_front", 1, Vector2(45.0, 28.0))
	return self


## The fire truck's front doors, shut or open: the one in the side in view heading east or west, and either side's heading
## up or down the screen.
func _with_a_fire_trucks_doors() -> VehicleKit:
	_add_door("east", "right_front", 1, Vector2(158.0, 42.0))
	_add_door("west", "left_front", 1, Vector2(8.0, 42.0))
	_add_door("south", "left_front", 1, Vector2(58.0, 120.0))
	_add_door("south", "right_front", 1, Vector2(-13.0, 120.0))
	_add_door("north", "left_front", 1, Vector2(-13.0, 19.0))
	_add_door("north", "right_front", 1, Vector2(60.0, 19.0))
	return self


func _add_door(way: String, door: String, pictures: int, corner: Vector2) -> void:
	var made := doors(way)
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


## The two firefighters in the fire truck's front seats, seen from everywhere but right behind it.
func _with_men_in_front() -> VehicleKit:
	var corners: Dictionary[String, Vector2] = {"east": Vector2(161.0, 46.0), "south-east": Vector2(90.0, 66.0),
			"south": Vector2(8.0, 128.0), "south-west": Vector2(17.0, 79.0), "west": Vector2(17.0, 46.0),
			"north-west": Vector2(16.0, 37.0), "north-east": Vector2(106.0, 27.0)}
	for way in corners:
		_add_person(way, "men", corners[way], ["seated"])
	return self


func _with_worker() -> VehicleKit:
	_add_person("east", "worker", Vector2(16.0, 57.0), _WORKING)
	_add_person("west", "worker", Vector2(160.0, 70.0), _WORKING)
	_add_person("north", "worker", Vector2(13.0, 150.0), _WORKING)
	_add_person("south", "worker", Vector2(13.0, 150.0), _WORKING)
	return self


## A worker who goes through `a_round`, with a picture of every step of it, laid at `corners` (in the order of
## `STREET_WAYS`).
func _with_a_round(corners: Array[Vector2], a_round: Array[Beat]) -> VehicleKit:
	var steps: Array[String] = []
	for beat in a_round:
		if beat.step() not in steps:
			steps.append(beat.step())
	for n in STREET_WAYS.size():
		_add_person(STREET_WAYS[n], "worker", corners[n], steps)
	_round = a_round
	return self


## The cable worker brings the cable down hand over hand, four pulls, each of which turns the drum: the two pulls of a
## pair close its round, so the pictures of one follow those of the other. Then he looks round at the drum, and down the
## hole.
static func _the_cable_round() -> Array[Beat]:
	var found: Array[Beat] = []
	for pair in 2:
		for pull: Array in [[1, "feeds_08"], [9, "still"]]:
			var first: int = pull[0]
			var rests_in: String = pull[1]
			for n in range(first, first + 7):
				found.append(Beat.new("feeds_%02d" % n, 0.1, 0.1))
			found.append(Beat.new(rests_in, 0.25, 0.4))
	found.append_array([
		Beat.new("still", 0.25, 0.4), Beat.new("turns_1", 0.1, 0.1), Beat.new("turns_2", 0.1, 0.1),
		Beat.new("looks_at_drum", 1.0, 1.4), Beat.new("turns_2", 0.1, 0.1), Beat.new("turns_1", 0.1, 0.1),
		Beat.new("still", 0.3, 0.5), Beat.new("bends", 0.15, 0.15), Beat.new("looks_down", 0.9, 1.3),
		Beat.new("bends", 0.15, 0.15), Beat.new("still", 0.4, 0.6),
	] as Array[Beat])
	return found


## The power worker turns a wrench through its swing and back, twice, bends closer, turns it once more and looks over
## his shoulder.
static func _the_power_round() -> Array[Beat]:
	var turn: Array[Beat] = []
	for n in range(1, 7):
		turn.append(Beat.new("turns_%02d" % n, 0.1, 0.1))
	turn.append(Beat.new("turns_07", 0.25, 0.4))
	for n in range(6, 0, -1):
		turn.append(Beat.new("turns_%02d" % n, 0.1, 0.1))
	turn.append(Beat.new("still", 0.25, 0.4))
	var found: Array[Beat] = []
	found.append_array(turn)
	found.append_array(turn)
	found.append_array([
		Beat.new("leans_1", 0.15, 0.15), Beat.new("leans_2", 0.9, 1.3), Beat.new("leans_1", 0.15, 0.15),
		Beat.new("still", 0.3, 0.5),
	] as Array[Beat])
	found.append_array(turn)
	found.append_array([
		Beat.new("looks_right_1", 0.1, 0.1), Beat.new("looks_right_2", 0.7, 1.1), Beat.new("looks_right_1", 0.1, 0.1),
		Beat.new("still", 0.15, 0.15),
	] as Array[Beat])
	return found


func _add_person(way: String, who: String, corner: Vector2, steps: Array[String]) -> void:
	var made := people(way)
	for step in steps:
		made.append(Overlay.new("%s_%s_%s" % [body(way), who, step], corner))
	_people[way] = made
