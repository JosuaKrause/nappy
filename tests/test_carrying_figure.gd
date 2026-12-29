extends RefCounted
## `CarryingFigure`: the parent with the baby in their arms, which walks as the one pushing the stroller does and has pictures
## of its own. No scene: it answers in names and places, and the bake is asked for the names. What every `ParentFigure` does with
## the ground is `tests/test_pushing_figure.gd`'s, but for the run this one is planted in.

## Her speed at a run, as a share of her walking speed.
const RUNNING := Tuning.RUN_SPEED / Tuning.WALK_SPEED
## Ground that is walked as it is seen, a px up the screen a px across it.
var _as_seen := UnshortenedGround.new(1.0)

func run(t: TestRunner) -> void:
	_test_every_picture_it_names_is_baked_on_the_parents_carrying_page(t)
	_test_it_steps_as_the_parent_pushing_does(t)
	_test_a_cycle_of_the_run_shows_each_of_its_pictures(t)
	_test_running_they_are_drawn_where_the_picture_belongs(t)
	_test_held_they_step_on_the_spot(t)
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
					_go(figure, Vector2.RIGHT * _cycle(father, runs) / pictures, runs, _as_seen)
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
				_go(figure, Vector2(2.1, 2.3), false, _as_seen)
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
			_go(figure, Vector2.RIGHT * _cycle(father, true) / (10.0 * CarryingFigure.RUN_PICTURES), true, _as_seen)
		var in_order := shown.size() == CarryingFigure.RUN_PICTURES + 1
		for i in shown.size():
			in_order = in_order and shown[i] == i % CarryingFigure.RUN_PICTURES
		t.check(in_order, "one cycle of the run is each of its pictures in order (%s)" % [shown])

## While one picture of the run shows, they are drawn on one place of the ground, and the next picture one picture's ground
## further on, so that the foot in the pictures stays where it stands; and that place is never further than half a
## picture's ground from where they are. The picture is the one of the moment drawn, between two ticks too, and a parent
## who stands is drawn where they are.
func _test_running_they_are_drawn_where_the_picture_belongs(t: TestRunner) -> void:
	var a_tick := Tuning.RUN_SPEED / Engine.physics_ticks_per_second
	for father: bool in [false, true]:
		var a_picture := _cycle(father, true) / CarryingFigure.RUN_PICTURES
		for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2(-1.0, 1.0).normalized()]:
			var figure := CarryingFigure.new(father)
			var ground := 0.0
			var astray := 0.0
			var furthest := 0.0
			for _tick in 60:
				_go(figure, way * a_tick, true, _as_seen)
				ground += a_tick
				for into: float in [0.0, 0.5, 1.0]:
					figure.show_between_ticks(into)
					var drawn := way * (ground - a_tick * (1.0 - into)) + figure.off_their_ground(RUNNING, true)
					var pictures_gone := roundf(drawn.dot(way) / a_picture)
					astray = maxf(astray, drawn.distance_to(way * pictures_gone * a_picture))
					astray = maxf(astray, 0.0 if posmod(int(pictures_gone), CarryingFigure.RUN_PICTURES)
							== figure.frame(true) else INF)
					furthest = maxf(furthest, figure.off_their_ground(RUNNING, true).length())
			t.check(astray < 0.01, "running %s they are on the picture's own place (%.3f px off it)" % [way, astray])
			t.check(furthest > 0.25 * a_picture and furthest <= 0.5 * a_picture + 0.001,
					"which is up to half a picture from where they are (%.2f px)" % furthest)
			t.check(figure.is_planted(RUNNING, true) and figure.off_their_ground(0.0, true) == Vector2.ZERO,
					"and nothing of it standing")

## **Whoever's legs go on while the body does not is drawn where they stand**, walking and running, with the baby or
## the stroller: held by a wall there is nothing to tremble over. Sliding along one they are drawn along it, and a bump
## that carries them further than they step takes the picture no further off than half a picture's ground.
func _test_held_they_step_on_the_spot(t: TestRunner) -> void:
	for figure: ParentFigure in [CarryingFigure.new(false), CarryingFigure.new(true), PushingFigure.new(false)]:
		for runs: bool in [false, true]:
			var speed := RUNNING if runs else 1.0
			var legs := Vector2(1.0, 1.0).normalized() * speed * Tuning.WALK_SPEED / Engine.physics_ticks_per_second
			var furthest := {}
			var across := 0.0
			var pictures := {}
			var ways: Dictionary[String, Vector2] = {"held": Vector2.ZERO, "along": Vector2(0.0, legs.length()), "bumped": legs * 5.0}
			for name: String in ways:
				furthest[name] = 0.0
				for _tick in 40:
					figure.cover(legs, ways[name], runs, _as_seen)
					for into: float in [0.0, 0.5, 1.0]:
						figure.show_between_ticks(into)
						var off := figure.off_their_ground(speed, runs)
						furthest[name] = maxf(furthest[name], off.length())
						if name == "held":
							pictures[figure.frame(runs)] = true
						if name == "along":
							across = maxf(across, absf(off.x))
			var half := 0.5 * (CarryingFigure.FATHERS_RUN_CYCLE / CarryingFigure.RUN_PICTURES if runs
					else ParentFigure.FATHERS_WALK_CYCLE / ParentFigure.WALK_PICTURES)
			t.check(furthest["held"] == 0.0 and pictures.size() > 4,
					"held at %.1f of a walk they step in place (%.2f px off it, %d pictures)" % [speed, furthest["held"], pictures.size()])
			t.check(across == 0.0 and (furthest["along"] > 0.0) == figure.is_planted(speed, runs),
					"along a wall they are planted along it (%.2f px, %.2f across)" % [furthest["along"], across])
			t.check(furthest["bumped"] <= half + 0.001, "a bump takes the picture no further (%.2f of %.2f px)" % [furthest["bumped"], half])

## The lowest row with anything on it of the standing pictures, measured from the ground point, is the pushing parent's in
## every way, so they stand on a floor, a stair and a sidewalk as they do everywhere else.
func _test_the_shoes_stand_where_the_parents_pushing_do(t: TestRunner) -> void:
	for father: bool in [false, true]:
		for sector in range(8):
			var ends: Array[float] = []
			for figure: ParentFigure in [CarryingFigure.new(father), PushingFigure.new(father)]:
				var picture := StringName(figure.parent_picture(figure.way_facing(EightDirection.way(sector)), 0.0, false))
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

## Takes `figure` on by `moved` with nothing in the way: the body goes where the legs take it.
static func _go(figure: ParentFigure, moved: Vector2, runs: bool, travel: UnshortenedGround) -> void:
	figure.cover(moved, moved, runs, travel)
