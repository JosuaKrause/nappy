extends RefCounted
## `WayBack`, the one piece that answers where she can walk back to from a barrier: asked alone, on a
## hand-laid lattice (a junction box with an arm on each of its four sides, the arms between it and the
## next boxes), over a map that answers the closures set on it and the bodies standing, and a `ShutStreets`
## that answers the streets the case shuts (what shuts one is that class's own suite). No watcher and no
## events: the piece is handed her tile and the barrier's.
##
## The box every case stands in is the one at the crossing of the second street each way (`_InUse.box()`, its first tile),
## and the lattice's arms are around it: on the game's lattice (a block is 10 tiles, a street up 7 and one across 6) north y 6 to 15,
## south y 22 to 31, west x 7 to 16, east x 24 to 33. Every case runs on the game's lattice, on one whose streets up the screen
## are seven wide and across it six, and on the reverse (`_on_the_lattice()`), where an arm's width and its length are
## those of its own street.

## The lattice the cases of one pass stand on, the game's where none is chosen: a class of its own, so that the map below
## asks it as the cases do.
class _InUse:
	static var chosen: StreetLattice = null

	static func lattice() -> StreetLattice:
		return chosen if chosen else Lattices.game()

	## The first tile of the box at the crossing of the second street each way.
	static func box() -> Vector2i:
		return Vector2i(lattice().up().start_of(1), lattice().across().start_of(1))

const NOBODY := Vector2i(-1000000, -1000000)

## The streets shut today as the case sets them, tile by tile; a body on one of them shuts it unless its tile is
## set harmless (a café on a shut street).
class _Streets extends ShutStreets:
	var _shut := {}
	var _harmless := {}

	func _init() -> void:
		super(null)

	func shut(tile: Vector2i) -> void:
		_shut[tile] = true

	func leave_harmless(tile: Vector2i) -> void:
		_harmless[tile] = true

	## Overrides ShutStreets.is_shut.
	func is_shut(tile: Vector2i) -> bool:
		return _shut.has(tile)

	## Overrides ShutStreets.shuts_its_street.
	func shuts_its_street(tile: Vector2i) -> bool:
		return _shut.has(tile) and not _harmless.has(tile)

## A map whose tiles are the ones laid on it, with today's closures set on it, and the shut streets beside it.
class _Ground extends CityMap:
	var _closed := {}
	var _streets := _Streets.new()

	func _init() -> void:
		super(_InUse.lattice())

	func close(tile: Vector2i) -> void:
		_closed[tile] = true

	func streets() -> _Streets:
		return _streets

	## Overrides CityMap.tile_at.
	func tile_at(tile: Vector2i) -> GameEnums.TileType:
		var offsets := corridor_offsets(tile)
		if offsets.x < 0 and offsets.y < 0:
			return GameEnums.TileType.BUILDING
		if offsets.x >= 0 and offsets.y >= 0:
			return GameEnums.TileType.ROAD
		var on_the_road := _InUse.lattice().up().is_road(offsets.x) if offsets.x >= 0 else _InUse.lattice().across().is_road(offsets.y)
		return GameEnums.TileType.ROAD if on_the_road else GameEnums.TileType.SIDEWALK

	## Overrides CityMap.is_closed.
	func is_closed(tile: Vector2i) -> bool:
		return _closed.has(tile)

## The street an arm of the box belongs to: one running across the screen where `step` does.
func _street_of(step: Vector2i) -> StreetSection:
	return _InUse.lattice().streets(step.x == 0)

## The tiles of one arm of the box: `step` is the way the arm leads from the box.
func _arm(step: Vector2i) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for along in range(_InUse.lattice().cross_streets(step.x == 0).block()):
		for across in _street_of(step).width():
			if step.x != 0:
				var x := _InUse.box().x + _InUse.lattice().up().width() + along if step.x > 0 else _InUse.box().x - 1 - along
				tiles.append(Vector2i(x, _InUse.box().y + across))
			else:
				var y := _InUse.box().y + _InUse.lattice().across().width() + along if step.y > 0 else _InUse.box().y - 1 - along
				tiles.append(Vector2i(_InUse.box().x + across, y))
	return tiles

