class_name WindowRooms
extends RefCounted
## **The rooms behind the houses' windows**: the kinds there are, the rooms of each kind, and how strongly a kind
## stands in its column of windows. A room has a window or, two bays wide, two beside each other, and each window's look is
## two pictures of `CityKit`'s: the same room with its lamp on and with it off, so a window keeps its room as the light
## goes, with the power out too.
##
## **Data, with no choice in it, and no house reads it yet**: which window gets which room will be the house's to deal,
## since the deal reads the house's rolls, what stands beside a window and what its fire escape lets stand there. The
## step that builds it is docs/todo/2026-12-22-silky-badger/the-houses-deal-their-windows-from-the-rooms.md.

## What kind of room a window shows. `COVERED` is a window whose room does not tell, behind a blind, curtains or
## shutters, and `COOLED` one with a cooling machine in it.
enum Kind { KITCHEN, BATHROOM, LIVING_ROOM, BEDROOM, STUDY, COVERED, COOLED }

## What a window shows: the picture with its lamp on, and the one with it off.
class Look extends RefCounted:
	var _lit: CityKit.WindowLook
	var _dark: CityKit.WindowLook

	func _init(lit_look: CityKit.WindowLook, dark_look: CityKit.WindowLook) -> void:
		_lit = lit_look
		_dark = dark_look

	func lit() -> CityKit.WindowLook:
		return _lit

	func dark() -> CityKit.WindowLook:
		return _dark

## One room, by its windows.
class Room extends RefCounted:
	var _looks: Array[Look] = []

	func _init(looks_of_it: Array[Look]) -> void:
		_looks = looks_of_it

	## Its windows from the west, one a bay. Two of them show one room, so they stand beside each other in this order, and
	## their light goes on and off together.
	func looks() -> Array[Look]:
		return _looks

## Each kind's rooms: a room's windows from the west, each lit and dark.
const _ROOMS: Dictionary[Kind, Array] = {
	Kind.KITCHEN: [
		[[CityKit.WindowLook.LIT_KITCHEN, CityKit.WindowLook.DARK_KITCHEN]],
		[[CityKit.WindowLook.LIT_KITCHEN_TABLE, CityKit.WindowLook.DARK_KITCHEN_TABLE]],
	],
	Kind.BATHROOM: [
		[[CityKit.WindowLook.LIT_BATHROOM, CityKit.WindowLook.DARK_BATHROOM]],
		[[CityKit.WindowLook.LIT_BATHROOM_TUB, CityKit.WindowLook.DARK_BATHROOM_TUB]],
	],
	Kind.LIVING_ROOM: [
		[
			[CityKit.WindowLook.LIT_LIVING, CityKit.WindowLook.DARK_LIVING],
			[CityKit.WindowLook.LIT_LIVING_OTHER, CityKit.WindowLook.DARK_LIVING_OTHER],
		],
		[
			[CityKit.WindowLook.LIT_LOUNGE, CityKit.WindowLook.DARK_LOUNGE],
			[CityKit.WindowLook.LIT_LOUNGE_OTHER, CityKit.WindowLook.DARK_LOUNGE_OTHER],
		],
	],
	Kind.BEDROOM: [
		[
			[CityKit.WindowLook.LIT_BEDROOM_OTHER, CityKit.WindowLook.DARK_BEDROOM_OTHER],
			[CityKit.WindowLook.LIT_BEDROOM, CityKit.WindowLook.DARK_BEDROOM],
		],
		[[CityKit.WindowLook.LIT_BEDROOM_SMALL, CityKit.WindowLook.DARK_BEDROOM_SMALL]],
	],
	Kind.STUDY: [
		[[CityKit.WindowLook.LIT_STUDY, CityKit.WindowLook.DARK_STUDY]],
	],
	Kind.COVERED: [
		[[CityKit.WindowLook.LIT_BLIND, CityKit.WindowLook.DARK_BLIND]],
		[[CityKit.WindowLook.LIT_CAT, CityKit.WindowLook.DARK_CAT]],
		[[CityKit.WindowLook.LIT_DRAWN, CityKit.WindowLook.DARK_DRAWN]],
		[[CityKit.WindowLook.LIT_FLOWERS, CityKit.WindowLook.DARK_FLOWERS]],
		[[CityKit.WindowLook.LIT_SHUTTERS, CityKit.WindowLook.DARK_SHUTTERS]],
	],
	Kind.COOLED: [
		[[CityKit.WindowLook.LIT_COOLER, CityKit.WindowLook.DARK_COOLER]],
	],
}

