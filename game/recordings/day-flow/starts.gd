extends Node
## **Asks the old day director in which order it starts a walk**, over the fakes of its own suite
## (`tests/test_day_director.gd`), which note everything they are asked: every day, both sections of the escape and an
## authored scene, the boot's first walk and any other. `ask.sh` runs it; the answers go to the file `DAYS_OUT` names.
##
## A line is the walk (day, section, in a city, authored, first) and after a tab the names of what was asked, in order,
## with `|` between, each cut to what names it.

const Suite := preload("res://tests/test_day_director.gd")
## Those whose second word belongs to the name.
const OF_TWO_WORDS: Array[String] = ["dress", "baby", "crowd", "flags", "install"]

var _lines := PackedStringArray()


class Hints extends HintWatch:
	var asked: Array[String]

	## Overrides HintWatch.begin_walk.
	func begin_walk(_route: TutorialRoute) -> void:
		asked.append("hints")


func _ready() -> void:
	var suite := Suite.new()
	var runner := TestRunner.new()
	for first: bool in [false, true]:
		for day in range(1, 15):
			_ask(suite, runner, DaySpec.for_day(day, Tuning.day_length(day)), first, false, false)
		_ask(suite, runner, DaySpec.for_section(DaySpec.Section.BUILDING, 60.0), first, true, false)
		_ask(suite, runner, DaySpec.for_section(DaySpec.Section.CITY, 60.0), first, false, false)
		_ask(suite, runner, DaySpec.for_day(1, 210.0), first, false, true)
		_ask(suite, runner, DaySpec.for_day(5, 210.0), first, false, true)
	runner.free()
	var file := FileAccess.open(OS.get_environment("DAYS_OUT"), FileAccess.WRITE)
	file.store_string("\n".join(_lines) + "\n")
	file.close()
	print("starts: %d walks" % _lines.size())
	get_tree().quit()


func _ask(suite: RefCounted, runner: TestRunner, spec: DaySpec, first: bool, in_building: bool, authored: bool) -> void:
	var asked: Array[String] = suite.get("_asked")
	var scene: AuthoredScene = null
	if authored:
		var made: GDScript = (Suite as GDScript).get_script_constant_map()["_FakeScene"]
		scene = made.new(asked)
	var tutorial: TutorialRoute = null
	if spec.walks_the_tutorial():
		tutorial = suite.call("_route_to_the_east")
	var rig: Dictionary = suite.call("_start_rig", runner, spec, in_building, scene, tutorial)
	var director: DayDirector = rig["director"]
	var world: DayWorld = rig["world"]
	var hints := Hints.new()
	hints.asked = asked
	if not in_building:
		world.use_hints(hints)
	director.use_first_day(first)
	var map: CityMap = rig["map"]
	director.use_the_flags(func() -> Vector2:
		asked.append("flags start")
		return map.doorstep_world_position() if map != null else Vector2.ZERO,
		func(_baby: Baby) -> void: asked.append("flags meters"))
	if scene != null:
		scene.set("clock", rig["clock"])
	director.start(spec, func() -> void: asked.append("started"), func(_world: DayWorld) -> void: asked.append("stood"))
	var names := PackedStringArray()
	for line in asked:
		var words := line.split(" ")
		names.append(words[0] + " " + words[1] if words[0] in OF_TWO_WORDS else words[0])
	_lines.append("%d %d %d %d %d\t%s" % [spec.day_number(), spec.section_kind(), int(not in_building), int(authored),
			int(first), "|".join(names)])
	var nodes: Array = rig["nodes"]
	for node: Node in nodes:
		node.free()
	hints.free()
	if scene != null:
		scene.free()
