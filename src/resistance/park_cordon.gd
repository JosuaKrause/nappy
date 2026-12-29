class_name ParkCordon
extends RefCounted
## **Day 12's park, closed by a police cordon** once she has reached its swing *(azure-puffin, inbox
## #666: "the park "closing down" is not diegetic -- the material changes in front of the player";
## asked which effect, "(B) for the park with the added danger that you can get trapped inside
## (which would end the day). the policemen must come from offscreen", and asked how it closes,
## "Cordon closes round the edge")*. Owned and ticked by `ResistanceHappenings`, which starts it
## from `take_the_park()`.
##
## - **Officers come from beyond the camera's view.** Two are placed just out of sight on the
##   sidewalk along the side of the park opposite the last gap (`_spawn_out_of_sight()`: everything
##   the policeman's figure draws wholly outside the camera's whole view, `SpawnSiting`'s
##   `DRAWING_OFF_THE_VIEW`, so nothing is seen to appear) and walk in to
##   the park's edge. Their arrival is the warning: nothing about them telegraphs under the cue
##   rules, since they walk and come toward nobody (`docs/EVENTS.md`, "What telegraphs"), so no
##   screen-edge badge goes up for them.
## - **They walk round what the day stands in their way**, as every figure does: each officer's
##   walk is laid round the day's bodies on the map's blocked record before he sets off
##   (`_lay()`, over the navigator's way round), and walked through the navigator he was handed
##   (`Navigator.walk()`), so a band on the park's sidewalk or a figure in the park stops him as it
##   stops her. Laying the walk first is what keeps the close on time: the close is timed and each
##   taper paced over the walk he will take, detours included. Where a solid cuts the sidewalk and
##   the street from the park's edge outward, a taper cuts along the park's own edge row, and a
##   stretch any officer still has to step on is taped once nobody does, while its taper walks on
##   (`_tape_what_he_can()`): **a taper never waits for a taper and an escort never waits for a
##   taper**, so no wait between officers can come round in a cycle. A taper does stand for an
##   escort beside the stretch he is about to tape, as for her and the park's people.
## - **They tape the edge one stretch at a time, working round it from where they arrived**, one
##   each way, so the open part of the edge shrinks to a last gap. A stretch is one tile of a
##   side's edge, more or less; the tape stands on the park's own edge row, half a barrier's depth
##   in (`ParkClosure`'s fence line, the late park's fence, which it matches), and **a taped
##   stretch is solid** (`CordonTape`'s static body), so the last gap is the only way out.
## - **The last gap is checked before it is accepted** (the city skill, "Check before accepting"):
##   the cordon turns the park from a passage into a wall, so the gap is the edge whose outside
##   ground still reaches home with the park's ground blocked, under the day's own obstruction
##   (`EventScheduler.blocked_by()`'s set, which the director hands in), and stands clear of every
##   body and every seal's or hazard's field (`_clear_of_the_day()`); of those, the one nearest
##   her. When no edge qualifies the best one is used and the run log says so (`_choose_the_gap()`).
## - **Nothing is taped through her or anyone the cordon walks out.** The officer about to tape a
##   stretch waits beside it while any part of her collision shape is within reach of it
##   (`HER_REACH`, the pram's circle whichever way she faces), or one of the park's people or their
##   escorts is — a person still standing where they stood, waiting for the escort coming for them,
##   as much as one already walking out; and the last gap waits until everyone being walked out is
##   through it.
## - **Other officers walk the park's people out**: up to `PARK_CLOSING_ESCORTS`, one to
##   each event standing in the park when it starts, who comes in from out of her sight along the
##   way out (`_exit`: through the last gap and along the ground outside it to where she cannot
##   see), sends them off down that same way (`EventInstance.leave_along()`, which walks on past
##   its end until she could not be watching), walks out behind them, and is gone once out of her
##   sight. Anyone in the park already leaving on their own is turned onto the way too. What the
##   day planned in the park that has not streamed in yet is taken out of the day. The crowd never
##   walks a park, so it has no part in this. **The park's own people** (`ParkFigure`, the
##   figures every park has) get up one by one, nearest the gap first, and walk out down the same
##   way by themselves, and whoever she could not see is gone at once
##   (`_send_the_park_people_out()`); a seated person's bench and a child's pail and sand stay.
## - **If the last gap is taped while she is inside the tape, the day ends**: she is shut in the
##   park, a hard fail of its own (`TRAPPED`, `DayController`'s sentence for it). Nothing else about
##   the cordon costs her anything: the officers are not pursuers, catch nobody and carry no field.
## - **The ground stays grass.** What took the park's calm is `CityMap.recompute_calm()` at the
##   touch; the tape is what keeps her from settling the baby in it afterwards.
##
## **Timing: she sees them in time on every park** (`_time_the_close()`). The last gap closes no
## sooner than `PARK_CLOSING_SECONDS` after the touch, and no sooner than the walk from where
## she stood to the gap plus `PARK_CLOSING_WARNING` after the first officer comes into the
## camera's view of where she stood — on a park larger than the view they come into it late, so it
## closes later — and never faster than `PARK_CLOSING_STRETCH_MIN` a stretch. Each taper
## paces himself to that moment. `tests/test_park_cordon_seeds_a.gd` (and `_b`, `_c`) holds both the gap
## and the warning on every seed of a sweep, and `tests/probes/plush_marten_cordon.gd` measures them.
##
## **Deterministic from the moment she touched the swing**: nothing here draws a random number.

## How many officers come to walk the park's people out; anyone past that many is sent off when
## the cordon starts.
const PARK_CLOSING_ESCORTS := 2
## How fast the park's people walk out once an officer has sent them off: an unhurried walk, under
## the officers' own pace so the officer walks out behind them.
const PARK_CLOSING_LEAVE_SPEED := 50.0
## How long after the one before each of the park's own people gets up to walk out, so they leave
## one by one rather than as one body.
const PARK_PEOPLE_STAGGER := 0.5
## How fast the cordon's officers walk in and away: a brisk walk, slower than hers
## (`Tuning.WALK_SPEED`), so they never read as coming after her.
const PARK_CLOSING_OFFICER_SPEED := 80.0
## Day 12's park is cordoned off by the police once she has reached its swing (`ParkCordon`): the
## last gap in their tape closes at the soonest this long after the touch, however long their walk
## in took — the taping is paced to it. It closes later where the first officer would come into
## her view of the swing too late for `PARK_CLOSING_WARNING` (a park larger than the view), or
## where the taping would go faster than `PARK_CLOSING_STRETCH_MIN` a stretch. Staying in the park
## until then shuts her in, which ends the day. Open to overturn once the day is played.
const PARK_CLOSING_SECONDS := 12.0
## The fastest the cordon is taped: a stretch (about a tile of the edge) in no less than this.
const PARK_CLOSING_STRETCH_MIN := 0.3
## How long, beyond the walk from where she stood at the touch to the cordon's last gap, the first
## officer is in her view before the gap closes: time to see him and decide, so the officers'
## arrival is a warning she can act on at a walk on every park (`ParkCordon._time_the_close()`).
const PARK_CLOSING_WARNING := 2.0

## The row whose drawing an officer is — the policeman on foot's (`ModelledFigure.policeman()`) — held
## to `SpawnSiting.Rule.DRAWING_OFF_THE_VIEW` for where an officer may be placed, so nothing of him
## is seen to appear.
const OFFICER_ROW := "policeman_giving_chase"
## The hard fail being shut in the park sends, and the name the day's end and the page's counter
## give it (`Texts.HARD_FAIL_TEXT`, `LossCause.of()`).
const TRAPPED := "park_cordon"
## How far outside the tape the officers walk round it, off the park's own ground and on the
## sidewalk's edge, so they finish outside the cordon they made.
const OFFICER_OUTSIDE := 16.0
## How far short of the last gap a taper stops while it is open, in px of his walk: the bundle under his arm reaches
## on before him, and whoever leaves walks out between the two of them.
const SHORT_OF_THE_GAP := 10.0
## How fast a taper who has waited beside the last gap comes up with his round again.
const COMES_ON_AT := PARK_CLOSING_OFFICER_SPEED * 1.5
## How far apart the two tapers walk in, one behind the other, and how far apart in time the
## escorts set off, at their own pace.
const TAPER_SPACING := 18.0
## How near an escort comes to the person he walks out before sending them off.
const ESCORT_REACH := 20.0
## How far behind the person an escort walks once they are leaving.
const ESCORT_BEHIND := 16.0
## The steps a search for an out-of-sight place along a sidewalk takes, and how many it takes at
## most each way.
const SEARCH_STEP := Tuning.TILE_SIZE * 0.5
const SEARCH_STEPS := 80
## How far her collision shape reaches from her centre, and so how near a stretch's line her centre
## may be before its officer waits: the pram's circle (`Stroller.PRAM_BODY_RADIUS`, 8px) centred
## `Tuning.PLAYER_BODY_RADIUS` (14px) out along her facing, 22px in all, taken whichever way she
## faces, since the facing follows the input and turns the pram into a line the moment she steers;
## plus half the tape's depth and a margin. Narrower and the tape's static body goes down through
## the pram and the slide pushes her off it, inward as often as not.
const HER_REACH := Tuning.PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS \
		+ CordonTape.DEPTH * 0.5 + 2.0
## The same for one of the park's people or an officer walking them out: a walker's body, half the
## tape's depth and a margin.
const WALKER_REACH := Tuning.PLAYER_BODY_RADIUS + CordonTape.DEPTH * 0.5 + 2.0
## How far in from the last gap the park's people and their escorts aim before crossing it, so they
## walk out square through it.
const GAP_INSIDE := Tuning.TILE_SIZE * 0.75
## The step along a planned walk at which `_time_the_close()` asks whether an officer is in view.
const SIGHT_STEP := 4.0
## How near the person he walks out an escort's way up to them ends, tile centre to them, where
## their own body takes the ground they stand on: a tile and a half, so the tiles beside theirs,
## corners included, all qualify and the nearest by the way wins.
const BESIDE := Tuning.TILE_SIZE * 1.5
## How far from where his way up to them was laid the person may have gone before an escort lays
## it again.
const REAIM := Tuning.TILE_SIZE * 0.5
## How many tiles round a point a walk is laid through `_standing_point()` looks for ground an
## officer may stand on, when the point itself is under a body.
const STANDING_SEARCH := 3
## How much longer a taper's way round a body outside the park may be than the way along the
## park's own edge row before he takes the edge row: a solid that cuts the sidewalk and the street
## from the park's edge outward, a burst water main's band, leaves no way round outside it short of
## the next block.
const EDGE_ROW_SLACK := Tuning.TILE_SIZE * 4.0
## The most tiles a search for the way out of her sight visits.
const ROUTE_SEARCH_LIMIT := 6000
## How far, in tiles, `_standing_point()` looks for ground off the park for the end of a taper's
## round when `STANDING_SEARCH` finds none.
const OUTSIDE_SEARCH := 8
## How many frames in a row an officer's walk may be cut short and laid again before he gives up on
## the navigator and walks the rest of it straight: half a second at sixty frames, so nothing he
## cannot get round holds the close for good.
const STUCK_FRAMES := 30

