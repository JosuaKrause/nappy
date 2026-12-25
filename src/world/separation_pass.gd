class_name SeparationPass
extends RefCounted
## **The crowd gives way to the movers that keep their course** (inbox #884 in plaid-raven): when
## an event figure, an event car or a cordon officer and the crowd meet, a walker steps aside or is
## pushed and a crowd car stands, while the figure keeps its course and its timing. This is the
## world's half of it, the geometry over the map's list of moves (`ProposedMoves`): which of them a
## yielding body gives way to, where a body would stand clear of them, and how much road a car has
## before one. The crowd's half — a walker's sidestep, a car's brake and hold — is the crowd's own
## (`LaneStrategy.give_way_on_the_step()`), asked at each crowd body's own step, between its
## proposal and its check (`MoveProposal`).
##
## **The movers that keep their course** (a "keeper", a name of this class's, each held as a
## `Keeper`) are the moves on the list that do not give way (`MoveProposal.gives_way()` false) and have a
## body (a body radius above zero). **A vehicle at its real size is several of them, nose to tail**
## (`MoveProposal.body_places()`): one circle round it all would reach over the whole sidewalk it drives beside. Which of them a body gives way to depends on the body:
##
## - **A walker gives way to a keeper under way**, one that moved within the last `UNDER_WAY_TICKS`
##   gatherings, whatever it is; **and to a standing one only if its move says a walker goes round
##   it** (`MoveProposal.is_walked_round()`): an object or a vehicle — a parked van, the
##   patrol car at a light, the fire engine at its fire — and not a person or an animal, whom a
##   walker may walk through while they stand: a street musician, a policeman standing for his
##   notice, a dog waiting or crouched before its charge (inbox #905 in freckled-moose). A
##   standing object with a solid body is walked round by its tiles as well
##   (`CityMap.obstructed_tiles`).
## - **A crowd car gives way to a keeper that has moved since this pass first saw it**, moving or
##   standing, for as long as it stands, and never drives through one; **behind one that has parked**
##   (`MoveProposal.has_parked()`, the fire engine at its fire) it turns round as at a blocked
##   street (inbox #909 in freckled-moose). What was placed and has never moved is left to the
##   map: a solid body is a blockage the car brakes for and turns round at, and a door's boom
##   has its own hold.
##
## **Read at each crowd body's own step, against the others' committed poses.** `gather()` takes the
## keepers off the list once a crowd tick, at its start, before any crowd body steps, and notes each
## one's pose (`MoveProposal.stands_at()`, the pose it committed). The events and the cordon step before the
## crowd in a tick (`City` adds the event manager first), so a crowd body gives way to where each
## figure stands this tick, and no figure reads where a crowd body went. **How a keeper moves is
## measured here, between two gatherings**, not read off its own step: a mover that stops stepping
## while it stays in the world (an event that has finished and not yet gone) then reads as standing
## still, which it is.

## `Keeper.ticks_still` for one that has not moved since this pass first saw it.
const NEVER_MOVED := 1 << 30
## **How many gatherings a keeper may stand still and still be under way to a walker**: a third of a
## second at the 30Hz tick, so a figure that pauses mid-stride, or turns at the end of its beat, is
## not walked into for that moment, while one that has stopped (a dog crouched, a man standing for
## his notice) soon reads as standing.
const UNDER_WAY_TICKS := 10
## **How far a keeper may go between two gatherings and still have walked there**: 32px a tick. The
## fastest figure there is, the cat at 240px/s, covers 8px of the 30Hz tick, so a longer step is a
## placement, a resting figure stood on other ground by hand (`EventManager.move_extra()`, the task
## guard following her): it did not walk, so it is not under way and has no velocity for a walker
## to give way to or a car to project ahead.
const PLACEMENT_STEP := 32.0
## A margin for the rectangle test in `edge_ahead()` and `room_ahead()` that covers the reach of every
## keeper's body: the column's trucks are the widest, 26px round their centres.
const _WIDEST_REACH := 64.0
## **How far a walker notices a keeper from** (`Tuning.CROWD_YIELD_DISTANCE`): the distance beyond which
## a figure is too far to make way for, and, since no body reaches that far, to touch on a step.
const NOTICE_REACH := Tuning.CROWD_YIELD_DISTANCE
## How much further than its body a keeper is taken to reach by whoever counts the steps to it, in px: more than a sum of
## many steps is off by its rounding.
const _A_HAIR := 0.05
## The side of a cell of the walkers' grid: twice the notice reach, so a keeper's notice square
## covers at most two cells across.
const _CELL := 2.0 * NOTICE_REACH

