class_name TutorialWalks
extends RefCounted
## **The run's laid tutorial walks, each as the route it is**: one `TutorialRoute` for each walk the
## generator laid (`TutorialGround.walks()`: day 1's four lesson streets to the first park, and day
## 2's, which is those streets and one more to the second park), each built with its own lessons
## (`TutorialLessons.layout_for()`). Derived once, in the composition root (`main._build_the_city()`), and
## handed to `City`, which hands the day's route on (`City.start_day()`); nothing derives a
## route a second time. A city with no ground (a scene recipe's, a hand-built test map) has none.

## The route of each walk the map's ground lays, keyed by `DaySpec.TutorialWalk`; a walk that does
## not stand on the map has no entry.
var _routes: Dictionary[DaySpec.TutorialWalk, TutorialRoute] = {}

## The walks `map`'s laid ground names, the first it lays being `FIRST` and the second `SECOND`;
## none for a map with no ground.
static func on(map: CityMap) -> TutorialWalks:
	var found := TutorialWalks.new()
	var ground := map.tutorial_ground()
	if ground == null:
		return found
	var kinds: Array[DaySpec.TutorialWalk] = [DaySpec.TutorialWalk.FIRST,
			DaySpec.TutorialWalk.SECOND]
	var laid := ground.walks()
	for index in mini(laid.size(), kinds.size()):
		found._routes[kinds[index]] = TutorialRoute.on(map, laid[index],
				TutorialLessons.layout_for(kinds[index]))
	return found

## The route of `walk`, null for no walk, for a walk the ground does not lay and for one that does
## not stand on the map.
func route_for(walk: DaySpec.TutorialWalk) -> TutorialRoute:
	return _routes.get(walk) as TutorialRoute
