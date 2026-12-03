class_name RouteLineRule
extends StreetRule
## **Her line is followed from a route's junction box onto the sidewalks she walks to it and from
## it**, against the line reach of every row that counts against it (`EventDef.line_reach()`, a
## pacing row at the ground its beat never leaves free, `EventPlan.denies()`): the box and those
## sidewalks are flooded as one piece of ground, so rows that each leave a free tile at the box and
## a free row along the sidewalk, and between them leave the two unjoined, are refused
## (`_her_line_survives()`). *(inbox #1461 in silky-lemur: "sure", to a rule that follows her line the way the
## free-line probe does, from the crossing onto her sidewalk, for every row that lands near her
## route.)*
##
## **The home street is part of her line**: the street the front door opens onto is the first
## stretch of every route, though the tree does not carry it (a door is not a route), so at each of
## its two junction boxes it is an arm of the line like a route street, both its sidewalks walked,
## as the free-line probe takes the home street as ground from the doorstep. That is a question
## about the ground her line crosses; which routes the day counts as distinct, and the doorstep's
## exemption there, are not touched by it.
##
## It reads what stands round the piece, seals and the region wall included, so what another street
## holds within its reach invalidates here too. Every unit whose rows can deny a tile of a box or of
## a sidewalk's first columns touches every other such unit (the box, its four streets and the lots
## of its four corner blocks: the next box is nine tiles off, past the widest reach), so every pair
## that can close a seam between them is judged together, whichever draws first.
##
## **One case is left open, by the player's condition on it** (inbox #1461 in silky-lemur: leave it open and close
## it only if the free-line probe shows free lines lost): two rows in units at the two ends of one
## walked sidewalk, neither on that street, each reaching far into it from opposite sides, do not
## see each other, and each alone leaves the line. `tests/probes/m129_zero_cost_line.gd` measures
## it. Model: no node.

var _map: CityMap
var _corridor: Corridor
## The routes' junction boxes with the ground the rule floods round each (`_route_pieces()`),
## worked out when the rule is first asked and kept for its life.
var _pieces: Array[_Piece] = []
var _pieces_are_known := false
## Which pieces a box can meet (`RectBuckets`), made with the pieces.
var _piece_buckets: RectBuckets
## What this rule has read of each plan it was asked among (`_reaches()`), by plan: which pieces the
## plan counts against the line at, so a plan is read once a piece however many candidates are
## judged among it. A reading is made again once the plan has changed (`EventPlan.line_version()`).
var _readings := {}
const _MOST_READINGS := 4096
## What `_her_line_survives()` has answered, by what it was asked (`_survives()`).
var _survivals := {}
const _MOST_SURVIVALS := 4096
## What the rule has read of the list announced last (`reads_among()`) by piece
## (`_standing_among()`), kept until the next announcement.
var _standing_by_piece := {}

## **One route street meeting a box**, as the ground the flood takes of it: the open tiles of the
## sidewalk or sidewalks she walks along it, the open tiles of the other one, and each one's far
## end, the outermost open column away from the box.
class _Arm extends RefCounted:
	var street: StreetNetwork.Segment
	var walked: Array[Vector2i] = []
	var walked_end: Array[Vector2i] = []
	var across: Array[Vector2i] = []
	var across_end: Array[Vector2i] = []

	func _init(segment: StreetNetwork.Segment) -> void:
		street = segment

## **A route's junction box and what the flood joins through it**: the box's open tiles, the
## route streets meeting it, the ground off the street (or the end cell of a route to a park) a route
## runs along next to the box or a walked sidewalk (each mouth a four-connected run of it), and the
## world rect all of it lies in.
class _Piece extends RefCounted:
	var box: Array[Vector2i] = []
	var arms: Array[_Arm] = []
	var mouths: Array[_Mouth] = []
	var world := Rect2()

## **What the plans a list holds stand for at one piece**: the ones that count against the line and
## reach it, and, as the free-tile loop asks of each tile, whether any of them denies it. Kept for
## a run of candidates judged among the list, so that the plans are read and the tiles asked of
## them once, and a candidate adds only what it denies itself.
class _Standing extends RefCounted:
	var plans: Array[EventPlan] = []
	var denied := {}

## **What this rule has read of one plan**: for each piece asked, whether the plan counts against
## the line and reaches it, as of the plan's version.
class _Reading extends RefCounted:
	var version := 0
	var reaches := {}
	## Whether every piece the plan reaches is in `reaches` (`read_ahead()`), so one not in it is
	## one it does not reach.
	var is_whole := false

	func _init(of_version: int) -> void:
		version = of_version

