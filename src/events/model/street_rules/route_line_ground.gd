class_name RouteLineGround
extends RefCounted
## **The free ground round each junction box a route crosses, derived once for a day's rules and
## handed to the two that ask it** (`RouteLineRule`: does her line survive, `WayAcrossRule`: does a
## way across the street survive): the pieces (a box, the route streets meeting it, the openings
## off the street), the flood over them, what has been read of each plan and the answers kept of
## each candidate. A second rule asks the same flood a second question, and a fact derived in two
## places goes two ways (**designing-classes**, "Derived state lives in one object"), so the
## machinery lives here and the rules are the questions.
##
## **Her line** is followed from a route's junction box onto the sidewalks she walks to it and from
## it, against the line reach of every row that counts against it (`EventDef.line_reach()`, a
## pacing row at the ground its beat never leaves free, `EventPlan.denies()`): the box and those
## sidewalks are flooded as one piece of ground, so rows that each leave a free tile at the box and a
## free row along the sidewalk, and between them leave the two unjoined, take her line
## (`keeps_her_line()`). *(inbox #1461 in silky-lemur: "sure", to a rule that follows her line the way
## the free-line probe does, from the crossing onto her sidewalk, for every row that lands near her
## route.)*
##
## **A way across** is a tile against the buildings across the street from one sidewalk of a route
## street (that line's far column), free and joined over free ground to the piece her line survives
## on (`keeps_the_ways_across()`; inbox #2139 in curly-bison). Every sidewalk of every route street is a
## line, the one her routes walk and the one across from it, carried straight on through the box.
## The far column is the box's two far corners and the first `WAY_ACROSS_FAR_TILES` tiles of the far
## sidewalk of each route street on the line, and no further: every unit whose rows can deny a tile
## the ground reads touches every other such unit (below), and a plan at the next box along a street
## is in a unit that does not see this box's. Only a box a route crosses, or an end of the street her
## door opens onto, is a piece (`_route_pieces()`): a box no route cell stands in is guarded by
## nothing here, though a walked sidewalk ends beside it, since her line joins the sidewalk's far end
## to where she leaves without it. An arm of a box ends where the route leaves its street.
##
## **The home street is part of her line**: the street the front door opens onto is the first
## stretch of every route, though the tree does not carry it (a door is not a route), so at each of
## its two junction boxes it is an arm of the line like a route street, both its sidewalks walked, as
## the free-line probe takes the home street as ground from the doorstep. That is a question about
## the ground her line crosses; which routes the day counts as distinct, and the doorstep's
## exemption there, are not touched by it.
##
## It reads what stands round the piece, seals and the region wall included, so what another street
## holds within its reach invalidates here too. Every unit whose rows can deny a tile of a box or of
## a sidewalk's first columns touches every other such unit (the box, its four streets and the lots of
## its four corner blocks: the next box is nine tiles off, past the widest reach), so every pair that
## can close a seam between them is judged together, whichever draws first.
##
## **One case is left open, by the player's condition on it** (inbox #1461 in silky-lemur: leave it
## open and close it only if the free-line probe shows free lines lost): two rows in units at the two
## ends of one walked sidewalk, neither on that street, each reaching far into it from opposite
## sides, do not see each other, and each alone leaves the line. `tests/probes/m129_zero_cost_line.gd`
## measures it. Model: no node.

## How many tiles of a route street's far sidewalk, counted from the box, are ground a way across
## may be joined over and stand in the far column.
const WAY_ACROSS_FAR_TILES := 2

## How far along a street no tile lies (`_take_band()`), and the bound that leaves a band whole.
const _NO_TILE_ALONG := -(1 << 30)
const _NO_LIMIT := 1 << 30