## An arm's tile at `along` tiles from the box, `across` tiles in from the arm's first column or row.
func _on(step: Vector2i, along: int, across: int) -> Vector2i:
	if step.x != 0:
		return Vector2i(_InUse.box().x + _InUse.lattice().up().width() + along if step.x > 0 else _InUse.box().x - 1 - along, _InUse.box().y + across)
	return Vector2i(_InUse.box().x + across, _InUse.box().y + _InUse.lattice().across().width() + along if step.y > 0 else _InUse.box().y - 1 - along)

## Shuts the street of the arm `step`.
func _shut(map: _Ground, step: Vector2i) -> void:
	for tile in _arm(step):
		map.streets().shut(tile)

## The piece over `map` and its shut streets.
func _way_on(map: _Ground) -> WayBack:
	return WayBack.new(map, map.streets())

func _close_first_row(map: _Ground, step: Vector2i) -> void:
	for across in _street_of(step).width():
		map.close(_on(step, 0, across))

## Stands a body on `tile`.
func _stand(map: _Ground, tile: Vector2i) -> void:
	map.obstruct_tiles(tile.x * 1000 + tile.y, [tile] as Array[Vector2i])

## She walks the tiles in order.
func _walk(way: WayBack, tiles: Array[Vector2i]) -> void:
	for tile in tiles:
		way.walked(tile)

## She walks `along` tiles in from the far end of the arm, into the box and up to its middle.
func _in_by(way: WayBack, step: Vector2i) -> void:
	var tiles: Array[Vector2i] = []
	for along in range(3, -1, -1):
		tiles.append(_on(step, along, 2))
	tiles.append(_InUse.box() + Vector2i(2, 2))
	_walk(way, tiles)

func run(t: TestRunner) -> void:
	for lattice: StreetLattice in [Lattices.game(), Lattices.seven_up_six_across(8, 2), Lattices.of(8, 2, 3, 2)]:
		_InUse.chosen = lattice
		_on_the_lattice(t)
	_InUse.chosen = null

func _on_the_lattice(t: TestRunner) -> void:
	_test_a_seal_points_away_from_it_on_her_side(t)
	_test_on_the_barriers_own_row_there_is_no_way(t)
	_test_a_street_with_a_second_body_to_the_box_has_no_way(t)
	_test_a_closed_tile_on_her_own_row_ends_the_way(t)
	_test_inside_a_closed_street_there_is_no_way(t)
	_test_a_closure_points_back_along_the_street_she_came_by(t)
	_test_only_open_streets_are_remembered(t)
	_test_a_street_that_is_no_arm_of_the_box_is_no_way(t)
	_test_a_seal_up_an_arm_is_no_barrier_against_the_box(t)
	_test_a_body_that_shuts_nothing_leaves_the_way(t)
	_test_a_new_walk_forgets(t)
	_test_which_way_a_street_runs(t)

## **A seal, met a tile or more into its street, points away from it toward the side she stands on**,
## on a street up the screen and one across it.
func _test_a_seal_points_away_from_it_on_her_side(t: TestRunner) -> void:
	for step: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]:
		var map := _Ground.new()
		_shut(map, step)
		var seal := _on(step, 3, 1)
		_stand(map, seal)
		var way := _way_on(map)
		way.walked(_on(step, 1, 1))
		t.check(way.from(seal) == -step, "on the box's side of a seal on the %s arm, back leads to the box (%s)" % [step, way.from(seal)])
		way = _way_on(map)
		way.walked(_on(step, 6, 1))
		t.check(way.from(seal) == step, "on its far side, back leads on to the box beyond (%s)" % [way.from(seal)])
	
## **On the barrier's own row there is no side**: she is level with the seal.
func _test_on_the_barriers_own_row_there_is_no_way(t: TestRunner) -> void:
	var map := _Ground.new()
	_shut(map, Vector2i.DOWN)
	var seal := _on(Vector2i.DOWN, 3, 1)
	var way := _way_on(map)
	way.walked(_on(Vector2i.DOWN, 3, 4))
	t.check(way.from(seal) == Vector2i.ZERO, "level with the seal, across the street, no way back")

