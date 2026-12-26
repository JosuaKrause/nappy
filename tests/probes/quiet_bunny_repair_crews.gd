extends RefCounted
## Measurement probe for the repair van's three crews: **how many repair vans the dawn places, and which crew each
## is**. Not a suite: it prints rather than asserting, so it lives here under `tests/probes/`, where the runner never
## discovers it, and runs only by name:
##
##     tools/test.sh probes/quiet_bunny_repair_crews.gd
##
## Every day the row may stand, or the days of `DAYS` (a list with commas), on `CITIES` cities planned as the placement probes plan them (`PlacementProbeDay`).
## Prints `VANS day count {vehicle: count}` for each day, `ALL count {vehicle: count}` over them all, and `PLACES` with
## a hash of every van's place in order, which two revisions compare to see that neither moves a van.

const CITIES := 20
const ROW := "repair_van"

func run(t: TestRunner) -> void:
	var all: Dictionary[StringName, int] = {}
	var total := 0
	var places: Array[Vector2i] = []
	for day in _days():
		var of_the_day: Dictionary[StringName, int] = {}
		var count := 0
		for i in CITIES:
			var the_day := PlacementProbeDay.prepared(day, i, "quiet_bunny_repair_crews", t)
			for plan in the_day.placements():
				if plan.row_id() != ROW or not plan.is_placed():
					continue
				count += 1
				places.append(Vector2i(plan.placed_at().round()))
				var vehicle: StringName = plan.row().body().vehicles()[0]
				of_the_day[vehicle] = int(of_the_day.get(vehicle, 0)) + 1
				all[vehicle] = int(all.get(vehicle, 0)) + 1
			the_day.city.free()
		total += count
		print("VANS %d %d %s" % [day, count, of_the_day])
	print("ALL %d %s" % [total, all])
	print("PLACES %d" % hash(places))
	t.check(total > 0, "the probe saw repair vans (%d)" % total)

func _days() -> Array[int]:
	var found: Array[int] = []
	for word in OS.get_environment("DAYS").split(",", false):
		found.append(word.to_int())
	if found.is_empty():
		found.assign(range(2, 15))
	return found
