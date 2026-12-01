class_name CheckpointController
extends RefCounted
## **The district doors as she meets them**: a hut's or a post's hold, the release on the far side
## and its latch, a walk under a raised boom, the crossing's warning and the one guard it sets on
## her. Everything about a door that is not one door body's own: which body takes her in, which
## hut's guard warns her, when a crossing counts (`door_crossed`). Each body's own clock and drawing
## stay on its `EventInstance`.
##
## **Handed what it works over, never fetching it**: the world the events stand in (`EventWorld`:
## the live instances it reads the door bodies from, the map its run-log lines name tiles on, the
## trace it writes them to, and where she stands), how a guard is put in the world (`_spawn`) and
## which row he is (`_guard`). What a door did it says through the world's reports
## (`EventWorld.reports()`), the one `EventReports` every part of the events shares.
## **It reads her and never moves her**: what a door does to her — taken in, held, let out — it says
## as an intent (`takes_her_in`, `holds_her`, `lets_her_out`), which the manager carries out on the
## player it was handed, synchronously, on the same tick.
## Its own door rules, as the player gave them, are in `docs/EVENTS.md`, "Checkpoints".

## How far past a door body's own solid edge the released side of a detention sets her down, beyond
## `solid_reach() + Tuning.PLAYER_BODY_RADIUS` — a few pixels of daylight rather than a shove, so
## she comes out **where the far side of the door is** and nowhere further.
##
## **Deliberately not enough to clear the hold's own trigger**, which reaches further than a body is
## wide and so cannot be escaped by any release that does not throw her past the door
## *(2026-09-12, the player: "she just spawns further away now? it should work that she has a flag
## 'just spawned' that only resets once she leaves the area. that way she can't accidentally go back
## and we don't need to place her far away".)* `ReleaseLatch` is what stops the trigger firing on
## her there. Purely a spatial clearance, so it does not move with `EventCatalogue.CHECKPOINT_DETAIN_SECONDS`. See
## `CheckpointController._release_finished_holds()`.
const CHECKPOINT_RELEASE_MARGIN := 8.0
## The world the doors stand in: the live instances, the map, the trace and the player.
var world: EventWorld
## `func(def: EventDef, at: Vector2) -> EventInstance`: puts a guard in the world.
var _spawn: Callable
## The row a crossing sets on her (`EventCatalogue.door_guard()`).
var _guard: EventDef
## **How long a door's guard warns once she has crossed its line**, in seconds (`door_guard` and its
## alley copy, `watch_the_door_lines()`): the warning every charger keeps
## (`ChargerTiming.warning()`), handed in by `EventManager`. *(Inbox #788 in minty-lemur, the
## player: "The actual crossing will start the timer and if the player goes back no charge
## happens but if they stay crossed the charge will start. Warning starts when the player is
## crossing".)*
var _crossing_warns_for: float

func _init(the_world: EventWorld, spawn: Callable, guard: EventDef,
		crossing_warning: float) -> void:
	world = the_world
	_spawn = spawn
	_guard = guard
	_crossing_warns_for = crossing_warning

## A door takes her in for its inspection: she goes in out of sight, and the camera goes to the
## door at `door_at`.
signal takes_her_in(door_at: Vector2)
## A hold locks her controls for `seconds`.
signal holds_her(seconds: float)
## An inspection lets her out at `at` on the door's far side: moved, shown, and the camera back
## on her, in that order.
signal lets_her_out(at: Vector2)

## She has crossed a district door: let out on its far side after the inspection
## (`_release_finished_holds()`, `inspected` true), or walked through its line under a
## raised boom (`watch_the_door_lines()`, `inspected` false), sent once that crossing's warning has
## run with her still across, the frame the door's own guard is set on her
## (`_run_the_crossing_warning()`): a crossing she takes back is never announced, and one made while
## another door's crossing is warning her is announced with that one or not at all
## (`_held_crossings`). `at` is the body of the door that saw it and `axis` the street's own axis,
## which every body of one door shares, so a listener can tell which door it was. Day 9's task is
## completed on it either way, and sends its trap only after an inspection
## (`ResistanceDirector._on_door_crossed()`).
signal door_crossed(at: Vector2, axis: Vector2, inspected: bool)

## Which side of a redetaining instance's own crossing she was on when its conversation started —
## `instance -> signf(...)`, the sign of her offset from the body against `facing_now()`. Present
## only while that instance's own detention is running; `_release_finished_holds()` reads
## and clears it the frame the conversation ends. See `EventDef.detains_again()`.
var _door_entry_side: Dictionary = {}

