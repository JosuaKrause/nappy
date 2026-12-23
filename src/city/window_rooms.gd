class_name WindowRooms
extends RefCounted
## **The rooms behind the houses' windows**: the kinds there are, the looks each kind has, and how strongly a kind
## stands in its column of windows. A look is two pictures of `CityKit`'s, the same room with its lamp on and with it
## off, so a window keeps its room as the light goes, with the power out too.
##
## **Data, with no choice in it, and no house reads it yet**: which window gets which room will be the house's to deal,
## since the deal reads the house's rolls, what stands beside a window and what its fire escape lets stand there. The
## step that builds it is docs/todo/2026-12-22-silky-badger/the-houses-deal-their-windows-from-the-rooms.md.

## What kind of room a window shows. `COVERED` is a window whose room does not tell, behind a blind, curtains or
## shutters, and `COOLED` one with a cooling machine in it.
enum Kind { KITCHEN, BATHROOM, LIVING_ROOM, BEDROOM, STUDY, COVERED, COOLED }

## One look: the picture with its lamp on, and the one with it off.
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

## Each kind's looks, lit and dark.
const _LOOKS: Dictionary[Kind, Array] = {
	Kind.KITCHEN: [
		[CityKit.WindowLook.LIT_KITCHEN, CityKit.WindowLook.DARK_KITCHEN],
		[CityKit.WindowLook.LIT_KITCHEN_TILES, CityKit.WindowLook.DARK_KITCHEN_TILES],
		[CityKit.WindowLook.LIT_KITCHEN_CAFE, CityKit.WindowLook.DARK_KITCHEN_CAFE],
	],
	Kind.BATHROOM: [
		[CityKit.WindowLook.LIT_BATH_BOTTLES, CityKit.WindowLook.DARK_BATH_BOTTLES],
		[CityKit.WindowLook.LIT_BATH_TOWEL, CityKit.WindowLook.DARK_BATH_TOWEL],
		[CityKit.WindowLook.LIT_BATH_RIBBED, CityKit.WindowLook.DARK_BATH_RIBBED],
	],
	Kind.LIVING_ROOM: [
		[CityKit.WindowLook.LIT_LAMP, CityKit.WindowLook.DARK_LAMP],
		[CityKit.WindowLook.LIT_LIVING_SOFA, CityKit.WindowLook.DARK_LIVING_SOFA],
		[CityKit.WindowLook.LIT_LIVING_TV, CityKit.WindowLook.DARK_LIVING_TV],
		[CityKit.WindowLook.LIT_PLANT, CityKit.WindowLook.DARK_PLANT],
		[CityKit.WindowLook.LIT_FLOWERS, CityKit.WindowLook.DARK_FLOWERS_LAMP],
	],
	Kind.BEDROOM: [
		[CityKit.WindowLook.LIT_BEDROOM_LAMP, CityKit.WindowLook.DARK_BEDROOM_LAMP],
		[CityKit.WindowLook.LIT_BEDROOM_SHEER, CityKit.WindowLook.DARK_BEDROOM_SHEER],
		[CityKit.WindowLook.LIT_BEDROOM_CHILD, CityKit.WindowLook.DARK_BEDROOM_CHILD],
	],
	Kind.STUDY: [
		[CityKit.WindowLook.LIT_BOOKS, CityKit.WindowLook.DARK_BOOKS],
		[CityKit.WindowLook.LIT_STUDY_MAP, CityKit.WindowLook.DARK_STUDY_MAP],
		[CityKit.WindowLook.LIT_OFFICE_BLIND, CityKit.WindowLook.DARK_OFFICE_BLIND],
	],
	Kind.COVERED: [
		[CityKit.WindowLook.LIT_BLIND, CityKit.WindowLook.DARK_BLIND],
		[CityKit.WindowLook.LIT_CAT, CityKit.WindowLook.DARK_CAT],
		[CityKit.WindowLook.LIT_DRAWN, CityKit.WindowLook.DARK_DRAWN],
		[CityKit.WindowLook.LIT_FLOWERS_CAT, CityKit.WindowLook.DARK_FLOWERS],
		[CityKit.WindowLook.LIT_SHUTTERS, CityKit.WindowLook.DARK_SHUTTERS],
	],
	Kind.COOLED: [
		[CityKit.WindowLook.LIT_COOLER, CityKit.WindowLook.DARK_COOLER],
	],
}

## The looks of a tall window: a living room both.
const _TALL_LOOKS: Array[Array] = [
	[CityKit.WindowLook.TALL_LIT, CityKit.WindowLook.TALL_DARK_LAMP],
	[CityKit.WindowLook.TALL_LIT_PLANT, CityKit.WindowLook.TALL_DARK],
]

## How likely a window shows its column's kind of room, by that kind. **The homes over each other are laid out
## alike**, and the water pipes hold a kitchen and a bathroom over the one below; a living room, a bedroom and a
## study go by the tenant (inbox #2619 in merry-alpaca). What a tenant hangs before a window goes by the window alone,
## and a machine by its column, as `CoolingMachines` deals them.
const _STAYS: Dictionary[Kind, float] = {
	Kind.KITCHEN: 0.8, Kind.BATHROOM: 0.8, Kind.LIVING_ROOM: 0.5, Kind.BEDROOM: 0.5, Kind.STUDY: 0.4,
	Kind.COVERED: 0.0, Kind.COOLED: CoolingMachines.FLOORS,
}

## Every look of a kind of room.
static func looks(kind: Kind) -> Array[Look]:
	return _made(_LOOKS[kind])

## The looks of a tall window, which stands on an upper floor alone.
static func tall_looks() -> Array[Look]:
	return _made(_TALL_LOOKS)

## The share of a column's windows, over each other, that show the column's kind of room, 0 to 1.
static func stays_in_its_column(kind: Kind) -> float:
	return _STAYS[kind]

static func _made(pairs: Array) -> Array[Look]:
	var result: Array[Look] = []
	for pair: Array in pairs:
		var lit_look: CityKit.WindowLook = pair[0]
		var dark_look: CityKit.WindowLook = pair[1]
		result.append(Look.new(lit_look, dark_look))
	return result