var _moves: ProposedMoves
## Every move this pass has seen that could be a keeper, by move, as the keepers its body is made up of, so its pose and
## stillness carry from one gathering to the next; one that leaves the list is dropped at the next gathering.
var _seen := {}
## This tick's keepers a walker gives way to, in the order their moves joined the list.
var _for_walkers: Array[Keeper] = []
## This tick's keepers a crowd car gives way to, in the order their moves joined the list.
var _for_cars: Array[Keeper] = []
## Those of `_for_cars` that have parked and stood still since the last gathering, in the same order:
## what a car turns round behind. Every car asks for them on every tick it drives, and most ticks
## there are none, so they are not looked for among the others each time.
var _parked: Array[Keeper] = []
## The walkers' keepers by the cell of the grid they may be noticed from (`walker_keepers_near()`),
## each cell's list in the order the keepers joined: built by `gather()`, so a walker asks the one
## cell it stands in and never every keeper there is.
var _walker_cells := {}
## Those of them that changed since the last gathering (`Keeper.has_changed`), in the same cells: empty for nearly
## every walker, who then need not ask about any (`has_a_changed_one_near()`).
var _changed_cells := {}
## What a walker standing where no keeper can be noticed from is answered.
var _no_keepers: Array[Keeper] = []
## The same rectangle round every keeper a crowd car gives way to (`edge_ahead()`, `room_ahead()`).
var _car_bounds := Rect2()

func _init(moves: ProposedMoves) -> void:
	_moves = moves

## Takes this tick's keepers off the list (see the class doc), with how far each moved since the
## last gathering, into the walkers' and the cars' lists. Once a crowd tick, at its start
## (`Crowd._advance_the_world()`).
func gather() -> void:
	_for_walkers.clear()
	_for_cars.clear()
	_parked.clear()
	_walker_cells.clear()
	_changed_cells.clear()
	var still_here := {}
	for move in _moves.keeping_their_course():
		if move.body_radius() <= 0.0:
			continue
		var parts: Array = _seen.get(move, [])
		if parts.size() != move.body_places().size():
			parts = range(move.body_places().size()).map(func(which: int) -> Keeper: return Keeper.new(move, which))
		still_here[move] = parts
		for keeper: Keeper in parts:
			keeper.look()
			if keeper.ticks_still <= UNDER_WAY_TICKS or keeper.stood_round:
				_for_walkers.append(keeper)
				_file_in_the_grid(keeper, _walker_cells)
				if keeper.has_changed:
					_file_in_the_grid(keeper, _changed_cells)
			# A vehicle comes into the world standing, and may stand from its first tick on: no queue drives into it for that.
			if keeper.ticks_still != NEVER_MOVED or parts.size() > 1:
				_car_bounds = _grown(_car_bounds, _for_cars.is_empty(), keeper.at)
				_for_cars.append(keeper)
				if move.has_parked() and keeper.step == Vector2.ZERO:
					_parked.append(keeper)
	_seen = still_here

## Puts `keeper` on the list of every cell of `cells` its notice square (`NOTICE_REACH` each way from its centre)
## touches, after the keepers that joined before it.
func _file_in_the_grid(keeper: Keeper, cells: Dictionary) -> void:
	var low := _cell_of(keeper.at - Vector2(NOTICE_REACH, NOTICE_REACH))
	var high := _cell_of(keeper.at + Vector2(NOTICE_REACH, NOTICE_REACH))
	for x in range(low.x, high.x + 1):
		for y in range(low.y, high.y + 1):
			var cell := Vector2i(x, y)
			if not cells.has(cell):
				var made: Array[Keeper] = []
				cells[cell] = made
			var filed: Array[Keeper] = cells[cell]
			filed.append(keeper)

static func _cell_of(at: Vector2) -> Vector2i:
	return Vector2i(floori(at.x / _CELL), floori(at.y / _CELL))

