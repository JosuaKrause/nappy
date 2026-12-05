extends RefCounted
## `DaySpec`: whether the region wall stands on a day is worked out once, by the spec, on the days
## around the wall's first, and the escape's sections never have it; and whether guards walk the city, which
## picks the man a van lets out. What each planner does with the answer is its own suite's
## (`tests/test_seals.gd`, `tests/routes_closures_rig.gd`).

func run(t: TestRunner) -> void:
	_test_the_region_wall_stands_from_its_first_day(t)
	_test_neither_section_of_the_escape_has_the_region_wall(t)
	_test_the_walls_kept_follow_the_region_wall(t)
	_test_every_marble_of_a_walk_bag_names_a_row(t)
	_test_the_escape_plays_the_bag_with_the_fewest_empty_marbles(t)
	_test_every_named_bag_is_a_whole_bag(t)
	_test_guards_walk_the_city_on_the_days_the_region_wall_stands_and_in_the_escape(t)

## Every marble of a walk's bag but the empty one names a row, for every spec the run builds, and
## the empty marble is the string the bag itself calls empty, one string two layers each name.
func _test_every_marble_of_a_walk_bag_names_a_row(t: TestRunner) -> void:
	var specs: Array[DaySpec] = []
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		specs.append(DaySpec.for_day(day))
	for which: int in [DaySpec.Section.BUILDING, DaySpec.Section.CITY]:
		specs.append(DaySpec.for_section(which, 60.0))
	var named := 0
	for spec in specs:
		for marble: String in spec.walk_bag():
			if marble == DaySpec.EMPTY_MARBLE:
				continue
			named += 1
			t.check(spec.walk_bag_rows(Shipped.rows()).has(marble),
					"day %d's walk bag marble %s names a row" % [spec.day_number(), marble])
	t.check(named > 0, "some spec walks a bag with rows in it (%d marbles named)" % named)
	t.check(DaySpec.EMPTY_MARBLE == ViewBag.EMPTY, "the spec's empty marble is the bag's")

## The escape's default bag has the fewest empty marbles of its five, and fewer than the roadblocks
## the player's order puts above it *(inbox #785 in minty-lemur: "trucks > explosions > vans >
## barriers > empty")*.
func _test_the_escape_plays_the_bag_with_the_fewest_empty_marbles(t: TestRunner) -> void:
	var bag := DaySpec.for_section(DaySpec.Section.CITY, 60.0).walk_bag()
	for marble: String in bag:
		if marble != DaySpec.EMPTY_MARBLE:
			t.check(int(bag[marble]) > int(bag[DaySpec.EMPTY_MARBLE]),
					"the default bag holds more %s marbles than empty ones" % marble)
	t.check(int(bag[DaySpec.EMPTY_MARBLE]) < int(bag["roadblock"]),
			"and the empty marbles are fewer than the roadblocks'")

## Every named bag names a row for each of its marbles and draws a set number of marbles a street;
## the one the escape plays when none is named is among them.
func _test_every_named_bag_is_a_whole_bag(t: TestRunner) -> void:
	t.check(DaySpec.ESCAPE_BAGS.has(DaySpec.DEFAULT_ESCAPE_BAG), "the default bag is a named one")
	for bag_name: String in DaySpec.ESCAPE_BAGS:
		var spec := DaySpec.for_section(DaySpec.Section.CITY, 60.0, "", bag_name)
		for marble: String in spec.walk_bag():
			t.check(marble == DaySpec.EMPTY_MARBLE
					or spec.walk_bag_rows(Shipped.rows()).has(marble),
					"bag %s's marble %s names a row" % [bag_name, marble])
		t.check(spec.marbles_a_street() > 0, "bag %s draws a set number of marbles" % bag_name)
	var sizes := {}
	for bag_name: String in DaySpec.ESCAPE_BAGS:
		var size := 0
		for count: int in (DaySpec.ESCAPE_BAGS[bag_name] as Dictionary).values():
			size += count
		sizes[size] = true
	t.check(sizes.size() == 1,
			"every named bag is as many marbles as the others (%s)" % [sizes.keys()])
	var shipped := DaySpec.for_section(DaySpec.Section.CITY, 60.0, "", "A")
	var twice := DaySpec.for_section(DaySpec.Section.CITY, 60.0, "", "C")
	t.check(twice.walk_bag() == shipped.walk_bag()
			and twice.marbles_a_street() > shipped.marbles_a_street(),
			"bag C is bag A's marbles drawn more times a street")

