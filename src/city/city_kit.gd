class_name CityKit
extends RefCounted
## **The parts a house's front is put together from, one row a part** (`Part`): the picture each is drawn as,
## where its ground point lies on it, how many bays it takes, which of its openings show light or fire, how
## much of the wall beside it is bare, and where a sheet or a sign goes on it. The pictures are modelled, at
## one scale for the whole city (`art/illustrated/house-fronts/`; `docs/GRAPHICS.md`, "The houses' fronts").
##
## **Data, with no scene and no choice**: the pictures are named and never loaded, and which part a house
## gets is the house's. How bays and floors divide a front is `FrontGrid`'s, and the px here fit a bay and
## a floor of `BAY` by `FLOOR`. A house builds with today's drawings until its grid has that size.
##
## **Every place on a part is measured from its ground point**: the west end of its first bay on the line of
## its floor, or for the ledge the wall's head; x to the east and y down the screen, so what stands on the
## line has a negative y. A sheet's and a sign's ground point is the sidewalk's line under its middle.

## The bay and the floor the parts are modelled for, in px.
const BAY := 64.0
const FLOOR := 64.0

## The wall a sheet needs between two parts: its own 20 px and 5 on each side of it.
const WALL_FOR_A_SHEET := 30.0
## The wall a house has beside its last whole bay where its width is odd: half a bay, blank. It is the
## first half of the strips' pictures and of the bricks', and no part of its own.
const HALF_BAY := BAY * 0.5

const _FOLDER := "illustrated/house-fronts/"

## The doors of a house: three colors, the workshop's of steel and the burnt one.
enum Door { GREEN, BLACK, BLUE, STEEL, BURNT }
## What a shop sells.
enum Goods { BREAD, GROCER, CAFE, PHARMACY, SIGNS }
## How a shop stands: open under its awning or under a board with lamps, shut behind its shutters, boarded up.
enum Trade { AWNING, BOARD, SHUT, BOARDED }
## What a window shows. The ones up to `BURNT` have a second picture behind the bars of a ground floor; the
## neighbor's sealed one, the one under a burnt roof's ledge and the tall ones stand on upper floors alone.
enum WindowLook {
	DARK_PLANT, DARK_CAT, DARK_DRAWN, DARK_FLOWERS, DARK_COOLER, DARK_SHUTTERS,
	LIT_LAMP, LIT_KITCHEN, LIT_BOOKS, LIT_BLIND, LIT_FLOWERS, LIT_SHUTTERS,
	BOARDED, BROKEN, BURNT, BURNT_UNDER_THE_LEDGE, SEALED, TALL_DARK, TALL_LIT, TALL_BURNT,
}
## A fire escape's pieces, over two bays: a landing with the flight down to the one below, the lowest, with
## its ladder drawn up, each bare or with a pot, and the ladder from the top one to the roof.
enum Escape { FLIGHT, FLIGHT_WITH_A_POT, LOWEST, LOWEST_WITH_A_POT, TO_THE_ROOF }
## What runs along a wall, a bay at a time: the stone at its foot, the band at a floor's line, the ledge at
## its head. A burnt house's band and ledge are two pictures laid in turn.
enum Strip { FOOT, BAND, LEDGE }
## The six sheets, in the order the run brings them; the last is the wanted notice with both faces crossed.
enum Sheet { LEADER, RULES, CURFEW, UNIFORM, WANTED, WANTED_CROSSED }
## What a sign is sprayed on: the bricks, a shut shop's shutter, a boarded up one's boards, or a sheet. A sign
## over a sheet is two pictures, what it lies on beside the sheet and `PAPER` over it.
enum Ground { WALL, SHUTTER, BOARDS, PAPER }

## The ways a sheet is torn, and the pairs of colors a sign is sprayed in (`Palette.GRAFFITI_PAIRS`).
const TEARS := 3
const PAIRS := 4

