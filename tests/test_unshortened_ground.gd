extends RefCounted
## `UnshortenedGround`: the ground before it is shortened up the screen, at the shares a run may be given.

const SHARES: Array[float] = [1.0, 0.8, 0.643, 0.4]

func run(t: TestRunner) -> void:
	_test_what_is_shown_is_put_back(t)
	_test_a_way_turned_a_quarter_on_the_ground_is_as_long(t)
	_test_a_step_covers_what_it_was_asked_along_its_heading(t)
	_test_a_heading_goes_to_the_ground_and_back(t)
	_test_a_share_of_one_changes_no_bit(t)

func _test_what_is_shown_is_put_back(t: TestRunner) -> void:
	for share in SHARES:
		var ground := UnshortenedGround.new(share)
		var way := Vector2(37.0, -90.0)
		t.check(ground.of_seen(ground.seen(way)).distance_to(way) < 0.0001, "at %.3f a way on the ground shown and put back is itself" % share)
		t.close_to(ground.seen(Vector2(0.0, 100.0)).y, 100.0 * share, "and 100 px up the screen shows at its share")
		for vertical: bool in [true, false]:
			var along := Vector2(0.0, 50.0) if vertical else Vector2(50.0, 0.0)
			t.close_to(ground.length_of_seen(vertical, 50.0), ground.length(along),
					"a length along an axis is as long as the way it lies on")
			t.close_to(ground.seen_length(vertical, 50.0), ground.seen(along).length(), "and shows as long")

func _test_a_way_turned_a_quarter_on_the_ground_is_as_long(t: TestRunner) -> void:
	for share in SHARES:
		var ground := UnshortenedGround.new(share)
		for way: Vector2 in [Vector2(80.0, 0.0), Vector2(30.0, 40.0), Vector2(-12.0, 65.0)]:
			var turned := ground.seen(ground.of_seen(way).orthogonal())
			t.check(absf(ground.length(turned) - ground.length(way)) < 0.001,
					"at %.3f %s is as long as itself turned a quarter (%.3f, %.3f)"
							% [share, way, ground.length(turned), ground.length(way)])

func _test_a_step_covers_what_it_was_asked_along_its_heading(t: TestRunner) -> void:
	for share in SHARES:
		var ground := UnshortenedGround.new(share)
		t.close_to(ground.pace(Vector2.RIGHT), 1.0, "across the screen a mover is seen to go as far as it covers")
		t.close_to(ground.pace(Vector2.UP), share, "and up it the share")
		for turn in 16:
			var heading := Vector2.RIGHT.rotated(TAU * turn / 16.0)
			var step := ground.step(heading, 92.0)
			t.check(absf(ground.length(step) - 92.0) < 0.001 and absf(heading.angle_to(step)) < 0.0001,
					"at %.3f a step of 92 px heading %s covers them and goes that way (%s)" % [share, heading, step])
		t.close_to(ground.length(ground.step(Vector2(0.3, -0.4), 92.0)), 46.0, "a heading half as long covers half")
		t.check(ground.step(Vector2.ZERO, 92.0) == Vector2.ZERO, "and none goes nowhere")

func _test_a_heading_goes_to_the_ground_and_back(t: TestRunner) -> void:
	for share in SHARES:
		var ground := UnshortenedGround.new(share)
		for heading: Vector2 in [Vector2.UP, Vector2(1.0, 1.0).normalized(), Vector2(-0.2, 0.5)]:
			var on_the_ground := ground.heading_of_seen(heading)
			t.check(absf(on_the_ground.length() - heading.length()) < 0.0001
					and absf(on_the_ground.angle_to(ground.of_seen(heading))) < 0.0001,
					"at %.3f a heading of %s on the screen is as long on the ground and lies the way the ground does" % [share, heading])
			t.check(ground.heading_seen(on_the_ground).distance_to(heading) < 0.0001, "and is itself, shown again")
		t.check(ground.heading_seen(Vector2.ZERO) == Vector2.ZERO and ground.heading_of_seen(Vector2.ZERO) == Vector2.ZERO,
				"no heading is none either way")

## Compared to the bit: what is played at a share of 1 is the plain px on every tick.
func _test_a_share_of_one_changes_no_bit(t: TestRunner) -> void:
	var ground := UnshortenedGround.new(1.0)
	for turn in 64:
		var way := Vector2(0.873, 0.0).rotated(TAU * turn / 64.0 + 0.1)
		t.check(ground.of_seen(way) == way and ground.seen(way) == way and ground.length(way) == way.length()
				and ground.pace(way) == 1.0 and ground.step(way, 168.0) == way * 168.0
				and ground.heading_seen(way) == way and ground.heading_of_seen(way) == way,
				"%s is itself at a share of 1" % way)
