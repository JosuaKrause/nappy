extends RefCounted
## A patch of shade darkens no spot twice, whatever was laid on it and cut out of it: every check
## reads the triangles that are drawn (`tests/shade_reads.gd`).

const ShadeReads := preload("res://tests/shade_reads.gd")

func run(t: TestRunner) -> void:
	_test_shadows_that_overlap_are_as_dark_as_one(t)
	_test_a_patch_is_split_by_a_surface_without_loss(t)
	_test_a_cut_inside_the_patch_leaves_a_hole(t)
	_test_a_moved_patch_keeps_its_shape(t)
	_test_what_has_no_size_shades_nothing(t)

func _test_shadows_that_overlap_are_as_dark_as_one(t: TestRunner) -> void:
	var area := ShadeArea.new()
	area.lay(ShadeArea.corners(Rect2(0, 0, 20, 20)))
	area.lay(ShadeArea.corners(Rect2(10, 10, 20, 20)))
	# Wholly inside the first, and then round everything.
	area.lay(ShadeArea.corners(Rect2(2, 2, 5, 5)))
	t.check(ShadeReads.times_shaded(area, Vector2(15.3, 13.1)) == 1
			and ShadeReads.times_shaded(area, Vector2(4.3, 3.1)) == 1,
			"a spot under two shadows is shaded once")
	t.check(is_equal_approx(ShadeReads.drawn(area), 700.0),
			"two overlapping shadows draw the ground both cover once (%.1f)" % ShadeReads.drawn(area))
	area.lay(ShadeArea.corners(Rect2(-10, -10, 50, 50)))
	t.check(absf(ShadeReads.drawn(area) - 2500.0) < 1.0
			and ShadeReads.times_shaded(area, Vector2(15.3, 13.1)) == 1
			and ShadeReads.times_shaded(area, Vector2(-5.3, 30.1)) == 1,
			"a shadow laid round others adds only the ground round them (%.1f)" % ShadeReads.drawn(area))

func _test_a_patch_is_split_by_a_surface_without_loss(t: TestRunner) -> void:
	var slanted := ShadeArea.new()
	slanted.lay(PackedVector2Array([Vector2(0, 0), Vector2(40, 0), Vector2(10, 30), Vector2(-30, 30)]))
	var surface: Array[Rect2] = [Rect2(0, -10, 20, 25), Rect2(20, -10, 50, 25)]
	var corners: Array[PackedVector2Array] = []
	for rect in surface:
		corners.append(ShadeArea.corners(rect))
	var on := slanted.within(surface)
	var off := slanted.without(corners)
	t.check(not on.is_empty() and not off.is_empty()
			and absf(ShadeReads.drawn(on) + ShadeReads.drawn(off) - ShadeReads.drawn(slanted)) < 1.0,
			"the part on a surface and the part off it are the whole shadow")
	t.check(ShadeReads.times_shaded(on, Vector2(8.2, 12.1)) == 1
			and ShadeReads.times_shaded(off, Vector2(8.2, 12.1)) == 0
			and ShadeReads.times_shaded(on, Vector2(8.2, 18.1)) == 0
			and ShadeReads.times_shaded(off, Vector2(8.2, 18.1)) == 1,
			"and each lies on its own side of the edge")

func _test_a_cut_inside_the_patch_leaves_a_hole(t: TestRunner) -> void:
	var holes: Array[PackedVector2Array] = [ShadeArea.corners(Rect2(10, 10, 8, 8)),
			ShadeArea.corners(Rect2(30, 22, 8, 8))]
	var ring := ShadeReads.of_rect(Rect2(0, 0, 50, 40)).without(holes)
	t.check(absf(ShadeReads.drawn(ring) - (2000.0 - 128.0)) < 1.0,
			"a patch with two holes cut in it covers the rest (%.1f)" % ShadeReads.drawn(ring))
	t.check(ShadeReads.times_shaded(ring, Vector2(13.1, 14.7)) == 0
			and ShadeReads.times_shaded(ring, Vector2(33.1, 27.7)) == 0
			and ShadeReads.times_shaded(ring, Vector2(24.1, 5.3)) == 1,
			"and nothing inside either hole")

func _test_a_moved_patch_keeps_its_shape(t: TestRunner) -> void:
	var area := ShadeReads.of_rect(Rect2(0, 0, 10, 10))
	var there := area.moved(Vector2(0, 64))
	t.check(there.bounds() == Rect2(0, 64, 10, 10) and area.bounds() == Rect2(0, 0, 10, 10),
			"a patch moved down is moved whole, and the one it came from stays")

func _test_what_has_no_size_shades_nothing(t: TestRunner) -> void:
	var area := ShadeArea.new()
	area.lay(PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(20, 0)]))
	area.lay(ShadeArea.corners(Rect2(0, 0, 10, 0.01)))
	t.check(area.is_empty() and area.triangles().is_empty() and not area.bounds().has_area(),
			"a line and a sliver shade nothing")
	area.lay(ShadeArea.corners(Rect2(0, 0, 10, 10)))
	var before := ShadeReads.drawn(area)
	area.lay(ShadeArea.corners(Rect2(20, 0, 10, 10)))
	t.check(is_equal_approx(before, 100.0) and is_equal_approx(ShadeReads.drawn(area), 200.0),
			"a patch already drawn once draws what was laid on it since")