## One part's row: values set once and read through their methods.
class Part extends RefCounted:
	var _picture := &""
	var _ground_point := Vector2.ZERO
	var _bays := 1
	var _openings: Array[Rect2] = []
	var _bare_west := 0.0
	var _bare_east := 0.0
	var _sheets: Array[Vector2] = []
	var _sign := Vector2.INF

	func _init(name: String, ground_at: Vector2, bays_wide := 1) -> void:
		_picture = StringName(_FOLDER + name)
		_ground_point = ground_at
		_bays = bays_wide

	## The part with the holes of the wall it fills.
	func with_openings(openings_in_it: Array[Rect2]) -> Part:
		_openings = openings_in_it
		return self

	## The part with the bare wall it leaves on each side of it.
	func with_bare_wall(west: float, east: float) -> Part:
		_bare_west = west
		_bare_east = east
		return self

	## The part with the places a sheet hangs on it and the one a sign is sprayed at.
	func with_places(sheets: Array[Vector2], sign_at := Vector2.INF) -> Part:
		_sheets = sheets
		_sign = sign_at
		return self

	## The region it is drawn as.
	func picture() -> StringName:
		return _picture

	## Where its ground point lies on that picture, in px from the picture's top left corner.
	func ground_point() -> Vector2:
		return _ground_point

	## How many bays of the wall it takes.
	func bays() -> int:
		return _bays

	## The holes of the wall it fills, where light comes out and a fire shows: a window's, a door's, a
	## shop's door and its window. None on what only lies on the wall.
	func openings() -> Array[Rect2]:
		return _openings

	## The px of bare wall inside its bays to the west of it, at a sheet's height on the ground floor.
	func bare_west() -> float:
		return _bare_west

	## The same to the east of it.
	func bare_east() -> float:
		return _bare_east

	## Where on it a sheet may hang: each the ground point of the sheet's own picture. None on a house
	## window or a house door, where no sheet hangs.
	func sheet_places() -> Array[Vector2]:
		return _sheets

	## Where on it a sign is sprayed with no sheet under it, the ground point of the sign's own picture, or
	## `Vector2.INF` where none is.
	func sign_place() -> Vector2:
		return _sign

const _DOORS: Dictionary[Door, String] = {
	Door.GREEN: "green", Door.BLACK: "black", Door.BLUE: "blue", Door.STEEL: "steel", Door.BURNT: "burnt",
}
const _GOODS: Dictionary[Goods, String] = {
	Goods.BREAD: "bread", Goods.GROCER: "grocer", Goods.CAFE: "cafe", Goods.PHARMACY: "pharmacy",
	Goods.SIGNS: "signs",
}
const _TRADES: Dictionary[Trade, String] = {
	Trade.AWNING: "", Trade.BOARD: "_board", Trade.SHUT: "_shut", Trade.BOARDED: "_boarded",
}
const _WINDOWS: Dictionary[WindowLook, String] = {
	WindowLook.DARK_PLANT: "dark_plant", WindowLook.DARK_CAT: "dark_cat", WindowLook.DARK_DRAWN: "dark_drawn",
	WindowLook.DARK_FLOWERS: "dark_flowers", WindowLook.DARK_COOLER: "dark_cooler",
	WindowLook.DARK_SHUTTERS: "dark_shutters", WindowLook.LIT_LAMP: "lit_lamp", WindowLook.LIT_KITCHEN: "lit_kitchen",
	WindowLook.LIT_BOOKS: "lit_books", WindowLook.LIT_BLIND: "lit_blind", WindowLook.LIT_FLOWERS: "lit_flowers",
	WindowLook.LIT_SHUTTERS: "lit_shutters", WindowLook.BOARDED: "boarded", WindowLook.BROKEN: "broken",
	WindowLook.BURNT: "burnt", WindowLook.BURNT_UNDER_THE_LEDGE: "burnt_top", WindowLook.SEALED: "sealed",
	WindowLook.TALL_DARK: "tall_dark", WindowLook.TALL_LIT: "tall_lit", WindowLook.TALL_BURNT: "tall_burnt",
}
const _STRIPS: Dictionary[Strip, String] = {
	Strip.FOOT: "plinth", Strip.BAND: "course", Strip.LEDGE: "cornice",
}
const _SHEETS: Dictionary[Sheet, String] = {
	Sheet.LEADER: "leader", Sheet.RULES: "rules", Sheet.CURFEW: "curfew", Sheet.UNIFORM: "uniform",
	Sheet.WANTED: "wanted", Sheet.WANTED_CROSSED: "wanted_crossed",
}
const _SIGNS: Dictionary[GraffitiLook.Sign, String] = {
	GraffitiLook.Sign.SPROUT: "sprout", GraffitiLook.Sign.TWO_BIRDS: "two_birds",
	GraffitiLook.Sign.CLOSED_EYE: "closed_eye",
}
const _GROUNDS: Dictionary[Ground, String] = {
	Ground.WALL: "wall", Ground.SHUTTER: "shutter", Ground.BOARDS: "boards", Ground.PAPER: "paper",
}

