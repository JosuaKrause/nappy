class_name BuildingPlan
extends RefCounted
## **What the escape's building places, and where**: the building's own hand on the day's machinery.
## The player allows the building its own way of placing events and nothing else of its own
## (minty-lemur #785), so this is the whole of what is the building's: a list of plans
## (`EventPlan`), asked for by the day's planner when the walk is the building's
## (`DayPlanner`), that the day's `EventManager` runs exactly as it runs any plan — streamed in, told
## where she is, summed into the meter, its catches ending the section with their cause — with the
## building's map under them (`InteriorMapPlan`).
##
## *"We can keep the events inside the house relatively minimal"*, so at most one of each: the fire
## on one stairwell, the masked man coming down the other after her, the mouse and the steam in
## the basement, and the explosions outside. **Deterministic from the stream handed in**, so a retry
## handed the same seed is the same building rather than an easier one.

## The basement's steam vents, one entry per vent: how often each one blows, in seconds.
##
## *"Have multiple fixed locations with steam that fully block the path and have them turn off an
## on in different intervals so it becomes a timing puzzle."* **The count is the length of this
## list rather than a second constant**, so a vent without a period of its own is not a thing that
## can be written down.
##
## **Three, and no two periods share a factor with each other**, which is the whole of what makes
## the corridor a puzzle instead of a rhythm: 8, 9 and 11 half-seconds are pairwise coprime, so the
## pattern the three of them make together only repeats after their product — 396s, more than twice
## the whole sequence's own clock — and she never walks the same corridor twice. Three rather than
## more because the basement's corridor is about forty tiles end to end and a vent closes it
## outright: a fourth would make the walk a queue of gates rather than a route with waits in it.
##
## **The floor under all three is what one crossing costs, not taste.** *(2026-09-19: "the steam
## frequencies are too slow.")* A vent stands on a one-tile cell and holds her centre
## `EventCatalogue.STEAM_VENT_BODY` + `Tuning.PLAYER_BODY_RADIUS` (16 + 14 = 30px) out, so clearing it
## means covering 60px — 0.48s at `Tuning.WALK_SPEED` (124px/s). A vent's corridor is shut for
## `EventCatalogue.FINALE_STEAM_BLOWS_FOR` and open for the rest of its period, so the shortest period leaves
## `4.0 − 2.0 = 2.0s` of open corridor against that 0.48s: a second and a half of margin, which is
## the "at least a second" a gate owes somebody who started walking a moment too late. Anything
## under 3.5s would stop owing it.
const FINALE_STEAM_PERIODS: Array[float] = [4.0, 4.5, 5.5]

## **How far into their clocks the vents and the explosions outside are as the section begins**, in
## seconds, so that what they are at when she reaches the basement is close to what the corridor's cost was
## found fair at: somebody who never stops is there 15.2s in and walks on once its picture is, 5.75s sooner than
## by a way with a third hallway. She
## reaches it with an empty meter whatever the masked man's stairs cost her, since the lobby takes that off
## (`InteriorScene.EXCITEMENT_DECAY_LOBBY_MULTIPLIER`). A way down that takes longer or shorter moves this
## by as much.
const FINALE_CLOCKS_AHEAD := 5.4

## Which stairwell the fire closes, and it is **always the left one** *(2026-09-19: "there should be
## a fire on the left like it is right now but the top floor right side should be completely blocked
## off with rubble")*. The two have to agree: the rubble shuts the right stairwell off the top floor,
## so a fire on the right as well would leave her nothing to walk down from her own door. The masked
## man takes the other shaft, which is the whole of why the fire is worth having: the way past a fire
## is the other egress, and the other egress has somebody on it.
const BURNING_SIDE := "left"
## The shaft the masked man runs, the one the fire did not take.
const PURSUED_SIDE := "right"
## How far down his line the masked man starts, in px. Further down he is nearer the lobby's door, which catches more
## of those who walk and leaves a runner less room: here a runner on every stick toward that door still passes 15px
## clear of his catch, and his warning is a little over the second he owes her (`EventDef.warning_time()`).
const PURSUER_STARTS_DOWN := 50.0

## The building's plans, from `map` and `rng`, in the order they come into the world.
static func plan(rows: EventCatalogue, map: InteriorMapPlan,
		rng: RandomNumberGenerator) -> Array[EventPlan]:
	var plans: Array[EventPlan] = []
	_place_the_fire(rows, map, plans)
	_place_the_masked_man(rows, map, plans)
	_place_the_basement(rows, map, rng, plans)
	_place_the_explosions_outside(rows, map, plans)
	return plans

