extends RefCounted
## A signal head: where it stands at its junction (`TrafficLight.place_of()`); which of the four modelled
## pictures it shows for the way it faces and the lamp the signals give it, the dark one with the power
## out (what the last night's blackout does to it, `tests/test_blackout.gd`); and that it casts the long
## shadow of its own way.
##
## The head is handed the signals and a drawer that records what it draws, as the city hands it both;
## the signals are a stand-in whose phase a check sets, since which lamp the clock picks is
## `TrafficSignals`' (`tests/test_traffic_signals.gd`) and no city or map is built.

const RecordingTrafficLightDrawer := preload("res://tests/recording_traffic_light_drawer.gd")
const UI := preload("res://tests/ui_screens.gd")
const ShadowChildren := preload("res://tests/shadow_children.gd")

## Signals that give every arm the phase a check sets (0 red, 1 amber, 2 green) while they have power:
## the head reads `is_powered()` first, so what it shows with the power out is the real class's answer.
class PhasedSignals extends TrafficSignals:
	var phase := 2

	func _init() -> void:
		super(CityMap.new(Lattices.game()))

	## Overrides TrafficSignals.green_for.
	func green_for(_junction: Vector2i, _vertical: bool) -> bool:
		return phase == 2

	## Overrides TrafficSignals.amber_for.
	func amber_for(_junction: Vector2i, _vertical: bool) -> bool:
		return phase == 1

## The way each heading's head faces, as its pictures name it: the traffic going up the screen is
## stopped by a head facing down it, going down by one facing up it, and the two across by the edge-on
## heads, each turned to the side the traffic comes from.
const WAY_OF := {Vector2.UP: "south", Vector2.DOWN: "north", Vector2.RIGHT: "west", Vector2.LEFT: "east"}
const LAMP_OF := ["red", "amber", "green"]

func run(t: TestRunner) -> void:
	_test_a_head_stands_on_the_curb_tile_at_its_drivers_right(t)
	await _test_a_head_shows_the_picture_of_its_way_and_its_lamp(t)
	await _test_a_head_is_drawn_dark_when_the_power_goes(t)
	await _test_a_head_casts_the_long_shadow_of_its_way(t)

## **A head stands on the sidewalk tile against the curb, at the right of the traffic it stops and just short of
## the junction box**, whichever way that traffic drives: on the game's streets, and on streets seven tiles wide
## up the screen and six across it, where a head placed by the other direction's numbers is a tile off.
func _test_a_head_stands_on_the_curb_tile_at_its_drivers_right(t: TestRunner) -> void:
	var junction := Vector2i(2, 3)
	for lattice: StreetLattice in [Lattices.game(), Lattices.seven_up_six_across(8, 2)]:
		var box := lattice.box_rect(junction)
		var expected: Dictionary[Vector2, Vector2i] = {
			Vector2.UP: Vector2i(box.end.x - 2, box.end.y),
			Vector2.DOWN: Vector2i(box.position.x + 1, box.position.y - 1),
			Vector2.RIGHT: Vector2i(box.position.x - 1, box.end.y - 2),
			Vector2.LEFT: Vector2i(box.end.x, box.position.y + 1)}
		for heading: Vector2 in expected:
			var at := TrafficLight.place_of(lattice, junction, heading)
			var middle := (Vector2(expected[heading]) + Vector2(0.5, 0.5)) * Tuning.TILE_SIZE
			t.check(at.is_equal_approx(middle),
					"a head for traffic driving %s at the box %s stands in the middle of tile %s (%s)"
					% [heading, box, expected[heading], at / Tuning.TILE_SIZE])

## Each head shows `signal_<way>_<lamp>` for the way it faces and the phase it is given, and its foot is the
## one its way's picture has. The head from the north shows its back in every phase, since no lamp is
## seen from there.
func _test_a_head_shows_the_picture_of_its_way_and_its_lamp(t: TestRunner) -> void:
	for heading: Vector2 in WAY_OF:
		var signals := PhasedSignals.new()
		var light := TrafficLight.new()
		var drawer := RecordingTrafficLightDrawer.new()
		light.mount(null, drawer, Vector2i.ZERO, signals)
		light.faces(heading)
		t.add_child(light)
		for phase in 3:
			signals.phase = phase
			await UI.frames(t, 2)
			var way: String = WAY_OF[heading]
			var expected := "signal_north_dark" if way == "north" else "signal_%s_%s" % [way, LAMP_OF[phase]]
			var shown := drawer.shown()
			t.check(shown.get("picture") == StringName("illustrated/street-fixtures/" + expected),
					"a head for traffic going %s shows %s in phase %d (%s)" % [heading, expected, phase, shown])
		light.free()

## With the power out a head is drawn again in its dark picture, every lens unlit.
func _test_a_head_is_drawn_dark_when_the_power_goes(t: TestRunner) -> void:
	var signals := PhasedSignals.new()
	var light := TrafficLight.new()
	var drawer := RecordingTrafficLightDrawer.new()
	light.mount(null, drawer, Vector2i.ZERO, signals)
	light.faces(Vector2.UP)
	t.add_child(light)
	await UI.frames(t, 2)
	var lit := drawer.shown()
	signals.use_power(false)
	await UI.frames(t, 2)
	var dark := drawer.shown()
	t.check(lit.get("picture") == &"illustrated/street-fixtures/signal_south_green",
			"a head with power shows its green lamp (%s)" % [lit])
	t.check(dark.get("frame", -1) > lit.get("frame", -1)
			and dark.get("picture") == &"illustrated/street-fixtures/signal_south_dark",
			"a head is drawn again in its dark picture (%s)" % [dark])
	light.free()

## **A head's shadow is a node of its own on the shadow page**, not a polygon between its picture and
## the next: built under the head, drawn from the long shadow of the way it faces, and left out under
## `--polygon-shadows`, where the head fills its own.
func _test_a_head_casts_the_long_shadow_of_its_way(t: TestRunner) -> void:
	for polygons: bool in [false, true]:
		for heading: Vector2 in WAY_OF:
			var library := ShadowChildren.library(polygons)
			var light := TrafficLight.new()
			light.mount(library, RecordingTrafficLightDrawer.new(), Vector2i.ZERO, PhasedSignals.new())
			light.faces(heading)
			t.add_child(light)
			await UI.frames(t, 2)
			var shadows := ShadowChildren.of(light)
			if polygons:
				t.check(shadows.is_empty(), "drawn as polygons a head has no shadow node")
			else:
				var way: String = WAY_OF[heading]
				t.check(shadows.size() == 1, "a head has one shadow node (%d)" % shadows.size())
				t.check(library.pictures_asked().has(StringName("illustrated/long-shadows/signal_" + way)),
						"a head facing %s draws the long shadow signal_%s" % [way, way])
			light.free()
