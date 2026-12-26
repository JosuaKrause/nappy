class_name EventExcitement
extends ExcitementSource
## **An event as a thing that charges the baby** (`ExcitementSource`), composed into its
## `EventInstance` as `excitement`: what is an event's own and nothing else — its field
## (`EventInstance.field_at()`, the row's falloff over its shape, damped by its phase), the walls it
## does not pass, the course its projection runs on, whether that course is lethal, and what its
## caret is keyed on.
##
## **Handed its row and where she is as its instance is set up** (`use_row_and_where_she_is()`),
## since neither changes under it: what its field is (how far it is silent beyond, whether it
## passes walls, how far it reaches, whether it ends the day and within what, whether it is a car
## or ambient) it asks the row, and its instance only what changes — its phase, its age, where it
## stands, its present rate and course, its birds and its car's strike.
##
## **Its caret measures her from where its instance hears she is** (`WhereSheIs.at()`), the handle
## `EventManager` tells once a physics tick, for the chase, the leaving check and the caret alike:
## one point from one channel, so the caret and the event's behaviours can never disagree about
## where she stands.

## Open ground, the walls a field from outside meets.
static var _NO_WALLS := WorldMap.open_ground()

var _event: EventInstance
## The row its instance is a live one of, handed in as the instance is set up
## (`use_row_and_where_she_is()`); none until then.
var _row: EventDef = null
## Where she is, as its instance hears it (`WhereSheIs`), handed in with the row; nowhere until
## then.
var _where := WhereSheIs.nowhere()

## The rate the projection carries, worked out once before it samples
## (`EventInstance.caret_intensity_over_horizon()`).
var _live_intensity := 0.0

## The field's datum, read once before the projection samples, since nothing about it moves while it
## does: where it stands, the shape its row prices it from (`EventDef.datum()`) and the axis its
## body lies along (`EventInstance.solid_axis()`), and whether a sample can be priced off them
## directly (`_direct`) — not for a flock, whose birds are each their own field, nor for a rate or
## a course `EventInstance.field_at()` would not take as given, which it then answers in full.
var _from := Vector2.ZERO
var _shape: GroundShape = null
var _axis := Vector2.ZERO
var _flock := false
var _direct := false

func _init(event: EventInstance) -> void:
	super(event)
	_event = event
	# The field changes only with the event's own age, which moves only in its own step; a change
	# made from outside that step (a phase changed by its manager, a mast silenced) invalidates it.
	_caches_contribution = true

## The event's own clock, which stops once it is finished, so a spent instance's window simply
## stops moving rather than draining after nothing more can land.
##
## Overrides ExcitementSource.clock.
func clock() -> float:
	return _event.clock()

## Hands it its instance's row and where she is as its instance hears it (`EventInstance.setup()`),
## so the caret, the instance's behaviours and its look ask one object.
func use_row_and_where_she_is(row: EventDef, where: WhereSheIs) -> void:
	_row = row
	_where = where

## Where its instance hears she is, which its manager tells on the physics tick and nothing else
## tells (`ExcitementHalo` tells it her motion once a drawn frame, never where she is): the one point its behaviours, its look and its
## caret all read.
##
## Overrides ExcitementSource._her_at.
func _her_at() -> Vector2:
	return _where.at()

## Overrides ExcitementSource._contribution_stamp.
func _contribution_stamp() -> float:
	return _event.age()

## **The distance from where the event stands past which its field is exactly zero**, whatever its
## rate, course or phase: its row's `EventDef.silent_beyond()`, or `INF` while no such distance holds
## round the node, for a flock, whose birds carry the field elsewhere, and for anything leaving,
## whose guard may have walked away from his band. The present rate (`_field()`) and the projection's
## skip (`_projection_silent_squared()`) both ask here.
func _silent_from_where_it_stands() -> float:
	if _event.is_on_its_way_out() or not _event.birds().is_empty():
		return INF
	return _row.silent_beyond()

## **A source beyond `_silent_from_where_it_stands()` of the point answers zero before anything else
## is asked** — its intensity, its velocity, its shape — since its field is zero there by
## construction.
##
## Overrides ExcitementSource._field.
func _field(at: Vector2) -> float:
	var reach := _silent_from_where_it_stands()
	if _event.global_position.distance_squared_to(at) > reach * reach:
		return _event.startle_at(at)
	return _event.field_at(at, -1.0, Vector2.INF) + _event.startle_at(at)

