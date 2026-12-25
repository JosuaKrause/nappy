extends RefCounted
## `PlacementPictures`, the boxes of the pictures a day's placement asks about, on a hand-drawn map of streets
## (`StreetMap.full()`) with plans built as a day builds them: a parked vehicle on a street running up covers the man
## who stands just above it, which is what the player sees; somebody at a filled sidewalk is only part of the place;
## and whoever walks is not meant. **A real plan builder is used**, since where a vehicle stands and which way it
## heads is what its box is read off.

var _map := StreetMap.full()
var _pictures := PlacementPictures.new()
var _rng := RandomNumberGenerator.new()

func run(t: TestRunner) -> void:
	var tile := _a_sidewalk_running_up()
	var blower := _plan("leaf_blower", tile)
	var van := _plan("delivery_van", tile + Vector2i(0, 2))
	var man := _pictures.people_of(blower, _map)
	var parked := _pictures.vehicle_of(van, _map)
	t.check(man.size() == 1 and parked != null, "the leaf blower is one person, and the van has a picture that covers")
	t.check(man[0].is_hidden_by(parked), "a van parked two tiles below him on a street running up covers him")
	var higher := _pictures.vehicle_of(_plan("delivery_van", tile + Vector2i(0, -5)), _map)
	t.check(not man[0].is_hidden_by(higher), "one parked above him does not")
	t.check(_pictures.vehicle_of(blower, _map) == null and _pictures.people_of(van, _map).is_empty(),
			"neither is taken for the other")
	t.check(_pictures.vehicle_of(_plan("burnt_out_car", tile), _map) != null, "a burnt-out car covers as a van does")
	var guests := _pictures.people_of(_plan("cafe_tables", tile), _map)
	t.check(not guests.is_empty(), "a restaurant has guests at its tables")
	var from := _map.tile_to_world(tile)
	var walker := EventPlan.new(Shipped.rows().by_id("homeless_yeller"), from,
			PackedVector2Array([from, from + Vector2(0.0, 200.0)]))
	t.check(not walker.stands_still() and _pictures.people_of(walker, _map).is_empty(),
			"the man who shouts walks his beat, and is not meant")

func _plan(row: String, tile: Vector2i) -> EventPlan:
	return GamePlanBuilder.over(_map).build(Shipped.rows().by_id(row), tile, _rng)

## A tile of the curb lane of a sidewalk on a street running up, mid-block.
func _a_sidewalk_running_up() -> Vector2i:
	var middle := Vector2i(_map.size_in_tiles()) / 2
	for y in range(middle.y, _map.size_in_tiles().y):
		for x in range(middle.x, _map.size_in_tiles().x):
			var tile := Vector2i(x, y)
			var offsets := _map.corridor_offsets(tile)
			var near := true
			for down in range(-6, 7):
				var other := _map.corridor_offsets(tile + Vector2i(0, down))
				near = near and other.x >= 0 and other.y < 0
			if offsets.x >= 0 and near and _map.tile_at(tile) == GameEnums.TileType.SIDEWALK \
					and _map.tile_at(tile + Vector2i.RIGHT) == GameEnums.TileType.ROAD:
				return tile
	return Vector2i(-1, -1)
