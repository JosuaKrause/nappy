class_name M174Pass
extends RefCounted
## Measurement probe for M174, item 3, "the pass": the net points a real pass lands, walking at
## `Tuning.WALK_SPEED` past `homeless_yeller`, `loose_dog` or `dog_walker` while it moves the way
## the game actually moves it — not the static walk-beside figure `m174_walk_beside.gd` measures.
## Not a suite: it prints numbers rather than asserting relationships, so it lives under
## `tests/probes/`, where the runner never discovers it, and runs only by name:
##
##     tools/test.sh probes/m174_pass.gd
##
## PLAYTEST-115: *"what matters for the dogs is walking past them. and it shouldn't be free. at
## the very least restore the net gain if not a bit more"* — and, of the man shouting: *"the same
## ... walking past (where both have different directions) is what matters. in my playthrough I
## walked next to him without effect which highlights an even worse drop in effect".*
##
## **The rig.** A real `EventInstance` (`EventCatalogue`'s own def, or a historical copy — see
## `_historical_def()`), given a long straight two-point path so `EventRouteWalk.advance()` — the
## same function the scheduler's placement drives — carries it at its own `speed`, pacing back
## and forth if the row paces a beat. Never added to a tree: `contribution_at()`,
## `accumulate_landed()` and
## `_process()` all work on a bare `.setup()` instance, the same convention
## `tests/test_halo.gd`'s `_instance_at()` uses. Her line is parallel to the instance's own path,
## offset in Y by a fixed lateral distance, and her direction is fixed **opposite the instance's
## own heading at the moment she starts** — "different directions" made exact rather than left to
## whichever way a paced row happens to be walking when the sample starts.
##
## **The window.** She starts and ends `LEAD` px either side of the instance in the direction of
## travel — comfortably past any outer radius in the catalogue plus the ground either body
## covers during the crossing — and every tick inside outer radius of the instance's *live*
## position (not a fixed line: a paced or reversing row moves under her the whole time) adds its
## `contribution_at()` times `delta` times sleep sensitivity to the incoming side, and the given
## decay rate times `delta` to the other. Net is incoming minus decay, summed over the whole pass.
##
## **Averaged over the pulse.** `PHASE_SAMPLES` starting points, evenly spread over one
## pulse period, each pre-ticks the instance that far (moving it for real, nobody watching) before
## her line is drawn — the same "walked up on him at a different moment of his breath" idea
## `m174_walk_beside.gd`'s closed-form 0.625 mean stands in for there; here the pulse interacts
## with real movement (how far he has paced, which way he is facing) so it is walked rather than
## integrated.
##
## ## A row that comes at her is met the moment it is created
##
## **A row she walks up to and a row that comes at her are met at two different points of their own
## lives, and each is priced at its own.** A `MAP` row was placed at dawn: by the time she reaches
## it its telegraph is hours over, which is what the warm-up below reproduces. A `TOWARD_PLAYER`
## row on foot is created just off screen down her own line with its telegraph already spent —
## after its screen-edge warning when it telegraphs (the cyclist), at once when it does not (the
## loose dog) — coming at her at its own intensity.
##
## So a `TOWARD_PLAYER` row is spawned here the way `EventManager.spawn_warned()` creates it: its
## telegraph spent, `Offscreen.min_boundary()` away — the closest it is ever created, since a
## figure in `docs/COSTS.md` may not depend on which way a particular walk was going — and closing at
## both speeds because she is walking into it.
##
## **Such a row has no free pulse phase and is measured once rather than averaged.** It is created
## at the age that has it reach her at the loud of its beat (`EventSpawner.age_when_warned()`), so how
## far through the beat it is when it reaches her is fixed, not by when she happened to arrive.
## Averaging eight phases onto it would be averaging over something the game does not vary.

const STEP := 1.0 / 60.0
## Same offsets for every row, "0 where possible" plus the width a sidewalk band and a crossed
## street actually offer — 0/20/40 is one lane's width of give, 80/120 is stepping toward or past
## the far lane. None of the three rows obstruct (mobile is exempt from "solid things are solid"),
## so 0 is always geometrically walkable for all three.
const OFFSETS: Array[float] = [0.0, 20.0, 40.0, 80.0, 120.0]
const PHASE_SAMPLES := 8
## Well past the widest outer radius in the catalogue (`car_accident`'s field aside, which is
## not one of these three) plus a margin for how far either body moves during the crossing.
const LEAD := 500.0

