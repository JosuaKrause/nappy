class_name WorldMap
extends RefCounted
## **The one map interface every world implements and everything that stands in a world is handed**:
## the city's map (`CityMap`) and the building's (`InteriorMapPlan`). An event manager, each event, the
## crowd, the stroller and the run log are given the map of the world they are in by whoever builds
## them, and ask it every question about the ground: which tile a point is on, whether a mover may
## stand there, whether a line is clear, whether a wall keeps a field from her, and what the ground
## under her does to her walk (`slope_dir_at()`). The map names nothing of the world: getting
## somewhere is the navigator's (`Navigator`, over a map) and drawing something is the world's
## (`WorldContext`), and whoever builds a world hands both on. None of them asks which world it is
## in, so an event indoors walks round the building's walls and sees along its flights by the same
## code that walks it round a café outdoors.
##
## **The questions are answered here, over two answers each map gives about its own ground**: whether
## the ground as built lets a mover onto a tile (`_ground_lets()`), and whether a tile is open to sight
## (`_open()`). The line walk, the wall's depth, the blocked record and the tile conversions are this
## class's, written once for both worlds.
##
## **The street questions answer "no street here" unless a map has streets**: which way a pavement
## faces, which alley or lot a tile is in, whether a car on it gives way. The city answers them; the
## building has no streets and keeps the answers below, so an event that asks one indoors gets the
## answer it gets on a square or a park.
##
## **A `WorldMap` of this class itself is open ground** (`open_ground()`): every tile passable, every
## line clear, no wall and no street. It is what a data rig with no world stands an event or a mover
## on, and what the navigator answers every way straight on (`has_ground()`).

## A tile a sweep has not reached, and one it treats as a wall: two values so a sweep can paint what
## is blocked into its grid before it starts rather than ask per neighbour.
const UNREACHED := -1
const BLOCKED := -2

## The map's size in tiles; zero for open ground, which has no edge (`size_in_tiles()`).
var _size := Vector2i.ZERO
## `_size` in px, worked out by `world_size()` for the size in `_sized_for` and held: the crowd asks it every tick.
var _world_size := Vector2.ZERO
var _sized_for := Vector2i.ZERO
## Where this map's tiles lie, asked once of its lattice (`grid()`).
var _tile_grid: TileGrid = null
## How a length up the screen counts beside one across it on this map (`ground_rule()`), null until asked or handed.
var _ground_rule: GroundRule = null
## The size of every tile of `_tile_grid` where they are all one, zero where they differ, and negative until asked.
var _even_side := Vector2(-1.0, -1.0)
## The lines between the tiles of `_tile_grid`, held by `_held_lines()`.
var _lines_of: TileGrid = null
var _column_lines := PackedFloat64Array()
var _row_lines := PackedFloat64Array()
## What stands on the ground today — a precinct's posts, the closures, the soft seals and every
## stationary solid body — as the one record every mover asks through `passable()`
## (`BlockedLayer`). The ground's own type is the map's (`_ground_lets()`).
var _blocked := BlockedLayer.new()
## Every tile the blocked record holds in `layers` (`Mover`'s layer bits), as one set: the
## ground a flood over another grid is handed as shut (`BlockedLayer.tiles_of()`).
func tiles_shut_to(layers: int) -> Dictionary:
	return _blocked.tiles_of(layers)

## Every mover's move while it stands in this world (`ProposedMoves`), each proposed, checked,
## then committed (`MoveProposal`): the one list a pass over every mover's proposal goes over. A
## mover joins and leaves it through `list_move()` and `unlist_move()`.
var _moves := ProposedMoves.new()
## The pass a body that gives way asks at its own step about the movers on `_moves` that keep
## their course (`SeparationPass`, handed out by `course_keepers()`): the crowd gives way to
## event figures (inbox #884 in plaid-raven).
var _separation := SeparationPass.new(_moves)
## What the crowd's cars and an event's car that takes a whole junction know of each other (`road_share()`).
var _road_share := RoadShare.new()
## This map's fixtures (`fixtures()`): none, until the map that has some lays them.
var _fixtures := CityFixtures.none()
## Bumped by every write to a per-day record that is not a body (the city's holds, soft seals and
## closures); `day_record_version()` answers it.
var _day_record_version := 0

