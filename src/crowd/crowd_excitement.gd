class_name CrowdExcitement
extends ExcitementSource

## **A body in the crowd as a thing that charges the baby** (`ExcitementSource`), composed into its
## `CrowdAgent` as its private `_excitement` (handed out by `CrowdAgent.mood()`): what is a crowd body's own and nothing else — its field (the same
## falloff as an event's, so the crowd and the events are the same kind of quantity to the baby, plus
## the jolt a contact or a horn leaves, which it keeps), its own clock, how far it can reach, the
## walls of the map it walks, whether a car's strike box lies ahead of her, and its caret keyed on
## its clock.
##
## **Not cached the way an event's present rate is.** A crowd body's position and jolt are written
## from outside its own frame — `Crowd._bump()` and `Crowd._horn()` move the body and call
## `startle()` mid-tick — so a cache keyed on its clock could answer with the jolt or the position
## from before the bump that tick, the one frame a fresh startle is meant to show on.

## One person, close enough to brush past. Deliberately above the walking decay: a close
## pass has to cost something or the crowd is scenery again. Walking wide of them does not
## — the pavement is two tiles, so how close to pass is a real choice.
##
## **The radius is tight because `Field.falloff` has a shoulder on it.** Every source holds three quarters
## of its intensity at the midpoint of its band, which is right for an **event** — a thing on the map
## to route around — and wrong for a **body**, which is one of a couple of hundred and is supposed to
## be inaudible from across the pavement. An event's kind of radius on a body puts the arterial floor
## several times the walking decay, which is a main road that fills the meter in seconds rather than
## one that is merely expensive to cross.
##
## So the crowd pays the shape back in radius, and what that defends is the measured character of
## the street: **careless is expensive and careful is free.** A close pass costs 4.2/s, set by the
## intensity and the inner radius; two tiles away is 0/s. What the tight outer radius removes is a
## wide middle that would be worth a great deal for walking anywhere near anybody, and the narrower
## it is, the more of an ordinary sidewalk that wide middle gives back: a quiet act I sidewalk, with
## the day's own crowd on it and nothing authored in range, nets about −4.7/s against the empty
## street's own −6.0/s (`tests/probes/m117_decay.gd`, three seeds), close to reading as recovery the
## way the empty street already does. The main road's own price is untouched by this radius —
## `City.EXCITEMENT_DECAY_MAIN_ROAD_MULTIPLIER` is what holds it, since that number is exclusive to the
## one corridor it prices and this one is not.
##
## **"Two tiles away" is true of one walker and is only reachable if the lanes are spread.** A
## footway is two tiles, so lanes on their tile centres are 36px or 40px apart — and the midline, the only
## line with no head-on contact on it, is then 18px or 20px from two lane centres and inside the
## **full-intensity core** of both — the careful line for contacts and the careless one for noise,
## which is why `CrowdLanes.SIDEWALK_LANE_SPREAD` moves the lanes apart instead of narrowing this
## radius: at 52px or 56px apart the midline is **26px or 28px from each lane and outside `Tuning.PEDESTRIAN_INNER_RADIUS`**
## (on tiles of 32px, where it is 24px, that was measured as 56 points per forty seconds against 74 unspread). **That is the one change to make if this
## stops being true** — the intensity and the radii are pinned by the arterial floor and the shoulder,
## and the geometry is not. A pass at 26px still reads three quarters of the full intensity even at the
## shorter outer radius, which is why `WalkerStrategy.CROWD_YIELD_LATERAL` below widens far enough to send a walker
## holding that lane out of it rather than leaving the noise floor to the radius alone.
const PEDESTRIAN_INTENSITY := 4.2

## A car is louder than a person and passes much faster. No single car outruns the walking
## decay — the point is not that one car is dangerous, it is that on a main road there is
## always another one. The floor is the *street*, and it is emergent; the first pass at these
## numbers put the arterial at +15/s, which filled the meter in seven seconds and made the
## main road not expensive but impassable.
##
## The radius is tight for the same reason the pedestrian's is, and pinned the same way: the
## arterial has to stay between the walking decay and three times it, which is `tests/crowd_rig.gd`
## and is the one place the noise floor is pinned to anything.
##
## **And 104 still reaches across the sidewalk beside the car.** A street is 240 or 288px and a
## car's field 208px across, so from the nearer lane's line it covers the whole sidewalk of a
## street running across, whose fronts are 96px away, and all but the last 8px along the fronts of one
## running up, which are 112px away. The middle of the tile there is 92px away, so with cars both ways the
## middle of every tile of both footways is inside one. Nowhere on an ordinary street is out of the traffic's earshot, which is most of why
## the noise floor measures flat across a pavement.
const CAR_INTENSITY := 5.4

