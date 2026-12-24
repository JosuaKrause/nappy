extends RefCounted
## `CarryingFigure`: the parent with the baby in their arms, which walks as the one pushing the stroller does and has pictures
## of its own. No scene: it answers in names and places, and the bake is asked for the names. What every `ParentFigure` does with
## the ground is `tests/test_pushing_figure.gd`'s.

## Ground that is walked as it is seen, a px up the screen a px across it.
var _as_seen := UnshortenedGround.new(1.0)

func run(t: TestRunner) -> void:
	_test_every_picture_it_names_is_baked_on_the_parents_carrying_page(t)
	_test_it_steps_as_the_parent_pushing_does(t)
	_test_a_cycle_of_the_run_shows_each_of_its_pictures(t)
	_test_the_shoes_stand_where_the_parents_pushing_do(t)

func _test_every_picture_it_names_is_baked_on_the_parents_carrying_page(t: TestRunner) -> void:
	for father: bool in [false, true]:
		var page := Stroller.parent_atlas(father, true)
		var named := {}
		var astray: Array[String] = []
		for sector in range(8):
			for runs: bool in [false, true]:
				var pictures := CarryingFigure.RUN_PICTURES if runs else ParentFigure.WALK_PICTURES
				var figure := CarryingFigure.new(father)
				for _picture in pictures:
					named[figure.parent_picture(sector, 1.0, runs)] = true
					figure.cover(Vector2.RIGHT * _cycle(father, runs) / pictures, runs, _as_seen)
			named[CarryingFigure.new(father).parent_picture(sector, 0.0, false)] = true
		for path: String in named:
			if not AtlasTable.baked().has_region(StringName(path)) or AtlasTable.baked().group_of(StringName(path)) != page:
				astray.append(path)
		t.check(named.size() == 8 * (1 + ParentFigure.WALK_PICTURES + CarryingFigure.RUN_PICTURES),
				"no way and no step shares a picture with another (%d)" % named.size())
		t.check(astray.is_empty(), "each is baked on '%s' (%s)" % [page, astray])

## Over the same ground at a walk the two show the same step at the same place, so the escape's walk is the city's.
func _test_it_steps_as_the_parent_pushing_does(t: TestRunner) -> void:
	for father: bool in [false, true]:
		var carrying := CarryingFigure.new(father)
		var pushing := PushingFigure.new(father)
		var same := true
		for _tick in 60:
			for figure: ParentFigure in [carrying, pushing]:
				figure.cover(Vector2(2.1, 2.3), false, _as_seen)
				figure.show_between_ticks(0.4)
			same = same and carrying.frame(false) == pushing.frame(false) \
					and carrying.off_their_ground(1.0, false) == pushing.off_their_ground(1.0, false)
		t.check(same, "the walk goes on as when pushing")

func _test_a_cycle_of_the_run_shows_each_of_its_pictures(t: TestRunner) -> void:
	for father: bool in [false, true]:
		var figure := CarryingFigure.new(father)
		var shown: Array[int] = []
		for _i in 10 * CarryingFigure.RUN_PICTURES:
			if shown.is_empty() or shown[-1] != figure.frame(true):
				shown.append(figure.frame(true))
			figure.cover(Vector2.RIGHT * _cycle(father, true) / (10.0 * CarryingFigure.RUN_PICTURES), true, _as_seen)
		var in_order := shown.size() == CarryingFigure.RUN_PICTURES + 1
		for i in shown.size():
			in_order = in_order and shown[i] == i % CarryingFigure.RUN_PICTURES
		t.check(in_order, "one cycle of the run is each of its pictures in order (%s)" % [shown])

## The lowest row with anything on it of the standing pictures, measured from the ground point, is the pushing parent's in
## every way, so they stand on a floor, a stair and a sidewalk as they do everywhere else.
func _test_the_shoes_stand_where_the_parents_pushing_do(t: TestRunner) -> void:
	for father: bool in [false, true]:
		for sector in range(8):
			var ends: Array[float] = []
			for figure: ParentFigure in [CarryingFigure.new(father), PushingFigure.new(father)]:
				var picture := StringName(figure.parent_picture(sector, 0.0, false))
				ends.append(figure.foot(0.0, false).y - _empty_rows_under(picture))
			t.check(absf(ends[0] - ends[1]) <= 1.0, "facing %d the shoes end where they do pushing (%s)" % [sector, ends])

## The rows of a picture's canvas under the part of it the page holds.
func _empty_rows_under(picture: StringName) -> float:
	var library := AtlasLibrary.new()
	var group := AtlasTable.baked().group_of(picture)
	library.acquire(group)
	var region := library.region(picture)
	var rows := region.get_size().y - region.margin.position.y - region.region.size.y
	library.release(group)
	return rows

func _cycle(father: bool, runs: bool) -> float:
	if runs:
		return CarryingFigure.FATHERS_RUN_CYCLE if father else CarryingFigure.MOTHERS_RUN_CYCLE
	return ParentFigure.FATHERS_WALK_CYCLE if father else ParentFigure.MOTHERS_WALK_CYCLE