## Where she stood the last time `watch_the_door_lines()` looked, and how many outright moves
## (`Stroller.times_put_down()`) she had had by then — the frame-to-frame step the walk-under
## check reads. `Vector2.INF` until the first look of a day, so a day's first frame compares
## nothing.
var _last_seen_at := Vector2.INF
var _last_outright_moves := 0
## The guard a walked crossing last set on her, or `null` — one at a time, see
## `_set_a_guard_on_her()`.
var _guard_after_her: EventInstance = null
## **A crossing still warning her** (`watch_the_door_lines()`): the door body whose line she walked
## across, the hut or post whose guard raises his hand at her, which side of the line she crossed
## to, and for how long she has stood across it. `null` with no crossing pending.
var _crossing: EventInstance = null
var _crossing_hut: EventInstance = null
var _crossed_to := 0.0
var _crossing_for := 0.0
## The crossing's warning (`Warning`), read against `_crossing_for`: running while `_crossing` is
## warning her, `_crossing_warns_for` long.
var _crossing_warning := Warning.new()
## **Crossings held behind the one still warning her**: `[position, facing]` of each other door's
## line she walked across while `_crossing` was warning her, which starts no warning of its own.
## Each is announced (`door_crossed`) the frame that warning runs out and its guard is set on
## her, and dropped if it is called off or she walks back across that door's line first. **The
## rule, once: a walked crossing counts only if she is still across that door's line when a
## guard is set on her for it** (two doors meeting at a corner).
var _held_crossings: Array = []

## One `ReleaseLatch` per redetaining instance she has been let out of — `instance -> latch`. Armed
## the frame the release teleports her, with that instance's own trigger circle, and holding until
## she is measured outside it: the far side of a door is inside the door's own reach, so without
## this she is taken in again the instant she is put down. See `_release_finished_holds()`
## and `ReleaseLatch`, which the escape scene's own doors reuse.
var _door_release_latches: Dictionary = {}

## Forgets the day's doors: the holds, the latches, the crossing and the guard after her.
func clear() -> void:
	_door_entry_side.clear()
	_door_release_latches.clear()
	_last_seen_at = Vector2.INF
	_guard_after_her = null
	_crossing = null
	_crossing_hut = null
	_crossing_warning.stop()
	_held_crossings.clear()

## Whether the guard a walked crossing set on her is still on her: in the world, neither finished
## nor leaving. One guard at a time (`_set_a_guard_on_her()`), so a crossing starts no warning and
## sets no second guard while this holds.
func _guard_is_after_her() -> bool:
	return is_instance_valid(_guard_after_her) and not _guard_after_her.is_gone() \
			and not _guard_after_her.is_on_its_way_out()

## The region door whose hold is running right now and whose own trigger circle `world_position`
## lies inside, or `null` when this point is not inside a door. `WorldContext.excitement_sources_at()`
## asks it too, through the events' set (`EventSources.holds_her_alone()`), for the crowd half of the
## same sum.
##
## **She is *inside the hut*, so the street does not reach her.** A hold is the one state in the
## game where she is not standing on the ground the meter is being asked about: she is hidden, the
## camera has left her, and the two seconds are a toll rather than a place —
## *"it works in both directions with the same cost each time"* is the recorded rule, and fields
## that keep charging through the hold make the same crossing cost whatever happens to stand beside
## that particular door. `Baby.EXCITEMENT_DECAY_IDLE` is already zero, so nothing gives back
## either: with everything else silenced the hold is exactly `Tuning.CHAT_EXCITEMENT` and nothing
## more.
##
## **Stated over the point rather than over "a hold is running", so the query stays pure.** The
## ground a street away is not inside the hut and is answered for normally, which is what the
## telemetry, the debug fields layer and a probe sampling the map all want; she is inside the
## circle by construction for the whole hold, since the release only ever sets her down inside the
## same trigger.
##
## **`detains_again()` rather than every detainer**, which is what keeps `chatting_mother` out of it: her
## conversation happens on the pavement in plain sight, with her own picture, the player's and the
## street all still drawn, so a lorry reversing beside the two of them is part of what that
## conversation costs. A door is the opposite — she goes in.
func door_holding_her_at(world_position: Vector2) -> EventInstance:
	for instance in world.door_parts():
		if not instance.detains_again() or not instance.is_chatting():
			continue
		if instance.global_position.distance_to(world_position) <= instance.detain_distance():
			return instance
	return null

