extends "res://tests/park_cordon_sweep.gd"
## **Probe, not a suite** (`tools/test.sh probes/curly_walrus_last_gaps.gd`): what stands near the last gap of day 12's
## police cordon (`ParkCordon`), on every seed `tests/park_cordon_sweep.gd` sweeps, without playing the cordon out.
##
## For each seed one `GAP` line: the park's size, the gap's place, and for every body near a stretch of it (within 1.5 of
## its reach) how far the point outside the stretch is from the body's middle, the reach of a disc round it, how far it is
## from the ground the body covers and its field's reach. Then a `SUM` line: how many last gaps lie within such a disc, how
## many within `ParkCordon.HER_REACH` of the ground itself or within a field. `LAST_GAPS_TO=120` in front sweeps more seeds. Run it on
## two revisions to compare them.

var _printed: Array[String] = []
var _in_a_disc := 0
var _in_reach := 0
var _in_a_field := 0
var _seeds := 0

func run(t: TestRunner) -> void:
	var seeds: Array[int] = []
	var last := OS.get_environment("LAST_GAPS_TO")
	for seed_value in range(SEEDS_FROM, (int(last) if last != "" else SEEDS_TO) + 1):
		seeds.append(seed_value)
	seeds.append(LARGE_PARK_SEED)
	for seed_value in seeds:
		_printed.clear()
		var m := await measure(t, seed_value)
		if m.is_empty():
			print("GAP seed %d: no swing park" % seed_value)
			continue
		_seeds += 1
		print("GAP seed %d %s at %s: %s" % [seed_value, m.park_size, m.gap_at, "; ".join(_printed)])
	print("SUM %d last gaps: %d within a disc, %d within her reach of the ground, %d within a field" % [_seeds, _in_a_disc,
			_in_reach, _in_a_field])
	t.check(_seeds > 0, "gaps were measured (%d)" % _seeds)

## Overrides park_cordon_sweep._measure_the_day.
func _measure_the_day(city: City, _library: AtlasLibrary, _director: ResistanceDirector,
		happenings: ResistanceHappenings, swing: Vector2) -> Dictionary:
	_look(city, swing)
	happenings.tick(STEP, swing, Vector2.ZERO)
	var cordon := happenings.cordon
	var area := CordonInTheWorld.park_ground(city.map(), CityGenerator.swing_park(city.map()))
	var disc := false
	var ground := false
	var field := false
	for stretch in cordon.gap:
		var point := (stretch.a + stretch.b) * 0.5 + Vector2(stretch.outward) * Tuning.TILE_SIZE
		for plan in RunCity.events(city).walk_events().placed_and_unspent():
			if area.has_point(plan.placed_at()) or not plan.keeps_ground_clear_of_it():
				continue
			var row := plan.row()
			var far := point.distance_to(plan.placed_at())
			var reach := plan.clearance(Tuning.PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS)
			if far >= reach * 1.5:
				continue
			var off := 0.0
			while off < far and not plan.body_ground().is_within(point, off):
				off += 1.0
			disc = disc or far < reach
			ground = ground or off < ParkCordon.HER_REACH
			field = field or (row.has_a_field() and far < row.field_reach())
			_printed.append("%s %.0f of %.0f, ground %.0f, field %.0f" % [row.id(), far, reach, off, row.field_reach()])
	_in_a_disc += 1 if disc else 0
	_in_reach += 1 if ground else 0
	_in_a_field += 1 if field else 0
	return {"park_size": area.size, "gap_at": cordon.last_gap}
