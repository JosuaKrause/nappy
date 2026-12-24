class_name CityKit
extends RefCounted
## **The parts a house's front is put together from, one row a part** (`Part`): the picture each is drawn as,
## where its ground point lies on it, how many bays it takes, which of its openings show light or fire, how
## much of the wall beside it is bare, and where a sheet or a sign goes on it. The pictures are modelled, at
## one scale for the whole city (`art/illustrated/house-fronts/`; `docs/GRAPHICS.md`, "The houses' fronts").
##
## **Data, with no scene and no choice**: the pictures are named and never loaded, and which part a house
## gets is the house's. How bays and floors divide a front is `FrontGrid`'s, and the px here fit a bay and
## a floor of `BAY` by `FLOOR`.
##
## **Every place on a part is measured from its ground point**: the west end of its first bay on the line of
## its floor, or for the ledge the wall's head; x to the east and y down the screen, so what stands on the
## line has a negative y. A sheet's and a sign's ground point is the sidewalk's line under its middle. The
## models' own numbers lie beside the pictures (`places.json`), and the suite holds this table to them.
##
## **What the parts themselves settle about laying them is answered here**: what lies over the roof's ledge
## (`Part.goes_over_the_ledge()`), where a thing at a house's side stands (`Part.at_the_end()`), what of a
## picture a house shows (`Part.piece_on_a_house()`), and which windows stand behind a fire escape's landing
## (`stands_behind_an_escape()`). **So is what shows a light**: with the power out a door and a shop are asked for
## `dark`, and get the picture with their lamps off, or their own where there is no lamp in it; a window has looks of
## its own for that (`WindowRooms`). In what order a house lays them is `HouseFront`'s, and what it puts where
## `Building`'s.

## The bay and the floor the parts are modelled for, in px.
const BAY := 64.0
const FLOOR := 64.0
## The wall a house has beside its last whole bay where its width is odd: half a bay, blank. It is the
## first half of the strips' pictures and of the bricks', and no part of its own.
const HALF_BAY := BAY * 0.5

## The wall a sheet needs: its own 20 px, and what keeps it off a sill on each side.
const WALL_FOR_A_SHEET := 22.0
## How far apart the middles of two sheets beside each other are at the least: as a crew pastes them,
## with a little brick showing between.
const SHEETS_APART := 24.0
## The wall a sign needs: its own 30 px, as much as there is between two windows. Where there is more it may be
## shifted along it (`GraffitiPlaces.MOST_SHIFT`).
const WALL_FOR_A_SIGN := 30.0
## The wall at a house's end that the rain pipe down it takes.
const BESIDE_A_PIPE := 9.0
## What the teeth at the back of a notched edge stand over the roof's last row. **A roof with that edge ends so much
## earlier than another's over a sidewalk behind it**, so that its teeth end where the other roof would: at 16 px, which is
## as far as a dog there stays recognizable (`Tuning.ROOF_REACH_PX`). Over any other ground it ends with its lot and the
## teeth alone stand past it, since between them one sees the ground, and none is drawn under a building.
const NOTCHES_OVER_THE_ROOF := 8.0

## The atlas group its pictures are baked into.
const ATLAS_GROUP := &"house_fronts"

const _FOLDER := "illustrated/house-fronts/"
## What the name of a picture with its lamps off ends with.
const _DARK := "_dark"

