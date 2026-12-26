extends RefCounted
## **A house that can lose a wall** (`Building`): a front dealt to fall keeps its door and its fire escapes away from the pier it falls
## at, shows the empty windows beside the break while it lies in the street and its own again afterwards, a wall falls only where gap and
## heap are both on its house, a house too high for the pictures loses its far wall alone, and what is left of it (`FallenWall`) stands on the house while the wall is gone. Read off the pictures the
## front was drawn with (`FrontReads`).

const FrontReads := preload("res://tests/front_reads.gd")
const UI := preload("res://tests/ui_screens.gd")
const RecordingAtlas := preload("res://tests/recording_atlas.gd")
const FLOORS := 2
const TILES_WIDE := 16
const VARIANTS := 30
const _GONE: Array[CityKit.WindowLook] = [CityKit.WindowLook.BROKEN, CityKit.WindowLook.BOARDED]

func run(t: TestRunner) -> void:
	await _test_a_front_dealt_to_fall_has_no_door_at_its_pier(t)
	await _test_it_shows_the_break_and_is_whole_again(t)
	_test_a_side_wall_falls_only_where_gap_and_heap_are_on_the_house(t)
	await _test_a_house_loses_no_wall_there_is_no_picture_for(t)

func _house(t: TestRunner, variant: int, dealt := true, floors := FLOORS, purpose := GameEnums.BlockPurpose.RESIDENTIAL) -> Building:
	var building := FrontReads.new_building()
	building.position = Vector2(4000.0 + variant * 700.0, 4000.0)
	var tiles := Vector2i(TILES_WIDE, floors * FrontGrid.FLOOR_TILES + 6)
	building.stand_on(Rect2i(Vector2i.ZERO, tiles), Vector2(tiles) * Building.TILE, variant, purpose, floors * FrontGrid.FLOOR_TILES * Building.TILE)
	if dealt:
		building.deal_for_a_fall(_pier(building))
	t.add_child(building)
	return building

## The pier in the middle of those the front may be dealt to fall at.
func _pier(building: Building) -> int:
	var piers := building.piers_to_fall_at()
	return piers[piers.size() / 2]

func _south(building: Building) -> WallFall:
	return WallFall.new(building.lot_rect(), WallFall.Wall.SOUTH, Vector2(building.where_its_front_may_fall(), building.position.y + 112.0),
			building.floors(), building.bricks())

func _test_a_front_dealt_to_fall_has_no_door_at_its_pier(t: TestRunner) -> void:
	var moved := 0
	for variant in VARIANTS:
		var building := _house(t, variant)
		var plain := _house(t, variant, false)
		await UI.frames(t, 2)
		var pier := _pier(building)
		var there := range(pier - 2, pier + 2)
		var seen := FrontReads.look(building)
		t.check(seen.doors().size() == 1 and not seen.doors().keys()[0] in there, "house %d: its door (%s) is not in the bays %s" % [variant, seen.doors().keys(), there])
		for bay in seen.escapes():
			t.check(not bay in there, "house %d: no fire escape hangs at bay %d of %s" % [variant, bay, there])
		t.check(is_finite(building.where_its_front_may_fall()), "house %d: so its front may fall" % variant)
		t.check(not is_finite(plain.where_its_front_may_fall()), "house %d: and not one nobody dealt for it" % variant)
		moved += int(FrontReads.look(plain).doors().keys()[0] in there)
		building.free()
		plain.free()
	t.check(moved > 0, "of those houses some would have had their door there (%d)" % moved)

func _test_it_shows_the_break_and_is_whole_again(t: TestRunner) -> void:
	var building := _house(t, 3)
	await UI.frames(t, 2)
	var before := FrontReads.look(building).windows().duplicate()
	building.lose_a_wall(_south(building))
	await UI.frames(t, 2)
	var pier := _pier(building)
	var shown := FrontReads.look(building).windows()
	for cell in shown:
		if cell.x in range(pier - 2, pier + 2):
			t.check(FrontReads.look_of(shown[cell]) in _GONE, "the window %s at the break is gone (%s)" % [cell, shown[cell]])
		else:
			t.check(shown[cell] == before[cell], "the window %s away from it is as it was" % cell)
	t.check(_left_of_it(building) == 1, "what is left of the wall stands on the house")
	building.residence().set_resident(false)
	building.residence().set_resident(true)
	t.check(_left_of_it(building) == 1, "and does again after the house was out of view")
	building.stand_whole()
	await UI.frames(t, 2)
	t.check(FrontReads.look(building).windows() == before and _left_of_it(building) == 0, "a house whole again shows its own front")
	building.free()

