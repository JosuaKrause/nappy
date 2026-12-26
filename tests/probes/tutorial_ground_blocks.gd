extends RefCounted
## Prints a few cities' blocks as a character map, the route's junctions beside it, so the
## neighbourhood round the door can be read without a window: `H` the home, `T` the first walk's
## park, `U` the second walk's park,
## `r` a block kept plain residential beside the route, `R` any other residential, `P` park,
## `F` forest, `Q` quiet square, `Y` courtyard, `C` commercial, `I` industrial, `V` civic and
## `B` a big building; a block a zone absorbed prints its zone's letter in lower case.
##
## Not a suite: it prints rather than asserts. Run by name:
##
##     tools/test.sh probes/tutorial_ground_blocks.gd   (prints TG_BLOCKS lines)

const SEEDS: Array[int] = [1, 2, 4]

const LETTERS := {
	GameEnums.BlockPurpose.RESIDENTIAL: "R", GameEnums.BlockPurpose.PARK: "P",
	GameEnums.BlockPurpose.FOREST: "F", GameEnums.BlockPurpose.QUIET_SQUARE: "Q",
	GameEnums.BlockPurpose.COURTYARD: "Y", GameEnums.BlockPurpose.COMMERCIAL: "C",
	GameEnums.BlockPurpose.INDUSTRIAL: "I", GameEnums.BlockPurpose.CIVIC: "V",
	GameEnums.BlockPurpose.BIG_BUILDING: "B",
}

func run(t: TestRunner) -> void:
	for seed_value in SEEDS:
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var ground := map.tutorial_ground()
		print("TG_BLOCKS seed %d | main road at corridor %d | first walk %s to %s | second walk %s to %s"
				% [seed_value, map.main_road_corridor(), ground.walks()[0].junctions(),
				ground.walks()[0].park_block(), ground.walks()[1].junctions(),
				ground.walks()[1].park_block()])
		for y in Tuning.CITY_BLOCKS.y:
			var row := ""
			for x in Tuning.CITY_BLOCKS.x:
				row += _letter(map, ground, Vector2i(x, y))
			print("TG_BLOCKS   %s" % row)
	t.check(true, "a probe asserts nothing")

func _letter(map: CityMap, ground: TutorialGround, block: Vector2i) -> String:
	if block == map.home_block_coordinate():
		return "H"
	if block == ground.walks()[0].park_block():
		return "T"
	if block == ground.walks()[1].park_block():
		return "U"
	if ground.claims(block):
		return "r"
	var anchor := map.anchor_of(block)
	var letter: String = LETTERS.get(map.starting_purpose(anchor), "?")
	return letter if anchor == block else letter.to_lower()