## Coming within `EventDef.detain_distance()` of an instance that has not yet chatted locks her
## controls for `detains_for()` — the one mechanic in the catalogue that takes them away rather
## than costing a meter. This is the one place that decides it, and it says so as intents
## (`holds_her`, and `takes_her_in` at a door), which the manager carries out on the player it was
## handed (`Stroller.detain()`). See `EventDef.detains_for()`, `EventInstance.start_chat()`.
##
## **Only the nearest eligible instance captures her**, and it is not an optimisation. A street
## door stands three bodies a tile apart across the street, each reaching a tile past its own edge,
## so ground that is inside two of them at once exists — and two holds starting on the same frame
## means two releases, the second reading the position the first teleported her to and sending her
## back through the door she has just come out of.
##
## **A `detains_again()` row is armed again once released, and what re-arms it is her leaving** — in
## either direction. `checkpoint_hut` and `checkpoint_post` are the two, and this is the whole of
## what makes a door a toll rather than a one-time gate. The boom between a street door's huts is
## not a third: it never inspects her (`BodySpec.SolidWhen.WHILE_LOWERED`).
##
## **And a hut never takes her in from the carriageway its own door's boom spans.** A hut's trigger
## reaches a reach past its wall, which is further than the kerb, so without this a hut would reach
## out into the road and inspect her at the boom — the boom inspecting her in all but name, and a
## raised boom never a way past. That ground is the boom's: lowered it blocks her, raised she may
## walk under it. See `_on_a_booms_carriageway()`. `has_chatted()` is
## only the gate for everything else in the catalogue, since `chatting_mother`'s own contract is one
## conversation for good. A redetaining instance is skipped while it is chatting and then while its
## own `ReleaseLatch` holds — the far side of a door is a body's width away and the trigger reaches
## further than that, so she is standing inside it the moment she is let out, and the latch is what
## says *she has not walked back in, she has not left yet*. One step outside the circle clears it
## and the ordinary distance check below re-arms the door exactly as if it had never fired.
func check_detentions() -> void:
	var body := world.player() as Stroller
	if not world.has_player() or not body:
		return
	_release_finished_holds()
	_update_door_release_latches(body.global_position)
	var nearest := hold_that_would_begin(body.global_position)
	if not nearest:
		return
	nearest.start_chat()
	if nearest.detains_again():
		# **She goes in, out of sight, and the camera goes to the door** — on the same physics frame
		# the hold starts, so no drawn frame catches her outside. Coming out is the release's
		# (`_release_finished_holds()`), on the frame she is moved.
		takes_her_in.emit(nearest.global_position)
		_end_the_guard_for_a_hold()
		var axis := nearest.facing_now()
		var offset := body.global_position - nearest.global_position
		# **Never `signf()`, which answers zero in the doorway.** Walking *across* a crossing —
		# out of the carriageway at a hut, or straight up the middle of the road at the gate —
		# puts her exactly level with the body along the street, and a zero here multiplies the
		# release distance to nothing: she is set down where she was caught, inside the trigger,
		# and held again the next frame for as long as she stands there. Level with the door is
		# not a third side; it is one of the two, chosen the same way every time.
		_door_entry_side[nearest] = -1.0 if offset.dot(axis) < 0.0 else 1.0
	holds_her.emit(nearest.detains_for())
	# `VisitCounter`'s own "chat"/"checkpoint" — `nearest.row_id()` names which. See
	# docs/TELEMETRY.md, "The page counts visits".
	world.reports().tell_player_detained(nearest.row_id())
	var awake := world.where_she_is().baby_is_awake()
	world.trace().note("chat", "%s at %s, %.1fs, baby %s, meter %s" % [
		nearest.row_id(), RunTrace.tile(world.map().world_to_tile(nearest.global_position)),
		nearest.detains_for(),
		"awake" if awake else "asleep",
		("+%.0f" % Tuning.CHAT_EXCITEMENT) if awake else "+0 (asleep)"])

## The instance whose hold would begin on this frame with her at `at`, or null: the test
## `check_detentions()` makes, here so that `EncounterWatch` asks the very same question (a pure
## read: it starts nothing). Nothing when a hold is already running, and otherwise the nearest of
## the instances that may take her in.
func hold_that_would_begin(at: Vector2) -> EventInstance:
	# **One hold at a time, and it is not the same rule as the one below.** That one settles a tie
	# inside a single frame; this one settles the *next* frame, where the body that captured her is
	# skipped as already chatting and the next one along is free to start a hold of its own on top.
	# A door's three bodies stand a tile apart and all three reach her in the middle of it, so the
	# gate took her in, the hut took her in again a frame later, and the two released her in turn —
	# the second reading the position the first had teleported her to, and charging her
	# `Tuning.CHAT_EXCITEMENT` twice for one crossing. Asked of the instances rather than of
	# `Stroller.is_detained()`, because a hold and the input lock it sets run on two clocks that can
	# end a frame apart, and it is the hold that owns the release.
	for instance in world.door_parts():
		if instance.is_chatting():
			return null
	var nearest: EventInstance = null
	var nearest_range := INF
	for instance in world.door_parts():
		if not instance.detains_her() or instance.is_gone() or instance.is_on_its_way_out():
			continue
		if instance.is_chatting():
			continue
		if not instance.detains_again() and instance.has_chatted():
			continue
		# Every test here is a pure filter, so their order decides nothing but the cost: the range
		# comes before the boom's, which walks every live instance, since a door she is not inside
		# is almost every door.
		var range_to := instance.global_position.distance_to(at)
		if range_to > instance.detain_distance() or range_to >= nearest_range:
			continue
		var latch: ReleaseLatch = _door_release_latches.get(instance)
		if latch and latch.holds():
			continue
		if instance.detains_again() and _on_a_booms_carriageway(instance, at):
			continue
		nearest = instance
		nearest_range = range_to
	return nearest

