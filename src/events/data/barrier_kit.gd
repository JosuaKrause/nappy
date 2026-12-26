class_name BarrierKit
extends RefCounted
## **What the police and the army put across a street, rendered from models**: the pieces of a roadblock (`piece()`), the
## booth of a checkpoint (`booth()`) and its boom (`boom()`), each picture with the point of its canvas that lies on the
## middle of its ground, and the same point of its long shadow. At 25 px to a metre, beside her
## (`art/illustrated/barrier-kit/`; `docs/GRAPHICS.md`, "What the police and the army put across a street").
##
## Data, with no scene: the pictures are named and never loaded.

## Whose roadblock it is (`force_on()`).
enum Force { POLICE, ARMY }

## The parts a roadblock is laid out of (`RoadblockPieces`): the upper or left sidewalk's, the far one's, the road's with
## its sign, an alley mouth's, and the road's with no sign, for the one that leaves a sidewalk free. *("there are two kinds of
## roadblocks. one that is open and one that is closing the street", inbox #1491 in silky-lemur.)*
enum Piece { SIDEWALK, SIDEWALK_BEYOND, ROAD, ALLEY, ROAD_OPEN }

## The atlas group that holds every picture here and its shadow.
const PAGE := &"barrier_kit"
const _FOLDER := "illustrated/barrier-kit/"

## The first day the roadblocks are the army's: the morning it arrives (`docs/NARRATIVE.md`). The escape comes after it.
const ARMY_FROM_DAY := 13

## Seconds each picture of a boom stands while its arm goes up or comes down.
const BOOM_STEP_SECONDS := 0.05

## Where a boom's picture on a street running across is cut in three, in px below the middle of the road: above the first cut
## stand the cabinet at the upper curb, the signal beside it and the arm that turns on it, once it is up; between the two hangs the
## lowered arm over the upper lane; below the second lie the arm's end and the fork it rests in at the lower curb.
const BOOM_CUTS: Array[float] = [-45.0, 3.0]

## The upper left corner, from the middle of the road, of what stands before the booth in a boom's picture on a street running up:
## the cabinet, the short arm and the counterweight it carries, with whatever else of the picture lies right of it and below.
const BOOM_FOOT := Vector2(63.0, -26.0)

## How far below the middle of the road that part stands, in px, where the weight's ground ends toward the viewer; and the arm
## itself, over the road and before the railings beside either booth. **The booth's guard is drawn with his booth, so this part goes
## over him wherever the two meet**, though he stands nearer: the weight ends short of him in every picture
## (`tests/test_barrier_kit.gd`).
const BOOM_FOOT_STANDS := 14.0
const BOOM_ARM_STANDS := 1.0

## Seconds a booth's door stands open for the guard who comes out of it.
const DOOR_OPEN_SECONDS := 0.7


## One picture of the kit.
class Picture extends RefCounted:
	var _named: String
	var _middle: Vector2
	var _middle_of_the_shadow: Vector2
	var _shadow_named: String

	func _init(named: String, on_the_picture: Vector2, on_the_shadow: Vector2, shadow_of := "") -> void:
		_named = _FOLDER + named
		_middle = on_the_picture
		_middle_of_the_shadow = on_the_shadow
		_shadow_named = _FOLDER + (named if shadow_of.is_empty() else shadow_of) + "_shadow"

	func picture() -> String:
		return _named

	## The same one with its lamps out, for a city with no power: a booth or a boom, whose shadow is the same.
	func without_power() -> Picture:
		var dark := Picture.new("", _middle, _middle_of_the_shadow)
		dark._named = _named + "_dark"
		dark._shadow_named = _shadow_named
		return dark

	func shadow() -> StringName:
		return StringName(_shadow_named)

	## The point of its canvas, from the top left, that lies on the middle of its ground.
	func middle() -> Vector2:
		return _middle

	## The same point of its shadow's canvas.
	func middle_of_the_shadow() -> Vector2:
		return _middle_of_the_shadow


