extends RefCounted
## What a scene recipe's `crowd` observation keeps of the play (`RecipeCrowdWatch`), handed the
## counts the runtime reads off the picture tick by tick. Which of the crowd move in the picture is
## the runtime's suite's (`test_scene_recipe_runtime.gd`).

func run(t: TestRunner) -> void:
	_test_each_kind_is_met_at_once(t)
	_test_a_play_nobody_moved_in_says_why(t)

func _test_each_kind_is_met_at_once(t: TestRunner) -> void:
	var one_at_a_time := RecipeCrowdWatch.new(2, 1)
	one_at_a_time.see(1, _moving(1), _moving(0))
	one_at_a_time.see(2, _moving(1), _moving(1))
	one_at_a_time.see(3, _moving(0), _moving(0))
	t.check(not one_at_a_time.met(),
			"one walker on one tick and another on the next are not two moving at once")
	var said := str(one_at_a_time.record().said)
	t.check(said.contains("over 3 ticks") and said.contains("2 walkers asked and never that many")
			and said.contains("the most at once 1 (tick 1)")
			and said.contains("1 car asked and met on 1 tick, first at tick 2"),
			"and the record says how many were met and when: %s" % said)
	var apart := RecipeCrowdWatch.new(2, 1)
	apart.see(1, _moving(0), _moving(0))
	apart.see(2, _moving(2), _moving(0))
	apart.see(3, _moving(3), _moving(0))
	t.check(not apart.met(), "walkers with no car yet are not the crowd asked for")
	apart.see(4, _moving(0), _moving(1))
	apart.see(5, _moving(0), _moving(0))
	t.check(apart.met(),
			"the walkers on some ticks and the car on another, all gone again at the end, are met")
	var record: Dictionary = apart.record()
	var walkers: Dictionary = record.walkers
	var cars: Dictionary = record.cars
	t.check(record.ticks_watched == 5 and walkers.first_tick == 2 and walkers.ticks == 2
			and walkers.most == 3 and walkers.most_tick == 3 and cars.first_tick == 4
			and cars.ticks == 1 and cars.most == 1 and cars.most_tick == 4,
			"the record keeps when each was first met, for how many ticks, and the most: %s"
			% [record])
## No crowd, a crowd that never comes into the picture and one that only stands in it each say
## their own thing.
func _test_a_play_nobody_moved_in_says_why(t: TestRunner) -> void:
	for case: Array in [
			[_seen(0, 0, 0), "1 walker asked and the crowd held none"],
			[_seen(3, 0, 0), "1 walker asked and none of the crowd's 3 ever came into the picture"],
			[_seen(3, 2, 0), "1 walker asked and none in the picture ever moved, up to 2 standing there"]]:
		var watch := RecipeCrowdWatch.new(1, 0)
		var seen: RecipeCrowdWatch.Seen = case[0]
		watch.see(1, seen, _moving(0))
		var said := str(watch.record().said)
		t.check(not watch.met() and said.contains("over 1 tick, " + str(case[1])),
				"a play nobody moved in says why: %s" % said)

## One kind on one tick: `held` bodies, `shown` of them in the picture, `moving` of those moving.
func _seen(held: int, shown: int, moving: int) -> RecipeCrowdWatch.Seen:
	var seen := RecipeCrowdWatch.Seen.new()
	for index in held:
		seen.add(index < shown, index < moving)
	return seen

## One kind on one tick: `count` bodies, all moving in the picture.
func _moving(count: int) -> RecipeCrowdWatch.Seen:
	return _seen(count, count, count)
