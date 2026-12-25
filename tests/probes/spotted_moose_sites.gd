extends RefCounted
## **Where every fixture of a city stands, with every kind handed in** (`CityFixtures`, `CityMap.lay_fixtures()`), whether
## or not the game lays it yet: the list a person reads to see where the hydrants, mailboxes, bins and stands will be,
## and the counts beside the numbers of the plan. A measurement and a list, not a test: the rules every place keeps
## are `tests/test_street_spots.gd`'s and `tests/test_street_fixture_plan.gd`'s.
##
##     SITES_CITIES=6 tools/test.sh probes/spotted_moose_sites.gd       (SITES_BLOCK=10x14 for longer blocks)
##
## `COUNT <seed> <kind> <number>` a kind, `SIDES <seed> ...` how the spots come about, `LAY <seed> <ms>` what laying
## costs with the game's kinds and with all; and of the first city alone `TILES <y> <types>`, a letter a tile, `COLS` and
## `ROWS`, where each column and row of tiles starts in px, `PERIOD`, how far apart the streets of each direction lie and a
## block's size, `BLOCKS <x> <y> <purpose>` and `AT <kind> <x> <y> <w> <h>
## <street> <facing>`, the foot of each in px. `docs/evidence/spotted-moose-every-site-2026-12-22/draw.py` draws them.
##
## **Its figures are stale when** `StreetSpots`, `StreetFixturePlan`, `FixtureKinds`, `StreetTrees` or the generator changes.

const SEED := 505050
const LETTERS := "abcdefghijklmnopqrstuvwxyz"

func run(t: TestRunner) -> void:
	var block := OS.get_environment("SITES_BLOCK")
	var lattice := Lattices.asked_for({"block": block}) if block != "" else Lattices.game()
	var cities := maxi(OS.get_environment("SITES_CITIES").to_int(), 1)
	var every: Array[Fixture.Kind] = []
	every.assign(Fixture.Kind.values())
	for i in cities:
		var city := SEED + 13 * i
		var map := CityGenerator.generate(city, lattice)
		var started := Time.get_ticks_usec()
		map.lay_fixtures()
		var by_the_game := Time.get_ticks_usec() - started
		started = Time.get_ticks_usec()
		map.lay_fixtures(every)
		print("LAY %d game %.1f ms every kind %.1f ms" % [city, by_the_game / 1000.0,
				(Time.get_ticks_usec() - started) / 1000.0])
		_count(city, map)
		if i == 0:
			_list(map)
	t.check(true, "printed")

func _count(city: int, map: CityMap) -> void:
	var spots := {}
	var on_a_lesson := 0
	var lessons := {}
	for walk in map.tutorial_ground().walks():
		for key in walk.lesson_street_keys():
			lessons[key] = true
	var said: Array[String] = []
	for kind: Fixture.Kind in Fixture.Kind.values():
		var standing := map.fixtures().of_kind(kind)
		said.append("%s %d" % [Fixture.Kind.find_key(kind), standing.size()])
		for fixture in standing:
			if fixture.body() != null:
				spots[fixture.side().identity()] = true
			if kind == Fixture.Kind.SIDE_LAMP and lessons.has(fixture.street()):
				on_a_lesson += 1
	print("COUNT %d %s" % [city, " | ".join(said)])
	var paper := 0
	var sides := 0
	for segment in map.street_segments():
		for lane in segment.section().curb_lanes():
			var side := StreetSide.new(map.lattice(), segment.key(), lane)
			if map.street_kind_at(side.runs_up(), side.tiles().position) != GameEnums.StreetKind.ORDINARY:
				continue
			sides += 1
			if map.starting_purpose(map.anchor_of(side.block())) in [GameEnums.BlockPurpose.COMMERCIAL,
					GameEnums.BlockPurpose.CIVIC]:
				paper += 1
	print("SIDES %d ordinary %d before shops or civic %d with a spot %d side lamps on a lesson street %d refused tiles %d"
			% [city, sides, paper, spots.size(), on_a_lesson, map.fixtures().refused_tiles().size()])

func _list(map: CityMap) -> void:
	var size := map.size_in_tiles()
	for y in size.y:
		var row := ""
		for x in size.x:
			row += LETTERS[map.tile_at(Vector2i(x, y))]
		print("TILES %d %s" % [y, row])
	var columns: Array[String] = []
	for x in size.x + 1:
		columns.append(str(map.grid().start_of(Vector2i(x, 0)).x))
	var rows: Array[String] = []
	for y in size.y + 1:
		rows.append(str(map.grid().start_of(Vector2i(0, y)).y))
	print("COLS ", ",".join(columns))
	print("ROWS ", ",".join(rows))
	var first := map.grid().rect_of(map.lattice().block_rect(Vector2i.ZERO))
	print("PERIOD %s %s %s %s" % [map.lattice().up().period_px(), map.lattice().across().period_px(), first.size.x,
			first.size.y])
	print("TYPES ", ",".join(GameEnums.TileType.keys()))
	var home := map.grid().rect_of(map.home_tile_rect())
	print("HOME %s %s" % [home.position.x, home.position.y])
	for y in Tuning.CITY_BLOCKS.y:
		for x in Tuning.CITY_BLOCKS.x:
			print("BLOCKS %d %d %s" % [x, y, GameEnums.BlockPurpose.find_key(
					map.starting_purpose(map.anchor_of(Vector2i(x, y))))])
	for kind: Fixture.Kind in Fixture.Kind.values():
		for fixture in map.fixtures().of_kind(kind):
			var foot := fixture.foot() if fixture.foot().has_area() else Rect2(fixture.place() - Vector2(16, 13),
					Vector2(32, 27))
			print("AT %s %.1f %.1f %.1f %.1f %s %s" % [Fixture.Kind.find_key(kind), foot.position.x, foot.position.y,
					foot.size.x, foot.size.y, str(fixture.street()).replace(" ", "") if fixture.is_on_a_street()
					else "crossing", str(fixture.faces()).replace(" ", "")])
