extends RefCounted
## `LookSpec`: which of a look's pictures a thing standing on a tile is drawn in
## (`LookSpec.variant_at()`), the one place that reading is made. How a live event holds the answer
## and which file each picture is is `tests/test_event_views.gd`'s.

## Tiles in a line, enough for a look of three pictures to draw each along them, the length of a
## block's sidewalk.
const TILES := 12
## The most tiles in a row a street may draw one picture on.
const LONGEST_RUN := 4

func run(t: TestRunner) -> void:
	_test_a_look_with_one_picture_is_drawn_in_it_on_every_tile(t)
	_test_a_tile_is_drawn_in_the_same_picture_however_often_it_is_asked(t)
	_test_every_picture_is_drawn_along_a_street_either_way(t)
	_test_a_refinement_keeps_the_count_of_pictures(t)

## A look with one picture answers 0 wherever it stands, the far corners and negative tiles included.
func _test_a_look_with_one_picture_is_drawn_in_it_on_every_tile(t: TestRunner) -> void:
	var look := LookSpec.of(EventDef.Look.DELIVERY_VAN)
	var others := 0
	for tile: Vector2i in [Vector2i(0, 0), Vector2i(7, 3), Vector2i(-5, 12), Vector2i(4000, 4000)]:
		if look.variant_at(tile) != 0:
			others += 1
	t.check(others == 0, "a look with one picture is drawn in it on every tile (%d answer otherwise)" % others)

## The same tile answers the same picture each time, and every answer is one of the look's pictures.
func _test_a_tile_is_drawn_in_the_same_picture_however_often_it_is_asked(t: TestRunner) -> void:
	var look := LookSpec.of(EventDef.Look.REPAIR_VAN).in_variants(3)
	var changed := 0
	var outside := 0
	for x in TILES:
		var tile := Vector2i(40 + x, 17)
		var first := look.variant_at(tile)
		if look.variant_at(tile) != first:
			changed += 1
		if first < 0 or first >= 3:
			outside += 1
	t.check(changed == 0, "a tile is drawn in the same picture however often it is asked (%d changed)" % changed)
	t.check(outside == 0, "every answer is one of the look's three pictures (%d outside)" % outside)

## **Along a block of a street, either way, every picture is drawn and none for long**: four
## north-south streets and four east-west ones, `TILES` tiles each, each drawing all of a look's three
## pictures and none of them on more than `LONGEST_RUN` tiles in a row. The reading spreads
## neighbouring tiles, so a street is never one crew down its length: a reading that changes slowly
## along one axis, as the flock's roll does down a north-south street (`EventFlock._roll()`), holds one
## picture for most of a block there.
func _test_every_picture_is_drawn_along_a_street_either_way(t: TestRunner) -> void:
	var look := LookSpec.of(EventDef.Look.REPAIR_VAN).in_variants(3)
	for across: int in [33, 70, 101, 140]:
		for north_south: bool in [true, false]:
			var seen := {}
			var run := 1
			var longest := 1
			var last := -1
			for i in TILES:
				var tile := Vector2i(across, 60 + i) if north_south else Vector2i(60 + i, across)
				var picture := look.variant_at(tile)
				seen[picture] = true
				run = run + 1 if picture == last else 1
				longest = maxi(longest, run)
				last = picture
			var street := "x = %d" % across if north_south else "y = %d" % across
			t.check(seen.size() == 3, "along %d tiles of the street at %s every picture is drawn (%s)"
					% [TILES, street, seen.keys()])
			t.check(longest <= LONGEST_RUN, "along the street at %s no picture holds more than %d tiles in a row (%d)"
					% [street, LONGEST_RUN, longest])

## A refinement after `in_variants()` keeps the count, and so the reading: along a block of a street the
## refined look draws every picture, each tile the one the look did.
func _test_a_refinement_keeps_the_count_of_pictures(t: TestRunner) -> void:
	var look := LookSpec.of(EventDef.Look.REPAIR_VAN).in_variants(3)
	var refined := look.casting_no_shadow().warning_as(LookSpec.WarningPicture.DOG_ALERT)
	var seen := {}
	var differ := 0
	for i in TILES:
		var tile := Vector2i(60 + i, 70)
		seen[refined.variant_at(tile)] = true
		if refined.variant_at(tile) != look.variant_at(tile):
			differ += 1
	t.check(seen.size() == 3, "a refined look keeps its three pictures (%s)" % [seen.keys()])
	t.check(differ == 0, "a refined look draws each tile in the picture the look did (%d differ)" % differ)
