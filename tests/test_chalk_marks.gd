extends RefCounted
## `ChalkMarks`: which tiles a chalk mark may stand on, read off a drawn map with one through-alley and one courtyard behind a
## passage a tile long, and what would hide one. The resistance's suites hold on generated cities that a mark is placed on
## no other tile.

const SIDEWALK := 10
const ALLEY := Rect2i(4, 11, 2, 6)
const PASSAGE := Vector2i(12, 11)

func _drawn() -> CityMap:
	var map := CityMap.new(Lattices.game())
	map.fill_rect(Rect2i(Vector2i.ZERO, map.size_in_tiles()), GameEnums.TileType.BUILDING)
	map.fill_rect(Rect2i(0, SIDEWALK, 30, 1), GameEnums.TileType.SIDEWALK)
	map.fill_rect(Rect2i(0, ALLEY.end.y, 30, 1), GameEnums.TileType.SIDEWALK)
	map.fill_rect(ALLEY, GameEnums.TileType.ALLEY)
	map.add_alley(ALLEY)
	map.set_tile(PASSAGE, GameEnums.TileType.ALLEY)
	map.fill_rect(Rect2i(11, 12, 3, 3), GameEnums.TileType.COURTYARD)
	return map

func run(t: TestRunner) -> void:
	var map := _drawn()
	var marks := map.chalk_marks()
	var by_hand: Array[Vector2i] = [Vector2i(4, 12), Vector2i(5, 12), Vector2i(12, 12), Vector2i(4, 15), Vector2i(5, 15)]
	t.check(marks.tiles() == by_hand, "one tile in from each mouth, in the map's order (%s)" % [marks.tiles()])
	t.check(marks.may_stand_on(Vector2i(4, 12)) and not marks.may_stand_on(ALLEY.position), "in the alley and not in its mouth")
	t.check(marks.belongs_to(Vector2i(12, 12), PASSAGE) and not marks.belongs_to(Vector2i(12, 12), Vector2i(12, 13)),
			"a passage's mark is its mouth's")
	var mark := map.tile_to_world(Vector2i(4, 12))
	t.check(marks.is_hidden_by(Rect2(mark + Vector2(15.0, 15.0), Vector2(30.0, 30.0))), "a picture over its corner hides it")
	t.check(not marks.is_hidden_by(Rect2(mark + Vector2(-16.0, 16.0), Vector2(32.0, 30.0))), "one that ends at its edge does not")
	t.check(map.chalk_marks() == marks, "worked out once")
	map.set_tile(PASSAGE, GameEnums.TileType.BUILDING)
	t.check(map.chalk_marks().tiles().size() == 4, "and anew when a tile changes")
