extends RefCounted
## What a `Building`'s front draws of the resistance's tags it is handed
## (`Building.hand_over_graffiti()`): each tag two paints of its sign, the outline and then the fill,
## in its pair's colors at its cell moved by its shift; the tags beneath the sheets before them and
## the rest after, all before the door and the fire escape that stand out from the wall; none on a
## burnt front.
##
## **The front draws through a drawer that records** (`tests/recording_front_drawer.gd`, handed in
## by `FrontReads`, as the city hands the real one), **and its sheets through a poster art that
## writes into the same record** (`tests/sheets_in_the_record.gd`, handed in by
## `Building.use_poster_art()`, as the poster walls hand the real one), since a sheet is not painted
## through the front drawer: one record holds the order of everything the front drew. Which tag
## stands where, and whether over or beneath, is the poster walls' (`tests/test_posters.gd`); this
## holds only how a front draws what it was handed.

const FrontReads := preload("res://tests/front_reads.gd")
const SheetsInTheRecord := preload("res://tests/sheets_in_the_record.gd")
const UI := preload("res://tests/ui_screens.gd")

## The front: a residential building eight columns wide, five rows of wall, whose own rolls stand
## its door in column 5 and a fire escape in column 3, leaving columns 0 to 2, 4, 6 and 7 blank.
const COLUMNS := 8
const AT := Vector2(0.0, 256.0)

func run(t: TestRunner) -> void:
	await _test_a_front_draws_its_tags_round_its_sheets(t)

## Where `building` draws the tag `tag` in column `col`: the cell's top-left corner, rows counted
## north from the ground line, moved by `Building.GRAFFITI_ON_WALL` and the tag's shift.
static func _corner(building: Building, col: int, tag: GraffitiLook) -> Vector2:
	return Vector2(-building.columns() * Building.TILE * 0.5 + col * Building.TILE, -Building.TILE) \
			+ Building.GRAFFITI_ON_WALL + Vector2(tag.shift(), 0.0)

## Whether `drawn` holds `tag`'s two paints in column `col`, the outline then the fill, each in its
## color at its corner, one right after the other; the index of the outline's paint, or -1.
static func _paints_of(drawn: Array[Dictionary], building: Building, col: int, tag: GraffitiLook) -> int:
	var layers: Array = Building.GRAFFITI_LAYERS[tag.which_sign()]
	var corner := _corner(building, col, tag)
	for i in drawn.size() - 1:
		var outline: Dictionary = drawn[i]
		var fill: Dictionary = drawn[i + 1]
		if outline.picture == layers[0] and outline.at == corner and outline.colour == tag.outline() \
				and fill.picture == layers[1] and fill.at == corner and fill.colour == tag.fill():
			return i
	return -1

## **A front draws a tag as two paints round its sheets, before what stands out from its wall, and
## a burnt front draws none.** A tag beneath a sheet in column 1, one over a sheet in column 2 and one
## on bare wall in column 6, each a different sign and pair with its own shift: each is its outline
## and then its fill, in its colors, at its cell's corner moved by its shift; the one beneath is drawn
## before every sheet and the two over after every sheet; and all six paints come before the door and
## the fire escape. Burnt, the front paints no tag at all.
func _test_a_front_draws_its_tags_round_its_sheets(t: TestRunner) -> void:
	var building := FrontReads.new_building()
	building.position = AT
	building.stand_on(Rect2i(), Vector2(COLUMNS, 7) * Building.TILE, 0,
			GameEnums.BlockPurpose.RESIDENTIAL, 5.0 * Building.TILE)
	SheetsInTheRecord.record_the_sheets_of(building)
	t.add_child(building)
	var walls := PosterState.new()
	walls.paste(Vector2i(1, 0), PosterArt.Kind.RULES, false, 1)
	walls.paste(Vector2i(2, 0), PosterArt.Kind.LEADER, false, 1)
	building.hand_over_posters({1: walls.sheet_at(Vector2i(1, 0)), 2: walls.sheet_at(Vector2i(2, 0))},
			false)
	var beneath := GraffitiLook.of(GraffitiLook.Sign.SPROUT, 0, -5.0)
	var over := GraffitiLook.of(GraffitiLook.Sign.TWO_BIRDS, 1, 3.0)
	var bare := GraffitiLook.of(GraffitiLook.Sign.CLOSED_EYE, 2, 6.0)
	building.hand_over_graffiti({2: over, 6: bare}, {1: beneath})
	await UI.frames(t, 2)
	var reads := FrontReads.look(building)
	t.check(reads.door_col() >= 0 and not reads.escape_cols().is_empty(),
			"the front stands a door and a fire escape (%d, %s)" % [reads.door_col(), reads.escape_cols()])
	var drawn := SheetsInTheRecord.drawn(building)
	var under_at := _paints_of(drawn, building, 1, beneath)
	var over_at := _paints_of(drawn, building, 2, over)
	var bare_at := _paints_of(drawn, building, 6, bare)
	t.check(under_at >= 0 and over_at >= 0 and bare_at >= 0,
			"each tag is its outline then its fill, in its colors, at its cell moved by its shift (%d, %d, %d)"
			% [under_at, over_at, bare_at])
	var sheets: Array[int] = []
	var first_standing := drawn.size()
	var tags: Array[int] = []
	for i in drawn.size():
		var entry: Dictionary = drawn[i]
		if entry.picture == SheetsInTheRecord.SHEET:
			sheets.append(i)
		elif SheetsInTheRecord.is_a_tag(entry.picture):
			tags.append(i)
		if entry.standing and first_standing == drawn.size():
			first_standing = i
	t.check(sheets.size() == 2 and under_at < sheets[0] and over_at > sheets[-1] and bare_at > sheets[-1],
			"the tag beneath is drawn before the sheets and the tags over after them (%s; %d, %d, %d)"
			% [sheets, under_at, over_at, bare_at])
	t.check(tags.size() == 6 and tags[-1] < first_standing,
			"every paint of a tag comes before the door and the fire escape (%s, %d)" % [tags, first_standing])
	building.show_condition(Building.Condition.BURNT)
	await UI.frames(t, 2)
	var burnt := SheetsInTheRecord.drawn(building).filter(func(entry: Dictionary) -> bool:
			return SheetsInTheRecord.is_a_tag(entry.picture))
	t.check(burnt.is_empty(), "a burnt front paints no tag (%d paints)" % burnt.size())
	building.free()