## Whether `at` is on the carriageway spanned by the boom of the door `door_body` stands in — a
## live boom instance (`BodySpec.SolidWhen.WHILE_LOWERED`) on the same cross-street line (its own `facing_now()` axis),
## with `at` no further across that line from the boom's centre than the boom's own body reaches.
## The boom is laid over exactly the carriageway, so its reach is the carriageway's half-width and
## this is "she is in the road at this door" stated over the door's own geometry rather than over
## the map's tiles — the same datum the huts and the boom were placed from.
##
## `false` for an alley door, which has no boom, so a post's trigger is untouched.
func _on_a_booms_carriageway(door_body: EventInstance, at: Vector2) -> bool:
	for instance in world.door_parts():
		if not instance.is_a_boom():
			continue
		var axis := instance.facing_now()
		if absf((door_body.global_position - instance.global_position).dot(axis)) > 1.0:
			continue
		var offset := at - instance.global_position
		if (offset - axis * offset.dot(axis)).length() <= instance.solid_reach():
			return true
	return false

## The other half of `checkpoint_hut`/`checkpoint_post`'s own toll: the moment a redetaining
## instance's conversation ends, teleport her to the mirror of where she stood, reflected through
## the crossing's own cross-street line and set down **just clear of the body**, as close to the
## door as she can stand — see `CHECKPOINT_RELEASE_MARGIN`. Run *before* the ordinary
## detention pass in the same frame, so a distance check that would otherwise fire again this frame
## sees where she has just been put rather than where she was captured.
##
## **She is let out inside the door's own trigger, and that is on purpose.** The far side of a body
## she cannot walk through is a body's width away and the trigger reaches further than that, so the
## only way to land outside it is to throw her further than the door is wide — *(2026-09-12, the
## player: "she just spawns further away now? it should work that she has a flag 'just spawned' that
## only resets once she leaves the area".)* A `ReleaseLatch` armed here with that instance's own
## trigger circle is that flag: it holds until she is measured outside the circle, so standing where
## she was let out costs her nothing however long she stands there, and the toll comes back the
## moment she leaves and walks in again.
##
## **The teleport, not `move_and_slide()`.** She is standing inside the band that is about to seal
## behind her — walking her out through the world would mean colliding with the very body that is
## detaining her, which is the thing `Stroller.teleport_to()`'s own doc explains at length.
func _release_finished_holds() -> void:
	var body := world.player() as Stroller
	if not world.has_player() or not body:
		return
	for instance in world.door_parts():
		if not instance.detains_again() or not _door_entry_side.has(instance):
			continue
		if instance.is_chatting():
			continue
		var entry_sign: float = _door_entry_side[instance]
		_door_entry_side.erase(instance)
		var axis := instance.facing_now()
		# Against the body, not against the trigger: the far side of the door is where the far side
		# of the door is, and the latch below is what keeps her from being taken in again there.
		var clearance := instance.solid_reach() + Tuning.PLAYER_BODY_RADIUS \
				+ CHECKPOINT_RELEASE_MARGIN
		var offset := body.global_position - instance.global_position
		var along := offset.dot(axis)
		var released_along := -entry_sign * maxf(absf(along), clearance)
		var across := offset - axis * along
		var released_at := instance.global_position + axis * released_along + across
		lets_her_out.emit(released_at)
		# Moved, shown and the camera back, on this tick (`EventManager._let_her_out()`): the un-hide
		# does not live on the instance's own clock, since the hold that ends on its step does not
		# move her, and showing her there would draw her standing at the place she went in.
		_latch_everything_she_was_let_out_into(released_at)
		door_crossed.emit(instance.global_position, axis, true)
		world.trace().note("checkpoint", "%s at %s, %.1fs, released on the %s side" % [
			instance.row_id(), RunTrace.tile(world.map().world_to_tile(instance.global_position)),
			instance.detains_for(), _compass_of(axis, released_along)])