## One stretch of the edge: a straight piece of one side of the tape's line, from `a` to `b` in the
## loop's clockwise order, and whether it needs tape at all (a side with a wall behind it has no
## way in to close).
class Stretch extends RefCounted:
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	## Which side of the park it is on, as the way out from it.
	var outward := Vector2i.ZERO
	var needed := true
	var taped := false
	## The edge tiles it stands on, recorded as obstructed once it is taped.
	var tiles: Array[Vector2i] = []
	var node: CordonTape = null

	func length() -> float:
		return a.distance_to(b)

	func across() -> bool:
		return outward.y != 0

## One officer: where he is, what he is walking, and his figure when there is a world to draw in.
class Officer extends RefCounted:
	enum Job { TAPE, ESCORT }
	enum Phase { WAITING, APPROACH, TAPING, ESCORTING, LEAVING, GONE }
	var job := Job.TAPE
	var phase := Phase.WAITING
	## Where his walk has come to. He stands there himself but for a taper at the last gap (`trail`).
	var at := Vector2.ZERO
	var heading := Vector2.DOWN
	var path := PackedVector2Array()
	## Where he stands, and from the last gap on what of his round he has still to walk (`_stand()`).
	var trail: CordonTrail = null
	## The tiles his walks never enter: the park's, for a taper, who works round it from outside;
	## none for an escort, who goes in for his person.
	var avoid := Rect2i()
	var speed := 0.0
	## How long a waiting escort stands before he sets off.
	var wait := 0.0
	## A taper's stretches, in the order he tapes them, and which way he walks each.
	var stretches: Array[Stretch] = []
	## A taper's walk along each of his stretches, laid at set-out round the day's bodies
	## (`_lay_the_round()`): the walk from the end of the one before to the end of this one.
	var legs: Array[PackedVector2Array] = []
	## The tiles each leg steps on, the one it starts on left out: what `_still_stepped_on()` asks
	## of his walk still to come.
	var leg_tiles: Array[Dictionary] = []
	var forward := true
	## The legs he has walked, and of the stretches they passed, how many are taped, in his order:
	## the ones between are owed (`_tape_what_he_can()`).
	var next := 0
	var taped_upto := 0
	## Whether he is standing beside a stretch, waiting for her or the park's people to be clear.
	var holding := false
	## How many frames in a row his walk has been cut short and laid again, and whether he has
	## given up on the navigator for the rest of the walk he is on (`_walk_path_for()`).
	var stuck := 0
	var straight := false
	## A taper's pace along the edge, set at the start of each leg (`_pace()`), and the most it may
	## be: his whole round at `PARK_CLOSING_STRETCH_MIN` a stretch, set when he reaches it.
	var tape_speed := 0.0
	var top_speed := INF
	## An escort's person, and where they stood when his way up to them was laid (`Vector2.INF`
	## while he is still on his way in to the gap).
	var person: EventInstance = null
	var aim := Vector2.INF
	var node: CordonOfficer = null
	## What is seen of a taper's work: the poles he lets go and the tape in his hand. Null for an
	## escort, and with no world to draw in.
	var stringer: CordonStringer = null
	## His move each tick (`MoveProposal`), on the map's list of moves while he is out, joined where
	## he stands (`ParkCordon._take_on()`).
	var move := MoveProposal.new()

## One of the park's own people (`ParkFigure`) walking out ahead of the tape: at rest until
## their turn to get up, then a walking figure (`ParkLeaver`) down the way out.
class Leaver extends RefCounted:
	var figure: ParkFigure = null
	var at := Vector2.ZERO
	var heading := Vector2.DOWN
	var path := PackedVector2Array()
	## How long they stay where they are before they get up.
	var wait := 0.0
	## Their walking figure once they are up, null before.
	var node: ParkLeaver = null
	var gone := false

var _map: CityMap
## The day's events (`EventManager`), handed in: what the line is checked clear of, the park's people
## it walks out and what it takes away. Null for none: a rig with no events, where nothing is asked.
var _events: EventManager
## The world the tape, the posts and the officers are drawn in (`WorldContext`), and the art's pages
## they draw from (`AtlasLibrary`), handed in. A null world draws nothing: the line is only geometry.
var _world: WorldContext
var _atlas: AtlasLibrary
## The map's navigator, handed in: what every officer's walk is laid by and walked through.
var _navigator: Navigator
## Where an officer may stand and what the camera sees, handed in (`SpawnSiting`), with what it is
## asked of: his figure's footprint (`DRAWING_OFF_THE_VIEW`) and how he walks (`OPEN_TO_IT`).
var _siting: SpawnSiting
var _drawn: SpawnSiting.Ask
var _stands_on: SpawnSiting.Ask
## What an officer walks as: a figure on foot (`Mover.on_foot()`), stopped by everything that stops
## her, with no reach ahead of him. His walks keep to tile-centre ways and to the park's edge, where
## a reach would only stop him short of a point beside a solid that his feet can stand on.
var _officer_walks := Mover.on_foot()
## How far an officer's body reaches round his feet, for his move
## (`MoveProposal.body_radius()`): the policeman's own figure, as he walks when he is an event
## (`EventInstance.mover_for()` of `OFFICER_ROW`), though his own walks go at no reach.
var _officer_reach := 0.0
## The day's obstruction as the director's reachability answer has it (`EventScheduler.
## blocked_by()`: today's closures plus every body's disc), which the last gap is checked under.
var _blocked: Dictionary
## The park, as its block, and its calm ground in world space.
var _park := Vector2i(-1, -1)
var _area := Rect2()
var _rect := Rect2i()
## The rectangle the tape stands on: the park's ground, half a barrier's depth in. She is shut in
## when she is inside it as the last gap is taped.
var _line := Rect2()
var _stretches: Array[Stretch] = []
var _officers: Array[Officer] = []
## Seconds since she touched the swing.
var _elapsed := 0.0
## When the last gap is to close, seconds after the touch (`_time_the_close()`).
var _deadline := PARK_CLOSING_SECONDS
## The moment the last gap was taped.
var _closed_at := -1.0
## Where the last gap closes, on the line, and the stretches it is (the one chosen and, when it
## continues it on the same side, the one before). Public because a test that stands her in or at the
## gap, or walks her out through it, needs the place before any tape shows it: the world shows the
## gap only once the tapers meet at it.
var last_gap := Vector2.INF
## The stretches the last gap is, with their tiles and the side of the park they face. Public for
## the same reason as `last_gap`: the sweep checks the chosen gap against the map, and a test stands
## her square before it, before any tape shows it. Its line in the CI list of test-only members
## (`tools/test_only_members.txt`) keeps it public with that reason.
var gap: Array[Stretch] = []
## The way out for the park's people and their escorts: from inside the last gap, through it and
## along the ground outside to a place out of her sight, in world points.
var _exit := PackedVector2Array()
## The tiles the way out steps on crossing the park's edge, from inside the last gap to outside it.
var _exit_crossing := {}
## The park's people sent off down `_exit`, still walking out.
var _leaving: Array[EventInstance] = []
## The park's own people walking out (`_send_the_park_people_out()`).
var _people: Array[Leaver] = []
var _started := false
## Where the cordon writes its own account for the run log; the happenings' trace, handed on as it is
## built.
var _trace := RunTrace.new()

## Hands the cordon the trace its account is written to (the happenings' own, handed on).
func use_trace(sink: RunTrace) -> void:
	_trace = sink

## The signals the cordon reports on (`EventBus`'s script), so the bus it is handed has a class.
const _BUS := preload("res://src/autoload/event_bus.gd")
## The bus it says she is shut in on (`hard_fail_triggered`), the happenings' own, handed on as it
## is built (`use_bus()`); none, and a closed cordon tells nobody.
var _bus: _BUS

## Hands the cordon the bus it says she is shut in on.
func use_bus(bus: _BUS) -> void:
	_bus = bus

## The ground outside the park, which the last gap is chosen from (`_ground_outside()`): the
## happenings' own, swept at the dawn and made over as she nears the park where a unit's draw has shut
## more ground since, handed on as it is built (`use_ground()`); the cordon makes one for itself where
## it is handed none.
var _ground: ParkCordonGround

## Hands the cordon the ground outside the park, made ahead where it could be.
func use_ground(ground: ParkCordonGround) -> void:
	_ground = ground

## Hands the cordon where its tapers' hands are in their pictures, read before the day begins; one handed none,
## a rig's, reads the table itself as its first taper is drawn.
func use_hands(places: HandPlaces) -> void:
	_hand_places = places

## Starts closing `block`'s park: the line, its stretches and which of them need tape. Nothing is
## placed until the first `tick()`, which knows where she is and what the camera sees. `blocked` is
## the day's obstruction the last gap is checked under (`DayReach.shut()`, as the director hands it).
## `navigator` is the city's (`City.navigator()`), which the officers walk through; `events` the
## day's, or null for none; `world` where its pieces are drawn, from `atlas`, or null to draw
## nothing; `siting` is the one the officers are placed by: the ground they may stand on and the
## camera's whole view.
## `rows` is the run's catalogue, which the officer's row is read from.
func _init(rows: EventCatalogue, map: CityMap, navigator: Navigator, events: EventManager,
		world: WorldContext, atlas: AtlasLibrary, block: Vector2i, siting: SpawnSiting,
		blocked: Dictionary = {}) -> void:
	var officer := rows.by_id(OFFICER_ROW)
	_officer_reach = EventInstance.mover_for(officer).body_reach()
	_map = map
	_siting = siting
	_drawn = siting.ask_of_drawing(EventFootprints.footprint_of(officer))
	_stands_on = siting.ask_of_ground(Rect2(), _officer_walks)
	_navigator = navigator
	_events = events
	_world = world
	_atlas = atlas
	_blocked = blocked
	_park = block
	_rect = ClosurePlanner.calm_area_rect(map, block)
	_area = map.tile_rect_to_world(_rect)
	var inset := Tuning.CLOSURE_BARRIER_DEPTH * 0.5
	_line = _area.grow(-inset)
	if world:
		_poles = CordonStringer.Poles.new(world, atlas)
	_cut_the_stretches(_rect)

