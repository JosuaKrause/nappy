extends RefCounted
## What she meets on her route is drawn from a marble bag, and the bag is a queue of bags.
##
## Holds what a run cannot show at a glance: that a bag put in front of another leaves the one it
## interrupted exactly as it was, that rigging a bag makes and loses no marble but the ensured one
## (inbox #561 in coral-bunny: "you will be left with two initialized bags: 1 with x elements and one with n-x+1
## elements"), that an inner bag of n marbles gives n events and is gone, that a stretch of her
## route the length of a bag has the rows' own mix where nothing waits for room, that day 3's
## lesson is still first and paid for by nothing in the bag, that day 3's street chase comes among
## the handouts right after it, and that after day 6's and day 11's
## marks the task's row is one of the next events placed on her route, where she can reach it, and
## in the world once she walks on: day 11's mast ahead of her on the route band, day 6's man
## shouting on the street she walks (whose siting `tests/test_day6_yeller_met.gd` holds).
##
## **Why `_a_mark_puts_a_place_on_her_route` builds a real `City`, the event manager and the
## resistance director:** the guarantee is the hand-off between the three, and it exists nowhere else.
## The director's reading of a mark rigs a bag (its run-log line), the events' walk sites what the bag
## draws on the route she walks, and the city streams the place in once she walks to it; a stand-in
## for any one of them would hand the others back the answer the case asks whether they agree on.
## The city is drawn (`DrawnStreetMap`: her home, an alley the mark runs along and a swing park), since
## the case needs a mark's alley, a way home to it and ground to site a place on, and no generator's
## city; the run's seed is not picked for what it lays. No other case builds a city. The cases that
## walk the director take drawn streets to walk on and the day's moments as recorded off a real day
## (`tests/fixtures/route_bag_moments.gd`, which says how they were read): the scheduler's dawn is not
## this suite's subject.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
## The seed of the streams the mark case draws its day from.
const SEED := 4245
## Her home's block, the block a chalk mark's alley runs through and a park block, on the drawn city
## the mark case stands on (`DrawnStreetMap`).
const HOME_BLOCK := Vector2i(2, 8)
const MARK_ALLEY_BLOCK := Vector2i(6, 6)
const SWING_PARK_BLOCK := Vector2i(2, 3)
## The run's seed under the mark case.
const RUN_SEED := 2
const STEP := 0.1

## The streets the director's walks run on: a full-size map of nothing but streets, her home on a block
## off the arterial (the director asks the map where the home is and where the sidewalks run, and
## no case here reads anything else of a city).
func _streets() -> CityMap:
	return DrawnStreetMap.drawn(StreetMap.MAIN_ROAD, [], [], HOME_BLOCK)

func run(t: TestRunner) -> void:
	_test_a_bag_in_front_leaves_the_one_it_interrupted_as_it_was(t)
	_test_a_rig_makes_and_loses_no_marble_but_the_ensured_one(t)
	_test_a_rig_bigger_than_the_ordinary_set_gets_its_size(t)
	_test_a_marble_peeked_at_is_the_marble_drawn(t)
	_test_an_inner_bag_of_n_gives_n_events_and_is_gone(t)
	_test_a_rig_over_a_bag_marble_keeps_its_ensured_marble_within_x(t)
	_test_day_3s_lesson_is_first_and_a_bag_of_its_own(t)
	_test_day_3s_street_chase_comes_among_the_handouts_after_the_lesson(t)
	_test_day_3s_charging_dogs_keep_their_share(t)
	_test_a_stretch_of_her_route_the_length_of_a_bag_has_its_mix(t)
	_test_the_rows_sent_ahead_of_her_are_marbles_of_her_route(t)
	_test_day_one_hands_out_two_dog_walkers_among_the_first_three(t)
	_test_after_the_mark_the_task_row_is_put_on_her_route(t)
	_test_a_place_that_cannot_be_sited_holds_nothing_up(t)

# --------------------------------------------------------------- the queue ---

## A special bag put in front is drawn whole first, and the bag it interrupted then hands out exactly
## the marbles it had left — together with what it had already handed out, its whole set once.
func _test_a_bag_in_front_leaves_the_one_it_interrupted_as_it_was(t: TestRunner) -> void:
	var ordinary := ["a", "a", "b", "b", "b"]
	var bag := MarbleBag.new([], ordinary, 7)
	var first: Array = [bag.draw(), bag.draw()]
	bag.rig(["x", "y"], 2)
	t.check(bag.left() == 2, "the special bag of two is in front (%d)" % bag.left())
	var special: Array = [bag.draw(), bag.draw()]
	special.sort()
	t.check(special == ["x", "y"], "the special bag is drawn whole first (%s)" % [special])
	t.check(bag.left() == 3, "and behind it are the three marbles left (%d)" % bag.left())
	var rest: Array = first + [bag.draw(), bag.draw(), bag.draw()]
	rest.sort()
	t.check(rest == ordinary, "and the interrupted bag carries on with what it had left (%s)" % [rest])
	t.check(bag.left() == 0, "every bag is empty after its last marble")
	t.check(ordinary.has(bag.draw()), "and an empty queue is filled with the ordinary set again")

