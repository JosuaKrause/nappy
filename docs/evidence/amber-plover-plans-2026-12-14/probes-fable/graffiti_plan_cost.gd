extends RefCounted
## Planning probe three (the Fable planner's, resistance graffiti): what deriving the run's ordered
## tag sites costs, once per city scene: reading every building's blank ground-floor cells, the
## front test, the inner-cell rule, the 7x7 alley clearance and the sort. Microseconds, three seeds,
## five passes each (the first pass of a seed warms nothing the later ones reuse).
##
## A measurement, not a test.
##   cp <this file> tests/probes/ && tools/test.sh probes/graffiti_plan_cost.gd
## Prints COST lines.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const SEEDS := [4242, 90210, 7]
const TILE := 32.0

func run(t: TestRunner) -> void:
	for seed_value: int in SEEDS:
		var map := CityGenerator.generate(seed_value)
		var run := RunCity.started_run(seed_value)
		var city: City = RunCity.new_city(CITY_SCENE)
		t.add_child(city)
		RunCity.build(city, run, map)
		var home := map.home_tile()
		var buildings := city.buildings()
		for pass_index in 5:
			var began := Time.get_ticks_usec()
			var keyed: Array = []
			var cells := 0
			for building in buildings:
				var cols := {}
				for rect in building.blank_ground_floor_cells():
					var col := roundi((rect.position.x + building.columns() * TILE * 0.5) / TILE)
					var front := map.world_to_tile(building.global_position
							+ Vector2(rect.get_center().x, TILE * 0.5))
					if map.pavement_inward(front) != Vector2i.UP \
							or map.tile_at(front + Vector2i.UP) != GameEnums.TileType.BUILDING:
						continue
					cols[col] = front
				var accepted: Array[Vector2i] = []
				for col: int in cols:
					if not (cols.has(col - 1) and cols.has(col + 1)):
						continue
					var cell: Vector2i = (cols[col] as Vector2i) + Vector2i.UP
					var clear := true
					for dx in range(-3, 4):
						for dy in range(-3, 4):
							if map.tile_at(cell + Vector2i(dx, dy)) == GameEnums.TileType.ALLEY:
								clear = false
					if clear:
						accepted.append(cols[col])
				cells += accepted.size()
				if accepted.is_empty():
					continue
				var first := accepted[0]
				var u := float(posmod(hash("%d:%d:%d:graffiti" % [seed_value, first.x, first.y]), 1000003)) / 1000003.0
				keyed.append([float(absi(first.x - home.x) + absi(first.y - home.y)) + 14.0 * u, first])
			keyed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			print("COST seed %6d pass %d  buildings %4d  accepted cells %4d  walls %3d  %6d usec"
					% [seed_value, pass_index, buildings.size(), cells, keyed.size(),
					Time.get_ticks_usec() - began])
		city.free()
	t.check(true, "graffiti_plan_cost probe ran")
