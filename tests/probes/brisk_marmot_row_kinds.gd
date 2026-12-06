extends RefCounted
## Measurement probe for the design brisk-marmot's section 11.3 and balance's "rows that take over the dawn's marbles":
## which catalogue rows end the day or pursue her as they stand cold, one `ROW_KIND id ends pursues` line per row, so a
## per-row count of placements (`placement_rows.gd`'s `RV` lines) can be read as the share of a day's placements that end
## the day or pursue. Not a suite: it prints rather than asserting, so it lives under `tests/probes/` and runs only by
## name:
##
##     tools/test.sh probes/brisk_marmot_row_kinds.gd      (prints ROW_KIND lines)

func run(t: TestRunner) -> void:
	var printed := {}
	# The rows the game offers a day, as it asks for them (`available_on()`), every day of the calendar.
	var defs: Array[EventDef] = []
	for day in range(1, 15):
		defs.append_array(Shipped.rows().available_on(day))
	# And the two rows a day places that no day offers, the mast the resistance stands and the curfew's.
	for id: String in ["loudspeaker", "curfew_announce"]:
		defs.append(Shipped.rows().by_id(id))
	for def: EventDef in defs:
		if not printed.has(def.id()):
			printed[def.id()] = true
			print("ROW_KIND %s %d %d" % [def.id(), 1 if def.ends_the_day() else 0, 1 if def.pursues() else 0])
	t.check(not printed.is_empty(), "the calendar offers rows")
