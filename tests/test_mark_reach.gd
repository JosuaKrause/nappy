extends RefCounted
## `MarkReach`: how far round where she read a mark its task is looked for, in blocks and streets.
## Asked on the game's lattice and on ones whose streets up the screen are wider than those across it,
## where the wider street counts. Numbers only: no map.

const TILE := Tuning.TILE_SIZE

func run(t: TestRunner) -> void:
	var game: Array[float] = [784.0, 1232.0, 1408.0]
	t.check(MarkReach.rings(Lattices.game()) == game, "on the game's lattice the rings are %s: %s"
			% [game, MarkReach.rings(Lattices.game())])
	# A block and a half and the seven-tile street; half a block and that street more; a block and it more.
	_test_the_rings(t, Lattices.seven_up_six_across(8, 2), [19.0, 30.0, 34.0])
	_test_the_rings(t, Lattices.seven_up_six_across(12, 2), [25.0, 38.0, 44.0])

func _test_the_rings(t: TestRunner, lattice: StreetLattice, tiles: Array[float]) -> void:
	var rings := MarkReach.rings(lattice)
	t.check(rings.size() == 3 and rings[0] == tiles[0] * TILE and rings[1] == tiles[1] * TILE
			and rings[2] == tiles[2] * TILE,
			"on blocks of %d tiles they are %s tiles: %s px" % [lattice.block_size().x, tiles, rings])
	t.check(MarkReach.near(lattice) == rings[0] and MarkReach.widest(lattice) == rings[2],
			"the circle is the first of them and the widest the last")