static var _pieces: Dictionary[StringName, Picture] = {
	&"police_sidewalk_up": Picture.new("police_sidewalk_up", Vector2(42.0, 25.0), Vector2(55.0, 10.0)),
	&"police_sidewalk_beyond_up": Picture.new("police_sidewalk_beyond_up", Vector2(42.0, 25.0), Vector2(55.0, 10.0)),
	&"police_road_up": Picture.new("police_road_up", Vector2(66.0, 62.0), Vector2(79.0, 19.0)),
	&"police_road_open_up": Picture.new("police_road_open_up", Vector2(66.0, 25.0), Vector2(79.0, 10.0)),
	&"police_alley_up": Picture.new("police_alley_up", Vector2(34.0, 25.0), Vector2(47.0, 10.0)),
	&"police_sidewalk_across": Picture.new("police_sidewalk_across", Vector2(14.0, 59.0), Vector2(20.0, 38.0)),
	&"police_sidewalk_beyond_across": Picture.new("police_sidewalk_beyond_across", Vector2(14.0, 59.0), Vector2(20.0, 38.0)),
	&"police_road_across": Picture.new("police_road_across", Vector2(42.0, 85.0), Vector2(75.0, 50.0)),
	&"police_road_open_across": Picture.new("police_road_open_across", Vector2(14.0, 71.0), Vector2(21.0, 50.0)),
	&"police_alley_across": Picture.new("police_alley_across", Vector2(14.0, 55.0), Vector2(20.0, 34.0)),
	&"army_sidewalk_up": Picture.new("army_sidewalk_up", Vector2(42.0, 63.0), Vector2(78.0, 8.0)),
	&"army_road_up": Picture.new("army_road_up", Vector2(66.0, 63.0), Vector2(102.0, 8.0)),
	&"army_road_open_up": Picture.new("army_road_open_up", Vector2(66.0, 63.0), Vector2(102.0, 8.0)),
	&"army_alley_up": Picture.new("army_alley_up", Vector2(34.0, 63.0), Vector2(70.0, 8.0)),
	&"army_sidewalk_across": Picture.new("army_sidewalk_across", Vector2(12.0, 92.0), Vector2(47.0, 38.0)),
	&"army_road_across": Picture.new("army_road_across", Vector2(45.0, 104.0), Vector2(81.0, 50.0)),
	&"army_road_open_across": Picture.new("army_road_open_across", Vector2(12.0, 104.0), Vector2(47.0, 50.0)),
	&"army_alley_across": Picture.new("army_alley_across", Vector2(12.0, 88.0), Vector2(47.0, 34.0)),
}

## The booth on each of the four sidewalks, shut. The upper one and the two of a street running up show their front, and
## the lower one its back.
static var _booths: Dictionary[SidewalkFilling.Place, Picture] = {
	SidewalkFilling.Place.UPPER: Picture.new("hut_upper", Vector2(37.0, 97.0), Vector2(74.0, 35.0)),
	SidewalkFilling.Place.LOWER: Picture.new("hut_lower", Vector2(37.0, 70.0), Vector2(73.0, 35.0)),
	SidewalkFilling.Place.LEFT: Picture.new("hut_left", Vector2(42.0, 92.0), Vector2(70.0, 29.0)),
	SidewalkFilling.Place.RIGHT: Picture.new("hut_right", Vector2(42.0, 92.0), Vector2(67.0, 29.0)),
}

## The same booths with the door open. The lower one's door is on the road's side, out of sight behind it.
static var _booths_open: Dictionary[SidewalkFilling.Place, Picture] = {
	SidewalkFilling.Place.UPPER: Picture.new("hut_upper_open", Vector2(39.0, 97.0), Vector2(74.0, 35.0), "hut_upper"),
	SidewalkFilling.Place.LEFT: Picture.new("hut_left_open", Vector2(42.0, 92.0), Vector2(70.0, 29.0), "hut_left"),
	SidewalkFilling.Place.RIGHT: Picture.new("hut_right_open", Vector2(42.0, 92.0), Vector2(67.0, 29.0), "hut_right"),
}

