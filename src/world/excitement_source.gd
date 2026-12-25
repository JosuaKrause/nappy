class_name ExcitementSource
extends RefCounted
## **One thing in the world that charges the baby**: an event (`EventExcitement`) or a body in the
## crowd (`CrowdExcitement`), composed into it and handed its body. Everything the two have in
## common lives here once — the ledger of what it has landed on her, the walls its field does not
## pass, what she is doing this frame, the cached present rate, the projection of the next
## `Tuning.EXPECTED_IMPACT_HORIZON` seconds and the caret's strength — and a type says only what is
## its own: its field, how far it reaches, the velocity and key its projection runs on, whether it
## projects at all, its clock, whether its course is lethal and what its caret is keyed on.
##
## **Nothing pushes a value at the baby.** `Baby` asks the world
## (`WorldContext.excitement_sources_at()`) for `[source, contribution]` pairs, sums them, and hands
## each source its exact share of what landed (`accumulate_landed()`), so a source's `landed()` can
## never disagree with what the bar did.
## `ExcitementHalo` reads `landed()` back for the rims and asks `expected_impact_at()` and
## `will_be_lethal()` for the carets.
##
## In the world layer: it knows the map its walls are asked of (`WorldMap`) and nothing about
## events, the crowd or how a rim is drawn. A base source has no field at all, which is what a test
## world that answers a fixed noise hands the baby.

## The width of `landed()`'s sliding sum, in seconds — `Tuning.EXPECTED_IMPACT_HORIZON` read
## backward rather than a number of its own: the caret projects the same five seconds forward.
##
## **A true sum, not a decayed average** *(2026-09-08, the player: "if a honking car caused 35
## excitement to the player that's the number that informs the color of the halo")*: a 35-point
## burst reads as 35 for the whole window and then drops, so each source keeps its own list of
## `[when, points]` entries. **`when` is the source's own simulation clock** (`clock()`), so a pause
## longer than the window empties no halo, and a test measures the window on simulated time. Long
## enough that a three-second `cat_dash` colours at all, short enough that a source she walked away
## from stops colouring promptly *(2026-09-07: "5s sounds good for now")*.
const WINDOW := Tuning.EXPECTED_IMPACT_HORIZON

## A source's own share of the decay the bar took over the same window, in proportion to what it
## landed, subtracted from what it landed, floored at zero *(playtest 112: "he gets deep red but my
## bar doesn't move up much. it was supposed to indicate the actual amount I receive over a time
## window")*. `landed` is still traced from the meter, never recomputed from the field.
##
## **The floor is why the sum is exact.** Every source's share scales by the one factor
## `decay / total_landed`, so either it is under one and the nets sum to `total_landed − decay`, the
## bar's own rise, or it is at least one and every source floors to zero together: when the bar is
## not climbing, nothing reads red. `total_landed` is every candidate's `landed()`, picked or not.
## Zero when nothing has landed from anybody.
static func net_landed(landed: float, total_landed: float, decay: float) -> float:
	if total_landed <= 0.0:
		return 0.0
	return maxf(0.0, landed - decay * (landed / total_landed))

## The thing in the world this source charges her from (`body()`).
var _body: Node2D

## How this source's rim is drawn (`rim()`).
var _rim: SourceRim = null

## Whether another source is charging her in this one's place this frame (`is_outranked()`).
var _outranked := false

## The thing in the world this source charges her from: where its field stands
## (`global_position`), and whether it is still there (`is_queued_for_deletion()`). Handed back as
## it is held, so a body freed since answers `is_instance_valid()` false rather than failing here.
func body() -> Node2D:
	return _body

## How this source's rim is drawn, handed in by the body that owns the picture (`SourceRim`), or null
## for a source nobody draws.
func rim() -> SourceRim:
	return _rim

## Gives the source the rim `ExcitementHalo` lights on its body.
func use_rim(the_rim: SourceRim) -> void:
	_rim = the_rim

## Whether another source of the same kind is the one charging her in this one's place this frame,
## so this one is not projected (`expected_gross_at()` answers zero) and is not picked for a rim
## (`ExcitementHalo._select_sources()`). Told from outside, once a frame (`set_outranked()`): a region
## boundary's structures charge as their strongest (`EventSources`). False until somebody says
## otherwise.
func is_outranked() -> bool:
	return _outranked