## **Another body that shuts the street between her and the box ends the way**: it would be the next
## barrier.
func _test_a_street_with_a_second_body_to_the_box_has_no_way(t: TestRunner) -> void:
	var map := _Ground.new()
	_shut(map, Vector2i.DOWN)
	_stand(map, _on(Vector2i.DOWN, 5, 1))
	_stand(map, _on(Vector2i.DOWN, 1, 4))
	var way := _way_on(map)
	way.walked(_on(Vector2i.DOWN, 3, 2))
	t.check(way.from(_on(Vector2i.DOWN, 5, 1)) == Vector2i.ZERO, "a second seal body between her and the box: no way back")
	var open := _Ground.new()
	_shut(open, Vector2i.DOWN)
	_stand(open, _on(Vector2i.DOWN, 5, 1))
	var clear := _way_on(open)
	clear.walked(_on(Vector2i.DOWN, 3, 2))
	t.check(clear.from(_on(Vector2i.DOWN, 5, 1)) == Vector2i.UP, "with no second body, the way to the box is clear (%s)" % [clear.from(_on(Vector2i.DOWN, 5, 1))])

## **A fence on her own row, in another lane, ends the way**: it is the next barrier along the street, in the outermost
## lane of it too, which a street of the other direction's narrower width does not hold.
func _test_a_closed_tile_on_her_own_row_ends_the_way(t: TestRunner) -> void:
	var map := _Ground.new()
	_shut(map, Vector2i.DOWN)
	_stand(map, _on(Vector2i.DOWN, 5, 1))
	map.close(_on(Vector2i.DOWN, 2, _street_of(Vector2i.DOWN).width() - 1))
	var way := _way_on(map)
	way.walked(_on(Vector2i.DOWN, 2, 1))
	t.check(way.from(_on(Vector2i.DOWN, 5, 1)) == Vector2i.ZERO, "a closed tile on her row, in another lane: no way back")
	var clear := _way_on(map)
	clear.walked(_on(Vector2i.DOWN, 1, 1))
	t.check(clear.from(_on(Vector2i.DOWN, 5, 1)) == Vector2i.UP, "a row nearer the box, level with no fence: the way is clear")

## **Inside a closed street, pressed against its fence from within, there is no way**: both ends are
## fenced, and the clear stretch to the box is not.
func _test_inside_a_closed_street_there_is_no_way(t: TestRunner) -> void:
	var map := _Ground.new()
	_shut(map, Vector2i.RIGHT)
	_close_first_row(map, Vector2i.RIGHT)
	for across in _street_of(Vector2i.RIGHT).width():
		map.close(_on(Vector2i.RIGHT, 7, across))
	var way := _way_on(map)
	way.walked(_on(Vector2i.RIGHT, 4, 2))
	t.check(way.from(_on(Vector2i.RIGHT, 7, 2)) == Vector2i.ZERO, "pressed against the far fence from inside a closed street, a fence stands between her and the box")

## **A road closure's fence stands against the box, and back is the street she walked into it by**,
## which is not the arm straight across when she came in by a cross arm.
func _test_a_closure_points_back_along_the_street_she_came_by(t: TestRunner) -> void:
	var map := _Ground.new()
	_shut(map, Vector2i.RIGHT)
	_close_first_row(map, Vector2i.RIGHT)
	var fence := _on(Vector2i.RIGHT, 0, 2)
	var from_the_west := _way_on(map)
	_in_by(from_the_west, Vector2i.LEFT)
	t.check(from_the_west.from(fence) == Vector2i.LEFT, "in by the arm straight across from the closure, back is that arm (%s)" % [from_the_west.from(fence)])
	var from_the_north := _way_on(map)
	_in_by(from_the_north, Vector2i.UP)
	t.check(from_the_north.from(fence) == Vector2i.UP, "in by a cross arm, back is the cross arm and not the one across the junction (%s)" % [from_the_north.from(fence)])