var _agent: CrowdAgent

## The crowd's set this body is heard in (`CrowdSources`), handed in by the `Crowd` that makes the
## body, told whenever the jolt widens so the set's sweep never skips it; null for a body no crowd
## made.
var heard_in: CrowdSources = null

## Tells the body which crowd set it is heard in.
func hear_in(sources: CrowdSources) -> void:
	heard_in = sources

## The body's own simulation clock, in seconds, advanced once a frame by its own step
## (`advance()`). `landed()` is measured against it rather than the wall clock, so a paused game
## does not empty the halo and a rig measures the window on simulated time.
var _clock := 0.0

## Seconds of agitation left, and how loud the agitation started. A person she walked into is
## startled and says so; a car that had to sound its horn keeps sounding for a moment. This is how a
## contact reaches the meter *without* anything outside `Baby` writing to it: the source is the body
## she touched, summed exactly like every other body.
var _jolt := 0.0
var _jolt_for := 1.0
var _jolt_intensity := 0.0
var _jolt_inner := 0.0
var _jolt_outer := 0.0:
	set(value):
		_jolt_outer = value
		var silent := value / (1.0 - Tuning.FIELD_ECCENTRICITY_MAX)
		_jolt_silent_squared = silent * silent
		if heard_in:
			heard_in.widen_to(value)

## The squared distance past which the jolt's own falloff is exactly zero, worked out whenever its
## outer radius is written.
var _jolt_silent_squared := 0.0

## The body's kind's own field, taken up with the kind (`take_kind()`) so the field reads its own
## members: whether it is a car, the falloff's intensity and radii, the distance past which the
## ordinary field is exactly zero (squared, `_silent_squared`), and how far forward its field grows at
## the top of its kind's speed range (`_reach_scale`).
var _car := false
var _intensity := PEDESTRIAN_INTENSITY
var _inner := Tuning.PEDESTRIAN_INNER_RADIUS
var _outer := Tuning.PEDESTRIAN_OUTER_RADIUS
var _silent_squared := 0.0
var _reach_scale := 1.0

## Where she is, in world space, or `Vector2.INF` before anybody has said.
var _her_at_now := Vector2.INF

## Where `ExcitementHalo` last said she is, once a drawn frame: a crowd body hears no manager's
## word, so this is the one point its caret measures from. A body the halo leaves out of a frame is
## told nobody is there (`has_anything_for()`).
func set_her_at(at: Vector2) -> void:
	_her_at_now = at

## The time of the projection's last sample, which `has_anything_for()` looks along.
var _window := _sample_window(Tuning.EXPECTED_IMPACT_HORIZON)

## Whether the halo has anything to ask of this body in a frame with her at `her_at`, going on at
## `her_velocity` (`ExcitementSources.every_source_with_anything_for()`). **A car always has**: it
## carries a caret, whose doubled form is a claim about its own course that this does not work out.
## **So has a walker with points still in his window or a rim held.** Any other walker has something
## only if the two of them, each going straight on, come within his field's silent distance of each
## other before the horizon is out; where they never do, his field where she is, his projection and
## so his caret are all zero. A walker answered no is told nobody is there, so nothing measures a
## caret from where she once was.
##
## **The first test asks him only where he stands and how fast he can go**, his pace and the hurry
## she can put him in (`WalkerStrategy.YIELD_HURRY`): at any time up to the horizon she is no further
## from where her course ends than her speed times the time left, and he no further from where he
## stands than his top speed times the time gone, so somebody further from the end of her course
## than the faster of the two over the whole horizon, and the silent distance, is never within it.
## **Only somebody it lets through is asked which way he walks** (`CrowdAgent.velocity()`).
func has_anything_for(her_at: Vector2, her_velocity: Vector2) -> bool:
	if _car or not _landed_history.is_empty() or (_rim != null and _rim.is_held()):
		return true
	var silent_squared := _projection_silent_squared()
	var from := _agent.global_position
	var fastest := maxf(_agent.speed() * WalkerStrategy.YIELD_HURRY, her_velocity.length())
	# The same hundredth and square pixel over the silent distance as `_never_closes_within()`.
	var furthest := fastest * _window + sqrt(silent_squared * 1.01 + 1.0)
	if from.distance_squared_to(her_at + her_velocity * _window) <= furthest * furthest \
			and not _never_closes_within(her_at - from, her_velocity - _agent.velocity(),
					silent_squared, _window):
		return true
	_her_at_now = Vector2.INF
	return false