## Rigging takes `x - 1` marbles out of the bag being drawn from and puts them, with the ensured one,
## in front: the two bags left are `x` and `n - x + 1` marbles, and between them they hold the
## marbles the active bag held plus the ensured one, nothing made and nothing lost. Asked of a bag
## part drawn and of one not yet filled, over several seeds, so where the rig's marbles come from
## is drawn rather than fixed.
func _test_a_rig_makes_and_loses_no_marble_but_the_ensured_one(t: TestRunner) -> void:
	var ordinary := MarbleBag.in_proportion({"cat": 2.5, "cyclist": 1.5, "dog": 3.0}, 2.0)
	var x := ResistanceSteps.MAST_WITHIN_THE_NEXT
	for seed_value: int in [1, 2, 3, 4, 5]:
		for drawn_first: int in [0, 3]:
			var bag := MarbleBag.new([], ordinary, seed_value)
			bag.skip(drawn_first)
			var n := ordinary.size() - drawn_first
			var before := bag.bag_in_front() if drawn_first > 0 else ordinary.duplicate()
			bag.rig(["yeller"], x)
			var in_front := bag.left()
			var after: Array = []
			var behind := -1
			for i in n + 1:
				if i == x:
					behind = bag.left()
				after.append(bag.draw())
			t.check(in_front == x and behind == n - x + 1,
					"seed %d, %d drawn: the rig leaves a bag of %d and one of %d (%d, %d)"
					% [seed_value, drawn_first, x, n - x + 1, in_front, behind])
			var expected: Array = before + ["yeller"]
			expected.sort()
			var rigged := after.slice(0, x)
			after.sort()
			t.check(after == expected, ("seed %d, %d drawn: the two bags hold the active bag's " +
					"marbles and the ensured one, no more and no fewer") % [seed_value, drawn_first])
			t.check(rigged.has("yeller"), "seed %d, %d drawn: the ensured marble is in the first %d"
					% [seed_value, drawn_first, x])

## A rig bigger than the ordinary set still gets its size: an empty queue is filled with the ordinary
## set, and one more ordinary bag is filled at the back when that runs out (`MarbleBag._take()`), the
## same one more a queue that was not empty gets. Asked of an ordinary set of two, so a rig of four
## needs three marbles taken: two from the first fill and one from the second.
func _test_a_rig_bigger_than_the_ordinary_set_gets_its_size(t: TestRunner) -> void:
	var ordinary := ["a", "b"]
	for seed_value: int in [1, 2, 3]:
		var empty := MarbleBag.new([], ordinary, seed_value)
		empty.rig(["x"], 4)
		var empty_sizes := _bag_sizes(empty)
		t.check(empty_sizes == [4, 1],
				"seed %d: a rig of 4 over an empty queue fills it twice and is a bag of 4 (%s)"
				% [seed_value, empty_sizes])
		var part_drawn := MarbleBag.new([], ordinary, seed_value)
		part_drawn.draw()
		part_drawn.rig(["x"], 4)
		var part_drawn_sizes := _bag_sizes(part_drawn)
		t.check(part_drawn_sizes == [4],
				"seed %d: a rig of 4 over one marble left fills one more bag and is a bag of 4 (%s)"
				% [seed_value, part_drawn_sizes])
		var too_big := MarbleBag.new([], ordinary, seed_value)
		too_big.rig(["x"], 7)
		var too_big_sizes := _bag_sizes(too_big)
		t.check(too_big_sizes == [5],
				"seed %d: and no more than the two fills an empty queue has are taken (%s)"
				% [seed_value, too_big_sizes])

## The size of every bag in `bag`'s queue, the one being drawn from first, read the way a run reads
## a bag: how many marbles the bag in front holds (`MarbleBag.left()`), then drawn empty to find the
## next. Draws the whole queue, so it is the last thing asked of a bag.
func _bag_sizes(bag: MarbleBag) -> Array[int]:
	var sizes: Array[int] = []
	while bag.left() > 0:
		var size := bag.left()
		sizes.append(size)
		for _i in size:
			bag.draw()
	return sizes

