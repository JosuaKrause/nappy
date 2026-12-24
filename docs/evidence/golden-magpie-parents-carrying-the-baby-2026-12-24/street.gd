extends RefCounted
## Captures one crossing of the escape's city on its night with nobody in it, for `show.py` to lay the parents into: the city is booted, its
## events, the things on the roofs and its props are taken off, as `shots.gd` of `curly-walrus-the-escapes-street-outside-2026-12-24` does, and
## the parent is not drawn. It is copied to `tests/probes/` for a run and is no suite; the README beside it has the command. `STREET` is the
## file it writes and `AT` how many crossings that would do are passed over first. It prints the color the night lays over whoever is there.

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242

func run(t: TestRunner) -> void:
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://golden_magpie_street.json",
			["--seed", str(SEED), "--start-escape", "city", "--player-view", "--no-focus-pause", "--invincible"])
	var city: City = Boot.city(booted.main)
	var parent: Stroller = Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	parent.set_physics_process(false)
	var at := _crossing(city, int(OS.get_environment("AT")))
	parent.reset_at(at, Vector2.RIGHT)
	var events := RunCity.events(city)
	events.stream_around(at)
	await _pass(t, 60)
	for plan: EventPlan in events.plans():
		if plan.is_placed() and plan.placed_at().distance_to(at) < 900.0:
			plan.spend()
	for other: EventInstance in events.instances().duplicate():
		events.retire(other)
	await _pass(t, 30)
	for part: Node in t.get_tree().root.find_children("*", "Node2D", true, false):
		if part is SpreadLook.Slice or part is Building.RoofObject or part is Building.StationStack:
			(part as Node2D).visible = false
	for one: Building in city._buildings:
		one._roof_shade = ShadeArea.new()
		one.queue_redraw()
	for prop in city.props():
		prop.visible = false
	parent.visible = false
	for shadow: Node in t.get_tree().root.find_children("*", "ThoughtBubble", true, false):
		(shadow as CanvasItem).visible = false
	await _pass(t, 5)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png(OS.get_environment("STREET"))
	print("STREET %s, color %s" % [at, city._daylight.color])
	booted.free_all()
	seat.end()
	t.check(true, "ran")

## The corner of a crossing of two ordinary streets with a house at each side of it.
func _crossing(city: City, skipped: int) -> Vector2:
	var map := city.map()
	var lattice := map.lattice()
	for row in range(2, 30):
		for column in range(2, 30):
			var x: float = lattice.streets(true).start_px(column) + lattice.streets(true).width_px() * 0.5
			var y: float = lattice.streets(false).start_px(row) + lattice.streets(false).width_px() * 0.5
			if maxf(x, y) > 6000.0 or minf(x, y) < 600.0:
				continue
			var houses := true
			for side: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				houses = houses and map.tile_at(map.world_to_tile(Vector2(x, y) + side * Vector2(190.0, 160.0))) == GameEnums.TileType.BUILDING
			for vertical: bool in [true, false]:
				var beside := Vector2(x, y) + (Vector2(0.0, 200.0) if vertical else Vector2(240.0, 0.0))
				houses = houses and map.street_kind_at(vertical, map.world_to_tile(beside)) == GameEnums.StreetKind.ORDINARY
			if houses and skipped == 0:
				return Vector2(x, y)
			skipped -= 1 if houses else 0
	return Vector2.INF

func _pass(t: TestRunner, ticks: int) -> void:
	for tick in ticks:
		await t.get_tree().physics_frame
