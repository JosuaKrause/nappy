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
	await _test_a_head_stands_on_its_post_and_its_shadow_falls_from_it(t)

## **A head stands on the sidewalk tile against the curb, at the right of the traffic it stops and just short of
## the junction box**, whichever way that traffic drives: on the game's streets, seven tiles wide up the screen and
## six across it, where a head placed by the other direction's numbers is a tile off and a head placed by tiles of
## 32px is off the middle of its tile, and on square tiles, six to a street both ways.
func _test_a_head_stands_on_the_curb_tile_at_its_drivers_right(t: TestRunner) -> void:
	var junction := Vector2i(2, 3)
	for lattice: StreetLattice in [Lattices.game(), Lattices.square_tiles()]:
		var box := lattice.box_rect(junction)
		var expected: Dictionary[Vector2, Vector2i] = {
			Vector2.UP: Vector2i(box.end.x - 2, box.end.y),
			Vector2.DOWN: Vector2i(box.position.x + 1, box.position.y - 1),
			Vector2.RIGHT: Vector2i(box.position.x - 1, box.end.y - 2),
			Vector2.LEFT: Vector2i(box.end.x, box.position.y + 1)}
		for heading: Vector2 in expected:
			var at := TrafficLight.place_of(lattice, junction, heading)
			var middle := Lattices.px_at(Vector2(expected[heading]) + Vector2(0.5, 0.5), lattice)
			t.check(at.is_equal_approx(middle),
					"a head for traffic driving %s at the box %s stands in the middle of tile %s (%s, the middle %s)"
					% [heading, box, expected[heading], at, middle])

## Each head shows `signal_<way>_<lamp>` for the way it faces and the phase it is given.
## The head from the north shows its back in every phase, since no lamp is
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

## **A head stands on its post and its shadow starts there.** Judged from outside, from the picture's own
## pixels, never from the table the head keeps: the picture drawn with the foot the head hands the drawer
## has its lowest solid row within a few px of the head's position, its base centered on it, and the
## shadow's box starts at the post and runs west and south. A foot of zero, one picture's foot given to
## another, a foot sunk into the ground and a shadow laid by the wrong sign each fail one of these.
func _test_a_head_stands_on_its_post_and_its_shadow_falls_from_it(t: TestRunner) -> void:
	for heading: Vector2 in WAY_OF:
		var library := ShadowChildren.library(false)
		var signals := PhasedSignals.new()
		signals.phase = 0
		var drawer := RecordingTrafficLightDrawer.new()
		var light := TrafficLight.new()
		light.mount(library, drawer, Vector2i.ZERO, signals)
		light.faces(heading)
		t.add_child(light)
		await UI.frames(t, 2)
		var shown := drawer.shown()
		var picture := String(shown.get("picture", ""))
		var foot: Vector2 = shown.get("foot", Vector2.ZERO)
		var image := Image.load_from_file(ProjectSettings.globalize_path("res://art/%s.png" % picture))
		t.check(image != null, "the picture %s is a file of the art" % picture)
		if image != null:
			var low := _lowest_solid_row(image)
			var below := float(low) - foot.y
			t.check(below >= 0.0 and below <= 4.0, ("%s: its lowest solid row lies %.1f px below the head's "
					+ "position (0 to 4)") % [picture, below])
			var centre := _centre_of_the_rows_ending_at(image, low) - foot.x
			t.check(absf(centre) <= 1.5, "%s: its base is centered %.1f px off the post (1.5)" % [picture, centre])
		var shadows := ShadowChildren.of(light)
		var boxes: Array[PackedVector2Array] = shadows[0].outlines(Vector2.ZERO) if not shadows.is_empty() else []
		t.check(boxes.size() == 1, "%s: the head's shadow is one picture" % picture)
		if boxes.size() == 1:
			var box := Rect2(boxes[0][0], boxes[0][2] - boxes[0][0])
			t.check(box.position.x < -40.0 and box.end.x >= 0.0 and box.end.x <= 10.0,
					"%s: the shadow runs west of the post and ends 0 to 10 px east of it (%s)" % [picture, box])
			t.check(box.position.y >= -8.0 and box.position.y <= 0.0 and box.end.y > 40.0,
					"%s: the shadow starts at the post and runs south of it (%s)" % [picture, box])
		light.free()

## The lowest row of `image` with a solid pixel (alpha over half).
func _lowest_solid_row(image: Image) -> int:
	for y in range(image.get_height() - 1, -1, -1):
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.5:
				return y
	return -1

## The mean column of the solid pixels in the three rows ending at `row`.
func _centre_of_the_rows_ending_at(image: Image, row: int) -> float:
	var total := 0.0
	var count := 0
	for y in range(row - 2, row + 1):
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.5:
				total += float(x)
				count += 1
	return total / float(maxi(count, 1))