## The map the event stands on, its buildings outdoors and the building's walls indoors — open
## ground for a row no wall stops (`EventDef.passes_walls()`), so the debug view's fields layer cuts
## its outline exactly where the meter does.
##
## Overrides ExcitementSource.wall_grid.
func wall_grid() -> WorldMap:
	return _NO_WALLS if _row.passes_walls() else _event.world_map()

## Nothing finished or leaving projects anything.
##
## Overrides ExcitementSource._projects.
func _projects() -> bool:
	return not (_event.is_gone() or _event.is_on_its_way_out())

## **The row's live course** (`EventInstance.caret_velocity()`), because the caret asks what this
## thing is on its way to doing rather than what a telegraph has it doing: a pursuer holding its
## stand-off is still, and about to lunge.
##
## Overrides ExcitementSource._projection_velocity.
func _projection_velocity() -> Vector2:
	return _event.caret_velocity()

## Overrides ExcitementSource._projection_reach.
func _projection_reach() -> float:
	return _row.field_reach()

## So that a row she and it never come within its silent distance of each other is not sampled,
## which is most of a day's rows: they are inside the reach the pair could close and have every
## sample zero.
##
## Overrides ExcitementSource._projection_silent_squared.
func _projection_silent_squared() -> float:
	var reach := _silent_from_where_it_stands()
	return reach * reach

## **The row's live rate** (`EventInstance.caret_intensity_over_horizon()`): its telegraph's damping
## undone, its pulse at the horizon's mean. And the field's datum, so that each sample is the kernel
## `EventInstance.field_at()` ends in (`EventInstance.field_distance_from()`, then the row's
## `EventDef.emission_at_distance()`) without asking again, twenty times over, what does not change
## between them. **The same number `field_at()` answers**: the projection runs only on a source that
## projects (`_projects()`: neither finished nor leaving, which is all `field_at()` checks before
## the kernel), and `_direct` holds only where `field_at()` would take the rate and the course as
## given and reach the kernel.
##
## Overrides ExcitementSource._begin_the_projection.
func _begin_the_projection(velocity: Vector2) -> void:
	_live_intensity = _event.caret_intensity_over_horizon()
	_flock = not _event.birds().is_empty()
	_from = _event.global_position
	_shape = _row.datum()
	_axis = _event.solid_axis()
	_direct = not _flock and _live_intensity >= 0.0 and velocity != Vector2.INF

## Every input the samples read: age alone cannot cover a retirement, silence, external movement or
## changed player state. The row's field and its shape are held by reference, since neither
## changes once it is made (a different row holds a different value).
## Empty for a flock, whose every bird has its own mutable geometry and is sampled afresh.
##
## Overrides ExcitementSource._projection_key.
func _projection_key(player_position: Vector2, velocity: Vector2) -> Array:
	if _flock:
		return []
	var row := _row
	return [_from, player_position, _player_velocity, velocity,
		_live_intensity, row.field(), _axis, row.ground_shape()]

## The field of the source at `its_place` and her at `her_place`, at the live rate, its ellipse
## oriented by the source's own velocity rather than the pair's relative heading. A flock's birds
## are each their own field about the instance's present place, so a flock is asked at her place slid
## by what the source has moved: the one case that holds the thing still.
##
## Overrides ExcitementSource._projected_field.
func _projected_field(its_place: Vector2, her_place: Vector2, velocity: Vector2) -> float:
	if not _direct:
		return _event.field_at(her_place - (its_place - _from), _live_intensity, velocity)
	return _row.emission_at_distance(
			_event.field_distance_from(its_place, _shape, _axis, her_place, velocity), _live_intensity)

