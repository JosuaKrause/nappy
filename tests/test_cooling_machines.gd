extends RefCounted
## `CoolingMachines`, the shares a house deals its cooling machines by: that a roll always has an answer, that every
## cage and kind is dealt, and that the two cages the player likes most stand on more houses than any other
## (inbox #2631 in grassy-walrus). `CityKit`'s names are data, read as they are.

const ROLLS := 1000

func run(t: TestRunner) -> void:
	_test_the_two_liked_cages_are_the_common_ones(t)
	_test_most_columns_are_cooled_through_their_windows(t)

func _test_the_two_liked_cages_are_the_common_ones(t: TestRunner) -> void:
	var houses: Dictionary[CityKit.Cage, int] = {}
	for number in ROLLS + 1:
		var cage := CoolingMachines.cage(float(number) / ROLLS)
		houses[cage] = houses.get(cage, 0) + 1
	t.check(houses.size() == CityKit.Cage.size(), "every cage is some house's")
	for liked: CityKit.Cage in [CityKit.Cage.BOX, CityKit.Cage.MESH]:
		for other: CityKit.Cage in [CityKit.Cage.BELLY, CityKit.Cage.TOP, CityKit.Cage.WHITE]:
			t.check(houses[liked] > houses[other], "%s stands on more houses than %s"
					% [CityKit.Cage.find_key(liked), CityKit.Cage.find_key(other)])

func _test_most_columns_are_cooled_through_their_windows(t: TestRunner) -> void:
	var columns: Dictionary[CoolingMachines.Kind, int] = {}
	for number in ROLLS + 1:
		var kind := CoolingMachines.kind(float(number) / ROLLS)
		columns[kind] = columns.get(kind, 0) + 1
	t.check(columns.size() == CoolingMachines.Kind.size(), "both kinds of machine are dealt")
	t.check(columns[CoolingMachines.Kind.IN_THE_WINDOW] > columns[CoolingMachines.Kind.THROUGH_THE_WALL],
			"a machine through the wall is the rarer one")