var _map: CityMap
var _corridor: Corridor
## The routes' junction boxes with the ground the flood runs over round each (`_route_pieces()`),
## worked out when the ground is first asked and kept for its life.
var _pieces: Array[_Piece] = []
var _pieces_are_known := false
## Which pieces a box can meet (`RectBuckets`), made with the pieces.
var _piece_buckets: RectBuckets
## What the ground has read of each plan it was asked among (`_reaches()`), by plan: which pieces
## the plan counts against the line at, so a plan is read once a piece however many candidates are
## judged among it. A reading is made again once the plan has changed (`EventPlan.line_version()`).
var _readings := {}
const _MOST_READINGS := 4096
## What the one flood of a candidate answered, by what it was asked (`_answer()`).
var _answers := {}
const _MOST_ANSWERS := 4096
## What the ground has read of the list announced last (`reads_among()`) by piece
## (`_standing_among()`), kept until the next announcement.
var _standing_by_piece := {}
var _announced: Array[EventPlan] = []
var _announced_size := -1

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

## **One line through a box**: a sidewalk of a route street carried straight on through the box.
## `far` are the tiles of the column against the buildings across the street (a way across, when
## one is free and joined), `extra` the first tiles of the far sidewalks of every street on the
## line, ground the flood may carry on over once her line's own ground is found.
class _Line extends RefCounted:
	var far: Array[Vector2i] = []
	var extra: Array[Vector2i] = []

## **A route's junction box and what the flood joins through it**: the box's open tiles, the
## route streets meeting it, the ground off the street (or the end cell of a route to a park) a route
## runs along next to the box or a walked sidewalk (each mouth a four-connected run of it), the world
## rect all of it lies in and the lines a way across is asked of.
class _Piece extends RefCounted:
	var box: Array[Vector2i] = []
	var arms: Array[_Arm] = []
	var mouths: Array[_Mouth] = []
	var lines: Array[_Line] = []
	var world := Rect2()

	## The bit of every line: the answer when each line has a way across.
	func all_ways() -> int:
		return (1 << lines.size()) - 1

## **What the plans a list holds stand for at one piece**: the ones that count against the line and
## reach it, and, as the free-tile loop asks of each tile, whether any of them denies it. Kept for a
## run of candidates judged among the list, so that the plans are read and the tiles asked of them
## once, and a candidate adds only what it denies itself. `ways` is which lines have a way across
## among them alone (a bit a line), `-1` where her line does not survive among them, `NOT_WORKED_OUT`
## until asked.
class _Standing extends RefCounted:
	const NOT_WORKED_OUT := -2
	var plans: Array[EventPlan] = []
	var denied := {}
	var ways := NOT_WORKED_OUT

## **What one flood answers**: whether her line survives, and which lines have a way across, a bit a
## line (only for a piece that is asked).
class _Answer extends RefCounted:
	var survives := false
	var ways := 0

## **What this ground has read of one plan**: for each piece asked, whether the plan counts against
## the line and reaches it, as of the plan's version.
class _Reading extends RefCounted:
	var version := 0
	var reaches := {}
	## Whether every piece the plan reaches is in `reaches` (`read_ahead()`), so one not in it is
	## one it does not reach.
	var is_whole := false

	func _init(of_version: int) -> void:
		version = of_version

## One opening a route runs through next to a piece: a square's cut, a courtyard's archway, the end cell of a
## route to a park.
class _Mouth extends RefCounted:
	var tiles: Array[Vector2i] = []

func _init(map: CityMap, corridor: Corridor) -> void:
	_map = map
	_corridor = corridor

## Whether the ground has a corridor to follow: a walk with no route tree has none, and asks no
## question of it.
func has_routes() -> bool:
	return _corridor != null

## **Does now the work the first ask would do later**: the pieces, at a moment the caller picks
## instead of on the tick of the first ask. Said as often as the caller likes.
func prepare() -> void:
	if _corridor:
		_route_pieces()

## **Reads now the plans of `plans`**, every plan's reading made whole: which of the pieces it counts
## against the line at, found by asking only the pieces its reach box can meet
## (`EventPlan.reach_box()`), so the first candidate judged among the plans finds each plan read at
## every piece it asks.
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

## **Told the list the asks that follow are made among** (`around`, as a rule's `allows()` is handed
## it), so what the plans of it stand for at a piece is read once a list rather than once a
## candidate. The caller keeps the list, and the places of the plans it holds, as they are until it
## announces another; a list that is not the announced one is read where it stands, so an ask
## answers the same announced or not and only its cost differs. **The ground is told once**
## (`StreetInvalidation.reads_among()`), and the two rules asking it keep nothing by list.
func reads_among(around: Array[EventPlan]) -> void:
	_announced = around
	_announced_size = around.size()
	_standing_by_piece = {}