func _test_the_region_wall_stands_from_its_first_day(t: TestRunner) -> void:
	var first := Tuning.REGION_WALL_FIRST_DAY
	t.check(not DaySpec.for_day(first - 1).region_wall_stands(),
			"day %d, the day before the region wall's first, has no region wall" % (first - 1))
	t.check(DaySpec.for_day(first).region_wall_stands(),
			"day %d, the region wall's first, has the region wall" % first)
	t.check(DaySpec.for_day(first + 1).region_wall_stands(),
			"day %d, the day after the region wall's first, has the region wall" % (first + 1))
	t.check(DaySpec.for_day(Tuning.RUN_LENGTH_DAYS).region_wall_stands(),
			"day %d, the last, has the region wall" % Tuning.RUN_LENGTH_DAYS)

## The escape's two day numbers are past the last day, so a comparison with the day number would
## answer yes for both; neither grows a day's tree, so neither has a wall to stand.
func _test_neither_section_of_the_escape_has_the_region_wall(t: TestRunner) -> void:
	for which: int in [DaySpec.Section.BUILDING, DaySpec.Section.CITY]:
		var spec := DaySpec.for_section(which, 60.0)
		t.check(not spec.region_wall_stands(),
				"the escape's section %d (day %d) has no region wall" % [which, spec.day_number()])

## The pursuer on foot is the guardsman where guards walk the city: the days the region wall stands and
## the escape's city, so the escape's van lets out a guardsman and never a policeman. Read off the real
## catalogue (`EventCatalogue.on_foot_on()`, `man_out_of()`) because what the answer is for is that choice.
func _test_guards_walk_the_city_on_the_days_the_region_wall_stands_and_in_the_escape(t: TestRunner) -> void:
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		var spec := DaySpec.for_day(day)
		t.check(spec.guards_walk_the_city() == spec.region_wall_stands(),
				"day %d: guards walk the city exactly when the region wall stands" % day)
	var escape := DaySpec.for_section(DaySpec.Section.CITY, 60.0)
	t.check(escape.guards_walk_the_city(), "guards walk the escape's city")
	var rows := Shipped.rows()
	t.check(rows.on_foot_on(escape).id() == "guardsman_giving_chase",
			"the escape's pursuer on foot is the guardsman, not the policeman (got %s)" % rows.on_foot_on(escape).id())
	t.check(rows.man_out_of(rows.escape_van(), escape).id().begins_with("guardsman_giving_chase"),
			"the man the escape's van lets out is the guardsman (got %s)" % rows.man_out_of(rows.escape_van(), escape).id())
	t.check(rows.on_foot_on(DaySpec.for_day(Tuning.REGION_WALL_FIRST_DAY - 1)).id() == "policeman_giving_chase",
			"on the day before the region wall's first the policeman walks")

## The catalogue's walls are thinned on exactly the days the region wall stands: the spec's own
## share follows its own answer, over every day of the run.
func _test_the_walls_kept_follow_the_region_wall(t: TestRunner) -> void:
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		var spec := DaySpec.for_day(day)
		t.check((spec.share_of_walls_drawn() < 1.0) == spec.region_wall_stands(),
				"day %d keeps a share %.2f of its walls, and the region wall %s"
				% [day, spec.share_of_walls_drawn(), "stands" if spec.region_wall_stands() else "does not"])