## Whether the last gap has been taped.
func is_closed() -> bool:
	return _closed_at >= 0.0

## Frees everything the cordon put in the world and gives its tiles back — the next morning, or a
## retried day.
func clear() -> void:
	for stretch in _stretches:
		if stretch.node and is_instance_valid(stretch.node):
			stretch.node.queue_free()
		stretch.node = null
		if _map:
			_map.release_obstruction(stretch.get_instance_id())
	for officer in _officers:
		_let_go(officer)
	_officers.clear()
	_leaving.clear()
	for person in _people:
		_let_go_of_the_person(person)
	_people.clear()
	if _poles:
		_poles.clear()

## Once a tick, from `ResistanceHappenings.tick()`. `her` is her position (`Vector2.INF` with no
## player). What is in the camera's whole view is the siting's it was handed.
func tick(delta: float, her: Vector2) -> void:
	_elapsed += delta
	if not _started:
		_started = true
		_set_out(her)
	for officer in _officers:
		_move(officer, delta, her)
	for person in _people:
		_walk_out(person, delta)
	if not is_closed() and _every_stretch_taped() and not _a_taper_inside():
		_close(her)

# ------------------------------------------------------------------- the line ---

## The line's four sides in clockwise order from the north-west corner, each cut into stretches of
## about a tile; a stretch needs tape where the park's edge under it opens onto walkable ground
## (`ParkClosure.fence()`'s runs, the late park's own entrances).
func _cut_the_stretches(rect: Rect2i) -> void:
	var runs: Array[ParkClosure] = ParkClosure.fence(_map, _park)
	var corners: Array[Vector2] = [_line.position, Vector2(_line.end.x, _line.position.y), _line.end,
			Vector2(_line.position.x, _line.end.y)]
	var outs: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	for side in 4:
		var from: Vector2 = corners[side]
		var to: Vector2 = corners[(side + 1) % 4]
		var pieces := maxi(1, roundi(from.distance_to(to) / Tuning.TILE_SIZE))
		for i in pieces:
			var stretch := Stretch.new()
			stretch.a = from.lerp(to, float(i) / pieces)
			stretch.b = from.lerp(to, float(i + 1) / pieces)
			stretch.outward = outs[side]
			stretch.tiles = _edge_tiles(rect, stretch)
			stretch.needed = _opens_out(runs, stretch)
			_stretches.append(stretch)

## The tiles of the park's edge row a stretch stands over.
func _edge_tiles(rect: Rect2i, stretch: Stretch) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var steps := maxi(1, ceili(stretch.length() / (Tuning.TILE_SIZE * 0.5)))
	for i in steps + 1:
		var tile := _map.world_to_tile(stretch.a.lerp(stretch.b, float(i) / steps))
		tile.x = clampi(tile.x, rect.position.x, rect.end.x - 1)
		tile.y = clampi(tile.y, rect.position.y, rect.end.y - 1)
		if not found.has(tile):
			found.append(tile)
	return found

func _opens_out(runs: Array[ParkClosure], stretch: Stretch) -> bool:
	for run in runs:
		if run.outward() != stretch.outward:
			continue
		for tile in stretch.tiles:
			if run.covers_tile(tile):
				return true
	return false

## Whether a taper stands inside the park's ground: the last gap does not close on one. His round
## ends outside (`_lay_the_round()`) and the tile he stands on inside holds its stretch
## (`_still_stepped_on()`), so this only keeps it so.
func _a_taper_inside() -> bool:
	for officer in _officers:
		if officer.job == Officer.Job.TAPE and officer.phase != Officer.Phase.GONE \
				and _rect.has_point(_map.world_to_tile(officer.at)):
			return true
	return false

func _every_stretch_taped() -> bool:
	for stretch in _stretches:
		if stretch.needed and not stretch.taped:
			return false
	return true

## The loop parameter of the point of the line nearest `point`: its distance clockwise round the
## line from the north-west corner.
func _along(point: Vector2) -> float:
	var best := 0.0
	var nearest := INF
	var walked := 0.0
	for stretch in _stretches:
		var on := Geometry2D.get_closest_point_to_segment(point, stretch.a, stretch.b)
		var distance := on.distance_to(point)
		if distance < nearest:
			nearest = distance
			best = walked + stretch.a.distance_to(on)
		walked += stretch.length()
	return best

## The index of the stretch boundary (a stretch's `a`) nearest the loop parameter `s`.
func _boundary_at(s: float) -> int:
	var perimeter := _perimeter()
	var best := 0
	var nearest := INF
	var walked := 0.0
	for i in _stretches.size():
		var difference := absf(fposmod(walked - s + perimeter * 0.5, perimeter) - perimeter * 0.5)
		if difference < nearest:
			nearest = difference
			best = i
		walked += _stretches[i].length()
	return best

func _perimeter() -> float:
	var total := 0.0
	for stretch in _stretches:
		total += stretch.length()
	return total

## Where an officer stands beside a point of the line: `OFFICER_OUTSIDE` out from it, off the park.
func _outside(point: Vector2, outward: Vector2i) -> Vector2:
	return point + Vector2(outward) * OFFICER_OUTSIDE

# ------------------------------------------------------------------ the gap ---

## **Which stretch the last gap is**, checked before it is accepted. A candidate is a stretch that
## needs tape, with the stretch before it when that one continues it on the same side, since the
## two tapers finish on those two together. It qualifies when the ground outside every stretch of
## it reaches home with the park's own ground blocked under the day's obstruction (`_blocked`),
## the tile the way out walks out across included (`_crossing_reaches()`), and
## the point outside it stands clear of every body and field (`_clear_of_the_day()`); of those the
## nearest `her` (the park's middle with no player) wins. When none qualifies, the candidate that
## reaches home is preferred to the one that only stands clear, and the run log says what was given
## up.
func _choose_the_gap(her: Vector2) -> int:
	var ground := _ground_outside()
	var best := -1
	var best_rank := 3
	var best_distance := INF
	for k in _candidates_nearest_first(her):
		var reaches := _crossing_reaches(_gap_point(k), _stretches[k].outward, ground)
		var clear := true
		for stretch in _gap_of(k):
			reaches = reaches and _outside_reaches(stretch, ground)
			clear = clear and _clear_of_the_day(_point_outside(stretch))
		var rank := (0 if reaches else 2) + (0 if clear else 1)
		var distance := her.distance_to(_gap_point(k))
		if rank < best_rank or (rank == best_rank and distance < best_distance):
			best = k
			best_rank = rank
			best_distance = distance
		if rank == 0:
			# Nearest first, so no candidate after the first one that reaches home and stands clear
			# ranks better, or is as good and nearer.
			break
	if best < 0:
		return 0
	var other_calm_reached := _map.reaches_calm_outside(ground, _rect)
	if best_rank > 0:
		_trace.note("contact", "no stretch of the park's edge opens onto ground that reaches "
				+ "home clear of the day's events: the last gap is the best of them (reaches home: "
				+ "%s, clear of bodies and fields: %s)" % [best_rank < 2, best_rank % 2 == 0])
	if not other_calm_reached:
		_trace.note("contact", "with the park cordoned off, no other calm ground is reached "
				+ "from home")
	return best

## **The stretches that may be the last gap, nearest `her` first**, a stretch of the same distance in
## the line's own order: the stretches that need tape, in the order `_choose_the_gap()` takes the
## best of them in. Asking a candidate means walking the day's bodies (`_clear_of_the_day()`) for
## each stretch of its gap, so the nearest one that qualifies is found without asking the rest.
func _candidates_nearest_first(her: Vector2) -> Array[int]:
	var found: Array[int] = []
	var away := PackedFloat64Array()
	away.resize(_stretches.size())
	for k in _stretches.size():
		if _stretches[k].needed:
			found.append(k)
			away[k] = her.distance_to(_gap_point(k))
	found.sort_custom(func(a: int, b: int) -> bool:
		return a < b if away[a] == away[b] else away[a] < away[b])
	return found

## The stretches a gap at stretch `k` is: `k`, and the stretch before it when that one needs tape
## on the same side.
func _gap_of(k: int) -> Array[Stretch]:
	var found: Array[Stretch] = [_stretches[k]]
	if _is_two_wide(k):
		found.append(_stretches[posmod(k - 1, _stretches.size())])
	return found

## Whether the gap at stretch `k` is two stretches wide: the stretch before it needs tape on the
## same side.
func _is_two_wide(k: int) -> bool:
	var before := _stretches[posmod(k - 1, _stretches.size())]
	return before.needed and before.outward == _stretches[k].outward and before != _stretches[k]

## Where the gap at stretch `k` is, on the line: the boundary between its two stretches, or the
## middle of its one.
func _gap_point(k: int) -> Vector2:
	var stretch := _stretches[k]
	if _is_two_wide(k):
		return stretch.a
	return (stretch.a + stretch.b) * 0.5

## The point a tile out from the middle of a stretch, on the ground outside the park.
func _point_outside(stretch: Stretch) -> Vector2:
	return _a_tile_out((stretch.a + stretch.b) * 0.5, stretch.outward)

## The point a step on from `at` in the direction `outward` (one of the four, a unit step of tiles): the size of the first
## tile beyond the park on that side, which is a street's sidewalk and not 32 px, whichever way the step goes and whether
## `at` is on the line inside the park or already outside it.
func _a_tile_out(at: Vector2, outward: Vector2i) -> Vector2:
	return at + Vector2(outward) * _map.grid().size_beyond(_rect, outward)

## Walking distance from home over the day's obstruction with the park's own ground blocked, as the
## cordon leaves it.
func _ground_outside() -> PackedInt32Array:
	if not _ground:
		_ground = ParkCordonGround.new(_map)
	return _ground.outside(_rect, _blocked)