## Asking which marble comes next does not change it: a bag peeked at before every draw draws what
## the same bag drawn straight would, and a bag put in front after a peek leaves the peeked marble in
## the bag it was in.
func _test_a_marble_peeked_at_is_the_marble_drawn(t: TestRunner) -> void:
	var ordinary := MarbleBag.in_proportion({"a": 1.0, "b": 2.0, "c": 3.0}, 2.0)
	var straight := MarbleBag.new([], ordinary, 99)
	var peeked := MarbleBag.new([], ordinary, 99)
	var same := true
	for _i in ordinary.size() * 3:
		var looked: Variant = peeked.peek()
		var drawn: Variant = peeked.draw()
		same = same and looked == drawn and straight.draw() == drawn
	t.check(same, "a peek names the marble the draw takes, and the draws are the straight bag's")
	var interrupted := MarbleBag.new([], ordinary, 5)
	interrupted.peek()
	interrupted.rig(["z"], 1)
	var sizes := _bag_sizes(interrupted)
	t.check(sizes == [1, ordinary.size()],
			"a bag put in front after a peek leaves the peeked marble where it was (%s)" % [sizes])

## A marble that is itself a bag *(inbox #561 in coral-bunny; asked whether a drawn bag marble goes back at once or
## with the next outer fill: "The inner bag becomes empty after n draws")*: drawing it draws from
## it and it goes straight back into the outer bag, and an inner bag of n marbles gives exactly n
## events and is then never drawn again — not by this outer bag and not by any later fill. A bag
## marble left last in its bag drains its inner bag and stops. Peeking names what a draw gives.
func _test_an_inner_bag_of_n_gives_n_events_and_is_gone(t: TestRunner) -> void:
	var others := ["cat", "cat", "dog", "dog", "dog"]
	var inner_marbles := ["robber", "van", "van"]
	var peeked_right := true
	for seed_value: int in [3, 4, 5, 6, 7]:
		var inner := MarbleBag.new([], inner_marbles, seed_value)
		var outer := MarbleBag.new([], others + [inner], seed_value + 100)
		var first: Array = []
		for _i in others.size() + inner_marbles.size():
			var looked: Variant = outer.peek()
			var marble: Variant = outer.draw()
			peeked_right = peeked_right and looked == marble
			first.append(marble)
		first.sort()
		var expected: Array = others + inner_marbles
		expected.sort()
		t.check(first == expected, ("seed %d: back in at once, the first outer bag gives its %d " +
				"marbles and all %d of the inner bag's (%s)")
				% [seed_value, others.size(), inner_marbles.size(), first])
		var later: Array = []
		for _i in others.size() * 3:
			later.append(outer.draw())
		var from_inner := 0
		for marble: Variant in later:
			if inner_marbles.has(marble):
				from_inner += 1
		t.check(from_inner == 0 and later.size() == others.size() * 3,
				"seed %d: and once its inner bag is empty the bag marble is never drawn again (%s)"
				% [seed_value, later])
	t.check(peeked_right, "a peek at a bag marble names what its draw gives")

	var last_inner := MarbleBag.new(inner_marbles, [], 8)
	var last := MarbleBag.new([last_inner], ["cat"], 9)
	var drained: Array = []
	for _i in inner_marbles.size():
		drained.append(last.draw())
	drained.sort()
	t.check(drained == inner_marbles and last.draw() == "cat" and last.draw() == "cat",
			"a bag marble left last in its bag drains its %d marbles and stops (%s)"
			% [inner_marbles.size(), drained])

## A rig fills its x−1 by *drawing* from the active bag (inbox #561 in coral-bunny: "fill the
## remaining x-1 items by *drawing* from the currently active bag. x defines how soon we want to get
## the guaranteed event"), so a bag marble it reaches gives a draw from its inner bag and stays where
## it is. The rigged bag then holds only plain marbles and the ensured one comes within x draws,
## every time, and the inner bag still gives exactly its n marbles.
func _test_a_rig_over_a_bag_marble_keeps_its_ensured_marble_within_x(t: TestRunner) -> void:
	var x := 2
	var late := 0
	var reached_the_bag_marble := 0
	var a_bag_in_the_rig := 0
	var inner_count_wrong := 0
	for seed_value in 1000:
		var inner := MarbleBag.new([], ["robber", "van", "van"], seed_value * 7 + 1)
		var outer := MarbleBag.new([], ["cat", "cat", "dog", inner], seed_value)
		outer.rig(["yeller"], x)
		var rigged := outer.bag_in_front()
		for marble: Variant in rigged:
			if marble is MarbleBag:
				a_bag_in_the_rig += 1
			if marble in ["robber", "van"]:
				reached_the_bag_marble += 1
		var drawn: Array = []
		for _i in x:
			drawn.append(outer.draw())
		if not drawn.has("yeller"):
			late += 1
		for _i in 6:
			drawn.append(outer.draw())
		var from_inner := 0
		for marble: Variant in drawn:
			if marble in ["robber", "van"]:
				from_inner += 1
		if from_inner != 3:
			inner_count_wrong += 1
	t.check(reached_the_bag_marble > 0, "the rig's fill reached the bag marble on %d of 1000 seeds"
			% reached_the_bag_marble)
	t.check(a_bag_in_the_rig == 0 and late == 0,
			"a rig of %d over a bag holding a bag marble holds no bag marble (%d) and gives its ensured marble within %d draws (late %d of 1000)"
			% [x, a_bag_in_the_rig, x, late])
	t.check(inner_count_wrong == 0,
			"and the inner bag still gives exactly its 3 marbles, rig and all (wrong on %d of 1000)"
			% inner_count_wrong)

