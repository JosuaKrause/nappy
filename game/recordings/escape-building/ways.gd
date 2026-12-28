extends RefCounted
## The escape's two ways through cities: a line for each city in `ways.txt`, and the city itself beside it in the form of
## `../facts/city_file.gd`. Every number is whole or a place's bits.

const CityFile := preload("../facts/city_file.gd")
## The recorded city, and one on streets of other widths.
const SEEDS: Array[int] = [4242, 17]
## The large set: this many cities from the first number on, every third uneven.
const FIRST := 5000
const COUNT := 200


func record(folder: String, large: bool, _root: Node) -> void:
	var cities := CityFile.new()
	var seeds := SEEDS.duplicate()
	if large:
		seeds.assign(range(FIRST, FIRST + COUNT))
	var lines: Array[String] = []
	for city: int in seeds:
		var map := cities.made(city)
		cities.keep(map, city, folder)
		lines.append("%d %s %s" % [city, cities.sizes_of(city), _way(map)])
	FileAccess.open(folder.path_join("ways.txt"), FileAccess.WRITE).store_string("\n".join(lines) + "\n")


func _way(map: CityMap) -> String:
	var walk := FinalePlanner.route(map)
	var parts: Array[String] = ["start", _place(walk.start()), "in", _street(walk.street_it_starts_in())]
	for end in walk.ends():
		parts.append_array(["end", _place(end)])
	for chain in walk.chains:
		parts.append_array(["chain", CityExit.name_of(chain.exit_kind), str(chain.stops.size()), str(chain.complete)])
		for node in chain.nodes:
			parts.append(str(node))
		parts.append("cells")
		for cell: Vector2i in chain.cells:
			parts.append(_cell(cell))
	parts.append("streets")
	for street in walk.streets_on_the_walk():
		parts.append(_street(street))
	parts.append("mouths")
	for tile: Vector2i in walk.end_tiles():
		parts.append(_cell(tile))
	var tiles_carried := 0
	var tiles_marked := 0
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			if walk.carries_a_route(Vector2i(x, y)):
				tiles_carried = (tiles_carried * 31 + y * 1000 + x) % 1000000007
			if walk.marks_the_kerb_at(Vector2i(x, y)):
				tiles_marked = (tiles_marked * 31 + y * 1000 + x) % 1000000007
	parts.append_array(["carried", str(tiles_carried), "marked", str(tiles_marked)])
	parts.append_array(["says", walk.summary(7).replace(" ", "_")])
	return " ".join(parts)


func _street(street: StreetNetwork.Segment) -> String:
	if street == null:
		return "none"
	var rect := street.tile_rect()
	return "%d,%d,%d,%d" % [rect.position.x, rect.position.y, rect.size.x, rect.size.y]


func _cell(cell: Vector2i) -> String:
	return "%d,%d" % [cell.x, cell.y]


func _place(place: Vector2) -> String:
	return PackedFloat32Array([place.x, place.y]).to_byte_array().hex_encode()