## Puts `move` on the list of moves in this world, standing at `at`.
func list_move(move: MoveProposal, at: Vector2) -> void:
	_moves.join(move, at)

## Takes `move` off the list of moves in this world; a move that is not on it is a no-op.
func unlist_move(move: MoveProposal) -> void:
	_moves.leave(move)

## The pass over the moves on the list that keep their course, which a body that gives way asks
## about each step.
func course_keepers() -> SeparationPass:
	return _separation

## What the crowd's cars and an event's car that takes a whole junction know of each other.
func road_share() -> RoadShare:
	return _road_share

## Every move on the list: what a test reads to confirm what a figure put there, since nothing
## outward carries the list.
func listed_moves() -> ProposedMoves:
	return _moves

## A number a reader only compares with the one its own answer was built from: it changes whenever
## a per-day record that is not a body (a hold, a soft seal, a closure) is written.
func day_record_version() -> int:
	return _day_record_version

## **The city's fixtures, the street trees and the crossings' lamps** (`CityFixtures`): which there are and where, the tiles the day is refused for them, the streets that have one and the one nearest a place.
## The city lays its own (`CityMap.lay_fixtures()`); a map that is no city answers one that holds nothing.
func fixtures() -> CityFixtures:
	return _fixtures

## Open ground: a map with no ground of its own (see the class doc).
static func open_ground() -> WorldMap:
	return WorldMap.new()

## Whether this map has ground of its own. False only for open ground, where the navigator takes every
## step whole and every way straight rather than searching a grid that is not there.
func has_ground() -> bool:
	return false

# ----------------------------------------------------------------- conversion ---

## **Where every tile of this map lies in px**: the street lattice's grid on a map with streets, and on a map with
## none the even grid of `Tuning.TILE_SIZE`. Every conversion between a place and a tile is asked of it, through
## the three methods below or directly, and no reader divides a place by a tile's size (`TileGrid`).
func grid() -> TileGrid:
	if _tile_grid == null:
		var streets := lattice()
		_tile_grid = streets.grid() if streets != null else TileGrid.even()
	return _tile_grid

## **How a length up the screen counts beside one across it on this map** (`GroundRule`), for whoever moves on it: its
## lattice's on a map with streets, and on a map with none the one it was handed (`use_ground_rule()`), or the shipped
## one.
func ground_rule() -> GroundRule:
	if _ground_rule == null:
		var streets := lattice()
		_ground_rule = streets.ground_rule() if streets != null else GroundRule.shipped()
	return _ground_rule

## Hands a map with no streets the run's ground rule, before anything moves on it: the building's, by `main`.
func use_ground_rule(rule: GroundRule) -> void:
	_ground_rule = rule

## The tile a world point is on.
func world_to_tile(world_position: Vector2) -> Vector2i:
	if _tile_grid == null:
		_tile_grid = grid()
	return _tile_grid.tile_at(world_position)

## Centre of a tile in world space.
func tile_to_world(tile: Vector2i) -> Vector2:
	if _tile_grid == null:
		_tile_grid = grid()
	return _tile_grid.middle_of(tile)

## The ground a rect of tiles covers.
func tile_rect_to_world(rect: Rect2i) -> Rect2:
	return grid().rect_of(rect)

## The map's size in world space, where its last tile ends; zero for open ground.
func world_size() -> Vector2:
	if _size != _sized_for:
		_world_size = grid().start_of(_size)
		_sized_for = _size
	return _world_size

## The map's size in tiles; zero for open ground, which has no edge.
func size_in_tiles() -> Vector2i:
	return _size

func in_bounds(tile: Vector2i) -> bool:
	return tile.x >= 0 and tile.y >= 0 and tile.x < _size.x and tile.y < _size.y

# ------------------------------------------------------------ the ground itself ---

## Whether the ground as built lets anybody stand on `tile`: `passable()` for `Mover.lattice()`.
func is_walkable(_tile: Vector2i) -> bool:
	return true

## Whether the ground as built lets a mover stopped by `layers` (`Mover`) onto `tile`: the ground's
## own type, a post, and street ground, as `layers` asks. Each map answers for its own ground.
func _ground_lets(_tile: Vector2i, _layers: int) -> bool:
	return true

