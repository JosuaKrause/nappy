extends RefCounted
## `VehicleLamps`: which lamps of a vehicle on a call shine at a moment. What the player asked for (inbox #2681)
## is the order they come on in, each at once, that the ones before still glow, that the police car's fade until
## they are dark just before they come on again (inbox #2698). That a vehicle draws them is `tests/test_event_vehicle_lamps.gd`'s.
##
## **What keeps them from harming whoever flashing harms** spans the lamps' order and their pictures, so this
## suite reads both: a lamp that comes on more than three times a second is held to the other bound of the same guidance, WCAG 2.3.1, on how much of the screen flashes. All the lamps
## of the vehicle together, at the play zoom, cover under a quarter of a ten-degree field of view, which the
## guidance estimates as 341 by 256 pixels of a 1024 by 768 screen
## (https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html).

const BakedRegions := preload("res://tests/baked_regions.gd")
const STROLLER_SCENE := preload("res://scenes/player/stroller.tscn")

## The moments asked about are this far apart, well under the shortest turn, and half a step off the turns' own
## starts.
const TICK := 0.01
## The most a lamp of any size may come on in a second.
const MOST_A_SECOND := 3
## The share of the screen that may flash faster: a quarter of the ten-degree field's 341 by 256 of 1024 by 768.
const SMALL_SHARE := 0.25 * 341.0 * 256.0 / (1024.0 * 768.0)

func run(t: TestRunner) -> void:
	_test_the_police_cars_bar_goes_from_the_tip_outward(t)
	_test_the_police_cars_bar_fades_until_a_lamp_comes_on_again(t)
	_test_the_fire_engines_run_over_its_roof(t)
	_test_two_that_take_turns_never_shine_together(t)
	for look: EventDef.Look in [EventDef.Look.POLICE_CAR, EventDef.Look.FIRE_ENGINE]:
		var lamps := VehicleLamps.of(look)
		var name: String = EventDef.Look.keys()[look]
		_test_flashing_harms_nobody(t, look, lamps, name)
		_test_a_drawing_changes_with_the_lamps_and_only_then(t, lamps, name)
	t.check(VehicleLamps.of(EventDef.Look.ICE_CREAM_VAN) == null, "a vehicle that goes to no call has none")

func _moment(tick: int) -> float:
	return (tick + 0.5) * TICK

## The lamps of `among` that shine at full in the first `seconds`, in the order they come on.
func _turns(lamps: VehicleLamps, among: Array[StringName], seconds: float) -> Array[StringName]:
	var turns: Array[StringName] = []
	for tick in roundi(seconds / TICK):
		var shining := lamps.shining_at(_moment(tick))
		for lamp in shining:
			if lamp in among and shining[lamp] == 1.0 and (turns.is_empty() or turns[-1] != lamp):
				turns.append(lamp)
	return turns

## Every lamp that shines in four seconds, longer than any of its rounds.
func _all_of(lamps: VehicleLamps) -> Array[StringName]:
	var all: Array[StringName] = []
	for tick in roundi(4.0 / TICK):
		for lamp in lamps.shining_at(_moment(tick)):
			if lamp not in all:
				all.append(lamp)
	return all

## Its lamps whose name `belongs` says yes to.
func _named(lamps: VehicleLamps, belongs: Callable) -> Array[StringName]:
	return _all_of(lamps).filter(belongs)

## The lamps of `among` in the order they come on in the `seconds` from `from`.
func _came_on(lamps: VehicleLamps, among: Array[StringName], from: float, seconds: float) -> Array[StringName]:
	var came_on: Array[StringName] = []
	var were := lamps.shining_at(from - TICK * 0.5)
	for tick in roundi(seconds / TICK):
		var shining := lamps.shining_at(from + _moment(tick))
		for lamp in shining:
			if lamp in among and shining[lamp] == 1.0 and were.get(lamp, 0.0) < 1.0:
				came_on.append(lamp)
		were = shining
	return came_on

