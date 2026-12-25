class_name RoomMoves
extends RefCounted
## **What moves behind the houses' windows**, for each kind the window it is seen in, one turn of its loop, and which part
## of the window its pictures are (`art/illustrated/moving-rooms/`). Five kinds loop without a break; a room's light alone
## has no loop and no pictures of its own, since it is the window's lit picture and its dark one (`LightTurns` says when).
##
## **All but the cat, which one home has, are in both homes on a floor**, each with pictures of its own, and behind the bars
## of a ground floor with others again, which have the bars in them. **None is behind a fire escape or in a tall window**, whose iron
## stands before the glass.
##
## **Data, with no choice in it**: which room of which house moves is `WindowDeal`'s.

enum Kind { TELEVISION, POT, SHOWER, CAT, CURTAINS, LIGHT }

## The atlas page of the parts that move.
const ATLAS_GROUP := &"moving_rooms"
## In one of so many windows of a house there is a room in which something loops: two to four of them on most streets.
const WINDOWS_TO_A_ROOM := 5
## The share of houses with a room whose light goes on and off by itself.
const HOUSES_WITH_A_LIGHT := 0.5
## The part of a window that its light changes, on the window's picture. The wall round it has no light on it.
const THE_GLASS := Rect2(20.0, 13.0, 24.0, 35.0)
## How long the shortest picture of a turn stands, in seconds: the turns count in these.
const STEP := 0.125

const _FOLDER := "illustrated/moving-rooms/"

## What is seen now of something that moves: a picture, the part of it, and where that part lies on the window's picture.
class Piece extends RefCounted:
	var _picture: StringName
	var _part: Rect2
	var _corner: Vector2

	func _init(picture_of_it: StringName, part_of_it: Rect2, corner_on_the_window: Vector2) -> void:
		_picture = picture_of_it
		_part = part_of_it
		_corner = corner_on_the_window

	func picture() -> StringName:
		return _picture

	## The part of the picture that is laid, an empty one for all of it.
	func part() -> Rect2:
		return _part

	func corner() -> Vector2:
		return _corner

