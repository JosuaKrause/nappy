extends RefCounted
## Prints what stands in the parks of twenty cities (`ParkFurniture`): how often each middle is there and how often it was
## asked for with no room, the benches, trash cans, beds and lamps of a park, and every pair of solid things nearer than her
## way (`ParkLayout.HER_WAY`), a trash can and its own bench left out.
##
## Run with `tools/test.sh probes/minty_ibis_what_stands.gd`.

const CITIES := 20

func run(t: TestRunner) -> void:
	var middles := {}
	var counts := {}
	var parks := 0
	var close := 0
	var lamps := {}
	for number in CITIES:
		var map := CityGenerator.generate(4000 + number, StreetLattice.new(CitySizes.of_the_game()))
		for block: Vector2i in map.blocks_with_layouts():
			if map.tile_at(map.lot_rect(block).position) != GameEnums.TileType.PARK:
				continue
			parks += 1
			var layout := map.park_layout(block)
			var things := map.park_furniture(block)
			var size := "large" if layout.lawn().size.x > 500.0 and layout.lawn().size.y > 500.0 else "small"
			var named := "%s %s in %s" % [size, layout.middle(), layout.paths().place()]
			middles[named] = int(middles.get(named, 0)) + 1
			var here := {"bench": things.benches().size(), "tree": things.trees().size()}
			for thing in things.others():
				here[thing.thing()] = int(here.get(thing.thing(), 0)) + 1
			for kind: String in here:
				var by := "%s %s" % [size, kind]
				counts[by] = int(counts.get(by, 0)) + int(here[kind])
			var lit := "%s %d of %d" % [size, here.get(&"park_lamp", 0), layout.paths().runs().size()]
			lamps[lit] = int(lamps.get(lit, 0)) + 1
			var solids := things.solids()
			for one in solids.size():
				for other in one:
					var bin := solids[one].thing() == ParkFurniture.BIN
					if solids[one].foot().grow(ParkLayout.HER_WAY).intersects(solids[other].foot()):
						close += int(not bin)
	print("[what stands] %d parks, %d pairs too near\n  %s\n  %s\n  parks by lamps of ways in: %s" % [parks, close, middles, counts, lamps])
	t.check(close == 0, "her way is free between every two solid things")
