class_name LanePlaces
extends RefCounted
## **Where along each lane one kind of the crowd may be put down today**, worked out once and kept, so that
## whoever needs a place draws one that stands instead of rolling spots until one does *(inbox #2819: "why do we
## need to guess for placement anyway? can't we precompute this?")*.
##
## **It holds what stands still**: that the ground is a street this kind goes on, that nothing of the day shuts it
## or stands there, that it is no pocket, that the way on from there is open, and that the picture is inside the map.
## What moves (the next car of the lane, a junction's box, who is looking) is asked by whoever puts somebody down, at
## the moment they do.
##
## **The rules are the mover's own** (`LaneMover.may_be_put_down_on()`), asked of a surveyor: one mover of the kind that
## is in no crowd and stands in no tree. So a place handed out here and a place a mover accepts cannot come to differ.
## Every rule asks for the tile and none for the px in it, so a lane is answered tile by tile: each the first time a
## stretch over it is asked for, and kept until the day's record (`WorldMap.day_record_version()`) or the ground under
## the bodies (`WorldMap.obstruction_version()`) moves, which forgets them all.

const _NOT_ASKED := 0
const _SHUT := 1
const _OPEN := 2

var _map: CityMap
## Freed with this table: nobody else knows of it.
var _surveyor: LaneMover
## Per lane (`LaneRun.key()`), one answer for each tile along it.
var _lanes: Dictionary[int, PackedByteArray] = {}
## The day's record and the bodies' the answers were worked out from; -1 is "never", which no version is.
var _worked_out_from := Vector2i(-1, -1)

## The places of the kind `surveyor` is, a mover that knows the map, the crowd's box and the day's parts already
## (`LaneMover.take_a_survey()`).
func _init(map: CityMap, surveyor: LaneMover) -> void:
	_map = map
	_surveyor = surveyor

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_surveyor):
		_surveyor.free()

## The stretches of `lane` between the two px of `bounds` along it where one of the kind may be put down, from the lowest
## up, each as its two ends. A stretch's far end is the first px past it.
func stretches_within(lane: LaneRun, bounds: Vector2) -> Array[Vector2]:
	var found: Array[Vector2] = []
	var room := _surveyor.room_for_its_picture(lane.is_vertical())
	var from := maxf(bounds.x, room.x)
	var to := minf(bounds.y, room.y)
	if to <= from:
		return found
	var along := _map.lattice().cross_streets(lane.is_vertical())
	var tiles := _answers_of(lane)
	var first := maxi(along.coordinate_at(from), 0)
	var last := mini(along.coordinate_at(to), tiles.size() - 1)
	var began := NAN
	for tile in range(first, last + 1):
		if tiles[tile] == _NOT_ASKED:
			tiles[tile] = _OPEN if _surveyor.may_be_put_down_on(lane, tile) else _SHUT
		if tiles[tile] == _OPEN:
			if is_nan(began):
				began = maxf(along.px_of(tile), from)
		elif not is_nan(began):
			found.append(Vector2(began, along.px_of(tile)))
			began = NAN
	if not is_nan(began) and to > began:
		found.append(Vector2(began, to))
	_lanes[lane.key()] = tiles
	return found

## The place on `lane` between the two px of `bounds` that `roll`, from 0 up to but not 1, falls on, every px one of the
## kind may be put down on as likely as the next. NAN where there is none.
func place_within(lane: LaneRun, bounds: Vector2, roll: float) -> float:
	var stretches := stretches_within(lane, bounds)
	var left := 0.0
	for stretch in stretches:
		left += (stretch.y - stretch.x) * roll
	for stretch in stretches:
		if left < stretch.y - stretch.x:
			return stretch.x + left
		left -= stretch.y - stretch.x
	return NAN

## The answers kept for `lane`, none yet for a lane not asked about since the day last moved.
func _answers_of(lane: LaneRun) -> PackedByteArray:
	var now := Vector2i(_map.day_record_version(), _map.obstruction_version())
	if now != _worked_out_from:
		_worked_out_from = now
		_lanes.clear()
	if _lanes.has(lane.key()):
		return _lanes[lane.key()]
	var tiles := PackedByteArray()
	var size := _map.size_in_tiles()
	tiles.resize(size.y if lane.is_vertical() else size.x)
	return tiles
