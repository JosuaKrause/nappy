extends RefCounted
## `Graffiti`, the one place that derives how many of the resistance's tags stand: after `n` tasks
## the first `Tuning.GRAFFITI_AFTER_TASKS[n]` places of the run's list, counted when it is told to
## count and held until the next. The list is a plain value built here from a made grid of front
## tiles (`GraffitiPlaces.of()`, whose own suite is `tests/test_graffiti_places.gd`), and the count
## is the resistance's part of a run, set by its own writer (`ResistanceRunState.set_progress()`,
## what the developer's `--tasks` and a scene's last night set).

func run(t: TestRunner) -> void:
	_test_no_task_stands_no_tag_and_each_task_adds_to_the_last(t)
	_test_the_count_is_held_until_it_is_counted_again(t)
	_test_a_count_that_goes_down_takes_the_newest_off(t)
	_test_none_stands_nothing(t)
	_test_the_wall_places_are_the_same_at_every_count(t)
	_test_every_pair_and_every_sign_stands_on_wall_places_and_on_the_others(t)

# ----------------------------------------------------------------- the rig ---

## Front tiles every six tiles over a square 120 tiles across: room for every step of the table.
static func _cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(0, 120, 6):
		for x in range(0, 120, 6):
			cells.append(Vector2i(x, y))
	return cells

static func _places(cells: Array[Vector2i]) -> GraffitiPlaces:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	return GraffitiPlaces.of(cells, Vector2i(60, 60), rng)

## The tags standing on `cells` as `graffiti` last counted them: tile -> a text of its look.
static func _standing(graffiti: Graffiti, cells: Array[Vector2i]) -> Dictionary:
	var found := {}
	for tile in cells:
		var tag := graffiti.tag_at(tile)
		if tag != null:
			found[tile] = "%d %s %s %.1f" % [tag.which_sign(), tag.fill(), tag.outline(), tag.shift()]
	return found

## The resistance's part of a run with `tasks` done.
static func _resistance(tasks: int) -> ResistanceRunState:
	var resistance := ResistanceRunState.new()
	resistance.set_progress(tasks)
	return resistance

# ----------------------------------------------------------------- the count ---

## **No task, no tag; each task keeps every tag of the last with its look and adds a step of the
## table**: a player who never helps sees clean walls, and the wall she passed yesterday wears the
## same sign today.
func _test_no_task_stands_no_tag_and_each_task_adds_to_the_last(t: TestRunner) -> void:
	var cells := _cells()
	var resistance := _resistance(0)
	var graffiti := Graffiti.new(_places(cells), resistance)
	graffiti.count_the_tasks()
	var before := _standing(graffiti, cells)
	t.check(before.is_empty() and graffiti.standing() == 0, "no task done: no tag on any wall (%d)"
			% before.size())
	var table := Tuning.GRAFFITI_AFTER_TASKS
	var wrong: Array[String] = []
	for tasks in range(1, table.size()):
		resistance.set_progress(tasks)
		graffiti.count_the_tasks()
		var now := _standing(graffiti, cells)
		var kept := before.keys().all(func(tile: Vector2i) -> bool:
				return now.get(tile, "") == before[tile])
		if not kept or now.size() != table[tasks] or graffiti.standing() != now.size():
			wrong.append("%d tasks: %d tags, kept %s" % [tasks, now.size(), kept])
		before = now
	t.check(wrong.is_empty(), "each task keeps every tag with its look and adds its step (%s)"
			% ", ".join(wrong))

## **The count is the one last counted, not the run's live one**: the run's tasks moving changes
## nothing until `count_the_tasks()` is called again, as the walls she walks past do not change
## under her; and a ninth task, the last night's step, stands what the eighth does.
func _test_the_count_is_held_until_it_is_counted_again(t: TestRunner) -> void:
	var cells := _cells()
	var resistance := _resistance(2)
	var graffiti := Graffiti.new(_places(cells), resistance)
	graffiti.count_the_tasks()
	var at_two := _standing(graffiti, cells)
	resistance.set_progress(5)
	t.check(_standing(graffiti, cells) == at_two, "the run's count rising moves no tag until it is counted")
	graffiti.count_the_tasks()
	t.check(_standing(graffiti, cells).size() == Tuning.GRAFFITI_AFTER_TASKS[5],
			"counted again, the five tasks stand")
	var last := Tuning.GRAFFITI_AFTER_TASKS.size() - 1
	resistance.set_progress(last)
	graffiti.count_the_tasks()
	var at_last := _standing(graffiti, cells)
	resistance.set_progress(last + 1)
	graffiti.count_the_tasks()
	t.check(_standing(graffiti, cells) == at_last and at_last.size() == Tuning.GRAFFITI_AFTER_TASKS[last],
			"a count past the table's end stands its last step (%d)" % at_last.size())

