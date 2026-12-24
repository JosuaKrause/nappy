extends RefCounted
## `ThoughtPicture`: the parts a thought bubble's picture is laid from and where each stands, at the sizes it is
## handed, which it reads from nowhere. Over one canvas for a silhouette, side by side on one ground line for a
## pack, and each part on its feet for a scene, the picture always the box its parts fill with its corner at the
## top left. The names and sizes here are plain values: the value is laid the same whatever they name.

const CART := &"events/food_cart"
const DOG := &"events/dog"
const CART_SIZE := Vector2(30.0, 20.0)
const DOG_SIZE := Vector2(26.0, 24.0)

func run(t: TestRunner) -> void:
	_test_no_parts_is_no_picture(t)
	_test_overlaid_lays_every_part_over_one_canvas_of_the_size_it_is_handed(t)
	_test_beside_lays_each_part_at_its_size_edge_to_edge_on_one_ground_line(t)
	_test_a_part_stands_on_its_feet_and_the_picture_holds_every_part(t)
	_test_its_names_are_a_copy(t)

func _test_no_parts_is_no_picture(t: TestRunner) -> void:
	t.check(ThoughtPicture.new().is_empty() and ThoughtPicture.overlaid([] as Array[StringName], CART_SIZE).is_empty(),
			"no parts is no picture")
	t.check(not ThoughtPicture.overlaid([CART] as Array[StringName], CART_SIZE).is_empty(), "one part is a picture")

## **A silhouette is laid as the badge lays it**: every part over one canvas of the size handed in, back to front.
func _test_overlaid_lays_every_part_over_one_canvas_of_the_size_it_is_handed(t: TestRunner) -> void:
	var names: Array[StringName] = [CART, DOG]
	var picture := ThoughtPicture.overlaid(names, CART_SIZE)
	var canvas := Rect2(Vector2.ZERO, CART_SIZE)
	t.check(picture.names() == names and picture.size() == CART_SIZE, "the parts back to front, the canvas's size")
	t.check(picture.rect(0) == canvas and picture.rect(1) == canvas, "each over the one canvas")

## **A pack is laid side by side**: each part at its size, left to right, the next one starting where the one
## before ends, every foot on the picture's bottom edge.
func _test_beside_lays_each_part_at_its_size_edge_to_edge_on_one_ground_line(t: TestRunner) -> void:
	var names: Array[StringName] = [CART, DOG, CART]
	var sizes: Array[Vector2] = [CART_SIZE, DOG_SIZE, CART_SIZE]
	var picture := ThoughtPicture.new()
	for i in names.size():
		picture.beside(names[i], sizes[i])
	var left := 0.0
	var tallest := 0.0
	for i in names.size():
		tallest = maxf(tallest, sizes[i].y)
		t.check(picture.rect(i).size == sizes[i] and is_equal_approx(picture.rect(i).position.x, left),
				"part %d at its size, starting where the one before ends (%s)" % [i, picture.rect(i)])
		left += sizes[i].x
	for i in names.size():
		t.check(is_equal_approx(picture.rect(i).end.y, tallest), "part %d stands on the ground line" % i)
	t.check(picture.size() == Vector2(left, tallest), "the picture is every part wide and the tallest tall (%s)"
			% [picture.size()])

## **A part stands on its feet**: the middle of its bottom edge at the point it is given, laid over the parts so
## far; the picture is the box every part fills, its top left the picture's corner, however far up or left of the
## first part a later one stands.
func _test_a_part_stands_on_its_feet_and_the_picture_holds_every_part(t: TestRunner) -> void:
	var foot := Vector2(-CART_SIZE.x, -10.0)
	var picture := ThoughtPicture.new().standing(CART, CART_SIZE, Vector2.ZERO).standing(DOG, DOG_SIZE, foot)
	var names: Array[StringName] = [CART, DOG]
	t.check(picture.names() == names, "the parts in the order they are laid")
	var first_foot := Vector2(picture.rect(0).get_center().x, picture.rect(0).end.y)
	var second_foot := Vector2(picture.rect(1).get_center().x, picture.rect(1).end.y)
	t.check(picture.rect(0).size == CART_SIZE and picture.rect(1).size == DOG_SIZE, "each at its size")
	t.check((second_foot - first_foot).is_equal_approx(foot), "the second's feet stand where it was told, from the first's (%s)"
			% [second_foot - first_foot])
	var whole := Rect2(Vector2.ZERO, picture.size())
	t.check(whole.encloses(picture.rect(0)) and whole.encloses(picture.rect(1)), "every part is inside the picture")
	t.check(is_zero_approx(minf(picture.rect(0).position.x, picture.rect(1).position.x))
			and is_zero_approx(minf(picture.rect(0).position.y, picture.rect(1).position.y)),
			"and the picture's corner is the top left of its parts")

## **Its names are a copy**: a caller that changes what it is handed changes nothing of the picture, so every
## name keeps its rect.
func _test_its_names_are_a_copy(t: TestRunner) -> void:
	var picture := ThoughtPicture.overlaid([CART] as Array[StringName], CART_SIZE)
	var handed := picture.names()
	handed.append(DOG)
	t.check(picture.names().size() == 1, "appending to the names handed out adds no part (%s)" % [picture.names()])
