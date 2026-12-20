extends RefCounted
## `GroundPieces`, how each ground source is laid into a tile's rectangle, held against the two places that
## already say what each source is: the tile set the game composes its ground from
## (`assets/ground_tileset.tres`, with the route kerbs' twins `GroundTiles` adds), for which sources there are,
## and the recipe that composes their pictures (`assets/ground_layers.json`), for the floor each lies on and the
## side its line is turned to. On tiles of 32 px a source laid as the wrong kind looks right, so nothing on the
## screen shows a row forgotten or turned until the streets' tiles change size.
##
## A source with no row is an engine error where it is laid (`SceneryRegion.lay()`), which fails any run of the
## suite, so the error itself is not provoked here.

const AUTHORED_GROUND: TileSet = preload("res://assets/ground_tileset.tres")
## The side a component's line is on for each turn the recipe gives it: drawn on the north side, turned clockwise.
const SIDE_OF_TURN := {0: Vector2i.UP, 90: Vector2i.RIGHT, 180: Vector2i.DOWN, 270: Vector2i.LEFT}
## The zebra's stripes cover their whole tile, so they are a floor although they are a turned component.
const ZEBRA := "crosswalk"

func run(t: TestRunner) -> void:
	_test_every_source_of_the_ground_has_a_row(t)
	_test_a_line_lies_on_the_side_its_picture_has_it(t)
	_test_every_source_lies_on_the_floor_its_picture_is_composed_over(t)
	_test_a_whole_center_line_is_two_halves_that_meet(t)

## Every source a tile can be given: the authored ones, the kerbs' twins and the center lines that have no
## picture of their own. Water is not laid by a region (`SceneryWater`).
func _sources() -> Array[int]:
	var sources: Array[int] = []
	for index in AUTHORED_GROUND.get_source_count():
		sources.append(AUTHORED_GROUND.get_source_id(index))
	sources.assign(sources + GroundTiles.ROUTE_KERB_TWIN.values() + _middles())
	return sources

func _middles() -> Array[int]:
	return [GroundTiles.ROAD_MIDDLE_UP, GroundTiles.ROAD_MIDDLE_ACROSS, GroundTiles.ROAD_MAIN_MIDDLE_UP,
			GroundTiles.ROAD_MAIN_MIDDLE_ACROSS]

func _test_every_source_of_the_ground_has_a_row(t: TestRunner) -> void:
	var missing: Array[int] = []
	for source in _sources():
		if not GroundPieces.has_row(source):
			missing.append(source)
	t.check(_sources().size() > AUTHORED_GROUND.get_source_count(), "there are sources to ask for")
	t.check(missing.is_empty(), "every ground source has a row saying how it is laid (missing: %s)" % [missing])

func _test_a_line_lies_on_the_side_its_picture_has_it(t: TestRunner) -> void:
	var layers: Dictionary = GroundRecipe.new().manifest().get("source_layers", {})
	var lines := 0
	for key: String in layers:
		var source := int(key)
		var layer: Dictionary = (layers[key] as Array)[0]
		if layer.component == ZEBRA:
			t.check(GroundPieces.kind_of(source) == GroundPieces.Kind.FLOOR,
					"the zebra %d, whose stripes cover its tile, is laid as a floor" % source)
			continue
		lines += 1
		var side: Vector2i = SIDE_OF_TURN[int(layer.rotation_degrees)]
		t.check(GroundPieces.kind_of(source) == GroundPieces.Kind.EDGE and GroundPieces.line_side(source) == side,
				"source %d is an edge with its line on the side its %s is turned to (%s)"
				% [source, layer.component, side])
	t.check(lines > 0, "there were lines to ask for (%d)" % lines)
	for kerb: int in GroundTiles.ROUTE_KERB_TWIN:
		var twin := GroundTiles.route_twin_of(kerb)
		t.check(GroundPieces.kind_of(twin) == GroundPieces.Kind.EDGE
				and GroundPieces.line_side(twin) == GroundPieces.line_side(kerb)
				and GroundPieces.floor_under(twin) == GroundPieces.floor_under(kerb),
				"the tinted twin %d lies as the kerb %d it tints" % [twin, kerb])

## The recipe names the base picture each composed source is drawn over, so a source and the floor its row
## names share one base; a crack and the grass, whose picture is one tile's own, are marks.
func _test_every_source_lies_on_the_floor_its_picture_is_composed_over(t: TestRunner) -> void:
	var manifest := GroundRecipe.new().manifest()
	var bases: Dictionary = manifest.get("source_bases", {})
	var cracks: Dictionary = manifest.get("source_damage_types", {})
	var asked := 0
	for key: String in bases:
		var source := int(key)
		if cracks.has(key) or source in [GroundTiles.GRASS, GroundTiles.FOREST]:
			t.check(GroundPieces.kind_of(source) == GroundPieces.Kind.MARK,
					"source %d, a picture of one tile's own, is laid as a mark" % source)
		if GroundPieces.kind_of(source) == GroundPieces.Kind.FLOOR:
			continue
		asked += 1
		var under := GroundPieces.floor_under(source)
		t.check(bases.get(str(under)) == bases[key],
				"source %d lies on a floor of its own base, %s (%d)" % [source, bases[key], under])
	t.check(asked > 0, "there were floors to ask for (%d)" % asked)

## The half west or north of the middle has its line on its east or south side and the other half the opposite,
## and both are halves of a line on one road.
func _test_a_whole_center_line_is_two_halves_that_meet(t: TestRunner) -> void:
	for middle in _middles():
		t.check(GroundPieces.kind_of(middle) == GroundPieces.Kind.MIDDLE, "%d is laid as a whole line" % middle)
		var halves := GroundPieces.halves_of(middle)
		var side := GroundPieces.line_side(halves[0])
		t.check(side.x + side.y > 0 and GroundPieces.line_side(halves[1]) == -side,
				"the two halves of %d meet on the middle (%s, %s)" % [middle, side, GroundPieces.line_side(halves[1])])
		t.check(GroundPieces.floor_under(halves[0]) == GroundPieces.floor_under(halves[1]),
				"and lie on one road")
	t.check(GroundPieces.line_side(GroundPieces.halves_of(GroundTiles.ROAD_MIDDLE_UP)[0]) == Vector2i.RIGHT
			and GroundPieces.line_side(GroundPieces.halves_of(GroundTiles.ROAD_MAIN_MIDDLE_UP)[0]) == Vector2i.RIGHT
			and GroundPieces.line_side(GroundPieces.halves_of(GroundTiles.ROAD_MIDDLE_ACROSS)[0]) == Vector2i.DOWN
			and GroundPieces.line_side(GroundPieces.halves_of(GroundTiles.ROAD_MAIN_MIDDLE_ACROSS)[0]) == Vector2i.DOWN,
			"a road running up has its line up the screen and one running across has it across")
	t.check(GroundPieces.floor_under(GroundPieces.halves_of(GroundTiles.ROAD_MIDDLE_UP)[0]) == GroundTiles.ROAD
			and GroundPieces.floor_under(GroundPieces.halves_of(GroundTiles.ROAD_MAIN_MIDDLE_UP)[0]) == GroundTiles.ROAD_MAIN
			and GroundPieces.floor_under(GroundPieces.halves_of(GroundTiles.ROAD_MIDDLE_ACROSS)[0]) == GroundTiles.ROAD
			and GroundPieces.floor_under(GroundPieces.halves_of(GroundTiles.ROAD_MAIN_MIDDLE_ACROSS)[0]) == GroundTiles.ROAD_MAIN,
			"and the main road's are on its own asphalt")
