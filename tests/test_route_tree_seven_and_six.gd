extends RefCounted
## **Every case of `tests/test_route_tree.gd` on streets of two widths**: a road of three tiles on the
## streets running up the screen and of two on those running across, on the widths the player chose, whose tiles across
## a street are not 32 px (`Lattices.the_players_streets()`).
## The growth takes a street's road out of its graph cell by cell and keeps a junction's box whole, so
## it stands on what `RouteCells` promises of any lattice: no cell half on the road, and a box of three
## cells by three. A suite of its own so that it runs beside the other and a failed line says which
## streets it is about; the cases, and why they are built on generated cities, are that file's.

const Suite := preload("res://tests/test_route_tree.gd")

func run(t: TestRunner) -> void:
	var suite: Suite = Suite.new(Lattices.the_players_streets())
	suite.run(t)