## **Only streets the day has not shut are remembered**: in by an open arm, into a shut arm and out
## again, back is the open arm; and a walk that begins in a shut arm has no way.
func _test_only_open_streets_are_remembered(t: TestRunner) -> void:
	var map := _Ground.new()
	_shut(map, Vector2i.RIGHT)
	_close_first_row(map, Vector2i.RIGHT)
	_shut(map, Vector2i.UP)
	var way := _way_on(map)
	_in_by(way, Vector2i.LEFT)
	_walk(way, [_on(Vector2i.UP, 0, 2), _on(Vector2i.UP, 1, 2), _on(Vector2i.UP, 2, 2), _on(Vector2i.UP, 1, 2),
			_on(Vector2i.UP, 0, 2), _InUse.box() + Vector2i(2, 2)] as Array[Vector2i])
	t.check(way.from(_on(Vector2i.RIGHT, 0, 2)) == Vector2i.LEFT,
			"into a shut street and out again, back is the open arm, not that street (%s)" % [way.from(_on(Vector2i.RIGHT, 0, 2))])
	var begun := _way_on(map)
	_walk(begun, [_on(Vector2i.UP, 2, 2), _on(Vector2i.UP, 0, 2), _InUse.box() + Vector2i(2, 2)] as Array[Vector2i])
	t.check(begun.from(_on(Vector2i.RIGHT, 0, 2)) == Vector2i.ZERO, "a walk begun in a shut street has no way back")

## **The last open street she walked must be an arm of this box**: she came through an alley into a
## shut arm, the last open street is the next box's, and there is no way.
func _test_a_street_that_is_no_arm_of_the_box_is_no_way(t: TestRunner) -> void:
	var map := _Ground.new()
	_shut(map, Vector2i.RIGHT)
	_close_first_row(map, Vector2i.RIGHT)
	var way := _way_on(map)
	_walk(way, [Vector2i(30, 22), Vector2i(30, 23), _InUse.box() + Vector2i(2, 2)] as Array[Vector2i])
	t.check(way.from(_on(Vector2i.RIGHT, 0, 2)) == Vector2i.ZERO, "the last street walked leads to another box: no way")

## **A seal two tiles up an arm is not against the box**: from the box the answer is none, so a
## bubble raised on the seal's street is over once she is back in the box.
func _test_a_seal_up_an_arm_is_no_barrier_against_the_box(t: TestRunner) -> void:
	var map := _Ground.new()
	_shut(map, Vector2i.UP)
	var seal := _on(Vector2i.UP, 2, 2)
	_stand(map, seal)
	var way := _way_on(map)
	_in_by(way, Vector2i.LEFT)
	t.check(way.from(seal) == Vector2i.ZERO, "in the box, a seal two rows up the arm has no way back from the box")

## **A body that shuts nothing is no barrier on the way back**: a café between her and the box leaves the way as it is.
func _test_a_body_that_shuts_nothing_leaves_the_way(t: TestRunner) -> void:
	var map := _Ground.new()
	_shut(map, Vector2i.DOWN)
	var seal := _on(Vector2i.DOWN, 5, 1)
	var cafe := _on(Vector2i.DOWN, 1, 4)
	_stand(map, seal)
	_stand(map, cafe)
	map.streets().leave_harmless(cafe)
	var way := _way_on(map)
	way.walked(_on(Vector2i.DOWN, 3, 2))
	t.check(way.from(seal) == Vector2i.UP, "with a café between her and the box, back still leads to the box (%s)" % [way.from(seal)])

## **A new walk forgets where she has been.**
func _test_a_new_walk_forgets(t: TestRunner) -> void:
	var map := _Ground.new()
	_shut(map, Vector2i.RIGHT)
	_close_first_row(map, Vector2i.RIGHT)
	var way := _way_on(map)
	_in_by(way, Vector2i.LEFT)
	way.begin_walk()
	way.walked(_InUse.box() + Vector2i(2, 2))
	t.check(way.from(_on(Vector2i.RIGHT, 0, 2)) == Vector2i.ZERO, "after a new walk begins, the street she walked before is not remembered")

## **Which way a street runs**: down for one up the screen, right for one across it, none in a box, an
## alley or a block.
func _test_which_way_a_street_runs(t: TestRunner) -> void:
	var map := _Ground.new()
	var way := _way_on(map)
	t.check(way.runs_along(_on(Vector2i.DOWN, 2, 2)) == Vector2i.DOWN, "a street up the screen runs down")
	t.check(way.runs_along(_on(Vector2i.RIGHT, 2, 2)) == Vector2i.RIGHT, "a street across the screen runs right")
	t.check(way.runs_along(_InUse.box() + Vector2i(2, 2)) == Vector2i.ZERO, "none in a junction box")
	t.check(way.runs_along(Vector2i(10, 10)) == Vector2i.ZERO, "none in a block")