## **Whether `around` is the list announced last and still the size it was**: what an answer made
## from the kept reading may rest on (`reads_among()`).
func is_reading_among(around: Array[EventPlan]) -> bool:
	return is_same(around, _announced) and around.size() == _announced_size

## **The pieces `candidate`'s line reach touches**, by index, in the order the ground holds them: what
## an ask goes over a piece a step.
func pieces_touched_by(candidate: EventPlan) -> PackedInt32Array:
	var touched := PackedInt32Array()
	if not _corridor:
		return touched
	var pieces := _route_pieces()
	var reach := candidate.line_reach()
	for index in pieces.size():
		if candidate.reach_touches(pieces[index].world, reach):
			touched.append(index)
	return touched

## **Whether her line still runs through the piece at `index`** with `candidate` standing among
## `around` (`_flood_among()`), checked before a row is accepted and never repaired after.
func keeps_her_line(index: int, candidate: EventPlan, around: Array[EventPlan]) -> bool:
	var piece := _route_pieces()[index]
	return _answer(index, piece, candidate, _standing_among(around, index, piece, candidate)).survives

## **Whether every line through the piece at `index` that has a way across among `around` has one
## with `candidate` standing too**: the candidate is refused only where it takes the last one, a line
## already without one (the city's own ground) refusing nothing. True where her line does not survive
## (that is `keeps_her_line()`'s refusal, not this one's).
func keeps_the_ways_across(index: int, candidate: EventPlan, around: Array[EventPlan]) -> bool:
	var piece := _route_pieces()[index]
	if piece.lines.is_empty():
		return true
	var others := _standing_among(around, index, piece, candidate)
	var after := _answer(index, piece, candidate, others)
	if not after.survives or after.ways == piece.all_ways():
		return true
	var before := _ways_among(piece, others)
	return before == -1 or (before & ~after.ways) == 0

## Which lines have a way across among `others` alone (a bit a line), `-1` where her line does not
## survive among them: one flood a piece and list, made on the first ask that needs it.
func _ways_among(piece: _Piece, others: _Standing) -> int:
	if others.ways == _Standing.NOT_WORKED_OUT:
		var answer := _flood_among(piece, null, others)
		others.ways = answer.ways if answer.survives else -1
	return others.ways

## **What the one flood of `candidate` among `others` answers at `piece`**, kept by what the answer
## is a function of: the piece, the candidate's row and where it stands and runs, and each plan it is
## judged among at its version (`EventPlan.line_version()`). A unit's draw asks the same row at the
## same place again at every marble it draws, among the same plans where what the marble added is out
## of this piece's reach, and the same question is the same answer. Kept while they stay few.
func _answer(index: int, piece: _Piece, candidate: EventPlan, others: _Standing) -> _Answer:
	var ids := PackedInt64Array()
	for plan in others.plans:
		ids.append(plan.get_instance_id())
		ids.append(plan.line_version())
	var key: Array = [index, candidate.row().id(), candidate.line_reach(),
			candidate.walks_a_beat(), candidate.body_at(), candidate.placed_at(), candidate.walks(),
			ids]
	if _answers.has(key):
		var kept: _Answer = _answers[key]
		return kept
	var answer := _flood_among(piece, candidate, others)
	if _answers.size() >= _MOST_ANSWERS:
		_answers.clear()
	_answers[key] = answer
	return answer

## **What the plans of `around` other than `candidate` stand for at `piece`** (the piece at
## `index` of `_route_pieces()`). Read once a list where the list is the one announced and still
## the size it was (`reads_among()`): a run of candidates is judged among one list, none of them in
## it, hundreds of plans of which each cost a lookup, and reading them again for each is most of what
## a draw's line rule costs. Any other list is read where it stands.
func _standing_among(around: Array[EventPlan], index: int, piece: _Piece,
		candidate: EventPlan) -> _Standing:
	if not is_reading_among(around):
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