## The same rooms in the same order, each the other way round.
const _MIRRORED: Dictionary[Kind, Array] = {
	Kind.KITCHEN: [
		[[CityKit.WindowLook.LIT_KITCHEN_MIRRORED, CityKit.WindowLook.DARK_KITCHEN_MIRRORED]],
		[[CityKit.WindowLook.LIT_KITCHEN_TABLE_MIRRORED, CityKit.WindowLook.DARK_KITCHEN_TABLE_MIRRORED]],
	],
	Kind.BATHROOM: [
		[[CityKit.WindowLook.LIT_BATHROOM_MIRRORED, CityKit.WindowLook.DARK_BATHROOM_MIRRORED]],
		[[CityKit.WindowLook.LIT_BATHROOM_TUB_MIRRORED, CityKit.WindowLook.DARK_BATHROOM_TUB_MIRRORED]],
	],
	Kind.LIVING_ROOM: [
		[
			[CityKit.WindowLook.LIT_LIVING_OTHER_MIRRORED, CityKit.WindowLook.DARK_LIVING_OTHER_MIRRORED],
			[CityKit.WindowLook.LIT_LIVING_MIRRORED, CityKit.WindowLook.DARK_LIVING_MIRRORED],
		],
		[
			[CityKit.WindowLook.LIT_LOUNGE_OTHER_MIRRORED, CityKit.WindowLook.DARK_LOUNGE_OTHER_MIRRORED],
			[CityKit.WindowLook.LIT_LOUNGE_MIRRORED, CityKit.WindowLook.DARK_LOUNGE_MIRRORED],
		],
	],
	Kind.BEDROOM: [
		[
			[CityKit.WindowLook.LIT_BEDROOM_MIRRORED, CityKit.WindowLook.DARK_BEDROOM_MIRRORED],
			[CityKit.WindowLook.LIT_BEDROOM_OTHER_MIRRORED, CityKit.WindowLook.DARK_BEDROOM_OTHER_MIRRORED],
		],
		[[CityKit.WindowLook.LIT_BEDROOM_SMALL_MIRRORED, CityKit.WindowLook.DARK_BEDROOM_SMALL_MIRRORED]],
	],
	Kind.STUDY: [
		[[CityKit.WindowLook.LIT_STUDY_MIRRORED, CityKit.WindowLook.DARK_STUDY_MIRRORED]],
	],
}

## The rooms with tall windows: a living room.
const _TALL_ROOMS: Array[Array] = [
	[
		[CityKit.WindowLook.TALL_LIT, CityKit.WindowLook.TALL_DARK],
		[CityKit.WindowLook.TALL_LIT_OTHER, CityKit.WindowLook.TALL_DARK_OTHER],
	],
]

## How likely a window shows its column's kind of room, by that kind. **The homes over each other are laid out
## alike**, and the water pipes hold a kitchen and a bathroom over the one below; a living room, a bedroom and a
## study go by the tenant (inbox #2619 in merry-alpaca). What a tenant hangs before a window goes by the window alone,
## and a machine by its column, as `CoolingMachines` deals them.
const _STAYS: Dictionary[Kind, float] = {
	Kind.KITCHEN: 0.8, Kind.BATHROOM: 0.8, Kind.LIVING_ROOM: 0.5, Kind.BEDROOM: 0.5, Kind.STUDY: 0.4,
	Kind.COVERED: 0.0, Kind.COOLED: CoolingMachines.FLOORS,
}

## Every room of a kind. **`mirrored` are the same rooms in the same order the other way round**, for the homes on the
## other side of a house's stairs; a covered window and one with a machine have no side.
static func rooms(kind: Kind, mirrored: bool) -> Array[Room]:
	return _made(_MIRRORED[kind] if mirrored and _MIRRORED.has(kind) else _ROOMS[kind])

## The rooms with tall windows, which stand on upper floors alone.
static func tall_rooms() -> Array[Room]:
	return _made(_TALL_ROOMS)

## The share of a column's windows, over each other, that show the column's kind of room, 0 to 1.
static func stays_in_its_column(kind: Kind) -> float:
	return _STAYS[kind]

static func _made(rows: Array) -> Array[Room]:
	var result: Array[Room] = []
	for row: Array in rows:
		var looks: Array[Look] = []
		for pair: Array in row:
			var lit_look: CityKit.WindowLook = pair[0]
			var dark_look: CityKit.WindowLook = pair[1]
			looks.append(Look.new(lit_look, dark_look))
		result.append(Room.new(looks))
	return result
