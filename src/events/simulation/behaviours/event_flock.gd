class_name EventFlock
extends EventBehaviour
## **A flock drawn as one picture repeated is a flock that freezes.** Offsets derived from the
## instance's own position keep the shape from boiling between frames, which is right for a still and
## is exactly what stops the birds ever moving apart; a single `rise` term that reaches 1.0 at the
## end of the telegraph and then holds sends the flock up in one movement and hangs it in the air,
## motionless, for the whole burst that is supposed to *be* the event.
##
## So each bird is its own body: its own place on the pavement, its own heading, its own speed, its
## own height, its own wingbeat, and its own contribution to the excitement. Three things follow and
## each is load-bearing:
##
## - **The excitement is still a pure query, and it is now a query over eleven sources.** `Baby` asks
##   the world for its sources and sums their `contribution_at()`, and this one sums over its birds — which is the
##   invariant working exactly as written rather than an exception to it. It is also what makes the
##   flock *dangerous* in the way a route-planning game can use: the middle of it stacks four or five
##   overlapping fields and the edge of it stacks one, so walking round it is cheap and walking
##   through it is the most expensive thing on an act I pavement.
## - **The birds stay inside the flock's spread of the middle**, which is what keeps the telegraph
##   fairness contract true. The contract is stated over `outer radius` from the instance's own
##   position; the spread plus `bird_outer()` is the outer radius, so the union of eleven moving
##   fields is a subset of the one disc `Tuning.validate_event` checked. Widening the wheel without
##   shrinking the per-bird radius would quietly move the field the contract was written about.
## - **They wheel rather than fly straight.** A bird that flies straight leaves, and a flock that
##   leaves is a flock that is over — so being over is said by its event leaving
##   (`EventInstance.Figure.is_on_its_way_out()`), and only then do they all pick the same direction.

## One bird. Deliberately not a node: eleven Node2Ds per flock, y-sorted against a city, to draw
## eleven 18px sprites that are always within 60px of each other, is a great deal of tree for a
## picture that one `EventLook.draw()` produces correctly. `RefCounted` rather than `Node` so it
## cannot leak.
class Bird extends RefCounted:
	var _at := Vector2.ZERO
	var _lift := 0.0
	var _heading := Vector2.RIGHT
	var speed := 0.0
	## Radians per second, signed. What makes it wheel instead of flying out of its own event.
	var turn := 0.0
	## How high this one goes, and how fast it gets there.
	var ceiling := 0.0
	var climb := 0.0
	## Wingbeats per second, and where in one it currently is.
	var beat := 0.0
	var _phase := 0.0

	## Where it is on the ground plane, relative to the flock's own origin.
	func at() -> Vector2:
		return _at

	## How far off that ground, in px. Zero while it is standing on the pavement.
	func lift() -> float:
		return _lift

	## The way it is flying or pecking, a unit vector.
	func heading() -> Vector2:
		return _heading

	## Where in its wingbeat it is, in radians.
	func phase() -> float:
		return _phase

	## Puts it at `at` on the ground plane, relative to the flock's own origin.
	func place(at: Vector2) -> void:
		_at = at

	## Turns it to fly toward `heading`.
	func face(heading: Vector2) -> void:
		_heading = heading

	## Sets how far off the ground it is, in px.
	func rise_to(lift: float) -> void:
		_lift = lift

	## Sets where in its wingbeat it is.
	func flap_to(phase: float) -> void:
		_phase = phase

## Where each bird is, in the order it was scattered.
var _birds: Array[Bird] = []

## Its birds, each its own body.
func birds() -> Array[Bird]:
	return _birds

## How many birds and how far they spread (`FlockSpec`).
var _flock: FlockSpec
## The field each bird's share is cut from (`FieldSpec`).
var _field: FieldSpec

## Handed, as its event is set up, the figure it moves, its flock and its field.
func _init(figure: EventInstance.Figure, flock: FlockSpec, field: FieldSpec) -> void:
	_figure = figure
	_flock = flock
	_field = field

