class_name RoadClosure
extends RefCounted
## One street closed for one day, and what closed it.
##
## A closure is the only thing in the game that changes *where the player may walk* from one
## morning to the next. Block purposes may change what a place is worth walking to and never
## move a walkable tile (docs/CITY.md); a closure is the deliberate exception, and it is kept
## deliberate by being per-day, sealed at both ends, and validated against the route
## invariant before it is accepted.
##
## **A closure is silent.** It changes the shape of the route and contributes nothing to the
## excitement meter — the noise of a street is the crowd on it, and the danger of a street is
## the events on it. A roadworks that emits is already in the catalogue (`construction`);
## this is the structural half, and keeping the two apart is what stops `City` from growing a
## third thing to sum.

## What has closed the street. The kinds differ in what they look like and when they start
## happening; none of them differ mechanically, because a street you cannot walk down is a
## street you cannot walk down.
##
## `PARK` is the one kind that closes no street: it is the fence of a calm area she has already
## used, shut today (`ParkClosure`). Like `CORDON` it leaves nothing lying anywhere, so the barriers
## are the whole of it, and it is never rolled for a street (`kinds_on()`).
##
## `CRANE` is the one kind seen from somewhere other than its mouths: its tower stands over the roofs
## of the block to its north, so the street reads as shut from the next street up, a block before
## she reaches it (`takes_a_crane()`). It is appended after `PARK`, so no stored value moves.
enum Kind { ROADWORKS, FALLEN_TREE, CRASH, CORDON, RUBBLE, PARK, CRANE }

## Name, the first day it can happen, how likely it is against the others available, and whether
## its street offers it rather than the day's bag.
##
## The escalation is the point of the table: act I closes streets by accident, act II closes
## them by order, and act IV closes them by bringing the building down.
##
## **A kind its street offers** (`offered_by_street()`) fits only some streets, so it is no marble of
## the act's bag (`ClosureDraw.kinds_for()`) and takes a street the planner has already accepted, at
## odds of its own (`ClosurePlanner.name_kind()`): the fallen tree on a street with trees, at its
## weight against the others', and the crane on a street that `takes_a_crane()`, at `CRANE_OFFER`,
## its weight being none, and only in place of a kind of act I's (`a_crane_may_take()`).
const KINDS := {
	Kind.ROADWORKS: {"name": "Roadworks", "first_day": 1, "weight": 1.0, "offered_by_street": false},
	Kind.FALLEN_TREE: {"name": "Fallen tree", "first_day": 1, "weight": 0.6, "offered_by_street": true},
	Kind.CRASH: {"name": "Accident", "first_day": 1, "weight": 0.8, "offered_by_street": false},
	Kind.CORDON: {"name": "Cordoned off", "first_day": 4, "weight": 1.4, "offered_by_street": false},
	Kind.RUBBLE: {"name": "Collapsed", "first_day": 12, "weight": 1.6, "offered_by_street": false},
	Kind.PARK: {"name": "Park closed", "first_day": 1, "weight": 0.0, "offered_by_street": false},
	Kind.CRANE: {"name": "Crane", "first_day": 1, "weight": 0.0, "offered_by_street": true},
}

## How often a street that `takes_a_crane()` is said to be closed by one, once the planner has
## accepted it and its kind is not a fallen tree. Set so that about half of runs see a crane in act I,
## which closes one street a day; the share measured is in the record
## `docs/decisions/2026-10-03-cozy-raven-tawny-chipmunk.md`.
const CRANE_OFFER := 0.6
## How wide, in pixels, the strip of the block north of a crane's street is at least that has to be
## building lots whole: the width its tower may take (`ClosureMarker`'s tower picture is no wider),
## centred on the street's middle. The strip is whole bays of the fronts it stands over
## (`FrontGrid.bays_covering()`), so it is as wide as the bays that cover the picture.
const CRANE_REACH := 7.0 * Tuning.TILE_SIZE

var _kind := Kind.ROADWORKS
## The street closed. Every reader outside this file asks the methods below.
var _segment: StreetNetwork.Segment

func _init(closure_kind: Kind, closed_street: StreetNetwork.Segment) -> void:
	_kind = closure_kind
	_segment = closed_street

## What closed the street: what its barriers carry and what lies in the road (`ClosureMarker`), and
## the name the run log gives it (`display_name()`).
func kind() -> Kind:
	return _kind

static func display_name(closure_kind: Kind) -> String:
	return String(KINDS[closure_kind]["name"])

## **Whether a crane may close a street in place of `closure_kind`**, the kind the day's hand named
## it: only a kind act I's bag can name (one of the bag's, first met before act II starts). The
## cordons of act II and the collapses of act IV are the escalation this table is for, and a crane
## never stands in for one.
static func a_crane_may_take(closure_kind: int) -> bool:
	return not offered_by_street(closure_kind) and closure_kind != Kind.PARK \
			and int(KINDS[closure_kind]["first_day"]) < int(Tuning.ACT_START_DAYS[1])

## Whether `closure_kind` is offered by the street it closes rather than drawn from the act's bag
## (`KINDS`, "offered_by_street").
static func offered_by_street(closure_kind: int) -> bool:
	return bool(KINDS[closure_kind]["offered_by_street"])

## **Whether `street` can take a crane**: it runs east to west, and every tile of the strip of the
## block to its north that the tower stands over (`_crane_ground()`) is a building's lot, with no
## alley, court, park or edge of the map in it. On such a street the tower rises up the screen over
## roofs only, so nothing of it is drawn over ground she, a walker or a car can stand on; on a
## north-south street it would rise over the street's own length and on over the junction box.
## Lots are fixed for the run (no purpose change moves a walkable tile), so the answer is the same on
## every day.
static func takes_a_crane(map: CityMap, street: StreetNetwork.Segment,
		grid: FrontGrid = FrontGrid.new()) -> bool:
	if not street.horizontal:
		return false
	var ground := _crane_ground(street, map.lattice(), grid)
	if not Rect2i(Vector2i.ZERO, map.size_in_tiles()).encloses(ground):
		return false
	for tile in map.rect_tiles(ground):
		if map.tile_at(tile) != GameEnums.TileType.BUILDING or not map.lot_at(tile).has_area():
			return false
	return true