## **The flood of one piece**, `candidate` (null for none) standing among `others`:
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
## 5. **The ways across**, for a piece that is asked: the free ground of 4 is carried on over the
##    free first tiles of every route street's sidewalks (both columns), and a line has a way across
##    where a tile of its far column is in it.
##
## A pacing row may lean on the far sidewalk only on his own street: whoever closes that far
## sidewalk stands in a unit touching his, so the two are always judged together. A man on another
## street leaning on a far sidewalk a third unit could close is refused for closing the seam,
## whatever stands across.
func _flood_among(piece: _Piece, candidate: EventPlan, others: _Standing) -> _Answer:
	var standing: Array[EventPlan] = []
	if candidate:
		standing.append(candidate)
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
	for tile in ground:
		if _is_free(tile, candidate, others):
			free[tile] = true
	var reached := {}
	if ends.is_empty():
		for tile in piece.box:
			if free.has(tile) and not reached.has(tile):
				reached.merge(_ground_joined_to([tile] as Array[Vector2i], free))
	else:
		var seen := {}
		for start in ends[0].tiles:
			if not free.has(start) or seen.has(start):
				continue
			var joined := _ground_joined_to([start] as Array[Vector2i], free)
			seen.merge(joined)
			if not piece.box.any(func(tile: Vector2i) -> bool: return joined.has(tile)):
				continue
			var joins_every_end := true
			for i in range(1, ends.size()):
				if not ends[i].tiles.any(func(tile: Vector2i) -> bool: return joined.has(tile)):
					joins_every_end = false
					break
			if joins_every_end:
				reached = joined
				break
	var answer := _Answer.new()
	answer.survives = not reached.is_empty()
	if answer.survives:
		answer.ways = _ways_in(piece, reached, free, candidate, others)
	return answer

## Which lines of `piece` have a way across in the free ground `reached`, carried on over the free
## first tiles of the route streets' sidewalks (`free` gains them): a bit a line.
func _ways_in(piece: _Piece, reached: Dictionary, free: Dictionary, candidate: EventPlan,
		others: _Standing) -> int:
	var more := false
	for line in piece.lines:
		for tile in line.extra:
			if not free.has(tile) and _is_free(tile, candidate, others):
				free[tile] = true
				more = true
	var joined := reached
	if more:
		var starts: Array[Vector2i] = []
		for tile: Vector2i in reached:
			starts.append(tile)
		joined = _ground_joined_to(starts, free)
	var ways := 0
	for i in piece.lines.size():
		if piece.lines[i].far.any(func(tile: Vector2i) -> bool: return joined.has(tile)):
			ways |= 1 << i
	return ways

## Whether no plan of `others` and not `candidate` (null for none) denies `tile` at its own line reach.
func _is_free(tile: Vector2i, candidate: EventPlan, others: _Standing) -> bool:
	var at := _map.tile_to_world(tile)
	if _denied_by(others, tile, at):
		return false
	return candidate == null or not candidate.denies(at, candidate.line_reach())

## **Whether `plan` counts against the line and reaches `piece`** (the piece at `index` of
## `_route_pieces()`), read once a plan and piece: `around` is every plan the day stands, hundreds,
## and a unit's draw asks the rules of every tile of every row it tries, so reading each plan again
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

## What this ground has read of `plan` as of its version: the one kept, or a new one where the plan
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

## The free tiles joined four ways over `free` to any of `starts`, the free ones among them: one
## piece of the free ground.
func _ground_joined_to(starts: Array[Vector2i], free: Dictionary) -> Dictionary:
	var reached := {}
	var queue: Array[Vector2i] = []
	for start in starts:
		if free.has(start) and not reached.has(start):
			reached[start] = true
			queue.append(start)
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

## The routes' junction boxes with the ground the flood runs over round each, worked out once a
## ground: a few dozen boxes, its own facts about the routes. **A box is a piece only where she
## crosses it**: a route cell stands in it (`_is_a_crossing()`). The corridor's list
## (`Corridor.route_junctions()`) also names the far end of every street on the tree, which a route can
## leave by a square's cut or an archway before it gets there, or end beside; such a box is guarded by
## nothing here, since her line joins the arm's far end to the mouth without it. The home street's two
## boxes are pieces whether or not a route crosses one, since her line starts on that street.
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
			if _is_a_crossing(junction, home):
				_pieces.append(_piece_at(junction, walked, home))
		var worlds: Array[Rect2] = []
		for piece in _pieces:
			worlds.append(piece.world)
		_piece_buckets = RectBuckets.new(worlds)
		_pieces_are_known = true
	return _pieces

