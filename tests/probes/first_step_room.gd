extends RefCounted
## **Where everybody sent at her starts, one line each, and how far each goes on the tick it is made**,
## so a change to the room `EventFootprints.footprint_of()` keeps for that first step can be counted:
## who starts further out on open ground and by how much, and on the streets of real cities who
## finds no place, starts where they did, further out or comes another way. Not a suite: it prints
## rather than asserts. Run by name before and after a change and compare the `FS ` lines:
##
##     tools/test.sh probes/first_step_room.gd > before.txt
##     grep '^FS ' before.txt > before.fs     (and the same for after)
##
## - `FS STEP row speed first_step caret` per row: the row's speed in px/s, the step it takes on the tick
##   it is made in px, and whether its footprint holds a danger caret;
## - `FS BOX row rect` per row: its footprint;
## - `FS OPEN row kind view bearing x y` over open ground: `just_out_of_sight()` for every row sent at
##   her, and where `down_her_line()` and `kept_down_her_heading()` make it for the rows that come that way,
##   `x` and `y` relative to her; `INF` for no place;
## - `FS CITY seed row way her view x y` on a real city, down her line from points along the arterial.
## The camera views are `tests/test_no_pop_in.gd`'s: on her and led each way her look-ahead leads it, in
## both input schemes.

const SEEDS: Array[int] = [4242, 90210, 1234567, 31337, 77, 67]
const BEARINGS := 48

func run(t: TestRunner) -> void:
	var her := Vector2(1000.0, 1000.0)
	var rows := _rows()
	for row in rows:
		var speed := row.pursuit().speed() if row.pursues() else row.speed()
		var box := EventFootprints.footprint_of(row)
		print("FS STEP %s %.3f %.3f %s" % [row.id(), speed, speed / float(Engine.physics_ticks_per_second),
				row.has_a_field() or row.ends_the_day()])
		print("FS BOX %s %s" % [row.id(), box])
	var lines := 0
	var views := _views(her)
	for row in rows:
		for v in views.size():
			for i in BEARINGS:
				var way := Vector2.RIGHT.rotated(TAU * i / BEARINGS)
				var kinds := {
					"sight": SpawnSiting.just_out_of_sight(SpawnSiting.seen_from(views[v], her),
							EventFootprints.footprint_of(row), her, way)}
				if row.comes_down_her_line():
					kinds["line"] = PendingWarning.down_her_line(null, row, her, way, views[v])
				if row.pursues():
					kinds["heading"] = PendingWarning.kept_down_her_heading(null, row, way,
							func() -> VisibleView: return views[v]).call(her)
				for kind: String in kinds:
					var at: Vector2 = kinds[kind]
					print("FS OPEN %s %s %d %d %s" % [row.id(), kind, v, i, _rel(at, her)])
					lines += 1
	for seed_value in SEEDS:
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var start := CrowdLanes.arterial_pavement(map)
		for row: EventDef in [Shipped.rows().by_id("cyclist"), Shipped.rows().by_id("loose_dog"),
				Shipped.rows().by_id("schoolchildren"), Shipped.rows().by_id("street_chase"),
				Shipped.rows().by_id("dog_walker").as_sent_ahead()]:
			for k in 12:
				var spot := start + Vector2(0.0, float(k) * Tuning.TILE_SIZE * 7.0)
				if not map.in_bounds(map.world_to_tile(spot)):
					continue
				for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT,
						Vector2(1.0, -1.0).normalized()]:
					var seen := _views(spot)
					for v in seen.size():
						var at := PendingWarning.down_her_line(map, row, spot, way, seen[v])
						print("FS CITY %d %s %d %v %d %s" % [seed_value, row.id(), k, way, v, _rel(at, spot)])
						lines += 1
	t.check(lines > 0, "there were starts to print (%d)" % lines)

static func _rel(at: Vector2, her: Vector2) -> String:
	if at == Vector2.INF:
		return "INF"
	return "%.2f %.2f" % [at.x - her.x, at.y - her.y]

static func _rows() -> Array[EventDef]:
	var rows: Array[EventDef] = [Shipped.rows().by_id("cyclist"),
			Shipped.rows().by_id("loose_dog"),
			Shipped.rows().by_id("schoolchildren"),
			Shipped.rows().by_id("street_chase"),
			EventSpawner.as_warned(Shipped.rows().by_id("charging_dog")),
			Shipped.rows().by_id("robber_giving_chase"),
			Shipped.rows().by_id("van_guard_giving_chase"),
			Shipped.rows().by_id("policeman_giving_chase"),
			Shipped.rows().by_id("guardsman_giving_chase")]
	return rows

static func _views(her: Vector2) -> Array[VisibleView]:
	var views: Array[VisibleView] = []
	var leads: Array[Vector2] = [Vector2.ZERO]
	for i in 8:
		var way := Vector2.RIGHT.rotated(TAU * i / 8.0)
		leads.append(Vector2(way.x, way.y * Stroller.OBLIQUE_Y) * Stroller.CAMERA_LOOK_AHEAD)
	var margin := VisibleView.margin_after(Tuning.RUN_SPEED / float(Engine.physics_ticks_per_second))
	for lead in leads:
		for joystick: bool in [false, true]:
			var view := VisibleView.new()
			view.use_cover(TouchCover.joystick() if joystick else null)
			view.look_from(her + lead, margin)
			views.append(view)
	return views
