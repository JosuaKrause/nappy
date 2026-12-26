"""Turns every place-to-tile conversion of the city over to TileGrid (prototype)."""
import re,sys
from pathlib import Path
R=Path(sys.argv[1])/"src"
T="Tuning.TILE_SIZE"
def sub(f,pairs):
    p=R/f; s=p.read_text()
    for a,b in pairs:
        n=s.count(a)
        if n==0: print("MISSING",f,repr(a)[:90]); continue
        s=s.replace(a,b)
    p.write_text(s)
fT="float(Tuning.TILE_SIZE)"
sub("world/world_map.gd",[
 ("return Vector2i(floori(world_position.x / Tuning.TILE_SIZE),\n\t\t\tfloori(world_position.y / Tuning.TILE_SIZE))","return TileGrid.tile(world_position)"),
 ("return (Vector2(tile) + Vector2(0.5, 0.5)) * Tuning.TILE_SIZE","return TileGrid.middle(tile)"),
 ("\treturn tile_of(world_position)\n","\treturn Vector2i((world_position / 32.0).floor())\n"),
 ("\treturn centre_of(tile)\n","\treturn (Vector2(tile) + Vector2(0.5, 0.5)) * 32.0\n"),
 ("\tvar tile_size := float(Tuning.TILE_SIZE)\n\tvar step := Vector2i","\tvar gx := _columns()\n\tvar gy := _rows()\n\tvar step := Vector2i"),
 ("\tvar tile_size := float(Tuning.TILE_SIZE)\n\tvar x := floori(from.x / tile_size)\n\tvar y := floori(from.y / tile_size)","\tvar gx := _columns()\n\tvar gy := _rows()\n\tvar x := gx.at(from.x)\n\tvar y := gy.at(from.y)"),
 ("\tvar next_x := INF\n\tvar each_x := INF\n","\tvar next_x := INF\n"),("\tvar next_y := INF\n\tvar each_y := INF\n","\tvar next_y := INF\n"),
 ("\t\tnext_x = (float(tile.x + maxi(step.x, 0)) * tile_size - from.x) / delta.x\n\t\teach_x = tile_size / absf(delta.x)","\t\tnext_x = (gx.px(tile.x + maxi(step.x, 0)) - from.x) / delta.x"),
 ("\t\tnext_y = (float(tile.y + maxi(step.y, 0)) * tile_size - from.y) / delta.y\n\t\teach_y = tile_size / absf(delta.y)","\t\tnext_y = (gy.px(tile.y + maxi(step.y, 0)) - from.y) / delta.y"),
 ("\t\tnext_x = (float(x + maxi(step_x, 0)) * tile_size - from.x) / delta.x\n\t\teach_x = tile_size / absf(delta.x)","\t\tnext_x = (gx.px(x + maxi(step_x, 0)) - from.x) / delta.x"),
 ("\t\tnext_y = (float(y + maxi(step_y, 0)) * tile_size - from.y) / delta.y\n\t\teach_y = tile_size / absf(delta.y)","\t\tnext_y = (gy.px(y + maxi(step_y, 0)) - from.y) / delta.y"),
 ("\t\t\ttile += step\n\t\t\tnext_x += each_x\n\t\t\tnext_y += each_y","\t\t\ttile += step\n\t\t\tnext_x = (gx.px(tile.x + maxi(step.x, 0)) - from.x) / delta.x\n\t\t\tnext_y = (gy.px(tile.y + maxi(step.y, 0)) - from.y) / delta.y"),
 ("\t\t\ttile.x += step.x\n\t\t\tnext_x += each_x","\t\t\ttile.x += step.x\n\t\t\tnext_x = (gx.px(tile.x + maxi(step.x, 0)) - from.x) / delta.x"),
 ("\t\t\ttile.y += step.y\n\t\t\tnext_y += each_y","\t\t\ttile.y += step.y\n\t\t\tnext_y = (gy.px(tile.y + maxi(step.y, 0)) - from.y) / delta.y"),
 ("\t\t\tx += step_x\n\t\t\ty += step_y\n\t\t\tnext_x += each_x\n\t\t\tnext_y += each_y","\t\t\tx += step_x\n\t\t\ty += step_y\n\t\t\tnext_x = (gx.px(x + maxi(step_x, 0)) - from.x) / delta.x\n\t\t\tnext_y = (gy.px(y + maxi(step_y, 0)) - from.y) / delta.y"),
 ("\t\t\tx += step_x\n\t\t\tnext_x += each_x","\t\t\tx += step_x\n\t\t\tnext_x = (gx.px(x + maxi(step_x, 0)) - from.x) / delta.x"),
 ("\t\t\ty += step_y\n\t\t\tnext_y += each_y","\t\t\ty += step_y\n\t\t\tnext_y = (gy.px(y + maxi(step_y, 0)) - from.y) / delta.y"),
 ("\tvar tile_size := float(Tuning.TILE_SIZE)\n\tvar low := Vector2(tile) * tile_size\n\tvar high := low + Vector2(tile_size, tile_size)","\tvar low := Vector2(_columns().px(tile.x), _rows().px(tile.y))\n\tvar high := Vector2(_columns().px(tile.x + 1), _rows().px(tile.y + 1))"),
 ("func size_in_tiles() -> Vector2i:","func _columns() -> TileGrid.Axis:\n\treturn TileGrid.axis(false, false)\n\nfunc _rows() -> TileGrid.Axis:\n\treturn TileGrid.axis(true, false)\n\nfunc size_in_tiles() -> Vector2i:"),
])
p=R/"city/city_map.gd"; s=p.read_text()
s=s.replace("return Vector2(_size) * Tuning.TILE_SIZE","return TileGrid.corner(_size)")
s=s.replace("\treturn at - Vector2(inward) * (tiles_to_the_road * Tuning.TILE_SIZE)","\treturn tile_to_world(tile - inward * tiles_to_the_road) + at - tile_to_world(tile)")
s+='''
func world_to_tile(world_position: Vector2) -> Vector2i:
	return TileGrid.tile(world_position)

func tile_to_world(tile: Vector2i) -> Vector2:
	return TileGrid.middle(tile)

func tile_rect_to_world(rect: Rect2i) -> Rect2:
	return TileGrid.rect(rect)

func _columns() -> TileGrid.Axis:
	return TileGrid.axis(false)

func _rows() -> TileGrid.Axis:
	return TileGrid.axis(true)
'''
p.write_text(s)
V="_lane.is_vertical()"
sub("city/city_map.gd",[
 ("\t\tvar band_start := (street.start_of(corridor) + street.road_start()) * tile","\t\tvar band_start := TileGrid.px(not vertical, street.start_of(corridor) + street.road_start())"),
 ("\t\t\tvar along_px := (along_tile + 0.5) * tile","\t\t\tvar along_px := TileGrid.mid(vertical, along_tile)"),
 ("\tvar tile := float(Tuning.TILE_SIZE)\n\tfor span in _precinct_spans:","\tfor span in _precinct_spans:"),
])
sub("city/shut_lanes.gd",[
 ("floori(along / Tuning.TILE_SIZE)","TileGrid.at(vertical, along)"),
 ("floori((along - reach) / Tuning.TILE_SIZE)","TileGrid.at(vertical, along - reach)"),
 ("floori((along + reach) / Tuning.TILE_SIZE)","TileGrid.at(vertical, along + reach)"),
 ("(row + 0.5) * Tuning.TILE_SIZE","TileGrid.mid(vertical, row)")])