## **How far the middle of the far sidewalk lies from the middle of her own**, in px, across a street
## running across the screen, which is the street this rig walks along: the pass's `offset` for a
## walk down the far side. Asked of the lattice's section, never written as a number, so a street of
## another width moves it.
static func far_sidewalk_offset(lattice: StreetLattice) -> float:
	var street := lattice.across()
	return (street.sidewalk_middle(street.road_end()) - street.sidewalk_middle(0)) * float(Tuning.TILE_SIZE)

func run(t: TestRunner) -> void:
	_row("homeless_yeller")
	_row("loose_dog")
	_row("dog_walker")
	t.check(true, "zz_m174 pass probe ran")

func _row(id: String) -> void:
	var historical := historical_def(id)
	var current := Shipped.rows().by_id(id)
	print("\n== %s : the pass ==" % id)
	print("  %6s | %20s %20s | %20s %20s"
			% ["offset", "old 3.5/s (historical)", "today 6.0/s (historical)",
			"old 3.5/s (proposed)", "proposed 6.0/s (proposed)"])
	print("  %6s | %9s %9s | %9s %9s | %9s %9s | %9s %9s"
			% ["px", "awake", "asleep", "awake", "asleep", "awake", "asleep", "awake", "asleep"])
	for offset in OFFSETS:
		var old_hist_awake := pass_net_averaged(historical, offset, 3.5, 1.0)
		var old_hist_asleep := pass_net_averaged(historical, offset, 3.5, Baby.SLEEPING_SENSITIVITY)
		var today_hist_awake := pass_net_averaged(historical, offset, Tuning.EXCITEMENT_DECAY_WALKING, 1.0)
		var today_hist_asleep := pass_net_averaged(historical, offset, Tuning.EXCITEMENT_DECAY_WALKING, Baby.SLEEPING_SENSITIVITY)
		var old_now_awake := pass_net_averaged(current, offset, 3.5, 1.0)
		var old_now_asleep := pass_net_averaged(current, offset, 3.5, Baby.SLEEPING_SENSITIVITY)
		var proposed_awake := pass_net_averaged(current, offset, Tuning.EXCITEMENT_DECAY_WALKING, 1.0)
		var proposed_asleep := pass_net_averaged(current, offset, Tuning.EXCITEMENT_DECAY_WALKING, Baby.SLEEPING_SENSITIVITY)
		print("  %6.0f | %9.2f %9.2f | %9.2f %9.2f | %9.2f %9.2f | %9.2f %9.2f"
				% [offset, old_hist_awake, old_hist_asleep, today_hist_awake, today_hist_asleep,
				old_now_awake, old_now_asleep, proposed_awake, proposed_asleep])

## The three rows' fields as they stood before this milestone touched them — `homeless_yeller`
## with no core and his old 210px outer radius, all three read at the decay they were tuned
## against (3.5) as well as today's (6.0), so "restore what the decay took" has a real baseline to
## restore to. **Every field this milestone might move is pinned here explicitly** rather than
## read off the live catalogue and selectively overridden — a duplicate that only overrides
## `intensity` silently inherits whatever outer radius the catalogue holds *today*, which drifted
## the moment `homeless_yeller`'s own outer radius changed and made this probe compare the old
## intensity against the new reach instead of the old one. `loose_dog` and `dog_walker` never
## changed, so their "historical" and "current" columns are the same def; kept as two lookups
## rather than one so a future change to either only has to touch the live catalogue. This
## probe's own `_row()` is its one caller.
static func historical_def(id: String) -> EventDef:
	var current := Shipped.rows().by_id(id)
	var d := current.redraft()
	if id == "homeless_yeller":
		d.field(FieldSpec.of(14.0, 45.0, 210.0).pulsing_every(current.pulses_every()))
	elif id == "dog_walker":
		d.field(current.field().at_peak(26.0))
	elif id == "loose_dog":
		d.field(current.field().at_peak(32.0))
	return d.build()

