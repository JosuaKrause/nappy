extends RefCounted
## `GroundPieces`, what each ground source is on the ground: every source a tile can be given has a row, its floor is a floor
## the tile set has a picture for, and a route's tinted curb is paved as the curb it tints.
##
## A source with no row is an engine error where it is laid (`SceneryRegion.lay()`), which fails any run of the suite, so
## the error itself is not provoked here.

const AUTHORED_GROUND: TileSet = preload("res://assets/ground_tileset.tres")

func run(t: TestRunner) -> void:
	_test_every_source_has_a_row_and_a_floor_that_can_be_drawn(t)
	_test_a_tinted_curb_is_paved_as_its_own(t)

func _test_every_source_has_a_row_and_a_floor_that_can_be_drawn(t: TestRunner) -> void:
	var asked := 0
	var constants := (GroundTiles as Script).get_script_constant_map()
	for name: String in constants:
		# The south water is drawn by its own surface and laid by no region.
		if not constants[name] is int or name == "WATER":
			continue
		asked += 1
		var source: int = constants[name]
		t.check(GroundPieces.has_row(source), "%s has a row" % name)
		if GroundPieces.has_row(source):
			var under := GroundPieces.floor_under(source)
			t.check(AUTHORED_GROUND.has_source(under) and GroundPieces.floor_under(under) == under,
					"%s lies on a floor with a picture, which lies on nothing else (%d)" % [name, under])
	t.check(asked > 0, "there were sources to ask for (%d)" % asked)

func _test_a_tinted_curb_is_paved_as_its_own(t: TestRunner) -> void:
	for kerb: int in GroundTiles.ROUTE_KERB_SOURCES:
		var twin := GroundTiles.route_twin_of(kerb)
		t.check(GroundPieces.has_row(twin) and GroundPieces.floor_under(twin) == GroundPieces.floor_under(kerb),
				"the tinted twin %d is paved as the curb %d it tints" % [twin, kerb])
