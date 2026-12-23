class_name PublicFront
extends RefCounted
## **What of stone one public building wears**: which of the seven fronts it is (`Look`), and by its own roll how many
## of its floors are smooth stone, what runs over them, which windows have stone round them, and what is carved in the
## wall and stands on its ledge (docs/todo/2026-12-14-sandy-penguin/plan.md, section 13; `docs/CITY.md`, "A public
## building wears one of seven fronts"). `Building` asks it for each part and hands them to `HouseFront`.
##
## **A value, dealt once**: the same look, roll and size give the same front. It holds no scene and nothing of a day: a
## fire is handed in with each question. Places are measured from the front's foot, as `HouseFront`'s are.

## The seven fronts: a portico of columns with a relief over it and nothing more, which is one front under any of the
## three reliefs; the portico with one of the three carved sets (heads on piers beside the ox's skull, the notched edge
## with crouched eagles, lions along the ledge); and an entrance that belongs to the window over it, in place of the
## portico.
enum Look { PORTICO_OX, PORTICO_EAGLE, PORTICO_LION, OX, EAGLE, LION, VASE, FRAMED, FACE }

## The shares of the rolls, each the builder's pick: how many of the fronts with an entrance are brick from the ground,
## and of the rest with three floors have stone on two of them; how many have stones at the corners; how many have stone
## round the windows over the ground floor; how many of these a balustrade rather than a cornice.
const BRICK_FROM_THE_GROUND := 0.2
const TWO_FLOORS_OF_STONE := 0.2
const CORNER_STONES := 0.6
const HEAVY_WINDOWS := 0.6
const BALUSTRADE := 0.5
## Of the same fronts: how many have one big relief, and of the rest a small winged figure and small horns of plenty,
## where there is room for them.
const A_BIG_RELIEF := 0.17
const A_SMALL_FIGURE := 0.6
const SMALL_HORNS := 0.6
## The fewest bays of a front with heads on piers, with corner stones or with a big relief: beside the way in's two
## there is one on each side.
const _LEAST_BAYS := 4
## No bay and floor.
const _NOWHERE := Vector2i(-1, -1)
## How far under the roof's last row the picture of the notched edge's corner ends.
const _CORNER_REACHES := 24.0

const _RELIEFS: Dictionary[Look, CityKit.Relief] = {
	Look.PORTICO_OX: CityKit.Relief.OX, Look.PORTICO_EAGLE: CityKit.Relief.EAGLE, Look.PORTICO_LION: CityKit.Relief.WREATHS,
	Look.OX: CityKit.Relief.OX, Look.EAGLE: CityKit.Relief.EAGLE, Look.LION: CityKit.Relief.WREATHS,
}
const _ENTRANCES: Dictionary[Look, CityKit.Entrance] = {
	Look.VASE: CityKit.Entrance.WITH_A_VASE, Look.FRAMED: CityKit.Entrance.FRAMING_THE_WINDOW,
	Look.FACE: CityKit.Entrance.UNDER_A_FACE,
}

var _look: Look
var _grid: FrontGrid
var _width: float
var _floors: int
var _is_open: Array[bool] = []
var _way_in: int
var _stone_floors := 0
var _corners := false
var _line := CityKit.StoneStrip.CORNICE
var _surrounds: Dictionary[Vector2i, CityKit.Surround] = {}
var _big_relief := CityKit.BayRelief.HORNS_OF_PLENTY
var _big_relief_at := _NOWHERE
var _figure_east_of := _NOWHERE
var _horns_over := _NOWHERE

## The front of a building `width` px wide with `floors` floors, divided by `grid`, whose way in takes the bays `way_in`
## and the one after it, as `look` and the building's own `roll` have it. `is_open` says of a bay whether it is a front's,
## with the street before it and no alley.
func _init(look: Look, roll: int, grid: FrontGrid, width: float, floors: int, way_in: int, is_open: Array[bool]) -> void:
	_look = look
	_grid = grid
	_width = width
	_floors = floors
	_way_in = way_in
	_is_open = is_open
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([roll, "stone"])
	if has_an_entrance():
		_roll_the_stone(rng)
		_roll_the_reliefs(rng)

## Whether a building of `bays` by `floors` may wear `look`, its roof one that ends at one height all round
## (`even_roof`), which the notched edge goes round whole.
static func fits(look: Look, bays: int, floors: int, even_roof: bool) -> bool:
	match look:
		Look.PORTICO_OX, Look.PORTICO_EAGLE, Look.PORTICO_LION:
			return true
		Look.OX:
			return bays >= _LEAST_BAYS
		Look.EAGLE:
			return even_roof
		Look.LION:
			return bays > 2
	return floors > 1