# ------------------------------------------------------------- her route ---

## Over the first bag's length of what the director hands out, every row is met exactly as often as
## the bag holds it — `EventDirector.ROUTE_BAG_MARBLES_PER_WEIGHT` marbles per unit of weight — whatever
## order they come in. A roll at the same weights misses that on most days (the probe
## `tests/probes/olive_badger_route_mix.gd` measures how far), so three seeds holding it is the bag.
## Asked of day 2, a day whose dawn owes her more events than its bag holds marbles, with no rig in
## front of the bag (day one's dog walkers, day 3's lesson) and no row owed as itself. **Nothing
## waits for room here**: the director is handed the day's moments and none of its placed plans, so
## no row sent ahead of her is refused room by a plan (`EventDirector.clear_to_send()`). A row that
## waits is sent after the marbles behind it, which can carry it past the bag's end; that is
## `tests/test_event_director.gd`'s.
func _test_a_stretch_of_her_route_the_length_of_a_bag_has_its_mix(t: TestRunner) -> void:
	var day := 2
	for seed_value: int in [4242, 90210, 1234567]:
		var map := _streets()
		var director := EventDirector.new(Shipped.rows(), map)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("route-bag:ahead:%d" % seed_value)
		director.start_day(day, FakeWalkEvents.new().set_plans(RouteBagMoments.plans(day, seed_value)), rng,
				DaySpec.DirectorSends.THE_DAYS_ROWS)
		var expected := {}
		for marble: String in EventDirector.ordinary_route_marbles(Shipped.rows(),
				day, 0):
			expected[marble] = int(expected.get(marble, 0)) + 1
		var length := 0
		for id: String in expected:
			length += int(expected[id])
		t.check(expected.size() >= 2 and director.owed() >= length,
				"seed %d: the bag holds %d rows and the day owes a bag's worth (%d of %d)"
				% [seed_value, expected.size(), director.owed(), length])
		var met := {}
		var counted := 0
		var at := CrowdLanes.arterial_pavement(map)
		at.y = map.world_size().y * 0.5
		var velocity := Vector2(0.0, -Tuning.WALK_SPEED)
		var y_max: float = map.world_size().y
		var walked := 0.0
		while counted < length and walked < 2000.0:
			var due := director.due(STEP, at, velocity)
			if not due.is_empty():
				var id := (due[0] as EventDef).id()
				# A row owed as itself — a sprinkled dog — is not one of the bag's marbles.
				if expected.has(id):
					met[id] = int(met.get(id, 0)) + 1
					counted += 1
			at += velocity * STEP
			if at.y < 0.0 or at.y > y_max:
				velocity.y = -velocity.y
				at.y = clampf(at.y, 0.0, y_max)
			walked += STEP
		t.check(met == expected, "seed %d: the first %d she meets are the bag's own mix (%s, bag %s)"
				% [seed_value, length, met, expected])

## **The dog walker, the patrol and the convoy are marbles of her route's bag** on every day each is
## available (inbox #1460 in silky-lemur: "they all should be drawn when the player is close by to guarantee an
## encounter"), the director sending each ahead of her (`EventDef.is_sent_ahead()`), and on no
## day one is not.
func _test_the_rows_sent_ahead_of_her_are_marbles_of_her_route(t: TestRunner) -> void:
	var wrong: Array[String] = []
	for day in range(1, Tuning.RUN_LENGTH_DAYS + 1):
		var marbles := EventDirector.ordinary_route_marbles(Shipped.rows(), day, 0)
		for id: String in ["dog_walker", "police_patrol", "military_convoy"]:
			var def := Shipped.rows().by_id(id)
			if def.is_sent_ahead() != true or marbles.has(id) != def.available_on(day):
				wrong.append("%s on day %d" % [id, day])
	t.check(wrong.is_empty(), "each of the three is sent ahead of her and a marble of her route on "
			+ "exactly the days it is available%s" % ("" if wrong.is_empty()
				else ": not " + ", ".join(wrong)))