## The edge tile the way out crosses the line on at `point`, a gap's point: the one it stands in.
func _crossing_tile(point: Vector2) -> Vector2i:
	var edge := _map.world_to_tile(point)
	edge.x = clampi(edge.x, _rect.position.x, _rect.end.x - 1)
	edge.y = clampi(edge.y, _rect.position.y, _rect.end.y - 1)
	return edge

## Whether the tile beyond the edge tile the way out crosses at `point` reaches home. A gap is two
## stretches wide, and some tile outside it may reach home (`_outside_reaches()`) while the one the
## way walks out across is under the day's obstruction.
func _crossing_reaches(point: Vector2, outward: Vector2i, ground: PackedInt32Array) -> bool:
	var out := _crossing_tile(point) + outward
	return _map.in_bounds(out) and _map.reaches(ground, out)

## Whether the ground outside a stretch — the tile beyond each of its edge tiles — reaches home.
func _outside_reaches(stretch: Stretch, ground: PackedInt32Array) -> bool:
	for tile in stretch.tiles:
		var out := tile + stretch.outward
		if _map.in_bounds(out) and _map.reaches(ground, out):
			return true
	return false

## Whether `point` stands clear of everything the day put down that bounds or bites: farther from
## each body than its obstruction and her whole shape (`HER_REACH`), and outside the field of any
## body that carries one (a car crash's, which is there to stop her walking past it) and the
## lethal reach of anything that ends the day (`WalkEvents.is_clear_at()`). The park's own people
## are not asked: they are being walked out.
func _clear_of_the_day(point: Vector2) -> bool:
	return not _events or _events.walk_events().is_clear_at(point, HER_REACH, _area)

# -------------------------------------------------------------- setting out ---

## The first frame: the last gap, which way round each taper works to it from the side opposite,
## every officer placed just out of sight, and when the gap is to close.
func _set_out(her: Vector2) -> void:
	var from := her if her != Vector2.INF else _area.get_center()
	var perimeter := _perimeter()
	var meeting := _choose_the_gap(from)
	gap = _gap_of(meeting)
	last_gap = _gap_point(meeting)
	var arrival := _boundary_at(fposmod(_along(last_gap) + perimeter * 0.5, perimeter))
	var count := _stretches.size()
	var clockwise := posmod(meeting - arrival, count)
	if clockwise == 0:
		clockwise = count / 2
	var first := Officer.new()
	var second := Officer.new()
	for i in clockwise:
		first.stretches.append(_stretches[(arrival + i) % count])
	for i in count - clockwise:
		second.stretches.append(_stretches[posmod(arrival - 1 - i, count)])
	second.forward = false
	var start: Stretch = _stretches[arrival]
	var door := _outside(start.a, start.outward)
	var spawn := _spawn_out_of_sight(door, start.outward)
	var spawn_at: Vector2 = spawn[0]
	var away: Vector2 = spawn[1]
	var kerb: Vector2 = spawn[2]
	for officer: Officer in [first, second]:
		officer.job = Officer.Job.TAPE
		officer.phase = Officer.Phase.APPROACH
		officer.speed = PARK_CLOSING_OFFICER_SPEED
		officer.avoid = _rect
		officer.at = spawn_at
		var behind := spawn_at + away * TAPER_SPACING
		if officer == second and _stands(_map.world_to_tile(behind), _rect):
			officer.at = behind
		officer.path = _lay(officer.at, PackedVector2Array([kerb, door]), _rect)
		officer.legs = _lay_the_round(officer)
		_take_on(officer)
	_exit = _way_out_through_the_gap(her)
	_exit_crossing = _tiles_along(_exit[0], _exit.slice(1, 2))
	_send_escorts()
	_send_the_park_people_out()
	_time_the_close(her)
	_trace.note("contact", "the police set out to cordon the park at block %s: %d stretches, "
			% [_park, _needed_count()] + "the last gap at %s, closing %.1fs after the swing"
			% [last_gap, _deadline])

func _needed_count() -> int:
	var count := 0
	for stretch in _stretches:
		if stretch.needed:
			count += 1
	return count

## **Where an officer comes from**: out from `door` across the sidewalk by a tile, then along that
## sidewalk one way or the other, half a tile at a time, to the first place none of his figure
## would be in the camera's whole view and his feet are on ground he may stand on today, off the
## park's — the nearer of the two ways. Answers `[spawn, direction from the sidewalk point to it,
## the sidewalk point]`.
func _spawn_out_of_sight(door: Vector2, outward: Vector2i) -> Array:
	var kerb := _a_tile_out(door, outward)
	var along := Vector2(absf(float(outward.y)), absf(float(outward.x)))
	var best := Vector2.INF
	var best_steps := SEARCH_STEPS + 1
	var best_way := along
	for way: Vector2 in [along, -along]:
		for step in range(1, SEARCH_STEPS + 1):
			var at := kerb + way * SEARCH_STEP * step
			if not _stands(_map.world_to_tile(at), _rect) or _seen(at):
				continue
			if step < best_steps:
				best_steps = step
				best = at
				best_way = way
			break
	if best == Vector2.INF:
		best = kerb + along * SEARCH_STEP * SEARCH_STEPS
	return [best, best_way, kerb]

## Whether any of an officer's figure standing at `feet` would be seen: any of it in the camera's
## whole view (`SpawnSiting.Rule.DRAWING_OFF_THE_VIEW` refuses).
func _seen(feet: Vector2) -> bool:
	return not _siting.allows(SpawnSiting.Rule.DRAWING_OFF_THE_VIEW, _drawn, feet)

# ---------------------------------------------------------------- the timing ---

## **When the last gap closes**: `PARK_CLOSING_SECONDS` after the touch, or later where the
## first officer would come into the camera's view of where she stood too late for her to walk from
## there to the gap with `PARK_CLOSING_WARNING` to spare. Each taper's whole walk is known
## here, laid round the day's bodies (`_lay()`) — the walk in, then round the edge at the pace that
## ends it at the deadline — so the point of it where he first comes into view is a fraction of it,
## and the deadline is solved for rather than searched: walking in, he is seen at a fixed time;
## going round, at `t_edge + f·(T − t_edge)`, so `T − t_seen ≥ W` needs `T ≥ t_edge + W / (1 − f)`.
## The earlier of the two tapers sets it.
## A park neither of them comes into view of from where she stood closes on the plain clock, and
## the run log says so. **And never faster than `PARK_CLOSING_STRETCH_MIN` a stretch**, the
## floor `_reach_the_edge()` paces to, folded in here so that `_deadline` is when the gap closes.
func _time_the_close(her: Vector2) -> void:
	var walk_to_the_gap := her.distance_to(last_gap) / Tuning.WALK_SPEED if her != Vector2.INF \
			else 0.0
	var wanted := walk_to_the_gap + PARK_CLOSING_WARNING
	var soonest := INF
	var paced := PARK_CLOSING_SECONDS
	for officer in _officers:
		if officer.job != Officer.Job.TAPE:
			continue
		var walk_in := PackedVector2Array([officer.at])
		walk_in.append_array(officer.path)
		var t_edge := _length_of(walk_in) / officer.speed
		paced = maxf(paced, t_edge + PARK_CLOSING_STRETCH_MIN * officer.stretches.size())
		var seen := _first_seen_along(walk_in)
		if seen >= 0.0:
			soonest = minf(soonest, seen / officer.speed + wanted)
			continue
		var round := _round_path(officer)
		var length := _length_of(round)
		seen = _first_seen_along(round)
		if seen < 0.0 or length <= 0.0 or seen >= length:
			continue
		var share := seen / length
		soonest = minf(soonest, t_edge + wanted / (1.0 - share))
	_deadline = paced
	if soonest == INF:
		if her != Vector2.INF:
			_trace.note("contact", "no officer of the park's cordon comes into her view from "
					+ "where she stood: it closes on the plain clock")
		return
	_deadline = maxf(_deadline, soonest)

## The distance along `points` at which an officer standing there would first be seen, or -1.
func _first_seen_along(points: PackedVector2Array) -> float:
	var walked := 0.0
	for i in range(1, points.size()):
		var from := points[i - 1]
		var length := from.distance_to(points[i])
		var steps := maxi(1, ceili(length / SIGHT_STEP))
		for j in steps + 1:
			var at := from.lerp(points[i], float(j) / steps)
			if _seen(at):
				return walked + length * float(j) / steps
		walked += length
	if points.size() == 1 and _seen(points[0]):
		return 0.0
	return -1.0

