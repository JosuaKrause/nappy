class_name WindowRooms
extends RefCounted
## **The rooms behind the houses' windows**: the kinds there are, the rooms of each kind, and how strongly a kind
## stands in its column of windows. Each kind is one modelled room, seen from other places of its walls: a room here is
## that one with its windows where they are, one or, two bays wide, two beside each other. Each window's look is two
## pictures of `CityKit`'s: the same room with its lamp on and with it off, so a window keeps its room as the light goes,
## with the power out too.
##
## **Data, with no choice in it, and no house reads it yet**: which window gets which room will be the house's to deal,
## since the deal reads the house's rolls, what stands beside a window and what its fire escape lets stand there. The
## step that builds it is docs/todo/2026-12-22-silky-badger/the-houses-deal-their-windows-from-the-rooms.md.

## What kind of room a window shows. `COVERED` is a window whose room does not tell, behind a blind, curtains or
## shutters, and `COOLED` one with a cooling machine in it.
enum Kind { KITCHEN, BATHROOM, LIVING_ROOM, BEDROOM, COVERED, COOLED }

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
		[[CityKit.WindowLook.LIT_KITCHEN_DOOR, CityKit.WindowLook.DARK_KITCHEN_DOOR]],
		[[CityKit.WindowLook.LIT_KITCHEN_TABLE, CityKit.WindowLook.DARK_KITCHEN_TABLE]],
		[[CityKit.WindowLook.LIT_KITCHEN_REFRIGERATOR, CityKit.WindowLook.DARK_KITCHEN_REFRIGERATOR]],
		[[CityKit.WindowLook.LIT_KITCHEN_STOVE, CityKit.WindowLook.DARK_KITCHEN_STOVE]],
	],
	Kind.BATHROOM: [
		[[CityKit.WindowLook.LIT_BATHROOM_DOOR, CityKit.WindowLook.DARK_BATHROOM_DOOR]],
		[[CityKit.WindowLook.LIT_BATHROOM_TOWELS, CityKit.WindowLook.DARK_BATHROOM_TOWELS]],
		[[CityKit.WindowLook.LIT_BATHROOM_SINK, CityKit.WindowLook.DARK_BATHROOM_SINK]],
	],
	Kind.LIVING_ROOM: [
		[
			[CityKit.WindowLook.LIT_LIVING_SOFA, CityKit.WindowLook.DARK_LIVING_SOFA],
			[CityKit.WindowLook.LIT_LIVING_DOOR, CityKit.WindowLook.DARK_LIVING_DOOR],
		],
		[
			[CityKit.WindowLook.LIT_LIVING_SHELVES, CityKit.WindowLook.DARK_LIVING_SHELVES],
			[CityKit.WindowLook.LIT_LIVING_CHEST, CityKit.WindowLook.DARK_LIVING_CHEST],
		],
	],
	Kind.BEDROOM: [
		[
			[CityKit.WindowLook.LIT_BEDROOM_DRAWERS, CityKit.WindowLook.DARK_BEDROOM_DRAWERS],
			[CityKit.WindowLook.LIT_BEDROOM_BED, CityKit.WindowLook.DARK_BEDROOM_BED],
		],
		[
			[CityKit.WindowLook.LIT_BEDROOM_MIRROR, CityKit.WindowLook.DARK_BEDROOM_MIRROR],
			[CityKit.WindowLook.LIT_BEDROOM_PILLOWS, CityKit.WindowLook.DARK_BEDROOM_PILLOWS],
		],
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
		[[CityKit.WindowLook.LIT_KITCHEN_DOOR_MIRRORED, CityKit.WindowLook.DARK_KITCHEN_DOOR_MIRRORED]],
		[[CityKit.WindowLook.LIT_KITCHEN_TABLE_MIRRORED, CityKit.WindowLook.DARK_KITCHEN_TABLE_MIRRORED]],
		[[CityKit.WindowLook.LIT_KITCHEN_REFRIGERATOR_MIRRORED, CityKit.WindowLook.DARK_KITCHEN_REFRIGERATOR_MIRRORED]],
		[[CityKit.WindowLook.LIT_KITCHEN_STOVE_MIRRORED, CityKit.WindowLook.DARK_KITCHEN_STOVE_MIRRORED]],
	],
	Kind.BATHROOM: [
		[[CityKit.WindowLook.LIT_BATHROOM_DOOR_MIRRORED, CityKit.WindowLook.DARK_BATHROOM_DOOR_MIRRORED]],
		[[CityKit.WindowLook.LIT_BATHROOM_TOWELS_MIRRORED, CityKit.WindowLook.DARK_BATHROOM_TOWELS_MIRRORED]],
		[[CityKit.WindowLook.LIT_BATHROOM_SINK_MIRRORED, CityKit.WindowLook.DARK_BATHROOM_SINK_MIRRORED]],
	],
	Kind.LIVING_ROOM: [
		[
			[CityKit.WindowLook.LIT_LIVING_DOOR_MIRRORED, CityKit.WindowLook.DARK_LIVING_DOOR_MIRRORED],
			[CityKit.WindowLook.LIT_LIVING_SOFA_MIRRORED, CityKit.WindowLook.DARK_LIVING_SOFA_MIRRORED],
		],
		[
			[CityKit.WindowLook.LIT_LIVING_CHEST_MIRRORED, CityKit.WindowLook.DARK_LIVING_CHEST_MIRRORED],
			[CityKit.WindowLook.LIT_LIVING_SHELVES_MIRRORED, CityKit.WindowLook.DARK_LIVING_SHELVES_MIRRORED],
		],
	],
	Kind.BEDROOM: [
		[
			[CityKit.WindowLook.LIT_BEDROOM_BED_MIRRORED, CityKit.WindowLook.DARK_BEDROOM_BED_MIRRORED],
			[CityKit.WindowLook.LIT_BEDROOM_DRAWERS_MIRRORED, CityKit.WindowLook.DARK_BEDROOM_DRAWERS_MIRRORED],
		],
		[
			[CityKit.WindowLook.LIT_BEDROOM_PILLOWS_MIRRORED, CityKit.WindowLook.DARK_BEDROOM_PILLOWS_MIRRORED],
			[CityKit.WindowLook.LIT_BEDROOM_MIRROR_MIRRORED, CityKit.WindowLook.DARK_BEDROOM_MIRROR_MIRRORED],
		],
	],
}

