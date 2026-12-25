extends RefCounted
## Measurement probe for the masked man on the escape's right stairs (inbox #2568 in frosty-elk: "second you enter in the
## middle and the man chases from the top floor"; inbox #764 in minty-lemur: she has to run to the door):
## who gets down to the lobby's door ahead of him, and by how much. Not a suite: it prints rather than
## asserts. Run by name, one part of it or all:
##
##     tools/test.sh probes/escape_stairwell_guard_trigger.gd
##     PART=lines tools/test.sh probes/escape_stairwell_guard_trigger.gd
##     PART=sticks tools/test.sh probes/escape_stairwell_guard_trigger.gd
##     PART=back tools/test.sh probes/escape_stairwell_guard_trigger.gd
##
## Every meeting is `tests/masked_man_meeting.gd`'s: her real body on the game's 30Hz ticks, the real man
## set off, created and driven by the building's events, the real doors with their fades. The clock starts
## as the door's picture is there on the stairs, before which she cannot set off.
##
## A line is `STAIRS <line> | <how> D | <outcome> at <t>s | closest <d>px | ...`. `lines` takes each line
## down from the landing: `walk` walks all the way, `run after D` stands for D seconds and then runs, `walk then run D` walks for D seconds first, `wrong flight W then run D`
## stands the same D seconds, walks W seconds up the flight he comes down and then turns and runs.
## `sticks` holds a stick at each angle from straight left to straight down, from the first tick where the door
## puts her down: walking after each of `WALK_STANDS` (0 is the stick held through the door's black), and
## running after each of `STANDS`. `back` turns back to the door after standing or walking out for D seconds, and `stand` never leaves the place. The catch is
## `EventCatalogue.MASKED_PURSUER_CATCH`.

const InteriorRig := preload("res://tests/interior_rig.gd")
const MaskedManMeeting := preload("res://tests/masked_man_meeting.gd")
## How long `wrong flight then run` walks up the flight he comes down, in seconds.
const WRONG_FOR: Array[float] = [0.2, 0.35, 0.5]
## How long she stands where the door puts her down before she runs, in `sticks`, in seconds.
const STANDS: Array[float] = [0.0, 0.3, 0.6]
## How long she stands there before she walks, in `sticks`, in seconds.
const WALK_STANDS: Array[float] = [0.0, 0.1, 0.2]

var _meeting := MaskedManMeeting.new(InteriorRig.new())

func run(t: TestRunner) -> void:
	await PhysicsTicks.settle(t)
	var part := OS.get_environment("PART")
	if part in ["", "lines"]:
		await _lines(t)
	if part in ["", "sticks"]:
		await _sticks(t)
	if part in ["", "back"]:
		await _back(t)

func _lines(t: TestRunner) -> void:
	var lines := MaskedManMeeting.lines()
	var steered := MaskedManMeeting.Way.new("steered down the shortest way", 99, Vector2.ZERO)
	steered.steers = _down_the_shortest_way
	lines.append(steered)
	for way in lines:
		await _case(t, way.after(0.0, INF), "walk", 0.0)
		for i in 13:
			await _case(t, way.after(0.1 * i, 0.0), "run after", 0.1 * i)
		for i in 7:
			await _case(t, way.after(0.0, 0.5 * i), "walk then run", 0.5 * i)
		for wrong in WRONG_FOR:
			for i in 4:
				await _case(t, way.after(0.1 * i, 0.0).after_the_wrong_flight(wrong),
						"wrong flight %.2f then run" % wrong, 0.1 * i)

func _sticks(t: TestRunner) -> void:
	for degrees in range(0, 91, 5):
		var way := MaskedManMeeting.held_at(degrees)
		for stands in WALK_STANDS:
			await _case(t, way.after(stands, INF), "walk", stands)
		for stands in STANDS:
			await _case(t, way.after(stands, 0.0), "run after", stands)

func _back(t: TestRunner) -> void:
	var way := MaskedManMeeting.lines()[0]
	await _case(t, way.after(INF, 0.0), "stand", 0.0)
	for i in 7:
		await _case(t, way.after(0.1 * i, INF).and_back_after(0.0), "stand then walk back", 0.1 * i)
		await _case(t, way.after(0.1 * i, 0.0).and_back_after(0.0), "stand then run back", 0.1 * i)
		await _case(t, way.after(0.0, INF).and_back_after(0.1 * i), "walk out then walk back", 0.1 * i)

func _case(t: TestRunner, way: MaskedManMeeting.Way, how: String, delay: float) -> void:
	var met := await _meeting.meet(t, way)
	print("STAIRS %s | %s %.2f | %s at %.2fs | closest %.1fpx, %.1fpx before the door took her | stood still %.2fs | he was %.0fpx from her as the picture stood, %.0fpx as the door took her"
			% [way.label, how, delay, met["outcome"], met["at"], met["closest"], met["on_the_stairs"], met["stuck"], met["seen_at"], met["as_taken"]])

## The shortest line down for a stick held at any angle: round the landing's inner corner onto the
## flight's centre line, and down it.
func _down_the_shortest_way(local: Vector2) -> Vector2:
	const CORNER := Vector2(7.95, 9.9)
	if local.y < CORNER.y:
		return (CORNER - local).normalized()
	return Vector2.LEFT