## The kind that is seen in a window, by its lit picture.
const _SEEN_IN: Dictionary[CityKit.WindowLook, Kind] = {
	CityKit.WindowLook.LIT_LIVING_SHELVES_MIRRORED: Kind.TELEVISION,
	CityKit.WindowLook.LIT_LIVING_DOORWAY_MIRRORED: Kind.TELEVISION,
	CityKit.WindowLook.LIT_LIVING_SHELVES: Kind.TELEVISION,
	CityKit.WindowLook.LIT_LIVING_DOORWAY: Kind.TELEVISION,
	CityKit.WindowLook.LIT_BEDROOM_DRAWERS_MIRRORED: Kind.CURTAINS,
	CityKit.WindowLook.LIT_KITCHEN_STOVE: Kind.POT,
	CityKit.WindowLook.LIT_KITCHEN_STOVE_MIRRORED: Kind.POT,
	CityKit.WindowLook.LIT_BATHROOM_SHOWER: Kind.SHOWER,
	CityKit.WindowLook.LIT_BATHROOM_SHOWER_MIRRORED: Kind.SHOWER,
	CityKit.WindowLook.LIT_LIVING_BOOKS: Kind.CAT,
	CityKit.WindowLook.LIT_BEDROOM_DRAWERS: Kind.CURTAINS,
}
## Where somebody showers the curtain is a plain one along the whole tub, where curtains blow the sash stands open, and where
## the television runs no lamp burns, as in one home none ever does.
const _STANDS_AS: Dictionary[CityKit.WindowLook, Array] = {
	CityKit.WindowLook.LIT_BATHROOM_SHOWER:
			[CityKit.WindowLook.LIT_BATHROOM_WASHING, CityKit.WindowLook.DARK_BATHROOM_WASHING],
	CityKit.WindowLook.LIT_BATHROOM_SHOWER_MIRRORED:
			[CityKit.WindowLook.LIT_BATHROOM_WASHING_MIRRORED, CityKit.WindowLook.DARK_BATHROOM_WASHING_MIRRORED],
	CityKit.WindowLook.LIT_BEDROOM_DRAWERS:
			[CityKit.WindowLook.LIT_BEDROOM_AIRING, CityKit.WindowLook.DARK_BEDROOM_AIRING],
	CityKit.WindowLook.LIT_BEDROOM_DRAWERS_MIRRORED:
			[CityKit.WindowLook.LIT_BEDROOM_AIRING_MIRRORED, CityKit.WindowLook.DARK_BEDROOM_AIRING_MIRRORED],
	CityKit.WindowLook.LIT_LIVING_SHELVES:
			[CityKit.WindowLook.LIT_LIVING_SHELVES_FILM, CityKit.WindowLook.DARK_LIVING_SHELVES_FILM],
	CityKit.WindowLook.LIT_LIVING_DOORWAY:
			[CityKit.WindowLook.LIT_LIVING_DOORWAY_FILM, CityKit.WindowLook.DARK_LIVING_DOORWAY_FILM],
}
## The rooms whose light may go on and off as she looks: those whose light stays within `THE_GLASS`.
const _LIGHTS: Array[CityKit.WindowLook] = [
	CityKit.WindowLook.LIT_KITCHEN_TABLE, CityKit.WindowLook.LIT_KITCHEN_TABLE_MIRRORED,
	CityKit.WindowLook.LIT_KITCHEN_REFRIGERATOR, CityKit.WindowLook.LIT_KITCHEN_REFRIGERATOR_MIRRORED,
	CityKit.WindowLook.LIT_BATHROOM_TOWELS, CityKit.WindowLook.LIT_BATHROOM_TOWELS_MIRRORED,
	CityKit.WindowLook.LIT_BATHROOM_MIRROR, CityKit.WindowLook.LIT_BATHROOM_MIRROR_MIRRORED,
	CityKit.WindowLook.LIT_BEDROOM_DRAWERS_MIRRORED, CityKit.WindowLook.LIT_BEDROOM_BED_MIRRORED,
]

## One turn of each loop: a picture's name, then how many `STEP`s it stands. `-` is the window as the front has it.
const _FILM := "- 7 day 3 - 4 night 6 street 2 indoors 5 night 2 day 1 street 4 - 9 indoors 3 - 6 night 9 day 4 street 3"
const _POT := "00 1 01 1 02 1 03 1 04 1 05 1 06 1 07 1 08 1 09 1 10 1 11 1 12 1 13 1 14 1 15 1 16 1 17 1 18 1 19 1 20 1 " \
		+ "21 1 22 1 23 1"
const _SHADOW := "- 2 1 2 2 2 1 2 3 2 4 2 5 2 4 2 3 2 1 2 2 2 2 2 1 2 3 2 5 2 4 2 5 2 3 2"
const _CAT := "turning 1 aside 5 tail_1 1 tail_2 2 tail_3 1 tail_2 1 tail_1 1 aside 3 turning 1 - 80"
const _BREATH := "- 1 01 1 02 1 03 1 04 1 05 1 06 1 07 1 08 1 09 1 10 1 "
const _DRAFT := _BREATH + _BREATH + "- 74"

