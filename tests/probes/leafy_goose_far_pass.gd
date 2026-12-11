class_name LeafyGooseFarPass
extends RefCounted
## What the far-sidewalk pass test (`FarSidewalk.pass_net_beside()`) reads against what a real pass nets
## (`M174Pass.pass_net_averaged()`, the simulation the cost table prices with): for each row that declares crossing,
## at lateral offsets from its centre out to the far sidewalk's farthest lane, the probe's net awake and asleep and the
## test's closed form (the row's field at each point of the lane, averaged over a beat, less the walking decay, summed
## over the lane inside its reach, a `FarSidewalk.PASS_STEP` at a time at `Tuning.WALK_SPEED`). Prints; asserts nothing
## but that it ran. Run by name:
##
##     tools/test.sh probes/leafy_goose_far_pass.gd

const OFFSETS: Array[float] = [0.0, 40.0, 80.0, 120.0, 128.0, 144.0, 160.0, 176.0]
const ROWS: Array[String] = ["homeless_yeller", "dog_walker", "cafe_tables", "busker", "market_stall", "leaf_blower",
		"ice_cream_van"]

func run(t: TestRunner) -> void:
	for id in ROWS:
		var def := Shipped.rows().by_id(id)
		var cells: Array[String] = []
		for offset in OFFSETS:
			cells.append("%.0fpx: probe %.1f / asleep %.1f / test %.1f" % [offset,
					M174Pass.pass_net_averaged(def, offset, Tuning.EXCITEMENT_DECAY_WALKING, 1.0),
					M174Pass.pass_net_averaged(def, offset, Tuning.EXCITEMENT_DECAY_WALKING, Baby.SLEEPING_SENSITIVITY),
					_closed_form(def, offset)])
		print("FAR_PASS %s | %s" % [id, " | ".join(cells)])
	t.check(true, "far pass probe ran")

## The test's own sum, on the row's field kernel with the thing held at the origin.
func _closed_form(def: EventDef, offset: float) -> float:
	var mean := EventInstance.PULSE_MEAN if def.pulses_every() > 0.0 else 1.0
	var net := 0.0
	var x := -def.heard_within()
	while x <= def.heard_within():
		var field := def.emission_at_distance(Vector2(offset, x).length(), def.peak())
		if field > 0.0:
			net += (field * mean - Tuning.EXCITEMENT_DECAY_WALKING) * FarSidewalk.PASS_STEP / Tuning.WALK_SPEED
		x += FarSidewalk.PASS_STEP
	return net