## Arms a `ReleaseLatch` for **every** redetaining body whose own trigger `at` is inside, not only
## the one that just let her out.
##
## Doors stand close enough together that their reaches overlap — two doors meeting at a corner —
## so the ground one hut lets her out onto can be inside another door body's reach: latching only
## the releasing body means being let out of one and taken straight into the next, which is one
## crossing charged twice and, to the player, the door refusing to let go. **One crossing is one
## toll** — *"it works in both directions with the same cost each time"* — so what she has just
## come out of is the whole door, and every part of it waits until she has walked out of its own
## circle.
func _latch_everything_she_was_let_out_into(at: Vector2) -> void:
	for instance in world.door_parts():
		if not instance.detains_again() or instance.is_gone() or instance.is_on_its_way_out():
			continue
		var reach := instance.detain_distance()
		if instance.global_position.distance_to(at) > reach:
			continue
		var latch := ReleaseLatch.new()
		latch.arm(instance.global_position, reach)
		_door_release_latches[instance] = latch

## Tells every live release latch where she is now, so one that she has walked out of clears itself
## and its door is a toll again. Run once a frame from `check_detentions()`, before anything asks
## `holds()`: a latch only updated when somebody remembers is a latch that holds too long, and a
## door that never re-arms is not a door. A latch whose instance has gone — streamed out, or the
## day over — goes with it.
func _update_door_release_latches(her: Vector2) -> void:
	if _door_release_latches.is_empty():
		return
	var spent: Array[Variant] = []
	for door: Variant in _door_release_latches:
		var latch: ReleaseLatch = _door_release_latches[door]
		latch.update(her)
		if not latch.holds() or not is_instance_valid(door):
			spent.append(door)
	for door: Variant in spent:
		_door_release_latches.erase(door)

# ------------------------------------------------------------ under the boom ---
# *(2026-09-24, the player: "If a car opens it for her and she walks through she would probably get
# hit by the car, no?" · "A yes".)* A raised boom is ground she may walk under, and that skips the
# huts' inspection. **It is detected, not guessed**: a door's huts, its posts and a lowered boom are
# solid, and an inspection's release is a teleport, so a crossing of a door's own line that she
# *walked* is a crossing under a raised boom and nothing else. Nothing here asks where the arm is.
#
# *(2026-09-24: "The guards should start pursuing her in that case".)* **And it sets a guard on
# her**, one, from the door's hut whose guard warned her (`_hut_that_warns()`), once the
# crossing's warning has run with her still across (`_start_the_crossing_warning()`); a catch ends the day, since *"not going
# through the checkpoint is a clear unlawful thing here"*. See `EventCatalogue._door_guard()`.

## Once a frame: whether she has crossed a door body's own cross-street line since the last look,
## and no `Stroller.teleport_to()` (nor `reset_at()`) moved her in between, which starts a
## crossing's warning, and one frame of the crossing already warning her
## (`_run_the_crossing_warning()`). Run before
## `check_detentions()`, so a release that teleports her this frame is seen by the next look as
## the outright move it is.
##
## **A door's line is its bodies' line, one body's width at a time.** Each door body — a hut, a
## post, the boom — stands on the crossing's own cross-street line (the one an inspection's release
## is reflected through, `facing_now()`'s axis), and the crossing counts against the body whose own
## reach across that line it happened inside, so the three bodies of a street door cover the street
## kerb to kerb between them and a line through a door never extends past the door.
func watch_the_door_lines(delta := 0.0) -> void:
	var body := world.player() as Stroller
	if not world.has_player() or not body:
		return
	var here := body.global_position
	var was := _last_seen_at
	var put_down := body.times_put_down() != _last_outright_moves
	_last_seen_at = here
	_last_outright_moves = body.times_put_down()
	if was == Vector2.INF or put_down:
		return
	var called_off := _run_the_crossing_warning(here, delta)
	var crossed: EventInstance = null
	for instance in world.door_parts():
		if not instance.detains_again() and not instance.is_a_boom():
			continue
		if _where_she_crossed(instance.global_position, instance.facing_now(),
				instance.solid_reach(), was, here) != Vector2.INF:
			crossed = instance
			break
	if not crossed:
		return
	world.trace().note("checkpoint", "%s at %s walked through, heading %s — not inspected%s" % [
		crossed.row_id(), RunTrace.tile(world.map().world_to_tile(crossed.global_position)),
		heading_name(here - was),
		(", the boom up" if crossed.is_raised() else ", the boom down")
		if crossed.is_a_boom() else ""])
	# Back across the line of the crossing still warning her: that crossing is called off, and the
	# walk back starts no warning of its own.
	if called_off:
		return
	if _crossing != null and _crossing_is_on(crossed):
		_call_off_the_crossing("she went back")
		return
	# **A walked crossing counts once it stands** (`door_crossed`, day 9's task): when its
	# warning has run with her still across (`_run_the_crossing_warning()`), so a crossing she
	# takes back counts for nothing. **One made while another door's crossing is warning her is
	# held with it** (`_held_crossings`): counted when that warning runs out and its guard
	# comes, dropped if it is called off or she walks back across that door first. One that
	# starts no warning of its own otherwise — a guard already after her, a door with no hut
	# today — has no clock to wait for and counts as it happens: the guard after her is its price.
	if _crossing != null:
		# Back across a door whose crossing is held: taken back, so it is dropped, not held twice.
		var held := _held_crossing_on(crossed)
		if held >= 0:
			_held_crossings.remove_at(held)
		else:
			_held_crossings.append([crossed.global_position, crossed.facing_now()])
		return
	if not _start_the_crossing_warning(crossed, here):
		door_crossed.emit(crossed.global_position, crossed.facing_now(), false)

