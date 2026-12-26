extends "res://tests/resistance_rig.gd"
## **Where the story stands what a task stands (day 6's man shouting, day 7's delivery van, day 8's
## burnt shell, day 13's roadblock) on a run of generated cities, and whether it stands over the foot
## of a crossing's lamp**, one line a city and day.
## Not a suite: it prints rather than asserts. Run by name, before and after a change to where a task
## is drawn:
##
##     tools/test.sh probes/spotted_moose_task_lamps.gd > out.txt
##
## `LV seed day row tile reached` is the line of a city and day: the rider's row and tile, and 1
## where a piece of the rider's body, as it stands, reaches a foot (`CityFixtures.has_a_foot_under()`,
## asked of the live body's own pieces and not of the rule). A day whose task was never put in the
## street prints `LV seed day lost`. `LV_TOTAL` sums them up. `ROW` says which rows have a body at all,
## `RAID` where day 10's two raid vans stand and whether they reach a foot, and `TILES` how many tiles of a
## city a mast, a raid's van and a roadblock would reach a foot from.
##
## The mark is read where the first tick leaves it (`_read_the_mark_the_first_tick_leaves()`): the day
## planned in the real order, her at the doorstep, one tick, then her standing on the mark with her
## screen round it, as a played read is.

## The cities the sweep runs: this many consecutive seeds from `FIRST_SEED`.
const FIRST_SEED := 7000
const CITIES := 120
const DAYS: Array[int] = [6, 7]
## The days asked of only the first `OTHER_DAYS_CITIES` cities, whose tasks stand a shell and a roadblock.
const OTHER_DAYS: Array[int] = [8, 13]
const OTHER_DAYS_CITIES := 40
## The rows the directors stand by themselves, asked whether each has a body to reach a foot with.
const ROWS: Array[String] = ["homeless_yeller", "delivery_van", "burnt_shell", "alley_robbery",
		"roadblock", "loudspeaker", "night_raid", "police_patrol", "neighbor"]

func run(t: TestRunner) -> void:
	for id in ROWS:
		var row := Shipped.rows().by_id(id)
		print("ROW %s body %d ranks %d" % [id, 1 if row.has_a_body() else 0,
				1 if row.stands_in_ranks() else 0])
	var asked := 0
	var lost := 0
	var reached := 0
	for seed_value in range(FIRST_SEED, FIRST_SEED + CITIES):
		_build_city_in_a_new_run(t, seed_value)
		var days: Array[int] = DAYS.duplicate()
		if seed_value < FIRST_SEED + OTHER_DAYS_CITIES:
			days.append_array(OTHER_DAYS)
		for day in days:
			var read := _read_the_mark_the_first_tick_leaves(t, day, seed_value)
			var director: ResistanceDirector = read[0]
			var player: Stroller = read[1]
			asked += 1
			var rider := director.rider()
			if director.current_step() == null or rider == null:
				lost += 1
				print("LV %d %d lost" % [seed_value, day])
			else:
				var foot := _city.map().fixtures().has_a_foot_under(rider.stance().pieces())
				if foot:
					reached += 1
				print("LV %d %d %s %s %d pieces %d" % [seed_value, day,
						rider.row_id(), _city.map().world_to_tile(rider.global_position),
						1 if foot else 0, rider.stance().pieces().size()])
			if day == DAYS[0]:
				_the_raid_vans(seed_value)
				_every_tile(seed_value)
			player.free()
			director.free()
	print("LV_TOTAL cities %d asked %d lost %d reached %d" % [CITIES, asked, lost, reached])
	t.check(asked > 0, "the sweep asked something (%d)" % asked)
	_free_city()

## Whether a night raid's two vans, where day 10's raid stands them (on the far sidewalk of her own street, three tiles
## either side of her door: the formula of `ResistanceHappenings._plan_the_raid()`, written out here
## to ask it), reach a foot.
func _the_raid_vans(seed_value: int) -> void:
	var map := _city.map()
	var van := Shipped.rows().by_id("night_raid")
	var door := map.world_to_tile(map.doorstep_world_position())
	var street := map.lattice().across()
	var far_side := door.y - street.offset_at(door.y) + street.road_end()
	for side: int in [-1, 1]:
		var tile := Vector2i(door.x + side * 3, far_side)
		if map.tile_at(tile) != GameEnums.TileType.SIDEWALK:
			continue
		var at := map.tile_to_world(tile)
		var foot := map.fixtures().has_a_foot_under(
				BodyStance.of(map, van, at, PlanBuilder.unplanned_heading(map, van, at)).pieces())
		print("RAID %d %s %d junction %d tiles away" % [seed_value, tile, 1 if foot else 0,
				_tiles_to_a_junction(map, tile)])

## How many tiles of the city a body of the mast, of the roadblock and of a raid's van would reach a foot
## from, counted over every tile the row can stand on (sidewalks for the mast and the van, the road for the
## roadblock), and how many of those the fixtures' own refused tiles (`CityFixtures.refused_tiles()`) leave
## open to a placer: the places `_the_raid_vans()` and the rest of the sweep do not name.
func _every_tile(seed_value: int) -> void:
	var map := _city.map()
	var counts := {}
	for pair: Array in [["loudspeaker", GameEnums.TileType.SIDEWALK],
			["night_raid", GameEnums.TileType.SIDEWALK], ["roadblock", GameEnums.TileType.ROAD]]:
		var row := Shipped.rows().by_id(pair[0] as String)
		var tiles := 0
		var reaching := 0
		var outside := 0
		for tile in map.tiles_of_type(pair[1] as GameEnums.TileType):
			tiles += 1
			var at := map.tile_to_world(tile)
			if map.fixtures().has_a_foot_under(BodyStance.of(map, row, at,
					PlanBuilder.unplanned_heading(map, row, at)).pieces()):
				reaching += 1
				if not map.fixtures().refused_tiles().has(tile):
					outside += 1
		counts[pair[0]] = "%d(%d outside the refused tiles)/%d" % [reaching, outside, tiles]
	print("TILES %d mast %s van %s roadblock %s" % [seed_value, counts["loudspeaker"],
			counts["night_raid"], counts["roadblock"]])

## How many tiles (the larger of the two steps) from `tile` the nearest tile of a junction's box is,
## out to 12: a tile on two streets at once (`WorldMap.corridor_offsets()` both non-negative).
func _tiles_to_a_junction(map: CityMap, tile: Vector2i) -> int:
	for reach in range(0, 13):
		for dy in range(-reach, reach + 1):
			for dx in range(-reach, reach + 1):
				if maxi(absi(dx), absi(dy)) != reach:
					continue
				var offsets := map.corridor_offsets(tile + Vector2i(dx, dy))
				if offsets.x >= 0 and offsets.y >= 0:
					return reach
	return 13
