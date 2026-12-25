class_name VehicleTouch
extends RefCounted
## **Whether a vehicle touches her, and where, and when it could**, for every vehicle that drives, the traffic's cars and
## the events' alike: which part of it she is against now, how soon she could be against it where it stands or where it goes
## past her, and when it is past. What a vehicle's way past her is asked by (`WayPastHer`).
##
## It is made of the vehicle's own ground (`VehicleFootprint`, as seen along its heading) and holds nothing else: no vehicle is
## named here, and no size is. Only the ground counts, hers whole (`HerGround`), so somebody a vehicle's picture hides,
## as a house does, does not touch it.
##
## **The back is the rear end alone**: a part of her is at the back while its middle is behind the vehicle's rear end,
## and beside the vehicle anywhere further forward, level with a rear wheel included.

enum Touched { NONE, BACK, FRONT_OR_SIDE }

## How near counts as touching, in px. Bodies come to rest a hair apart (the engine's safe margin, and
## `EventCarDriving.DRIVEN_CLEARANCE`), so a touch asked at nothing would never be one.
const TOUCHES_WITHIN := 1.0

## The speed, in px/s, from which a vehicle moves: any motion there is, less what a brake's last tick rounds to.
const MOVES_FROM := 1.0

var _footprint: VehicleFootprint
var _rounding: float

func _init(footprint: VehicleFootprint) -> void:
	_footprint = footprint
	_rounding = footprint.rounding()

## Whether a vehicle at `speed` moves.
static func moves(speed: float) -> bool:
	return speed >= MOVES_FROM

## How far apart its ground and hers are with it at `at` along `heading`, less than nothing where they overlap.
func gap(at: Vector2, heading: Vector2, her: HerGround) -> float:
	var least := INF
	var core := _footprint.core_extents(heading)
	for circle in her.circles():
		least = minf(least, _gap_to(_seen_from(at, heading, circle), circle.z, core))
	return least

## The same with its ground exactly as seen at a heading between up the screen and across it, corners and all
## (`VehicleFootprint.distance_to()`): dearer, and asked where a turn takes it by somebody at the curb.
func gap_in_a_turn(at: Vector2, heading: Vector2, her: HerGround) -> float:
	var least := INF
	for circle in her.circles():
		least = minf(least, _footprint.distance_to(at, heading, Vector2(circle.x, circle.y)) - circle.z)
	return least

## Which side of it she touches; its front or side where one part of her touches that and another its back.
func side_touched(at: Vector2, heading: Vector2, her: HerGround) -> Touched:
	var found := Touched.NONE
	var core := _footprint.core_extents(heading)
	for circle in her.circles():
		var local := _seen_from(at, heading, circle)
		if _gap_to(local, circle.z, core) > TOUCHES_WITHIN:
			continue
		if not _is_behind(local, core):
			return Touched.FRONT_OR_SIDE
		found = Touched.BACK
	return found

## How long before she touches it a vehicle that stands has to see her come, in seconds: long enough for somebody walking
## into its side to see it move and stop.
const SEES_HER_COME := 0.6

## **Where she walks to within `SEES_HER_COME`**, going on at `going`, past a vehicle that stands at `at` along `heading`,
## place by place: it stops her there as a wall does, and she slides along its back round its corner. Nothing for somebody
## who stands.
func where_she_walks(at: Vector2, heading: Vector2, her: HerGround, going: Vector2) -> Array[HerGround]:
	var walked: Array[HerGround] = []
	if not moves(going.length()):
		return walked
	var last := her
	var comes_to_it := not is_out_of_reach(at, her, going.length() * SEES_HER_COME, 0.0)
	for _step in WALKS_IN_STEPS:
		last = last.moved_to(last.middle() + going * (SEES_HER_COME / WALKS_IN_STEPS))
		if comes_to_it:
			last = _pushed_off(at, heading, last)
		walked.append(last)
	return walked

## The steps `where_she_walks()` walks her in, each shorter than she is wide.
const WALKS_IN_STEPS := 10

## The same ground with her moved off the vehicle's, straight out from the part of it she went into.
func _pushed_off(at: Vector2, heading: Vector2, her: HerGround) -> HerGround:
	var off := her
	var core := _footprint.core_extents(heading)
	for i in her.circles().size():
		var circle := off.circles()[i]
		var local := _seen_from(at, heading, circle)
		var into := _gap_to(local, circle.z, core)
		if into < 0.0:
			var out := _straight_out(local, core)
			off = off.moved_to(off.middle() - out.rotated(heading.angle()) * into)
	return off