sub("city/street_lattice.gd",[
 ("Vector2i(floori(at.x / Tuning.TILE_SIZE), floori(at.y / Tuning.TILE_SIZE))","TileGrid.tile(at)"),
 ("\treturn float(_sidewalk * Tuning.TILE_SIZE)","\treturn minf(_up.walk_px(), _across.walk_px())"),
 ("\treturn float((_sidewalk - 1) * Tuning.TILE_SIZE)","\treturn sidewalk_px() * float(_sidewalk - 1) / float(_sidewalk)"),
 ("\treturn float(_widest * Tuning.TILE_SIZE)","\treturn maxf(_up.width_px(), _across.width_px())"),
 ("\treturn float(maxi(_up_period, _across_period) * Tuning.TILE_SIZE)","\treturn maxf(_up.period_px(), _across.period_px())"),
])
p=R/"city/street_lattice.gd"; s=p.read_text()
i=s.index("\tvar into := float(offset) + fposmod(coordinate"); j=s.index("* Tuning.TILE_SIZE",i)+len("* Tuning.TILE_SIZE")
s=s[:i]+'''\tvar low := TileGrid.px(not vertical, floori(float(TileGrid.at(not vertical, coordinate) - offset)))
	var into := coordinate - low
	var line := street.width_px() * 0.5 if to_the_middle \\
			else street.walk_px() if into < street.width_px() * 0.5 \\
			else street.width_px() - street.walk_px()
	return at + (Vector2.RIGHT if vertical else Vector2.DOWN) * (line - into)'''+s[j:]
