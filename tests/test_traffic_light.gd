extends RefCounted
## A signal head: where it stands at its junction (`TrafficLight.place_of()`); and lit, it shows its face
## with one lamp on it, and with the power out it is drawn again with no lamp at all (what the last
## night's blackout does to it, `tests/test_blackout.gd`).
##
## The head is handed the signals and a drawer that records what it draws, as the city hands it both;
## the signals are a stand-in that answers green while it has power, since which lamp the clock picks is
## `TrafficSignals`' (`tests/test_traffic_signals.gd`) and no city or map is built.

const RecordingTrafficLightDrawer := preload("res://tests/recording_traffic_light_drawer.gd")
const UI := preload("res://tests/ui_screens.gd")
const ShadowChildren := preload("res://tests/shadow_children.gd")

## Signals that are green for every arm while they have power: the head reads `is_powered()` first, so
## what it shows with the power out is the real class's answer.
class GreenSignals extends TrafficSignals:
	func _init() -> void:
		super(CityMap.new(Lattices.game()))

	## Overrides TrafficSignals.green_for.
	func green_for(_junction: Vector2i, _vertical: bool) -> bool:
		return true

func run(t: TestRunner) -> void:
	_test_a_head_stands_on_the_curb_tile_at_its_drivers_right(t)
	await _test_a_head_shows_its_lamp_and_loses_it_when_the_power_goes(t)
	await _test_a_head_draws_its_shadow_from_the_shadow_page(t)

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

func _test_a_head_shows_its_lamp_and_loses_it_when_the_power_goes(t: TestRunner) -> void:
	var signals := GreenSignals.new()
	var light := TrafficLight.new()
	var head := RecordingTrafficLightDrawer.new()
	light.mount(null, head, Vector2i.ZERO, signals)
	light.faces(Vector2.UP)
	t.add_child(light)
	await UI.frames(t, 2)
	var lit_head := head.shown()
	var lit_lamps: Array = lit_head.get("lamps", [])
	t.check(lit_head.get("picture") == TrafficLight.HEAD and lit_lamps.size() == 1,
			"a lit signal head shows its face with one lamp on it (%s)" % [lit_head])
	signals.use_power(false)
	await UI.frames(t, 2)
	var dark_head := head.shown()
	var dark_lamps: Array = dark_head.get("lamps", [0])
	t.check(dark_head.get("frame", -1) > lit_head.get("frame", -1)
			and dark_head.get("picture") == TrafficLight.HEAD and dark_lamps.is_empty(),
			"a signal head is drawn again with no lamp at all (%s)" % [dark_head])
	light.free()

## **A head's shadow is a node of its own on the shadow page**, not a polygon between its picture and
## the next: built under the head, drawn once with the baked oval, and left out under
## `--polygon-shadows`, where the head fills its own.
func _test_a_head_draws_its_shadow_from_the_shadow_page(t: TestRunner) -> void:
	for polygons: bool in [false, true]:
		var library := ShadowChildren.library(polygons)
		var light := TrafficLight.new()
		light.mount(library, RecordingTrafficLightDrawer.new(), Vector2i.ZERO, GreenSignals.new())
		light.faces(Vector2.UP)
		t.add_child(light)
		await UI.frames(t, 2)
		var shadows := ShadowChildren.of(light)
		if polygons:
			t.check(shadows.is_empty(), "drawn as polygons a head has no shadow node")
		else:
			t.check(shadows.size() == 1, "a head has one shadow node (%d)" % shadows.size())
			t.check(library.pictures_asked().has(GroundShape.SHADOW_OVAL_PICTURE),
					"which draws the baked oval")
		light.free()