## **How far it drives straight on before its front or side comes within `within` px of her**, or `INF` for never:
## nothing where it is that near already, never for somebody behind its rear end. At `TOUCHES_WITHIN` it is how far it
## goes before it touches her, and further out the band of a horn.
func straight_on_until(at: Vector2, heading: Vector2, her: HerGround, within := TOUCHES_WITHIN) -> float:
	var least := INF
	var core := _footprint.core_extents(heading)
	for circle in her.circles():
		var local := _seen_from(at, heading, circle)
		var reach := _rounding + circle.z + within
		var beside := maxf(0.0, absf(local.y) - core.y)
		if beside > reach or _is_behind(local, core):
			continue
		# Its ground sweeps a band as wide as itself, with the round of its nose's corners in front.
		var round_of_it := sqrt(reach * reach - beside * beside)
		if local.x < -core.x - round_of_it:
			continue
		least = minf(least, maxf(0.0, local.x - core.x - round_of_it))
	return least

## Whether every part of her is behind its rear end, which driving on takes away from her.
func is_past(at: Vector2, heading: Vector2, her: HerGround) -> bool:
	var core := _footprint.core_extents(heading)
	for circle in her.circles():
		if not _is_behind(_seen_from(at, heading, circle), core):
			return false
	return true

## The least seconds before some of her ground touches it standing at `at` along `heading`, with her going at `going` now,
## whatever she does (`HerGround.seconds_to_reach()`): nothing where some of it does already. All of its ground lies beyond
## the line through its nearest place to her, so she is over that line before she touches any of it.
func seconds_until_touched(at: Vector2, heading: Vector2, her: HerGround, going := Vector2.ZERO) -> float:
	var core := _footprint.core_extents(heading)
	return _seconds_until_against(-core, core, at, heading, her, going)

## The same for the half of it in front of its middle alone, which is where it strikes: somebody behind it is not in front of
## it for touching its rear.
func seconds_until_in_front(at: Vector2, heading: Vector2, her: HerGround, going := Vector2.ZERO) -> float:
	var core := _footprint.core_extents(heading)
	return _seconds_until_against(Vector2(0.0, -core.y), core, at, heading, her, going)

## The same for the part of its ground between `low` and `high`, seen from its middle along its heading and less its
## rounding.
func _seconds_until_against(low: Vector2, high: Vector2, at: Vector2, heading: Vector2, her: HerGround, going: Vector2) -> float:
	var local := (her.middle() - at).rotated(-heading.angle())
	var nearest := at + local.clamp(low, high).rotated(heading.angle()) - her.middle()
	return her.seconds_to_reach(nearest.length() - _rounding - TOUCHES_WITHIN, nearest.normalized(), going)

## The px between its side's way and her ground, whichever way she turns her stroller: nothing where some turn of hers
## would touch what it drives over.
func clear_beside(at: Vector2, heading: Vector2, her: HerGround) -> float:
	var across := absf((her.middle() - at).dot(heading.orthogonal()))
	return maxf(0.0, across - _footprint.half_extents(heading).y - her.reach() - TOUCHES_WITHIN)

## Whether she is so far from it that no way of `way` px brings it within `within` px of her, whichever way it turns.
func is_out_of_reach(at: Vector2, her: HerGround, way: float, within: float) -> bool:
	for circle in her.circles():
		if at.distance_to(Vector2(circle.x, circle.y)) <= way + _footprint.reach() + circle.z + within:
			return false
	return true

## How long its ground is from its middle to its bumper, and how wide from its line to its side, heading along `heading`.
func half_extents(heading: Vector2) -> Vector2:
	return _footprint.half_extents(heading)

## The furthest any of its ground is from its middle.
func reach() -> float:
	return _footprint.reach()

func _seen_from(at: Vector2, heading: Vector2, circle: Vector3) -> Vector2:
	return (Vector2(circle.x, circle.y) - at).rotated(-heading.angle())

## From `local` to its ground less `radius`, `core` being its ground inside its rounding. Less than nothing inside it: from
## inside the core, by how far the nearest side of it is.
func _gap_to(local: Vector2, radius: float, core: Vector2) -> float:
	var beyond := local.abs() - core
	var outside := beyond.max(Vector2.ZERO).length()
	return (outside if outside > 0.0 else minf(0.0, maxf(beyond.x, beyond.y))) - _rounding - radius

## Which way is out of its ground from `local`: away from the nearest place of the core, or, inside it, to its nearest side.
static func _straight_out(local: Vector2, core: Vector2) -> Vector2:
	var away := local - local.clamp(-core, core)
	if away != Vector2.ZERO:
		return away.normalized()
	var left := core - local.abs()
	return Vector2(0.0, 1.0 if local.y >= 0.0 else -1.0) if left.y <= left.x else Vector2(1.0 if local.x >= 0.0 else -1.0, 0.0)

func _is_behind(local: Vector2, core: Vector2) -> bool:
	return local.x < -core.x - _rounding
