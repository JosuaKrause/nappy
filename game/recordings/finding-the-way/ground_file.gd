extends "res://game/recordings/facts/city_file.gd"
## What stands on a city's ground once a day has started, as one line of JSON: what `tests/old_game` lays on the city's
## file again, and holds to what the old map then answers.


## `laid` is the city as it was made, `city` the one the day stands in, `walk` her way as `[place, going]` pairs.
## `fence` is the park the run remembered as fenced when the day was dawned and `fence_act` the act it chose it in,
## which is what the dawn is handed: a fence of an earlier act stands no longer and still keeps another from being
## chosen.
func ground(city: City, laid: CityMap, state: CityState, calendar: RunCalendar, fence: Vector2i, fence_act: int,
		walk: Array) -> String:
	var map := city.map()
	var closures: Array[RoadClosure] = city.streets().closures()
	var streets: Array = closures.filter(func(closure: RoadClosure) -> bool: return not closure is ParkClosure)
	var region := city.streets().siting_region()
	if region != null:
		region = region.laid_on(map)
	var changed: Array = []
	var types := map.tile_types()
	var before := laid.tile_types()
	for index in types.size():
		if types[index] != before[index]:
			changed.append(Vector2i(index, types[index]))
	var blocked: BlockedLayer = map._blocked
	var owners: Array = blocked._owners.keys()
	var discs: Array = []
	if region != null:
		for i in region.centres.size():
			discs.append([region.centres[i], region.radii[i]])
	var fields: Array[String] = [
		_named("state", JSON.stringify(state.snapshot())),
		_named("act", str(calendar.current_act())),
		_named("spent", _list(calendar.settled_this_act(), _cell)),
		_named("fenced", _cell(fence) if fence != Vector2i(-1, -1) else "null"),
		_named("fenced_act", str(fence_act)),
		_named("changed", _list(changed, _cell)),
		_named("held", _pairs(map.held_streets()._reasons, _street, _whole)),
		_named("soft", _list(map.soft_sealed_tiles().keys(), _cell)),
		_named("closures", _list(streets, _a_closure)),
		_named("dug", _list(city._roads_dug_up(closures), _a_pit)),
		_named("closed", _list(map.closed_tile_set().keys(), _cell)),
		_named("bodies", _list(owners, _a_body.bind(blocked))),
		_named("body_tiles", _list(blocked._bodies.keys(), _cell)),
		_named("staying", _list(blocked._staying.keys(), _cell)),
		_named("walker_ground", _list(blocked._walker_ground.keys(), _cell)),
		_named("walled", _list(region.walled_alleys if region != null else [], _cells)),
		_named("discs", _list(discs, _a_disc)),
		_named("walk", _list(walk, _a_step)),
	]
	return "{%s}" % ",".join(fields)


func _a_closure(closure: RoadClosure) -> String:
	return "[%s,%s]" % [_text(str(RoadClosure.Kind.keys()[closure.kind()])), _street(closure.street_key())]


func _a_pit(road: RoadDugUp) -> String:
	return _list(road.tiles(), _cell)


func _a_body(owner: int, blocked: BlockedLayer) -> String:
	var shut: ShutLanes = blocked._shut_by[owner]
	return "[%s,%s,%s]" % [_yes(blocked._giving_way.has(owner)), _list(blocked._owners[owner], _cell),
		_list(shut.walkers(), _cell)]


func _a_disc(disc: Array) -> String:
	return "[%s,%s]" % [_place(disc[0]), _bits(disc[1])]


func _a_step(step: Array) -> String:
	return "[%s,%s]" % [_place(step[0]), _place(step[1])]