## The fire, on the **inner** cell of the first floor's level approach in the burning shaft (the
## cell below that floor's landing, one further in than its door), **always there, never a roll**. It
## closes the flight from the first floor down to the lobby, so her walk from the top is left, then
## right, the only way there is: the rubble sends her down the burning shaft from her own floor, and
## the fire makes her leave it on the floor below and cross that hallway to the other one.
##
## On the outer cell — the door's own — its body would close the way out of the stairwell as well as
## the way down it. One cell in it closes exactly the flight that approach leads onto, and every door
## in the shaft stays reachable: its reach is its own 30px body plus her 14px, and the door tile is
## 64px from the cell it stands on.
static func _place_the_fire(rows: EventCatalogue, map: InteriorMapPlan,
		plans: Array[EventPlan]) -> void:
	var at := fire_tile(map)
	if at == InteriorMapPlan.NOWHERE:
		push_error("the first floor's approach in the %s shaft is not walkable" % BURNING_SIDE)
		return
	plans.append(EventPlan.new(rows.building_fire(), map.tile_to_world(at)))

## The tile the fire stands on, or `InteriorMapPlan.NOWHERE` where the first floor's approach in the
## burning shaft is not walkable. What a walker keeps off to take the way past it.
static func fire_tile(map: InteriorMapPlan) -> Vector2i:
	var landing := map.waypoint("stairwell_%s:landing_first" % BURNING_SIDE)
	var at := landing + Vector2i.DOWN
	if landing == InteriorMapPlan.NOWHERE or not map.is_walkable(at):
		return InteriorMapPlan.NOWHERE
	return at

## How far down the flight below the fire's own tile the steps burn with it, in px, and how far to its left: past the
## foot of the lowest flame by what keeps her picture clear of it.
const _BURNS_DOWN := 110.0
const _BURNS_ASIDE := 4.0 * Tuning.TILE_SIZE

## **The ground below the fire that burns with it**, in world px, stood on by nobody: who comes up from the lobby is stopped
## below the lowest flame and stands clear of the fire, seen whole before it. Nothing in the building needs those steps: the
## way out leaves this shaft by the door above the fire (`InteriorMapPlan.way_out()`), that door is reached from above and
## from its hallway, and she can always turn round and go down. From above the fire's own body stops her first, so nothing
## changes there. It stops her alone, and not what the fire costs her: that is asked of the map, on which these are steps.
## No area where the fire has no tile (`fire_tile()`).
static func burning_steps(map: InteriorMapPlan) -> Rect2:
	var fire := fire_tile(map)
	if fire == InteriorMapPlan.NOWHERE:
		return Rect2()
	var its_tile := map.tile_rect_to_world(Rect2i(fire, Vector2i.ONE))
	return Rect2(its_tile.position.x - _BURNS_ASIDE, its_tile.end.y, its_tile.size.x + _BURNS_ASIDE, _BURNS_DOWN)

## The masked man, on the top flight of the shaft the fire did not take, sent down it each time she steps
## through the door to the middle of it (`EventPlan.come_whenever_she_steps_on()`): *"second you enter
## in the middle and the man chases from the top floor"* (inbox #2568 in frosty-elk).
##
## **He sets off as she steps onto the first floor's right door**, before the door's fade has carried her
## through it, so he is running before she comes out on the stairs and nothing appears in her view.
##
## **His path is the staircase itself, past her door** (`InteriorMapPlan.run_down_the_stairs()`):
## from the top flight, along the landing she came out on and on to the lobby's landing, within reach of
## the doorway and of every corner on it. So there is no place to let him pass; the way is to run down,
## to the lobby's door, whose threshold he does not come onto. She can also go back through her door
## at once, as its picture is there, and then he comes again from the top the next time she takes it.
##
## **He starts `PURSUER_STARTS_DOWN` down that line**, on the first steps of the top flight: from the landing
## itself somebody who walks was out of the lobby's door before he had her. His line ends on the lobby's
## landing, 32px off the door's tile and so further than his catch, and carrying it on to the door catches
## nobody more: whoever outwalks him is through the door before he is at the end of it.
static func _place_the_masked_man(rows: EventCatalogue, map: InteriorMapPlan,
		plans: Array[EventPlan]) -> void:
	var shaft := "stairwell_%s" % PURSUED_SIDE
	var path := _from_further_on(map.run_down_the_stairs(shaft, "%s:landing_first" % shaft),
			PURSUER_STARTS_DOWN, map.ground_rule().travel())
	var way_in := map.door("hallway_first:%s" % PURSUED_SIDE)
	if path.size() < 2 or way_in == null:
		return
	var man := EventPlan.new(rows.by_id("masked_pursuer"), path[0], path)
	man.come_whenever_she_steps_on(map.tile_rect_to_world(Rect2i(way_in.tile, Vector2i.ONE)))
	plans.append(man)

