extends RefCounted
## What a scene recipe's `crowd` observation keeps of the play (`RecipeCrowdWatch`), handed the
## counts the runtime reads off the picture tick by tick. Which of the crowd move in the picture is
## the runtime's suite's (`test_scene_recipe_runtime.gd`).

func run(t: TestRunner) -> void:
	var one_at_a_time := RecipeCrowdWatch.new(2, 1)
	one_at_a_time.see(1, 1, 0)
	one_at_a_time.see(2, 1, 1)
	one_at_a_time.see(3, 0, 0)
	t.check(not one_at_a_time.met(),
			"one walker on one tick and another on the next are not two moving at once")
	var said := str(one_at_a_time.record().said)
	t.check(said.contains("over 3 ticks") and said.contains("2 walkers asked and never that many")
			and said.contains("the most at once 1 (tick 1)")
			and said.contains("1 car asked and met on 1 ticks, first at tick 2"),
			"and the record says how many were met and when: %s" % said)
	var apart := RecipeCrowdWatch.new(2, 1)
	apart.see(1, 0, 0)
	apart.see(2, 2, 0)
	apart.see(3, 3, 0)
	t.check(not apart.met(), "walkers with no car yet are not the crowd asked for")
	apart.see(4, 0, 1)
	apart.see(5, 0, 0)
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
	var nobody := RecipeCrowdWatch.new(1, 0)
	nobody.see(1, 0, 0)
	t.check(not nobody.met() and str(nobody.record().said).contains(
			"1 walker asked and never that many, the most at once none"),
			"a play nobody moved in says so: %s" % nobody.record().said)