## **Day one's dog walkers come by construction** (PLAYTEST-05 6; inbox #561 in coral-bunny, a
## rigged bag): walking a recorded day one down the arterial's sidewalk, where a dog walker always
## has a sidewalk ahead of her to come down, two of the first three events the director hands out on
## her route are dog walkers, on every seed tried.
func _test_day_one_hands_out_two_dog_walkers_among_the_first_three(t: TestRunner) -> void:
	var day := 1
	var short: Array[String] = []
	var seeds: Array[int] = [4242, 90210, 1234567, 77, 1301, 31337]
	for seed_value in seeds:
		var map := _streets()
		var director := EventDirector.new(Shipped.rows(), map)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("route-bag:day-one:ahead:%d" % seed_value)
		director.start_day(day, FakeWalkEvents.new().set_plans(RouteBagMoments.plans(day, seed_value)), rng,
				DaySpec.DirectorSends.THE_DAYS_ROWS)
		var handed: Array[String] = []
		var at := CrowdLanes.arterial_pavement(map)
		at.y = map.world_size().y * 0.5
		var velocity := Vector2(0.0, -Tuning.WALK_SPEED)
		var y_max: float = map.world_size().y
		var walked := 0.0
		while handed.size() < EventDirector.DAY_ONE_DOG_WALKERS_WITHIN and walked < 400.0:
			var due := director.due(STEP, at, velocity)
			if not due.is_empty():
				handed.append((due[0] as EventDef).id())
			at += velocity * STEP
			if at.y < 0.0 or at.y > y_max:
				velocity.y = -velocity.y
				at.y = clampf(at.y, 0.0, y_max)
			walked += STEP
		if handed.size() < EventDirector.DAY_ONE_DOG_WALKERS_WITHIN \
				or handed.count("dog_walker") < EventDirector.DAY_ONE_DOG_WALKERS:
			short.append("seed %d: %s" % [seed_value, handed])
	t.check(short.is_empty(), "on day one, %d of the first %d handed out are dog walkers on all %d "
			% [EventDirector.DAY_ONE_DOG_WALKERS, EventDirector.DAY_ONE_DOG_WALKERS_WITHIN,
			seeds.size()] + "seeds%s" % ("" if short.is_empty() else ": " + "; ".join(short)))

## Day 3's lesson through the director: on a recorded day the dog is the first thing she meets,
## at `LESSON_DELAY`, out of a rigged bag of one in front of the route's bag, and the bags after it
## still hold every dog marble the ordinary bag was filled with. *(inbox #561 in coral-bunny: "keep it first" · inbox
## #566 in feathery-stork: "but the first dog is a rigged bag with only one entry that is separate from anything that
## comes after" · "the lesson is not paid for".)* Behind it waits the street chase's own rigged bag
## (`EventDirector._rig_the_chase()`), which the lesson's bag goes in front of: the street chase and
## `CHASE_WITHIN` marbles in all, taken out of the ordinary bag and not out of the lesson's.
func _test_day_3s_lesson_is_first_and_a_bag_of_its_own(t: TestRunner) -> void:
	var day := Tuning.RUN_TAUGHT_DAY
	for seed_value: int in [4242, 90210]:
		var map := _streets()
		var director := EventDirector.new(Shipped.rows(), map)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("route-bag:lesson:ahead:%d" % seed_value)
		director.start_day(day, FakeWalkEvents.new().set_plans(RouteBagMoments.plans(day, seed_value)), rng,
				DaySpec.DirectorSends.THE_DAYS_ROWS)
		var bag := director.route_bag()
		t.check(bag.bag_in_front() == ["charging_dog"],
				"seed %d: the lesson is a bag of one dog in front of the route's bag (%s)"
				% [seed_value, bag.bag_in_front()])
		var first := ""
		var first_at := 0.0
		var at := CrowdLanes.arterial_pavement(map)
		at.y = map.world_size().y * 0.5
		var velocity := Vector2(0.0, -Tuning.WALK_SPEED)
		var walked := 0.0
		while first == "" and walked < 60.0:
			var due := director.due(STEP, at, velocity)
			at += velocity * STEP
			walked += STEP
			if not due.is_empty():
				first = (due[0] as EventDef).id()
				first_at = walked
		t.check(first == "charging_dog_tutorial",
				"seed %d: the first thing she meets is the lesson's dog, its own row (%s)"
				% [seed_value, first])
		t.close_to(first_at, EventDirector.LESSON_DELAY,
				"seed %d: and she meets it at LESSON_DELAY of walking" % seed_value, STEP * 1.5)
		# The rig's other marbles are taken at random out of the ordinary bag, which holds the street
		# chase's own marble too: one taken with them is skipped once the first is handed out.
		var chase := bag.bag_in_front()
		t.check(chase.size() == EventDirector.CHASE_WITHIN and chase.count("street_chase") >= 1,
				"seed %d: once the lesson's dog is drawn, the street chase's bag of %d waits behind it (%s)"
				% [seed_value, EventDirector.CHASE_WITHIN, chase])
		bag.skip(chase.size())
		# The next marble is the ordinary bag's: the lesson took none of it, and what the chase's bag
		# took out of it is still to come in the chase's.
		bag.peek()
		var ordinary := bag.bag_in_front()
		var dogs: int = EventDirector.ordinary_route_marbles(Shipped.rows(), day,
				0).count("charging_dog")
		var kept := ordinary.count("charging_dog") + chase.count("charging_dog")
		t.check(kept == dogs,
				"seed %d: the bags after the lesson keep all %d of the ordinary bag's dog marbles (%d)"
				% [seed_value, dogs, kept])