## Tells the source whether another is charging her in its place this frame (`is_outranked()`),
## once a frame, from `EventManager`.
func set_outranked(outranked: bool) -> void:
	_outranked = outranked

func _init(the_body: Node2D) -> void:
	_body = the_body

# --------------------------------------------------------------- what she does ---

## Where the caret measures her from (`caret_strength()`): where this source hears she is, or
## `Vector2.INF` for nowhere. A source with no account of its own measures from nowhere; a crowd
## body is told the point once a frame while it can matter (`CrowdExcitement.set_her_at()`,
## `CrowdExcitement.has_anything_for()`) and an event hears it from its manager's word (`WhereSheIs`).
func _her_at() -> Vector2:
	return Vector2.INF

## Her current velocity, her decay rate (`Baby.decay_rate()`) and the baby's sensitivity
## (`Baby.current_sensitivity()`): everything `expected_impact_at()` needs to answer "if she keeps
## doing what she is doing". The defaults answer held still, nothing given back and nothing damped,
## for any caller — a data-level test among them — that has not said otherwise.
var _player_velocity := Vector2.ZERO
var player_decay_rate := 0.0
var _player_sensitivity := 1.0

## What `ExcitementHalo` tells each candidate once a frame through `set_expected_horizon()`: the
## points every candidate is projected to land over the horizon, and the decay the bar would give
## back meanwhile. `-1.0`, the default, means nobody has, and `expected_impact_at()` nets the whole
## nominal decay against this source alone.
var _player_expected_total_landing := -1.0
var _player_expected_decay_taken := 0.0

## This frame's player velocity, decay rate and sensitivity, told once a frame to every candidate by
## `ExcitementHalo`, picked or not, since a source below the halo's floor can still be worth a
## caret. Her motion only: where she is reaches a source another way (`_her_at()`).
func set_her_motion(velocity: Vector2 = Vector2.ZERO, decay_rate: float = 0.0,
		sensitivity: float = 1.0) -> void:
	_player_velocity = velocity
	player_decay_rate = decay_rate
	_player_sensitivity = sensitivity

## Told once a frame by `ExcitementHalo`, after every candidate's `expected_gross_at()` has been
## asked at the same position and its `projected_series()` read: the totals have to be gathered
## before any one source's share of the decay can be known. `total_landing` is everything every
## candidate is projected to land over the horizon, the present rates included and her sensitivity
## applied; `decay_taken` is what the bar would give back over it (`Baby.decay_taken_over()`).
func set_expected_horizon(total_landing: float, decay_taken: float) -> void:
	_player_expected_total_landing = total_landing
	_player_expected_decay_taken = decay_taken

# ------------------------------------------------------------- what has landed ---

## `[when, points]` entries landed on her from this source, `when` from `clock()`, for whatever is
## still inside `WINDOW`. Lazily grown: a source that has never landed anything keeps it empty.
var _landed_history: Array = []

## The running total behind `landed_ever()`.
var _landed_ever := 0.0

## Every point this source has ever landed on her meter, never pruned — the running total
## `EncounterWatch` measures an encounter's share against, since `landed()` keeps only `WINDOW`
## and an encounter can be longer. Telemetry only: nothing that decides anything reads it.
func landed_ever() -> float:
	return _landed_ever

## Called once, on the first point this source lands on her, or not at all while unset: how a
## creator hears that a source reached her without this source knowing who asked
## (`EventSpawner`'s pelican).
var _on_first_landing := Callable()

## Hands it what it calls, once, when the first point lands on her (`accumulate_landed()`).
func when_it_first_lands(tell: Callable) -> void:
	_on_first_landing = tell

var _first_landing_told := false

## Folds an exact points share into the window. `points` is not recomputed here:
## `Baby._update_excitement()` traces it back from the meter's own sum as this source's share of
## what landed this frame — `contribution × sensitivity × delta` — so the halo can never disagree
## with what the bar did *(2026-09-08, the player: "don't derive it from the source numbers but
## trace an increase in excitement back to its constituents")*.
func accumulate_landed(points: float) -> void:
	_prune_landed_history()
	if points > 0.0:
		_landed_history.append([clock(), points])
		_landed_ever += points
		if _on_first_landing.is_valid() and not _first_landing_told:
			_first_landing_told = true
			_on_first_landing.call()

## The sum of every entry still inside `WINDOW`. Pruned here too, not only on write, so a source
## nobody has visited in a while reports honestly the moment it is asked.
func landed() -> float:
	if _landed_history.is_empty():
		return 0.0
	_prune_landed_history()
	var total := 0.0
	for entry: Array in _landed_history:
		total += entry[1] as float
	return total