## The opening of a house's door, hers too, and of a window, a tall one and a shop's door and window.
const _DOORWAY := Rect2(16.0, -54.0, 32.0, 54.0)
const _SASHES := Rect2(19.0, -53.0, 26.0, 33.0)
const _TALL_SASHES := Rect2(19.0, -55.0, 26.0, 44.0)
const _SHOP_DOOR := Rect2(7.0, -54.0, 32.0, 53.0)
const _SHOP_WINDOW := Rect2(47.0, -54.0, 74.0, 44.0)

# -------------------------------------------------------------------- in a bay ---

## A house's door, in a bay of its own.
static func door(which: Door) -> Part:
	var foot := Vector2(0.0, 90.0) if which == Door.BURNT else Vector2(0.0, 84.0)
	return Part.new("door_" + _DOORS[which], foot).with_openings([_DOORWAY]).with_bare_wall(10.0, 3.0)

## The portico of a public building, over two bays. It rises 17 px over its floor.
static func portico() -> Part:
	return Part.new("portico", Vector2(-8.0, 92.0), 2).with_openings([Rect2(26.0, -69.0, 76.0, 69.0)]).with_bare_wall(19.0, 19.0)

## A shop, over two bays. A sheet hangs before its window, 6 px lower on an open one's glass, or before a
## closed one's door, where a sign is sprayed too.
static func shop(goods: Goods, trade: Trade) -> Part:
	var made := Part.new("shop_" + _GOODS[goods] + _TRADES[trade], Vector2(8.0, 80.0), 2)
	match trade:
		Trade.SHUT:
			return made.with_places([Vector2(23.0, 0.0), Vector2(109.0, 0.0)], Vector2(23.0, 0.0))
		Trade.BOARDED:
			return made.with_places([Vector2(23.0, 0.0), Vector2(102.0, 0.0)], Vector2(23.0, 0.0))
	return made.with_openings([_SHOP_DOOR, _SHOP_WINDOW]).with_places([Vector2(58.0, 6.0), Vector2(110.0, 6.0)])

## A shop after a fire, one picture whatever it sold.
static func burnt_shop() -> Part:
	return Part.new("shop_burnt", Vector2(8.0, 96.0), 2).with_openings([_SHOP_DOOR, _SHOP_WINDOW])

## A window, on a ground floor behind its bars (`has_bars()`), on any other without.
static func window(look: WindowLook, on_the_ground_floor: bool) -> Part:
	assert(not on_the_ground_floor or has_bars(look), "a ground floor's window is behind bars")
	var name := "window_" + _WINDOWS[look] + ("_bars" if on_the_ground_floor else "")
	var tall := look in [WindowLook.TALL_DARK, WindowLook.TALL_LIT, WindowLook.TALL_BURNT]
	var burnt := look in [WindowLook.BURNT, WindowLook.BURNT_UNDER_THE_LEDGE, WindowLook.TALL_BURNT]
	return Part.new(name, Vector2(0.0, 90.0 if burnt else 66.0)) \
			.with_openings([_TALL_SASHES if tall else _SASHES]).with_bare_wall(15.0, 15.0)

## Whether a window has a picture behind the bars of a ground floor, where every house window has them.
static func has_bars(look: WindowLook) -> bool:
	return look <= WindowLook.BURNT

## Whether a lamp is on behind a window.
static func is_lit(look: WindowLook) -> bool:
	return (look >= WindowLook.LIT_LAMP and look <= WindowLook.LIT_SHUTTERS) or look == WindowLook.TALL_LIT

# ------------------------------------------------------------------ on the wall ---