## The doors of a house: three colors, the workshop's of steel and the burnt one.
enum Door { GREEN, BLACK, BLUE, STEEL, BURNT }
## What a shop sells.
enum Goods { BREAD, GROCER, CAFE, PHARMACY, SIGNS }
## How a shop stands: open under its awning or under a board with lamps, shut behind its shutters, boarded up.
enum Trade { AWNING, BOARD, SHUT, BOARDED }
## What a window shows. **Which two are one room with its lamp on and off, and what kind of room it is, is
## `WindowRooms`'**; a name says what of the room one sees, and `_MIRRORED` is the home across the stairs, the same
## room the other way round, whose tenants have other curtains. The ones up to
## `BURNT_UNDER_THE_LEDGE` have a second picture behind the bars of a ground floor but the boarded one, which is the
## same there (`window()`); among them are the ones that stand so for what moves in them alone (`RoomMoves`): somebody showering,
## curtains at an open sash, a television in the home with a floor lamp. The neighbor's sealed one and the
## tall ones, which come last, from `TALL_LIT_LIVING_SHELVES` on, stand on upper floors alone. The two under the
## ledge are for a burnt house's top floor, which on a house of one floor is the ground floor: their soot is so low
## that it ends on the ledge, where the others' would stand on the roof behind it.
enum WindowLook {
	LIT_KITCHEN_TABLE, DARK_KITCHEN_TABLE, LIT_KITCHEN_TABLE_MIRRORED, DARK_KITCHEN_TABLE_MIRRORED,
	LIT_KITCHEN_REFRIGERATOR, DARK_KITCHEN_REFRIGERATOR, LIT_KITCHEN_REFRIGERATOR_MIRRORED,
	DARK_KITCHEN_REFRIGERATOR_MIRRORED, LIT_KITCHEN_STOVE, DARK_KITCHEN_STOVE, LIT_KITCHEN_STOVE_MIRRORED,
	DARK_KITCHEN_STOVE_MIRRORED, LIT_BATHROOM_TOWELS, DARK_BATHROOM_TOWELS, LIT_BATHROOM_TOWELS_MIRRORED,
	DARK_BATHROOM_TOWELS_MIRRORED, LIT_BATHROOM_MIRROR, DARK_BATHROOM_MIRROR, LIT_BATHROOM_MIRROR_MIRRORED,
	DARK_BATHROOM_MIRROR_MIRRORED, LIT_BATHROOM_SHOWER, DARK_BATHROOM_SHOWER, LIT_BATHROOM_SHOWER_MIRRORED,
	DARK_BATHROOM_SHOWER_MIRRORED, LIT_LIVING_SHELVES, DARK_LIVING_SHELVES, LIT_LIVING_SHELVES_MIRRORED,
	DARK_LIVING_SHELVES_MIRRORED, LIT_LIVING_DOORWAY, DARK_LIVING_DOORWAY, LIT_LIVING_DOORWAY_MIRRORED,
	DARK_LIVING_DOORWAY_MIRRORED, LIT_LIVING_LAMP, DARK_LIVING_LAMP, LIT_LIVING_LAMP_MIRRORED,
	DARK_LIVING_LAMP_MIRRORED, LIT_LIVING_BOOKS, DARK_LIVING_BOOKS, LIT_LIVING_BOOKS_MIRRORED,
	DARK_LIVING_BOOKS_MIRRORED, LIT_BEDROOM_DRAWERS, DARK_BEDROOM_DRAWERS, LIT_BEDROOM_DRAWERS_MIRRORED,
	DARK_BEDROOM_DRAWERS_MIRRORED, LIT_BEDROOM_BED, DARK_BEDROOM_BED, LIT_BEDROOM_BED_MIRRORED,
	DARK_BEDROOM_BED_MIRRORED,
	LIT_BLIND, DARK_BLIND, LIT_CAT, DARK_CAT, LIT_DRAWN, DARK_DRAWN, LIT_FLOWERS, DARK_FLOWERS, LIT_SHUTTERS,
	DARK_SHUTTERS, LIT_COOLER, DARK_COOLER,
	LIT_BATHROOM_WASHING, DARK_BATHROOM_WASHING, LIT_BATHROOM_WASHING_MIRRORED, DARK_BATHROOM_WASHING_MIRRORED,
	LIT_BEDROOM_AIRING, DARK_BEDROOM_AIRING, LIT_BEDROOM_AIRING_MIRRORED, DARK_BEDROOM_AIRING_MIRRORED,
	LIT_LIVING_SHELVES_FILM, DARK_LIVING_SHELVES_FILM, LIT_LIVING_DOORWAY_FILM, DARK_LIVING_DOORWAY_FILM,
	BOARDED, BROKEN, BURNT, BURNT_UNDER_THE_LEDGE, SEALED,
	TALL_LIT_LIVING_SHELVES, TALL_DARK_LIVING_SHELVES, TALL_LIT_LIVING_DOORWAY, TALL_DARK_LIVING_DOORWAY,
	TALL_LIT_BEDROOM_DRAWERS, TALL_DARK_BEDROOM_DRAWERS, TALL_LIT_BEDROOM_BED, TALL_DARK_BEDROOM_BED, TALL_BURNT,
	TALL_BURNT_UNDER_THE_LEDGE,
}
## The cage a ground floor's bars are round a cooling machine: a box of bars at the window's foot under flat ones, a
## screen of mesh with a box of it at the foot in the west, and bars that belly out at the foot. The box and the belly
## are in the iron of the house's other ground floor windows, the mesh in black. Each stands out toward the street but
## not past the sides of the window's opening. Which a house has is `CoolingMachines`'.
enum Cage { BOX, MESH, BELLY }
## A fire escape's pieces, over two bays: a landing with the flight down to the one below, the lowest, with
## its ladder drawn up, each bare or with a pot, and the ladder from the top one to the roof.
enum Escape { FLIGHT, FLIGHT_WITH_A_POT, LOWEST, LOWEST_WITH_A_POT, TO_THE_ROOF }
## What runs along a wall, a bay at a time: the stone at its foot, the band at a floor's line, the ledge at
## its head, and the notched edge, a ledge with teeth on it that a public building has in the ledge's place. A
## burnt house's band, ledge and notched edge are two pictures each, laid in turn.
enum Strip { FOOT, BAND, LEDGE, NOTCHED }
## What is carved in the wall over a public building's portico: an ox's skull between garlands and wheels, an
## eagle, a lion's head between two wreaths.
enum Relief { OX, EAGLE, WREATHS }
## What of carved stone stands at a public building's ledge, over the line between two bays, and looks at the
## street: a giant's head in a helmet, with its visor up or ribbed, which a pier goes up to; a lion's head. The
## crouched eagle, which looks to a side, is `gargoyle()`.
enum Ornament { HEAD_WITH_A_VISOR, HEAD_IN_RIBS, LION }
## The notched edge along the rest of a roof: a tile of each side, a tile of the back, and the two tiles where a
## side and the back meet.
enum RoofEdge { WEST, EAST, BACK, CORNER_WEST, CORNER_EAST }
## The six sheets, in the order the run brings them; the last is the wanted notice with both faces crossed.
enum Sheet { LEADER, RULES, CURFEW, UNIFORM, WANTED, WANTED_CROSSED }
## What a sign is sprayed on: the bricks, a shut shop's shutter, a boarded up one's boards, or a sheet. A sign
## over a sheet is two pictures, what it lies on beside the sheet and `PAPER` over it. No paint holds on `GLASS`, an
## open shop's window, where a sheet hangs and only the small sprout goes on it (`small_sprout()`).
enum Ground { WALL, SHUTTER, BOARDS, PAPER, GLASS }

## What runs along a wall of smooth stone, a bay at a time: the round course at its foot, and one of two lines
## where the brick begins over it, a cornice or a balustrade.
enum StoneStrip { ROUND_FOOT, CORNICE, BALUSTRADE }
## The ways into a public building that belong to the window over them: an arched door under a round gable that is
## broken in its middle, a vase in the gap; a low portico that carries a frame round the window; an arch under a
## woman's face, with a small balcony before the window.
enum Entrance { WITH_A_VASE, FRAMING_THE_WINDOW, UNDER_A_FACE }
## The stone laid round a window: heavy blocks that reach into the wall, under a round or a pointed gable, or a frame
## under a carved garland, which rises over its floor.
enum Surround { ROUND, POINTED, GARLAND }
## What is carved in a bay without a window: two horns of plenty on a sunk panel, a winged figure in a ring.
enum BayRelief { HORNS_OF_PLENTY, WINGED_FIGURE }