## What moves in a window by its lit picture: its pictures' name, its turn, and where they lie on the window's picture.
const _LOOPS: Dictionary[CityKit.WindowLook, Array] = {
	CityKit.WindowLook.LIT_LIVING_SHELVES_MIRRORED: ["film_shelves_", _FILM, Vector2(21.0, 14.0)],
	CityKit.WindowLook.LIT_LIVING_DOORWAY_MIRRORED: ["film_doorway_", _FILM, Vector2(21.0, 14.0)],
	CityKit.WindowLook.LIT_LIVING_SHELVES_FILM: ["straight_film_shelves_", _FILM, Vector2(21.0, 14.0)],
	CityKit.WindowLook.LIT_LIVING_DOORWAY_FILM: ["straight_film_doorway_", _FILM, Vector2(21.0, 14.0)],
	CityKit.WindowLook.LIT_KITCHEN_STOVE: ["pot_", _POT, Vector2(23.0, 18.0)],
	CityKit.WindowLook.LIT_KITCHEN_STOVE_MIRRORED: ["mirrored_pot_", _POT, Vector2(27.0, 16.0)],
	CityKit.WindowLook.LIT_BATHROOM_WASHING_MIRRORED: ["mirrored_shadow_", _SHADOW, Vector2(21.0, 17.0)],
	CityKit.WindowLook.LIT_BATHROOM_WASHING: ["shadow_", _SHADOW, Vector2(27.0, 17.0)],
	CityKit.WindowLook.LIT_LIVING_BOOKS: ["cat_", _CAT, Vector2(23.0, 33.0)],
	CityKit.WindowLook.LIT_BEDROOM_AIRING: ["draft_", _DRAFT, Vector2(20.0, 14.0)],
	CityKit.WindowLook.LIT_BEDROOM_AIRING_MIRRORED: ["mirrored_draft_", _DRAFT, Vector2(20.0, 14.0)],
}

# Each loop with a piece for every step of its turn, null for the window at rest; made once.
static var _turns := _made("")
static var _turns_behind_bars := _made("barred_")

## The kind that loops in a room whose windows show `looks`, or -1.
static func loop_in(looks: Array[WindowRooms.Look]) -> int:
	for look in looks:
		if _SEEN_IN.has(look.lit()):
			return _SEEN_IN[look.lit()]
	return -1

## Whether the light of a room whose windows show `looks` may go on and off by itself.
static func has_a_light(looks: Array[WindowRooms.Look]) -> bool:
	return looks.all(func(look: WindowRooms.Look) -> bool: return look.lit() in _LIGHTS)

## The window that stands in the place of `look` where its kind moves: `look` itself for most.
static func stands_as(look: WindowRooms.Look) -> WindowRooms.Look:
	if not _STANDS_AS.has(look.lit()):
		return look
	var lit: CityKit.WindowLook = _STANDS_AS[look.lit()][0]
	var dark: CityKit.WindowLook = _STANDS_AS[look.lit()][1]
	return WindowRooms.Look.new(lit, dark)

## How long one turn of what moves in the window with the lit picture `look` is, in seconds; 0 where nothing loops.
static func turn_of(look: CityKit.WindowLook) -> float:
	return _turns[look].size() * STEP if _turns.has(look) else 0.0

## What lies over the window with the lit picture `look` so many `seconds` into its loop, or null where it is as the
## front has it; `barred` behind the bars of a ground floor.
static func piece_at(look: CityKit.WindowLook, barred: bool, seconds: float) -> Piece:
	var turns := _turns_behind_bars if barred else _turns
	if not turns.has(look):
		return null
	return turns[look][posmod(floori(seconds / STEP), turns[look].size())]

## The glass of the window picture `look`, which lies over the same window with its light the other way.
static func glass_of(look: CityKit.WindowLook, barred: bool) -> Piece:
	return Piece.new(CityKit.window(look, barred).picture(), THE_GLASS, THE_GLASS.position)

static func _made(prefix: String) -> Dictionary[CityKit.WindowLook, Array]:
	var made: Dictionary[CityKit.WindowLook, Array] = {}
	for look in _LOOPS:
		var name: String = _LOOPS[look][0]
		var turn: String = _LOOPS[look][1]
		var corner: Vector2 = _LOOPS[look][2]
		var pieces: Dictionary[String, Piece] = {"-": null}
		var steps: Array[Piece] = []
		var words := turn.split(" ", false)
		for i in range(0, words.size(), 2):
			if not pieces.has(words[i]):
				pieces[words[i]] = Piece.new(StringName(_FOLDER + prefix + name + words[i]), Rect2(), corner)
			for step in words[i + 1].to_int():
				steps.append(pieces[words[i]])
		made[look] = steps
	return made