## Whether the segment from `from` to `to` meets the closed part of `tile`, a tile `_ground_lets()`
## refuses a mover stopped by `layers`: the whole tile, unless a map's ground is closed over only part
## of a tile (the building's flights, `InteriorMapPlan`), where a line through the open part of it
## passes.
func _ground_stops(_tile: Vector2i, _layers: int, _from: Vector2, _to: Vector2) -> bool:
	return true

## Whether the tile at (`x`, `y`) is open to sight, for `wall_between()`: walkable ground, posts left
## open, since a post blocks a body and not a look.
func _open(_x: int, _y: int) -> bool:
	return true

## Every tile's ground type as one byte a tile, row by row, with `walkable_lut()` saying which bytes
## are walkable: what a sweep over the whole map reads by index rather than by call (`WalkField`).
## Empty for open ground.
func walk_tiles() -> PackedByteArray:
	return PackedByteArray()

## `1` at each byte of `walk_tiles()` that is walkable ground, `0` elsewhere.
func walkable_lut() -> PackedByteArray:
	return PackedByteArray([1])

# ------------------------------------------------------------ the blocked record ---

## **Whether `mover` may stand on `tile`**: the one question every step, line, flood and placement
## asks of the ground, for the layers the mover names (`Mover`). The ground's own type, a post and
## street ground are the map as built (`_ground_lets()`); today's closures, soft seals and bodies are
## the day's blocked record.
func passable(tile: Vector2i, mover: Mover) -> bool:
	var layers := mover.layers_blocked()
	return _ground_lets(tile, layers) and not _blocked.blocks(tile, layers & Mover.ON_RECORD)

## Whether nothing the day lays down that stops `mover` stands on `tile`: its closures, its soft
## seals and its stationary bodies, as far as the mover is stopped by each. `passable()` less the
## ground's own type and the posts, so for a tile the ground lets the mover onto the two are the
## same answer, and this one reads the blocked record alone.
func is_clear_today(tile: Vector2i, mover: Mover) -> bool:
	return not _blocked.blocks(tile, mover.layers_blocked() & Mover.ON_RECORD)

## Tiles a stationary solid body stands on today, as tile -> how many bodies stand there
## (`BlockedLayer.todays_body_tiles()`).
func obstructed_tiles() -> Dictionary:
	return _blocked.todays_body_tiles()

## Whether any stationary solid body stands on a tile today.
func has_solid_bodies() -> bool:
	return not _blocked.todays_body_tiles().is_empty()

## Changes whenever a tile enters or leaves `obstructed_tiles()` or the lanes the bodies shut: a version a reader compares
## with the one its own answer was built from (`BlockedLayer.body_ground_changes()`).
func obstruction_version() -> int:
	return _blocked.body_ground_changes()

## Whether every change of the bodies' ground since `version` is still known by its tile (`BlockedLayer.knows_changes_since()`).
func knows_obstructions_since(version: int) -> bool:
	return _blocked.knows_changes_since(version)

## The tiles where a body, or a lane one shuts, has come or gone since `version`, an `obstruction_version()`
## (`BlockedLayer.body_tiles_changed_since()`).
func obstructions_changed_since(version: int) -> Array[Vector2i]:
	return _blocked.body_tiles_changed_since(version)

## Clears today's solid bodies, once a day.
func clear_day_obstructions() -> void:
	_blocked.clear_bodies()

## Records one body given by the tiles it stands on, under `owner`, an `Object.get_instance_id()` handed
## back later to `release_obstruction()`: it shuts the lanes those tiles name (`ShutLanes.under()`). One that `gives_way` is
## overlooked by whoever chooses the place of a figure to be put down (`Mover.put_down()`).
func obstruct_tiles(owner: int, tiles_covered: Array[Vector2i], gives_way := false) -> void:
	_blocked.obstruct(owner, tiles_covered, ShutLanes.under(lattice(), tiles_covered), gives_way)

## Records one body's footprint and the lanes of the road it shuts under `owner`, as `obstruct_tiles()` does
## one that is known by its tiles alone.
func obstruct_body(owner: int, tiles_covered: Array[Vector2i], lanes_shut: ShutLanes) -> void:
	_blocked.obstruct(owner, tiles_covered, lanes_shut)