static func _length_of(points: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
	return total

## A taper's whole walk round the edge, from where he reaches it: his legs (`_lay_the_round()`) one
## after the other — the walk `_begin_stretch()` hands him a stretch at a time.
func _round_path(officer: Officer) -> PackedVector2Array:
	var points := PackedVector2Array([_edge_reached_at(officer)])
	for leg in officer.legs:
		points.append_array(leg)
	return points

## Where a taper reaches the edge: the end of his walk in.
func _edge_reached_at(officer: Officer) -> Vector2:
	return officer.path[officer.path.size() - 1] if not officer.path.is_empty() else officer.at

## **A taper's walk round the edge, laid at set-out**, one leg a stretch: beside each of his
## stretches in turn, `OFFICER_OUTSIDE` out from the line, and round the outside of every corner
## between two of them, each leg laid round the day's bodies off the park's ground (`_lay()`).
func _lay_the_round(officer: Officer) -> Array[PackedVector2Array]:
	var legs: Array[PackedVector2Array] = []
	var at := _edge_reached_at(officer)
	# Where the straight walk stands, which the corners are measured from; `at` is where the laid
	# walk does, which differs only where a body put a point somewhere else.
	var beside := at
	for stretch in officer.stretches:
		var straight := PackedVector2Array()
		var on_the_line := _start_of(officer, stretch)
		var start := _outside(on_the_line, stretch.outward)
		if beside.distance_to(start) > 1.0:
			# He is beside the corner on the side he has just finished: round it by its outside, out
			# from the corner by both sides' offsets at once.
			straight.append(beside + (start - on_the_line))
			straight.append(start)
		beside = _outside(_end_of(officer, stretch), stretch.outward)
		straight.append(beside)
		var leg := _lay(at, straight, _rect)
		legs.append(leg)
		at = leg[leg.size() - 1]
	# **The round ends off the park**, so he is outside the tape when the last gap closes: a last
	# point the edge row took is walked on to the nearest ground outside.
	if not legs.is_empty() and _rect.has_point(_map.world_to_tile(at)):
		var out := _standing_point(at, _rect, OUTSIDE_SEARCH)
		legs[legs.size() - 1].append_array(_lay(at, PackedVector2Array([out]), _rect.grow(-1)))
	officer.leg_tiles.clear()
	at = _edge_reached_at(officer)
	for leg in legs:
		officer.leg_tiles.append(_tiles_along(at, leg))
		at = leg[leg.size() - 1]
	return legs

# ---------------------------------------------------------------- laying walks ---

## **A walk laid round the day's bodies before it is walked**: through `points` from `from`, each
## leg kept straight where the navigator takes the whole of it, and where it does not, the
## navigator's way round to the point (`Navigator.path()`), never entering a tile of `avoid`. A
## point on ground an officer may not stand on gives way to the nearest ground he may
## (`_standing_point()`). Every officer's walk is laid by this before he walks it, so what the
## close is timed and paced over is the walk he takes.
##
## **A taper kept off the park may still cut along its edge row** (`avoid` less its outer ring of
## tiles) where the way round outside is more than `EDGE_ROW_SLACK` longer or there is none: ahead
## of him the edge is not taped yet, so he steps in by it and out again.
##
## `settle` false keeps every point where it is, for the rest of a walk already laid.
func _lay(from: Vector2, points: PackedVector2Array, avoid: Rect2i,
		settle := true) -> PackedVector2Array:
	var laid := PackedVector2Array()
	var at := from
	var inner := avoid.grow(-1) if avoid.has_area() else avoid
	for point in points:
		var to := point
		if settle:
			to = _standing_point(point, avoid)
			if to == point and not _stands(_map.world_to_tile(point), avoid):
				to = _standing_point(point, inner)
		var way := PackedVector2Array()
		if not _walks_whole(at, to):
			way = _navigator.path_round(at, to, _officer_walks, avoid, inner, EDGE_ROW_SLACK)
		if way.is_empty():
			way.append(to)
		laid.append_array(way)
		at = to
	return _round_what_stands(from, laid)

## `points` walked from `from`, led round what stands in the park where whoever walks can take the way round
## (`ParkFurniture.way_round_what_stands()`): who sits gets up to the front of their bench, and nobody goes through one, nor through a fountain.
func _round_what_stands(from: Vector2, points: PackedVector2Array) -> PackedVector2Array:
	var park := _map.park_furniture(_park)
	if park == null:
		return points
	var led := PackedVector2Array()
	var at := from
	for point in points:
		var way := park.way_round_what_stands(at, point)
		var is_open := true
		for number in way.size() - 1:
			is_open = is_open and _walks_whole(at if number == 0 else way[number - 1], way[number])
		if is_open and way.size() > 1 and _walks_whole(way[-2], point):
			led.append_array(way)
		else:
			led.append(point)
		at = point
	return led

## Whether an officer walks the whole straight line from `from` to `to`.
func _walks_whole(from: Vector2, to: Vector2) -> bool:
	var leg := to - from
	return _navigator.step(from, leg, _officer_walks) == leg

## `point` where an officer may stand on it, otherwise the middle of the nearest tile within
## `reach` tiles of it that he may stand on, off `avoid`; `point` itself where none is.
func _standing_point(point: Vector2, avoid: Rect2i, reach := STANDING_SEARCH) -> Vector2:
	var tile := _map.world_to_tile(point)
	if _stands(tile, avoid):
		return point
	var best := point
	var nearest := INF
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var near := tile + Vector2i(dx, dy)
			var centre := _map.tile_to_world(near)
			if centre.distance_to(point) < nearest and _stands(near, avoid):
				nearest = centre.distance_to(point)
				best = centre
	return best

## Whether an officer may stand on `tile` today, off `avoid`: ground open to him
## (`SpawnSiting.Rule.OPEN_TO_IT`) that is not the park's own.
func _stands(tile: Vector2i, avoid: Rect2i) -> bool:
	return _open_to_him(tile) and not avoid.has_point(tile)

## Whether `tile` is ground open to an officer (`SpawnSiting.Rule.OPEN_TO_IT`).
func _open_to_him(tile: Vector2i) -> bool:
	return _siting.allows(SpawnSiting.Rule.OPEN_TO_IT, _stands_on, _map.tile_to_world(tile))

## **An escort's way up to his person**: straight to beside them where nothing stands between
## (the line toward them cut where their own body begins, `Navigator.trim()`, ending within
## `BESIDE` of them — the person's own position is never open ground, since their body takes it),
## otherwise the navigator's way round to beside them and on toward them as far as the ground lets
## him.
func _way_up_to(from: Vector2, to: Vector2) -> PackedVector2Array:
	var straight := _navigator.trim(PackedVector2Array([from, to]), _officer_walks)
	if straight.size() > 1 and straight[1].distance_to(to) <= BESIDE:
		return PackedVector2Array([straight[1]])
	var way := _navigator.path(from, to, _officer_walks, Rect2i(), BESIDE)
	if not way.is_empty() and way[way.size() - 1] == to:
		return way
	var last := way[way.size() - 1] if not way.is_empty() else from
	var toward := _navigator.trim(PackedVector2Array([last, to]), _officer_walks)
	if toward.size() > 1:
		way.append(toward[1])
	elif way.is_empty():
		way.append(from)
	return way

# ------------------------------------------------------------ the way out ---

## **The way out through the last gap**: from inside it, across the line square to it, then over
## the ground outside — never the park's own, never anything the day has blocked — to the nearest
## place neither out of her sight nor nearer her than `Tuning.OUT_OF_SIGHT` would be, by sidewalk
## where the sidewalk gets there and across the road where it does not. What the park's people
## leave by and their escorts come in by.
func _way_out_through_the_gap(her: Vector2) -> PackedVector2Array:
	var outward := Vector2(gap[0].outward)
	var points := PackedVector2Array([last_gap - outward * GAP_INSIDE,
			last_gap + outward * OFFICER_OUTSIDE])
	points.append_array(_route_away(_crossing_tile(last_gap) + gap[0].outward, her))
	return points

## Tile centres from `start` to the nearest tile out of her sight, as `_way_out_through_the_gap()`
## says, with the straight runs between corners dropped. Just `start` when it already is.
func _route_away(start: Vector2i, her: Vector2) -> PackedVector2Array:
	var found := _search_away(start, her, false)
	if found.is_empty():
		found = _search_away(start, her, true)
	if found.is_empty():
		return PackedVector2Array([_map.tile_to_world(start)])
	var points := PackedVector2Array()
	for i in found.size():
		var keep := i == 0 or i == found.size() - 1 \
				or found[i] - found[i - 1] != found[i + 1] - found[i]
		if keep:
			points.append(_map.tile_to_world(found[i]))
	return points

## A breadth-first search from `start` over ground an officer may stand on (`CityMap.passable()`)
## outside the park and clear of the day's obstruction, roads only when `roads`, to the first tile
## out of her sight. The tiles of the way
## there, or empty when none is found within `ROUTE_SEARCH_LIMIT`.
func _search_away(start: Vector2i, her: Vector2,
		roads: bool) -> Array[Vector2i]:
	var came_from := {start: start}
	var queue: Array[Vector2i] = [start]
	var head := 0
	while head < queue.size() and head < ROUTE_SEARCH_LIMIT:
		var tile := queue[head]
		head += 1
		var centre := _map.tile_to_world(tile)
		var far := her == Vector2.INF or centre.distance_to(her) >= Tuning.OUT_OF_SIGHT
		if far and not _seen(centre):
			var route: Array[Vector2i] = [tile]
			while route[0] != start:
				route.push_front(came_from[route[0]])
			return route
		for step: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			var next := tile + step
			if came_from.has(next) or not _may_walk(next, roads):
				continue
			came_from[next] = tile
			queue.append(next)
	return []

func _may_walk(tile: Vector2i, roads: bool) -> bool:
	if not _open_to_him(tile) or _rect.has_point(tile) or _blocked.has(tile):
		return false
	return roads or _map.tile_at(tile) != GameEnums.TileType.ROAD

## The way out from `from`, in order: all of `_exit` from inside the park, by way of the gap, or
## from its point nearest `from` for someone already outside it, who is not walked back in. Someone
## standing on the ground the way out crosses the edge on (`_exit_crossing`) — in the gap itself —
## goes straight out from there rather than in to the point inside the gap first: one standing in
## the edge row would walk back over the tile they stood on, which their own body holds on the
## record until they are gone, and be stopped there for good.
func _way_out_from(from: Vector2) -> PackedVector2Array:
	if not _exit.is_empty() and _exit_crossing.has(_map.world_to_tile(from)) \
			and _rect.has_point(_map.world_to_tile(from)):
		return _exit.slice(1)
	if _line.grow(WALKER_REACH).has_point(from) or _exit.is_empty():
		return PackedVector2Array(_exit)
	var nearest := INF
	var start := 0
	for i in _exit.size():
		if _exit[i].distance_to(from) < nearest:
			nearest = _exit[i].distance_to(from)
			start = i
	return _exit.slice(start)

## `_exit` walked the other way, from its far end in through the gap: an escort's way in.
func _way_in() -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(_exit.size() - 1, -1, -1):
		points.append(_exit[i])
	return points

# ------------------------------------------------------------- the park's people ---

## One escort to each person standing in the park, up to `PARK_CLOSING_ESCORTS`, the rest
## sent off at once; what the day planned in the park that has not streamed in is taken out of it.
## A person is anything live in the park that stands or strolls there: not the playground (an
## ambient row with no figure), and not anything that came for her or drives (a pursuer, a car).
## Each escort comes in along the way out, from its far end, which is out of her sight.
func _send_escorts() -> void:
	if not _events:
		return
	# Not in the world yet, and out of her sight by construction (it would be streamed in otherwise).
	_events.take_away_the_unseen_within(_area)
	var sent := 0
	for live in _events.instances():
		if not _walks_out(live):
			continue
		if live.is_on_its_way_out() or sent >= PARK_CLOSING_ESCORTS:
			_send_off(live)
			continue
		var escort := Officer.new()
		escort.job = Officer.Job.ESCORT
		escort.phase = Officer.Phase.WAITING
		escort.wait = sent * TAPER_SPACING / PARK_CLOSING_OFFICER_SPEED
		escort.speed = PARK_CLOSING_OFFICER_SPEED
		escort.person = live
		escort.at = _exit[_exit.size() - 1]
		escort.path = _lay(escort.at, _way_in(), escort.avoid)
		_take_on(escort)
		sent += 1
	if sent > 0 or not _leaving.is_empty():
		_trace.note("contact", "%d officers come to walk the park's people out, %d more sent off "
				% [sent, _leaving.size()] + "on their own, through the last gap")

## Whether a live event is one of the park's people, to be walked out.
func _walks_out(live: EventInstance) -> bool:
	if not live or not is_instance_valid(live) or live.is_gone():
		return false
	if not _area.has_point(live.global_position):
		return false
	return not live.is_ambient() and not live.was_sent_at_her() and not live.drives()

## Sends one person in the park off on foot, out through the last gap and down the way out
## (`EventInstance.leave_along()`: no field and no cue, and gone only once she could not be
## watching, never at the way's end), or the manager's own retirement for one that cannot leave. One
## already leaving on their own is turned onto the way rather than left to walk straight away from
## her, through the tape. A row that stands where it was placed has no departure of its own, so it
## walks out at `PARK_CLOSING_LEAVE_SPEED`.
func _send_off(person: EventInstance) -> void:
	if not person or not is_instance_valid(person) or person.is_gone() or _leaving.has(person):
		return
	var speed := PARK_CLOSING_LEAVE_SPEED if person.departure_speed() <= 0.0 else 0.0
	if not person.leave_along(_way_out_from(person.global_position), speed, _rect):
		if _events:
			_events.retire(person)
		return
	_leaving.append(person)

# ------------------------------------------------------- the park's own people ---

## **The park's own people walk out too**: the figures every park has (`ParkFigure`, handed
## by the world it draws in, `WorldContext.park_people_within()`). Whoever she could see gets up in
## turn, nearest the last gap first, `PARK_PEOPLE_STAGGER` apart, and walks out on foot down the
## way out at `PARK_CLOSING_LEAVE_SPEED`, laid round the day's bodies (`_lay()`); a child on a swing
## sits on until the seat hangs straight down (`ParkFigure.gets_up_in()`); whoever she could
## not see is taken away at once, out of her sight. A seated person's bench stays, and a child's pail:
## who sat gets up to its front and walks round it, as everybody walks round the others.
func _send_the_park_people_out() -> void:
	if not _world:
		return
	var figures := _world.park_people_within(_area)
	var gap_at := last_gap
	figures.sort_custom(func(a: ParkFigure, b: ParkFigure) -> bool:
		return a.position.distance_squared_to(gap_at) < b.position.distance_squared_to(gap_at))
	var walking := 0
	for figure in figures:
		if not _seen(figure.position):
			figure.step_away()
			continue
		var person := Leaver.new()
		person.figure = figure
		person.at = figure.position
		person.wait = figure.gets_up_in(walking * PARK_PEOPLE_STAGGER)
		person.path = _lay(person.at, _way_out_from(person.at), Rect2i())
		_people.append(person)
		walking += 1
	if not figures.is_empty():
		_trace.note("contact", "%d of the park's people get up and walk out through the last gap, "
				% walking + "%d out of her sight are gone" % (figures.size() - walking))

## One of the park's people's tick: standing where they stood until their turn, then up and walking
## down the way out, and gone once she could not see them.
func _walk_out(person: Leaver, delta: float) -> void:
	if person.gone:
		return
	if person.node == null:
		if not _seen(person.at):
			person.figure.step_away()
			person.gone = true
			return
		person.wait -= delta
		if person.wait > 0.0:
			return
		_get_up(person)
	var from := person.at
	var step := PARK_CLOSING_LEAVE_SPEED * delta
	while step > 0.0 and not person.path.is_empty():
		var next := person.path[0]
		var left := person.at.distance_to(next)
		if left <= step:
			person.at = next
			step -= left
			person.path.remove_at(0)
		else:
			person.at += (next - person.at) / left * step
			step = 0.0
	if person.at != from:
		person.heading = (person.at - from).normalized()
	person.node.position = person.at
	person.node.walk(person.heading, from.distance_to(person.at))
	if not _seen(person.at):
		_let_go_of_the_person(person)

## The figure at rest gets up: drawn no more where it stood, and a walking figure in its coat in its
## place in the same tick, so nobody vanishes and nobody appears.
func _get_up(person: Leaver) -> void:
	person.figure.step_away()
	var node := ParkLeaver.new()
	node.dress(_atlas, person.figure.look(), person.figure.coat())
	node.position = person.at
	person.node = node
	_world.add_entity(node)

func _let_go_of_the_person(person: Leaver) -> void:
	if person.node and is_instance_valid(person.node):
		person.node.queue_free()
	person.node = null
	person.gone = true

# ----------------------------------------------------------------- walking ---

## **An officer's tick, recorded and committed** (`MoveProposal`, the world's shape for every
## mover's step): his move is opened where he stands, he is walked through the navigator, which
## checks each part of the walk as he takes it, and the pose the walk ended on is recorded on the
## move and committed, before his figure is shown there. Nothing can change the move between: it is
## the pose he publishes for the others to read, since he keeps his course (`MoveProposal.gives_way()`
## false). What the tick acts on as he walks — a stretch taped at the end of a leg, the edge reached,
## a person sent off, gone out of her sight — is acted on at a pose the navigator has already let
## him take, which nothing after takes back.
func _move(officer: Officer, delta: float, her: Vector2) -> void:
	officer.move.propose(officer.trail.stands_at())
	match officer.phase:
		Officer.Phase.WAITING:
			officer.wait -= delta
			if officer.wait <= 0.0:
				officer.phase = Officer.Phase.APPROACH
		Officer.Phase.APPROACH:
			if officer.job == Officer.Job.ESCORT:
				_approach_the_person(officer, delta, her)
			elif _walk_path(officer, officer.speed * delta):
				_reach_the_edge(officer)
		Officer.Phase.TAPING:
			_tape(officer, delta, her)
		Officer.Phase.ESCORTING:
			_escort(officer, delta)
		Officer.Phase.LEAVING:
			_walk_path(officer, officer.speed * delta)
			_maybe_gone(officer)
	_stand(officer, delta)
	officer.move.step_to(officer.trail.stands_at())
	officer.move.commit()
	_show(officer, delta)
	_string(officer, her)

## Walks `step` pixels down the officer's path, dropping each point he reaches. True once the path
## is walked.
func _walk_path(officer: Officer, step: float) -> bool:
	return _walk_path_for(officer, step) >= 0.0

## `_walk_path()`, answering what is left of `step` once the path is walked, or -1 while it is not,
## so a taper goes on into his next stretch in the same frame rather than losing the rest of it at
## every stretch's end, which over a large park's forty-odd stretches makes the close late.
##
## Each step goes through the navigator (`Navigator.walk()`), down a walk laid round the day's
## bodies (`_lay()`), so it is taken whole. **Something solid put down after the walk was laid** —
## nothing on the day's plan, which is on the record before he sets out — cuts the step short; the
## rest of the walk is then laid again from where he stands and walked on in the same frame, so he
## goes round it rather than standing at it.
##
## **And it gives up rather than holding the close for good**: an officer whose walk has been cut
## short `STUCK_FRAMES` frames in a row walks the rest of it straight, through whatever stops him,
## and the run log says so. Nothing on the day's record does that to a walk laid round it.
func _walk_path_for(officer: Officer, step: float) -> float:
	if officer.straight:
		return _walk_straight(officer, step)
	var walked := _navigator.walk(officer.at, officer.path, step, _officer_walks)
	_take_the_walk(officer, walked)
	if officer.path.is_empty() or walked.travelled >= step - 0.001:
		officer.stuck = 0
		return walked.left if officer.path.is_empty() else -1.0
	officer.stuck += 1
	if officer.stuck >= STUCK_FRAMES:
		officer.straight = true
		_trace.note("contact", "an officer of the park's cordon at %s finds no way on round what "
				% officer.at + "stands in his way and walks the rest of his walk straight")
		return _walk_straight(officer, step - walked.travelled)
	officer.path = _lay(officer.at, officer.path, officer.avoid, false)
	walked = _navigator.walk(officer.at, officer.path, step - walked.travelled, _officer_walks)
	_take_the_walk(officer, walked)
	return walked.left if officer.path.is_empty() else -1.0

## `step` pixels straight down an officer's walk, through whatever stands on it: what one who has
## given up on the navigator walks (`_walk_path_for()`), until that walk is walked.
func _walk_straight(officer: Officer, step: float) -> float:
	var left := step
	while left > 0.0 and not officer.path.is_empty():
		var to := officer.path[0]
		var gap_left := officer.at.distance_to(to)
		if gap_left > 0.001:
			officer.heading = (to - officer.at) / gap_left
		if gap_left <= left:
			officer.at = to
			left -= gap_left
			officer.path.remove_at(0)
		else:
			officer.at += officer.heading * left
			left = 0.0
	if officer.path.is_empty():
		officer.straight = false
		officer.stuck = 0
		return left
	return -1.0

## Puts an officer where a walk ended, facing the way it last went, with the points it did not
## reach left to walk.
func _take_the_walk(officer: Officer, walked: Navigator.Walked) -> void:
	officer.at = walked.at
	officer.path = walked.points
	if walked.toward != Vector2.ZERO:
		officer.heading = walked.toward

## A taper at the edge: his pace round it is set so his last stretch is taped at `_deadline`,
## counting the corners and the ways round bodies he walks — so the two finish together and the
## last gap closes then — never faster than `PARK_CLOSING_STRETCH_MIN` a stretch.
func _reach_the_edge(officer: Officer) -> void:
	officer.phase = Officer.Phase.TAPING
	if officer.stretches.is_empty():
		return
	officer.top_speed = _length_of(_round_path(officer)) \
			/ (PARK_CLOSING_STRETCH_MIN * officer.stretches.size())
	_plant(officer, _start_of(officer, officer.stretches[0]), true)
	_begin_stretch(officer)

# ------------------------------------------------------------ beside the last gap ---

## **Where a taper stands while the last gap is open: beside it**, at the pole he put down last, so that whoever
## leaves walks out between the two of them. His round runs on into the gap by the clock, and what is decided is
## decided from it: when his last stretch is taped, and so when the gap closes. Once that stretch is taped he comes
## on to its end, short of it while the other's is still open, and once the gap is closed he goes with his round
## again, the one behind the other.
func _stand(officer: Officer, delta: float) -> void:
	officer.trail.round_is_at(officer.at)
	if officer.job != Officer.Job.TAPE:
		return
	if officer.phase == Officer.Phase.TAPING and not officer.trail.has_stopped() and _is_at_the_gap(officer):
		officer.trail.stop()
	if not officer.trail.has_stopped():
		return
	var step := COMES_ON_AT * delta
	if officer.phase == Officer.Phase.LEAVING:
		officer.trail.come_on(step, _behind(officer))
	elif officer.taped_upto == officer.stretches.size():
		officer.trail.come_on(step, SHORT_OF_THE_GAP)

## How far behind his round a taper leaves: the one goes ahead, and the other `TAPER_SPACING` behind him, as they
## walked in, until the way ends.
func _behind(officer: Officer) -> float:
	if officer.forward or officer.path.is_empty():
		return 0.0
	for other in _officers:
		if other.job == Officer.Job.TAPE and other.forward and other.phase != Officer.Phase.GONE:
			return other.trail.left() + TAPER_SPACING
	return 0.0

## Whether a taper has come to within `SHORT_OF_THE_GAP` of the end of his walk before the gap: of his last leg but
## one, or of his last where his last stretch is none of the gap. Not on the park's own ground, where his walk took
## the edge row round a body.
func _is_at_the_gap(officer: Officer) -> bool:
	if officer.stretches.is_empty() or _rect.has_point(_map.world_to_tile(officer.at)):
		return false
	var last := officer.stretches.size() - 1
	var before := last - 1 if gap.has(officer.stretches[last]) else last
	return officer.next > before or (officer.next == before and _left_to_walk(officer) <= SHORT_OF_THE_GAP)

## Whether `stretch` is a taper's piece of the last gap and he has stopped beside it: the pole at its end is put
## down once he has come on to it (`_string_at_the_gap()`).
func _waits_beside(officer: Officer, stretch: Stretch) -> bool:
	return officer.trail.has_stopped() and stretch == officer.stretches[-1] and gap.has(stretch)

## What is seen of a taper beside the last gap. **While it is open the tape lies on the ground across it**, handed
## over to the other one's pole, and whoever leaves steps over it; it is taut from the tick the stretch is taped.
## Then he comes on to the stretch's end and puts down the pole there, where the other one has not.
func _string_at_the_gap(officer: Officer, stretch: Stretch, her: Vector2) -> void:
	var end := _end_of(officer, stretch)
	if stretch.taped:
		var left := officer.trail.stands_at().distance_to(_outside(end, stretch.outward))
		officer.stringer.come_toward(end, left, COMES_ON_AT, false)
		if left <= SHORT_OF_THE_GAP * 0.5:
			officer.stringer.plant(end, false)
		officer.stringer.pull(null, null)
		return
	var start := _start_of(officer, stretch)
	if _poles.at(end) != null:
		officer.stringer.lay_across(start, end)
		return
	for other in _officers:
		if other != officer and other.job == Officer.Job.TAPE and _waits_beside(other, other.stretches[-1]) \
				and other.taped_upto == other.stretches.size() - 1:
			if officer.forward:
				officer.stringer.lay_across(start, _start_of(other, other.stretches[-1]))
			else:
				officer.stringer.pull(null, null)
			return
	officer.stringer.pull(_reach_of(officer, officer.stretches.size() - 1, her), null)

## Sets a taper's pace for the rest of his round at the start of each leg (`_reach_the_edge()`'s
## rule): the same pace all the way round while nothing holds him, and a quicker one after he has
## waited at a stretch, so the wait is made up rather than added to the close — up to his top
## speed, past which the close comes late.
func _pace(officer: Officer) -> void:
	var rest := PackedVector2Array([officer.at])
	for j in range(officer.next, officer.legs.size()):
		rest.append_array(officer.legs[j])
	var left := _deadline - _elapsed
	var wanted := _length_of(rest) / left if left > 0.0 else INF
	officer.tape_speed = minf(wanted, officer.top_speed)

func _start_of(officer: Officer, stretch: Stretch) -> Vector2:
	return stretch.a if officer.forward else stretch.b

func _end_of(officer: Officer, stretch: Stretch) -> Vector2:
	return stretch.b if officer.forward else stretch.a

## Hands the officer the walk along his next stretch, laid at set-out (`_lay_the_round()`), and
## his pace for the rest of the round.
func _begin_stretch(officer: Officer) -> void:
	_pace(officer)
	_set_path(officer, officer.legs[officer.next].duplicate())

## Hands an officer a new walk in place of the one he was on. Having given up on the navigator for
## that one (`_walk_path_for()`) says nothing about this one, so he walks it through the navigator.
func _set_path(officer: Officer, path: PackedVector2Array) -> void:
	officer.path = path
	officer.straight = false
	officer.stuck = 0

## A taper's frame at the edge: whatever he owes taped that can be, then on round at his pace,
## a leg at a time, taping behind him as he goes. He stands only while the stretch next to be taped
## waits for her, one of the park's people or their escorts, or someone still to come out through
## it; and once his pace picks up again after, to make the wait up.
func _tape(officer: Officer, delta: float, her: Vector2) -> void:
	if not _tape_what_he_can(officer, her):
		officer.holding = true
		return
	if officer.holding:
		officer.holding = false
		_pace(officer)
	var left := officer.tape_speed * delta
	while officer.next < officer.stretches.size():
		left = _walk_path_for(officer, left)
		if left < 0.0:
			return
		officer.next += 1
		if officer.next < officer.stretches.size():
			_begin_stretch(officer)
		if not _tape_what_he_can(officer, her):
			officer.holding = true
			return

## **Tapes what a taper owes, in his order**: every stretch whose leg he has walked, up to the
## first that cannot go up yet. One that waits for her, one of the park's people or their escorts
## or someone still to come out answers false, and he stands beside it. One that an officer still
## has to step on (`_still_stepped_on()`) — the taper himself on a later leg, the other on his way
## round, an escort — stays owed while he walks on, and goes up the moment nobody has to. So a
## taper never waits for a taper, and an escort, who walks his person out and waits only behind
## them, never waits for a taper: a taper's wait for an escort beside his stretch cannot come back
## round to him, and no wait cycle can form. In his order, so the open edge stays one gap.
func _tape_what_he_can(officer: Officer, her: Vector2) -> bool:
	while officer.taped_upto < officer.next:
		var stretch := officer.stretches[officer.taped_upto]
		if stretch.needed and not stretch.taped:
			if _is_crossed(stretch, her):
				return false
			if _still_stepped_on(stretch):
				return true
			_tape_up(stretch)
		if not _waits_beside(officer, stretch):
			_plant(officer, _end_of(officer, stretch), officer.taped_upto + 1 < officer.stretches.size())
		officer.taped_upto += 1
	return true

## Whether tape on `stretch` would stop somebody now: it would go up through them, or shut the gap before
## everyone is out.
func _is_crossed(stretch: Stretch, her: Vector2) -> bool:
	return _in_the_way(stretch, her) or (_on_the_way_out(stretch) and _still_to_come_out())

## Whether a body centred at `at` reaching `reach` from its centre overlaps where a stretch's tape
## would stand.
static func _body_on(stretch: Stretch, at: Vector2, reach: float = HER_REACH) -> bool:
	if at == Vector2.INF:
		return false
	var on := Geometry2D.get_closest_point_to_segment(at, stretch.a, stretch.b)
	return on.distance_to(at) < reach

## Whether taping `stretch` now would put it through her, one of the park's people — walking out,
## or standing for the escort coming for them — or an officer walking them.
func _in_the_way(stretch: Stretch, her: Vector2) -> bool:
	if _body_on(stretch, her):
		return true
	for walker in _walkers():
		if _body_on(stretch, walker, WALKER_REACH):
			return true
	return false

## Whether a stretch's tape would stand on the way out: it is the last gap, or its tiles take
## ground the way out crosses the edge on (`_exit_crossing`) — tape is solid, so on that ground it
## would shut the gap to anyone still to come out through it.
func _on_the_way_out(stretch: Stretch) -> bool:
	if gap.has(stretch):
		return true
	for tile in stretch.tiles:
		if _exit_crossing.has(tile):
			return true
	return false

## **Whether any officer still has to step on one of a stretch's tiles**, so taping it now would
## shut it in front of him: on what is left of the walk he is on, and for a taper on every leg of
## his round still to come (all of it while he is walking in) — a way round a body by the park's
## edge row. The tile an officer stands on is not counted, since anyone may walk off a solid he
## stands in, except inside the park, where tape going up round him would shut him in.
func _still_stepped_on(stretch: Stretch) -> bool:
	for officer in _officers:
		if officer.phase == Officer.Phase.GONE:
			continue
		var stands := _map.world_to_tile(officer.at)
		var ahead := _tiles_along(officer.at, officer.path)
		var later := officer.legs.size()
		if officer.job == Officer.Job.TAPE and officer.phase == Officer.Phase.APPROACH:
			later = 0
		elif officer.job == Officer.Job.TAPE and officer.phase == Officer.Phase.TAPING:
			later = officer.next + 1
		for tile in stretch.tiles:
			if ahead.has(tile) or (tile == stands and _rect.has_point(stands)):
				return true
			for j in range(later, officer.legs.size()):
				if officer.leg_tiles[j].has(tile):
					return true
	return false

## The tiles a walk from `from` down `points` crosses, the one it starts on left out.
func _tiles_along(from: Vector2, points: PackedVector2Array) -> Dictionary:
	var crossed := {}
	var at := from
	for point in points:
		var steps := maxi(1, ceili(at.distance_to(point) / (Tuning.TILE_SIZE * 0.25)))
		for i in range(1, steps + 1):
			crossed[_map.world_to_tile(at.lerp(point, float(i) / steps))] = true
		at = point
	crossed.erase(_map.world_to_tile(from))
	return crossed

## Where everyone the cordon walks out through the gap is: the park's people still leaving, every
## escort not yet gone, and each escort's person still standing where they stood until he reaches
## them and sends them off — tape is solid, and up through them it would shut them in.
func _walkers() -> PackedVector2Array:
	var found := PackedVector2Array()
	for person in _leaving:
		if is_instance_valid(person) and not person.is_gone() \
				and not person.is_queued_for_deletion():
			found.append(person.global_position)
	for officer in _officers:
		if officer.job != Officer.Job.ESCORT or officer.phase == Officer.Phase.GONE:
			continue
		found.append(officer.at)
		var person := officer.person
		if is_instance_valid(person) and not person.is_gone() \
				and not person.is_queued_for_deletion() and not _leaving.has(person):
			found.append(person.global_position)
	for person in _people:
		if not person.gone:
			found.append(person.at)
	return found

## Whether anyone the cordon is walking out has still to come out through the last gap: an escort
## not yet in, or one inside or at the line — walking someone out, or sent back out alone because
## his person went before he reached them — or one of the park's people there.
func _still_to_come_out() -> bool:
	var at_the_line := _line.grow(WALKER_REACH)
	for officer in _officers:
		if officer.job != Officer.Job.ESCORT:
			continue
		match officer.phase:
			Officer.Phase.WAITING, Officer.Phase.APPROACH:
				return true
			Officer.Phase.ESCORTING, Officer.Phase.LEAVING:
				if at_the_line.has_point(officer.at):
					return true
	for person in _leaving:
		if is_instance_valid(person) and not person.is_gone() \
				and not person.is_queued_for_deletion() \
				and at_the_line.has_point(person.global_position):
			return true
	for person in _people:
		if not person.gone and at_the_line.has_point(person.at):
			return true
	return false

func _tape_up(stretch: Stretch) -> void:
	stretch.taped = true
	_map.obstruct_tiles(stretch.get_instance_id(), stretch.tiles)
	if not _world:
		return
	var tape := CordonTape.new()
	tape.use_atlas(_atlas)
	tape.set_out(stretch.across(), stretch.length())
	stretch.node = tape
	# A tile-long stretch is one slice of the park's edge, standing at its own feet: the middle of a
	# broadside stretch, the near end of an end-on one (`DrawLayer.slice_feet()`).
	var slices: Array[Node2D] = [tape]
	DrawLayer.add_slices(_world, slices, DrawLayer.slice_feet(stretch.a, stretch.b, 1))

## The poles the tape is strung on, one at every stretch end an officer reaches, never two at one. Null
## with no world to draw in.
var _poles: CordonStringer.Poles = null
## Where the tapers' hands are in their pictures, one table for both; null until handed or first asked.
var _hand_places: HandPlaces = null

## The table the tapers are drawn by.
func _hands() -> HandPlaces:
	if _hand_places == null:
		_hand_places = HandPlaces.new()
	return _hand_places

## The pole at `at` stands from now; `another` says whether the officer has one more to put up.
func _plant(officer: Officer, at: Vector2, another: bool) -> void:
	if officer.stringer:
		officer.stringer.plant(at, another)

## What is seen of a taper's work this tick, from where he is on his round: the next pole leaves his hand in
## time to stand as he comes by, unless somebody is in the way of its stretch, and the tape runs along behind
## him. **Nothing here decides anything**: which stretch closes when is `_tape_what_he_can()`'s.
func _string(officer: Officer, her: Vector2) -> void:
	if not officer.stringer:
		return
	if officer.phase == Officer.Phase.APPROACH and not officer.stretches.is_empty():
		officer.stringer.come_toward(_start_of(officer, officer.stretches[0]), _left_to_walk(officer),
				officer.speed, true)
		return
	var k := officer.taped_upto
	if k >= officer.stretches.size() - 1 and _waits_beside(officer, officer.stretches[-1]):
		_string_at_the_gap(officer, officer.stretches[-1], her)
		return
	# One who walks on owing a stretch, since somebody has still to step on it, has no tape in his hand.
	var has_it_in_hand := officer.phase == Officer.Phase.TAPING and (k == officer.next or officer.holding)
	if not has_it_in_hand or k >= officer.stretches.size():
		officer.stringer.pull(null, null)
		return
	var now := _reach_of(officer, k, her)
	var next := _reach_of(officer, k + 1, her) if k + 1 < officer.stretches.size() else null
	if k == officer.next and not (now.gets_tape() and now.is_crossed()):
		officer.stringer.come_toward(now.to(), _left_to_walk(officer), officer.tape_speed, next != null)
	officer.stringer.pull(now, next)

func _reach_of(officer: Officer, index: int, her: Vector2) -> CordonStringer.Reach:
	var stretch := officer.stretches[index]
	return CordonStringer.Reach.new(_start_of(officer, stretch), _end_of(officer, stretch), stretch.needed,
			_is_crossed(stretch, her))

## How far an officer has still to walk to the end of the walk he is on.
static func _left_to_walk(officer: Officer) -> float:
	var points := PackedVector2Array([officer.at])
	points.append_array(officer.path)
	return _length_of(points)

## An escort on his way in, along the way out from its far end and through the gap, then up to
## his person (`_way_up_to()`, laid again whenever they have moved off where it was laid for), whom
## he sends off once he reaches them or the end of his way up to them.
func _approach_the_person(officer: Officer, delta: float, her: Vector2) -> void:
	var person := officer.person
	if not person or not is_instance_valid(person) or person.is_gone():
		_leave(officer)
		return
	# Someone who set off on their own before he reached them is turned onto the way out at once,
	# and he walks out behind them from where he is.
	var already := person.is_on_its_way_out() and not _leaving.has(person)
	if not already:
		var there := person.global_position
		if officer.aim != Vector2.INF and officer.aim.distance_to(there) > REAIM:
			officer.aim = there
			_set_path(officer, _way_up_to(officer.at, there))
		var left := _walk_path_for(officer, officer.speed * delta)
		if officer.path.is_empty() and officer.aim == Vector2.INF:
			# Through the gap: on up to them with what is left of the step.
			officer.aim = there
			_set_path(officer, _way_up_to(officer.at, there))
			if left > 0.0:
				_walk_path_for(officer, left)
	var beside := officer.aim != Vector2.INF and officer.path.is_empty()
	if already or beside or officer.at.distance_to(person.global_position) <= ESCORT_REACH:
		_send_off(person)
		officer.phase = Officer.Phase.ESCORTING
		_set_path(officer, _lay(officer.at, _way_out_from(officer.at), officer.avoid))

## Walks out behind the person he sent off, down the same way, never nearer them along it than
## `ESCORT_BEHIND` — measured along the way rather than straight, so he stays behind them rather
## than passing them, he being the faster; once they are gone he walks on and is gone once out of
## her sight.
func _escort(officer: Officer, delta: float) -> void:
	var person := officer.person
	if not person or not is_instance_valid(person) or person.is_gone() \
			or person.is_queued_for_deletion():
		officer.phase = Officer.Phase.LEAVING
		_maybe_gone(officer)
		return
	var points := PackedVector2Array([officer.at])
	points.append_array(officer.path)
	var theirs := PackedVector2Array([person.global_position])
	theirs.append_array(person.way_left())
	var room := _length_of(points) - _length_of(theirs) - ESCORT_BEHIND
	if room > 0.0:
		_walk_path(officer, minf(officer.speed * delta, room))

## The last gap is taped: she is shut in if she is inside the line. Every officer then walks off.
func _close(her: Vector2) -> void:
	_closed_at = _elapsed
	var trapped := her != Vector2.INF and _line.has_point(her)
	if _events:
		_events.take_away_within(_area, ["playground"] as Array[String])
	for officer in _officers:
		if officer.job == Officer.Job.TAPE:
			officer.phase = Officer.Phase.LEAVING
			var from := _map.world_to_tile(officer.at)
			_set_path(officer, _route_away(from, her) if not _rect.has_point(from)
					else PackedVector2Array())
	if trapped:
		_trace.note("contact", "the last gap of the park's cordon is taped %.1fs after the "
				% _elapsed + "swing, with her inside: she is shut in")
		if _bus:
			_bus.hard_fail_triggered.emit(TRAPPED)
	else:
		_trace.note("contact", "the park at block %s is cordoned off %.1fs after the swing, "
				% [_park, _elapsed] + "with her outside")

## Sends an escort whose person has gone before he reached them back down the way out, past
## where she can see: from inside the gap if he is in the park, else from its point nearest him.
func _leave(officer: Officer) -> void:
	officer.phase = Officer.Phase.LEAVING
	_set_path(officer, _lay(officer.at, _way_out_from(officer.at), officer.avoid))

## An officer on his way is gone once none of him could be seen.
func _maybe_gone(officer: Officer) -> void:
	if officer.phase == Officer.Phase.GONE or _seen(officer.at) or _seen(officer.trail.stands_at()):
		return
	officer.phase = Officer.Phase.GONE
	_let_go(officer)

# ------------------------------------------------------------------ figures ---

## Takes an officer on: one of the cordon's from now, his move on the map's list of moves
## (`WorldMap.list_move()`) and his figure in the world.
func _take_on(officer: Officer) -> void:
	_officers.append(officer)
	officer.move.use_body_radius(_officer_reach)
	officer.trail = CordonTrail.new(officer.at)
	_map.list_move(officer.move, officer.at)
	_make_figure(officer)

## Lets an officer go: his move off the map's list and his figure out of the world.
func _let_go(officer: Officer) -> void:
	_map.unlist_move(officer.move)
	if officer.stringer:
		officer.stringer.clear()
	officer.stringer = null
	_free_figure(officer)

func _make_figure(officer: Officer) -> void:
	if not _world:
		return
	var figure := CordonOfficer.new()
	figure.use_atlas(_atlas)
	figure.position = officer.at
	var tapes := officer.job == Officer.Job.TAPE
	if tapes:
		figure.carry_poles(officer.forward, _hands())
	officer.node = figure
	_world.add_entity(figure)
	if tapes:
		officer.stringer = CordonStringer.new(figure, _poles, _world, _atlas)

func _show(officer: Officer, delta: float) -> void:
	var figure := officer.node
	if not figure or not is_instance_valid(figure):
		return
	var stands := officer.trail.stands_at()
	var moved := figure.position.distance_to(stands)
	figure.position = stands
	figure.walk(officer.trail.heading(), moved, delta)

func _free_figure(officer: Officer) -> void:
	if officer.node and is_instance_valid(officer.node):
		officer.node.queue_free()
	officer.node = null
