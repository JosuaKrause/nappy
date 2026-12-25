extends RefCounted
## `PlacementPictures`, the boxes of the pictures a day's placement asks about, on a hand-drawn map of streets
## (`StreetMap.full()`) with plans built as a day builds them: a parked vehicle on a street running up covers the man
## who stands just above it, which is what the player sees; somebody at a filled sidewalk is only part of the place;
## and whoever walks is not meant. **A real plan builder is used**, since where a vehicle stands and which way it
## heads is what its box is read off. **The catalogue is read whole** for what each standing row draws, since a row
## whose people nobody named would be left out of the rule with nothing to say so.

## The looks of standing rows that draw nobody: things, fire, smoke, holes and animals.
const NOBODY: Array[EventDef.Look] = [EventDef.Look.BURNT_SHELL, EventDef.Look.LOUDSPEAKER_MAST,
		EventDef.Look.CHECKPOINT_GATE, EventDef.Look.BARRICADE, EventDef.Look.FALLEN_TREE, EventDef.Look.BURST_MAIN,
		EventDef.Look.COLLAPSED_FRONTAGE, EventDef.Look.WORKS_FENCE, EventDef.Look.EXPLOSION,
		EventDef.Look.LANE_CRATER, EventDef.Look.IMPACT_CRATER, EventDef.Look.STEAM, EventDef.Look.SQUIRRELS,
		EventDef.Look.BIRDS, EventDef.Look.BURNING_BUILDING]
## The looks that draw somebody the day does not judge: the guard at a checkpoint's hut, a region door's guard, and
## whoever is giving chase.
const NOT_JUDGED: Array[EventDef.Look] = [EventDef.Look.CHECKPOINT_HUT, EventDef.Look.DOOR_GUARD,
		EventDef.Look.ROBBER_GIVING_CHASE, EventDef.Look.VAN_GUARD_GIVING_CHASE,
		EventDef.Look.POLICEMAN_GIVING_CHASE, EventDef.Look.GUARDSMAN_GIVING_CHASE]

var _map := StreetMap.full()
var _pictures := PlacementPictures.new()
var _rng := RandomNumberGenerator.new()

func run(t: TestRunner) -> void:
	_test_every_standing_rows_look_is_known(t)
	_test_the_boxes_of_plans_built_as_a_day_builds_them(t)

## **Every row of the catalogue that stands where it is put has its picture's people known**: judged
## (`PlacementPictures.WITH_SOMEBODY`, `WITH_GUARDS`, a filled sidewalk's own), a vehicle, or named here as drawing
## nobody or as not judged. A new row with a new look fails here until it is one of them, and a look whose figure is
## drawn from a model cannot be named as drawing nobody.
func _test_every_standing_rows_look_is_known(t: TestRunner) -> void:
	var unknown: Array[String] = []
	var modelled_nobody: Array[String] = []
	for def in CatalogueRows.every():
		var look := def.look().picture()
		if def.moves() or look == EventDef.Look.NONE or look == EventDef.Look.CAR_ACCIDENT \
				or not def.body().vehicles().is_empty() or def.body().fills_as() != &"":
			continue
		var named := "%s (%s)" % [def.id(), EventDef.Look.find_key(look)]
		if look in NOBODY and not EventPictures.modelled(look).is_empty():
			modelled_nobody.append(named)
		if not (look in PlacementPictures.WITH_SOMEBODY or look in PlacementPictures.WITH_GUARDS
				or look in NOBODY or look in NOT_JUDGED):
			unknown.append(named)
	t.check(unknown.is_empty(), "every standing row's look is known to have somebody or nobody (%s)" % [unknown])
	t.check(modelled_nobody.is_empty(), "no look with a modelled figure is taken for nobody (%s)"
			% [modelled_nobody])

func _test_the_boxes_of_plans_built_as_a_day_builds_them(t: TestRunner) -> void:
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
	# What a judge reads first: every person's box lies in the box the plan says its people are in.
	var outside: Array[String] = []
	for def in CatalogueRows.every():
		var plan := GamePlanBuilder.over(_map).build(def, tile, _rng)
		if plan == null:
			continue
		var reach := _pictures.people_reach(plan, _map)
		for person in _pictures.people_of(plan, _map):
			if not reach.encloses(person.box()):
				outside.append(def.id())
	t.check(outside.is_empty(), "no row's person is drawn outside the box it says (%s)" % [outside])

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