## How fast a bird crosses the ground once it is up, and how slowly it shuffles before it is.
const FLIGHT_SPEED := 96.0
const GROUND_SPEED := 7.0
## How much faster a bird that is getting out of here goes than one that is wheeling.
const DEPARTURE_GAIN := 2.1

## Scatters the flock across the pavement it is standing on.
##
## Seeded from the instance's own position rather than from an RNG, and that is not laziness: the
## determinism invariant says nothing gameplay-relevant may call the global `randi()`, and the day's
## RNG is not reachable from here — nor should it be, since streaming this event out and back in
## would then consume from it twice and move every event planned after it. A hash of where it stands
## gives the same flock every time the same flock is built, which is the property that matters.
func build() -> void:
	_birds.clear()
	var count: int = _flock.count()
	for i in count:
		var bird := Bird.new()
		# Spread round the middle rather than scattered independently, so eleven birds read as a
		# flock rather than as eleven birds who happen to be near each other.
		var angle := TAU * (float(i) + 0.35 * _roll(i, 1)) / float(count)
		var reach: float = _flock.spread() * (0.3 + 0.7 * _roll(i, 2))
		bird.place(Vector2(cos(angle), sin(angle) * GROUND_SQUASH) * reach)
		bird.face(Vector2.from_angle(TAU * _roll(i, 3)))
		bird.speed = GROUND_SPEED
		# Half of them wheel each way, or the flock rotates as a body and reads as a carousel.
		bird.turn = (1.2 + 1.4 * _roll(i, 4)) * (1.0 if i % 2 == 0 else -1.0)
		bird.ceiling = 20.0 + 34.0 * _roll(i, 5)
		bird.climb = 34.0 + 40.0 * _roll(i, 6)
		if _flock.keeps_to_the_ground():
			# An animal that runs never lifts: no height to reach and nothing to climb at.
			bird.ceiling = 0.0
			bird.climb = 0.0
		bird.beat = 6.0 + 5.0 * _roll(i, 7)
		bird.flap_to(TAU * _roll(i, 8))
		_birds.append(bird)

## The oblique view: a circle on the ground is drawn as an ellipse, so the flock's footprint is
## squashed on Y exactly as every shadow in the game is.
const GROUND_SQUASH := 0.55

## A deterministic 0..1 from the flock's own position, its index and a salt. One salt per property,
## or every bird's speed would be a function of its own heading.
func _roll(index: int, salt: int) -> float:
	var at := _figure.place()
	var mixed: int = int(at.x) * 73856093 + int(at.y) * 19349663 + index * 83492791 \
			+ salt * 2971215073
	return float(absi(mixed) % 4096) / 4096.0

