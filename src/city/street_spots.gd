class_name StreetSpots
extends RefCounted
## **Where the things with a body stand on the streets, and what each spot holds**: hydrants with their posts,
## mailboxes, newspaper boxes, bicycle stands and bins. A **spot** is the one place of a side where such things
## stand, its third and fourth tile counted from one end. Chosen from the city's own seed and fixed for the run.
##
## **Sites come before kinds.** Which sides have a spot, and at which end, is settled with no kind named; then the
## mailboxes take theirs, then the relay mailboxes, and every other site draws its own. So a kind the game does not
## lay leaves its sites empty, and laying it later moves nothing. Each side rolls on a stream of its own
## (`fixture_spot:<city>:<street>:<lane>`), so a change on one side moves that side and at most one mailbox and the
## relay boxes near it.
##
## **A place is tested before it is taken, and nothing is moved or thinned afterwards.** The first two tiles of a side are
## the mouth's: a closure's barrier and a region's wall stand there, and a walker rounding the corner toward a body in
## the third tile has the three open tiles he needs to turn in (`WalkerStrategy.BODY_TURN_CLEARANCE_TILES`). A spot's
## ground and what its pictures hide keep a tile clear of an alley's mouth and an archway; a park is open along its
## whole side, so it has no way in to keep clear.
##
## **A pure function of the map, the sides it is handed and the trees**; `StreetFixturePlan` is its one reader.

## The share of the sides that may have a spot that have one.
const _SHARE_OF_SIDES := 0.4
## The first tile of a spot, counted from its end, and how many it takes.
const _FIRST_TILE := 3
const _TILES := 2
## Between two feet of one spot, in px.
const _GAP := 8.0
## The most a spot's feet are shifted along it, in px, so they stand on no grid.
const _MOST_SHIFT := 6
## Blocks along each side of a field, each of which has a mailbox where it has a site.
const _FIELD_BLOCKS := 4
## A relay mailbox stands no nearer to a mailbox or to another of its kind than this many blocks with their streets, along
## the one way and then the other.
const _RELAY_CLEAR_BLOCKS := 2.0
## Nor does a mailbox that is not its field's first stand nearer to another than this many.
const _MAILBOX_CLEAR_BLOCKS := 1.0

## The kinds a site may draw, each by its weight (`FixtureKinds.Row.how_many()`).
const _DRAWN: Array[Fixture.Kind] = [Fixture.Kind.HYDRANT, Fixture.Kind.BIKE_STAND, Fixture.Kind.BIN]
## What newspaper boxes stand before.
const _SELLS_PAPERS: Array[GameEnums.BlockPurpose] = [GameEnums.BlockPurpose.COMMERCIAL, GameEnums.BlockPurpose.CIVIC]

## One spot with no kind yet: its side, its end and the stream it goes on drawing from.
class Site extends RefCounted:
	var _side: StreetSide
	var _from_the_far_end: bool
	var _rng: RandomNumberGenerator

	func _init(side: StreetSide, from_the_far_end: bool, rng: RandomNumberGenerator) -> void:
		_side = side
		_from_the_far_end = from_the_far_end
		_rng = rng

	## The side it is on.
	func side() -> StreetSide:
		return _side

	## The ground of the sidewalk it takes, in px.
	func ground() -> Rect2:
		return _side.stretch(_from_the_far_end, _FIRST_TILE, _TILES)

	## A number between two, drawn from its side's stream.
	func roll(low: int, high: int) -> int:
		return _rng.randi_range(low, high)

	## The feet of `kinds` side by side from the start of its third tile, all shifted alike, each on its side. The
	## last is left out where the tiles are too short for it.
	func lay(kinds: Array[Fixture.Kind], ways: Array[Vector2i]) -> Array[Fixture]:
		var sizes: Array[Vector2] = []
		var taken := -_GAP
		var room := _along(ground().size)
		for kind in kinds:
			var size := FixtureKinds.of(kind).foot(_side.runs_up())
			if taken + _GAP + _along(size) > room:
				break
			taken += _GAP + _along(size)
			sizes.append(size)
		var from := float(roll(0, mini(_MOST_SHIFT, floori(room - taken))))
		var found: Array[Fixture] = []
		for i in sizes.size():
			var long := _along(sizes[i])
			var low := _along(ground().end) - from - long if _from_the_far_end else _along(ground().position) + from
			var behind := FixtureKinds.of(kinds[i]).behind_the_road(_side.runs_up())
			found.append(Fixture.on_a_side(kinds[i], _side.foot_at(low, sizes[i], behind), _side, ways[i]))
			from += long + _GAP
		return found

	func _along(of: Vector2) -> float:
		return of.y if _side.runs_up() else of.x