## Whether the box of `junction` is one she crosses: a route cell stands in it, or it ends the home
## street (`home`, null for none).
func _is_a_crossing(junction: Vector2i, home: StreetNetwork.Segment) -> bool:
	if home != null and (home.a == junction or home.b == junction):
		return true
	var box := _map.lattice().box_rect(junction)
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			if _corridor.carries_a_route(Vector2i(x, y)):
				return true
	return false

## The piece round one route junction. **The arms are the on-corridor streets and the home street,
## and nothing else**: a turning off the corridor is not ground the guarantee is about. `walked` is
## each route street's walked bands, by its key (`Corridor.walked_sidewalks()`); the home street
## (`home`, null for none) has both its sidewalks walked, since she leaves the door onto it with
## no route drawn down either. **A route street's arm is the part of its walked sidewalks that
## runs on from the box** (`_joined_part()`): where the route leaves the street by a square's cut
## or an archway, the arm ends, and the stretch past it, which she never walks, is no ground of her line. A
## route street no walked cell of which touches the box is no arm of it; every sidewalk of a street
## that is not joined to the box, another route's included, is the sidewalk across from the arm's.
func _piece_at(junction: Vector2i, walked: Dictionary, home: StreetNetwork.Segment) -> _Piece:
	var piece := _Piece.new()
	var box := _map.lattice().box_rect(junction)
	var extent := box
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			if _map.is_open(Vector2i(x, y)):
				piece.box.append(Vector2i(x, y))
	for segment in _map.street_network().at_junction(junction):
		var bands: Array[Rect2i] = []
		var is_home := home != null and segment.key() == home.key()
		if is_home:
			bands = _map.lattice().sidewalk_bands(segment.tile_rect(), segment.horizontal)
		elif _corridor.depth(segment.tile_rect().position) == 0 and walked.has(segment.key()):
			bands = walked[segment.key()]
		else:
			continue
		var arm := _Arm.new(segment)
		var away := segment.other_end(junction) - junction
		var reach := _NO_TILE_ALONG
		var joined_bands: Array[Rect2i] = []
		for band in bands:
			var joined := {}
			if not is_home:
				joined = _joined_part(band, Vector2i(signi(away.x), signi(away.y)), box)
				if joined.is_empty():
					continue
			joined_bands.append(band)
			reach = maxi(reach, _take_band(band, segment.horizontal, away, arm.walked,
					arm.walked_end, joined))
		if arm.walked.is_empty() and not is_home:
			continue
		for band in _map.lattice().sidewalk_bands(segment.tile_rect(), segment.horizontal):
			if not joined_bands.has(band):
				_take_band(band, segment.horizontal, away, arm.across, arm.across_end, {}, reach)
		piece.arms.append(arm)
		extent = extent.merge(segment.tile_rect())
	piece.mouths = _mouths_of(piece)
	for mouth in piece.mouths:
		for tile in mouth.tiles:
			extent = extent.expand(tile).expand(tile + Vector2i.ONE)
	piece.world = _map.tile_rect_to_world(extent)
	piece.lines = _lines_of(piece, junction)
	return piece

