extends RefCounted
## Measurement probe for the taxis in the traffic: **does dressing one car in ten as a taxi move anything else of the
## crowd for a seed?** Not a suite: it prints rather than asserts, so it lives under tests/probes/ and runs only by name:
##
##     tools/test.sh probes/taxis_same_crowd.gd      (prints a CAR line for each seed, then SHARE)
##
## Each of SEEDS places one car the way the game places a car (`CrowdAgent.setup()`) and prints where it stands, its
## heading, its speed and the paint it rolled; a car that came out a taxi prints `taxi` for the paint, since its yellow
## is what is new. Run on a head before the taxis and on one after, **the two outputs differ only on the lines of the
## cars that are taxis, and on those only in the paint**: `diff` of the CAR lines says so. The SHARE line counts them.

const ViewRig := preload("res://tests/view_rig.gd")
const SEEDS := 600

func run(_t: TestRunner) -> void:
	var rig := ViewRig.new()
	var taxis := 0
	for seed_value in range(1, SEEDS + 1):
		var agent := rig.rolled(CrowdAgent.Kind.CAR, seed_value)
		var paint := agent.clothing_colour().to_html()
		if agent.clothing_colour() == Palette.TAXI_PAINT:
			paint = "taxi"
			taxis += 1
		print("CAR %d at %s heading %s speed %.3f paint %s" % [seed_value, agent.position,
				agent.heading(), agent.speed(), paint])
		agent.free()
	print("SHARE %d taxis of %d cars" % [taxis, SEEDS])
	rig.release_atlas()
