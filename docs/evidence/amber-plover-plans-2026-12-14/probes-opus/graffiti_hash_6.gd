extends RefCounted
## For the critique: design.md section 4's two truck rolls, as their strings are written, over a grid
## of tiles; and the same two answers from plan-opus.md's seeded generator. Prints HASH lines.

func run(t: TestRunner) -> void:
	for quarters: int in [2, 3]:
		var fable := {}
		var opus := {}
		var n := 0
		for seed_value: int in [4242, 90210, 7, 555]:
			for day in range(8, 15):
				for x in range(0, 120, 3):
					for y in range(0, 120, 5):
						n += 1
						var said := "%d:%d:%d:%d:graffiti-truck" % [seed_value, day, x, y]
						if posmod(hash(said), 4) < quarters:
							var pair := posmod(hash(said + "-pair"), 4)
							fable[pair] = int(fable.get(pair, 0)) + 1
						var rng := RandomNumberGenerator.new()
						rng.seed = hash("%d:%d:%d:graffiti-truck" % [seed_value, x, y])
						if rng.randf() * 4.0 < quarters:
							var other := rng.randi_range(0, 3)
							opus[other] = int(opus.get(other, 0)) + 1
		print("HASH %d quarters of %d tiles: fable pairs %s, opus pairs %s" % [quarters, n, fable, opus])
	var row := ""
	for x in range(40, 64):
		row += str(posmod(hash("4242:9:%d:50:graffiti-truck" % x), 4))
	print("HASH the roll along one sidewalk, tiles 40 to 63: ", row)
	t.check(true, "measured")