## The tiles the tower of a crane on the east-west `street` stands over: the whole depth of the
## block to its north, across every tile a strip of the whole bays of `grid` that cover
## `CRANE_REACH`, centred on the street's middle, touches.
static func _crane_ground(street: StreetNetwork.Segment, lattice: StreetLattice,
		grid: FrontGrid) -> Rect2i:
	var rect := street.tile_rect()
	var middle := rect.position.x + rect.size.x * 0.5
	var reach := grid.tiles_of_bays(grid.bays_covering(CRANE_REACH))
	var from := floori(middle - reach * 0.5)
	var to := ceili(middle + reach * 0.5)
	return Rect2i(Vector2i(from, rect.position.y - lattice.block()),
			Vector2i(to - from, lattice.block()))

## The kinds that can close a **street** on a given day. `Array[int]` rather than `Array[Kind]`
## because an enum is not a legal array element type — the values are `Kind` all the same. `PARK`
## is never one: it is what a shut calm area's fence is, and nothing rolls it.
static func kinds_on(day: int) -> Array[int]:
	var found: Array[int] = []
	for closure_kind: int in KINDS:
		if closure_kind == Kind.PARK:
			continue
		if day >= int(KINDS[closure_kind]["first_day"]):
			found.append(closure_kind)
	return found

## What this closure is and where, in the run log's words: its kind, which way the street runs and
## the tile it starts at, such as `roadworks v(8,6)`.
func summary_words() -> String:
	return "%s %s" % [RoadClosure.display_name(_kind).to_lower(), street_words()]

## Where this closure is, in the run log's words: which way its street runs and the tile it starts
## at, such as `v(8,6)`.
func street_words() -> String:
	return "%s%s" % ["h" if _segment.horizontal else "v", RunTrace.tile(_segment.a)]

## The lattice key of the street this closure closes (`StreetNetwork.Segment.key()`), which tells it
## apart from the day's other closures. A park's fence answers a key no street has
## (`ParkClosure.Edge.key()`).
func street_key() -> Vector3i:
	return _segment.key()

# ------------------------------------------------------------------ geometry ---

## Every tile of the street this closure's segment covers — the geometry, not the verdict.
##
## **This is not the same set as what ends up in `CityMap.closed_tile_set()`.** The barriers
## stand at the two mouths, and ground between them that opens onto an alley or a courtyard
## archway mid- segment is still somewhere a pedestrian can get to from that side, whatever the
## two ends of the street say. Which of these tiles are genuinely unreachable is a question
## about the whole day's walkable ground, not about one closure in isolation, so
## `CityMap.close_streets` is what answers it — with `ReachabilityGrid`, once, for every closure
## of the day together.
func tiles(map: CityMap) -> Array[Vector2i]:
	return map.rect_tiles(_segment.tile_rect())

## Whether `tile` lies on the ground this closure's segment covers: a street's tiles, or a park
## fence's strip of edge (`ParkClosure.Edge`). The geometry, not the verdict, as `tiles()`.
func covers_tile(tile: Vector2i) -> bool:
	return _segment.tile_rect().has_point(tile)

## Whether the whole street this closure's segment covers lies inside `window` (a tile rectangle).
func fits_within(window: Rect2i) -> bool:
	return window.encloses(_segment.tile_rect())

## The two mouths the barriers stand across, the `a` end first, each a tile rectangle one tile thick
## across the street (`StreetNetwork.Segment.mouth_rect()`). A `ParkClosure`'s are its run's strip,
## twice.
func mouth_rects() -> Array[Rect2i]:
	var found: Array[Rect2i] = []
	for at_a: bool in [true, false]:
		found.append(_segment.mouth_rect(at_a))
	return found

## Where the two barriers stand: the middle of each mouth, on the ground plane.
func mouth_centres(map: CityMap) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for mouth in mouth_rects():
		found.append(map.tile_rect_to_world(mouth).get_center())
	return found

## The middle of the closed street, where whatever caused it is lying.
func cause_centre(map: CityMap) -> Vector2:
	return map.tile_rect_to_world(_segment.tile_rect()).get_center()

## True when the barrier line runs left-to-right across the screen, which it does for a
## north-south street. It decides which of the two fence sprites is used.
func barrier_runs_across() -> bool:
	return not _segment.horizontal

## How wide a line of barrier is, in pixels — a street's own width, since its mouth is exactly
## that wide by construction. `City._spawn_barrier()` reads this rather than the street's
## width directly, so a closure whose line is not a street's width (`ParkClosure`, one line the length of
## a whole edge) can say so without this class knowing anything drew it that way.
func barrier_width() -> float:
	return _segment.section().width_px()

## How far up the screen an end-on line's panels are drawn above the ground they cover. None for a
## street, whose line meets no other. The park's renderer positions its two rails separately
## at their authored elevations rather than shifting this street panel.
func end_on_rise() -> float:
	return 0.0

## Where a post stands on its own, at the end of a line of barrier or at the corner two lines turn
## on (`ClosureMarker.Piece.POST`). None for a street: its line runs wall to wall across the mouth,
## so it has no end in the open to finish. `ParkClosure` answers the corners and ends of its runs.
func posts(_map: CityMap) -> Array[Vector2]:
	var none: Array[Vector2] = []
	return none
