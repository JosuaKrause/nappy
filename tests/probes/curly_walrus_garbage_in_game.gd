extends RefCounted
## Evidence probe: the running game on `DAY`, and her put down beside its garbage where it stands: a pile on the upper sidewalk,
## the lower one, a street running up on either side and an alley, by day and near dusk. Nothing is taken off or laid in.
## `SHOTS` is the folder the pictures go to, `AT` how many piles that would do are passed over. `TILE`,
## as `108,29`, takes the pile nearest that tile instead, to show one place on several days.
##
##     DAY=13 SHOTS=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- \
##             probes/curly_walrus_garbage_in_game.gd

const Seat := preload("res://tests/seat.gd")
const Boot := preload("res://tests/booted_main.gd")
const SEED := 4242
const PLACES := {"upper": Vector2i.UP, "lower": Vector2i.DOWN, "left": Vector2i.LEFT, "right": Vector2i.RIGHT, "alley": Vector2i.ZERO}

func run(t: TestRunner) -> void:
	var day := int(OS.get_environment("DAY"))
	var seat := Seat.new(t, func(fresh: RunState) -> void: fresh.start_run(SEED))
	var booted: Boot.Booted = await seat.boot(t, "user://curly_walrus_garbage.json",
			["--seed", str(SEED), "--day", str(day), "--player-view", "--no-focus-pause", "--invincible"])
	await Boot.press_title(t, booted.main)
	await Boot.wait_out_her_door(t, booted.main)
	var city := Boot.city(booted.main)
	var her := Boot.player(booted.main)
	for layer: CanvasLayer in booted.main.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	var one_tile := OS.get_environment("TILE")
	for place: String in ["tile"] if one_tile != "" else PLACES.keys():
		var pile := _pile_near(city, one_tile) if one_tile != "" else _pile(city, PLACES[place])
		if pile == null:
			print("no pile: ", place)
			continue
		var map := city.map()
		var wall := GarbageSacks.site_at(map, pile.position, true).wall()
		her.set_physics_process(true)
		her.reset_at(pile.position - Vector2(wall) * 34.0 + Vector2(absi(wall.y), absi(wall.x)) * 74.0, Vector2.DOWN if wall.x != 0 else Vector2.LEFT)
		for tick in 40:
			await t.get_tree().physics_frame
		her.set_physics_process(false)
		for light: float in [1.0, 0.15]:
			await RenderingServer.frame_post_draw
			# Drawn at once, before the day's own clock sets its light again.
			city.set_daylight(light)
			RenderingServer.force_draw()
			t.get_viewport().get_texture().get_image().save_png("%s/%s-day-%d-%s.png" % [OS.get_environment("SHOTS"), place, day,
					"day" if light == 1.0 else "dusk"])
		var screen := t.get_viewport().get_canvas_transform() * pile.position
		print("SHOT %s day %d at tile %s, on the screen %s, times %s" % [place, day, map.world_to_tile(pile.position), screen,
				t.get_viewport().get_canvas_transform().get_scale().x])
	booted.free_all()
	seat.end()
	t.check(true, "ran")

## A pile whose wall lies `toward`, or one in an alley, out of the way of the map's edge.
func _pile(city: City, toward: Vector2i) -> Prop:
	var map := city.map()
	var past := int(OS.get_environment("AT"))
	for node in city.props():
		var prop := node as Prop
		if prop == null or prop.kind() != Prop.Kind.SACK_PILE:
			continue
		var tile := map.world_to_tile(prop.position)
		var is_alley := map.tile_at(tile) == GameEnums.TileType.ALLEY
		if is_alley != (toward == Vector2i.ZERO) or not is_alley and GarbageSacks.site_at(map, map.tile_to_world(tile), true).wall() != toward \
				or not Rect2i(Vector2i(24, 24), map.size_in_tiles() - Vector2i(48, 48)).has_point(tile):
			continue
		if past == 0:
			return prop
		past -= 1
	return null

func _pile_near(city: City, tile: String) -> Prop:
	var at := city.map().tile_to_world(Vector2i(int(tile.get_slice(",", 0)), int(tile.get_slice(",", 1))))
	var nearest: Prop = null
	for node in city.props():
		var prop := node as Prop
		if prop != null and prop.kind() == Prop.Kind.SACK_PILE \
				and (nearest == null or prop.position.distance_to(at) < nearest.position.distance_to(at)):
			nearest = prop
	return nearest
