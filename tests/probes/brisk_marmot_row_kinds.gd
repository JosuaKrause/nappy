extends RefCounted
## Measurement probe for the design brisk-marmot's section 11.3 and balance's "rows that take over the dawn's marbles":
## which catalogue rows end the day or pursue her as they stand cold, one `ROW_KIND id ends pursues` line per row, so a
## per-row count of placements (`placement_rows.gd`'s `RV` lines) can be read as the share of a day's placements that end
## the day or pursue. Not a suite: it prints rather than asserting, so it lives under `tests/probes/` and runs only by
## name:
##
##     tools/test.sh probes/brisk_marmot_row_kinds.gd      (prints ROW_KIND lines)

func run(t: TestRunner) -> void:
	for def: EventDef in Shipped.rows().all():
		print("ROW_KIND %s %d %d" % [def.id(), 1 if def.ends_the_day() else 0, 1 if def.pursues() else 0])
	t.check(true, "the probe ran")
