extends RefCounted
## Probe of the design "the shape of a noise's reach" (azure-elk): every row of the catalogue that
## makes a noise, with the numbers the shape's contracts read. Prints, asserts nothing.
##
##     tools/test.sh probes/noise_shape_rows.gd

func run(_t: TestRunner) -> void:
	var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), StreetLattice.of_the_game())
	print("NS id|peak|inner|outer|core_rate|core_reach|pulse|speed|telegraph|minimum|warning_time|ends_day|pursues|waits|mode|warned_first|down_her_line|ambient|grounds|street_w|junction_w|alley_w|open_w|line_reach|field_reach|obstructs|moves|paces|role")
	for def in rows.all():
		if def.peak() <= 0.0:
			continue
		var grounds: Array[String] = []
		for kind in def.ground_kinds():
			grounds.append(str(GameEnums.TileType.keys()[kind]))
		var speed := def.pursuit().speed() if def.pursues() else def.route().speed()
		print("NS %s|%.1f|%.1f|%.1f|%.1f|%.1f|%.1f|%.1f|%.2f|%.2f|%.2f|%s|%s|%s|%d|%s|%s|%s|%s|%.4f|%.4f|%.4f|%.4f|%.1f|%.1f|%.1f|%s|%s|%d" % [
			def.id(), def.peak(), def.core_within(), def.heard_within(), def.core_rate(), def.core_reach(),
			def.pulses_every(), speed, def.telegraphs_for(), def.minimum_telegraph(), def.warning_time(),
			def.ends_the_day(), def.pursues(), def.waits_for_her(), def.spawn_mode_on(0),
			def.warns_before_it_exists(), def.comes_down_her_line(), def.is_ambient(), ",".join(grounds),
			def.weight_on(PlacementGround.Kind.STREET), def.weight_on(PlacementGround.Kind.JUNCTION),
			def.weight_on(PlacementGround.Kind.ALLEY), def.weight_on(PlacementGround.Kind.OPEN),
			def.line_reach(), def.field_reach(), def.obstructs_within(), def.moves(), def.paces_a_beat(),
			EventScheduler.role_for(def)])
