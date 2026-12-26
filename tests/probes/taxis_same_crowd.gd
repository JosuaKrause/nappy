extends RefCounted
## Measurement probe for the taxis in the traffic: **does dressing one car in ten as a taxi move anything else of the
## crowd for a seed?** Not a suite: it prints rather than asserts, so it lives under tests/probes/ and runs only by name:
##
##     tools/test.sh probes/taxis_same_crowd.gd      (prints a CAR line for each seed and an IN line for each of its four comings in, then SHARE)
##
## Each of SEEDS places one car the way the game places a car (`CrowdAgent.setup()`) and prints where it stands, its
## heading, its speed and the paint it rolled, and then each of four times the traffic brings it in again; a car that is a
## taxi prints `taxi` for the paint, since its yellow is what is new. Run on a head before the taxis and on one after, **the two outputs differ only in whether a car is a
## taxi, never in where it stands, its heading or its speed**: `diff` of the lines with the paint cut off says so. The SHARE line counts them.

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
		# And as the traffic brings it in again, four times: where it stands, its heading and its speed each time.
		for coming_in in range(4):
			agent.re_enter()
			print("IN %d.%d at %s heading %s speed %.3f paint %s" % [seed_value, coming_in, agent.position,
					agent.heading(), agent.speed(), "taxi" if agent.clothing_colour() == Palette.TAXI_PAINT else "-"])
		agent.free()
	print("SHARE %d taxis of %d cars" % [taxis, SEEDS])
	rig.release_atlas()