## **A count that goes down takes the newest off**, as a lost day gives back the tasks the dawn did
## not have: the tags that stay are the ones the lower count stood, each with the same look.
func _test_a_count_that_goes_down_takes_the_newest_off(t: TestRunner) -> void:
	var cells := _cells()
	var resistance := _resistance(3)
	var graffiti := Graffiti.new(_places(cells), resistance)
	graffiti.count_the_tasks()
	var at_three := _standing(graffiti, cells)
	resistance.set_progress(6)
	graffiti.count_the_tasks()
	resistance.set_progress(3)
	graffiti.count_the_tasks()
	t.check(_standing(graffiti, cells) == at_three, "down from six to three: the three's tags, as they were")

## **Graffiti with nothing to count stands nothing**, whatever it is asked: what the walls wear
## before they are handed the run's.
func _test_none_stands_nothing(t: TestRunner) -> void:
	var cells := _cells()
	var graffiti := Graffiti.none()
	graffiti.count_the_tasks()
	t.check(_standing(graffiti, cells).is_empty() and graffiti.standing() == 0,
			"no places, no tag")

## **The wall places are the same at no task and at eight**, and half of the list's places: the dawn
## keeps them free of a first sheet from the first poster day, for every player, so the choice reads
## the list and never a count. With no places, none is kept.
func _test_the_wall_places_are_the_same_at_every_count(t: TestRunner) -> void:
	var cells := _cells()
	var places := _places(cells)
	var kept_by_count: Array[Array] = []
	for tasks: int in [0, 3, Tuning.GRAFFITI_AFTER_TASKS.size() - 1]:
		var graffiti := Graffiti.new(places, _resistance(tasks))
		graffiti.count_the_tasks()
		var kept: Array[Vector2i] = []
		for tile in cells:
			if graffiti.keeps_bare(tile):
				kept.append(tile)
		kept_by_count.append(kept)
	t.check(kept_by_count[0].size() * 2 == Tuning.GRAFFITI_AFTER_TASKS[-1],
			"half of the places are wall places (%d)" % kept_by_count[0].size())
	t.check(kept_by_count[0] == kept_by_count[1] and kept_by_count[1] == kept_by_count[2],
			"the same cells are kept whatever the count")
	var none := Graffiti.none()
	t.check(not none.keeps_bare(cells[0]), "with no places, no cell is kept")

## **Every color pair and every sign stands on the wall places and on the other places alike**: a
## look that said which lies on bare wall and which on a sheet would mean something, where the
## walls mean nothing by it (PLAYTEST-02 14). With the even positions as the wall places, the pair
## `(i + p) % 4` gave them two pairs and the others the other two.
func _test_every_pair_and_every_sign_stands_on_wall_places_and_on_the_others(t: TestRunner) -> void:
	var cells := _cells()
	var graffiti := Graffiti.new(_places(cells), _resistance(Tuning.GRAFFITI_AFTER_TASKS.size() - 1))
	graffiti.count_the_tasks()
	var pairs := {"wall": {}, "other": {}}
	var signs := {"wall": {}, "other": {}}
	for tile in cells:
		var tag := graffiti.tag_at(tile)
		if tag != null:
			var kind := "wall" if graffiti.keeps_bare(tile) else "other"
			(pairs[kind] as Dictionary)["%s %s" % [tag.fill(), tag.outline()]] = true
			(signs[kind] as Dictionary)[tag.which_sign()] = true
	for kind: String in pairs:
		t.check((pairs[kind] as Dictionary).size() == Palette.GRAFFITI_PAIRS.size()
				and (signs[kind] as Dictionary).size() == GraffitiLook.Sign.size(),
				"%s places wear every pair and every sign (%d, %d)"
				% [kind, (pairs[kind] as Dictionary).size(), (signs[kind] as Dictionary).size()])