p.write_text(s)
sub("city/street_section.gd",[
 ("float(road_start() * Tuning.TILE_SIZE)","across_px(road_start())"),("float(road_end() * Tuning.TILE_SIZE)","across_px(road_end())"),
 ("float(offset * Tuning.TILE_SIZE), float((offset + 1) * Tuning.TILE_SIZE)","across_px(offset), across_px(offset + 1)"),
 ("return float(_width * Tuning.TILE_SIZE)","return across_px(_width)"),
 ("return float(_road * Tuning.TILE_SIZE)","return across_px(road_end()) - across_px(road_start())"),
 ("return float(_period * Tuning.TILE_SIZE)","return across_px(_period)"),
 ("return float(index * _period * Tuning.TILE_SIZE)","return TileGrid.px(not _runs_up, index * _period)"),
 ("return float((index * _period + _width) * Tuning.TILE_SIZE)","return TileGrid.px(not _runs_up, index * _period + _width)"),
 ("return floori(place / float(_period * Tuning.TILE_SIZE))","return index_at(TileGrid.at(not _runs_up, place))"),
])
p=R/"city/street_section.gd"; s=p.read_text()
s+='''
## Px from the low edge of a street to the tile `offset` across it.
func across_px(offset: int) -> float:
	return TileGrid.px(not _runs_up, offset)

## One sidewalk's width, in px.
func walk_px() -> float:
	return across_px(_sidewalk)
'''
p.write_text(s)
sub("city/street_trees.gd",[
 ("((tree.position - Vector2.ONE * radius) / float(Tuning.TILE_SIZE)).floor()","TileGrid.tile(tree.position - Vector2.ONE * radius)"),
 ("((tree.position + Vector2.ONE * radius) / float(Tuning.TILE_SIZE)).floor()","TileGrid.tile(tree.position + Vector2.ONE * radius)"),
 ("(along_tile + 0.5) * float(Tuning.TILE_SIZE)","TileGrid.mid(not run.horizontal, along_tile)")])
sub("city/traffic_light.gd",[("lattice.box_middle(at_junction) * float(Tuning.TILE_SIZE)","TileGrid.rect(lattice.box_rect(at_junction)).get_center()")])
sub("crowd/car_free_start.gd",[("return Rect2(Vector2(tiles.position) * Tuning.TILE_SIZE, Vector2(tiles.size) * Tuning.TILE_SIZE)","return TileGrid.rect(tiles)")])
sub("crowd/car_strategy.gd",[
 ("floori(along / float(Tuning.TILE_SIZE))","TileGrid.at(_lane.is_vertical(), along)"),
 ("var edge := float(tile * Tuning.TILE_SIZE)","var edge := TileGrid.px(_lane.is_vertical(), tile)"),
 ("\t\tedge += float(Tuning.TILE_SIZE)","\t\tedge = TileGrid.px(_lane.is_vertical(), tile + 1)"),
 ("floori(_lane.position_across() / float(Tuning.TILE_SIZE))","TileGrid.at(not _lane.is_vertical(), _lane.position_across())")])