## Gives one body's footprint back; an unknown owner is a no-op.
func release_obstruction(owner: int) -> void:
	_blocked.release(owner)

## Whether a stationary solid body is standing on a tile today.
func is_obstructed(tile: Vector2i) -> bool:
	return _blocked.todays_body_tiles().has(tile)

# ---------------------------------------------------------------------- lines ---

## **Whether the straight line from `from` to `to` crosses only ground `mover` may enter**
## (`passable()`, `Mover.lattice()` when none is named): every tile the segment enters is asked,
## found by stepping from one tile boundary to the next along it rather than by sampling, so a line
## that clips a wall's corner by a pixel is blocked however short it is, and a line through a corner
## point exactly asks both tiles beside it. **The line a pursuer notices her along, lunges along and
## catches her along** (`EventInstance.Figure.clear_line_to()`), and the line day 13's waiting guard is
## placed to have from the roadblock he guards (`ResistanceDirector._roadblock_guard_spot()`) — one
## walk, so a spot chosen for its line is one his notice sees from (leafy-puffin, inbox #648), but for a large
## garbage heap on it, which the choice overlooks (`Mover.put_down()`) and his notice does not.
## Stricter than `wall_between()`, which asks how deep into a wall a line runs.
##
## **The day's solids stop it like a wall, with two ends left out.** A line from inside a solid it
## starts in sees out of it — a guard at the middle of his own band — and the tile it ends on is where
## the other one stands, so a body that covers the middle of her tile does not hide her from a man
## beside her. Everything between is asked: a pursuer neither notices nor reaches her through a café,
## a barrier or a seal.
##
## **`own_tiles` are tiles the line's owner stands on** (a guard's own band, `EventInstance.Figure.clear_line_to()`):
## the day's solids are not asked there, so he sees out of the band he belongs to however far he has
## stepped from its middle, and only that band; another body, a building or a café still stops it.
func clear_line(from: Vector2, to: Vector2, mover: Mover = null, own_tiles := {}) -> bool:
	return _line_is_clear(from, to, mover if mover else Mover.lattice(), true, own_tiles)

## Whether the swept step from `from` to `to` crosses only ground `mover` may enter, its landing tile
## included: `clear_line()` without the far end left out, what `Navigator.step()` asks.
func step_is_clear(from: Vector2, to: Vector2, mover: Mover) -> bool:
	return _line_is_clear(from, to, mover, false)

## `clear_line()` and `step_is_clear()`: the same tile walk, the far end's tile left out of the day's
## layers only for a line to somebody (`to_somebody`).
func _line_is_clear(from: Vector2, to: Vector2, mover: Mover, to_somebody: bool,
		own_tiles := {}) -> bool:
	if not has_ground():
		return true
	var layers := mover.layers_blocked()
	var today := layers & Mover.LEFT_FROM_INSIDE
	var tile := world_to_tile(from)
	if not _ground_lets(tile, layers) and _ground_stops(tile, layers, from, to):
		return false
	# Inside a solid of the day's it starts in: those layers are not asked until it is out.
	var leaving := today != 0 and _blocked.blocks(tile, today) and not own_tiles.has(tile)
	var last := world_to_tile(to)
	var delta := to - from
	if _tile_grid == null:
		_tile_grid = grid()
	if _even_side.x < 0.0:
		_even_side = _tile_grid.even_side()
	var tile_px := _even_side
	var even := tile_px.x > 0.0
	var columns := _tile_grid.columns()
	var rows := _tile_grid.rows()
	var step := Vector2i(int(signf(delta.x)), int(signf(delta.y)))
	# The fraction of the segment at which it next crosses a vertical (x) or horizontal (y) tile
	# boundary.
	var next_x := INF if step.x == 0 else \
			((float(tile.x + maxi(step.x, 0)) * tile_px.x if even \
			else columns.start_of(tile.x + maxi(step.x, 0))) - from.x) / delta.x
	var next_y := INF if step.y == 0 else \
			((float(tile.y + maxi(step.y, 0)) * tile_px.y if even \
			else rows.start_of(tile.y + maxi(step.y, 0))) - from.y) / delta.y
	while minf(next_x, next_y) <= 1.0:
		if is_equal_approx(next_x, next_y):
			for side: Vector2i in [tile + Vector2i(step.x, 0), tile + Vector2i(0, step.y)]:
				if not _ground_lets(side, layers) and _ground_stops(side, layers, from, to):
					return false
				if today != 0 and not leaving and _blocked.blocks(side, today) \
						and not own_tiles.has(side) and not (to_somebody and side == last):
					return false
			tile += step
			next_x = INF if step.x == 0 else \
			((float(tile.x + maxi(step.x, 0)) * tile_px.x if even \
			else columns.start_of(tile.x + maxi(step.x, 0))) - from.x) / delta.x
			next_y = INF if step.y == 0 else \
			((float(tile.y + maxi(step.y, 0)) * tile_px.y if even \
			else rows.start_of(tile.y + maxi(step.y, 0))) - from.y) / delta.y
		elif next_x < next_y:
			tile.x += step.x
			next_x = INF if step.x == 0 else \
			((float(tile.x + maxi(step.x, 0)) * tile_px.x if even \
			else columns.start_of(tile.x + maxi(step.x, 0))) - from.x) / delta.x
		else:
			tile.y += step.y
			next_y = INF if step.y == 0 else \
			((float(tile.y + maxi(step.y, 0)) * tile_px.y if even \
			else rows.start_of(tile.y + maxi(step.y, 0))) - from.y) / delta.y
		if not _ground_lets(tile, layers) and _ground_stops(tile, layers, from, to):
			return false
		if today == 0:
			continue
		if not _blocked.blocks(tile, today) or own_tiles.has(tile):
			leaving = false
		elif not leaving and not (to_somebody and tile == last):
			return false
	return true