## `bounds` grown to hold `at`, or a rectangle at `at` alone when `first`.
static func _grown(bounds: Rect2, first: bool, at: Vector2) -> Rect2:
	return Rect2(at, Vector2.ZERO) if first else bounds.expand(at)

## **Every keeper a walker standing at `at` may notice, and more**: the keepers this tick that a walker
## gives way to and that lie within `NOTICE_REACH` of `at`, with the others of the same cell, in the
## order their moves joined the list. The walker keeps the exact test (its squared distance to each
## against `NOTICE_REACH`); what this saves is that most walkers, on most ticks, are asked nothing
## and the rest look at a handful of keepers rather than all of them. Read, never written.
func walker_keepers_near(at: Vector2) -> Array[Keeper]:
	var near: Array[Keeper] = _walker_cells.get(_cell_of(at), _no_keepers)
	return near

## **Whether a keeper within a walker's notice of `at` changed since the last gathering**: it is new, stands elsewhere,
## reaches further or less far, or is one to go round now and was not. Somebody whose way was clear of every keeper has
## nothing to ask about them until this says so. One set down on other ground counts, though it did not walk there.
func has_a_changed_one_near(at: Vector2) -> bool:
	# `_cell_of()` written out: most of the crowd asks this on every tick, and nearly every cell is empty.
	var cell := Vector2i(floori(at.x / _CELL), floori(at.y / _CELL))
	if not _changed_cells.has(cell):
		return false
	var changed: Array[Keeper] = _changed_cells[cell]
	for keeper in changed:
		if keeper.at.distance_squared_to(at) <= NOTICE_REACH * NOTICE_REACH:
			return true
	return false

## **How many steps of `step` a walker at `at`, `radius` round, takes before one of them touches a keeper**, `most` at the
## most, and never so many that he comes where a keeper he cannot notice from `at` might stand. 0 for one who touches
## one already.
##
## **Every keeper counts as standing where it is, one under way too**: it may stop there on the next tick, and then it has
## not changed and nobody is told of it.
func steps_before_a_touch(at: Vector2, step: Vector2, radius: float, most: int) -> int:
	var steps := most
	var pace_squared := step.length_squared()
	if pace_squared > 0.0:
		steps = mini(steps, floori((NOTICE_REACH - _WIDEST_REACH - radius) / sqrt(pace_squared)))
	for keeper in walker_keepers_near(at):
		var reach := radius + keeper.radius + _A_HAIR
		var offset := at - keeper.at
		var room := offset.length_squared() - reach * reach
		if room < 0.0:
			return 0
		# Where along the steps the two circles first meet, if he comes nearer to it at all.
		var nearing := -offset.dot(step)
		if nearing <= 0.0:
			continue
		var beside := nearing * nearing - pace_squared * room
		if beside >= 0.0:
			steps = mini(steps, floori((nearing - sqrt(beside)) / pace_squared))
	return steps

## Whether any keeper at all stands on this tick's lists, for a body that gives way: false only where
## no figure stands at all (the crowd probes and the rigs without figures; in the game about 44
## stand on every tick of day 1), and then the body's own step skips the strategy's call.
func has_any() -> bool:
	return not (_for_walkers.is_empty() and _for_cars.is_empty())

## Whether there is anybody a crowd car gives way to this tick: the moved figures only, about three a
## tick on day 1, and false where none has moved (a car then asks nothing more).
func has_keepers_for_cars() -> bool:
	return not _for_cars.is_empty()

## **Whether a walker's proposed step (`move.steps_to()`) would overlap the body of one of `among`**:
## the first thing `clear_of_the_keepers()` finds, since it moves a step only for a keeper whose body
## the step is inside, and so is the whole of its answer for a step that overlaps none. `among` is
## what `walker_keepers_near()` answered for the walker's own position, which holds every keeper
## whose body a step from there can overlap: a step is a few pixels and a body at most
## `_WIDEST_REACH` round, against a notice reach of `NOTICE_REACH`.
func touches_one_of(among: Array[Keeper], move: MoveProposal) -> bool:
	var at := move.steps_to()
	for keeper in among:
		var reach := move.body_radius() + keeper.radius
		var offset := at - keeper.at
		if offset.length_squared() < reach * reach:
			return true
	return false