## **Which look each building wears**, by its place among `lots`: `choices` has what each may (`fits()`), none for one
## that is no public building. Each takes one that the fewest in the city are like (`are_alike()`), by `seed_value` and
## its place, and none like that of a lot it touches while it may wear another. A city has few public buildings, so **no
## two of them are alike** until six stand.
static func dealt(lots: Array[Rect2i], choices: Array[Array], seed_value: int) -> Array[int]:
	var found: Array[int] = []
	for i in lots.size():
		var fewest := -1
		var offered: Array[Look] = []
		for look: Look in choices[i]:
			var alike := 0
			for j in i:
				if found[j] >= 0 and are_alike(found[j] as Look, look):
					alike += lots.size() if lots[i].grow(1).intersects(lots[j]) else 1
			if fewest < 0 or alike < fewest:
				fewest = alike
				offered.clear()
			if alike == fewest:
				offered.append(look)
		found.append(-1 if offered.is_empty() else _one_of(offered, hash([seed_value, lots[i].position, "look"])))
	return found

## Whether two looks are the same front to whoever stands before them: with the same carving over the portico, since
## what else a set has stands on the ledge, over the top of the screen there; or with the same entrance; or both the
## portico alone.
static func are_alike(one: Look, other: Look) -> bool:
	if _ENTRANCES.has(one) or _ENTRANCES.has(other):
		return one == other
	return _RELIEFS[one] == _RELIEFS[other] or _is_a_portico_alone(one) and _is_a_portico_alone(other)

static func _is_a_portico_alone(look: Look) -> bool:
	return look <= Look.PORTICO_LION

## One of `offered` by `roll`, the portico alone as often as any other front, whichever relief is over it.
static func _one_of(offered: Array[Look], roll: int) -> Look:
	var alone := offered.filter(_is_a_portico_alone)
	var fronts := offered.size() - maxi(0, alone.size() - 1)
	var which := posmod(roll, fronts)
	# The porticos come first among what is offered, as they do among the looks.
	return offered[posmod(roll / fronts, alone.size())] if which == 0 and not alone.is_empty() \
			else offered[which + offered.size() - fronts]

# --------------------------------------------------------------------- the rolls ---

func _roll_the_stone(rng: RandomNumberGenerator) -> void:
	var from_the_ground := rng.randf() < BRICK_FROM_THE_GROUND
	var two := rng.randf() < TWO_FLOORS_OF_STONE
	var corners := rng.randf() < CORNER_STONES
	var heavy := rng.randf() < HEAVY_WINDOWS
	var balustrade := rng.randf() < BALUSTRADE
	var style := CityKit.Surround.ROUND if rng.randf() < 0.5 else CityKit.Surround.POINTED
	_stone_floors = 0 if from_the_ground else 2 if two and _floors > 2 else 1
	_corners = corners and _stone_floors > 0 and _is_open.size() >= _LEAST_BAYS and not _is_open.has(false)
	if _look == Look.FACE:
		_surrounds[_over_the_way_in()] = style
	# Round the windows of the floor over the stone, or on brick from the ground of the one over the way in.
	var level := maxi(1, _stone_floors)
	if heavy:
		for bay in _is_open.size():
			if _is_open[bay] and not (level == 1 and _is_the_way_in(bay)):
				_surrounds[Vector2i(bay, level)] = style
		if balustrade and _stone_floors > 0:
			_line = CityKit.StoneStrip.BALUSTRADE
	if _stone_floors > 1:
		for bay in range(1, _is_open.size() - 1):
			if _is_open[bay] and not _is_the_way_in(bay):
				_surrounds[Vector2i(bay, 0)] = CityKit.Surround.GARLAND