## The ground a sweep over the whole map runs on for `mover`: each tile `UNREACHED`, or `BLOCKED`
## where a layer of the day's record `mover` names stands. The ground's own types are not laid out: a
## sweep reads them off `walk_tiles()` itself, a lookup per neighbour against a call. What the red
## arrow's sweep and a pursuer's walk to her run on (`WalkField`), laid out once for each state of
## the record (`day_record_version`, `obstruction_version`). Empty for open ground.
func ground_for(mover: Mover) -> PackedInt32Array:
	var ground := PackedInt32Array()
	ground.resize(_size.x * _size.y)
	ground.fill(UNREACHED)
	_blocked.lay_out(ground, _size.x, _size.y, mover.layers_blocked(), BLOCKED)
	return ground

# ---------------------------------------------------------------------- walls ---

## **Whether a wall stands between two points deeply enough to keep a source's excitement at one from
## reaching the other**: true when the straight segment between them passes the middle of a wall one
## tile thick, or one tile deep into anything thicker, measured from the nearest open ground
## (`_open()`) (plaid-wombat, inbox #554; inbox #568). Every source's present rate
## (`ExcitementSource.contribution_at()`) asks it of a field that reaches her, so the meter, the
## halo and the carets all read the same blocked contribution, in the city and in the building alike.
##
## **Stated over distance from open ground, not over tiles touched**: a pram whose body overlaps a
## wall's edge is shielded by nothing short of the middle of the wall, and a line that clips a
## corner or runs along a face never gets that deep. **Thick or thin is a property of each closed
## tile**: one of its corners a point where four closed tiles meet holds a point a whole tile from
## open ground and asks `depth` (`Tuning.WALL_SHIELD_DEPTH`, a tile); every other closed tile is part
## of a wall one tile thick, whose deepest points are its middle, and asks `thin_depth`
## (`Tuning.THIN_WALL_SHIELD_DEPTH`, half a tile). So a building two tiles thick blocks only along its
## middle, and not within a tile of an open end of it (bouncy-kestrel, inbox #568).
##
## **Exact, never sampled.** It steps the tiles the segment crosses, the same tile-boundary walk the
## catch's line takes, and in each closed tile asks whether the segment meets the part of it that
## tile's depth or more from open ground: the tile shrunk by that depth on every side facing an open
## tile, less a disc of that radius round each corner an open tile meets only diagonally. Only a
## tile's eight neighbours can be nearer than a whole tile, which is why neither depth may exceed
## `Tuning.TILE_SIZE`. A segment exactly the depth from open ground at its deepest is blocked.
func wall_between(from: Vector2, to: Vector2, depth := Tuning.WALL_SHIELD_DEPTH,
		thin_depth := Tuning.THIN_WALL_SHIELD_DEPTH) -> bool:
	if not has_ground():
		return false
	if _tile_grid == null:
		_tile_grid = grid()
	if _even_side.x < 0.0:
		_even_side = _tile_grid.even_side()
	# Where the tiles differ in size the walk reads each line between them.
	if _even_side.x == 0.0:
		return _wall_between_uneven(from, to, depth, thin_depth)
	# On tiles of one size, `_even_side` px on each side, as the game's are today, the walk adds the same fraction for
	# every tile it steps. Asked every frame by the halo, so no call stands in it.
	var side := _even_side
	var x := floori(from.x / side.x)
	var y := floori(from.y / side.y)
	var delta := to - from
	var step_x := int(signf(delta.x))
	var step_y := int(signf(delta.y))
	# The fraction of the segment at which it next crosses a vertical (x) or horizontal (y) tile
	# boundary, and how much of the segment one whole tile takes on each axis.
	var next_x := INF
	var each_x := INF
	if step_x != 0:
		next_x = (float(x + maxi(step_x, 0)) * side.x - from.x) / delta.x
		each_x = side.x / absf(delta.x)
	var next_y := INF
	var each_y := INF
	if step_y != 0:
		next_y = (float(y + maxi(step_y, 0)) * side.y - from.y) / delta.y
		each_y = side.y / absf(delta.y)
	while true:
		if not _open(x, y):
			var low := Vector2(float(x) * side.x, float(y) * side.y)
			if _reaches_the_middle_of(Vector2i(x, y), low, low + side, from, delta, depth, thin_depth):
				return true
		if minf(next_x, next_y) > 1.0:
			return false
		# Through a vertex exactly, the two tiles beside it share only that one point with the
		# segment, and the diagonal tile asked next holds that point too.
		if next_x < next_y:
			x += step_x
			next_x += each_x
		elif next_y < next_x:
			y += step_y
			next_y += each_y
		else:
			x += step_x
			y += step_y
			next_x += each_x
			next_y += each_y
	return false