## The boom from lowered to raised, over the road of a street running up the screen (`true`) and across it.
static var _booms: Dictionary[bool, Array] = {
	true: [
		Picture.new("boom_up_0", Vector2(75.0, 57.0), Vector2(90.0, 17.0)),
		Picture.new("boom_up_1", Vector2(75.0, 57.0), Vector2(101.0, 17.0)),
		Picture.new("boom_up_2", Vector2(75.0, 91.0), Vector2(102.0, 17.0)),
		Picture.new("boom_up_3", Vector2(75.0, 118.0), Vector2(89.0, 17.0)),
		Picture.new("boom_up_4", Vector2(75.0, 130.0), Vector2(89.0, 17.0)),
		Picture.new("boom_up_5", Vector2(75.0, 132.0), Vector2(89.0, 17.0)),
	],
	false: [
		Picture.new("boom_across_0", Vector2(20.0, 99.0), Vector2(45.0, 66.0)),
		Picture.new("boom_across_1", Vector2(20.0, 99.0), Vector2(45.0, 66.0)),
		Picture.new("boom_across_2", Vector2(20.0, 99.0), Vector2(67.0, 66.0)),
		Picture.new("boom_across_3", Vector2(20.0, 128.0), Vector2(87.0, 66.0)),
		Picture.new("boom_across_4", Vector2(20.0, 172.0), Vector2(96.0, 66.0)),
		Picture.new("boom_across_5", Vector2(20.0, 188.0), Vector2(98.0, 66.0)),
	],
}


## Whose roadblocks stand on `day`.
static func force_on(day: int) -> Force:
	return Force.ARMY if day >= ARMY_FROM_DAY else Force.POLICE


## The picture of `of_it` on a street running up the screen where `runs_up`. The army's two sidewalks have the same one.
static func piece(force: Force, of_it: Piece, runs_up: bool) -> Picture:
	var whose := "police" if force == Force.POLICE else "army"
	var part := "road"
	match of_it:
		Piece.SIDEWALK:
			part = "sidewalk"
		Piece.SIDEWALK_BEYOND:
			part = "sidewalk_beyond" if force == Force.POLICE else "sidewalk"
		Piece.ALLEY:
			part = "alley"
		Piece.ROAD_OPEN:
			part = "road_open"
	return _pieces[StringName("%s_%s_%s" % [whose, part, "up" if runs_up else "across"])]


## The booth on `place`, its door open where it is and shows, its lamps lit where there is power.
static func booth(place: SidewalkFilling.Place, open := false, powered := true) -> Picture:
	var its := _booths_open[place] if open and _booths_open.has(place) else _booths[place]
	return its if powered else its.without_power()


## How many pictures a boom's arm takes from lowered (0) to raised (the last).
static func boom_steps() -> int:
	return _booms[true].size()


## The boom at `step`, over the road of a street running up the screen where `runs_up`, its lamps lit where there is power.
static func boom(runs_up: bool, step: int, powered := true) -> Picture:
	var its: Picture = _booms[runs_up][step]
	return its if powered else its.without_power()


## Every picture a row drawn as `look` can show, whichever force's it is; empty for a look that is drawn another way.
static func drawn_as(look: EventDef.Look) -> Array[Picture]:
	var found: Array[Picture] = []
	match look:
		EventDef.Look.ROADBLOCK, EventDef.Look.CLOSING_ROADBLOCK:
			found.assign(_pieces.values())
		EventDef.Look.CHECKPOINT_HUT:
			found.assign(_booths.values() + _booths_open.values())
			found.append_array(_unpowered(found))
		EventDef.Look.CHECKPOINT_GATE:
			found.assign(_booms[true] + _booms[false])
			found.append_array(_unpowered(found))
	return found


static func _unpowered(lit: Array[Picture]) -> Array[Picture]:
	var dark: Array[Picture] = []
	for its in lit:
		dark.append(its.without_power())
	return dark


## The picture that stands for a row drawn as `look` at any size, in a thought or a badge, for a roadblock of `force`: the
## open one is told by a sidewalk's barrier and the closing one by the road's with its sign.
static func icon(look: EventDef.Look, force := Force.POLICE) -> String:
	match look:
		EventDef.Look.ROADBLOCK:
			return piece(force, Piece.SIDEWALK, true).picture()
		EventDef.Look.CLOSING_ROADBLOCK:
			return piece(force, Piece.ROAD, true).picture()
		EventDef.Look.CHECKPOINT_HUT:
			return _booths[SidewalkFilling.Place.UPPER].picture()
		EventDef.Look.CHECKPOINT_GATE:
			return boom(true, 0).picture()
	return ""