func _prune_landed_history() -> void:
	var cutoff := clock() - WINDOW
	while not _landed_history.is_empty() and _landed_history[0][0] < cutoff:
		_landed_history.pop_front()

## This source's own simulation clock, in seconds, which `landed()` measures its window on.
func clock() -> float:
	return 0.0

# ---------------------------------------------------------------- the present ---

## Whether the present rate is cached once per `_contribution_stamp()` and point: a type whose field
## changes only when its own stamp moves says so. A crowd body is moved and startled from outside
## its own step, so a cache keyed on its clock could answer with the jolt or the position from
## before the bump that tick, the one frame a fresh startle is meant to show on.
var _caches_contribution := false
var _contribution_stamp_was := NAN
var _contribution_point_was := Vector2.INF
var _contribution_was := 0.0

## Excitement per second this source delivers at a point: its field (`_field()`), and zero wherever
## a wall stands between it and the point (`_walled_off_now()`).
##
## **Nothing reaches her through a building** *(plaid-wombat, inbox #554: "Excitement should not go
## through any wall")*: the wall is asked only of a positive field, so a source out of reach costs
## no line at all. The meter's sum, the halo's pick and the caret's present rate ask the same point
## in a frame, which is what the cache is for, for a type that keeps one.
func contribution_at(at: Vector2) -> float:
	if not _caches_contribution:
		var field := _field(at)
		if field > 0.0 and _walled_off_now(_body.global_position, at):
			return 0.0
		return field
	var stamp := _contribution_stamp()
	if stamp == _contribution_stamp_was and at == _contribution_point_was:
		return _contribution_was
	var result := _contribution_uncached(at)
	_contribution_stamp_was = stamp
	_contribution_point_was = at
	_contribution_was = result
	return result

## Forces the next `contribution_at()` to recompute rather than trust the cache: for a field that
## changed without its stamp moving.
func invalidate_contribution() -> void:
	_contribution_stamp_was = NAN

func _contribution_uncached(at: Vector2) -> float:
	var field := _field(at)
	if field > 0.0 and _walled_off_now(_body.global_position, at):
		return 0.0
	return field

## The field alone at a point, no wall asked: zero for a base source.
func _field(_at: Vector2) -> float:
	return 0.0

## What the present rate's cache is keyed on with the point, for a type that keeps one.
func _contribution_stamp() -> float:
	return NAN

# ------------------------------------------------------------------ the walls ---

## The map whose walls this source's field does not pass (`WorldMap.wall_between()`), or null for
## nowhere walled. Read by the debug view's fields layer too, which cuts a source's outline along
## the same lines (`DebugLayers.open_runs()`).
func wall_grid() -> WorldMap:
	return null

## The last line `contribution_at()` asked about and its answer, kept by value. The answer depends
## on nothing but the two points and the map, so a body moved from outside is a new key and nothing
## here can answer stale the way a clock-keyed cache of the field would.
var _wall_from := Vector2.INF
var _wall_to := Vector2.INF
var _wall_grid: WorldMap = null
var _wall_answer := false

## Whether a wall stands between a source at `source_at` and her at `her_at`, deep enough to keep
## its excitement from her, through that one-line cache, for `contribution_at()` alone: the
## projection asks the map itself (`_sample_expected_landed()`), a different pair at every step, which
## would only push the frame's own pair out.
func _walled_off_now(source_at: Vector2, her_at: Vector2) -> bool:
	var grid := wall_grid()
	if source_at != _wall_from or her_at != _wall_to or grid != _wall_grid:
		_wall_from = source_at
		_wall_to = her_at
		_wall_grid = grid
		_wall_answer = grid != null and grid.wall_between(source_at, her_at)
	return _wall_answer

# ------------------------------------------------------------ the next seconds ---

## One bounded integral cache per source, with a by-value key rather than a clock or identity.
var _expected_landed_key: Array = []
var _expected_landed_cache := 0.0