## **A crossing warns first, on a clock** *(inbox #788 in minty-lemur, the player: "The actual
## crossing will start the timer and if the player goes back no charge happens but if they stay
## crossed the charge will start. Warning starts when the player is crossing")*: the guard at
## the hut across the road from her (or an alley door's post) raises his hand at her
## (`EventInstance.raise_its_guards_hand()`, drawn by `warn_at_the_doors()`) from the frame she
## crosses, or the nearer hut's guard where the far one's hand would not be all in her sight
## (`_hut_that_warns()`).
## Back across the line before `_crossing_warns_for` has run, the crossing is called off and
## nothing comes; still across it once it has run, a guard is set on her
## (`_set_a_guard_on_her()`). One crossing at a time, and none while a guard is already after
## her. Answers whether a warning started.
func _start_the_crossing_warning(crossed: EventInstance, here: Vector2) -> bool:
	if _crossing != null or _guard_is_after_her():
		return false
	var hut := _hut_that_warns(crossed, here)
	if not hut:
		return false
	_crossing = crossed
	_crossing_hut = hut
	_crossed_to = signf((here - crossed.global_position).dot(crossed.facing_now()))
	_crossing_for = 0.0
	_crossing_warning.start(_crossing_for, _crossing_warns_for)
	world.trace().note("checkpoint", "%s at %s warns her: back across within %.1fs or a guard comes" % [
		hut.row_id(), RunTrace.tile(world.map().world_to_tile(hut.global_position)),
		_crossing_warns_for])
	return true

## The index in `_held_crossings` of the held crossing on `door`'s line (the same test as
## `_crossing_is_on()`), or -1.
func _held_crossing_on(door: EventInstance) -> int:
	var axis := door.facing_now()
	for i in _held_crossings.size():
		var at: Vector2 = _held_crossings[i][0]
		var facing: Vector2 = _held_crossings[i][1]
		if absf(facing.dot(axis)) >= 0.99 and absf((door.global_position - at).dot(axis)) <= 1.0 \
				and door.global_position.distance_to(at) <= Tuning.STREET_WIDTH * Tuning.TILE_SIZE:
			return i
	return -1

## Whether `door` stands on the line of the crossing still warning her: the same cross-street line,
## within a street's width of the body she crossed.
func _crossing_is_on(door: EventInstance) -> bool:
	if not is_instance_valid(_crossing):
		return false
	var axis := _crossing.facing_now()
	return absf(door.facing_now().dot(axis)) >= 0.99 \
			and absf((door.global_position - _crossing.global_position).dot(axis)) <= 1.0 \
			and door.global_position.distance_to(_crossing.global_position) \
					<= Tuning.STREET_WIDTH * Tuning.TILE_SIZE

## One frame of the crossing still warning her: called off once she is back on the side she came
## from or held at a hut (gone through the door the lawful way), and its guard set on her once
## `_crossing_warns_for` has run with her still across, which is also when the crossing counts
## as crossing the door (`door_crossed`, day 9's task). Answers whether it was called off this
## frame, so the walk back that called it off starts no warning of its own.
func _run_the_crossing_warning(here: Vector2, delta: float) -> bool:
	if _crossing == null:
		return false
	if not is_instance_valid(_crossing) or not is_instance_valid(_crossing_hut):
		_crossing = null
		_crossing_hut = null
		_crossing_warning.stop()
		_held_crossings.clear()
		return false
	if door_holding_her_at(here) != null:
		_call_off_the_crossing("she is held at a door")
		return true
	if signf((here - _crossing.global_position).dot(_crossing.facing_now())) != _crossed_to:
		_call_off_the_crossing("she went back")
		return true
	_crossing_for += delta
	if not _crossing_warning.has_run(_crossing_for):
		return false
	var crossed := _crossing
	var hut := _crossing_hut
	_crossing = null
	_crossing_hut = null
	_crossing_warning.stop()
	_set_a_guard_on_her(hut, crossed, here)
	door_crossed.emit(crossed.global_position, crossed.facing_now(), false)
	for held: Array in _held_crossings:
		door_crossed.emit(held[0] as Vector2, held[1] as Vector2, false)
	_held_crossings.clear()
	return false