## **What stands in the spots of `sides`**, every kind of it: `sides` are the ones a spot may stand on, `planted` the
## street trees, whose sides have none. In the order of the sides, a spot's bin after what it stands beside.
static func laid_on(map: CityMap, sides: Array[StreetSide], planted: Dictionary) -> Array[Fixture]:
	var sites := _sites(map, sides, planted)
	var kinds := {}
	_give_out_the_mailboxes(map, sites, kinds)
	_give_out_the_relay_boxes(map, sites, kinds)
	var found: Array[Fixture] = []
	for site in sites:
		var kind: Fixture.Kind = kinds[site] if kinds.has(site) else _drawn_kind(map, site)
		found.append_array(_fill(site, kind))
	return found

## **The openings of `map` a spot and a lamp keep clear of**: the alleys and the archways of the courts.
static func openings(map: CityMap) -> Array[Rect2i]:
	var found := map.alley_lots().duplicate()
	for block: Vector2i in map.blocks_with_layouts():
		found.append_array(map.layout_of(block).passage_rects())
	return found

## Whether `ground`, a part of `side`, and what `hides` px up the screen from it hide keep a tile clear of every one of
## `opened`.
static func is_clear(side: StreetSide, ground: Rect2, hides: float, opened: Array[Rect2i]) -> bool:
	var kept := ground.grow_side(SIDE_TOP, hides if side.runs_up() else 0.0)
	return opened.all(func(opening: Rect2i) -> bool: return not kept.intersects(side.ground_before(opening, 1)))

## The sites of `sides`, before any has a kind.
static func _sites(map: CityMap, sides: Array[StreetSide], planted: Dictionary) -> Array[Site]:
	var opened := openings(map)
	var hides := 0.0
	for kind: Fixture.Kind in Fixture.Kind.values():
		var row := FixtureKinds.of(kind)
		hides = maxf(hides, row.hides() if row != null else 0.0)
	var found: Array[Site] = []
	for side in sides:
		if planted.has(side.identity()):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("fixture_spot:%d:%s:%d" % [map.city_seed(), side.street(), side.lane()])
		if rng.randf() >= _SHARE_OF_SIDES:
			continue
		var ends: Array[bool] = []
		for far: bool in [false, true]:
			if is_clear(side, side.stretch(far, _FIRST_TILE, _TILES), hides, opened):
				ends.append(far)
		if not ends.is_empty():
			found.append(Site.new(side, ends[rng.randi_range(0, ends.size() - 1)], rng))
	return found

## **A mailbox to every field that has a site**, field by field, at the site of the field with the lowest value; then
## to the lowest of the sites left, each only where no mailbox stands within a block, until the city has its number.
static func _give_out_the_mailboxes(map: CityMap, sites: Array[Site], kinds: Dictionary) -> void:
	var in_order := _by_value(map, sites, "fixture_mailbox")
	var has_one := {}
	for site in in_order:
		var field := Vector2i(site.side().street().x, site.side().street().y) / _FIELD_BLOCKS
		if not has_one.has(field):
			has_one[field] = true
			kinds[site] = Fixture.Kind.MAILBOX
	for site in in_order:
		if kinds.size() >= FixtureKinds.of(Fixture.Kind.MAILBOX).how_many():
			return
		if not kinds.has(site) and not _is_near_one_of(map, site, kinds.keys(), _MAILBOX_CLEAR_BLOCKS):
			kinds[site] = Fixture.Kind.MAILBOX

