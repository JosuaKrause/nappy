extends RefCounted
## **Which streets every row of the catalogue is fair on**, printed: for each width of a sidewalk and of a road
## (`CitySizes`), the rows the catalogue refuses there (`EventDef.validate()`) one `ROWS_ON` line for each width
## some row is refused on and a closing count (the engine's error beside it says why). What the ranges of `--streets-up` and `--streets-across` are read off. Not a
## suite: it prints rather than asserts.
##
##     tools/test.sh probes/city_sizes_rows.gd

func run(t: TestRunner) -> void:
	var refused_on := 0
	var asked := 0
	for setting: String in ["streets-up", "streets-across"]:
		for sidewalk in range(CitySizes.SIDEWALK_PX.x, CitySizes.SIDEWALK_PX.y + 1, 4):
			for road in range(CitySizes.ROAD_PX.x, CitySizes.ROAD_PX.y + 1, 16):
				var sizes := CitySizes.read({setting: "%d,%d" % [sidewalk, road]})
				if sizes.refusal() != "":
					continue
				asked += 1
				var why := _refusals(StreetLattice.new(sizes))
				refused_on += int(not why.is_empty())
				if not why.is_empty():
					print("ROWS_ON %s %d,%d: %s" % [setting, sidewalk, road, "; ".join(why)])
	print("ROWS_ON %d of %d widths refuse a row" % [refused_on, asked])
	t.check(true, "printed")

func _refusals(lattice: StreetLattice) -> Array[String]:
	var found: Array[String] = []
	for row in CatalogueRows.of(EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)):
		if not row.validate():
			found.append(row.id())
	return found