## A fire escape's piece. A flight is drawn after the landing it goes down to, and the ladder to the roof
## after the top landing and the roof's ledge.
static func escape(which: Escape) -> Part:
	match which:
		Escape.FLIGHT:
			return Part.new("escape_a", Vector2(-8.0, 44.0), 2)
		Escape.FLIGHT_WITH_A_POT:
			return Part.new("escape_b", Vector2(-8.0, 44.0), 2)
		Escape.LOWEST:
			return Part.new("escape_landing_a", Vector2(0.0, 68.0), 2)
		Escape.LOWEST_WITH_A_POT:
			return Part.new("escape_landing_b", Vector2(0.0, 68.0), 2)
	return Part.new("escape_roof", Vector2(-40.0, 96.0), 2)

## The bricks of a wall, near white, to be multiplied by a house's color: a pattern of four bays by three
## floors that meets itself on every side.
static func bricks() -> Part:
	return Part.new("bricks", Vector2(0.0, 192.0), 4)

## A strip of stone in the bay number `bay` of a house, which a burnt house's pictures take turns by.
static func strip(which: Strip, burnt := false, bay := 0) -> Part:
	var end := ""
	if burnt:
		end = "_burnt" if which == Strip.FOOT else ("_burnt_a" if posmod(bay, 2) == 0 else "_burnt_b")
	return Part.new(_STRIPS[which] + end, Vector2(0.0, 68.0 if which == Strip.BAND else 12.0))

## A floor's length of the rain pipe down a house's side: the one that ends on the sidewalk, or one of an
## upper floor. Its middle is 8 px east of its ground point.
static func pipe(on_the_ground_floor: bool, burnt := false) -> Part:
	return Part.new(("pipe" if on_the_ground_floor else "pipe_on") + ("_burnt" if burnt else ""), Vector2(0.0, 64.0))

# -------------------------------------------------------------------- her front ---

## The door of her house, in the light of her steps and gardens: shut or open, sealed after the raid or not.
static func her_door(open: bool, sealed: bool) -> Part:
	var name := "her_door_" + ("sealed_open" if open and sealed else "open" if open else "sealed" if sealed else "shut")
	return Part.new(name, Vector2(0.0, 84.0)).with_openings([_DOORWAY]).with_bare_wall(10.0, 3.0)

## The steps up to her door, a bay wide. Their ground point is on the edge of the sidewalk, 64 px before the
## wall's foot, as her gardens' are.
static func her_steps() -> Part:
	return Part.new("her_steps", Vector2(0.0, 64.0))

## The front garden on one side of her steps, two bays wide, with the foot of the house behind it and its gate.
static func her_garden(east: bool) -> Part:
	return Part.new("her_garden_" + ("east" if east else "west"), Vector2(0.0 if east else 4.0, 116.0), 2)

## The shadow of both gardens on the sidewalk, white, to be tinted as every long shadow is. It is laid from
## the western garden's ground point, under everything that stands there.
static func her_gardens_shadow() -> Part:
	return Part.new("her_gardens_shadow", Vector2(12.0, 44.0), 5)

# ----------------------------------------------------------- what is pasted and sprayed ---

## A whole sheet. Its ground point is the sidewalk's line under its middle.
static func sheet(which: Sheet) -> Part:
	return Part.new("poster_" + _SHEETS[which], Vector2(16.0, 54.0), 0)

## The same sheet torn one of `TEARS` ways.
static func torn_sheet(which: Sheet, tear: int) -> Part:
	return Part.new("poster_%s_torn_%s" % [_SHEETS[which], "abc"[posmod(tear, TEARS)]], Vector2(16.0, 54.0), 0)

## A sign of the resistance in one of `PAIRS` pairs of colors, as paint on what it is sprayed on.
static func sprayed(which: GraffitiLook.Sign, pair: int, on: Ground) -> Part:
	return Part.new("sign_%s_%d_%s" % [_SIGNS[which], posmod(pair, PAIRS), _GROUNDS[on]], Vector2(16.0, 54.0), 0)

## The small sprout, which stays on the sheet: the one sign over a sheet on an open shop's glass.
static func small_sprout(pair: int) -> Part:
	return Part.new("sign_small_sprout_%d_paper" % posmod(pair, PAIRS), Vector2(11.0, 45.0), 0)

## Whether a sheet has the wall it needs on the line between two parts side by side on a ground floor, its
## middle on that line. Beside the half bay of blank wall it hangs with its middle on the bay's end too.
static func a_sheet_fits_between(west: Part, east: Part) -> bool:
	var beside := WALL_FOR_A_SHEET * 0.5
	return west.bare_east() >= beside and east.bare_west() >= beside
