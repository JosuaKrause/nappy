extends RefCounted
## **The sizes a city is laid out by** (`CitySizes`): what the settings' words are read as, which choices are refused and
## in what words, and what one setting leaves alone. Numbers only: no city is generated here (`tests/test_generator.gd`
## lays cities on other sizes).

func run(t: TestRunner) -> void:
	_test_a_setting_changes_its_own_size_and_no_other(t)
	_test_words_that_are_no_size_are_refused_by_name(t)
	_test_a_choice_no_city_stands_on_is_refused(t)
	_test_every_width_of_the_range_has_tiles_that_share_it(t)
	_test_the_words_say_the_sizes_back(t)
	_test_the_help_says_the_ranges(t)

func _test_a_setting_changes_its_own_size_and_no_other(t: TestRunner) -> void:
	var game := CitySizes.of_the_game()
	t.check(CitySizes.read({}).are_the_games() and game.refusal() == "", "no setting is the game's sizes, which are no refusal")
	var deep := CitySizes.read({"block": "10x13"})
	t.check(deep.block() == Vector2i(10, 13) and not deep.are_the_games(), "a block of 10x13 is 10 wide and 13 deep")
	t.check(deep.words() == game.words().replace("block 10x10", "block 10x13"), "and the block is all it changes")
	var both := CitySizes.read({"tile": "28x48", "streets-up": "64,160", "streets-across": "96,128",
			"house-rows": "4", "archways": "2"})
	t.check(both.refusal() == "" and both.block() == game.block() and both.tile() == Vector2i(28, 48),
			"settings combine, and the one left out is the game's: %s" % both.words())
	t.check(both.streets(true).sidewalk_px() == 64 and both.streets(true).road_px() == 160
			and both.streets(false).sidewalk_px() == 96 and both.streets(false).road_px() == 128,
			"each direction has the sidewalk and the road it was given")
	t.check(both.house_rows() == 4 and both.archways() == 2, "and what a building needs is what it was given")

func _test_words_that_are_no_size_are_refused_by_name(t: TestRunner) -> void:
	for case: Array in [["block", "13"], ["block", "10x"], ["block", "10,13"], ["block", ""], ["tile", "ax32"],
			["streets-up", "80"], ["streets-across", "72x96"], ["house-rows", "many"], ["archways", "1x2"]]:
		var setting: String = case[0]
		var said: String = case[1]
		var why := CitySizes.read({setting: said}).refusal()
		t.check(why.begins_with(setting) and why.contains("'%s'" % said) and not why.contains("\n"),
				"--%s %s is refused in one line that names it: %s" % [setting, said, why])

func _test_a_choice_no_city_stands_on_is_refused(t: TestRunner) -> void:
	for asked: Dictionary in [{"block": "9x13"}, {"block": "10x15"}, {"block": "-10x10"}, {"tile": "26x32"},
			{"tile": "32x50"}, {"tile": "33x32"}, {"streets-up": "60,128"}, {"streets-up": "80,210"},
			{"streets-across": "72,97"}, {"streets-across": "112,96"}, {"house-rows": "3"}, {"house-rows": "0"},
			{"house-rows": "6"}, {"archways": "3"}, {"archways": "0"}]:
		t.check(CitySizes.read(asked).refusal() != "", "%s is refused" % [asked])
	t.check(CitySizes.read({"house-rows": "6", "block": "10x14"}).refusal() == "",
			"buildings of six rows are taken where the block is deep enough for two and an alley")

## Every even width a road may have, and every one a sidewalk may, is shared out by some count of tiles, so that no
## number inside the range is refused for its tiles.
func _test_every_width_of_the_range_has_tiles_that_share_it(t: TestRunner) -> void:
	var refused: Array[String] = []
	for setting: String in ["streets-up", "streets-across"]:
		for road in range(CitySizes.ROAD_PX.x, CitySizes.ROAD_PX.y + 1, 2):
			var why := CitySizes.read({setting: "72,%d" % road}).refusal()
			if why != "":
				refused.append(why)
		for sidewalk in range(CitySizes.SIDEWALK_PX.x, CitySizes.SIDEWALK_PX.y + 1, 2):
			var why := CitySizes.read({setting: "%d,96" % sidewalk}).refusal()
			if why != "":
				refused.append(why)
	t.check(refused.is_empty(), "every even width of the ranges is taken: %s" % [refused])

func _test_the_words_say_the_sizes_back(t: TestRunner) -> void:
	var sizes := CitySizes.read({"block": "12x14", "tile": "30x40", "streets-up": "72,96", "archways": "2"})
	var asked := {}
	for part in sizes.words().split("  "):
		asked[part.get_slice(" ", 0)] = part.get_slice(" ", 1)
	t.check(CitySizes.read(asked).words() == sizes.words() and asked.size() == CitySizes.SETTINGS.size(),
			"the line the log and the readout show can be given back as flags: %s" % sizes.words())

## `tools/run.sh --help` prints a line for each setting out of `DevFlags`' own comment, whose numbers are these ranges.
func _test_the_help_says_the_ranges(t: TestRunner) -> void:
	var source := FileAccess.get_file_as_string("res://src/dev/dev_flags.gd")
	var help := source.get_slice("## DEV_FLAG_VALUES\n", 1).get_slice("## END_DEV_FLAG_VALUES", 0)
	var says := {
		"block": ["%d to %d" % [CitySizes.BLOCK_TILES.x, CitySizes.BLOCK_TILES.y]],
		"tile": ["%d to %d" % [CitySizes.TILE_PX.x, CitySizes.TILE_PX.y]],
		"streets-up": ["%d to %d" % [CitySizes.SIDEWALK_PX.x, CitySizes.SIDEWALK_PX.y],
				"%d to %d" % [CitySizes.ROAD_PX.x, CitySizes.ROAD_PX.y]],
		"streets-across": [], "house-rows": [str(CitySizes.HOUSE_ROWS.x), str(CitySizes.HOUSE_ROWS.y)],
		"archways": [str(CitySizes.ARCHWAYS.x), str(CitySizes.ARCHWAYS.y)],
	}
	for setting: String in CitySizes.SETTINGS:
		var line := ""
		for candidate in help.split("\n"):
			if candidate.contains("--%s " % setting):
				line = candidate
		var numbers: Array = says[setting]
		t.check(line != "" and numbers.all(func(number: String) -> bool: return line.contains(number)),
				"--help says what --%s takes: '%s'" % [setting, line])