## Steps every bird. Three phases, and they are the whole event: **on the pavement** while it waits
## for her and while it telegraphs, which is the part she can see from down the street and walk
## around; **up and wheeling** for the duration, which is the part that costs; and **away** once it
## is over.
##
## **The wait is on the ground with the telegraph, not in the air with the burst**, and the two are
## separate predicates: `is_waiting()` is false for a row with no trigger and `is_telegraphing()` is
## false *while* a row waits, so a flock asked only the second question would hold its whole wait in
## the air — birds flying in place over a pavement for as long as it takes her to walk up to them,
## which is the frozen-flock bug with a longer fuse.
func _fly(delta: float) -> void:
	if _birds.is_empty():
		return
	if _flock.keeps_to_the_ground():
		_run(delta)
		return
	var grounded: bool = _figure.is_waiting() or _figure.is_telegraphing()
	for bird in _birds:
		bird.flap_to(bird.phase() + bird.beat * TAU * delta)
		if grounded:
			# Pecking about. It has to move — a bird standing perfectly still is the bug being
			# fixed, one phase earlier — but slowly enough that the flock is plainly still on the
			# ground and plainly still avoidable.
			bird.speed = GROUND_SPEED
			bird.face(bird.heading().rotated(bird.turn * 0.5 * delta))
			bird.rise_to(0.0)
		elif _figure.is_on_its_way_out():
			# Everybody the same way now, and climbing hard. What is over says so by leaving, and a
			# flock that was still wheeling would read as still happening.
			bird.face(_steer(bird.heading(), _figure.heading(), TURN_IN, delta))
			bird.speed = move_toward(bird.speed, FLIGHT_SPEED * DEPARTURE_GAIN,
					260.0 * delta)
			bird.rise_to(bird.lift() + bird.climb * delta)
		else:
			bird.face(bird.heading().rotated(bird.turn * delta))
			bird.speed = move_toward(bird.speed, FLIGHT_SPEED, 320.0 * delta)
			bird.rise_to(move_toward(bird.lift(), bird.ceiling, bird.climb * delta))
			# Turned back before the edge of its own event, not at it. A bird's own wheel is wider
			# than the flock at every speed either of them wants, so without this they simply fly
			# out of the field they are supposed to be, and take the fairness contract with them.
			#
			# **From half way out** rather than from the boundary, because a turn is not free: at
			# `FLIGHT_SPEED` and `TURN_IN` the tightest circle a bird can fly has a radius
			# of about 21px, so a bird that is still heading outwards when it reaches the edge is
			# already outside by the time it has come round. Starting at half the spread leaves it
			# the room the turn costs.
			if bird.at().length() > _flock.spread() * 0.5:
				bird.face(_steer(bird.heading(), -bird.at().normalized(), TURN_IN, delta))
		bird.place(bird.at() + bird.heading() * bird.speed * Vector2(1.0, GROUND_SQUASH) * delta)
		if not _figure.is_on_its_way_out() and bird.at().length() > _flock.spread():
			# The steering above is what a bird turning back *looks* like; this is the line that
			# makes it a **guarantee**, and the fairness contract needs one rather than a tendency:
			# `bird_outer()` is the outer radius less the spread precisely so that a bird at the rim
			# reaches exactly as far as the event was validated to. Steering from half way out means
			# it shaves a pixel or two when it fires at all, so nothing visible rides on it.
			bird.place(bird.at().normalized() * _flock.spread())

## **A flock kept to the ground** (`FlockSpec.keeps_to_the_ground()`, the squirrels): the birds' three
## phases with the air taken out. **Foraging** through the wait and the alert, shuffling about inside
## the spread as birds peck; **standing** through the active beat, the moment between sitting up and
## bolting; and **away** once its event leaves, each animal falling into a loose file behind the
## group's moving middle (`_slot()`), which the departure carries off away from her
## (`EventDeparture`), instead of a heading of its own. Each faces the way the group runs.
##
## **Every animal stays inside the spread in all three**, leaving included, which is the one way this
## differs from a bird: the middle walks a way planned round whatever is solid, so an animal clamped
## to it is never drawn inside a wall the middle is walking beside.
func _run(delta: float) -> void:
	var leaving: bool = _figure.is_on_its_way_out()
	var foraging: bool = _figure.is_waiting() or _figure.is_telegraphing()
	for i in _birds.size():
		var animal := _birds[i]
		animal.rise_to(0.0)
		if leaving:
			animal.face(_figure.heading())
			animal.speed = 0.0
			animal.place(animal.at().move_toward(_slot(i), FILE_CLOSING_SPEED * delta))
		elif foraging:
			animal.speed = GROUND_SPEED
			animal.face(animal.heading().rotated(animal.turn * 0.5 * delta))
			animal.place(animal.at()
					+ animal.heading() * animal.speed * Vector2(1.0, GROUND_SQUASH) * delta)
		else:
			animal.speed = 0.0
		if animal.at().length() > _flock.spread():
			animal.place(animal.at().normalized() * _flock.spread())