## Overrides ExcitementSource._her_at.
func _her_at() -> Vector2:
	return _her_at_now

func _init(agent: CrowdAgent) -> void:
	super(agent)
	_agent = agent
	take_kind(agent.lane().kind())

## Takes up the field of a body of `kind`, told by the body whenever its kind is installed.
func take_kind(kind: CrowdAgent.Kind) -> void:
	_car = kind == CrowdAgent.Kind.CAR
	_intensity = CAR_INTENSITY if _car else PEDESTRIAN_INTENSITY
	_inner = Tuning.CAR_INNER_RADIUS if _car else Tuning.PEDESTRIAN_INNER_RADIUS
	_outer = Tuning.CAR_OUTER_RADIUS if _car else Tuning.PEDESTRIAN_OUTER_RADIUS
	var silent := _outer / (1.0 - Tuning.FIELD_ECCENTRICITY_MAX)
	_silent_squared = silent * silent
	_reach_scale = Field.scale(Field.eccentricity(
			Tuning.CAR_SPEED.y if _car else Tuning.PEDESTRIAN_SPEED.y))

## The body's own simulation clock.
##
## Overrides ExcitementSource.clock.
func clock() -> float:
	return _clock

## One frame of the body's own step: its clock moves on and its jolt runs down by `delta`.
func advance(delta: float) -> void:
	_clock += delta
	_jolt = maxf(0.0, _jolt - delta)

## Startles the body for `seconds`: the only way anything outside the crowd adds excitement to the
## world, and it deliberately adds it to a *body* rather than to the baby. **Never shortens an
## agitation already running**: a second bump on top of the first must not be able to make the
## first one quieter.
func startle(intensity: float, seconds: float, inner: float, outer: float) -> void:
	if _jolt > 0.0 and intensity * seconds < _jolt_intensity * _jolt:
		return
	_jolt = seconds
	_jolt_for = seconds
	_jolt_intensity = intensity
	_jolt_inner = inner
	_jolt_outer = outer

## True while the body is agitated, so the same contact is not written down twice.
func is_startled() -> bool:
	return _jolt > 0.0

## The jolt's own inner and outer radii, valid only while `is_startled()` — read by `DebugLayers`
## so its fields layer can draw the extra field a running jolt adds on top of the body's ordinary
## one, the same pair `_field()` sums in.
func jolt_radii() -> Vector2:
	return Vector2(_jolt_inner, _jolt_outer)

## What is left of the jolt `seconds` from now with nothing startling it again, from 1 the moment it
## starts down to 0, and 1 while none is running: what the caret breathes with on a drawn frame
## between two ticks (`CrowdAgent._draw_mark()`), and with `0.0` what is left right now. Draw-only:
## nothing in the simulation calls it and it changes nothing.
func jolt_swell_after(seconds: float) -> float:
	return Bump.startle_left(_jolt - seconds, _jolt_for) if _jolt > 0.0 else 1.0

## Excitement per second this body puts out at a point, with no wall asked. The kernel is
## `GroundShape.eccentric_distance()`, eccentric while moving and the plain distance the instant it
## stops, off `velocity()`: a crowd body is always a point in field terms (see `GroundShape`'s class
## doc on why nobody builds the general capsule-and-ellipse sum).
##
## The jolt is added on top of the body's ordinary noise rather than replacing it, and fades linearly
## over its own duration, so a bump is a spike with a tail and two people bumped in the same second
## cost twice. **The same distance prices both**: the horn or the bump is the same source being
## louder, not a second one, so no wall lets it through either.
##
## **Every number it reads is its own member but the body's place and velocity**, because the meter
## asks it of every body in earshot every tick and `ExcitementHalo` of every candidate every drawn
## frame, and a member read is several times cheaper than asking another object.
##
## Overrides ExcitementSource._field.
func _field(at: Vector2) -> float:
	# d_eff = r * (1 - e * cos(theta)) is at least r * (1 - e_max), at every speed and heading.
	# Outside this bound both falloffs are zero, so the common distant-body case needs no
	# velocity/turn/pocket lookup or elliptical distance calculation. Read the current jolt each
	# time: a horn or an external bump can extend its reach between queries.
	var silent_squared := _jolt_silent_squared if _jolt > 0.0 and _jolt_outer > _outer \
			else _silent_squared
	var origin := _agent.global_position
	if origin.distance_squared_to(at) > silent_squared:
		return 0.0
	return _falloff_at(GroundShape.eccentric_distance(origin, _agent.velocity(), at))