## `wall_between()` on tiles of different sizes: each line between tiles is read from the lines the map holds
## (`_held_lines()`) and, past the ones it holds, from the axis, which answers for any place on either side of the map.
func _wall_between_uneven(from: Vector2, to: Vector2, depth: float, thin_depth: float) -> bool:
	var columns := grid().columns()
	var rows := grid().rows()
	var column_lines := _held_lines(false)
	var row_lines := _held_lines(true)
	var held_columns := column_lines.size()
	var held_rows := row_lines.size()
	var x := columns.index_at(from.x)
	var y := rows.index_at(from.y)
	var delta := to - from
	var step_x := int(signf(delta.x))
	var step_y := int(signf(delta.y))
	# The fraction of the segment at which it next crosses a vertical (x) or horizontal (y) tile boundary.
	var next_x := INF
	if step_x != 0:
		var line := x + maxi(step_x, 0)
		next_x = ((column_lines[line] if line >= 0 and line < held_columns else columns.start_of(line)) - from.x) / delta.x
	var next_y := INF
	if step_y != 0:
		var line := y + maxi(step_y, 0)
		next_y = ((row_lines[line] if line >= 0 and line < held_rows else rows.start_of(line)) - from.y) / delta.y
	while true:
		if not _open(x, y):
			var low := Vector2(columns.start_of(x), rows.start_of(y))
			var high := Vector2(columns.start_of(x + 1), rows.start_of(y + 1))
			if _reaches_the_middle_of(Vector2i(x, y), low, high, from, delta, depth, thin_depth):
				return true
		if minf(next_x, next_y) > 1.0:
			return false
		# Through a vertex exactly (both lines at once), both steps are taken.
		var cross_x := next_x <= next_y
		var cross_y := next_y <= next_x
		if cross_x:
			x += step_x
			var line := x + maxi(step_x, 0)
			next_x = ((column_lines[line] if line >= 0 and line < held_columns else columns.start_of(line)) - from.x) / delta.x
		if cross_y:
			y += step_y
			var line := y + maxi(step_y, 0)
			next_y = ((row_lines[line] if line >= 0 and line < held_rows else rows.start_of(line)) - from.y) / delta.y
	return false

