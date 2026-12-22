extends RefCounted
## **The four blocks round the crossing south-west of her home, as the generator lays them** on blocks of 10 by 12 with a
## least of 4 rows, for `deeper.py` to draw. Not a suite: it prints. Run beside `deeper_blocks.gd`, in the same copy:
##
##     tools/test.sh probes/four_blocks.gd
##
## A rect is its column, row, columns and rows from its block's north-west corner. The floors behind a lot are the game's
## own roll (`City._HEIGHT_TILES`), capped so that three rows of roof are left, one floor at the least.

const SEEDS := 40
const NAMES := {"north-west": Vector2i(-1, 0), "north-east": Vector2i(0, 0), "south-west": Vector2i(-1, 1), "south-east": Vector2i(0, 1)}

func run(t: TestRunner) -> void:
	var lattice := StreetLattice.new(10, Tuning.SIDEWALK_WIDTH, Tuning.ROAD_TILES_ACROSS, Tuning.ROAD_TILES_UP,
			Tuning.SIDEWALK_PX_ACROSS, Tuning.ROAD_PX_ACROSS, Tuning.SIDEWALK_PX_UP, Tuning.ROAD_PX_UP, 12)
	for i in SEEDS:
		var map := CityGenerator.generate(4400 + i * 31, lattice, 4)
		print("FOUR seed %d" % map.city_seed())
		for name: String in NAMES:
			var at: Vector2i = NAMES[name]
			var block := map.home_block_coordinate() + at
			print("FOUR   %s %s%s: %s" % [name, GameEnums.BlockPurpose.keys()[map.starting_purpose(block)],
					"" if map.lot_blocks(block).size == Vector2i.ONE else " (one lot of %s blocks)" % map.lot_blocks(block).size,
					_said(map, lattice.block_rect(block), map.starting_purpose(block))])
	t.check(true, "printed")

func _said(map: CityMap, block: Rect2i, purpose: GameEnums.BlockPurpose) -> String:
	var parts: Array[String] = []
	for lot in map.building_lots():
		if block.encloses(lot):
			var range_of: Vector2i = City._HEIGHT_TILES[purpose]
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("h:%d:%d:%d" % [map.city_seed(), lot.position.x, lot.position.y])
			parts.append("house %s %d" % [_in(lot, block), maxi(1, mini(rng.randi_range(range_of.x, range_of.y), (lot.size.y - 3) / 2))])
	for kind: String in ["alley", "court", "plaza", "yard"]:
		var rects: Array[Rect2i] = map.alley_lots() if kind == "alley" else map.courtyard_lots() if kind == "court" \
				else map.square_lots() if kind == "plaza" else map.front_yard_lots()
		for rect in rects:
			if block.encloses(rect):
				parts.append("%s %s" % [kind, _in(rect, block)])
	return "; ".join(parts)

func _in(rect: Rect2i, block: Rect2i) -> String:
	var at := rect.position - block.position
	return "(%d, %d, %d, %d)" % [at.x, at.y, rect.size.x, rect.size.y]