## Whether this event's own course puts her inside the radius that ends the day before the horizon
## is out, her position held fixed: `EventInstance.is_lethal_at()`'s straight-line reach,
## `EventDef.lethal_reach()`, asked at every step of the projection.
##
## **Without the clear-line test**: a pursuer projected straight at her can read red while a
## building still stands between them; whether it should ask is open to overturn (the polite-rabbit
## record says why it does not). **Without the telegraph gate**: a `cyclist` ridden straight at her
## through its telegraph reads red, or the doubled caret would come only in its last fraction of a
## second. Waiting, finished or leaving refuses it: there is no course to be lethal on. **So does the
## raised hand of the man an unmarked van lets out** (the escape van's included,
## `EventInstance.is_warning_by_his_raised_hand_alone()`): he cannot catch her before his warning is
## over, and the hand itself says nothing of which kind of van he is out of: only the way he looks does.
##
## **A car that drives asks its own strike along its own course** (`EventCarDriving.will_strike()`).
##
## Overrides ExcitementSource.will_be_lethal.
func will_be_lethal(player_position: Vector2) -> bool:
	if _row.drives():
		return _event.will_strike(player_position)
	# The doubled caret, hollow or filled, is held down through the raised hand of the man an
	# unmarked van lets out: he cannot catch her before his warning is over, and whom he is after is
	# told by the way he looks.
	if _event.is_warning_by_his_raised_hand_alone():
		return false
	if _event.is_gone() or _event.is_on_its_way_out() or _event.is_waiting() \
			or not _row.ends_the_day():
		return false
	var velocity := _event.caret_velocity()
	var reach := _row.lethal_reach()
	var at := _event.global_position
	if velocity.is_zero_approx():
		return at.distance_to(player_position) <= reach
	var dt := 0.25
	var steps := int(round(Tuning.EXPECTED_IMPACT_HORIZON / dt))
	for i in steps + 1:
		var future_at := at + velocity * (float(i) * dt)
		if future_at.distance_to(player_position) <= reach:
			return true
	return false

## **A pursuer whose catch is a stop is counted as landing his stop, whole, while the gap between them
## is closing fast enough to shut inside the caret's horizon** (`PursuitSpec.stop_excitement()`: the man
## a patrol car lets out). The gap is his distance to her less his catch's reach
## (`EventDef.lethal_reach()`); it shuts when it is nothing, or when it closes at the present rate in no
## more than `Tuning.EXPECTED_IMPACT_HORIZON`: the test the mark over her head uses for a closing car.
## The answer is his stop times her sensitivity, with no decay netted against it.
##
## - **Whole**, because a stop lands in a second and the caret asks whether she is hit; the net charges
##   five seconds of decay against it and never reaches the amber line for him.
## - **From the closing rate**, his chase speed (`EventDef.chase_speed()`) less her velocity along the
##   line from him to her, because her movement counts, so a mother running away from him has no caret.
##   It is his chase speed and not his heading because he turns to her on every tick and runs straight at
##   her, so the two agree from his first step; on the tick he is set down he still faces the way the
##   spawner put him, and his chase speed does not depend on that. It is no course and works out no catch
##   time.
## - **Not at a door**: `EventOfficer` does not stop her inside a district door's hold.
## - **Outranked answers 0**: an outranked source promises nothing. It cannot happen to him, since
##   `EventManager` outranks only a row whose field counts as one barrier (`FieldSpec.as_one_barrier()`).
##
## Nothing is counted while he is gone, on his way out, waiting or has stopped her. It does not ask for a
## clear line between them, as `will_be_lethal()` does not.
##
## Overrides ExcitementSource._expected_catch_at.
func _expected_catch_at(player_position: Vector2) -> float:
	var chase := _row.pursuit()
	if chase == null or chase.stop_excitement() <= 0.0 or is_outranked():
		return 0.0
	if _event.is_gone() or _event.is_on_its_way_out() or _event.is_waiting() \
			or _event.has_stopped_her() or _where.is_held_at_a_door():
		return 0.0
	var to_her := player_position - _event.global_position
	var gap := to_her.length() - _row.lethal_reach()
	if gap > 0.0:
		var closing := _row.chase_speed() - _player_velocity.dot(to_her.normalized())
		if closing <= 0.0 or gap > closing * Tuning.EXPECTED_IMPACT_HORIZON:
			return 0.0
	return chase.stop_excitement() * _player_sensitivity

## **Keyed on where she is as well as on the age, and the pair is load-bearing.** The answer is a
## projection of this event's course against her position, and the two do not move together:
## where she is is told by the manager on its physics tick, while the look asks on the event's own
## drawn frame. Keyed on age alone, the
## first to ask would fix the answer for the whole tick.
##
## Overrides ExcitementSource._caret_key.
func _caret_key() -> Variant:
	return [_event.age(), _where.at()]

## An ambient row stands from dawn where its source puts it and never appears, so there is no moment
## to mark — the reason the fairness contract exempts an `AMBIENT` row — and nothing finished or
## leaving is marked.
##
## Overrides ExcitementSource._may_mark.
func _may_mark() -> bool:
	return not (_event.is_gone() or _event.is_on_its_way_out() or _row.is_ambient())
