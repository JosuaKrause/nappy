extends RefCounted
## snowy-ferret, the Fable planner's probe 3: **which rows' roles turn on the two bounds a loud reach is held
## against, once those bounds are lengths on the ground**. The far lane (`StreetLattice.nearest_far_lane_px()`,
## the nearer pair of sidewalk lanes of the two kinds of street) is 36 px as seen on a street across, 56 on the
## ground, and 40 on a street up; the way across is 150 (233 on the ground) and 188. Prints every row whose loud
## reach (`EventDef.line_reach()`) lies near either. Not a suite; run by name in a scratch checkout:
##
##     tools/test.sh probes/snowy_ferret_roles.gd

const K := UnshortenedGround.UP_THE_SCREEN

func run(t: TestRunner) -> void:
	var lattice := StreetLattice.of_the_game()
	var seen := lattice.nearest_far_lane_px()
	var up := lattice.up().far_lane_px()
	var across := lattice.across().far_lane_px()
	var ground := minf(up, across / K)
	print("\nR1 far lane: street up %.0f px, street across %.0f px seen, %.0f on the ground; the bound today %.0f, on the ground %.0f"
			% [up, across, across / K, seen, ground])
	var between: Array[String] = []
	var near: Array[String] = []
	var loud := 0
	for def in CatalogueRows.every():
		var reach := def.line_reach()
		if reach <= 0.0:
			continue
		loud += 1
		if reach >= seen and reach < ground:
			between.append("%s %.1f" % [def.id(), reach])
		elif reach >= seen - 8.0 and reach < ground + 8.0:
			near.append("%s %.1f" % [def.id(), reach])
	print("R1 rows with a loud reach: %d" % loud)
	print("R1 rows whose loud reach is at or over today's bound and under the ground's (a wall by reach today, not then): %d: %s"
			% [between.size(), ", ".join(between)])
	print("R1 rows within 8 px of either bound: %s" % ", ".join(near))
	var slow: Array[String] = []
	for def in CatalogueRows.every():
		if def.speed() > 0.0 and def.speed() < Tuning.WALK_SPEED and def.line_reach() >= 100.0:
			slow.append("%s %.1f at %.0f px/s" % [def.id(), def.line_reach(), def.speed()])
	print("R2 the way across: street up %.0f, street across seen 150, on the ground %.0f; slow rows with a loud reach of 100 or more: %s"
			% [188.0, 150.0 / K, ", ".join(slow)])
	t.check(true, "ran")