## The rooms with tall windows: a living room and a bedroom.
const _TALL_ROOMS: Array[Array] = [
	[
		[CityKit.WindowLook.TALL_LIT_LIVING_SOFA, CityKit.WindowLook.TALL_DARK_LIVING_SOFA],
		[CityKit.WindowLook.TALL_LIT_LIVING_DOOR, CityKit.WindowLook.TALL_DARK_LIVING_DOOR],
	],
	[
		[CityKit.WindowLook.TALL_LIT_BEDROOM_DRAWERS, CityKit.WindowLook.TALL_DARK_BEDROOM_DRAWERS],
		[CityKit.WindowLook.TALL_LIT_BEDROOM_BED, CityKit.WindowLook.TALL_DARK_BEDROOM_BED],
	],
]

## How likely a window shows its column's kind of room, by that kind. **The homes over each other are laid out
## alike**, and the water pipes hold a kitchen and a bathroom over the one below; a living room and a
## bedroom go by the tenant (inbox #2619 in merry-alpaca). What a tenant hangs before a window goes by the window alone,
## and a machine by its column, as `CoolingMachines` deals them.
const _STAYS: Dictionary[Kind, float] = {
	Kind.KITCHEN: 0.8, Kind.BATHROOM: 0.8, Kind.LIVING_ROOM: 0.5, Kind.BEDROOM: 0.5,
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
