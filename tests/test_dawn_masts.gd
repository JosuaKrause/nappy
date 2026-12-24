extends RefCounted
## `DawnMasts`, the masts' dawn phase: where it stands no mast because a parked vehicle, put down
## before it, is on the ground. Run on a hand street map, with the run's sites handed in as two
## points of sidewalk and the vehicle handed in as what stands for the day, as the dawn is handed
## the seals. The context is built as the game builds it, with a walk that is no walk
## (`RouteSource`) and no calm area, since the phase reads neither. Where the sites are is
## `tests/test_masts.gd`'s, and what a planned day stands on them `tests/test_events_scheduler.gd`'s.

## The vehicle a seal puts down.
const VAN := "moving_van"
## Sidewalk tiles of the hand map's first block, far apart along one street.
const UNDER_THE_VAN := Vector2i(16, 0)
const CLEAR := Vector2i(48, 0)

func run(t: TestRunner) -> void:
	_test_a_sites_mast_gives_way_to_a_parked_vehicle(t)
	_test_a_queued_mast_gives_way_to_a_parked_vehicle(t)

## The plans the phase adds on `map`, `standing` standing for the day and `scars` left by the run.
static func _planned(map: CityMap, sites: Array[MastSites.Site], standing: Array[EventPlan],
		scars: Array[Dictionary] = []) -> Array[EventPlan]:
	var context := DawnContext.new(Shipped.rows(), DaySpec.for_day(Tuning.MAST_FIRST_DAY), 1, map,
			RouteSource.new(), FakeCalmAreas.new(), null, Callable())
	context.use_the_run([], scars, 0)
	context.use_what_stands(standing)
	context.use_mast_sites(sites)
	DawnMasts.new().run(context)
	return context.events().placements()

## Two sites, a van over the first: that site's mast is not planned and the other's is, and with
## no van both are.
func _test_a_sites_mast_gives_way_to_a_parked_vehicle(t: TestRunner) -> void:
	var map := StreetMap.full()
	var sites: Array[MastSites.Site] = [MastSites.Site.new("mast_0", map.tile_to_world(UNDER_THE_VAN)),
			MastSites.Site.new("mast_1", map.tile_to_world(CLEAR))]
	var standing: Array[EventPlan] = [EventPlan.new(Shipped.rows().by_id(VAN),
			map.tile_to_world(UNDER_THE_VAN))]
	var open := _planned(map, sites, [] as Array[EventPlan])
	t.check(open.size() == 2, "with nothing standing both sites have their mast (%d)" % open.size())
	var planned := _planned(map, sites, standing)
	t.check(planned.size() == 1 and planned[0].mast_id() == "mast_1",
			"a van on a site's ground takes that site's mast alone (%d planned)" % planned.size())

## A mast she silenced, planned again from its scar, is a mast like any other to a van on its foot.
func _test_a_queued_mast_gives_way_to_a_parked_vehicle(t: TestRunner) -> void:
	var map := StreetMap.full()
	var foot := map.tile_to_world(UNDER_THE_VAN)
	var scars: Array[Dictionary] = [{
		"id": DawnMasts.SILENCED_MAST, "position": foot, "since_day": 1}]
	var no_sites: Array[MastSites.Site] = []
	var standing: Array[EventPlan] = [EventPlan.new(Shipped.rows().by_id(VAN), foot)]
	var open := _planned(map, no_sites, [] as Array[EventPlan], scars)
	t.check(open.size() == 1, "with nothing standing the silenced mast is planned again (%d)"
			% open.size())
	var planned := _planned(map, no_sites, standing, scars)
	t.check(planned.is_empty(), "a van on its foot takes it for the day (%d planned)" % planned.size())