func _roll_the_reliefs(rng: RandomNumberGenerator) -> void:
	var bays := _is_open.size()
	var big := rng.randf() < A_BIG_RELIEF
	var figure := rng.randf() < A_SMALL_FIGURE
	var horns := rng.randf() < SMALL_HORNS
	var from := rng.randi_range(0, maxi(0, bays - 1))
	for i in bays:
		var bay := (from + i) % bays
		if not _is_open[bay] or _is_the_way_in(bay):
			continue
		var at := Vector2i(bay, 1)
		if big:
			var beside_corners := _corners and _stone_floors > 1 and (bay == 0 or bay == bays - 1)
			if _floors > 1 and bays >= _LEAST_BAYS and not beside_corners and _big_relief_at == _NOWHERE:
				_big_relief_at = at
				_big_relief = CityKit.BayRelief.HORNS_OF_PLENTY if rng.randf() < 0.5 else CityKit.BayRelief.WINGED_FIGURE
				_surrounds.erase(at)
			continue
		if horns and _horns_over == _NOWHERE:
			for level in range(_stone_floors, _floors - 1):
				if not _surrounds.has(Vector2i(bay, level)) and not _surrounds.has(Vector2i(bay, level + 1)):
					_horns_over = Vector2i(bay, level)
					break
		if figure and _figure_east_of == _NOWHERE and bay + 1 < bays and _is_open[bay + 1] and not _is_the_way_in(bay + 1):
			for level in range(1, _floors):
				if not _surrounds.has(Vector2i(bay, level)) and not _surrounds.has(Vector2i(bay + 1, level)):
					_figure_east_of = Vector2i(bay, level)
					break

func _is_the_way_in(bay: int) -> bool:
	return bay == _way_in or bay == _way_in + 1

func _over_the_way_in() -> Vector2i:
	return Vector2i(_way_in, 1)

# --------------------------------------------------------------------- asked for ---

## Whether its way in is one of the three entrances, in place of the portico.
func has_an_entrance() -> bool:
	return _ENTRANCES.has(_look)

## Which entrance it has (`has_an_entrance()`).
func entrance() -> CityKit.Entrance:
	return _ENTRANCES[_look]

## Whether the notched edge runs along its front and round its roof.
func is_notched() -> bool:
	return _look == Look.EAGLE

## Its way in, as the part laid in its two bays.
func way_in(burnt: bool) -> CityKit.Part:
	return CityKit.entrance(entrance(), burnt) if has_an_entrance() else CityKit.portico(burnt, _floors < 2)

## How far the window at `cell`, its bay and floor, stands east of its bay: the one that belongs to an entrance stands
## over the middle of it.
func shift_of_a_window(cell: Vector2i) -> Vector2:
	if not has_an_entrance() or cell != _over_the_way_in():
		return Vector2.ZERO
	return CityKit.entrance(entrance()).window_place() + Vector2(0.0, _grid.floor_height())

## Whether the stone leaves the bay of `cell` its window: not in the way in's two bays on the floor over it, but for the
## one window that belongs to an entrance, and not where a big relief stands.
func leaves_a_window_at(cell: Vector2i) -> bool:
	if cell == _big_relief_at:
		return false
	return cell.y > 1 or not _is_the_way_in(cell.x) or has_an_entrance() and cell == _over_the_way_in()

## Whether the window at `cell` stands in stone, with a surround round it or an entrance under it, and burns so.
func is_in_stone(cell: Vector2i) -> bool:
	return _surrounds.has(cell) or has_an_entrance() and cell == _over_the_way_in()

## Whether the window at `cell` has to keep to its opening and leave the wall under it: in stone, beside the stones of a
## corner, and over the small horns.
func keeps_to_its_opening(cell: Vector2i) -> bool:
	return is_in_stone(cell) or is_beside_corner_stones(cell) or cell == _horns_over + Vector2i(0, 1)

## Whether the window at `cell` stands beside the stones of a corner, where no boards wider than it fit.
func is_beside_corner_stones(cell: Vector2i) -> bool:
	return _corners and cell.y < _stone_floors and (cell.x == 0 or cell.x == _is_open.size() - 1)

## The stone round the window at `cell`, or null.
func surround_at(cell: Vector2i, burnt := false) -> CityKit.Part:
	return CityKit.surround(_surrounds[cell], burnt) if _surrounds.has(cell) else null

## How many floors of the wall are smooth stone, from the ground up.
func stone_floors() -> int:
	return _stone_floors

## Where along the front the stone lies, west end and east end: all along it but in a bay at an alley, which is bricks.
func stone_stretches() -> Array[Vector2]:
	var found: Array[Vector2] = []
	for bay in _is_open.size():
		if not _is_open[bay]:
			continue
		var end := _width if bay == _is_open.size() - 1 else _grid.width_of(bay + 1)
		if not found.is_empty() and is_equal_approx(found[-1].y, _grid.width_of(bay)):
			found[-1].y = end
		else:
			found.append(Vector2(_grid.width_of(bay), end))
	return found

## What runs where the brick begins over the stone.
func line_over_the_stone() -> CityKit.StoneStrip:
	return _line

## Whether the stone has corner stones at both ends, where then no rain pipe runs.
func has_corner_stones() -> bool:
	return _corners