## **The lines of a box**: one for each sidewalk of each route street meeting it, a street's two
## sidewalks and the opposite street's the same two (a line is the sidewalk carried straight on, so
## the two arms of one axis share theirs). The far column of a line is the tiles against the
## buildings on the other side of the street: the two tiles of it in each of the box's two far
## corners, and the first `WAY_ACROSS_FAR_TILES` tiles of it on the far sidewalk of each route street
## on the line, which are also ground the flood may carry on over (`_Line.extra`, with the sidewalk's
## inner column).
func _lines_of(piece: _Piece, junction: Vector2i) -> Array[_Line]:
	var box := _map.lattice().box_rect(junction)
	var found := {}
	var lines: Array[_Line] = []
	for arm in piece.arms:
		var horizontal := arm.street.horizontal
		var rect := arm.street.tile_rect()
		var bands := _map.lattice().sidewalk_bands(rect, horizontal)
		var away := arm.street.other_end(junction) - junction
		var outward := signi(away.x + away.y)
		for band in bands:
			var other: Rect2i = bands[1] if bands[0] == band else bands[0]
			var at := band.position.y if horizontal else band.position.x
			var first := other.position.y if horizontal else other.position.x
			var low := rect.position.y if horizontal else rect.position.x
			var width := _map.lattice().sidewalk() - 1
			var outer := first if first == low else first + width
			var inner := first + width if first == low else first
			var key := Vector2i(1 if horizontal else 0, at)
			var line: _Line = found.get(key)
			if line == null:
				line = _Line.new()
				found[key] = line
				lines.append(line)
				var corner_low := box.position.x if horizontal else box.position.y
				var corner_high := box.end.x if horizontal else box.end.y
				for along: int in [corner_low, corner_low + 1, corner_high - 2, corner_high - 1]:
					var tile := Vector2i(along, outer) if horizontal else Vector2i(outer, along)
					if _map.is_open(tile):
						line.far.append(tile)
			for k in WAY_ACROSS_FAR_TILES:
				var along := (box.end.x + k if outward > 0 else box.position.x - 1 - k) if horizontal \
						else (box.end.y + k if outward > 0 else box.position.y - 1 - k)
				for across: int in [outer, inner]:
					var tile := Vector2i(along, across) if horizontal else Vector2i(across, along)
					if not rect.has_point(tile) or not _map.is_open(tile) \
							or RouteSidewalkRule.is_a_carriageway_tile(_map, tile, horizontal):
						continue
					line.extra.append(tile)
					if across == outer:
						line.far.append(tile)
	return lines

## **The tiles of `band` a route runs on from the box**: the four-connected run of the band's tiles
## that carry a route (`Corridor.carries_a_route()`, the cell grain), beginning at those that touch the
## box (`box`, the street leaving it in the direction `step`). Empty where no route cell of the band
## touches the box: a sidewalk walked from somewhere else.
func _joined_part(band: Rect2i, step: Vector2i, box: Rect2i) -> Dictionary:
	var part := {}
	var queue: Array[Vector2i] = []
	for y in range(band.position.y, band.end.y):
		for x in range(band.position.x, band.end.x):
			var tile := Vector2i(x, y)
			if _corridor.carries_a_route(tile) and box.has_point(tile - step):
				part[tile] = true
				queue.append(tile)
	var head := 0
	while head < queue.size():
		var at := queue[head]
		head += 1
		for next_step in StreetRule.NEIGHBOUR_STEPS:
			var next: Vector2i = at + next_step
			if band.has_point(next) and not part.has(next) and _corridor.carries_a_route(next):
				part[next] = true
				queue.append(next)
	return part

## Adds a band's open tiles to `tiles` and those of its outermost open column away from the box
## (`away`, a step along the street) to `end`, and answers how far along the street, counted in the
## direction `away` points, the furthest of them lies (`_NO_TILE_ALONG` for none). Open is walkable
## today and not a carriageway tile, so a street built over at its far end ends where its sidewalk
## does. With `only` non-empty the tiles are those of it, and none lies further along than `up_to`
## (the reach of the arm's walked sidewalks, which the sidewalk across from them keeps to).
func _take_band(band: Rect2i, horizontal: bool, away: Vector2i,
		tiles: Array[Vector2i], end: Array[Vector2i], only := {}, up_to := _NO_LIMIT) -> int:
	var outward := away.x + away.y
	var open: Array[Vector2i] = []
	var furthest := _NO_TILE_ALONG
	for y in range(band.position.y, band.end.y):
		for x in range(band.position.x, band.end.x):
			var tile := Vector2i(x, y)
			if not only.is_empty() and not only.has(tile):
				continue
			if not _map.is_open(tile) \
					or RouteSidewalkRule.is_a_carriageway_tile(_map, tile, horizontal):
				continue
			var along: int = (x if horizontal else y) * outward
			if along > up_to:
				continue
			furthest = maxi(furthest, along)
			open.append(tile)
	for tile in open:
		tiles.append(tile)
		var along: int = (tile.x if horizontal else tile.y) * outward
		if along == furthest:
			end.append(tile)
	return furthest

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