## **Where a walker's proposed step (`move.steps_to()`) stands clear of every keeper's body it
## gives way to**: moved straight out from each keeper it would overlap to where the two bodies
## touch (`move.body_radius()` plus the keeper's), the keepers taken in turn; `move.steps_to()`
## itself when it overlaps none. A body exactly on a keeper's centre goes out along `side`.
## Positional, never a force, as every separation between bodies here is (the **crowd-traffic**
## skill): a body a figure walks into is pushed out of it on the tick it would be inside it.
func clear_of_the_keepers(move: MoveProposal, side: Vector2) -> Vector2:
	var at := move.steps_to()
	for keeper in _for_walkers:
		var reach := move.body_radius() + keeper.radius
		var offset := at - keeper.at
		var distance_squared := offset.length_squared()
		if distance_squared >= reach * reach:
			continue
		var distance := sqrt(distance_squared)
		at = keeper.at + (offset / distance if distance > 0.01 else side) * reach
	return at

## **Where a walker's proposed step stands clear of every keeper's body it gives way to, moved
## along `axis` only**: as `clear_of_the_keepers()`, but each keeper is cleared by moving ahead of
## it or back behind it along `axis`, whichever side of it the body is on, the coordinate across
## `axis` kept.
## For a body that cannot move across: one a figure squeezes against a wall.
func clear_along(move: MoveProposal, axis: Vector2) -> Vector2:
	var at := move.steps_to()
	for keeper in _for_walkers:
		var reach := move.body_radius() + keeper.radius
		var offset := at - keeper.at
		if offset.length_squared() >= reach * reach:
			continue
		var along := offset.dot(axis)
		var across := offset - axis * along
		var needed := sqrt(maxf(0.0, reach * reach - across.length_squared()))
		at = keeper.at + across + axis * (needed if along >= 0.0 else -needed)
	return at

## **Whether a walker's proposed step (`move.steps_to()`) would overlap a keeper standing
## still**: an object or a vehicle, the only standing keepers a walker gives way to. What tells
## a walker squeezed against a wall to wait behind it rather than walk on through it.
func overlaps_one_standing(move: MoveProposal) -> bool:
	for keeper in _for_walkers:
		if keeper.ticks_still <= UNDER_WAY_TICKS:
			continue
		var reach := move.body_radius() + keeper.radius
		if move.steps_to().distance_squared_to(keeper.at) < reach * reach:
			return true
	return false

## **How far down a lane a body at `at` has before a keeper's body**, travelling `forward`: the
## distance along `forward` from `at` to the near edge of the first keeper whose body lies in, or
## within `lead_ticks` of its own travel comes into, the band `half_width` either side of the line,
## ahead of `at` and within `reach` of it; `INF` for none. Only keepers a car gives way to count
## (see the class doc), moving or standing; with `parked_only`, only those that have parked and
## stood still since the last gathering (`MoveProposal.has_parked()`), which a car turns round
## behind. **Across the line a keeper's body counts for at most `widest`**: a move's body radius
## (`body_radius()`) is the circle round its whole body, which for a car is its length, and a
## car passing in the next lane is not in this one. What a crowd car brakes for, and turns round
## at (`CarStrategy._give_way()`, `CarStrategy._distance_to_the_blockage()`).
func edge_ahead(at: Vector2, forward: Vector2, half_width: float, widest: float, reach: float,
		lead_ticks: float, parked_only := false) -> float:
	var among: Array[Keeper] = _parked if parked_only else _for_cars
	if among.is_empty() or not _car_bounds.grow(reach + _WIDEST_REACH).has_point(at):
		return INF
	var side := Vector2(-forward.y, forward.x)
	var nearest := INF
	for keeper in among:
		var offset := keeper.at - at
		var along := offset.dot(forward)
		if along <= 0.0 or along - keeper.radius > reach or keeper.has_its_middle_behind(at, forward, half_width):
			continue
		var width := half_width + minf(keeper.radius, widest)
		var lateral := offset.dot(side)
		if absf(lateral) > width:
			# Coming into the band within the lead, along its last step: where its line of travel
			# crosses the band's edge, if it does.
			var drift := keeper.step * lead_ticks
			var lateral_then := lateral + drift.dot(side)
			if signf(lateral_then) == signf(lateral) and absf(lateral_then) > width:
				continue
			along += drift.dot(forward) * (absf(lateral) - width) / absf(lateral - lateral_then)
			if along <= 0.0:
				continue
		nearest = minf(nearest, along - keeper.radius)
	return nearest

