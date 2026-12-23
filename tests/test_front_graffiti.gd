extends RefCounted
## What a `Building`'s front draws of the resistance's tags it is handed (`Building.hand_over_graffiti()`): each on
## what is behind its place, the bricks, a boarded shop's boards or an open shop's glass, and once more on the sheet
## it lies over; the tags beneath the sheets before them and the rest after; none on a burnt front. And of a place it is told is
## pasted two sheets high, the second sheet.
##
## **The front draws through a drawer that records** (`tests/recording_front_drawer.gd`, handed in
## by `FrontReads`, as the city hands the real one): one record holds the order of everything the front drew. Which
## tag stands where, and whether over or beneath, is the poster walls' (`tests/test_posters.gd`), and where a place
## for a sheet is, the front's (`tests/test_front_grid_readers.gd`); this holds only how a front draws what it was
## handed.

const FrontReads := preload("res://tests/front_reads.gd")
const SheetsInTheRecord := preload("res://tests/sheets_in_the_record.gd")
const UI := preload("res://tests/ui_screens.gd")

const COLUMNS := 14
const AT := Vector2(0.0, 256.0)

func run(t: TestRunner) -> void:
	await _test_a_front_draws_its_tags_round_its_sheets(t)
	await _test_a_shop_takes_a_tag_on_what_it_shows(t)

## A house of two floors in `district`, wide enough for signs in three gaps, watched, in the tree.
func _front(t: TestRunner, district: GameEnums.BlockPurpose) -> Building:
	var building := FrontReads.new_building()
	building.position = AT
	building.stand_on(Rect2i(), Vector2(COLUMNS, 7) * Building.TILE, 0, district, 4.0 * Building.TILE)
	t.add_child(building)
	return building

## The tile columns of `building`'s places on `ground` that take a sign, from the west.
static func _columns_for_signs(building: Building, ground: CityKit.Ground) -> Array[int]:
	var found: Array[int] = []
	for place in building.sheet_places():
		if place.takes_a_sign() and place.ground() == ground:
			found.append(place.column())
	return found

## What `building` pasted and sprayed when last drawn, in order, by the pictures' names.
static func _names(building: Building) -> Array[String]:
	var names: Array[String] = []
	for entry in SheetsInTheRecord.drawn(building):
		var picture: StringName = entry.picture
		if SheetsInTheRecord.is_a_sheet(picture) or SheetsInTheRecord.is_a_tag(picture):
			names.append(String(picture).get_file())
	return names

## A sheet of `kind` as the walls hand it over.
static func _sheet(kind: PosterArt.Kind) -> Dictionary:
	var walls := PosterState.new()
	walls.paste(Vector2i.ZERO, kind, false, 1)
	return walls.sheet_at(Vector2i.ZERO)

func _test_a_front_draws_its_tags_round_its_sheets(t: TestRunner) -> void:
	var building := _front(t, GameEnums.BlockPurpose.RESIDENTIAL)
	var cols := _columns_for_signs(building, CityKit.Ground.WALL)
	t.check(cols.size() >= 3, "the front has bricks for three signs (%s)" % [cols])
	if cols.size() < 3:
		building.free()
		return
	building.hand_over_posters({cols[0]: _sheet(PosterArt.Kind.RULES), cols[1]: _sheet(PosterArt.Kind.LEADER)}, false, {})
	building.hand_over_graffiti({cols[1]: GraffitiLook.of(GraffitiLook.Sign.TWO_BIRDS, 1),
			cols[2]: GraffitiLook.of(GraffitiLook.Sign.CLOSED_EYE, 2, 2.0)},
			{cols[0]: GraffitiLook.of(GraffitiLook.Sign.SPROUT, 0, -2.0)})
	await UI.frames(t, 2)
	t.check(_names(building) == ["sign_sprout_0_wall", "poster_rules", "poster_leader", "sign_two_birds_1_wall",
			"sign_two_birds_1_paper", "sign_closed_eye_2_wall"],
			"the tag beneath, the sheets, the one over its sheet on wall and paper, the one on bare wall (%s)"
			% [_names(building)])
	building.hand_over_graffiti({}, {})
	var torn := _sheet(PosterArt.Kind.RULES)
	torn["tear"] = 1
	building.hand_over_posters({cols[0]: torn, cols[1]: _sheet(PosterArt.Kind.LEADER)}, false, {cols[0]: true})
	await UI.frames(t, 2)
	t.check(_names(building) == ["poster_rules_torn_b", "poster_rules", "poster_leader"],
			"two sheets high, the lower one is torn and the one over it whole (%s)" % [_names(building)])
	building.show_condition(Building.Condition.BURNT)
	await UI.frames(t, 2)
	t.check(_names(building).is_empty(), "a burnt front draws neither (%s)" % [_names(building)])
	building.free()

## An open shop's glass holds no paint: the small sprout goes on the sheet before it, whatever the tag's sign, and
## with no sheet there is nothing. Boarded up, the shop has the tag's own sign on its boards, at the same column.
func _test_a_shop_takes_a_tag_on_what_it_shows(t: TestRunner) -> void:
	var building := _front(t, GameEnums.BlockPurpose.COMMERCIAL)
	var glass := _columns_for_signs(building, CityKit.Ground.GLASS)
	t.check(not glass.is_empty(), "the front has an open shop to spray")
	if glass.is_empty():
		building.free()
		return
	var tag := {glass[0]: GraffitiLook.of(GraffitiLook.Sign.CLOSED_EYE, 3)}
	building.hand_over_graffiti(tag, {})
	await UI.frames(t, 2)
	t.check(_names(building).is_empty(), "nothing is painted on bare glass (%s)" % [_names(building)])
	building.hand_over_posters({glass[0]: _sheet(PosterArt.Kind.RULES)}, false, {})
	await UI.frames(t, 2)
	t.check(_names(building) == ["poster_rules", "sign_small_sprout_3_paper"],
			"the small sprout is on the sheet before the glass (%s)" % [_names(building)])
	building.hand_over_posters({}, false, {})
	building.show_condition(Building.Condition.BOARDED)
	await UI.frames(t, 2)
	t.check(_names(building) == ["sign_closed_eye_3_boards"], "boarded up, its sign is on the boards (%s)" % [_names(building)])
	building.free()