## One opening a route runs through next to a piece: an alley's mouth, a park cut, the end cell of a
## route to a park.
class _Mouth extends RefCounted:
	var tiles: Array[Vector2i] = []

## **Her line asked of one candidate, a route piece a step** (`begin_ask()`): each step asks the
## next piece the candidate's reach touches, what the plans round it stand for there
## (`_standing_among()`) and whether her line survives it (`_survives()`), and a piece her line
## does not survive ends the ask refused. The pieces are fetched in the first step (the rule's first
## ask of the day works them out, `prepare()` having done it before), so making the ask does no
## judging. A list announced between two steps is read where it stands: the answer is the same, only
## the cost differs.
class _Ask extends RuleAsk:
	var _rule: RouteLineRule
	var _candidate: EventPlan
	var _around: Array[EventPlan]
	var _reach: float
	var _pieces: Array[_Piece] = []
	var _fetched := false
	## The next piece to ask: the next that the candidate's reach touches.
	var _index := 0
	var _over := false

	func _init(rule: RouteLineRule, candidate: EventPlan, around: Array[EventPlan]) -> void:
		_rule = rule
		_candidate = candidate
		_around = around
		_reach = candidate.line_reach()

	## Overrides SteppedWork.advance.
	##
	## One piece's question at most.
	func advance() -> void:
		if _over:
			return
		if not _fetched:
			_pieces = _rule._route_pieces()
			_fetched = true
			_index = _next_touched(0)
		if _index >= _pieces.size():
			_over = true
			return
		var piece := _pieces[_index]
		var others := _rule._standing_among(_around, _index, piece, _candidate)
		if not _rule._survives(_index, piece, _candidate, others):
			_allowed = false
			_over = true
			return
		_index = _next_touched(_index + 1)
		_over = _index >= _pieces.size()

	## Overrides SteppedWork.is_done.
	func is_done() -> bool:
		return _over

	## The index of the first piece from `from` on that the candidate's reach touches, else the
	## number of pieces.
	func _next_touched(from: int) -> int:
		var at := from
		while at < _pieces.size() and not _candidate.reach_touches(_pieces[at].world, _reach):
			at += 1
		return at

func _init(map: CityMap, corridor: Corridor) -> void:
	_map = map
	_corridor = corridor

## Overrides StreetRule._read_afresh.
func _read_afresh() -> void:
	_standing_by_piece = {}

## Overrides StreetRule.prepare.
func prepare() -> void:
	if _corridor:
		_route_pieces()

## Overrides StreetRule.read_ahead.
##
## Every plan's reading is made whole: which of the pieces it counts against the line at, found by
## asking only the pieces its reach box can meet (`EventPlan.reach_box()`), so the first candidate
## judged among the plans finds each plan read at every piece it asks.
func read_ahead(plans: Array[EventPlan]) -> void:
	if not _corridor:
		return
	var pieces := _route_pieces()
	for plan in plans:
		var reading := _reading_of(plan)
		if reading.is_whole:
			continue
		if plan.counts_against_the_line():
			for index in _piece_buckets.near(plan.reach_box(plan.line_reach())):
				_reaches(plan, index, pieces[index])
		reading.is_whole = true

## Overrides StreetRule.begin_ask.
##
## Her line asked a piece at a time (`_Ask`); null for a candidate that does not count against the
## line, which the rule lets stand without a question.
func begin_ask(candidate: EventPlan, _tile: Vector2i, _placed: Array[EventPlan],
		around: Array[EventPlan]) -> RuleAsk:
	if not _corridor or not candidate.counts_against_the_line():
		return null
	return _Ask.new(self, candidate, around)

## Overrides StreetRule.allows.
##
## The ask of `begin_ask()` finished.
func allows(candidate: EventPlan, tile: Vector2i,
		placed: Array[EventPlan], around: Array[EventPlan]) -> bool:
	var ask := begin_ask(candidate, tile, placed, around)
	if ask == null:
		return true
	ask.finish()
	return ask.allowed()