## **How far a vehicle may move along `forward` from `at` before it touches a keeper ahead of its
## centre**: a body `half.x` from its middle to its bumper and `half.y` from its line to its side,
## against every keeper a car gives way to, moving or standing, whose centre is ahead of
## `at` and nearer the line than the body's side and at most as much again of its own (as in `edge_ahead()`);
## `INF` for none, `0.0` for one it touches already. What a crowd car's step is held to
## (`CarStrategy.give_way_on_the_step()`).
func room_ahead(at: Vector2, forward: Vector2, half: Vector2) -> float:
	if _for_cars.is_empty() or not _car_bounds.grow(half.length() + _WIDEST_REACH).has_point(at):
		return INF
	var side := Vector2(-forward.y, forward.x)
	var room := INF
	for keeper in _for_cars:
		var offset := keeper.at - at
		var along := offset.dot(forward)
		if along <= 0.0 or keeper.has_its_middle_behind(at, forward, half.y):
			continue
		var lateral := absf(offset.dot(side))
		if lateral >= half.y + minf(keeper.radius, half.y):
			continue
		var beside := maxf(0.0, lateral - half.y)
		room = minf(room, maxf(0.0, along - half.x - sqrt(maxf(0.0, keeper.radius * keeper.radius
				- beside * beside))))
	return room

## **One mover that keeps its course, or one part of it, as this pass sees it**: its move, the pose it stood at when
## last gathered, how far it moved since the gathering before, how many gatherings in a row it has
## stood still, and whether a walker goes round it while it stands.
class Keeper extends RefCounted:
	## Its move on the map's list, read for its pose and reach.
	var move: MoveProposal
	## Where it stands this tick: its committed pose when last gathered.
	var at := Vector2.ZERO
	## How far it moved between the last two gatherings, one tick apart in the game: its heading and
	## its speed per tick.
	var step := Vector2.ZERO
	## Whether it is the front part of a vehicle whose middle is behind `at`, on the line driven along `forward`, `half_width`
	## to each side: a car a long vehicle came into the world on drives out before it, and that one waits for it to.
	func has_its_middle_behind(from: Vector2, forward: Vector2, half_width: float) -> bool:
		if move.body_places().size() < 2:
			return false
		var middle := at - move.body_places()[_which] - from
		return middle.dot(forward) <= 0.0 and absf(middle.dot(forward.orthogonal())) < half_width

	## How many gatherings in a row it has stood still, or `NEVER_MOVED` while it has not moved since
	## this pass first saw it.
	var ticks_still := NEVER_MOVED
	## How far its body reaches round its centre (`MoveProposal.body_radius()`).
	var radius := 0.0
	## Whether a walker goes round it while it stands (`MoveProposal.is_walked_round()`): an
	## object or a vehicle.
	var stood_round := false
	## Whether it is new, or anything a walker gives way to it by is another since the last look. A step alone does not say
	## so: one set down on other ground has none.
	var has_changed := false
	## Which of the places its body is made up of it is.
	var _which: int

	func _init(of: MoveProposal, which: int) -> void:
		move = of
		_which = which
		at = _place()

	func _place() -> Vector2:
		return move.stands_at() + move.body_places()[_which]

	## Reads its pose off its move: how far it went since the last look, and whether it stood.
	func look() -> void:
		# One not looked at yet has no radius, and a body has.
		has_changed = move.body_radius() != radius or move.is_walked_round() != stood_round or _place() != at
		radius = move.body_radius()
		stood_round = move.is_walked_round()
		step = _place() - at
		at = _place()
		if step.length() > PLACEMENT_STEP:
			step = Vector2.ZERO
		if step != Vector2.ZERO:
			ticks_still = 0
		elif ticks_still < NEVER_MOVED:
			ticks_still += 1