sub("crowd/car_turn.gd",[
 ("float((street.road_end() if turning > 0.0 else street.road_start()) * Tuning.TILE_SIZE)","street.across_px(street.road_end() if turning > 0.0 else street.road_start())"),
 ("float(street.start_of(band) + offset) * float(Tuning.TILE_SIZE)","street.start_px(band) + street.across_px(offset)")])
sub("crowd/crowd.gd",[
 ("range(ceili(along.x / Tuning.TILE_SIZE), floori(along.y / Tuning.TILE_SIZE))","range(TileGrid.at(vertical, along.x - 0.01) + 1, TileGrid.at(vertical, along.y))"),
 ("(tile + 0.5) * Tuning.TILE_SIZE","TileGrid.mid(vertical, tile)")])
sub("crowd/crowd_lanes.gd",[
 ("(offset + 0.5) * Tuning.TILE_SIZE","(street.across_px(offset) + street.across_px(offset + 1)) * 0.5"),
 ("floori(world_coordinate / Tuning.TILE_SIZE)","TileGrid.at(not street.runs_up(), world_coordinate)")])
sub("crowd/lane_mover.gd",[
 ("floori(_cross() / Tuning.TILE_SIZE)","TileGrid.at(not _vertical, _cross())"),
 ("floori(_along() / Tuning.TILE_SIZE)","TileGrid.at(_vertical, _along())"),
 ("\tvar low := float(band * Tuning.TILE_SIZE)\n\tvar on_y := _vertical == along_axis\n","\tvar on_y := _vertical == along_axis\n\tvar low := TileGrid.px(on_y, band)\n"),
 ("\t\t\tlow + float(Tuning.TILE_SIZE) - 1.0)","\t\t\tlow + TileGrid.size(on_y, band) - 1.0)"),
 ("floori((along - half) / float(Tuning.TILE_SIZE))","TileGrid.at(_vertical, along - half)"),
 ("floori((along + half) / float(Tuning.TILE_SIZE))","TileGrid.at(_vertical, along + half)"),
 ("\t\t\tvar low := float(band * Tuning.TILE_SIZE)","\t\t\tvar low := TileGrid.px(_vertical, band)"),
 ("low + float(Tuning.TILE_SIZE) - 1.0\n\t\ttile","low + TileGrid.size(_vertical, band) - 1.0\n\t\ttile"),
 ("(float(end.along) + 0.5) * Tuning.TILE_SIZE","TileGrid.mid(end.vertical, end.along)"),
 ("(along_tile + 0.5) * Tuning.TILE_SIZE","TileGrid.mid(_vertical, along_tile)")])
sub("crowd/walker_door_hold.gd",[("floori(across / float(Tuning.TILE_SIZE))","TileGrid.at(not vertical, across)")])
p=R/"crowd/walker_strategy.gd"; s=p.read_text()
s=s.replace("floori(_lane.position_along() / float(Tuning.TILE_SIZE))","TileGrid.at(_lane.is_vertical(), _lane.position_along())")
s=s.replace("\tvar tile := floori(along / Tuning.TILE_SIZE)","\tvar tile := TileGrid.at(_lane.is_vertical(), along)")
s=s.replace("floori(along / float(Tuning.TILE_SIZE))","TileGrid.at(vertical, along)")
s=s.replace("\tvar tile := float(Tuning.TILE_SIZE)\n","")
s=s.replace("Vector2(footway[0] * tile, (footway[footway.size() - 1] + 1) * tile)","Vector2(_lane.street().across_px(footway[0]), _lane.street().across_px(footway[footway.size() - 1] + 1))")
p.write_text(s)
sub("day/opening_shot.gd",[("park.get_center() * Tuning.TILE_SIZE","TileGrid.rect(Rect2i(park)).get_center()"),("lattice.box_middle(junctions[i]) * Tuning.TILE_SIZE","TileGrid.rect(lattice.box_rect(junctions[i])).get_center()")])
sub("events/data/event_def.gd",[("Vector2i(floori(at.x / Tuning.TILE_SIZE), floori(at.y / Tuning.TILE_SIZE))","TileGrid.tile(at)"),
 ("return float(_lattice.narrowest_street() * Tuning.TILE_SIZE) - _lattice.sidewalk_px() - Tuning.TILE_SIZE * 0.5","return minf(_lattice.up().width_px() - 1.25 * _lattice.up().walk_px(), _lattice.across().width_px() - 1.25 * _lattice.across().walk_px())")])