## The gross points this source is anticipated to land over `Tuning.EXPECTED_IMPACT_HORIZON` **if
## she and it both carry on exactly as they are**, before the decay the bar would give back is netted
## against it: its gain above what it lands now. It leaves behind the series of the projection it
## just made (`projected_series()`), which `ExcitementHalo` sums once a frame to learn everything
## that lands, what the horizon's decay is stepped through and shared between
## *(2026-09-20: "caret communicates anticipated net gain. basically if I keep doing what I'm doing
## I very likely get that amount in net gain")*. Her `_player_velocity` moves her through the
## projection as the source's own `_projection_velocity()` moves it.
##
## **Skipped without sampling once neither body is moving, or the pair's closing speed cannot cross
## the reach inside the horizon.** Floored at zero and scaled by `_player_sensitivity` here, so the
## gain is already in the units the shared decay is taken out of. The present rate
## subtracted is the real `contribution_at()` — what she is charged right now — so the answer is the
## approach minus the honest present.
##
## **The reach is asked before whether it projects at all** (`_projects()`): every check before the
## sampling answers zero, and most of a day's sources are out of reach, so the type's question is
## asked only of the few near enough to matter. The halo asks this of every candidate every drawn
## frame. What each check leaves in the series is `projected_series()`'s: nothing for a source
## outranked or out of reach, its present rate held for one in reach that is not sampled.
##
## **A source whose silent distance is known is also skipped when the pair's closest approach in the
## horizon stays beyond it** (`_projection_silent_squared()`): the reach above only asks how far
## the pair could close, so a body she is walking away from, or passing wide of, is inside it and
## has every sample zero. No sample the skip leaves out would have been above zero, so the answer is
## the one the sampling gives.
func expected_gross_at(player_position: Vector2) -> float:
	_series_from = _Series.NONE
	if _outranked:
		return 0.0
	var velocity := _projection_velocity()
	var closing := _player_velocity - velocity
	var reach := closing.length() * Tuning.EXPECTED_IMPACT_HORIZON + _projection_reach()
	if _body.global_position.distance_to(player_position) > reach:
		return 0.0
	if (velocity.is_zero_approx() and _player_velocity.is_zero_approx()) or not _projects():
		_hold_the_present(contribution_at(player_position))
		return 0.0
	if _never_comes_within_the_silent_distance(player_position, closing):
		return 0.0
	var current_rate := contribution_at(player_position)
	_begin_the_projection(velocity)
	var future_integral: float
	var key := _projection_key(player_position, velocity)
	if key.is_empty():
		future_integral = _sample_expected_landed(player_position, velocity)
	else:
		if key != _expected_landed_key:
			_expected_landed_cache = _sample_expected_landed(player_position, velocity)
			_expected_landed_key = key
		future_integral = _expected_landed_cache
	_series_from = _Series.SAMPLED
	var gross := future_integral - current_rate * Tuning.EXPECTED_IMPACT_HORIZON
	return maxf(gross * _player_sensitivity, 0.0)

## Which series `projected_series()` answers: none (projected to land nothing), the sampled one
## (cached with the integral under the same key) or the present rate held.
enum _Series { NONE, HELD, SAMPLED }
var _series_from := _Series.NONE

## The rate, in points a second before her sensitivity, this source is projected to put out at each
## sample of the horizon, as sampled (`_sample_expected_landed()`). Cached with
## `_expected_landed_cache` under `_expected_landed_key`, so a path that does not sample never
## overwrites it. Reused, never reallocated.
var _series_sampled := PackedFloat64Array()

## The present rate held at every sample, for a source in reach that is not sampled. Reused.
var _series_held := PackedFloat64Array()
var _series_held_rate := 0.0

## The empty series, answered wherever nothing is projected to land. Never written.
var _no_series := PackedFloat64Array()

## The rate this source is projected to put out at her at each sample of the horizon, in points a
## second **before her sensitivity**, as of the last `expected_gross_at()` asked: `ExcitementHalo`
## sums it over every candidate to know what the horizon lands in all, and the bar is stepped through
## that sum. **Empty when it is projected to land nothing** (outranked, out of reach, never inside its
## silent distance, or standing in no field). A source in reach that is not sampled (both bodies
## still, or it does not project) holds its present rate at every sample: a named approximation, the
## same premise as its gain of 0. The caller reads it and never writes into it.
func projected_series() -> PackedFloat64Array:
	match _series_from:
		_Series.SAMPLED:
			return _series_sampled
		_Series.HELD:
			return _series_held
	return _no_series