func _call_off_the_crossing(why: String) -> void:
	world.trace().note("checkpoint", "the crossing's warning is called off after %.1fs: %s"
			% [_crossing_for, why])
	_crossing = null
	_crossing_hut = null
	_crossing_warning.stop()
	# The crossings held behind it go with it: nobody comes, so none of them counts.
	_held_crossings.clear()

## One `door_guard` after her, stepping out of the wall of `hut` — the hut whose guard raised his
## hand at her when she crossed (`_crossing_hut`, `_hut_that_warns()`: the farther of the huts on
## the crossed body's own line from where she crossed whose raised hand she could see all of) — on
## the side of the line she has crossed to. **The man who warned
## is the man who comes**: in the warning's 1.75s at a walk she can cross most of the street, which
## can make the other hut the farther one by then, so the hut is not asked for again.
## *(2026-09-24: "Or guards that pursue her should spawn at the huts" · "One guard is enough".)*
## The guards drawn at the huts stay at their posts; this is another man out of the door.
##
## **One at a time.** A second walk under the same boom while he is still after her sets nobody else
## on her; once he has caught her, given up or run out his chase, the next walk under sets the next
## one. A crossed alley post is its own door and its own guard, so he steps out of the post.
##
## **He charges at once** (`PursuitSpec.Start.CHARGES_AT_ONCE`): the guard at that hut raised
## his hand from her crossing for `_crossing_warns_for` (`_start_the_crossing_warning()`,
## `warn_at_the_doors()`), which was his warning, and he is set on her only once it has run with
## her still across. **The hut across the road, not the nearer one**: from the nearer hut's wall
## (about 57px from her as she crosses the near lane, 16px if she crosses beside it) his charge
## comes with almost no ground to answer it in. An alley's door has only its post, so its guard
## steps out of it. Where the far hut's raised hand would not be all in her sight (under a corner
## the joystick's controls cover, or past the view's edge), the nearer hut's guard warns and comes
## instead, since a warning she cannot see is none (feathery-lynx #581; bouncy-owl #1774). *The far
## hut, and the nearer one where the far guard's hand is hidden, are chosen while building, open to
## overturn.*
func _set_a_guard_on_her(hut: EventInstance, crossed: EventInstance, here: Vector2) -> void:
	if not is_instance_valid(hut) or _guard_is_after_her():
		return
	var axis := crossed.facing_now()
	var side := -1.0 if (here - hut.global_position).dot(axis) < 0.0 else 1.0
	var at := hut.global_position + axis * side * hut.solid_reach()
	_guard_after_her = _spawn.call(_guard, at)

## **The hut or post whose guard warns her** of a crossing of `door`'s own cross-street line at
## `here`: the farthest from `here` whose raised hand is all in her sight
## (`EventFootprints.raised_hand_rect()` on `EventInstance.its_guards_feet()`, asked of the world's
## `VisibleView.sees_all()`: inside the camera's view and, in the joystick scheme, clear of the two
## bottom corners its controls cover; feathery-lynx #581), so a hand she cannot see is never his
## warning (bouncy-owl #1774). The street camera has no limits, so it stays within about 74px
## of her and the near hand is always in sight; the fallback where none is, defensive and never
## met in play, is the nearer (whose charge comes from closer) once a view has been looked
## through, and the farthest while none has (a rig). Null for none. The warning starts with the
## crossing (inbox #788 in minty-lemur), so it is not held: which hut warns is the check. His is
## the hut a guard steps out of (`_set_a_guard_on_her()`).
func _hut_that_warns(door: EventInstance, here: Vector2) -> EventInstance:
	var axis := door.facing_now()
	var view := world.visible_view()
	var nearest: EventInstance = null
	var nearest_at := INF
	var farthest: EventInstance = null
	var farthest_at := -1.0
	var seen: EventInstance = null
	var seen_at := -1.0
	for instance in world.door_parts():
		if not instance.detains_again() or instance.is_gone() or instance.is_on_its_way_out():
			continue
		if absf(instance.facing_now().dot(axis)) < 0.99 \
				or absf((instance.global_position - door.global_position).dot(axis)) > 1.0:
			continue
		# This door's own huts only: another door further along the same line is another street's.
		if instance.global_position.distance_to(door.global_position) \
				> Tuning.STREET_WIDTH * Tuning.TILE_SIZE:
			continue
		var range_to := instance.global_position.distance_to(here)
		if range_to > farthest_at:
			farthest_at = range_to
			farthest = instance
		if range_to < nearest_at:
			nearest_at = range_to
			nearest = instance
		if range_to > seen_at and view != null \
				and view.sees_all(EventFootprints.raised_hand_rect(instance.its_guards_feet())):
			seen_at = range_to
			seen = instance
	if seen != null:
		return seen
	return nearest if view != null and view.camera_view().has_area() else farthest

