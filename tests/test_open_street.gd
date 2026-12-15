extends RefCounted
## `OpenStreet`: whether the street straight on is open from her tile up to a thing's, asked alone on a hand-laid street
## (`FakeStreetMap`) with a body standing on the tiles the cases name. The piece that says whether a body shuts its street
## (`WayBack`) is a stand-in that answers yes for every body, so a case is about which tiles are asked and never about
## what shuts a street (`test_way_back`'s).

## Answers that every body standing shuts its street.
class _ShutsEverything extends WayBack:
	## Overrides WayBack.shuts_its_street.
	func shuts_its_street(_tile: Vector2i) -> bool:
		return true

var _tile := float(Tuning.TILE_SIZE)

func run(t: TestRunner) -> void:
	_test_a_body_on_the_things_row_or_the_row_before_shuts_the_street_from_every_place_in_her_tile(t)
	_test_a_closed_tile_shuts_the_street(t)
	_test_the_thing_own_ground_and_what_lies_beyond_it_leave_the_street_open(t)
	_test_a_body_on_another_street_is_not_this_streets(t)

func _street() -> FakeStreetMap:
	var map := FakeStreetMap.new()
	map.lay_a_street(Vector2i(Lattices.up().period(), Lattices.across().period() + 4), 24, true)
	return map

## Her way down the street from `place` px into the row her sidewalk's middle runs through, the first of a street's block rows.
func _way(place: float) -> HerWay:
	var from := Vector2(float(Lattices.up().period() + 1) * _tile, float(Lattices.across().period() + 6) * _tile + place)
	return HerWay.new(PackedVector2Array([from, from + Vector2(0.0, 10.0 * _tile)]))

## The row of the thing, six rows down her street from her first, and the world box its drawing fills there.
func _thing_row() -> int:
	return Lattices.up().period() + 12

func _thing_at() -> Vector2:
	return Vector2(float(Lattices.up().period()) * _tile + 16.0, float(_thing_row()) * _tile + 16.0)

func _own_box() -> Rect2:
	return Rect2(_thing_at() - Vector2(16.0, 16.0), Vector2(_tile, _tile))

func _is_open(map: FakeStreetMap, place: float, own: Rect2) -> bool:
	return OpenStreet.new(map, _ShutsEverything.new(map)).is_open_through(_way(place), _thing_at(), own)

## **A body on the row before the thing's, or on the thing's own row on the far sidewalk's outer tile, shuts the street**, whichever of
## the thirty-two places across her tile she stands at: the street is asked tile by tile, never from where she happens to stand.
func _test_a_body_on_the_things_row_or_the_row_before_shuts_the_street_from_every_place_in_her_tile(t: TestRunner) -> void:
	var p := Lattices.up().period()
	var bodies: Array[Vector2i] = [Vector2i(p + 1, _thing_row() - 1), Vector2i(p + 5, _thing_row()),
			Vector2i(p + 5, _thing_row() - 3)]
	var wording: Array[String] = ["the row before the thing's", "the thing's row, on the far sidewalk's outer tile",
			"three rows before the thing's, on the far sidewalk's outer tile"]
	for k in bodies.size():
		var map := _street()
		map.seal(bodies[k])
		var open_places := 0
		for place in range(0, int(_tile)):
			if _is_open(map, float(place), _own_box()):
				open_places += 1
		t.check(open_places == 0, "a body on %s shuts the street from every place in her tile (%d of 32 find it open)" % [
				wording[k], open_places])

func _test_a_closed_tile_shuts_the_street(t: TestRunner) -> void:
	var map := _street()
	t.check(_is_open(map, 0.0, _own_box()), "a street with nothing on it is open")
	map.close(Vector2i(Lattices.up().period() + 3, _thing_row() - 2))
	t.check(not _is_open(map, 0.0, _own_box()), "a closed tile on the carriageway shuts it")

## **The thing's own ground is left out, and what lies beyond its row is not asked**: a body standing on the tile the thing
## draws on is the thing itself (day 2's crash is the seal it stands on), and one on a later row or a row she has passed is not
## between her and it.
func _test_the_thing_own_ground_and_what_lies_beyond_it_leave_the_street_open(t: TestRunner) -> void:
	var p := Lattices.up().period()
	var on_it := _street()
	on_it.seal(Vector2i(p, _thing_row()))
	t.check(_is_open(on_it, 0.0, _own_box()), "a body on the tile the thing's drawing fills is not what shuts the street")
	t.check(not _is_open(on_it, 0.0, Rect2()), "the same body, were it not the thing's own, shuts it")
	var beyond := _street()
	beyond.seal(Vector2i(p + 5, _thing_row() + 1))
	for place in range(0, int(_tile)):
		if not _is_open(beyond, float(place), _own_box()):
			t.check(false, "a body on the row after the thing's row leaves the street open (place %d)" % place)
			break
	t.check(_is_open(beyond, 31.0, _own_box()), "a body on the row after the thing's row does not shut the street")
	var behind := _street()
	behind.seal(Vector2i(p + 5, p + 5))
	t.check(_is_open(behind, 0.0, _own_box()), "nor does one on a row before her own")

## **Only the tiles of the street straight on are asked**: a body in a junction box between her and the thing is another
## street's business.
func _test_a_body_on_another_street_is_not_this_streets(t: TestRunner) -> void:
	var p := Lattices.up().period()
	var map := _street()
	map.seal(Vector2i(p + 3, p + 16))
	var beyond := Vector2(float(p) * _tile + 16.0, float(p + 22) * _tile + 16.0)
	var way := HerWay.new(PackedVector2Array([Vector2(float(p + 1) * _tile, float(p + 6) * _tile),
			Vector2(float(p + 1) * _tile, float(p + 16) * _tile)]))
	var own := Rect2(beyond - Vector2(16.0, 16.0), Vector2(_tile, _tile))
	t.check(OpenStreet.new(map, _ShutsEverything.new(map)).is_open_through(way, beyond, own),
			"a body in the junction box between her and the thing does not shut the street")