## Holds `rate` at every sample of the horizon (`projected_series()`), or nothing where it is zero.
func _hold_the_present(rate: float) -> void:
	if rate <= 0.0:
		return
	var steps := sample_count(Tuning.EXPECTED_IMPACT_HORIZON)
	if _series_held.size() != steps or _series_held_rate != rate:
		_series_held.resize(steps)
		_series_held.fill(rate)
		_series_held_rate = rate
	_series_from = _Series.HELD

## Only the future integral is reusable. Each sample asks the field at the two places the pair will
## stand at that moment, where the source will be (`its_place`) and where she will be
## (`her_place`), and `_projected_field()` prices them as it prices the pair at the present. The
## walls are asked between the same two places (`WorldMap.wall_between()`): a wall stays where it is,
## so it is asked about the two bodies themselves and never about a point slid to stand for one.
## Each sample's rate, after the wall check, is also written into the series `projected_series()`
## reads.
func _sample_expected_landed(player_position: Vector2, velocity: Vector2) -> float:
	var dt := SAMPLE_STEP
	var steps := sample_count(Tuning.EXPECTED_IMPACT_HORIZON)
	if _series_sampled.size() != steps:
		_series_sampled.resize(steps)
	var integral := 0.0
	# Where it stands and the walls it asks, read once: neither moves while it samples.
	var from := _body.global_position
	var grid := wall_grid()
	for i in steps:
		var t := float(i + 1) * dt
		var its_place := from + velocity * t
		var her_place := player_position + _player_velocity * t
		var rate := _projected_field(its_place, her_place, velocity)
		if rate > 0.0 and grid != null and grid.wall_between(its_place, her_place):
			rate = 0.0
		_series_sampled[i] = rate
		integral += rate * dt
	return integral

## The net points this source is anticipated to add to the bar over the horizon — the caret's own
## answer to *"if I keep doing what I'm doing, how much will I get"*: `expected_gross_at()` less her
## the decay the bar would give back over the same horizon.
##
## **Shared with every other source when `ExcitementHalo` drives the frame, charged against this
## source alone otherwise** *(2026-09-20, on the unshared answer: "with two sources near her every
## caret reads low")*. `net_landed()`'s arithmetic, forward instead of back: the gross is the gain
## above what lands now, the total is all that lands over the horizon, and the decay is what the bar
## gives back stepped from what it holds (`Baby.decay_taken_over()`), so a calm bar gives back only
## what arrives and the carets of the things that land share it as their rims will. Told nothing
## (`set_expected_horizon()` never called), it nets the whole nominal decay against this source.
##
## **A source whose catch is a cost adds it whole** (`_expected_catch_at()`): the answer is the larger
## of the net and that catch. The net alone cannot show it, since it charges five seconds of decay
## against a cost that lands in one, and the field the projection samples does not contain the cost.
func expected_impact_at(player_position: Vector2) -> float:
	var gross := expected_gross_at(player_position)
	var net := 0.0
	if gross > 0.0:
		if _player_expected_total_landing >= 0.0:
			net = net_landed(gross, _player_expected_total_landing, _player_expected_decay_taken)
		else:
			net = maxf(gross - player_decay_rate * Tuning.EXPECTED_IMPACT_HORIZON, 0.0)
	return maxf(net, _expected_catch_at(player_position))

## The seconds between two samples of the projection.
const SAMPLE_STEP := 0.25

## How many samples the projection takes over `horizon` seconds, at `SAMPLE_STEP` apart, the first
## one step in. The one place the count is worked out: the sampling and the skip below both read it.
static func sample_count(horizon: float) -> int:
	return int(round(horizon / SAMPLE_STEP))

## The time of the projection's last sample over `horizon`: the end of the window the skip looks
## along. It is the horizon only where the horizon is a whole number of steps; a horizon between two
## steps rounds to the nearer one, and the last sample may land past it.
static func _sample_window(horizon: float) -> float:
	return float(sample_count(horizon)) * SAMPLE_STEP

## Whether a pair at `offset` (her place less the source's) closing at `closing` never comes
## within the square root of `silent_squared` of one another from now to `window` seconds on. The
## closest approach is taken on the continuous course, a superset of the samples the projection
## takes, and the bound is the silent distance squared plus a hundredth of it and one square pixel,
## which is left over for the rounding between the two ways of working the same positions out, so a
## skipped projection has every sample past the distance its field is exactly zero beyond.
static func _never_closes_within(offset: Vector2, closing: Vector2, silent_squared: float,
		window: float) -> bool:
	var closing_squared := closing.length_squared()
	var at := 0.0
	if closing_squared > 0.0:
		at = clampf(-offset.dot(closing) / closing_squared, 0.0, window)
	return (offset + closing * at).length_squared() > silent_squared * 1.01 + 1.0

