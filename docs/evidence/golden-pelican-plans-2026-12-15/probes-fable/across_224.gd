extends RefCounted
## Probe for the critique of plan-opus.md (prints only): what `SealPlanner.positions_across()`
## answers across a street of 192 and across one of 224, for the radii the code hands it today:
## 32 (a street door's two huts and its gate, `RegionPlanner.door_positions()`, and the region
## wall's bodies, `SealPlanner.place_hard_on()`), 62 (the barricade) and 96 (the one-piece seals).
##
## Run from a scratch export of main:
##     tools/test.sh probes_fable/across_224.gd | grep '^AX'

func run(t: TestRunner) -> void:
	for width: float in [192.0, 224.0]:
		for radius: float in [32.0, 62.0, 96.0]:
			var at := SealPlanner.positions_across(Rect2(0.0, 0.0, width, 32.0), false, radius)
			var parts: Array[String] = []
			for p in at:
				parts.append("%.1f (covers %.1f to %.1f)" % [p.x, p.x - radius, p.x + radius])
			print("AX street %.0f, radius %.0f: %d bodies at %s; the door's gate is index %d"
					% [width, radius, at.size(), ", ".join(parts), at.size() / 2])
	t.check(true, "printed")