## The px of the lines between the tiles of the map, one for each tile's low edge and the high edge of the last, along
## y where `along_y` and along x where not, held once: what a walk across tiles of different sizes reads by index.
func _held_lines(along_y: bool) -> PackedFloat64Array:
	var held_for := grid()
	if _lines_of != held_for:
		_lines_of = held_for
		_column_lines = held_for.columns().starts_to(_size.x)
		_row_lines = held_for.rows().starts_to(_size.y)
	return _row_lines if along_y else _column_lines

## Whether the segment `from + t * delta`, `t` in [0, 1], meets the part of closed tile `tile` that
## is at least this tile's depth from every open tile — `depth` where one of its corners is shared by
## four closed tiles, `thin_depth` where none is; see `wall_between()`. The shrunk rectangle is
## clipped first (an open side's band is shallower than the depth all along it), then what is left
## of the segment has to escape the open corner discs: it is shallow only if every point of it lies
## strictly inside one of them.
func _reaches_the_middle_of(tile: Vector2i, low: Vector2, high: Vector2, from: Vector2, delta: Vector2,
		depth: float, thin_depth: float) -> bool:
	var open_west := _open(tile.x - 1, tile.y)
	var open_east := _open(tile.x + 1, tile.y)
	var open_north := _open(tile.x, tile.y - 1)
	var open_south := _open(tile.x, tile.y + 1)
	var open_north_west := _open(tile.x - 1, tile.y - 1)
	var open_north_east := _open(tile.x + 1, tile.y - 1)
	var open_south_west := _open(tile.x - 1, tile.y + 1)
	var open_south_east := _open(tile.x + 1, tile.y + 1)
	# A corner with closed ground on all four tiles round it is a whole tile from every open tile,
	# so this tile belongs to something thicker than one tile; with no such corner it is part of a
	# wall one tile thick, whose deepest points are its middle.
	var thick := (not open_west and not open_north and not open_north_west) \
			or (not open_east and not open_north and not open_north_east) \
			or (not open_west and not open_south and not open_south_west) \
			or (not open_east and not open_south and not open_south_east)
	if not thick:
		depth = thin_depth
	var span := _clip_to(from.x, delta.x, low.x + (depth if open_west else 0.0),
			high.x - (depth if open_east else 0.0), Vector2(0.0, 1.0))
	span = _clip_to(from.y, delta.y, low.y + (depth if open_north else 0.0),
			high.y - (depth if open_south else 0.0), span)
	if span.x > span.y:
		return false
	# A corner whose two sides are both closed but whose diagonal neighbour is open: the open tile is
	# nearest at that corner point, so the shallow ground there is a disc round it.
	var shallow: Array[Vector2] = []
	if not open_west and not open_north and open_north_west:
		shallow.append(_inside_disc(from, delta, low, depth))
	if not open_east and not open_north and open_north_east:
		shallow.append(_inside_disc(from, delta, Vector2(high.x, low.y), depth))
	if not open_west and not open_south and open_south_west:
		shallow.append(_inside_disc(from, delta, Vector2(low.x, high.y), depth))
	if not open_east and not open_south and open_south_east:
		shallow.append(_inside_disc(from, delta, high, depth))
	# Walk forward from the start of the span through every disc that strictly contains the point
	# reached so far; the segment reaches the middle unless that walk passes the span's end.
	var reached := span.x
	var moved := true
	while moved:
		moved = false
		for interval in shallow:
			if interval.x < reached and reached < interval.y:
				reached = interval.y
				moved = true
	return reached <= span.y

## `span` narrowed to where `start + t * along` lies in [`low`, `high`] on one axis — empty (start
## past end) when it never does, and when the band itself is empty (`low` past `high`, a tile shrunk
## from both sides by more than half of it).
static func _clip_to(start: float, along: float, low: float, high: float, span: Vector2) -> Vector2:
	if low > high:
		return Vector2(1.0, 0.0)
	if along == 0.0:
		return span if start >= low and start <= high else Vector2(1.0, 0.0)
	var a := (low - start) / along
	var b := (high - start) / along
	if a > b:
		var swap := a
		a = b
		b = swap
	return Vector2(maxf(span.x, a), minf(span.y, b))

