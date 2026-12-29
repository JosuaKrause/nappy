extends RefCounted
## Measurement probe for minty-ibis: **what stands in the parks she has used, beside their benches and behind their trees**, on
## `CITIES` cities of `PlacementProbeDay` and the days of `DAYS`, every second calm area used.
##
## Prints:
##
## - `UC`: over everything, how many things stand in how many used parks, how many of the solid ones leave less than her way
##   (`ParkLayout.HER_WAY`) beside a bench and how many of those stand in it, and of how many a standing figure is more than a tenth, a
##   quarter, 60% and 90% behind the trees, read from the pictures' own alpha;
## - `UP`: how many pairs of solid things of the day in one park leave less than her way between them;
## - `UT`: the share of the used parks' open tiles where such a figure is not hidden at all, by less than a tenth, a quarter;
## - `UR row count`: how many of each row stand in them.
##
## Not a suite: it prints rather than asserts, and runs by name:
##
##     tools/test.sh probes/minty_ibis_used_parks.gd

const CITIES := 14
const DAYS: Array[int] = [2, 4, 5, 6, 8, 10, 11, 13]
const FIGURE := Vector2(16.0, 46.0)

var _pictures: Dictionary[StringName, Image] = {}

func run(t: TestRunner) -> void:
	for kind in ParkThings.TREES:
		_pictures[kind] = Image.load_from_file(ProjectSettings.globalize_path("res://art/%s.png" % ParkThings.picture(kind)))
	var parks := 0
	var tight := 0
	var inside := 0
	var hidden: Array[int] = [0, 0, 0, 0]
	var tiles: Array[int] = [0, 0, 0, 0]
	var rows := {}
	var close := 0
	for day in DAYS:
		for i in CITIES:
			var the_day := PlacementProbeDay.prepared(day, i, "placement_rows", t, false, true)
			var map := the_day.map
			var plans := the_day.placements()
			for block in the_day.used():
				var lot := map.lot_rect(block)
				if map.fenced_park_block() == block or map.tile_at(lot.position) != GameEnums.TileType.PARK:
					continue
				var park := map.park_furniture(block)
				parks += 1
				var bodies: Array[StandingPiece] = []
				for plan in plans:
					if plan.is_placed() and plan.row().has_a_body() and lot.has_point(map.world_to_tile(plan.placed_at())):
						var here := BodyStance.of_plan(map, plan).pieces()
						for piece in here:
							close += bodies.filter(func(other: StandingPiece) -> bool: return other.center().distance_to(piece.center()) \
									- other.ground_shape().reach() - piece.ground_shape().reach() < ParkLayout.HER_WAY).size()
						bodies.append_array(here)
				for tile in map.rect_tiles(lot):
					if map.is_open(tile):
						var share := park.share_hidden(map.tile_to_world(tile), FIGURE)
						tiles[0] += 1
						tiles[1] += int(share == 0.0)
						tiles[2] += int(share <= 0.1)
						tiles[3] += int(share <= 0.25)
				for plan in plans:
					if not plan.is_placed() or not lot.has_point(map.world_to_tile(plan.placed_at())):
						continue
					rows[plan.row_id()] = int(rows.get(plan.row_id(), 0)) + 1
					if plan.row_id() == "playground":
						continue
					var share := _hidden(park, plan.placed_at())
					if share > 0.25:
						print("UH day %d city %d park %s %s at %s hidden %.2f" % [day, i, block, plan.row_id(), plan.placed_at(), share])
					for number in 4:
						hidden[number] += int(share > ([0.1, 0.25, 0.6, 0.9] as Array[float])[number])
					if not plan.row().has_a_body():
						continue
					for bench in park.solids():
						for piece in BodyStance.of_plan(map, plan).pieces():
							if piece.ground_shape().reaches_over(bench.foot().grow(ParkLayout.HER_WAY), piece.center(), piece.axis()):
								tight += 1
								inside += int(piece.ground_shape().reaches_over(bench.foot(), piece.center(), piece.axis()))
								print("UB day %d city %d park %s %s at %s bench %s" % [day, i, block, plan.row_id(), plan.placed_at(), bench.foot()])
			the_day.city.free()
	var things := 0
	for row: String in rows:
		things += int(rows[row])
	print("UC %d things in %d used parks; under her way %d, in a bench %d; hidden over a tenth %d, a quarter %d, 60%% %d, 90%% %d" % [things,
			parks, tight, inside, hidden[0], hidden[1], hidden[2], hidden[3]])
	print("UT of %d tiles not hidden %.3f, at most a tenth %.3f, a quarter %.3f" % [tiles[0], tiles[1] / float(tiles[0]),
			tiles[2] / float(tiles[0]), tiles[3] / float(tiles[0])])
	print("UP %d pairs of the day's things in a park under her way" % close)
	var ids := rows.keys()
	ids.sort()
	for row: String in ids:
		print("UR %s %d" % [row, rows[row]])
	t.check(true, "ran")

## The share of a standing figure's px at `at` that lies behind the px of the trees nearer the viewer.
func _hidden(park: ParkFurniture, at: Vector2) -> float:
	var covered := 0
	for y in int(FIGURE.y):
		for x in int(FIGURE.x):
			var point := at + Vector2(x - FIGURE.x * 0.5, y - FIGURE.y)
			for tree in park.trees():
				var on := Vector2i((point - tree.at() + ParkThings.ground(ParkThings.picture(tree.thing()))).floor())
				var picture := _pictures[tree.thing()]
				if tree.at().y > at.y and Rect2i(Vector2i.ZERO, picture.get_size()).has_point(on) and picture.get_pixelv(on).a > 0.5:
					covered += 1
					break
	return covered / (FIGURE.x * FIGURE.y)