## **Day 3's street chase comes by construction, right after the lesson** *(minty-hedgehog 13: "a
## robber being chased by the police ... is used to establish law enforcement as helpers"; inbox #561
## in coral-bunny, a rigged bag)*: walking a recorded day 3 down the arterial's sidewalk, where a row
## sent down her line always has a sidewalk ahead of her to come down, the first event the director
## hands out on her route is the lesson's dog and the street chase is among the
## `EventDirector.CHASE_WITHIN` after it, on both recorded seeds, and is handed out once.
func _test_day_3s_street_chase_comes_among_the_handouts_after_the_lesson(t: TestRunner) -> void:
	var day := Tuning.RUN_TAUGHT_DAY
	var wrong: Array[String] = []
	for seed_value: int in [4242, 90210]:
		var map := _streets()
		var director := EventDirector.new(Shipped.rows(), map)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("route-bag:lesson:ahead:%d" % seed_value)
		director.start_day(day, FakeWalkEvents.new().set_plans(RouteBagMoments.plans(day, seed_value)), rng,
				DaySpec.DirectorSends.THE_DAYS_ROWS)
		var handed: Array[String] = []
		var at := CrowdLanes.arterial_pavement(map)
		at.y = map.world_size().y * 0.5
		var velocity := Vector2(0.0, -Tuning.WALK_SPEED)
		var y_max: float = map.world_size().y
		var walked := 0.0
		while handed.size() < 1 + EventDirector.CHASE_WITHIN and walked < 400.0:
			var due := director.due(STEP, at, velocity)
			if not due.is_empty():
				handed.append((due[0] as EventDef).id())
			at += velocity * STEP
			if at.y < 0.0 or at.y > y_max:
				velocity.y = -velocity.y
				at.y = clampf(at.y, 0.0, y_max)
			walked += STEP
		if handed.size() < 1 + EventDirector.CHASE_WITHIN or handed[0] != "charging_dog_tutorial" \
				or handed.count("street_chase") != 1:
			wrong.append("seed %d: %s" % [seed_value, handed])
	t.check(wrong.is_empty(), "on day 3 the lesson's dog comes first and the street chase once "
			+ "among the %d after it" % EventDirector.CHASE_WITHIN
			+ ("" if wrong.is_empty() else ": " + "; ".join(wrong)))

## **Day 3's charging dogs keep the share of her route's bag the player set**, as near as whole
## marbles come, whatever else the bag holds: within half a marble of
## `EventDirector.ROUTE_BAG_SHARE_OF`'s share of the bag the director fills that day
## (`ordinary_route_marbles()`). *(inbox #566 in feathery-stork: two dogs in day 3's bag of 16.)*
func _test_day_3s_charging_dogs_keep_their_share(t: TestRunner) -> void:
	var day := Tuning.RUN_TAUGHT_DAY
	var marbles := EventDirector.ordinary_route_marbles(Shipped.rows(), day, 0)
	var dogs := marbles.count("charging_dog")
	var share: float = EventDirector.ROUTE_BAG_SHARE_OF["charging_dog"]
	t.check(dogs > 0 and absf(float(dogs) - share * float(marbles.size())) <= 0.5,
			"day %d's bag holds %d charging dogs in %d marbles, within half a marble of its share %.3f"
			% [day, dogs, marbles.size(), share])

## Day 11's second mast, through a real city: reading the mark rigs her route with a bag of the
## task's size holding the mast once; walking the day's route, its marble is one of that many events
## handed out on it, and the mast is put ahead of her past the streaming band on ground the route
## runs along, reachable from where she is, and in the world when she walks to it. Day 6's man
## shouting and day 7's van are rigged the same way and laid just ahead of her instead
## (`tests/test_day6_yeller_met.gd`, `tests/test_day7_van.gd`).
func _test_after_the_mark_the_task_row_is_put_on_her_route(t: TestRunner) -> void:
	_a_mark_puts_a_place_on_her_route(t, 11, "loudspeaker", ResistanceSteps.MAST_WITHIN_THE_NEXT)