## **Whether her line still runs through the piece at `index`** (`_her_line_survives()`), kept by
## what the answer is a function of: the piece, the candidate's row and where it stands and runs,
## and each plan it is judged among at its version (`EventPlan.line_version()`). A unit's draw asks
## the same row at the same place again at every marble it draws, among the same plans where
## what the marble added is out of this piece's reach, and a refusal or a pass of the same
## question is the same answer. Kept while they stay few.
func _survives(index: int, piece: _Piece, candidate: EventPlan, others: _Standing) -> bool:
	var ids := PackedInt64Array()
	for plan in others.plans:
		ids.append(plan.get_instance_id())
		ids.append(plan.line_version())
	var key: Array = [index, candidate.row().id(), candidate.line_reach(),
			candidate.walks_a_beat(), candidate.body_at(), candidate.placed_at(), candidate.walks(),
			ids]
	if _survivals.has(key):
		var kept: bool = _survivals[key]
		return kept
	var survives := _her_line_survives(piece, candidate, others)
	if _survivals.size() >= _MOST_SURVIVALS:
		_survivals.clear()
	_survivals[key] = survives
	return survives

## **What the plans of `around` other than `candidate` stand for at `piece`** (the piece at
## `index` of `_route_pieces()`). Read once a list where the list is the one announced and still
## the size it was (`reads_among()`): a run of candidates is judged among one list, none of them in
## it, hundreds of plans of which each cost a lookup, and reading them again for each is most of
## what a draw's line rule costs. Any other list is read where it stands.
func _standing_among(around: Array[EventPlan], index: int, piece: _Piece,
		candidate: EventPlan) -> _Standing:
	if not is_announced(around):
		return _read_standing(around, index, piece, candidate)
	var kept: _Standing = _standing_by_piece.get(index)
	if kept == null:
		kept = _read_standing(around, index, piece, null)
		_standing_by_piece[index] = kept
	return kept

## The plans of `around`, `candidate` left out, that count against the line and reach `piece`.
func _read_standing(around: Array[EventPlan], index: int, piece: _Piece,
		candidate: EventPlan) -> _Standing:
	var read := _Standing.new()
	for plan in around:
		if plan != candidate and _reaches(plan, index, piece):
			read.plans.append(plan)
	return read

## **Whether her line still runs through one piece**, with the candidate standing and everything
## round it standing too, checked before a row is accepted and never repaired after.
##
## 1. **The ground** is the box's open tiles; for each route street meeting it, the open tiles of
##    the sidewalk she walks along it (both of the home street's); **that street's far sidewalk
##    too while a pacing row stands on the street**, the candidate included, since the man
##    shouting is passed on the far side (PLAYTEST-71: "time pass, don't route around them"); and
##    the off-street tiles (and the end cell of a route to a park) a route runs along next to the box
##    or a walked sidewalk.
## 2. **Free** is a tile no standing row denies at its line reach, a pacing row at its lens.
## 3. **Each route street's far end** is the free tiles of its outermost open column away from the
##    box, on each of its sidewalks in the ground. A street with no open ground there (built over,
##    or absorbed into a park) asks nothing.
## 4. **One piece of free ground**, four-connected, has to hold a tile of the box, of every far
##    end and of every off-street mouth. It is looked for by a flood from each free tile of the
##    first far end in turn, one piece at a time, never from all of them at once: a far end lies on
##    two sidewalks wherever both are in the ground (the home street's, a street whose far
##    sidewalk a man pacing it opens), and the two meet only across the carriageway at the next
##    junction, which is no part of this piece, so a flood seeded on both would join two halves of
##    the box that nothing here joins. With no far end at all, the box keeps a free tile.
##
## A pacing row may lean on the far sidewalk only on his own street: whoever closes that far
## sidewalk stands in a unit touching his, so the two are always judged together. A man on another
## street leaning on a far sidewalk a third unit could close is refused for closing the seam,
## whatever stands across.
func _her_line_survives(piece: _Piece, candidate: EventPlan, others: _Standing) -> bool:
	var standing: Array[EventPlan] = [candidate]
	standing.append_array(others.plans)

	var ground: Array[Vector2i] = piece.box.duplicate()
	var ends: Array[_Mouth] = []
	for arm in piece.arms:
		var end := _Mouth.new()
		ground.append_array(arm.walked)
		end.tiles.append_array(arm.walked_end)
		if _a_beat_stands_on(arm.street, standing):
			ground.append_array(arm.across)
			end.tiles.append_array(arm.across_end)
		if not end.tiles.is_empty():
			ends.append(end)
	for mouth in piece.mouths:
		ground.append_array(mouth.tiles)
		ends.append(mouth)

	var free := {}
	var reach := candidate.line_reach()
	for tile in ground:
		var at := _map.tile_to_world(tile)
		if not _denied_by(others, tile, at) and not candidate.denies(at, reach):
			free[tile] = true
	if ends.is_empty():
		return piece.box.any(func(tile: Vector2i) -> bool: return free.has(tile))

	var seen := {}
	for start in ends[0].tiles:
		if not free.has(start) or seen.has(start):
			continue
		var reached := _ground_joined_to(start, free)
		seen.merge(reached)
		if not piece.box.any(func(tile: Vector2i) -> bool: return reached.has(tile)):
			continue
		var joins_every_end := true
		for i in range(1, ends.size()):
			if not ends[i].tiles.any(func(tile: Vector2i) -> bool: return reached.has(tile)):
				joins_every_end = false
				break
		if joins_every_end:
			return true
	return false