## The ways a sheet is torn.
const TEARS := 3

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
	var _window := Vector2.INF
	var _horns := Vector2.INF
	var _over_the_ledge := true
	var _from_the_west_end := 0.0
	var _from_the_east_end := 0.0
	var _shows_up_to := INF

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

	## The part with the place of the window over it that belongs to it.
	func with_a_window(window_at: Vector2) -> Part:
		_window = window_at
		return self

	## The part with the place of the small horns of plenty over it.
	func with_horns(horns_at: Vector2) -> Part:
		_horns = horns_at
		return self

	## The part laid before the roof's ledge, which covers it or throws its shade on it.
	func behind_the_ledge() -> Part:
		_over_the_ledge = false
		return self

	## The part with its ground point's place at a house's two ends, each in px to the east of that end.
	func with_ends(from_the_west_end: float, from_the_east_end: float) -> Part:
		_from_the_west_end = from_the_west_end
		_from_the_east_end = from_the_east_end
		return self

	## The part with nothing of its picture shown over `height` px from its ground point.
	func up_to(height: float) -> Part:
		_shows_up_to = height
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

	## Where one sees into the house through it, where light comes out and a fire shows: a window's hole in
	## the wall, a door's, a shop's door and its window, and what is open between a portico's two columns,
	## under its beam and over its floor. None on what only lies on the wall.
	func openings() -> Array[Rect2]:
		return _openings

	## The px of bare wall inside its bays to the west of it, at a sheet's height on the ground floor.
	func bare_west() -> float:
		return _bare_west

	## The same to the east of it.
	func bare_east() -> float:
		return _bare_east

	## Where on it a sheet may hang: each the ground point of the sheet's own picture. None on a house's
	## window or door but a boarded one.
	func sheet_places() -> Array[Vector2]:
		return _sheets

	## Where on it a sign is sprayed, one of its places for a sheet: the ground point of the sign's own picture, or
	## `Vector2.INF` where none is.
	func sign_place() -> Vector2:
		return _sign

	## Where the window that belongs to it stands, a part of its own laid before it: that window's ground point,
	## on the floor over it and half a bay off the grid. `Vector2.INF` where none does.
	func window_place() -> Vector2:
		return _window

	## Where the small horns of plenty stand over it, their ground point: on a window's middle, between its lintel,
	## or the band over it, and the sill of the window over it, one that `leaves_the_wall_under_it()`.
	## **`Vector2.INF` over every way in**, a portico and an entrance too, where the player wants none, and over all
	## else that is no window.
	func horns_place() -> Vector2:
		return _horns

	## Whether it is laid after the roof's ledge on the floor right under it: what stands out farther than the
	## ledge, and a fire's soot, which runs out on it. A whole window, a pipe and the wall's stone go before.
	func goes_over_the_ledge() -> bool:
		return _over_the_ledge

	## Where its ground point lies on a house `house_width` px wide, from the house's west end, for what
	## stands at a house's side: the rain pipe and the house's edge.
	func at_the_end(east: bool, house_width: float) -> float:
		return house_width + _from_the_east_end if east else _from_the_west_end

	## The piece of its picture, `size` px large, that shows on a house `house_width` px wide with its ground
	## point `west` px from the house's west end. **A house cuts all it lays at its two ends**: the shade at the
	## foot of a shop's wall runs 8 px past the shop's bays, a pipe's shade past the house, and a strip's
	## last piece past the half bay of blank wall. Soot that would run past the ledge onto the roof is cut there.
	func piece_on_a_house(size: Vector2, west: float, house_width: float) -> Rect2:
		var from := clampf(_ground_point.x - west, 0.0, size.x)
		var to := clampf(_ground_point.x - west + house_width, from, size.x)
		var top := maxf(0.0, _ground_point.y - _shows_up_to)
		return Rect2(from, top, to - from, size.y - top)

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
	WindowLook.LIT_KITCHEN_TABLE: "lit_kitchen_table", WindowLook.DARK_KITCHEN_TABLE: "dark_kitchen_table",
	WindowLook.LIT_KITCHEN_TABLE_MIRRORED: "lit_kitchen_table_mirrored",
	WindowLook.DARK_KITCHEN_TABLE_MIRRORED: "dark_kitchen_table_mirrored",
	WindowLook.LIT_KITCHEN_REFRIGERATOR: "lit_kitchen_refrigerator",
	WindowLook.DARK_KITCHEN_REFRIGERATOR: "dark_kitchen_refrigerator",
	WindowLook.LIT_KITCHEN_REFRIGERATOR_MIRRORED: "lit_kitchen_refrigerator_mirrored",
	WindowLook.DARK_KITCHEN_REFRIGERATOR_MIRRORED: "dark_kitchen_refrigerator_mirrored",
	WindowLook.LIT_KITCHEN_STOVE: "lit_kitchen_stove", WindowLook.DARK_KITCHEN_STOVE: "dark_kitchen_stove",
	WindowLook.LIT_KITCHEN_STOVE_MIRRORED: "lit_kitchen_stove_mirrored",
	WindowLook.DARK_KITCHEN_STOVE_MIRRORED: "dark_kitchen_stove_mirrored",
	WindowLook.LIT_BATHROOM_TOWELS: "lit_bathroom_towels", WindowLook.DARK_BATHROOM_TOWELS: "dark_bathroom_towels",
	WindowLook.LIT_BATHROOM_TOWELS_MIRRORED: "lit_bathroom_towels_mirrored",
	WindowLook.DARK_BATHROOM_TOWELS_MIRRORED: "dark_bathroom_towels_mirrored",
	WindowLook.LIT_BATHROOM_MIRROR: "lit_bathroom_mirror", WindowLook.DARK_BATHROOM_MIRROR: "dark_bathroom_mirror",
	WindowLook.LIT_BATHROOM_MIRROR_MIRRORED: "lit_bathroom_mirror_mirrored",
	WindowLook.DARK_BATHROOM_MIRROR_MIRRORED: "dark_bathroom_mirror_mirrored",
	WindowLook.LIT_BATHROOM_SHOWER: "lit_bathroom_shower", WindowLook.DARK_BATHROOM_SHOWER: "dark_bathroom_shower",
	WindowLook.LIT_BATHROOM_SHOWER_MIRRORED: "lit_bathroom_shower_mirrored",
	WindowLook.DARK_BATHROOM_SHOWER_MIRRORED: "dark_bathroom_shower_mirrored",
	WindowLook.LIT_LIVING_SHELVES: "lit_living_shelves", WindowLook.DARK_LIVING_SHELVES: "dark_living_shelves",
	WindowLook.LIT_LIVING_SHELVES_MIRRORED: "lit_living_shelves_mirrored",
	WindowLook.DARK_LIVING_SHELVES_MIRRORED: "dark_living_shelves_mirrored",
	WindowLook.LIT_LIVING_DOORWAY: "lit_living_doorway", WindowLook.DARK_LIVING_DOORWAY: "dark_living_doorway",
	WindowLook.LIT_LIVING_DOORWAY_MIRRORED: "lit_living_doorway_mirrored",
	WindowLook.DARK_LIVING_DOORWAY_MIRRORED: "dark_living_doorway_mirrored",
	WindowLook.LIT_LIVING_LAMP: "lit_living_lamp", WindowLook.DARK_LIVING_LAMP: "dark_living_lamp",
	WindowLook.LIT_LIVING_LAMP_MIRRORED: "lit_living_lamp_mirrored",
	WindowLook.DARK_LIVING_LAMP_MIRRORED: "dark_living_lamp_mirrored",
	WindowLook.LIT_LIVING_BOOKS: "lit_living_books", WindowLook.DARK_LIVING_BOOKS: "dark_living_books",
	WindowLook.LIT_LIVING_BOOKS_MIRRORED: "lit_living_books_mirrored",
	WindowLook.DARK_LIVING_BOOKS_MIRRORED: "dark_living_books_mirrored",
	WindowLook.LIT_BEDROOM_DRAWERS: "lit_bedroom_drawers", WindowLook.DARK_BEDROOM_DRAWERS: "dark_bedroom_drawers",
	WindowLook.LIT_BEDROOM_DRAWERS_MIRRORED: "lit_bedroom_drawers_mirrored",
	WindowLook.DARK_BEDROOM_DRAWERS_MIRRORED: "dark_bedroom_drawers_mirrored",
	WindowLook.LIT_BEDROOM_BED: "lit_bedroom_bed", WindowLook.DARK_BEDROOM_BED: "dark_bedroom_bed",
	WindowLook.LIT_BEDROOM_BED_MIRRORED: "lit_bedroom_bed_mirrored",
	WindowLook.DARK_BEDROOM_BED_MIRRORED: "dark_bedroom_bed_mirrored",
	WindowLook.LIT_BLIND: "lit_blind", WindowLook.DARK_BLIND: "dark_blind", WindowLook.LIT_CAT: "lit_cat",
	WindowLook.DARK_CAT: "dark_cat", WindowLook.LIT_DRAWN: "lit_drawn", WindowLook.DARK_DRAWN: "dark_drawn",
	WindowLook.LIT_FLOWERS: "lit_flowers", WindowLook.DARK_FLOWERS: "dark_flowers",
	WindowLook.LIT_SHUTTERS: "lit_shutters", WindowLook.DARK_SHUTTERS: "dark_shutters",
	WindowLook.LIT_COOLER: "lit_cooler", WindowLook.DARK_COOLER: "dark_cooler",
	WindowLook.BOARDED: "boarded", WindowLook.BROKEN: "broken", WindowLook.BURNT: "burnt",
	WindowLook.BURNT_UNDER_THE_LEDGE: "burnt_top", WindowLook.SEALED: "sealed",
	WindowLook.TALL_LIT_LIVING_SHELVES: "tall_lit_living_shelves",
	WindowLook.TALL_DARK_LIVING_SHELVES: "tall_dark_living_shelves",
	WindowLook.TALL_LIT_LIVING_DOORWAY: "tall_lit_living_doorway",
	WindowLook.TALL_DARK_LIVING_DOORWAY: "tall_dark_living_doorway",
	WindowLook.TALL_LIT_BEDROOM_DRAWERS: "tall_lit_bedroom_drawers",
	WindowLook.TALL_DARK_BEDROOM_DRAWERS: "tall_dark_bedroom_drawers",
	WindowLook.TALL_LIT_BEDROOM_BED: "tall_lit_bedroom_bed",
	WindowLook.TALL_DARK_BEDROOM_BED: "tall_dark_bedroom_bed", WindowLook.TALL_BURNT: "tall_burnt",
	WindowLook.TALL_BURNT_UNDER_THE_LEDGE: "tall_burnt_top",
	WindowLook.LIT_BATHROOM_WASHING: "lit_bathroom_washing", WindowLook.DARK_BATHROOM_WASHING: "dark_bathroom_washing",
	WindowLook.LIT_BATHROOM_WASHING_MIRRORED: "lit_bathroom_washing_mirrored",
	WindowLook.DARK_BATHROOM_WASHING_MIRRORED: "dark_bathroom_washing_mirrored",
	WindowLook.LIT_BEDROOM_AIRING: "lit_bedroom_airing", WindowLook.DARK_BEDROOM_AIRING: "dark_bedroom_airing",
	WindowLook.LIT_BEDROOM_AIRING_MIRRORED: "lit_bedroom_airing_mirrored",
	WindowLook.DARK_BEDROOM_AIRING_MIRRORED: "dark_bedroom_airing_mirrored",
	WindowLook.LIT_LIVING_SHELVES_FILM: "lit_living_shelves_film",
	WindowLook.DARK_LIVING_SHELVES_FILM: "dark_living_shelves_film",
	WindowLook.LIT_LIVING_DOORWAY_FILM: "lit_living_doorway_film",
	WindowLook.DARK_LIVING_DOORWAY_FILM: "dark_living_doorway_film",
}
## The windows with a box of flowers on the sill outside.
const _WITH_A_BOX: Array[WindowLook] = [
	WindowLook.LIT_KITCHEN_TABLE_MIRRORED, WindowLook.DARK_KITCHEN_TABLE_MIRRORED,
	WindowLook.LIT_KITCHEN_REFRIGERATOR, WindowLook.DARK_KITCHEN_REFRIGERATOR, WindowLook.LIT_KITCHEN_STOVE_MIRRORED,
	WindowLook.DARK_KITCHEN_STOVE_MIRRORED, WindowLook.LIT_LIVING_LAMP_MIRRORED,
	WindowLook.DARK_LIVING_LAMP_MIRRORED, WindowLook.LIT_LIVING_BOOKS_MIRRORED,
	WindowLook.DARK_LIVING_BOOKS_MIRRORED, WindowLook.LIT_BEDROOM_DRAWERS_MIRRORED,
	WindowLook.DARK_BEDROOM_DRAWERS_MIRRORED, WindowLook.LIT_FLOWERS, WindowLook.DARK_FLOWERS,
	WindowLook.LIT_BEDROOM_AIRING_MIRRORED, WindowLook.DARK_BEDROOM_AIRING_MIRRORED,
]
const _CAGES: Dictionary[Cage, String] = {
	Cage.BOX: "box", Cage.MESH: "mesh", Cage.BELLY: "belly",
}
const _STRIPS: Dictionary[Strip, String] = {
	Strip.FOOT: "plinth", Strip.BAND: "course", Strip.LEDGE: "cornice", Strip.NOTCHED: "notched",
}
const _STRIP_FEET: Dictionary[Strip, float] = {
	Strip.FOOT: 12.0, Strip.BAND: 68.0, Strip.LEDGE: 12.0, Strip.NOTCHED: 24.0,
}
const _RELIEFS: Dictionary[Relief, String] = {
	Relief.OX: "ox", Relief.EAGLE: "eagle", Relief.WREATHS: "wreaths",
}
const _ORNAMENTS: Dictionary[Ornament, String] = {
	Ornament.HEAD_WITH_A_VISOR: "head_visor", Ornament.HEAD_IN_RIBS: "head_ribbed", Ornament.LION: "lion",
}
const _ROOF_EDGES: Dictionary[RoofEdge, String] = {
	RoofEdge.WEST: "side_west", RoofEdge.EAST: "side_east", RoofEdge.BACK: "back",
	RoofEdge.CORNER_WEST: "corner_west", RoofEdge.CORNER_EAST: "corner_east",
}
const _ROOF_EDGE_FEET: Dictionary[RoofEdge, Vector2] = {
	RoofEdge.WEST: Vector2(0.0, 32.0), RoofEdge.EAST: Vector2(0.0, 32.0), RoofEdge.BACK: Vector2(0.0, 8.0),
	RoofEdge.CORNER_WEST: Vector2(0.0, 8.0), RoofEdge.CORNER_EAST: Vector2(0.0, 8.0),
}
const _ORNAMENT_FEET: Dictionary[Ornament, Vector2] = {
	Ornament.HEAD_WITH_A_VISOR: Vector2(16.0, 40.0), Ornament.HEAD_IN_RIBS: Vector2(16.0, 40.0),
	Ornament.LION: Vector2(12.0, 18.0),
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

const _STONE_STRIPS: Dictionary[StoneStrip, String] = {
	StoneStrip.ROUND_FOOT: "base", StoneStrip.CORNICE: "stone_ledge", StoneStrip.BALUSTRADE: "balustrade",
}
const _STONE_STRIP_FEET: Dictionary[StoneStrip, float] = {
	StoneStrip.ROUND_FOOT: 12.0, StoneStrip.CORNICE: 74.0, StoneStrip.BALUSTRADE: 80.0,
}
const _ENTRANCES: Dictionary[Entrance, String] = {
	Entrance.WITH_A_VASE: "vase", Entrance.FRAMING_THE_WINDOW: "framed", Entrance.UNDER_A_FACE: "face",
}
const _ENTRANCE_FEET: Dictionary[Entrance, float] = {
	Entrance.WITH_A_VASE: 104.0, Entrance.FRAMING_THE_WINDOW: 130.0, Entrance.UNDER_A_FACE: 88.0,
}
const _ENTRANCE_DOORS: Dictionary[Entrance, Rect2] = {
	Entrance.WITH_A_VASE: Rect2(48.0, -53.0, 32.0, 53.0), Entrance.FRAMING_THE_WINDOW: Rect2(47.0, -51.0, 34.0, 51.0),
	Entrance.UNDER_A_FACE: Rect2(46.0, -46.0, 36.0, 46.0),
}
const _SURROUNDS: Dictionary[Surround, String] = {
	Surround.ROUND: "round", Surround.POINTED: "pointed", Surround.GARLAND: "garland",
}
const _BAY_RELIEFS: Dictionary[BayRelief, String] = {
	BayRelief.HORNS_OF_PLENTY: "horns", BayRelief.WINGED_FIGURE: "roundel",
}

## The opening of a house's door, hers too, and of a window, a tall one and a shop's door and window.
const _DOORWAY := Rect2(16.0, -54.0, 32.0, 54.0)
const _SASHES := Rect2(19.0, -53.0, 26.0, 33.0)
const _TALL_SASHES := Rect2(19.0, -55.0, 26.0, 44.0)
const _SHOP_DOOR := Rect2(7.0, -54.0, 32.0, 53.0)
const _SHOP_WINDOW := Rect2(47.0, -54.0, 74.0, 44.0)
## What is open between a portico's two columns.
const _PORCH := Rect2(40.0, -55.0, 48.0, 35.0)

## How high over the sidewalk the top of the ledge of a house of one floor is, in px, where the soot on its face ends:
## over it lies the roof, which no soot of the wall reaches.
const _LEDGE_TOP := FLOOR + 7.0

# -------------------------------------------------------------------- in a bay ---

## A house's door, in a bay of its own, `dark` with the power out. The burnt one has no light, and the soot of a
## floor above it, which on a house of one floor, `under_the_ledge`, ends on the ledge (`_LEDGE_TOP`).
static func door(which: Door, dark := false, under_the_ledge := false) -> Part:
	var foot := Vector2(0.0, 90.0) if which == Door.BURNT else Vector2(0.0, 84.0)
	var end := _DARK if dark and which != Door.BURNT else ""
	var made := Part.new("door_" + _DOORS[which] + end, foot).with_openings([_DOORWAY]).with_bare_wall(10.0, 3.0)
	return made.up_to(_LEDGE_TOP) if under_the_ledge and which == Door.BURNT else made

## A house's door boarded up from its sill to right under the glass over it, where nobody lives any more: no light, and
## a sheet hangs on its boards, as high as on the wall.
static func boarded_door(which: Door) -> Part:
	assert(which != Door.BURNT, "a burnt door has boards of its own")
	return Part.new("door_" + _DOORS[which] + "_boarded", Vector2(0.0, 84.0)).with_bare_wall(10.0, 3.0) \
			.with_places([Vector2(32.0, 0.0)])

## The portico of a public building, over two bays. It rises 17 px over its floor, and the soot over the burnt
## one 36, so on the floor above no window stands in its two bays. A public building of one floor has one too,
## `under_the_ledge`: burnt it has no soot over it there, where the ledge and the roof are and no wall. There is
## no light in any of them.
static func portico(burnt := false, under_the_ledge := false) -> Part:
	var sooty := burnt and not under_the_ledge
	var end := "" if not burnt else "_burnt" if sooty else "_burnt_top"
	return Part.new("portico" + end, Vector2(-8.0, 120.0 if sooty else 92.0), 2) \
			.with_openings([_PORCH]).with_bare_wall(19.0, 19.0)

## A shop, over two bays. Two sheets hang before an open one's window, 6 px lower, on its glass; a
## closed one takes four, on its door and side by side over its window. A sign goes at the window's western place, over
## the same tile of sidewalk whether the shop is open or closed. The shade at its wall's foot runs 8 px past its bays on
## each side, over the next parts' wall, and is cut at the house's end (`Part.piece_on_a_house()`). An open one
## is `dark` with the power out; a closed one has no light.
static func shop(goods: Goods, trade: Trade, dark := false) -> Part:
	var end := _DARK if dark and trade in [Trade.AWNING, Trade.BOARD] else ""
	var made := Part.new("shop_" + _GOODS[goods] + _TRADES[trade] + end, Vector2(8.0, 80.0), 2)
	var on_the_shut_front: Array[Vector2] = [Vector2(23.0, 0.0), Vector2(62.0, 0.0), Vector2(86.0, 0.0),
			Vector2(110.0, 0.0)]
	match trade:
		Trade.SHUT:
			return made.with_places(on_the_shut_front, on_the_shut_front[1])
		Trade.BOARDED:
			return made.with_places(on_the_shut_front, on_the_shut_front[1])
	return made.with_openings([_SHOP_DOOR, _SHOP_WINDOW])\
			.with_places([Vector2(58.0, 6.0), Vector2(110.0, 6.0)], Vector2(58.0, 6.0))

## A shop after a fire, one picture whatever it sold, with the soot of a floor above it, which on a house of one
## floor, `under_the_ledge`, ends on the ledge (`_LEDGE_TOP`).
static func burnt_shop(under_the_ledge := false) -> Part:
	var made := Part.new("shop_burnt", Vector2(8.0, 96.0), 2).with_openings([_SHOP_DOOR, _SHOP_WINDOW])
	return made.up_to(_LEDGE_TOP) if under_the_ledge else made

## A window, on a ground floor behind its bars (`has_bars()`), on any other without. One with a cooling machine has
## its house's `cage` for bars there, and every other look is the same for each cage. **A boarded one is the same on every
## floor**: its boards are nailed on from outside, before a ground floor's bars, so that a sheet hangs on boards there and
## never on iron.
static func window(look: WindowLook, on_the_ground_floor: bool, cage := Cage.BOX) -> Part:
	assert(not on_the_ground_floor or has_bars(look) or look == WindowLook.BOARDED, "no ground floor has such a window")
	var bars := "_" + _CAGES[cage] if has_a_machine(look) else "_bars" if has_bars(look) else ""
	var name := "window_" + _WINDOWS[look] + (bars if on_the_ground_floor else "")
	var burnt := look in [WindowLook.BURNT, WindowLook.BURNT_UNDER_THE_LEDGE, WindowLook.TALL_BURNT,
			WindowLook.TALL_BURNT_UNDER_THE_LEDGE]
	var made := Part.new(name, Vector2(0.0, 90.0 if burnt else 66.0)) \
			.with_openings([_TALL_SASHES if _is_tall(look) else _SASHES]).with_bare_wall(15.0, 15.0) \
			.with_horns(Vector2(HALF_BAY, -33.0))
	if look == WindowLook.BOARDED:
		made.with_bare_wall(14.0, 14.0).with_places([Vector2(HALF_BAY, 0.0)])
	return made if burnt else made.behind_the_ledge()

## Whether `picture` is a window's with its lamp on, and whether it is one's with its lamp off (`window()`).
static func is_a_lit_window(picture: StringName) -> bool:
	return picture.contains("window_lit_") or picture.contains("window_tall_lit_")

static func is_a_dark_window(picture: StringName) -> bool:
	return picture.contains("window_dark_") or picture.contains("window_tall_dark_")

## The picture of the same window with its lamp off, for one with it on.
static func dark_window_of(lit: StringName) -> StringName:
	assert(is_a_lit_window(lit), "only a lit window has a dark one")
	return StringName(String(lit).replace("_lit_", "_dark_"))

## Whether a window shows the bars of a ground floor: every one that stands there but a boarded one, whose boards
## hide them.
static func has_bars(look: WindowLook) -> bool:
	return look <= WindowLook.BURNT_UNDER_THE_LEDGE and look != WindowLook.BOARDED

## Whether a cooling machine stands in a window.
static func has_a_machine(look: WindowLook) -> bool:
	return look in [WindowLook.DARK_COOLER, WindowLook.LIT_COOLER]

## Whether a window may stand in the two bays of a fire escape, on a floor with a landing. The landing hangs
## right under the sill, so nothing stands out over it in the way of who steps out: no cooling machine and no
## flowers; and no tall window, whose sill is 9 px lower.
static func stands_behind_an_escape(look: WindowLook) -> bool:
	return not _is_tall(look) and not has_a_machine(look) \
			and look not in _WITH_A_BOX

static func _is_tall(look: WindowLook) -> bool:
	return look >= WindowLook.TALL_LIT_LIVING_SHELVES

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

## Whether a window of an upper floor leaves the wall under its sill free, down to the line of its floor. **A tall one
## does not**: its balcony and sill come down to 4 px over that line, where a machine through the wall
## (`wall_machine()`), the small horns of plenty (`small_relief()`) and the balustrade's rail (`stone_strip()`) are. None
## of the three goes under one. A cornice is clear of it.
static func leaves_the_wall_under_it(look: WindowLook) -> bool:
	return not _is_tall(look)

## A cooling machine that goes through the wall right under the window `window_over`, its ground point the window's,
## or null where that window does not leave it the wall (`leaves_the_wall_under_it()`). It
## stands on an upper floor alone, since on the ground floor the stone at the wall's foot is there, and in no bay of a
## fire escape, whose landing is there. On the first floor over the ground one, `within_reach` of the street, it has a
## grille. On a house that burns or is burnt it is the `burnt` one, blackened, its grille rusty.
static func wall_machine(window_over: WindowLook, within_reach: bool, burnt := false) -> Part:
	if not leaves_the_wall_under_it(window_over):
		return null
	var end := ("_caged" if within_reach else "") + _burnt(burnt)
	return Part.new("wall_cooler" + end, Vector2(-16.0, 16.0)).behind_the_ledge()

## The bricks of a wall, near white, to be multiplied by a house's color: a pattern of four bays by three
## floors that meets itself on every side.
static func bricks() -> Part:
	return Part.new("bricks", Vector2(0.0, 3.0 * FLOOR), 4).behind_the_ledge()

## A strip of stone in the bay number `bay` of a house, which a burnt house's pictures take turns by.
static func strip(which: Strip, burnt := false, bay := 0) -> Part:
	var end := ""
	if burnt:
		end = "_burnt" if which == Strip.FOOT else ("_burnt_a" if posmod(bay, 2) == 0 else "_burnt_b")
	return Part.new(_STRIPS[which] + end, Vector2(0.0, _STRIP_FEET[which])).behind_the_ledge()

## A floor's length of the rain pipe down a house's side: the one that ends on the sidewalk, or one of an
## upper floor. Its middle is 8 px east of its ground point, and 4 px inside the house at either end
## (`Part.at_the_end()`).
static func pipe(on_the_ground_floor: bool, burnt := false) -> Part:
	var name := ("pipe" if on_the_ground_floor else "pipe_on") + ("_burnt" if burnt else "")
	return Part.new(name, Vector2(0.0, FLOOR)).with_ends(-4.0, -12.0).behind_the_ledge()

## The dark line of 1 px down a house's side, a floor of it, the same at both ends (`Part.at_the_end()`) and on
## a burnt house. Two houses side by side each have theirs.
static func edge() -> Part:
	return Part.new("edge", Vector2(0.0, FLOOR), 0).with_ends(0.0, -1.0).behind_the_ledge()

# ------------------------------------------------------- a public building's stone ---

## A floor of smooth stone in large blocks over four bays, laid on the bricks of the lowest floor, seldom of the lowest
## two, and then only where there are three. Each floor and every four bays of it meet the next.
static func smooth_stone(burnt := false) -> Part:
	return Part.new("stone_wall" + _burnt(burnt), Vector2(0.0, FLOOR), 4).behind_the_ledge()

## A strip of the smooth stone. **The two lines where the brick begins are laid at the stone's uppermost floor**, in
## the place of the band there: they run over the line of the floor above, and end under its windows' sills; the
## balustrade only where each `leaves_the_wall_under_it()`.
static func stone_strip(which: StoneStrip, burnt := false) -> Part:
	return Part.new(_STONE_STRIPS[which] + _burnt(burnt), Vector2(0.0, _STONE_STRIP_FEET[which])) \
			.behind_the_ledge()

## The stones of a house's corner, a floor of them at one end of it (`Part.at_the_end()`), over 15 px of the wall. A
## house has them or a rain pipe at an end, not both.
static func corner_stones(east: bool, burnt := false) -> Part:
	return Part.new("quoins_" + ("east" if east else "west") + _burnt(burnt), Vector2(0.0, FLOOR), 0) \
			.with_ends(0.0, -16.0).behind_the_ledge()

## Whether a part leaves the wall that corner stones take, in a house's first bay or its last whole one.
static func stands_beside_corner_stones(part: Part) -> bool:
	return minf(part.bare_west(), part.bare_east()) >= 15.0

## A way into a public building of two floors or more, over the portico's two bays and in its place. **The window over
## it stands on its middle** (`Part.window_place()`), any that `stands_in_a_surround()`, so the wall over it is not
## bare. The one under a face wants a `surround()` round that window too, laid between the two. No lamp is in them.
static func entrance(which: Entrance, burnt := false) -> Part:
	return Part.new("entrance_" + _ENTRANCES[which] + _burnt(burnt), Vector2(-8.0, _ENTRANCE_FEET[which]), 2) \
			.with_openings([_ENTRANCE_DOORS[which]]).with_bare_wall(18.0, 18.0).with_a_window(Vector2(HALF_BAY, -FLOOR))

## The stone round a window, laid right after the window, whose own lintel and sill it covers. The heavy blocks stand
## before brick or stone on any floor; **the garland rises 4 px over its floor's line**, so it is for a floor with
## smooth stone over it, where no band runs. Beside one there is no wall for a sheet.
static func surround(which: Surround, burnt := false) -> Part:
	var bare := 9.0 if which == Surround.GARLAND else 6.0
	var made := Part.new("surround_" + _SURROUNDS[which] + _burnt(burnt), Vector2(0.0, 80.0)) \
			.with_bare_wall(bare, bare)
	return made if burnt else made.behind_the_ledge()

## Whether a window may stand in a surround or over an entrance: nothing of it stands beside its opening or out before
## its sill, no flowers, machine or planks, and it is no tall one and not the neighbor's. Closed shutters lie in it.
static func stands_in_a_surround(look: WindowLook) -> bool:
	return not _is_tall(look) and not has_a_machine(look) \
			and look not in _WITH_A_BOX and look not in [WindowLook.BOARDED, WindowLook.SEALED]

## A relief in a window's place, on brick or on smooth stone. The winged figure stands on any floor, **the horns of
## plenty only over a window**, with one in their bay on the floor under them, and so never over a way in.
static func bay_relief(which: BayRelief, burnt := false) -> Part:
	var bare := 8.0 if which == BayRelief.HORNS_OF_PLENTY else 10.0
	return Part.new("relief_" + _BAY_RELIEFS[which] + _burnt(burnt), Vector2(0.0, 60.0)) \
			.with_bare_wall(bare, bare).behind_the_ledge()

## The same relief at the size it has on a real house, 22 px wide, its ground point under its middle, as a sheet's
## is. **The winged figure stands on the line between two windows**, as high up as they are, where
## there is `WALL_FOR_A_SIGN` and in the place of a sheet, on brick or smooth stone and on any floor; never on a line
## with a `pier()`. **The horns of plenty stand over a window** (`Part.horns_place()`) with one over it that
## `leaves_the_wall_under_it()`, on smooth stone that runs on there or on the brick over the band; not under the
## stone's uppermost line, whose cornice or balustrade is there, and with no surround round the window and no
## `wall_machine()` there. A house has small ones or a big one, not both.
static func small_relief(which: BayRelief, burnt := false) -> Part:
	var foot := 50.0 if which == BayRelief.HORNS_OF_PLENTY else 54.0
	return Part.new("relief_" + _BAY_RELIEFS[which] + "_small" + _burnt(burnt), Vector2(16.0, foot), 0) \
			.behind_the_ledge()

# ------------------------------------------------------- a public building's carved stone ---

## The relief that fills the wall over a portico, on the first floor over it and in its two bays, where no window
## stands, straight on the bricks. It is laid before the portico, whose gable covers the middle of its foot.
static func over_the_portico(which: Relief, burnt := false) -> Part:
	return Part.new("over_portico_" + _RELIEFS[which] + _burnt(burnt), Vector2(-8.0, 62.0), 2).behind_the_ledge()

## What stands at the ledge. **Its ground point is on the wall's head, on the line between two bays**, and it stands
## out over the ledge and up before the roof. On a house of one floor it ends over the height a sheet hangs at.
static func on_the_ledge(which: Ornament, burnt := false) -> Part:
	return Part.new(_ORNAMENTS[which] + _burnt(burnt), _ORNAMENT_FEET[which], 0)

## The eagle crouched on its base at the ledge, `along` px from the west end of a building `building_width` px wide,
## its ground point as `on_the_ledge()` has it. **It looks outward, away from the building's middle**: to the west on
## the west half, to the east on the east half (inbox #2631: "consistently facing outward"), one that stands alone
## too. Only right on the middle there is no outward, and it looks to the west, as the eagle over the portico does.
static func gargoyle(along: float, building_width: float, burnt := false) -> Part:
	var way := "east" if along > building_width * 0.5 else "west"
	return Part.new("gargoyle_" + way + _burnt(burnt), Vector2(20.0, 42.0), 0)

## A floor's length of the pier under a head, on the line between two bays: the lowest, which ends on a bracket over
## the ground floor, so that a sheet has its wall there, or one of a floor over it. A house of one floor has none.
static func pier(is_the_lowest: bool, burnt := false) -> Part:
	var name := "pier_foot" if is_the_lowest else "pier"
	return Part.new(name + _burnt(burnt), Vector2(16.0, FLOOR), 0).behind_the_ledge()

## The notched edge round a roof whose front has `Strip.NOTCHED`, a tile at a time, laid before the front. **A side's
## ground point is the south-west corner of its tile, that of the back and of a corner is on the roof's last row** at
## the west end of its tile. The back's teeth stand `NOTCHES_OVER_THE_ROOF` over that row, and between them one sees what
## is behind the house. A corner lies in the place of the back's first and last tile and of a side's end: it reaches 24 px
## under the roof's last row, and a side is laid from the wall's head up to there. The teeth stand every half tile, so
## half a side's tile, its south one, ends on a whole tooth. The shade each throws on the roof falls to the south-west.
static func round_the_roof(which: RoofEdge, burnt := false) -> Part:
	return Part.new("notched_" + _ROOF_EDGES[which] + _burnt(burnt), _ROOF_EDGE_FEET[which], 0)

static func _burnt(burnt: bool) -> String:
	return "_burnt" if burnt else ""

# -------------------------------------------------------------------- her front ---

## The door of her house, in the light of her steps and gardens: shut or open, sealed after the raid or not, and
## `dark` with the power out.
static func her_door(open: bool, sealed: bool, dark := false) -> Part:
	var name := "her_door_" + ("sealed_open" if open and sealed else "open" if open else "sealed" if sealed else "shut")
	return Part.new(name + (_DARK if dark else ""), Vector2(0.0, 84.0)).with_openings([_DOORWAY]).with_bare_wall(10.0, 3.0)

## The front garden on one side of her steps, two bays wide, with the foot of the house behind it and its gate. Its
## ground point is on the edge of the sidewalk, 64 px before the wall's foot. The steps between the two are the
## ground's (`GroundPaving`).
static func her_garden(east: bool) -> Part:
	return Part.new("her_garden_" + ("east" if east else "west"), Vector2(0.0 if east else 4.0, 116.0), 2)

## The shadow of both gardens on the sidewalk, white, to be tinted as every long shadow is. It is laid from
## the western garden's ground point, under everything that stands there, and has a gap where her steps lie.
static func her_gardens_shadow() -> Part:
	return Part.new("her_gardens_shadow", Vector2(12.0, 44.0), 5)

# ----------------------------------------------------------- what is pasted and sprayed ---

## A whole sheet. Its ground point is the sidewalk's line under its middle.
static func sheet(which: Sheet) -> Part:
	return Part.new("poster_" + _SHEETS[which], Vector2(16.0, 54.0), 0)

## The same sheet torn one of `TEARS` ways.
static func torn_sheet(which: Sheet, tear: int) -> Part:
	return Part.new("poster_%s_torn_%s" % [_SHEETS[which], "abc"[posmod(tear, TEARS)]], Vector2(16.0, 54.0), 0)

## A sign of the resistance in one of the pairs of `Palette.GRAFFITI_PAIRS`, as paint on what it is sprayed on.
static func sprayed(which: GraffitiLook.Sign, pair: int, on: Ground) -> Part:
	assert(on != Ground.GLASS, "no paint holds on glass")
	return Part.new("sign_%s_%d_%s" % [_SIGNS[which], _pair(pair), _GROUNDS[on]], Vector2(16.0, 54.0), 0)

## The small sprout, which stays on the sheet: the one sign over a sheet on an open shop's glass.
static func small_sprout(pair: int) -> Part:
	return Part.new("sign_small_sprout_%d_paper" % _pair(pair), Vector2(11.0, 45.0), 0)

static func _pair(pair: int) -> int:
	return posmod(pair, Palette.GRAFFITI_PAIRS.size())