## The tip, its two neighbors, the two ends; the ends blue in one round and white in the next, the neighbors white
## and then red.
func _test_the_police_cars_bar_goes_from_the_tip_outward(t: TestRunner) -> void:
	var lamps := VehicleLamps.of(EventDef.Look.POLICE_CAR)
	var bar := _named(lamps, func(lamp: StringName) -> bool: return lamp.begins_with("bar_"))
	var expected: Array[StringName] = [&"bar_3_red", &"bar_2_white", &"bar_4_white", &"bar_1_blue", &"bar_5_blue",
			&"bar_3_red", &"bar_2_red", &"bar_4_red", &"bar_1_white", &"bar_5_white"]
	var came_on := _came_on(lamps, bar, 1.0, 1.0)
	t.check(came_on == expected, "a second of the bar lights %s (%s)" % [expected, came_on])

## The place of the lamp `named`: the police car's bar has one lamp in a place, whatever color it shows.
func _place(named: StringName) -> String:
	return String(named).left(5) if named.begins_with("bar_") else String(named)

## How brightly the lamp in `place` shines among `shining`, and in how many colors at once.
func _at_place(shining: Dictionary[StringName, float], place: String) -> Vector2:
	var found := Vector2.ZERO
	for lamp in shining:
		if _place(lamp) == place:
			found = Vector2(maxf(found.x, shining[lamp]), found.y + 1.0)
	return found

## Each of its five lamps, whatever its color: one color at a time, at full on its turn, never brighter from there
## on and dark the moment before its next, never by a jump of more than a third; and four places lit at least.
func _test_the_police_cars_bar_fades_until_a_lamp_comes_on_again(t: TestRunner) -> void:
	var lamps := VehicleLamps.of(EventDef.Look.POLICE_CAR)
	var fewest := 5
	for number in range(1, 6):
		var place := "bar_%d" % number
		var wrong := 0
		var comings := 0
		var was := 0.0
		for tick in roundi(2.0 / TICK):
			# From between two turns, so that no lamp comes on in the first moment, which nothing compares.
			var shining := lamps.shining_at(1.05 + _moment(tick))
			var found := _at_place(shining, place)
			var now := found.x
			wrong += 1 if found.y > 1.0 else 0
			if tick > 0 and now > was:
				comings += 1
				wrong += 0 if now == 1.0 and was == 0.0 else 1
			elif tick > 0:
				wrong += 0 if was - now <= 0.34 else 1
			var lit := 0
			for other in range(1, 6):
				lit += 1 if _at_place(shining, "bar_%d" % other).x > 0.0 else 0
			fewest = mini(fewest, lit)
			was = now
		t.check(wrong == 0 and comings == 4, "lamp %d of the bar fades out before it comes on again (%d wrong of %d)"
				% [number, wrong, comings])
	t.check(fewest >= 4, "and at least four of the five shine at every moment (%d)" % fewest)

## One run over the eight on its roof, from one side to the other and back, each fading for as long as the seven after it
## take, and never two at full.
func _test_the_fire_engines_run_over_its_roof(t: TestRunner) -> void:
	var lamps := VehicleLamps.of(EventDef.Look.FIRE_ENGINE)
	var row := _named(lamps, func(lamp: StringName) -> bool: return String(lamp).trim_prefix("lamp_").is_valid_int())
	var round := _turns(lamps, row, 0.8)
	t.check(row.size() == 8 and round.size() == 8, "each of the eight on its roof comes on once a round (%s)" % [round])
	var fewest := 8
	var most_at_full := 0
	for tick in 200:
		var shining := lamps.shining_at(_moment(tick) + 1.6)
		var on_the_roof := shining.keys().filter(func(lamp: StringName) -> bool: return lamp in row)
		fewest = mini(fewest, on_the_roof.size())
		most_at_full = maxi(most_at_full, on_the_roof.filter(func(lamp: StringName) -> bool: return shining[lamp] == 1.0).size())
	t.check(fewest >= 6 and most_at_full == 1, "one is at full and the rest fade after it (%d shine at the least, %d at full)"
			% [fewest, most_at_full])

## Of the two in a grille, in the middle of the roof, over the headlights and at the back one comes on after the other, and never both at full.
func _test_two_that_take_turns_never_shine_together(t: TestRunner) -> void:
	var pairs := {VehicleLamps.of(EventDef.Look.POLICE_CAR): [[&"grille_left", &"grille_right"]],
			VehicleLamps.of(EventDef.Look.FIRE_ENGINE): [[&"lamp_m_left", &"lamp_m_right"], [&"lamp_front_left", &"lamp_front_right"],
					[&"lamp_rear_red", &"lamp_rear_blue"]]}
	for lamps: VehicleLamps in pairs:
		for pair: Array in pairs[lamps]:
			var wrong := 0
			for tick in 200:
				var shining := lamps.shining_at(_moment(tick) + 1.0)
				var at_full := int(shining.get(pair[0], 0.0) == 1.0) + int(shining.get(pair[1], 0.0) == 1.0)
				wrong += int(at_full > 1 or not (shining.has(pair[0]) or shining.has(pair[1])))
			t.check(wrong == 0, "of %s one shines at every moment and never both at full (%d)" % [pair, wrong])

