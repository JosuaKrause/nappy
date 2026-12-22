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
## as the door puts her down on the stairs; its picture is fully there `InteriorScene.FADE_SECONDS` later.
##
## A line is `STAIRS <line> | <how> D | <outcome> at <t>s | closest <d>px | ...`. `lines` takes each line
## down from the landing: `walk` walks all the way, `run after D` stands for D seconds from the moment the
## picture is there and then runs, `walk then run D` walks for D seconds first, `wrong flight then run D`
## stands the same D seconds, walks half a second up the flight he comes down and then turns and runs.
## `sticks` holds a stick at each angle below straight left from the doorway's own row and the two below
## it, walking, running once the picture has been there a fifth of a second, and walking for a second and a
## half first. `back` turns back to the door after walking out for D seconds, from the moment she is put
## down or from the moment the picture is there, and `stand` never leaves the doorway. The catch is
## `EventCatalogue.MASKED_PURSUER_CATCH`.

const InteriorRig := preload("res://tests/interior_rig.gd")
const MaskedManMeeting := preload("res://tests/masked_man_meeting.gd")
## How long `wrong flight then run` walks up the flight he comes down, in seconds.
const WRONG_FOR := 0.5
## How long a player takes to answer the picture in `sticks`, in seconds.
const TO_REACT := 0.2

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
			await _case(t, way.after(InteriorScene.FADE_SECONDS + 0.1 * i, 0.0), "run after", 0.1 * i)
		for i in 7:
			await _case(t, way.after(0.0, 0.5 * i), "walk then run", 0.5 * i)
		for i in 3:
			await _case(t, way.after(InteriorScene.FADE_SECONDS + 0.1 * i, 0.0).after_the_wrong_flight(WRONG_FOR),
					"wrong flight then run", 0.1 * i)

func _sticks(t: TestRunner) -> void:
	for row: int in [MaskedManMeeting.DOORWAY_ROW, MaskedManMeeting.FIRST_ROW, MaskedManMeeting.FIRST_ROW + 1]:
		for degrees in range(0, 91, 5):
			var way := MaskedManMeeting.held_at(degrees, row)
			await _case(t, way.after(0.0, INF), "walk", 0.0)
			await _case(t, way.after(InteriorScene.FADE_SECONDS + TO_REACT, 0.0), "run after", TO_REACT)
			await _case(t, way.after(0.0, 1.5), "walk then run", 1.5)

func _back(t: TestRunner) -> void:
	var way := MaskedManMeeting.lines()[0]
	await _case(t, way.after(INF, 0.0), "stand", 0.0)
	for i in 15:
		await _case(t, way.after(0.0, INF).and_back_after(0.1 * i), "put down, back after", 0.1 * i)
	for i in 11:
		await _case(t, way.after(InteriorScene.FADE_SECONDS, INF).and_back_after(0.1 * i),
				"picture there, back after", 0.1 * i)

func _case(t: TestRunner, way: MaskedManMeeting.Way, how: String, delay: float) -> void:
	var met := await _meeting.meet(t, way)
	print("STAIRS %s | %s %.2f | %s at %.2fs | closest %.1fpx | stood still %.2fs | he was %.0fpx from her as she came out"
			% [way.label, how, delay, met["outcome"], met["at"], met["closest"], met["stuck"], met["seen_at"]])

## The shortest line down for a stick held at any angle: round the landing's inner corner onto the
## flight's centre line, and down it.
func _down_the_shortest_way(local: Vector2) -> Vector2:
	const CORNER := Vector2(7.95, 9.9)
	if local.y < CORNER.y:
		return (CORNER - local).normalized()
	return Vector2.LEFT
