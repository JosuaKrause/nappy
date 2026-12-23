extends RefCounted
## `ParkSeat`, the ground a park's bench takes: held to what the script that rendered the benches wrote beside them, and to the
## pictures themselves. It reads the region table and one file, and builds no game object.

const WRITTEN := "res://art/illustrated/park-benches/places.json"

func run(t: TestRunner) -> void:
	_test_a_bench_is_solid_where_it_was_built(t)
	_test_what_it_is_drawn_over_holds_its_picture(t)

func _test_a_bench_is_solid_where_it_was_built(t: TestRunner) -> void:
	var parser := JSON.new()
	var read := parser.parse(FileAccess.get_file_as_string(WRITTEN)) == OK
	var written: Dictionary = parser.data if read else {}
	var covers: Dictionary = written.get("covers", {})
	t.check(covers.size() == ParkSeat.FACES.size(), "the render wrote the ground of a bench for every way (%s)" % [covers.keys()])
	for way: String in covers:
		var sides: Array = covers[way]
		var ground := Rect2(float(sides[0]), float(sides[1]), float(sides[2]) - float(sides[0]), float(sides[3]) - float(sides[1]))
		t.check(ParkSeat.foot(way).is_equal_approx(ground), "a bench facing %s is solid where it was built (%s, not %s)"
				% [way, ParkSeat.foot(way), ground])

## Neither the bench nor the coat of who sits there, in any pose, reaches past what is kept clear of trees.
func _test_what_it_is_drawn_over_holds_its_picture(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	atlas.acquire(ParkThing.PARK_ATLAS)
	for way: StringName in ParkSeat.FACES:
		var past: Array[String] = []
		var pictures := {ParkKit.bench(way): ParkKit.BENCH_GROUND}
		if way != ParkSeat.SOUTH:
			for pose: StringName in [ParkPersonClock.RESTS, ParkPersonClock.LEANS, ParkPersonClock.CROSSES]:
				pictures[ParkKit.coat(way, pose, false)] = ParkKit.SITTER_GROUND
				pictures[ParkKit.trim(way, pose, ParkPersonLook.GROWN_UPS[0])] = ParkKit.SITTER_GROUND
		for named: StringName in pictures:
			var picture := atlas.region(named) as AtlasTexture
			var ground: Vector2 = pictures[named]
			# A page keeps a clear pixel round each picture.
			if picture.region.has_area() and not ParkSeat.drawn(way).grow(1.0).encloses(Rect2(picture.margin.position - ground, picture.region.size)):
				past.append("%s at %s, %s" % [named, picture.margin.position - ground, picture.region.size])
		t.check(past.is_empty(), "a bench facing %s and who sits there are drawn over no more than is kept for them (not %s)" % [way, past])
	atlas.release(ParkThing.PARK_ATLAS)