## **The checkpoint's warning**: while a crossing is warning her (`_start_the_crossing_warning()`),
## the guard at the hut on its line `_hut_that_warns()` chose — across the road from her unless that
## hand would be hidden from her, and the one who would come for her —
## raises his hand, or an alley's post's own guard, its post being its whole door, and the page
## counts each time he does (`EventBus.pursuit_warned`, `door-guard-warned`;
## `EventInstance.raise_its_guards_hand()`). Every other guard stands as he always does. A drawing
## only: it changes nothing a hut does.
func warn_at_the_doors() -> void:
	var warned := {}
	if is_instance_valid(_crossing_hut):
		warned[_crossing_hut.get_instance_id()] = true
	for instance in world.door_parts():
		if instance.detains_again():
			var warns := warned.has(instance.get_instance_id())
			# `VisitCounter`'s own "door-guard-warned", each time a guard raises his hand: the
			# warning level of the checkpoint guard, who is not in the world until she goes under.
			if warns and not instance.is_its_guard_warning():
				world.reports().tell_pursuit_warned("door_guard")
			instance.raise_its_guards_hand(warns)

## *(2026-09-24, the player, answering whether a hold should end the chase: "we can try b. if she
## voluntarily goes to a hut the whole pursuit has been accomplished".)* Called from
## `check_detentions()` the moment any `detains_again()` row — a checkpoint hut or an alley post, the one
## `_guard_after_her` stepped out of included — starts a hold: he gives up exactly as
## `EventPursuit` has him give up when she outruns it, same state, same drawing, same
## telemetry, through `EventInstance.give_up_the_chase()` — the smallest reading of "the whole
## pursuit has been accomplished" once she is inside a hut of her own accord. The
## roadblock's hunting guard and the escape's masked pursuer are never `_guard_after_her`, so a hold
## never reaches them — and neither is the robber a done task sends after her
## (`ResistanceDirector._set_the_trap_on_her()`), on day 9 the one sent the moment the inspection
## lets her through: a hut is not a hiding place from him, and stepping back into one with him after
## her holds her where he can catch her. *(2026-10-04, the player: "you shouldn't try to cheat it by
## going back in the hut -- that should be fatal by the robber".)*
func _end_the_guard_for_a_hold() -> void:
	if _guard_is_after_her():
		_guard_after_her.give_up_the_chase()

## Where the step from `was` to `here` crosses the line through `at` across `axis` — the door
## body's own cross-street line — if it crosses it within `reach` of `at` along the line, or
## `Vector2.INF` if it does not. Which side she is on is read the way `check_detentions()` reads
## an entry side: level with the line counts as the positive side, so standing on it is on one of
## the two rather than on both.
static func _where_she_crossed(at: Vector2, axis: Vector2, reach: float, was: Vector2,
		here: Vector2) -> Vector2:
	var before := (was - at).dot(axis)
	var after := (here - at).dot(axis)
	if (before < 0.0) == (after < 0.0):
		return Vector2.INF
	var crossing := was.lerp(here, before / (before - after))
	var offset := crossing - at
	if (offset - axis * offset.dot(axis)).length() > reach:
		return Vector2.INF
	return crossing

## Which compass direction `along` (a signed distance down `axis`) points at — `axis` is always
## `Vector2.RIGHT` (an east-west street) or `Vector2.DOWN` (north-south, since Y grows downward on
## screen), the two values `RegionPlanner._along_axis` ever hands a door body's `EventPlan.face()` (the way the door's boom is drawn facing, which the plan answers through `faces()`).
static func _compass_of(axis: Vector2, along: float) -> String:
	if absf(axis.x) > absf(axis.y):
		return "east" if along > 0.0 else "west"
	return "south" if along > 0.0 else "north"

## The same question asked of a free heading rather than of a street's own axis: whichever of the
## two she is mostly going, named the same way. Most headings are diagonal — a press sets an
## arbitrary unit vector — so the dominant component is the only honest one-word answer.
static func heading_name(heading: Vector2) -> String:
	if absf(heading.x) > absf(heading.y):
		return _compass_of(Vector2.RIGHT, heading.x)
	return _compass_of(Vector2.DOWN, heading.y)