func _left_of_it(building: Building) -> int:
	return building.get_children().filter(func(child: Node) -> bool: return child is FallenWall).size()

func _test_a_side_wall_falls_only_where_gap_and_heap_are_on_the_house(t: TestRunner) -> void:
	var fell := 0
	for variant in VARIANTS:
		var building := _house(t, variant)
		var foot := building.position.y
		var top := foot - (FLOORS * FrontGrid.FLOOR_TILES + 6) * Building.TILE
		for side: WallFall.Wall in [WallFall.Wall.WEST, WallFall.Wall.EAST]:
			for step in 40:
				var middle := Vector2(building.position.x, top + step * 10.0)
				if building.can_lose(side, middle):
					fell += 1
					# Half a heap is 58 px along the street, and a gap may begin where the roof reaches over the sidewalk.
					t.check(middle.y + 58.0 <= foot and middle.y - FLOORS * CityKit.FLOOR - 58.0 >= top - 16.0,
							"house %d: the heap at %.0f and its gap a house's height above it are both on the house" % [variant, middle.y - top])
		building.free()
	t.check(fell > 0, "there were places to ask about (%d)" % fell)

## **A wall falls only where the house can be shown without it**, over every number of floors the city builds, the big building's
## among them: whichever wall a house may lose, both halves of what is left of it are on the page, and one of more floors than there
## are pictures for loses the wall away from the camera alone, whose gap says nothing of its height.
func _test_a_house_loses_no_wall_there_is_no_picture_for(t: TestRunner) -> void:
	var shown: Dictionary[int, Array] = {}
	for purpose: GameEnums.BlockPurpose in [GameEnums.BlockPurpose.RESIDENTIAL, GameEnums.BlockPurpose.BIG_BUILDING]:
		for floors in range(1, 7):
			var building := _house(t, floors, false, floors, purpose)
			t.check(building.floors() == floors, "the house has %d floors (%d)" % [floors, building.floors()])
			var lost: Array[WallFall.Wall] = []
			if not building.piers_to_fall_at().is_empty():
				lost.append(WallFall.Wall.SOUTH)
			for side: WallFall.Wall in [WallFall.Wall.NORTH, WallFall.Wall.WEST, WallFall.Wall.EAST]:
				if range(64).any(func(step: int) -> bool: return building.can_lose(side, building.position + Vector2((step - 32) * 8.0, -step * 8.0))):
					lost.append(side)
			for side in lost:
				var pages := RecordingAtlas.new()
				var left := FallenWall.new(WallFall.new(building.lot_rect(), side, Vector2.ZERO, floors, 0), Vector2.ZERO, Vector2(512.0, 512.0), [] as Array[Vector2], pages)
				t.add_child(left)
				await UI.frames(t, 2)
				left.free()
				var asked := pages.pictures_asked()
				t.check(asked.size() == 2, "%d floors: what is left of the %s wall is drawn in two pictures (%s)" % [floors, WallFall.word_for(side), asked])
				for picture in asked:
					t.check(AtlasTable.baked().has_region(picture), "%d floors may lose the %s wall, and %s is there" % [floors, WallFall.word_for(side), picture])
			lost.sort()
			shown[floors] = lost
			building.free()
	t.check(shown[1].has(WallFall.Wall.SOUTH) and shown[3].size() == 4, "a house of one floor may lose its front and one of three any wall (%s)" % shown)
	for floors: int in [4, 5, 6]:
		t.check(shown[floors] == [WallFall.Wall.NORTH], "one of %d floors loses its north wall alone (%s)" % [floors, shown[floors]])
