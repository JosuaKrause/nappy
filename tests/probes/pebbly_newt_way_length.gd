class_name PebblyNewtWayLength
extends RefCounted
## How long the opening shot's way back is, by game seed: the px along `OpeningShot.line_for()` from the
## park to where she comes out of her door, on the game's blocks and on blocks `DEEPER` tiles deeper, and the
## seconds each takes at `OpeningShot.TRAVEL_SPEED`, its corners not rounded; and how many of its legs run
## along neither axis. No boot: the generated map and its laid walk alone.
##
## Not a suite: it prints rather than asserts, so it lives under `tests/probes/`, and runs only by name:
##
##     tools/test.sh probes/pebbly_newt_way_length.gd      (prints WAY lines)

const CITIES := 120
## How many tiles deeper the blocks the player chose are than the game's (10 wide and 12 deep).
const DEEPER := 2

func run(_t: TestRunner) -> void:
	var now: Array[float] = []
	var deeper: Array[float] = []
	var diagonal := 0
	for seed_value in range(1, CITIES + 1):
		var map := CityGenerator.generate(seed_value, Lattices.game())
		var route := TutorialWalks.on(map).route_for(DaySpec.TutorialWalk.FIRST)
		var line := OpeningShot.line_for(route, map.lattice())
		var door := map.stepping_out_position()
		line.append(Vector2(door.x, line[line.size() - 1].y))
		line.append(door)
		for i in range(1, line.size()):
			var leg := (line[i] - line[i - 1]).abs()
			diagonal += int(minf(leg.x, leg.y) > 0.01)
		var px := 0.0
		var down := 0.0
		for i in range(1, line.size()):
			px += line[i - 1].distance_to(line[i])
			down += absf(line[i].y - line[i - 1].y)
		now.append(px)
		# A block's depth beside today's, on the part of the way that runs up or down the screen.
		var block := float(map.lattice().across().start_px(1))
		deeper.append(px + down * float(DEEPER * Tuning.TILE_SIZE) / block)
	print("WAY %d of the legs of %d cities' ways run along no axis" % [diagonal, CITIES])
	_say("the game's blocks", now)
	_say("blocks %d tiles deeper" % DEEPER, deeper)

func _say(what: String, ways: Array[float]) -> void:
	ways.sort()
	var typical := ways[ways.size() / 2]
	for named: Array in [["shortest", ways[0]], ["typical", typical], ["longest", ways[-1]]]:
		var px: float = named[1]
		print("WAY %s, %s: %.0f px, %.1f s at %.0f px/s (%.0f px/s in 5 s)" % [what, named[0], px,
				px / OpeningShot.TRAVEL_SPEED, OpeningShot.TRAVEL_SPEED, px / 5.0])