## **Whether `plan` counts against the line and reaches `piece`** (the piece at `index` of
## `_route_pieces()`), read once a plan and piece: `around` is every plan the day stands, hundreds,
## and a unit's draw asks the rule of every tile of every row it tries, so reading each plan again
## for each is most of what a draw costs.
func _reaches(plan: EventPlan, index: int, piece: _Piece) -> bool:
	var reading: _Reading = _reading_of(plan)
	if not reading.reaches.has(index):
		if reading.is_whole:
			return false
		reading.reaches[index] = plan.counts_against_the_line() \
				and plan.reach_touches(piece.world, plan.line_reach())
	var reaches: bool = reading.reaches[index]
	return reaches

## What this rule has read of `plan` as of its version: the one kept, or a new one where the plan
## has changed since.
func _reading_of(plan: EventPlan) -> _Reading:
	var reading: _Reading = _readings.get(plan)
	if reading == null or reading.version != plan.line_version():
		# The plans a draw tries and drops pass through here too, so the readings are kept only
		# while they stay few.
		if _readings.size() >= _MOST_READINGS:
			_readings.clear()
		reading = _Reading.new(plan.line_version())
		_readings[plan] = reading
	return reading

## Whether a plan of `others` denies the tile at `at` (`EventPlan.denies()` at the plan's own line
## reach), asked of each tile once a reading.
func _denied_by(others: _Standing, tile: Vector2i, at: Vector2) -> bool:
	if others.plans.is_empty():
		return false
	if others.denied.has(tile):
		var known: bool = others.denied[tile]
		return known
	var taken := false
	for plan in others.plans:
		if plan.denies(at, plan.line_reach()):
			taken = true
			break
	others.denied[tile] = taken
	return taken

## The free tiles joined to `start` four ways over `free`, `start` among them: one piece of the
## free ground.
func _ground_joined_to(start: Vector2i, free: Dictionary) -> Dictionary:
	var reached := {start: true}
	var queue: Array[Vector2i] = [start]
	var head := 0
	while head < queue.size():
		var at: Vector2i = queue[head]
		head += 1
		for step in StreetRule.NEIGHBOUR_STEPS:
			var next: Vector2i = at + step
			if free.has(next) and not reached.has(next):
				reached[next] = true
				queue.append(next)
	return reached

## Whether a pacing row among `standing` stands on `street`: where it was placed or a corner of its
## beat lies on the street's own tiles. A beat that runs from a side street into the box stands on
## the side street, not on this one.
func _a_beat_stands_on(street: StreetNetwork.Segment, standing: Array[EventPlan]) -> bool:
	for plan in standing:
		if not plan.walks_a_beat():
			continue
		var points := plan.walks().duplicate()
		points.append(plan.placed_at())
		for point in points:
			var on := _map.street_network().segment_containing(_map.world_to_tile(point))
			if on and on.key() == street.key():
				return true
	return false

# ---------------------------------------------------------------- the pieces ---

## The routes' junction boxes with the ground the rule floods round each, worked out once a rule:
## a few dozen boxes, the rule's own facts about the routes. The home street's two boxes are among
## them whether or not a route crosses one, since her line starts on that street.
func _route_pieces() -> Array[_Piece]:
	if not _pieces_are_known:
		var walked := {}
		for entry: Array in _corridor.walked_sidewalks(_map):
			var segment: StreetNetwork.Segment = entry[0]
			var band: Rect2i = entry[1]
			if not walked.has(segment.key()):
				walked[segment.key()] = [] as Array[Rect2i]
			var bands: Array[Rect2i] = walked[segment.key()]
			bands.append(band)
		var junctions: Array[Vector2i] = _corridor.route_junctions().duplicate()
		var home := _corridor.street_it_starts_in()
		if home:
			for junction: Vector2i in [home.a, home.b]:
				if not junctions.has(junction):
					junctions.append(junction)
		for junction in junctions:
			_pieces.append(_piece_at(junction, walked, home))
		var worlds: Array[Rect2] = []
		for piece in _pieces:
			worlds.append(piece.world)
		_piece_buckets = RectBuckets.new(worlds)
		_pieces_are_known = true
	return _pieces