## **A place marble that cannot be sited holds nothing up.** Day 11's case: the return's patrols are
## rigged, and a mast is the next marble in front of them; the siting refuses it for the whole walk.
## The mast is handed to her walk to site, unplaced, and every return patrol still comes behind it,
## while the refused siting is asked once a look (`EventDirector.ON_HER_WAY_LOOK`) rather than on
## every frame. Holding the head of the queue until it found a site, the mast would stop every event
## behind it.
func _test_a_place_that_cannot_be_sited_holds_nothing_up(t: TestRunner) -> void:
	var day := 11
	var map := _streets()
	# A siting that refuses every place, as the real one does when she is off the day's routes or
	# walking home inside the streaming band of the branch's end.
	var siting := FakeWalkSiting.new()
	var director := EventDirector.new(Shipped.rows(), map)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("route-bag:refused:ahead:%d" % SEED)
	# The day's own moments play no part: the return's patrols and the mast are owed below.
	director.start_day(day, FakeWalkEvents.new().set_plans([] as Array[EventPlan]), rng,
			DaySpec.DirectorSends.THE_DAYS_ROWS, siting)
	director.owe_the_return(day, 0)
	var mast: Array[String] = ["loudspeaker"]
	director.rig_her_route(mast, 1, 0, siting)
	var count: int = EventDirector.RETURN_PATROLS_PER_ACT[Tuning.act_for_day(day) - 1]
	t.check(count > 0 and director.route_bag().peek() == "loudspeaker",
			"day %d owes %d return patrols, and a mast is the next marble in front of them" % [day, count])
	var at := CrowdLanes.arterial_pavement(map)
	at.y = map.world_size().y * 0.5
	var velocity := Vector2(0.0, -Tuning.WALK_SPEED)
	var y_max: float = map.world_size().y
	var met: Array[String] = []
	var walked := 0.0
	while walked < 300.0 and met.count("police_patrol") < count:
		director.site_what_is_on_her_way(STEP, at, velocity)
		var due := director.due(STEP, at, velocity)
		if not due.is_empty():
			met.append((due[0] as EventDef).id())
		at += velocity * STEP
		if at.y < 0.0 or at.y > y_max:
			velocity.y = -velocity.y
			at.y = clampf(at.y, 0.0, y_max)
		walked += STEP
	t.check(director.route_bag().peek() != "loudspeaker" and not siting.asked.is_empty(),
			"the mast was handed to her walk to site (its marble is drawn and the siting was asked for it)")
	t.check(met.count("police_patrol") == count,
			"every return patrol still comes behind the mast that cannot be sited (%s)" % [met])
	var looks := int(walked / EventDirector.ON_HER_WAY_LOOK) + 1
	var asked_for_the_mast := 0
	for asked: EventPlan in siting.asked:
		if asked.row_id() == "loudspeaker":
			asked_for_the_mast += 1
	t.check(asked_for_the_mast > 0 and asked_for_the_mast <= looks,
			"the refused siting is asked on the look's cadence, %d times in %.0fs of walking"
			% [asked_for_the_mast, walked])