## The field at an eccentric distance: the kind's falloff, and the running jolt's on top.
func _falloff_at(distance: float) -> float:
	var total := Field.falloff(distance, _intensity, _inner, _outer)
	if _jolt > 0.0:
		total += Field.falloff(distance, _jolt_intensity * Bump.startle_left(_jolt, _jolt_for), _jolt_inner,
				_jolt_outer)
	return total

## The city's map the body walks, or null for a data-level rig built without one.
##
## Overrides ExcitementSource.wall_grid.
func wall_grid() -> WorldMap:
	return _agent.lane().map()

## The body's velocity, which already carries its turns, yields, door holds and pockets.
##
## Overrides ExcitementSource._projection_velocity.
func _projection_velocity() -> Vector2:
	return _agent.velocity()

## The furthest this body's field can currently reach: its ordinary outer radius, or the jolt's if
## one is running and reaches further (a car's `CAR_HORN_OUTER_RADIUS` past its `CAR_OUTER_RADIUS`),
## grown forward by `Field.scale()` at the fastest its kind ever moves — the top of its speed
## range rather than its current speed, so a body mid-approach is not skipped early on a reach that
## no longer describes it. No body to add a segment's length for, unlike an event's
## `EventDef.field_reach()`.
##
## Overrides ExcitementSource._projection_reach.
func _projection_reach() -> float:
	var reach := _outer
	if _jolt > 0.0:
		reach = maxf(reach, _jolt_outer)
	return reach * _reach_scale

## Every input the samples read, by value, every jolt value afresh: the crowd can move or startle
## this body without advancing its own clock.
##
## Overrides ExcitementSource._projection_key.
func _projection_key(player_position: Vector2, velocity: Vector2) -> Array:
	return [_agent.global_position, player_position, _player_velocity, velocity, _car,
		_jolt, _jolt_for, _jolt_intensity, _jolt_inner, _jolt_outer]

## The squared distance past which `_projected_field()` answers zero: the jolt's while it reaches
## further than the body's own field, the ordinary field's otherwise.
##
## Overrides ExcitementSource._projection_silent_squared.
func _projection_silent_squared() -> float:
	return _jolt_silent_squared if _jolt > 0.0 and _jolt_outer > _outer else _silent_squared

## Where the body stands and how far its field reaches, read once before the projection samples,
## since neither moves while it does.
var _projected_from := Vector2.ZERO
var _projected_silent_squared := 0.0

## Overrides ExcitementSource._begin_the_projection.
func _begin_the_projection(_velocity: Vector2) -> void:
	_projected_from = _agent.global_position
	_projected_silent_squared = _projection_silent_squared()

## The field at one sample of the projection, the same as `_field()` there. A crowd body's field
## lives in plain px, so it is asked at her place slid back by what the body has moved, and the
## body's own velocity, the one the projection runs on, orients it.
##
## Overrides ExcitementSource._projected_field.
func _projected_field(its_place: Vector2, her_place: Vector2, velocity: Vector2) -> float:
	var sample := her_place - (its_place - _projected_from)
	if _projected_from.distance_squared_to(sample) > _projected_silent_squared:
		return 0.0
	return _falloff_at(GroundShape.eccentric_distance(_projected_from, velocity, sample))

## Whether this car's strike box reaches her before the horizon is out, on its current course, her
## position held fixed, over the same rectangle `CarStrike.hits()` tests for the collision (`Crowd._strike()`): the car's
## front half, from its centre forward. Never for a walker — nothing about a pedestrian ends the day
## — and never for a car already too slow to strike at all (`CarStrike.hits()`'s own guard).
##
## Overrides ExcitementSource.will_be_lethal.
func will_be_lethal(player_position: Vector2) -> bool:
	var agent := _agent
	if not _car or agent.speed() < Tuning.CAR_STRIKE_MIN_SPEED:
		return false
	var vel := agent.velocity()
	var forward := agent.heading()
	# A fast car covers more than its front half between two samples, so the question is answered on
	# the line rather than by stepping: slid along its heading, the box covers her from its nose
	# backwards, so she is struck when the way to its nose is driven within the horizon.
	var drives := maxf(0.0, vel.dot(forward)) * Tuning.EXPECTED_IMPACT_HORIZON
	return VehicleFootprint.of(VehicleFootprint.CROWD_CAR).front_comes_over(agent.global_position, forward,
			player_position, drives)