## The piece round one route junction. **The arms are the on-corridor streets and the home street,
## and nothing else**: a turning off the corridor is not ground the guarantee is about. `walked` is
## each route street's walked bands, by its key (`Corridor.walked_sidewalks()`); the home street
## (`home`, null for none) has both its sidewalks walked, since she leaves the door onto it with
## no route drawn down either.
func _piece_at(junction: Vector2i, walked: Dictionary, home: StreetNetwork.Segment) -> _Piece:
	var piece := _Piece.new()
	var box := Rect2i(junction * CityMap.period(), Vector2i.ONE * Tuning.STREET_WIDTH)
	var extent := box
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			if _map.is_open(Vector2i(x, y)):
				piece.box.append(Vector2i(x, y))
	for segment in _map.street_network().at_junction(junction):
		var bands: Array[Rect2i] = []
		if home and segment.key() == home.key():
			bands = Corridor.sidewalk_bands(segment.tile_rect(), segment.horizontal)
		elif _corridor.depth(segment.tile_rect().position) == 0 and walked.has(segment.key()):
			bands = walked[segment.key()]
		else:
			continue
		var arm := _Arm.new(segment)
		var away := segment.other_end(junction) - junction
		for band in bands:
			_take_band(band, segment.horizontal, away, arm.walked, arm.walked_end)
		for band in Corridor.sidewalk_bands(segment.tile_rect(), segment.horizontal):
			if not bands.has(band):
				_take_band(band, segment.horizontal, away, arm.across, arm.across_end)
		piece.arms.append(arm)
		extent = extent.merge(segment.tile_rect())
	piece.mouths = _mouths_of(piece)
	for mouth in piece.mouths:
		for tile in mouth.tiles:
			extent = extent.expand(tile).expand(tile + Vector2i.ONE)
	piece.world = _map.tile_rect_to_world(extent)
	return piece

## Adds a band's open tiles to `tiles` and those of its outermost open column away from the box
## (`away`, a step along the street) to `end`. Open is walkable today and not a carriageway tile,
## so a street built over at its far end ends where its sidewalk does.
func _take_band(band: Rect2i, horizontal: bool, away: Vector2i,
		tiles: Array[Vector2i], end: Array[Vector2i]) -> void:
	var outward := away.x + away.y
	var open: Array[Vector2i] = []
	var furthest := 0
	for y in range(band.position.y, band.end.y):
		for x in range(band.position.x, band.end.x):
			var tile := Vector2i(x, y)
			if not _map.is_open(tile) \
					or RouteSidewalkRule.is_a_carriageway_tile(_map, tile, horizontal):
				continue
			var along: int = (x if horizontal else y) * outward
			furthest = along if open.is_empty() else maxi(furthest, along)
			open.append(tile)
	for tile in open:
		tiles.append(tile)
		var along: int = (tile.x if horizontal else tile.y) * outward
		if along == furthest:
			end.append(tile)

## The tiles a route runs along next to the box or a walked sidewalk of `piece` that are off the street
## (`Corridor.carries_a_route()`, `RouteGroundRule.is_ground_off_the_street()`) or on a street the
## corridor does not walk (`Corridor.depth()` above zero: the end cell of a route to a park, on the
## park's street), grouped into four-connected mouths.
func _mouths_of(piece: _Piece) -> Array[_Mouth]:
	var near := {}
	for tile in piece.box:
		near[tile] = true
	for arm in piece.arms:
		for tile in arm.walked:
			near[tile] = true
	var opening := {}
	for tile: Vector2i in near:
		for step in StreetRule.NEIGHBOUR_STEPS:
			var next: Vector2i = tile + step
			if not near.has(next) and _corridor.carries_a_route(next) \
					and (RouteGroundRule.is_ground_off_the_street(_map, next)
					or _corridor.depth(next) > 0):
				opening[next] = true
	var mouths: Array[_Mouth] = []
	var seen := {}
	for tile: Vector2i in opening:
		if seen.has(tile):
			continue
		var mouth := _Mouth.new()
		seen[tile] = true
		mouth.tiles.append(tile)
		var head := 0
		while head < mouth.tiles.size():
			var at: Vector2i = mouth.tiles[head]
			head += 1
			for step in StreetRule.NEIGHBOUR_STEPS:
				var next: Vector2i = at + step
				if opening.has(next) and not seen.has(next):
					seen[next] = true
					mouth.tiles.append(next)
		mouths.append(mouth)
	return mouths
