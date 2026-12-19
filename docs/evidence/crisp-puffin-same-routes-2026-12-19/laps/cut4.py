import re,sys
p=sys.argv[1]
s=open(p).read()
def sub(old,new,count=1):
    global s
    assert old in s, old
    s=s.replace(old,new,count)

# helper
sub("var _grid: ReachabilityGrid\n", "var _grid: ReachabilityGrid\nstatic var laps := {}\nstatic func lap(n: String, since: int) -> void:\n\tvar d: Array = laps.get(n, [0, 0])\n\td[0] += Time.get_ticks_usec() - since\n\td[1] += 1\n\tlaps[n] = d\n", 1)
# for_day total, with parts
sub("""	var rng := RandomNumberGenerator.new()
	rng.seed = hash("routes:%d:%d" % [map.city_seed(), day])
	var tree := RouteTree.new()
	tree._ends_at_areas = ends_at_areas
	tree._tutorial = tutorial
	_grow_into(tree, map, ClosurePlanner.home_street(map), _growable_areas(map),
			map.blocked_segments(), _lattice_grid(map), rng)
	if day == Tuning.POWER_STATION_DAY and map.has_power_station():
		tree._grow_a_spur_to(map.rect_tiles(map.power_station_door_tiles()))
	return tree""","""	var t0 := Time.get_ticks_usec()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("routes:%d:%d" % [map.city_seed(), day])
	var tree := RouteTree.new()
	tree._ends_at_areas = ends_at_areas
	tree._tutorial = tutorial
	var t1 := Time.get_ticks_usec()
	var hs := ClosurePlanner.home_street(map)
	lap("a_home_street", t1)
	t1 = Time.get_ticks_usec()
	var ga := _growable_areas(map)
	lap("a_growable_areas", t1)
	t1 = Time.get_ticks_usec()
	var bs := map.blocked_segments()
	lap("a_blocked_segments", t1)
	t1 = Time.get_ticks_usec()
	var gr := _lattice_grid(map)
	lap("a_lattice_grid", t1)
	t1 = Time.get_ticks_usec()
	_grow_into(tree, map, hs, ga, bs, gr, rng)
	lap("a_grow_into", t1)
	if day == Tuning.POWER_STATION_DAY and map.has_power_station():
		tree._grow_a_spur_to(map.rect_tiles(map.power_station_door_tiles()))
	lap("TOTAL for_day", t0)
	return tree""")
sub("""	for area in areas:
		var bars := tree._bars_for(map, area)
		tree._area_streets.merge(bars.street_keys)
		tree._spare(map, bars)
""","""	var tb := Time.get_ticks_usec()
	for area in areas:
		var bars := tree._bars_for(map, area)
		tree._area_streets.merge(bars.street_keys)
		tree._spare(map, bars)
	lap("b_bars_all_areas", tb)
""")
sub("""	var taught := tree._grow_the_tutorial(map, areas)
	for area in tree._in_a_rolled_order(areas, rng):
		if area.block != taught:
			tree._grow_a_branch(map, area, rng)
	tree._grow_the_trunk()
	return tree""","""	var tt := Time.get_ticks_usec()
	var taught := tree._grow_the_tutorial(map, areas)
	lap("c_tutorial", tt)
	tt = Time.get_ticks_usec()
	for area in tree._in_a_rolled_order(areas, rng):
		if area.block != taught:
			tree._grow_a_branch(map, area, rng)
	lap("d_branches", tt)
	tt = Time.get_ticks_usec()
	tree._grow_the_trunk()
	lap("e_trunk", tt)
	return tree""")
sub("""	var sources := _starts_of(map, area, bars)
	if sources.is_empty():
		return Growth.NO_WAY
	var colour := _branches.size()
	var first := _walk_home(sources, colour, bars, rng)
""","""	var t0 := Time.get_ticks_usec()
	var sources := _starts_of(map, area, bars)
	lap("f_starts_of (incl reach)", t0)
	if sources.is_empty():
		return Growth.NO_WAY
	var colour := _branches.size()
	t0 = Time.get_ticks_usec()
	var first := _walk_home(sources, colour, bars, rng)
	lap("g_walk_home", t0)
""")
sub("""	branch.routes.append(_adopt(first, colour, _ends_at_areas))
	# Probe two""","""	t0 = Time.get_ticks_usec()
	branch.routes.append(_adopt(first, colour, _ends_at_areas))
	lap("i_adopt", t0)
	# Probe two""")
sub("""	var second := _shortest_home(sources, colour, bars)
	if not _is_no_route(second):
		branch.routes.append(_adopt(second, colour, _ends_at_areas))""","""	t0 = Time.get_ticks_usec()
	var second := _shortest_home(sources, colour, bars)
	lap("h_shortest_home", t0)
	if not _is_no_route(second):
		t0 = Time.get_ticks_usec()
		branch.routes.append(_adopt(second, colour, _ends_at_areas))
		lap("i_adopt", t0)""")
sub("""func _steps_into() -> Array[Array]:
""","""func _steps_into() -> Array[Array]:
	var t0 := Time.get_ticks_usec()
	var r := _steps_into2()
	lap("f3_steps_into", t0)
	return r

func _steps_into2() -> Array[Array]:
""")
sub("""	bars.reach_is_known = true
	bars.steps_from.clear()""","""	var t0 := Time.get_ticks_usec()
	bars.reach_is_known = true
	bars.steps_from.clear()""")
sub("""			bars.reach[from] = 1
			queue.append(from)
""","""			bars.reach[from] = 1
			queue.append(from)
	lap("f2_reach_home", t0)
""")
sub("""func _ways_uncached(node: int) -> Array:
	var found: Array = []""","""func _ways_uncached(node: int) -> Array:
	var t0 := Time.get_ticks_usec()
	var found: Array = []""")
sub("""		if not _kept.has(edge[0]) and not _is_off_the_growths_graph(edge[2], true):
			found.append(edge)
	return found""","""		if not _kept.has(edge[0]) and not _is_off_the_growths_graph(edge[2], true):
			found.append(edge)
	lap("w_ways_uncached", t0)
	return found""")
sub("""func _end_is_clear(node: int, bars: AreaBars, path: Array[int]) -> bool:
	if bars == null or _home.has(node):
		return true""","""func _end_is_clear(node: int, bars: AreaBars, path: Array[int]) -> bool:
	var t0 := Time.get_ticks_usec()
	var r := _end_is_clear2(node, bars, path)
	lap("m_end_is_clear", t0)
	return r

func _end_is_clear2(node: int, bars: AreaBars, path: Array[int]) -> bool:
	if bars == null or _home.has(node):
		return true""")
sub("""func _resettle_the_tails() -> void:
	_tail.clear()""","""func _resettle_the_tails() -> void:
	var t0 := Time.get_ticks_usec()
	_resettle2()
	lap("t_resettle_tails", t0)

func _resettle2() -> void:
	_tail.clear()""")
open(p,'w').write(s)