## The relay mailboxes, the sites with the lowest value first, each only where no mailbox and no relay mailbox stands within
## two blocks: where a city has no such site left it has fewer of them.
static func _give_out_the_relay_boxes(map: CityMap, sites: Array[Site], kinds: Dictionary) -> void:
	var left := FixtureKinds.of(Fixture.Kind.RELAY_BOX).how_many()
	for site in _by_value(map, sites, "fixture_relay"):
		if left == 0:
			return
		if _is_near_one_of(map, site, kinds.keys(), _RELAY_CLEAR_BLOCKS):
			continue
		kinds[site] = Fixture.Kind.RELAY_BOX
		left -= 1

## Whether one of the sites `others` lies nearer to `site` than `blocks` blocks with their streets, the way along one
## street and the way along the other together.
static func _is_near_one_of(map: CityMap, site: Site, others: Array, blocks: float) -> bool:
	var period := Vector2(map.lattice().up().period_px(), map.lattice().across().period_px())
	return others.any(func(other: Site) -> bool:
		var apart := ((site.ground().get_center() - other.ground().get_center()) / period).abs()
		return apart.x + apart.y < blocks)

## `sites` by the value each draws under `name`, the lowest first (`SeededOrder`).
static func _by_value(map: CityMap, sites: Array[Site], name: String) -> Array[Site]:
	var names: Array[String] = []
	for site in sites:
		names.append("%s:%d:%s:%d" % [name, map.city_seed(), site.side().street(), site.side().lane()])
	var found: Array[Site] = []
	for at in SeededOrder.of(names):
		found.append(sites[at])
	return found

## The kind `site` draws, each of `_DRAWN` by its weight, but newspaper boxes wherever they may stand: a city has about
## a dozen spots before its shops and civic blocks, fewer than the boxes it is meant to have.
static func _drawn_kind(map: CityMap, site: Site) -> Fixture.Kind:
	var weights := 0
	for kind in _DRAWN:
		weights += FixtureKinds.of(kind).how_many()
	var at := site.roll(0, weights - 1)
	if _SELLS_PAPERS.has(map.starting_purpose(map.anchor_of(site.side().block()))):
		return Fixture.Kind.NEWS_BOXES
	for kind in _DRAWN:
		at -= FixtureKinds.of(kind).how_many()
		if at < 0:
			return kind
	return _DRAWN[0]

## What stands at `site`, whose kind is `kind`: the bin beside it is rolled first, then what a spot of stands holds.
## Every roll is made whatever the kind, so none depends on what another came to.
static func _fill(site: Site, kind: Fixture.Kind) -> Array[Fixture]:
	var has_a_bin := site.roll(0, 1) == 0 and kind != Fixture.Kind.HYDRANT and kind != Fixture.Kind.BIN
	var has_a_bicycle := site.roll(0, 1) == 0
	var first_way := site.roll(0, 1) == 0
	var toward := site.side().toward_the_road()
	var kinds: Array[Fixture.Kind] = [kind]
	var ways: Array[Vector2i] = [-toward]
	match kind:
		Fixture.Kind.HYDRANT:
			ways = [toward]
		Fixture.Kind.BIN:
			ways = [Vector2i.ZERO]
		Fixture.Kind.BIKE_STAND:
			ways = [Vector2i.ZERO]
			if has_a_bicycle and not has_a_bin:
				var along := Vector2i(absi(toward.y), absi(toward.x))
				kinds = [Fixture.Kind.BICYCLE]
				ways = [along if first_way else -along]
			elif not has_a_bin:
				kinds.append(Fixture.Kind.BIKE_STAND)
				ways.append(Vector2i.ZERO)
	if has_a_bin:
		kinds.append(Fixture.Kind.BIN)
		ways.append(Vector2i.ZERO)
	return site.lay(kinds, ways)