## Whether the projection can be skipped: this source states its silent distance
## (`_projection_silent_squared()`) and the pair never comes within it over the samples' window.
func _never_comes_within_the_silent_distance(player_position: Vector2, closing: Vector2) -> bool:
	var silent_squared := _projection_silent_squared()
	if silent_squared == INF:
		return false
	return _never_closes_within(player_position - _body.global_position, closing, silent_squared,
			_sample_window(Tuning.EXPECTED_IMPACT_HORIZON))

## The squared distance from where this source stands past which the field its projection samples
## is exactly zero, at every sample, or `INF` for a source that states none, which is projected
## whenever its reach allows. Stated only where the projected field itself answers zero beyond it.
func _projection_silent_squared() -> float:
	return INF

## Whether this source projects anything at all right now.
func _projects() -> bool:
	return true

## The velocity the projection moves this source at.
func _projection_velocity() -> Vector2:
	return Vector2.ZERO

## What this source's catch lands on her, whole, if it is about to catch her and the catch is a cost
## rather than the end of the day; 0.0 for a source with no such catch. It is for a cost that lands in
## about a second and that no projection of the source's field contains: `expected_impact_at()`
## answers the larger of its net and this, and `caret_strength()` reads that, so the caret stands
## over the source from the moment it is about to land. **The answer is after her sensitivity**
## (`_player_sensitivity`), the units the net is in, and has no decay netted against it.
func _expected_catch_at(_player_position: Vector2) -> float:
	return 0.0

## The furthest this source's field can reach, which the projection's early-out is stated over.
func _projection_reach() -> float:
	return 0.0

## Anything the projection works out once before it samples, `velocity` the course it runs on.
func _begin_the_projection(_velocity: Vector2) -> void:
	pass

## Every input the projection's samples read, by value, or empty where none is cached.
func _projection_key(_player_position: Vector2, _velocity: Vector2) -> Array:
	return []

## The field at one sample of the projection: the source at `its_place` moving at `velocity`, her
## at `her_place`. A type whose field is priced by a distance between the two places asks them both;
## one whose field lives in plain px may slide her by what the source has moved.
func _projected_field(_its_place: Vector2, _her_place: Vector2, _velocity: Vector2) -> float:
	return 0.0

## Whether this source's course puts her where it ends the day before the horizon is out, her
## position held fixed: the doubled caret's question. Never, for a base source.
func will_be_lethal(_player_position: Vector2) -> bool:
	return false

# ------------------------------------------------------------------ the caret ---

var _caret_muted := false
var _caret_key_was: Variant = null
var _caret_known := false
var _caret := 0

## The caret's own answer for this source, 0 (none), 1 (amber) or 2 (doubled red), against where
## she is (`_her_at()`): doubled exactly when `will_be_lethal()`, amber when `expected_impact_at()` reaches
## `Tuning.EXPECTED_IMPACT_POINTS` (the net, or the whole catch of a source whose catch is a cost,
## `_expected_catch_at()`) *(2026-09-08, the player: "carets shouldn't be chosen by source
## value but by expected impact value")*. **Cached on `_caret_key()`**: a body's drawing and its
## redraw check both ask in the same frame, and each answer is a fresh sampling loop.
func caret_strength() -> int:
	if _caret_muted:
		return 0
	var key: Variant = _caret_key()
	if _caret_known and key == _caret_key_was:
		return _caret
	_caret_known = true
	_caret_key_was = key
	_caret = 0
	if _may_mark():
		var her := _her_at()
		if will_be_lethal(her):
			_caret = 2
		elif expected_impact_at(her) >= Tuning.EXPECTED_IMPACT_POINTS:
			_caret = 1
	return _caret

## Takes this source's caret down (`caret_strength()` answers 0) or puts it back, and has its body
## redraw: a lost day's beat marks only the thing that caused it (`LossFocus`).
func mute_caret(muted: bool) -> void:
	_caret_muted = muted
	if is_instance_valid(_body):
		_body.queue_redraw()

## What the caret's answer is cached on: the clock, unless a type says otherwise.
func _caret_key() -> Variant:
	return clock()

## Whether this source may carry a caret at all right now: not before anybody has said where she is.
func _may_mark() -> bool:
	return _her_at() != Vector2.INF