p=R/"events/model/body_stance.gd"; s=p.read_text()
s=s.replace("Vector2i(floori(kerb.x / Tuning.TILE_SIZE), floori(kerb.y / Tuning.TILE_SIZE))","TileGrid.tile(kerb)")
s=s.replace('''	var across := (float(offsets.x if vertical else offsets.y)
			+ fposmod(coordinate, float(Tuning.TILE_SIZE)) / float(Tuning.TILE_SIZE))''','''	var across := coordinate - street.start_px(street.index_at_px(coordinate))''')
s=s.replace("is_equal_approx(across, float(street.road_start()))","is_equal_approx(across, street.across_px(street.road_start()))").replace("is_equal_approx(across, float(street.road_end()))","is_equal_approx(across, street.across_px(street.road_end()))")
s=s.replace("\tvar band_offset := map.lattice().streets(x_offset >= 0).sidewalk_middle(offset)\n","\tvar street := map.lattice().streets(x_offset >= 0)\n\tvar band_offset := street.walk_px() * 0.5 if offset < street.road_start() else street.width_px() - street.walk_px() * 0.5\n")
s=s.replace("\tvar into := float(offset) + fposmod(coordinate, float(Tuning.TILE_SIZE)) / float(Tuning.TILE_SIZE)\n\treturn at + across * (band_offset - into) * Tuning.TILE_SIZE","\tvar into := coordinate - street.start_px(street.index_at_px(coordinate))\n\treturn at + across * (band_offset - into)")
p.write_text(s)
sub("events/model/day_units.gd",[("Rect2(Vector2(tiles.position) * Tuning.TILE_SIZE,\n\t\t\t\tVector2(tiles.size) * Tuning.TILE_SIZE)","TileGrid.rect(tiles)")])
sub("events/model/event_scheduler.gd",[("\t\t\treturn Tuning.TILE_SIZE * 0.5","\t\t\treturn band * 0.25"),("\t\t\treturn band - Tuning.TILE_SIZE * 0.5","\t\t\treturn band * 0.75")])
sub("events/model/walk_ground.gd",[("float(map.size_in_tiles().x * Tuning.TILE_SIZE)","map.world_size().x"),("float(map.size_in_tiles().y * Tuning.TILE_SIZE)","map.world_size().y")])
sub("events/simulation/events_ahead.gd",[("Vector2i((at / Tuning.TILE_SIZE).floor())","TileGrid.tile(at)")])
sub("events/simulation/pending_warning.gd",[("tiles * Tuning.TILE_SIZE - Tuning.TILE_SIZE * 0.5","TileGrid.px(vertical, tiles) - Tuning.TILE_SIZE * 0.5")])
sub("events/simulation/way_on.gd",[("middle - tile * 0.5","middle - half"),("middle + tile * 0.5","middle + half"),("\tvar tile := float(Tuning.TILE_SIZE)\n\tvar step","\tvar step"),("\t\tvar middle := (_map.tile_to_world(here) - from).dot(way)\n","\t\tvar middle := (_map.tile_to_world(here) - from).dot(way)\n\t\tvar half := TileGrid.size(way.y != 0.0, here.y if way.y != 0.0 else here.x) * 0.5\n")])
sub("player/hints/seen_things.gd",[("\tvar step := float(Tuning.TILE_SIZE) / float(BOX_SAMPLES_PER_TILE)\n","\tvar box_px := TileGrid.rect(box)\n"),("Vector2(box.position * Tuning.TILE_SIZE) + Vector2(float(x), float(y)) * step","box_px.position + box_px.size * Vector2(float(x) / (box.size.x * BOX_SAMPLES_PER_TILE), float(y) / (box.size.y * BOX_SAMPLES_PER_TILE))")])
sub("resistance/happenings.gd",[("return _map.size_in_tiles().y * Tuning.TILE_SIZE - Tuning.TILE_SIZE * 0.5","return _map.world_size().y - Tuning.TILE_SIZE * 0.5")])
p=R/"routes/park_closure.gd"; s=p.read_text()
s=s.replace("\tvar tile := float(Tuning.TILE_SIZE)\n\tvar horizontal","\tvar horizontal").replace("\t_from_along = (strip.position.x if horizontal else strip.position.y) * tile\n\t_to_along = (strip.end.x if horizontal else strip.end.y) * tile","\t_from_along = TileGrid.px(not horizontal, strip.position.x if horizontal else strip.position.y)\n\t_to_along = TileGrid.px(not horizontal, strip.end.x if horizontal else strip.end.y)")
s=s.replace("Rect2(Vector2(rect.position) * Tuning.TILE_SIZE,\n\t\t\tVector2(rect.size) * Tuning.TILE_SIZE)","TileGrid.rect(rect)")
p.write_text(s)
sub("routes/route_cells.gd",[("return (Vector2(rect.position) + Vector2(rect.size) * 0.5) * Tuning.TILE_SIZE","return TileGrid.rect(rect).get_center()")])
sub("routes/street_spread.gd",[("street.sidewalk_middle(0) * Tuning.TILE_SIZE","street.walk_px() * 0.5"),("street.middle() * Tuning.TILE_SIZE","street.width_px() * 0.5"),("street.sidewalk_middle(street.width() - 1) * Tuning.TILE_SIZE","street.width_px() - street.walk_px() * 0.5")])
p=R/"world/give_way.gd"; s=p.read_text()
s=s.replace("floori(along / float(Tuning.TILE_SIZE))","TileGrid.at(crossing.runs_up() == false, along)")
s=s.replace("float(along_index) * tile","TileGrid.px(vertical, along_index)").replace("float(run_start + (0 if direction > 0.0 else 1)) * tile","TileGrid.px(vertical, run_start + (0 if direction > 0.0 else 1))")
s=s.replace("\tvar tile := float(Tuning.TILE_SIZE)\n\tvar her_along","\tvar her_along").replace("floori(cross / tile)","TileGrid.at(not vertical, cross)").replace("float(first + k) * tile","TileGrid.px(vertical, first + k)")
p.write_text(s)
p=R/"ground_shape.gd"; s=p.read_text()
i=s.index("\tvar tile := float(Tuning.TILE_SIZE)"); j=s.index("\treturn covered",i)
s=s[:i]+'''\tvar reach := core + Vector2.ONE * _radius
	var covered: Array[Vector2i] = [TileGrid.tile(at)]
	var low := TileGrid.tile(at - reach)
	var high := TileGrid.tile(at + reach)
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			var here := Vector2i(x, y)
			if here == covered[0]:
				continue
			if distance_to_spine((TileGrid.middle(here) - at).rotated(-along.angle())) <= _radius:
				covered.append(here)
'''+s[j:]
p.write_text(s)
sub("dev/debug_layers.gd",[("\tvar size := float(Tuning.TILE_SIZE)\n",""),("\t\t\tvar low := Vector2(tile) * size\n\t\t\tvar high := low + Vector2(size, size)","\t\t\tvar low := grid.tile_rect_to_world(Rect2i(tile, Vector2i.ONE)).position\n\t\t\tvar high := grid.tile_rect_to_world(Rect2i(tile, Vector2i.ONE)).end")])
sub("autoload/tuning.gd",[])
sub("city/street_lattice.gd",[("static func of_the_game() -> StreetLattice:\n","static func of_the_game() -> StreetLattice:\n\tif OS.get_environment(\"TILES_COUNTS\") == \"1\":\n\t\treturn StreetLattice.new(10, 2, 2, 3)\n")])