## What is carved in the wall and lies under the ledge, in the order it is laid.
func in_the_wall(burnt: bool) -> Array[HouseFront.Laid]:
	var found: Array[HouseFront.Laid] = []
	if not has_an_entrance() and _floors > 1:
		_add(found, CityKit.over_the_portico(_RELIEFS[_look], burnt), _way_in, 1)
	if _look == Look.OX:
		for level in range(1, _floors):
			for line in _beside_the_way_in():
				_add(found, CityKit.pier(level == 1, burnt), line, level)
	if _big_relief_at != _NOWHERE:
		_add(found, CityKit.bay_relief(_big_relief, burnt), _big_relief_at.x, _big_relief_at.y)
	if _figure_east_of != _NOWHERE:
		_add(found, CityKit.small_relief(CityKit.BayRelief.WINGED_FIGURE, burnt), _figure_east_of.x + 1, _figure_east_of.y)
	if _horns_over != _NOWHERE:
		_add(found, CityKit.small_relief(CityKit.BayRelief.HORNS_OF_PLENTY, burnt), _horns_over.x, _horns_over.y,
				CityKit.window(CityKit.WindowLook.DARK_BLIND, _horns_over.y == 0).horns_place())
	return found

## What stands on the ledge, laid after it: on a line between two bays, and none over the way in's own middle where the
## relief or the portico's gable is right under the ledge.
func on_the_ledge(burnt: bool) -> Array[HouseFront.Laid]:
	var found: Array[HouseFront.Laid] = []
	match _look:
		Look.OX:
			var lines := _beside_the_way_in()
			for i in lines.size():
				_add(found, CityKit.on_the_ledge(CityKit.Ornament.HEAD_WITH_A_VISOR if i == 0
						else CityKit.Ornament.HEAD_IN_RIBS, burnt), lines[i], _floors)
		Look.EAGLE:
			for line in _lines():
				if posmod(line - _way_in, 2) == 0:
					_add(found, CityKit.gargoyle(_grid.width_of(line), _width, burnt), line, _floors)
		Look.LION:
			for line in _lines():
				if line != _way_in + 1 or _floors > 2:
					_add(found, CityKit.on_the_ledge(CityKit.Ornament.LION, burnt), line, _floors)
	return found

## The lines between two whole bays, each by the bay east of it.
func _lines() -> Array[int]:
	var found: Array[int] = []
	found.assign(range(1, _is_open.size()))
	return found

## Those of them at the two sides of the way in.
func _beside_the_way_in() -> Array[int]:
	return _lines().filter(func(line: int) -> bool: return line == _way_in or line == _way_in + 2)

func _add(found: Array[HouseFront.Laid], part: CityKit.Part, bay: int, level: int, by := Vector2.ZERO) -> void:
	found.append(HouseFront.Laid.new(part, Vector2(_grid.width_of(bay), -level * _grid.floor_height()) + by,
			Vector2(0.0, _width)))

# ---------------------------------------------------------------------- the roof ---

## The notched edge round a roof whose last row ends at `end`, over a wall whose head is at `head`, each a y from the
## front's foot: its two sides from the wall's head up to the corners, then the back with a corner at each end.
func round_the_roof(head: float, end: float, burnt: bool) -> Array[HouseFront.Laid]:
	var found: Array[HouseFront.Laid] = []
	# A piece of the edge is half a bay long each way.
	var piece := CityKit.HALF_BAY
	var sides_end := end + _CORNER_REACHES
	var east := _width - piece
	var at := head
	while at > sides_end:
		var height := minf(piece, at - sides_end)
		for side: Vector2 in [Vector2(CityKit.RoofEdge.WEST, 0.0), Vector2(CityKit.RoofEdge.EAST, east)]:
			found.append(HouseFront.Laid.new(CityKit.round_the_roof(int(side.x) as CityKit.RoofEdge, burnt),
					Vector2(side.y, at), Vector2(0.0, _width), Color.WHITE, height))
		at -= piece
	var x := piece
	while x < east:
		found.append(HouseFront.Laid.new(CityKit.round_the_roof(CityKit.RoofEdge.BACK, burnt), Vector2(x, end),
				Vector2(0.0, east)))
		x += piece
	found.append(HouseFront.Laid.new(CityKit.round_the_roof(CityKit.RoofEdge.CORNER_WEST, burnt), Vector2(0.0, end),
			Vector2(0.0, _width)))
	found.append(HouseFront.Laid.new(CityKit.round_the_roof(CityKit.RoofEdge.CORNER_EAST, burnt), Vector2(east, end),
			Vector2(0.0, _width)))
	return found
