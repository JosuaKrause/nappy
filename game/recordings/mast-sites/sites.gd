extends RefCounted
## The places of the masts in the cities of the 200 seeds the old generator is tested on (`tests/test_generator.gd`), on
## the game's own streets, each city made as the game makes it and asked as `EventManager.setup()` asks it. A line a city:
## its seed, then each site in its order, the two parts of the place as the hex of their 32 bits.

const CITIES := 200


func record(path: String) -> void:
	var lattice := StreetLattice.new(CitySizes.of_the_game())
	var rows := EventCatalogue.new(EventCatalogue.shipped_charger_timing(), lattice)
	var lines: Array[String] = []
	for index in CITIES:
		var seed_value := 1000 + index * 7919
		var map := CityGenerator.generate(seed_value, lattice)
		var words: Array[String] = [str(seed_value)]
		for site in MastSites.compute(rows, map):
			words.append(PackedVector2Array([site.foot()]).to_byte_array().hex_encode())
		lines.append(" ".join(words))
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
