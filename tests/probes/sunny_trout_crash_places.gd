extends RefCounted
## Measurement for the seals of a day beside another checkout: for each seed and day, a number made of every body the seals
## stand (its row, its place and its reach), how many car crashes are among them, and how many of a crash's cars and people
## stand on the foot of a lamp, a tree or anything else of the street (`CityFixtures`). Not a suite.
##
## `FROM` and `TO` are the seeds (1 to 30), over days 1 to 14.
##
##     FROM=1 TO=30 tools/test.sh probes/sunny_trout_crash_places.gd

func run(t: TestRunner) -> void:
	var crashes := 0
	var on_a_foot := [0, 0]
	for number in range(maxi(1, int(OS.get_environment("FROM"))), maxi(30, int(OS.get_environment("TO"))) + 1):
		var map := CityGenerator.generate(number, Lattices.game())
		for day in range(1, 15):
			var state := CityState.new()
			state.begin_day(map.plans_by_block(), day)
			map.repaint(state)
			var walk := DaySpec.for_day(day).tutorial_walk()
			var tutorial: TutorialRoute = null if walk == DaySpec.TutorialWalk.NONE else TutorialWalks.on(map).route_for(walk)
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("seals:%d:%d" % [number, day])
			var seals := SealPlanner.plan_day(Shipped.rows(), map, DaySpec.for_day(day),
					RouteTree.for_day(map, day, tutorial), rng, {}, null, tutorial)
			var said: Array[String] = []
			for body in seals:
				said.append("%s %s %.3f" % [body.row_id(), body.placed_at(), body.obstructs_within()])
				if body.row_id() != "car_accident":
					continue
				crashes += 1
				var pieces := BodyStance.of_plan(map, body).pieces()
				for n in pieces.size():
					if map.fixtures().has_a_foot_under([pieces[n]] as Array[StandingPiece]):
						on_a_foot[mini(n / 2, 1)] += 1
			said.sort()
			print("PLACES seed %d day %d: %d bodies, %d" % [number, day, seals.size(), hash("|".join(said))])
	print("CRASHES %d, %d cars and %d people on a foot" % [crashes, on_a_foot[0], on_a_foot[1]])
	t.check(true, "ran")
