extends RefCounted
## `LaneBerth`: how far over in its lane a car keeps for somebody at the curb.

func run(t: TestRunner) -> void:
	_test_it_stands_where_it_is(t)
	_test_it_goes_over_and_back(t)
	_test_what_it_says_of_further_on(t)
	_test_within_how_much_road_it_comes_over(t)

func _test_it_stands_where_it_is(t: TestRunner) -> void:
	var berth := LaneBerth.new()
	berth.keep(8.0)
	for _tick in 60:
		berth.drives(0.0)
	t.check(berth.over() == 0.0, "a car that stands does not slide over (%.2f px)" % berth.over())

func _test_it_goes_over_and_back(t: TestRunner) -> void:
	for travel: float in [1.0, 3.0, 6.0]:
		var berth := LaneBerth.new()
		for keeps: float in [8.0, 0.0]:
			berth.keep(keeps)
			var steepest := 0.0
			var driven := 0.0
			while berth.over() != keeps and driven < 200.0:
				var was := berth.over()
				berth.drives(travel)
				driven += travel
				steepest = maxf(steepest, absf(berth.over() - was) / travel)
			t.check(berth.over() == keeps, "%.0f px a tick, it comes to %.0f px over (%.2f after %.0f)" % [travel, keeps, berth.over(), driven])
			t.check(steepest <= LaneBerth.SLANTS + 0.001, "and never steeper than it steers (%.3f)" % steepest)

func _test_what_it_says_of_further_on(t: TestRunner) -> void:
	var berth := LaneBerth.new()
	berth.keep(8.0)
	var places := berth.further_on(8.0)
	t.check(berth.over() == 0.0, "asking moves nothing")
	t.check(places[-1] == 8.0, "it says where it comes to (%.2f)" % places[-1])
	for i in range(1, places.size()):
		for _part in 2:
			berth.drives(4.0)
		t.check(absf(berth.over() - places[i]) < 0.01, "and is there when it has driven that far (%.2f, said %.2f)" % [berth.over(), places[i]])

func _test_within_how_much_road_it_comes_over(t: TestRunner) -> void:
	var berth := LaneBerth.new()
	berth.keep(8.0)
	t.check(not berth.comes_over(7.0, 16.0), "16 px of road are too few for 7 px over")
	t.check(berth.comes_over(7.0, 80.0), "80 are enough")
	t.check(not berth.comes_over(9.0, 500.0), "and none for further than it steers for")
	for _tick in 80:
		berth.drives(1.0)
	t.check(berth.comes_over(7.0, 0.0), "and it needs none once it is there")
