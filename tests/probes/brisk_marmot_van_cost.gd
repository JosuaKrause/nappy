extends RefCounted
## Measurement probe for the design brisk-marmot's "what a van costs" (its section 4.4): the net points a pass lands
## walking at `Tuning.WALK_SPEED` past the unmarked van **driving by** (a van nobody is stopped for, which is
## every van on a street with nobody to take) against a patrol car's pass, awake and asleep, at the offsets of
## `docs/COSTS.md`; and the rate a watcher standing 120 px from the **watched take** pays awake and asleep, from the
## van that stands and from the man who runs, grips and walks the person in. Not a suite: it prints numbers, so
## it lives under `tests/probes/` and runs only by name:
##
##     tools/test.sh probes/brisk_marmot_van_cost.gd      (prints VAN_COST lines)
##
## **The pass** is `M174Pass.pass_net_averaged()`, the simulation `tools/cost-table.sh` prices every row with: a
## real instance moved along a straight route at its own speed, her walking the opposite way, the net being what its
## `source()` lands less the walking decay. The van row is moved without a stop, so this is the drive-by. Each is
## averaged over the row's pulse as the table does. **The bar** (design 4.4): a van that drives by costs her no more
## than twice a patrol car's pass, read two ways and printed as two lines per offset and per sleep state. **The net
## reading** (VAN_COST_BAR_NET), the one `docs/COSTS.md` prices a pass in and so the one "costs her" names: the van's
## net against twice the patrol's, where the patrol's net is above zero; where it is zero or below, the patrol's pass
## costs her nothing and twice nothing is nothing, so the van's net is printed beside it and the bar is stated as not
## defined there (asleep, and 120 px awake). **The gross reading** (VAN_COST_BAR), what the pass lands before the walking
## decay (the same pass with a decay of 0), which has no sign to lose.
##
## **The watched take** is the net rate a second at a fixed distance, as the table's "walking at a fixed distance"
## columns price a row (`EventDef.emission_at()`, pulse-averaged, times the sleeping sensitivity, less the walking
## decay), for the van that stands and the man, at 120 px. The take as a whole, summed from the stop to the grab, is
## `brisk_marmot_passers_by.gd`'s.

const WATCH_DISTANCE := 120.0
const ROWS: Array[String] = ["police_patrol", "abduction"]

func run(t: TestRunner) -> void:
	var rows := Shipped.rows()
	var defs := {"police_patrol": rows.by_id("police_patrol"), "abduction": rows.by_id("abduction"),
			"escape_van": rows.escape_van()}
	var passes := {}
	var nets := {}
	for name: String in defs:
		var def: EventDef = defs[name]
		for asleep: bool in [false, true]:
			var sensitivity := Baby.SLEEPING_SENSITIVITY if asleep else 1.0
			var line: Array[float] = []
			var landed: Array[float] = []
			for offset: float in M174Pass.OFFSETS:
				line.append(M174Pass.pass_net_averaged(def, offset, Tuning.EXCITEMENT_DECAY_WALKING, sensitivity))
				landed.append(M174Pass.pass_net_averaged(def, offset, 0.0, sensitivity))
			passes["%s|%s" % [name, "asleep" if asleep else "awake"]] = landed
			nets["%s|%s" % [name, "asleep" if asleep else "awake"]] = line
			print("VAN_COST pass %s, %s, at offsets %s px: net %s, landed before the decay %s (peak %.1f, outer %.0f)" % [name,
					"asleep" if asleep else "awake", M174Pass.OFFSETS, _fixed(line), _fixed(landed), def.peak(),
					def.heard_within()])
	for name: String in ["abduction", "escape_van"]:
		for state: String in ["awake", "asleep"]:
			var van_net: Array = nets["%s|%s" % [name, state]]
			var patrol_net: Array = nets["police_patrol|%s" % state]
			var net_within := 0
			var net_defined := 0
			var net_parts: Array[String] = []
			for i in van_net.size():
				if float(patrol_net[i]) <= 0.0:
					net_parts.append("%.0fpx not defined (van nets %.2f, the patrol's pass nets %.2f)"
							% [M174Pass.OFFSETS[i], float(van_net[i]), float(patrol_net[i])])
					continue
				net_defined += 1
				var net_limit := 2.0 * float(patrol_net[i])
				var net_held: bool = float(van_net[i]) <= net_limit
				net_within += 1 if net_held else 0
				net_parts.append("%.0fpx %s (van nets %.2f against twice the patrol's %.2f)" % [M174Pass.OFFSETS[i],
						"holds" if net_held else "FAILS", float(van_net[i]), net_limit])
			print("VAN_COST_BAR_NET drive-by %s, %s: %d of %d offsets where the patrol's pass nets above zero are within twice it | %s"
					% [name, state, net_within, net_defined, "; ".join(net_parts)])
			var van: Array = passes["%s|%s" % [name, state]]
			var patrol: Array = passes["police_patrol|%s" % state]
			var within := 0
			var parts: Array[String] = []
			for i in van.size():
				var limit := 2.0 * float(patrol[i])
				var held: bool = float(van[i]) <= limit
				within += 1 if held else 0
				parts.append("%.0fpx %s (van lands %.1f against twice the patrol's %.1f)" % [M174Pass.OFFSETS[i],
						"holds" if held else "FAILS", float(van[i]), limit])
			print("VAN_COST_BAR drive-by %s, %s: %d of %d offsets within twice a patrol car's pass | %s"
					% [name, state, within, van.size(), "; ".join(parts)])
	var van_row := rows.by_id("abduction")
	var man := rows.man_out_of(van_row, DaySpec.for_day(10))
	for what: String in ["van", "man"]:
		var def := van_row if what == "van" else man
		for asleep: bool in [false, true]:
			var sensitivity := Baby.SLEEPING_SENSITIVITY if asleep else 1.0
			var base := def.emission_at(Vector2(WATCH_DISTANCE, 0.0))
			if def.pulses_every() > 0.0:
				base *= 0.625
			print("VAN_COST watched take, standing %.0fpx from the %s, %s: lands %.2f a second, net of the walking decay %.2f"
					% [WATCH_DISTANCE, what, "asleep" if asleep else "awake", base * sensitivity,
					base * sensitivity - Tuning.EXCITEMENT_DECAY_WALKING])
	t.check(true, "the probe ran")

func _fixed(values: Array[float]) -> String:
	var parts: Array[String] = []
	for value: float in values:
		parts.append("%.1f" % value)
	return "[" + ", ".join(parts) + "]"
