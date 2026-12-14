extends RefCounted
## The shadows on the roofs as a city hands them round: which buildings cast, who catches and who draws
## is settled in `City._spawn_buildings()`, over lots, walls and roof extensions only a generated map
## has together, so this suite builds real cities. What a shadow's shape is and where it lies are
## `test_roof_silhouettes.gd`'s and `test_roof_shadows.gd`'s, over stand-ins.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const MapCache := preload("res://tests/city_map_cache.gd")
const RecordingShadowDrawer := preload("res://tests/recording_shadow_drawer.gd")
const ShadeReads := preload("res://tests/shade_reads.gd")

const SEED := 4242

func run(t: TestRunner) -> void:
	await _test_the_chimneys_fall_on_the_street(t)
	await _test_every_roof_with_something_on_it_draws_a_shadow(t)
	await _test_a_roof_furnished_anew_is_lit_anew(t)

func _city(t: TestRunner, skip: bool, pen: ShadowDrawer) -> City:
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	city.leave_out(skip)
	city.draw_shadows_through(pen)
	RunCity.build(city, RunCity.started_run(SEED), MapCache.of(SEED))
	return city

## The far ends of the power station's chimneys' shadows lie on the street south of its hall, moved
## down by the hall's height; with the shadows left out none is worked out.
func _test_the_chimneys_fall_on_the_street(t: TestRunner) -> void:
	for skip: bool in [false, true]:
		var pen := RecordingShadowDrawer.new()
		var city := _city(t, skip, pen)
		var station: Building = null
		for building in city.buildings():
			if building.is_power_station():
				station = building
		var lot := city.map().tile_rect_to_world(station.lot_rect())
		var ground: BuildingShadows = city.get_node("BuildingShadows")
		ground.update_view(lot.grow(128.0), lot.grow(128.0))
		await t.get_tree().process_frame
		var fallen := ShadeArea.new()
		for entry in pen.shown():
			fallen.lay_area(entry.fallen as ShadeArea)
		if skip:
			t.check(fallen.is_empty(), "--skip shadows leaves nothing falling from the roofs")
			city.free()
			continue
		var south: Array[Rect2] = [Rect2(lot.position.x, lot.end.y, lot.size.x, 128.0)]
		var seen := fallen.within(south)
		t.check(ShadeReads.drawn(seen) > 400.0 and seen.bounds().position.y >= lot.end.y + 31.0,
				"the chimneys' shadows show on the street past the hall's own (%.0f px2 at %s)"
				% [ShadeReads.drawn(seen), seen.bounds()])
		var reach := 0.0
		for foot in station.stack_feet():
			var tall := AtlasTable.baked().native_size(Building.POWER_STATION_STACK).y
			reach = maxf(reach, station.position.y + foot.y + tall * RoofSilhouettes.FALL
					+ station.wall_tiles() * Building.TILE)
		t.check(seen.bounds().end.y <= reach and seen.bounds().end.y > reach - 16.0,
				"their tips as far down as the light throws them and the hall is high (%.0f of %.0f)"
				% [seen.bounds().end.y, reach])
		city.free()

## The last shade `building` drew on its roof, or an empty patch.
func _shade_of(pen: RecordingShadowDrawer, building: Building) -> ShadeArea:
	var last := ShadeArea.new()
	for entry in pen.shades:
		if entry.canvas == building:
			last = entry.area
	return last

func _test_every_roof_with_something_on_it_draws_a_shadow(t: TestRunner) -> void:
	for skip: bool in [false, true]:
		var pen := RecordingShadowDrawer.new()
		var city := _city(t, skip, pen)
		for building in city.buildings():
			building.residence().set_resident(true)
		await t.get_tree().process_frame
		var furnished := 0
		var shaded := 0
		var stray := 0
		for building in city.buildings():
			var units := building.get_children().any(func(child: Node) -> bool:
					return child is Building.RoofObject or child is Building.StationStack)
			var shade := _shade_of(pen, building)
			furnished += int(units)
			shaded += int(units and not shade.is_empty())
			# The roof in the building's own space: from its wall's top to past its lot's north edge
			# by no more than its reach over a covered front.
			var half := building.columns() * Building.TILE * 0.5
			var top := -(building.lot_rect().size.y + RoofShadows.REACH) * Building.TILE
			var roof := Rect2(-half, top, half * 2.0, -building.wall_tiles() * Building.TILE - top)
			stray += int(not shade.is_empty() and not roof.grow(0.1).encloses(shade.bounds()))
		if skip:
			t.check(pen.shades.is_empty(), "--skip shadows leaves every roof without one")
		else:
			t.check(furnished > 50 and shaded == furnished,
					"every roof something stands on draws its shadow (%d of %d)" % [shaded, furnished])
			t.check(stray == 0, "and none runs down a wall or past a side (%d)" % stray)
		city.free()

## A recipe clears a roof after the city is drawn: the shadow on it goes with what stood there.
func _test_a_roof_furnished_anew_is_lit_anew(t: TestRunner) -> void:
	var pen := RecordingShadowDrawer.new()
	var city := _city(t, false, pen)
	var chosen: Building = null
	for building in city.buildings():
		var units := building.get_children().filter(func(child: Node) -> bool:
				return child is Building.RoofObject)
		if chosen == null and units.size() > 0:
			chosen = building
	await t.get_tree().process_frame
	var before := ShadeReads.drawn(_shade_of(pen, chosen))
	var worked_out := pen.draws.size()
	pen.shades.clear()
	t.check(city.furnish_a_roof(chosen.lot_rect(), []).is_empty(), "the roof is cleared")
	await t.get_tree().process_frame
	t.check(before > 0.0 and ShadeReads.drawn(_shade_of(pen, chosen)) < before,
			"a roof cleared of what stood on it draws its shadow no more (%.0f px2 before)" % before)
	var ground: BuildingShadows = city.get_node("BuildingShadows")
	ground.update_view(city.scenery.view(), city.scenery.view())
	await t.get_tree().process_frame
	t.check(pen.draws.size() > worked_out, "and the street under it is worked out again")
	city.free()
