extends RefCounted
## Prints every thing that stands in the parks of thirty cities (`ParkFurniture`), one line each, so that a change to what is kept
## free there can be shown to move this much and no more: run on both sides of the change, and `diff` the `WM` lines.
##
##     tools/test.sh probes/pebbly_raven_what_moved.gd
##
## Not a suite: it prints rather than asserts.

const CITIES := 30

func run(t: TestRunner) -> void:
	for number in CITIES:
		var map := CityGenerator.generate(1000 + number * 7919, Lattices.game())
		for block: Vector2i in map.blocks_with_layouts():
			if map.tile_at(map.lot_rect(block).position) != GameEnums.TileType.PARK:
				continue
			var things := map.park_furniture(block)
			var size := "large" if map.layout_of(block).playground_rect().size.x > 3 else "small"
			var found := PackedStringArray()
			for bench in things.benches():
				found.append("bench %s %s" % [bench.at(), bench.way()])
			for thing in things.others():
				found.append("%s %s" % [thing.thing(), thing.at()])
			for tree in things.trees():
				found.append("tree %s %s" % [tree.at(), tree.thing()])
			for one in found:
				print("WM %d %s %s %s" % [number, block, size, one])
	t.check(true, "printed")