func _a_mark_puts_a_place_on_her_route(t: TestRunner, day: int, row: String, size: int) -> void:
	var run := RunCity.started_run(RUN_SEED)
	var city: City = RunCity.new_city(CITY_SCENE)
	t.add_child(city)
	RunCity.build(city, run, DrawnStreetMap.drawn(StreetMap.MAIN_ROAD, [], [], HOME_BLOCK, SWING_PARK_BLOCK,
			[MARK_ALLEY_BLOCK]))
	# What the events tell the run log: a place is put on her route when a line says so.
	var put_down: Array[String] = []
	RunCity.events(city).world.surroundings().tracing_to(RecordingTrace.new(put_down))
	var state := CityState.new()
	state.begin_day(city.map().plans_by_block(), day)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("route-bag:%d:%d:closures" % [SEED, day])
	city.start_day(state, day, rng)
	var events_rng := RandomNumberGenerator.new()
	events_rng.seed = hash("route-bag:%d:%d:events" % [SEED, day])
	var consumed: Array[String] = []
	RunCity.events(city).start_day(DaySpec.for_day(day), events_rng, consumed)

	var done: Array[int] = []
	for step in ResistanceSteps.all():
		if step.day < day:
			done.append(step.index)
	GivenRun.completed_steps(run, done)
	GivenRun.failed_steps(run, [])
	run.resistance().set_progress(0)
	var resistance := ResistanceDirector.new()
	var told: Array[String] = []
	resistance.use_trace(RecordingTrace.new(told))
	t.add_child(resistance)
	resistance.set_process(false)
	resistance.setup(Shipped.rows(), city.map(), run, RunCity.events(city),
			city.streets(), city.fronts(), city, null, RunCity.spawn_siting(city))
	var resistance_rng := RandomNumberGenerator.new()
	resistance_rng.seed = hash("route-bag:%d:%d:resistance" % [SEED, day])
	resistance.start_day(day, resistance_rng, 300.0)
	var mark := resistance.current_step()
	t.check(mark != null and mark.is_pickup and mark.day == day, "day %d opens on its mark" % day)
	if mark:
		resistance.contact().complete_now()
	var rigged := _the_rigged_bag(told)
	t.check(rigged.size() == size and rigged.count(row) == 1,
			"day %d: reading the mark rigs her route with a bag of %d holding one %s (%s)"
			% [day, size, row, rigged])
	resistance.free()

	var path := _the_longest_route(city)
	var player := Stroller.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	# Not the viewport's current camera, so what she sees is drawn from her own position
	# (`Stroller.view_centre_of()`): no frame runs here to move a current one off the origin,
	# which would put every place down her line out of sight.
	camera.enabled = false
	player.add_child(camera)
	t.add_child(player)
	player.set_physics_process(false)
	RunCity.events(city).use_player(player)
	t.check(path.size() >= 2 and RunCity.events(city).world.has_player(), "a route to walk and her on it")
	if path.size() < 2:
		player.free()
		city.free()
		return
	var index := 0
	var direction := 1
	player.global_position = path[0]
	var handed := 0
	var placed: Array[EventPlan] = []
	var her_at_siting := Vector2.INF
	var in_the_world_when_put := true
	var walked := 0.0
	while (handed < size or placed.is_empty()) and walked < 600.0:
		var next: Vector2 = path[index + direction] if index + direction >= 0 \
				and index + direction < path.size() else Vector2.INF
		if next == Vector2.INF:
			direction = -direction
			continue
		var toward := next - player.global_position
		if toward.length() < Tuning.WALK_SPEED * STEP:
			player.global_position = next
			index += direction
			continue
		player.velocity = toward.normalized() * Tuning.WALK_SPEED
		var owed_before := RunCity.events(city).owed_ahead()
		var plans_before := RunCity.events(city).plans().size()
		# The tick's stretch from her camera's view to what is owed, in the tick's own order.
		RunCity.events(city).step_what_is_ahead(STEP)
		if RunCity.events(city).owed_ahead() < owed_before:
			handed += 1
		# Only the place her route's marble handed to her walk: a unit the siting drew round its
		# pick may have drawn the same row, a place of its own.
		for plan: EventPlan in RunCity.events(city).plans().slice(plans_before):
			if plan.row_id() == row and PutOnHerRoute.says(put_down, city.map(), plan):
				placed.append(plan)
				her_at_siting = player.global_position
				in_the_world_when_put = plan.is_in_the_world()
		player.global_position += player.velocity * STEP
		walked += STEP
	t.check(placed.size() == 1, "day %d: and one %s is put on her route by her route's marble (%d)"
			% [day, row, placed.size()])
	if placed.size() == 1:
		var plan := placed[0]
		var map := city.map()
		var tile := map.world_to_tile(plan.placed_at())
		# Day 6's man shouting is sited on the street she is walking, inside the streaming band and
		# in the world at once (`WalkSiting.lay_ahead()`), not on the day's route band:
		# `tests/test_day6_yeller_met.gd` holds where he stands. The route band's claims are the mast's.
		if row != "homeless_yeller":
			t.check(not city.streets().route_tree().branches_on(tile).is_empty(),
					"day %d: it stands on ground the day's routes run along" % day)
			t.check(plan.placed_at().distance_to(her_at_siting) >= Tuning.EVENT_STREAM_RADIUS,
					"day %d: it is put past the streaming band, so it is never seen to appear (%.0fpx)"
					% [day, plan.placed_at().distance_to(her_at_siting)])
		var grid := ReachabilityGrid.build(map)
		var reached := grid.flood([map.world_to_tile(her_at_siting)])
		t.check(grid.reaches(tile, {}, reached), "day %d: she can walk to it from where she was" % day)
		if row == "loudspeaker":
			t.check(plan.mast_id() == DawnMasts.added_mast_id(plan.placed_at()),
					"a mast put on her route is a mast the day can silence, named by its foot")
			t.check(MastSites.is_eligible(Shipped.rows(), plan.placed_at(), map),
					"a mast put on her route stands where a mast site may (off the home street)")
		t.check(not in_the_world_when_put,
				"day %d: it is not in the world at the moment it is put down, while she is far from it"
				% day)
		RunCity.events(city).stream_around(plan.placed_at())
		t.check(plan.is_in_the_world() and is_instance_valid(RunCity.events(city).event_of(plan)),
				"day %d: and it is in the world once she walks to it" % day)
	player.free()
	city.free()

## The marbles of the bag the resistance director says it rigged her route with, off its line in the
## run log ("the next N on her route are drawn from a rigged bag: a, b"); empty when it said none.
func _the_rigged_bag(told: Array[String]) -> Array:
	var marker := "drawn from a rigged bag: "
	for line in told:
		var at := line.find(marker)
		if at >= 0:
			return Array(line.substr(at + marker.length()).split(", "))
	return []

## The cell centres of the day's longest route, from the doorstep end out — the walk she takes.
func _the_longest_route(city: City) -> Array[Vector2]:
	var tree := city.streets().route_tree()
	var longest: Array = []
	for branch in tree.branches():
		for route: Array in branch.routes:
			if route.size() > longest.size():
				longest = route
	var points: Array[Vector2] = []
	for i in range(longest.size() - 1, -1, -1):
		points.append(tree.cell_centre(longest[i]))
	return points