## The most any place of `lamps` comes on in any second of ten.
func _most_a_second(lamps: VehicleLamps) -> int:
	var second := roundi(1.0 / TICK)
	var places := {}
	for lamp in _all_of(lamps):
		places[_place(lamp)] = true
	var most := 0
	for place: String in places:
		var came_on: Array[int] = []
		# What it shows the moment before, or a lamp alight at the start would count as coming on there.
		var was := _at_place(lamps.shining_at(-TICK * 0.5), place).x
		for tick in 10 * second:
			var now := _at_place(lamps.shining_at(_moment(tick)), place).x
			if now > was:
				came_on.append(tick)
			was = now
		for from in came_on:
			most = maxi(most, came_on.filter(func(at: int) -> bool: return at >= from and at < from + second).size())
	return most

## The share of the screen all of `look`'s lamps cover together, seen the way they cover the most of it.
func _largest_share(look: EventDef.Look, lamps: VehicleLamps) -> float:
	var modelled := EventPictures.modelled_vehicle(look)
	var stroller: Node = STROLLER_SCENE.instantiate()
	var camera: Camera2D = stroller.get_node("Camera2D")
	var zoom := camera.zoom
	stroller.free()
	var width: int = ProjectSettings.get_setting("display/window/size/viewport_width")
	var height: int = ProjectSettings.get_setting("display/window/size/viewport_height")
	var page := AtlasLibrary.new().page_image(EventPictures.ATLAS_GROUP)
	var most := 0
	for sector in 8:
		var lit := {}
		for lamp in _all_of(lamps):
			if not modelled.shows_lamp(sector, lamp):
				continue
			var picture := BakedRegions.picture(page, StringName(modelled.lamp(sector, lamp)))
			for x in picture.get_width():
				for y in picture.get_height():
					if picture.get_pixel(x, y).a > 0.0:
						lit[Vector2i(x, y)] = true
		most = maxi(most, lit.size())
	return most * zoom.x * zoom.y / (width * height)

## No lamp comes on more than three times a second, or all of the vehicle's together cover too little of the
## screen for the guidance to count the flashing.
func _test_flashing_harms_nobody(t: TestRunner, look: EventDef.Look, lamps: VehicleLamps, name: String) -> void:
	var most := _most_a_second(lamps)
	if most <= MOST_A_SECOND:
		t.check(most > 0, "%s: no lamp comes on more than %d times in a second (%d)" % [name, MOST_A_SECOND, most])
		return
	var share := _largest_share(look, lamps)
	t.check(share > 0.0 and share < SMALL_SHARE,
			"%s: a lamp comes on %d times a second, and all its lamps cover %.3f%% of the screen, under %.3f%%"
			% [name, most, share * 100.0, SMALL_SHARE * 100.0])

## Another number for every other set of lamps, or a vehicle would show the lamps of a moment ago; the same while they
## are the same, or it would be drawn again for nothing. Never 0, which says that none is on.
func _test_a_drawing_changes_with_the_lamps_and_only_then(t: TestRunner, lamps: VehicleLamps, name: String) -> void:
	var wrong := 0
	var highest := 0
	var set_of := {}
	for tick in 1000:
		var drawing := lamps.drawing_at(_moment(tick))
		var shining := lamps.shining_at(_moment(tick))
		wrong += 0 if set_of.get_or_add(drawing, shining) == shining else 1
		wrong += 0 if set_of.values().count(shining) == 1 else 1
		wrong += 1 if drawing <= 0 else 0
		highest = maxi(highest, drawing)
	t.check(wrong == 0, "%s: a number is one set of lamps and a set one number (%d)" % [name, wrong])
	t.check(set_of.size() > 1 and highest < EventLook.LAMPS_STEP, "%s: and fits the key's place for it (%d of %d)"
			% [name, highest, EventLook.LAMPS_STEP])
