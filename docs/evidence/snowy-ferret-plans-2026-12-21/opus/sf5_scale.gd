extends RefCounted
## snowy-ferret, Opus probe 5: with the one rule on, what a pass costs near and from the far sidewalk of each kind of
## street when a row's noise radii are 1.25, 1.4 and 1.55 of today's and the bar falls 5.1 a second, its peak 0.85.
const P1 := preload("res://tests/probes/sf1_passes.gd")
func run(t: TestRunner) -> void:
	var p := P1.new()
	UnshortenedGround.use(0.643, 0.643)
	for id: String in ["homeless_yeller", "loudspeaker", "curfew_announce", "busker"]:
		var def := Shipped.rows().by_id(id)
		for s: float in [1.0, 1.25, 1.4, 1.55]:
			var d := def.redraft()
			var peak := def.peak() * (1.0 if s == 1.0 else 0.85)
			var spec := FieldSpec.of(peak, def.core_within() * s, def.heard_within() * s)
			if def.pulses_every() > 0.0:
				spec = spec.pulsing_every(def.pulses_every())
			d.field(spec)
			var row := d.build()
			var out: Array[Vector2] = []
			for vertical: bool in [false, true]:
				out.append(p._pass(row, vertical, 20.0))
				out.append(p._pass(row, vertical, 208.0 if vertical else 168.0))
			var fall := 0.0 if s == 1.0 else Tuning.EXCITEMENT_DECAY_WALKING - 5.1
			print("SF5 %-16s x%.2f across near %5.1f far %5.1f | up near %5.1f far %5.1f | heard %.0f px sideways, %.0f up the screen"
					% [id, s, out[0].x + fall * out[0].y, out[1].x + fall * out[1].y, out[2].x + fall * out[2].y,
					out[3].x + fall * out[3].y, row.heard_within(), row.heard_within() * 0.643])
	UnshortenedGround.use(1.0, 1.0)
	t.check(true, "ran")
