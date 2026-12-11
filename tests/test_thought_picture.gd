extends RefCounted
## `ThoughtPicture`: the parts a thought bubble's picture is laid from and where each stands, over the real
## region table (`EventPictures.native_size()` is plain data: each region's own size). Over one canvas for a
## silhouette, side by side on one ground line for a pack, and each part on its feet for a scene, the picture
## always the box its parts fill with its corner at the top left.

const SKIP := &"events/skip"
const DOG := &"events/dog"

func run(t: TestRunner) -> void:
	_test_no_parts_is_no_picture(t)
	_test_overlaid_lays_every_part_over_the_first_ones_canvas(t)
	_test_side_by_side_lays_each_part_at_its_own_size_edge_to_edge_on_one_ground_line(t)
	_test_a_part_stands_on_its_feet_and_the_picture_holds_every_part(t)

func _test_no_parts_is_no_picture(t: TestRunner) -> void:
	t.check(ThoughtPicture.new().is_empty() and ThoughtPicture.overlaid([] as Array[StringName]).is_empty(),
			"no parts is no picture")
	t.check(not ThoughtPicture.overlaid([SKIP] as Array[StringName]).is_empty(), "one part is a picture")

## **A silhouette is laid as the badge lays it**: every part over one canvas the size of the first, back to front.
func _test_overlaid_lays_every_part_over_the_first_ones_canvas(t: TestRunner) -> void:
	var names: Array[StringName] = [SKIP, DOG]
	var picture := ThoughtPicture.overlaid(names)
	var canvas := Rect2(Vector2.ZERO, EventPictures.native_size(String(SKIP)))
	t.check(picture.names() == names and picture.size() == canvas.size, "the parts back to front, the first one's size")
	t.check(picture.rect(0) == canvas and picture.rect(1) == canvas, "each over the first one's canvas")

## **A pack is laid side by side**: each part at its own size, left to right, the next one starting where the one
## before ends, every foot on the picture's bottom edge.
func _test_side_by_side_lays_each_part_at_its_own_size_edge_to_edge_on_one_ground_line(t: TestRunner) -> void:
	var names: Array[StringName] = [SKIP, DOG, SKIP]
	var picture := ThoughtPicture.side_by_side(names)
	var left := 0.0
	var tallest := 0.0
	for i in names.size():
		var size := EventPictures.native_size(String(names[i]))
		tallest = maxf(tallest, size.y)
		t.check(picture.rect(i).size == size and is_equal_approx(picture.rect(i).position.x, left),
				"part %d at its own size, starting where the one before ends (%s)" % [i, picture.rect(i)])
		left += size.x
	for i in names.size():
		t.check(is_equal_approx(picture.rect(i).end.y, tallest), "part %d stands on the ground line" % i)
	t.check(picture.size() == Vector2(left, tallest), "the picture is every part wide and the tallest tall (%s)"
			% [picture.size()])

## **A part stands on its feet**: the middle of its bottom edge at the point it is given, laid over the parts so
## far; the picture is the box every part fills, its top left the picture's corner, however far up or left of the
## first part a later one stands.
func _test_a_part_stands_on_its_feet_and_the_picture_holds_every_part(t: TestRunner) -> void:
	var skip := EventPictures.native_size(String(SKIP))
	var dog := EventPictures.native_size(String(DOG))
	var foot := Vector2(-skip.x, -10.0)
	var picture := ThoughtPicture.new().standing(SKIP, Vector2.ZERO).standing(DOG, foot)
	var names: Array[StringName] = [SKIP, DOG]
	t.check(picture.names() == names, "the parts in the order they are laid")
	var first_foot := Vector2(picture.rect(0).get_center().x, picture.rect(0).end.y)
	var second_foot := Vector2(picture.rect(1).get_center().x, picture.rect(1).end.y)
	t.check(picture.rect(0).size == skip and picture.rect(1).size == dog, "each at its own size")
	t.check((second_foot - first_foot).is_equal_approx(foot), "the second's feet stand where it was told, from the first's (%s)"
			% [second_foot - first_foot])
	var whole := Rect2(Vector2.ZERO, picture.size())
	t.check(whole.encloses(picture.rect(0)) and whole.encloses(picture.rect(1)), "every part is inside the picture")
	t.check(is_zero_approx(minf(picture.rect(0).position.x, picture.rect(1).position.x))
			and is_zero_approx(minf(picture.rect(0).position.y, picture.rect(1).position.y)),
			"and the picture's corner is the top left of its parts")