## **Where animal `index` runs in the file behind the group's middle**, as an offset from it on the
## ground plane: `FILE_FIRST + FILE_GAP * index` px back along the way the group runs, and a little
## to one side, alternately, up to `FILE_SIDE`. Worked out from the index alone, so a flock streamed
## out and back in keeps its file without saving it. A slot past the spread is pulled in to it by the
## clamp in `_run()`.
func _slot(index: int) -> Vector2:
	var back := -_figure.heading()
	var side := Vector2(-back.y, back.x)
	var aside := FILE_SIDE * (0.5 + 0.25 * float(index % 3)) * (1.0 if index % 2 == 0 else -1.0)
	return (back * (FILE_FIRST + FILE_GAP * float(index)) + side * aside) \
			* Vector2(1.0, GROUND_SQUASH)

## How far behind the group's middle the first animal of its file runs, how much further back each
## next one runs, and how far to a side at most, in px.
const FILE_FIRST := 10.0
const FILE_GAP := 14.0
const FILE_SIDE := 6.0
## How fast an animal closes on its place in the file, in px a second relative to the group's
## middle: enough that the file has formed within its first bound or two.
const FILE_CLOSING_SPEED := 90.0

## Turns `heading` toward `wanted` at up to `rate` radians a second.
##
## **Rotating rather than interpolating, and that is not a style choice.** The first version was
## `heading.lerp(wanted, k)`, which cannot turn a vector round: interpolating between a unit vector
## and its opposite runs *down the same line* to zero and back out the way it came, so normalising
## the result gives the heading it started with. A bird flying directly out of its own flock was
## therefore the one case the containment could not fix, and it is the case that matters — it flew
## 202px out of a 62px wheel while the code that was supposed to hold it ran every frame.
func _steer(heading: Vector2, wanted: Vector2, rate: float, delta: float) -> Vector2:
	var difference := angle_difference(heading.angle(), wanted.angle())
	return heading.rotated(clampf(difference, -rate * delta, rate * delta))

## How hard a bird can turn, in radians a second. Fast enough that the wheel it flies fits inside
## the flock — see the note in `_fly()` — and slow enough to read as a bird banking.
const TURN_IN := 4.6

## The radius one bird emits over. The rest of the field is the room the flock takes up: a bird at
## the far edge of the wheel reaches exactly as far as the event says it does and no further.
func bird_outer() -> float:
	return maxf(_field.core_within() + 1.0, _field.heard_within() - _flock.spread())

## A tick of the flock while its event is neither leaving nor held: pecking on the ground through
## the wait and the telegraph, up and wheeling once it has gone up.
##
## Overrides EventBehaviour.step.
func step(delta: float) -> void:
	_fly(delta)

## A tick while its event is leaving: everybody the same way, climbing hard.
##
## Overrides EventBehaviour.step_leaving.
func step_leaving(delta: float) -> void:
	_fly(delta)

## Each live bird's own ground-plane offset from the event's origin.
func offsets() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for bird in _birds:
		out.append(bird.at())
	return out

## Each live bird's own `heading * speed`, parallel to `offsets()`.
func velocities() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for bird in _birds:
		out.append(bird.heading() * bird.speed)
	return out

## Every bird's state, as plain values.
##
## Overrides EventBehaviour.save.
func save() -> Dictionary:
	var out: Array = []
	for bird in _birds:
		out.append([bird.at(), bird.lift(), bird.heading(), bird.speed, bird.turn, bird.ceiling,
				bird.climb, bird.beat, bird.phase()])
	return {"birds": out}

## Puts back what `save()` gave: the birds a plan carried replace the ones `build()` scattered from
## its position, which `EventInstance._ready()` has run by the time a plan streams back in.
##
## Overrides EventBehaviour.restore.
func restore(state: Dictionary) -> void:
	var saved: Array = state.get("birds", [])
	if saved.is_empty():
		return
	_birds.clear()
	for one: Array in saved:
		var bird := Bird.new()
		bird.place(one[0])
		bird.rise_to(one[1])
		bird.face(one[2])
		bird.speed = one[3]
		bird.turn = one[4]
		bird.ceiling = one[5]
		bird.climb = one[6]
		bird.beat = one[7]
		bird.flap_to(one[8])
		_birds.append(bird)