## `path` from `on` px along it, as `ground` says how long a way is, its last leg never cut away whole.
static func _from_further_on(path: PackedVector2Array, on: float, ground: UnshortenedGround) -> PackedVector2Array:
	var left := on
	while path.size() > 1:
		var leg := ground.length(path[1] - path[0])
		if leg > left or path.size() == 2:
			path[0] = path[0].lerp(path[1], minf(left / leg, 0.5))
			break
		left -= leg
		path.remove_at(0)
	return path

## The mouse a third of the way along the basement's own corridor, and the vents on its narrows.
##
## Measured as a walk from the entry rather than written as tile offsets, so nothing here depends on
## the basement's bands staying where they are: the corridor is one route with no branches, so "a
## third of the way along it" stands somewhere she has to pass.
##
## **The vents are not rolled** — *"multiple fixed locations"* — so a lost section is the same puzzle
## again: each on its own narrow (`InteriorMapPlan.vent_sites()`), each coming again on its own period
## out of `FINALE_STEAM_PERIODS`, and staggered so the three do not open the whole corridor at
## once (`FINALE_CLOCKS_AHEAD` into it as she sets out); after that their own periods do it. Between blows there is no instance at
## all, so a vent that is off costs nothing and stops nobody; its grate stays on the floor
## (`grates()`).
static func _place_the_basement(rows: EventCatalogue, map: InteriorMapPlan,
		rng: RandomNumberGenerator, plans: Array[EventPlan]) -> void:
	var walk := map.basement_walk()
	if walk.size() < 4:
		return
	var mouse_at: Vector2i = walk[walk.size() / 3]
	plans.append(EventPlan.new(rows.by_id("alley_mouse"),
			map.tile_to_world(mouse_at)))
	# Spent to keep the stream where it has always been: the mouse's dash is its own short
	# crossing indoors (`EventInstance._alley_crossing_path()`), with no alley to roll one from.
	rng.randf()
	var sites := map.vent_sites()
	var periods: Array[float] = FINALE_STEAM_PERIODS
	if sites.size() != periods.size():
		push_error("the basement corridor offers %d one-tile gates for %d steam vents"
				% [sites.size(), periods.size()])
		return
	var steam := rows.by_id("basement_steam")
	for i in sites.size():
		var vent := EventPlan.new(steam, sites[i])
		vent.come_again_every(periods[i])
		vent.come_first_in(fposmod(periods[i] * float(i + 1) / float(sites.size())
				- FINALE_CLOCKS_AHEAD, periods[i]))
		plans.append(vent)

## How long after she is off the masked man's stairs a first explosion that fell due on them comes, in seconds:
## the door's fade is over and she can see the lobby's windows light.
const EXPLOSION_AFTER_THE_STAIRS := 1.0

## The explosions outside: every `EventCatalogue.FINALE_EXPLOSION_INTERVAL`, the first one interval in
## less `FINALE_CLOCKS_AHEAD`, the row's charge where she is with its notice over
## (`EventCatalogue.explosion_outside()`), and every window lit as it comes. **None comes while she is on
## the masked man's stairs**: she comes out on them to somebody running at her and has him alone to see
## and run from, and there is no window there to say what the noise is. **Where the first one finds her is a
## matter of when she gets there**: somebody who never stops is in the basement by then, and it falls due on
## his stairs for somebody who has lost some 4 to 6 seconds before them. For her it
## comes `EXPLOSION_AFTER_THE_STAIRS` after she has left them, in the lobby, so
## nobody leaves the building without one; a later one is left out, since coming late it would still be
## on her meter as the steam is.
static func _place_the_explosions_outside(rows: EventCatalogue, map: InteriorMapPlan,
		plans: Array[EventPlan]) -> void:
	var row := rows.explosion_outside()
	var bang := EventPlan.new(row, Vector2.INF)
	bang.come_where_she_stands()
	bang.come_first_in(row.comes_again_every() - FINALE_CLOCKS_AHEAD)
	bang.arrive_aged(row.telegraphs_for())
	var top := map.waypoint("stairwell_%s" % PURSUED_SIDE)
	if top != InteriorMapPlan.NOWHERE:
		bang.stay_off(map.tile_rect_to_world(Rect2i(top - InteriorMap.STAIRWELL_TOP_LANDING_LOCAL,
				InteriorMap.STAIRWELL_SIZE)), EXPLOSION_AFTER_THE_STAIRS)
	plans.append(bang)

## **Where each vent's floor grate lies, for the whole escape**: on each vent's own point
## (`InteriorMapPlan.vent_sites()`). A gate she can see only while it is shut is one she finds by
## walking into its notice; a grate lying in the corridor, blowing or not, is one she sees from the
## corner and times. So the grate is floor owned by the vent's place rather than by any blow's
## picture, and each blow's cloud rises out of it. Where it lies is the building's; drawing it is a
## view's (`SteamGrates.lay()`).
static func grates(map: InteriorMapPlan) -> Array[Vector2]:
	return map.vent_sites()
