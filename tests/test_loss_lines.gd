extends RefCounted
## `Texts.HARD_FAIL_TEXT` and every id that can end a day: none falls to `Texts.DAY_LOST_DEFAULT`,
## the loss screen's "It went wrong.", which names no cause.
##
## **Why this suite combines the table with the catalogue**: the guarantee is between the two, that
## a day's ending id (an id `DayController` hands the table, `EventBus.hard_fail_triggered`'s
## reason) always has its own line, and neither module's own suite can see an id the other adds. The
## ids are read where the game reads them: the rows that end the day (`EventDef.ends_the_day()`)
## or strike her as a car that drives (`EventDef.drives()`) at every heat they are met at, and the
## rows of their own the escape city, a task and an investigating vehicle's man stand as
## (`EventCatalogue`), then the two ids that are not rows (a crowd car's strike,
## `Crowd.CAR_STRIKE`, and the park cordon's `ParkCordon.TRAPPED`). A row added to the catalogue
## that ends the day or drives is held to the table here with no list to extend.

func run(t: TestRunner) -> void:
	_test_every_row_that_ends_the_day_has_a_line_of_its_own(t)
	_test_the_endings_that_are_not_rows_have_a_line_of_their_own(t)
	_test_every_crying_group_says_what_wore_her_down(t)

## The id of every row the game can hand a day's end, in the order found, once each.
static func _ending_row_ids(rows: EventCatalogue) -> Array[String]:
	var found: Array[String] = []
	var candidates: Array[EventDef] = []
	for def: EventDef in CatalogueRows.every():
		for level in EventCatalogue.heat_levels():
			candidates.append(rows.heated(def, level))
	candidates.append_array([rows.escape_roadblock(), rows.task_guard(), rows.task_guard_sent(),
			rows.building_fire(), rows.explosion_outside(), rows.lesson_of(rows.by_id("charging_dog"))])
	for id: String in ["policeman_giving_chase", "guardsman_giving_chase"]:
		candidates.append(rows.by_id(id))
	candidates.append(rows.escape_van())
	var spec := DaySpec.for_day(10)
	for def: EventDef in candidates:
		# A car that drives strikes her without its field ending the day (`EventDef.drives()`), and
		# the id it is named by is the cause all the same (`EventInstance.loss_cause()`).
		if (def.ends_the_day() or def.drives()) and not found.has(_named_at_a_loss(def)):
			found.append(_named_at_a_loss(def))
		# A man a vehicle lets out whose catch ends the day is named by his vehicle where it says so.
		if def.lets_out() > 0:
			var man := rows.man_out_of(def, spec)
			if man.ends_the_day() and not found.has(_named_at_a_loss(man)):
				found.append(_named_at_a_loss(man))
	return found

## The id a loss to `def` is named by, as `EventInstance.loss_cause()` answers it.
static func _named_at_a_loss(def: EventDef) -> String:
	return def.catch_named_as() if def.catch_named_as() != "" else def.id()

func _test_every_row_that_ends_the_day_has_a_line_of_its_own(t: TestRunner) -> void:
	var ids := _ending_row_ids(Shipped.rows())
	t.check(not ids.is_empty(), "there are rows that end the day to ask (%d)" % ids.size())
	t.check(ids.has("roadblock"),
			"the roadblock's guard, whose catch ends a day, is among the ending ids")
	for id in ids:
		t.check(Texts.HARD_FAIL_TEXT.has(id),
				"a catch by '%s' ends the day with a line of its own, not the default" % id)

## Every group a crying day with no one cause is named by (`LossCause`: the crowd, the traffic as a
## whole, her own running) says its own sentence, none the general one or the default, each opening
## "She started crying." so the clock reads into that sentence; a cause that is one thing in the world
## keeps the general one.
func _test_every_crying_group_says_what_wore_her_down(t: TestRunner) -> void:
	var seen: Array[String] = []
	for group: String in ["crowd", "traffic", "self"]:
		var line := Texts.crying_reason(group)
		t.check(line != Texts.DAY_LOST_CRYING and line != Texts.DAY_LOST_DEFAULT and not seen.has(line),
				"a day lost to the '%s' says its own reason" % group)
		t.check(line.begins_with("She started crying. "), "and opens as every crying day does ('%s')" % line)
		seen.append(line)
	t.check(Texts.crying_reason("cyclist") == Texts.DAY_LOST_CRYING,
			"a crying day lost to one thing in the world says the general reason")

func _test_the_endings_that_are_not_rows_have_a_line_of_their_own(t: TestRunner) -> void:
	for id: String in [Crowd.CAR_STRIKE, ParkCordon.TRAPPED]:
		t.check(Texts.HARD_FAIL_TEXT.has(id),
				"the ending '%s', which is no row, has a line of its own" % id)