## The open interval of `t` for which `from + t * delta` is strictly within `radius` of `centre`, or
## an empty one (start past end) when it never is.
static func _inside_disc(from: Vector2, delta: Vector2, centre: Vector2, radius: float) -> Vector2:
	var offset := from - centre
	var a := delta.dot(delta)
	var c := offset.dot(offset) - radius * radius
	if a == 0.0:
		return Vector2(-INF, INF) if c < 0.0 else Vector2(1.0, 0.0)
	var b := 2.0 * offset.dot(delta)
	var discriminant := b * b - 4.0 * a * c
	if discriminant <= 0.0:
		return Vector2(1.0, 0.0)
	var root := sqrt(discriminant)
	return Vector2((-b - root) / (2.0 * a), (-b + root) / (2.0 * a))

# ----------------------------------------------------------- the street questions ---
# Each answers "no street here" on a map with no streets (see the class doc); `CityMap` answers them
# from its lattice.

## The layout of this map's streets and blocks, or null on a map with no streets.
func lattice() -> StreetLattice:
	return null

## Whether this map is laid out on the street lattice, so a car on it holds at a junction's line and
## gives way at a zebra (`EventCarDriving._room_to_its_line()`).
func has_street_lattice() -> bool:
	return lattice() != null

## Street ground: pavement, carriageway or crossing.
func is_street(_tile: Vector2i) -> bool:
	return false

## Whether a car on `tile` is on the carriageway, where a car that drives at her strikes her
## (`EventCarDriving._on_the_carriageway()`). Open ground is open to a car everywhere.
func is_carriageway(_tile: Vector2i) -> bool:
	return true

## How wide the road is of the street `tile` stands in, in px (`StreetLattice.road_px_at()`): what a horn
## has to leave her the time to walk off (`Tuning.car_horn_time()`). `0` where there is no street.
func road_px_at(tile: Vector2i) -> float:
	var streets := lattice()
	return streets.road_px_at(tile) if streets != null else 0.0

## Whether `tile` is a zebra's paint.
func is_crossing(_tile: Vector2i) -> bool:
	return false

## Which way is away from the carriageway from a pavement tile, as a unit tile step; zero where there
## is no single answer, and everywhere off a pavement.
func pavement_inward(_tile: Vector2i) -> Vector2i:
	return Vector2i.ZERO

## How far into a street's corridor `tile` lies on each axis — `x` across a north-south street, `y`
## across an east-west one, `-1` where the tile is in no corridor on that axis. A tile in both is a
## junction; a tile in neither is off the streets (a square, a park, a courtyard, a building).
func corridor_offsets(_tile: Vector2i) -> Vector2i:
	return Vector2i(-1, -1)

## The junction box `tile` stands in, or `(-1, -1)` where it stands in none.
func junction_box_at(_tile: Vector2i) -> Vector2i:
	return Vector2i(-1, -1)

## The kind of street a tile lies on, looking along `vertical`'s axis: a car gives way at a zebra on
## anything but the main road. `MAIN` where there is no street, so nothing gives way there.
func street_kind_at(_vertical: bool, _tile: Vector2i) -> GameEnums.StreetKind:
	return GameEnums.StreetKind.MAIN

## The alley `tile` lies in, as a tile rect, or an empty rect where it lies in none.
func alley_at(_tile: Vector2i) -> Rect2i:
	return Rect2i()

## The lot of the building whose frontage `tile` lies in, as a tile rect, or an empty rect.
func lot_at(_tile: Vector2i) -> Rect2i:
	return Rect2i()

# ------------------------------------------------------------------- the ground ---

## `+1` where `world_position` is on a flight of stairs descending east, `-1` descending west, `0`
## off a flight: what the stroller turns a sideways press along (`Stroller._physics_process()`).
## Only the building has stairs.
func slope_dir_at(_world_position: Vector2) -> int:
	return 0

## How far off straight into a wall a press has to be, in radians, for her to go along it rather than
## stand still against it (`Stroller.set_map()`): the engine's own 15 degrees, on every street.
func goes_along_a_wall_from() -> float:
	return deg_to_rad(15.0)