## The pass, averaged over `PHASE_SAMPLES` points in the row's own pulse — see the class doc.
## Static and public so the relationship tests in `tests/test_event_phase.gd` and
## `tests/test_events_scenery.gd`, and `tools/cost_table.gd`, run the identical simulation this
## probe prints, rather than a second copy of it that could silently disagree.
static func pass_net_averaged(def: EventDef, offset: float, decay: float, sensitivity: float) -> float:
	if sited_toward_her(def):
		# No free pulse phase: the row is created when it is owed, so where it is in its own beat
		# when it reaches her is the flight, not the moment she walked up. See the class doc.
		return _pass_net(def, offset, decay, sensitivity, 0.0)
	var total := 0.0
	var phase_span: float = def.pulses_every() if def.pulses_every() > 0.0 else 1.0
	for i in PHASE_SAMPLES:
		var phase_delay := phase_span * float(i) / float(PHASE_SAMPLES)
		total += _pass_net(def, offset, decay, sensitivity, phase_delay)
	return total / PHASE_SAMPLES

## Whether the pass is met the moment the row is created — a row `EventDirector` sites down her
## own line, warned of before it exists, rather than one the day put on a tile at dawn. Stated
## over `spawn_mode` rather than over a list of ids, so a new row that comes at her is priced
## honestly without anybody remembering to add it here. **A row the director sends ahead of her is
## not included** (`EventDef.is_sent_ahead()`, the dog walker's copy): it is created past its
## telegraph at a point of its beat drawn on the director's stream
## (`EventDirector.age_it_is_sent_at()`), so the point that reaches her is as free as it is for a row
## she walks up to, wherever it is created, and it is priced as that row is, over its beat.
##
## **`AHEAD_OF_PLAYER` is deliberately not included**, though the director sites it dynamically
## too: it is put *across* her line rather than down it, and this rig only knows how to walk two
## bodies at each other in a straight line. Measuring one here at a crossing row's lead would price
## a geometry the director does not produce, which is the error this whole branch exists to remove.
static func sited_toward_her(def: EventDef) -> bool:
	return def.comes_toward_her() \
			and not def.is_sent_ahead()

static func _pass_net(def: EventDef, offset: float, decay: float, sensitivity: float,
		phase_delay: float) -> float:
	var toward_her := sited_toward_her(def)
	var path := PackedVector2Array([Vector2(-4000.0, 0.0), Vector2(4000.0, 0.0)])
	var instance := EventInstance.new()
	instance.setup(def, path[0], path)

	# Past the telegraph, plus the requested phase offset -- moved for real, nobody watching. A row
	# that comes at her is created with its telegraph already spent and meets her from there.
	if toward_her:
		instance.restore(EventSave.new(EventSpawner.age_when_warned(def), 0.0))
	var warm := 0.0 if toward_her else def.telegraphs_for() + 0.05 + phase_delay
	var warm_steps := int(ceil(warm / STEP))
	for _i in warm_steps:
		instance.step(STEP)

	# "Different directions" made exact: she starts on the side the instance is currently heading
	# toward and walks straight at it, offset in Y by the lane she is giving it.
	var heading_x := signf(instance.facing_now().x)
	if is_zero_approx(heading_x):
		heading_x = 1.0
	# Where a row that comes at her is created, closest; otherwise the fixed window that clears
	# every radius in the catalogue.
	var lead := Offscreen.min_boundary() if toward_her else LEAD
	var her_pos := instance.position + Vector2(heading_x * lead, offset)
	var her_velocity := Vector2(-heading_x * Tuning.WALK_SPEED, 0.0)

	var incoming_sum := 0.0
	var decay_sum := 0.0
	# Long enough for her to start outside the field, cross it and leave it again. For a row coming
	# at her the gap closes at both speeds together and the window is its own siting plus its reach;
	# for everything else it is the fixed window either side, as it always was. Overrunning costs
	# nothing either way — the sums below only accrue while she is inside outer radius.
	var steps := int(ceil((LEAD * 2.0 / Tuning.WALK_SPEED) / STEP)) + 120
	if toward_her:
		var closing := def.speed() + Tuning.WALK_SPEED
		steps = int(ceil(((lead + def.field_reach()) / closing) / STEP)) + 120
	for _i in steps:
		instance.step(STEP)
		her_pos += her_velocity * STEP
		if her_pos.distance_to(instance.position) <= def.heard_within():
			incoming_sum += instance.source().contribution_at(her_pos) * sensitivity * STEP
			decay_sum += decay * STEP

	instance.free()
	return incoming_sum - decay_sum
