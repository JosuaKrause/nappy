extends RefCounted
## **Day 1's dog-walker decision is made twice before her door, on the tutorial route, whether she walks or runs it**
## *(PLAYTEST-05 6: the dog-walker decision has to be made at least twice on day one)*: she walks
## the route to the tutorial park and back, and meets lesson (3)'s dog walker on its street on her
## way out, and the rig's second on her walk home, each close enough to pass (`within_its_reach()`),
## with her camera leading her as it does in play, since what is out of her sight is judged against
## it. The director sends both (`EventDirector._send_the_lessons_dog_walker()`) and the events create
## each on the path it sent (`EventsAhead._send_down_her_line()`); only a dog walker the director
## sent counts, never one placed at dawn.
##
## **The first is in her view before she comes to the junction box before its street**, where that
## street's crosswalk is, so that she has the box's length to read him and cross, on every seed: she is
## still short of the box (and not on his street) when it first comes into view.
##
## **The second is sent as it was before the first's head start**: the walk home comes nearest to him at
## `HOME_NEAREST` px (walking, running), the same on every seed, so a change to the walk out cannot move
## where the walk home meets him unseen.
##
## **Combined, and on real cities, for a stated reason**: the guarantee is a day's, made by the
## tutorial route (`TutorialRoute`), the director's hold on it and the events' creation together,
## and met only on a walk; a realistic walk needs what only the generator gives (a home, the route
## to its park, the streets the line runs down). The walk is `tests/tutorial_walk_rig.gd`'s, over
## the city suites' seeds; `tests/probes/grassy_beaver_dog_walkers.gd` counts more.

const Rig := preload("res://tests/tutorial_walk_rig.gd")

## Where she comes nearest to the second dog walker, by pace, as the walk rig measures it with his send as it is
## before lesson (3)'s first walker is sent early.
const HOME_NEAREST := {"walks": 3.2, "runs": 4.0}

func run(t: TestRunner) -> void:
	var walked := 0
	var reach := within_its_reach()
	for pace: Array in [["walks", Tuning.WALK_SPEED], ["runs", Tuning.RUN_SPEED]]:
		walked += _walk_the_seeds(t, str(pace[0]), float(pace[1]), reach)
	t.check(walked > 0, "there were tutorial routes to walk (%d)" % walked)

## Every seed's walk at `speed`: the number of seeds that had a route.
func _walk_the_seeds(t: TestRunner, pace: String, speed: float, reach: float) -> int:
	var walked := 0
	for seed_value in Rig.seeds():
		var met := Rig.walk(t, seed_value, Rig.AS_IN_PLAY, speed)
		if met.is_empty():
			continue
		walked += 1
		var out_on_three := INF
		var home := INF
		var short_of_the_box := true
		for seen: Dictionary in met:
			if not bool(seen.get("sent", false)):
				continue
			var nearest := float(seen["nearest"])
			if seen["where"] == Rig.OUT_ON_THREE:
				out_on_three = minf(out_on_three, nearest)
				short_of_the_box = short_of_the_box and bool(seen["short_of_the_box"])
			elif seen["where"] == Rig.HOME:
				home = minf(home, nearest)
		t.check(out_on_three <= reach,
				"seed %d, she %s: she meets lesson (3)'s dog walker, sent, on its street on her way to the park (%s)"
				% [seed_value, pace, met])
		t.check(short_of_the_box,
				"seed %d, she %s: lesson (3)'s dog walker comes into her view while she is short of the junction box before its street (%s)"
				% [seed_value, pace, met])
		t.check(absf(home - float(HOME_NEAREST[pace])) < 1.0,
				"seed %d, she %s: the second dog walker is met as before (nearest %.1f px, %.1f before) (%s)"
				% [seed_value, pace, home, float(HOME_NEAREST[pace]), met])
		t.check(home <= reach,
				"seed %d, she %s: she meets a second sent dog walker on her walk home, before her door (%s)"
				% [seed_value, pace, met])
	return walked

## **How near a dog walker comes for her to have met it**: inside its field
## (`EventDef.field_reach()`), where passing it is a decision rather than scenery across the street.
static func within_its_reach() -> float:
	return Shipped.rows().by_id(Rig.ROW).field_reach()
