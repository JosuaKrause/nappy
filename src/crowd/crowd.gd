class_name Crowd
extends Node
## The city's own traffic: everyone who is not the player and not an event.
##
## This is where the noise floor comes from. Before it, a day could be won by circling the
## starting block, because an empty street was as quiet as a park; the city was decoration.
## Now a street is loud in proportion to how busy it is, a park is quiet because no crowd walks
## it and its own people (`ParkFigure`) make no sound, and the player can see exactly why in both
## cases. Nothing in here is a
## city-wide constant — the floor is emergent, and it is standing right in front of you.
##
## Lookup is a linear scan, as it is for events. The population is an order of magnitude
## larger (around 120 rather than 22) and it is still one distance check each, once per
## physics frame, for the single query the baby makes.
##
## **The crowd lives in a box that travels with the player** rather than being spread across the
## whole map — see `CrowdField` for why, and `Tuning.CROWD_PEDESTRIANS_PER_ACT` for the population
## that box is stated over.
##
## **This node owns no agent as a scene child.** Every `CrowdAgent` is added under `City`'s shared,
## y-sorted `Entities` node (`City.add_entity()`) rather than under here, so that it sorts against
## her and everything else standing in the street.
##
## **The crowd moves on the physics tick.** This node's own tick spaces out the traffic, holds the
## doors and meets the player, and then steps every agent (`_step_the_agents()`), the order the live
## game ran at 30 frames a second before the agents moved on the tick, so an agent's motion and every
## rule about it are one to one at 30Hz on every machine (minty-dolphin #866) and nothing changes for
## a 30fps player. Each agent is drawn interpolated between two ticks (`LaneMover._ready()`).

## The traffic's name on the mark over the player's head, so it can take its own down again and
## nobody else's. See `Stroller.stand_down()`.
const WARNING_SOURCE := &"traffic"

## The reason a car's strike sends out as the hard fail that ends the day
## (`EventBus.hard_fail_triggered`): the one ending that names no catalogue row, and the key of
## its line in `Texts.HARD_FAIL_TEXT`.
const CAR_STRIKE := "car_strike"

## The baked group every `CrowdAgent` draws from — see `assets/atlases/membership.json`'s own
## `crowd` entry for its lifetime: "the crowd node's own life: taken by the first day's crowd and
## held until the node itself is freed, since a page two days both draw is never released between
## them". Acquired once here, by the owner, rather than once per agent: a couple of hundred agents
## acquiring their own reference would still be correct under `AtlasLibrary`'s counting, but it is
## a couple of hundred redundant calls for a page this class already knows the lifetime of.
const ATLAS_GROUP := &"crowd"

## The squared distance from her beyond which a walker can neither make way for her
## (`WalkerStrategy.make_way_for()` reaches `Tuning.CROWD_YIELD_DISTANCE`) nor be in contact with her (`_bump()`
## releases at `Tuning.BUMP_CLEAR_RADIUS`), read by the tick's player half to skip both. The sum of
## the two radii and a pixel more rather than the larger of them, so every walker it skips is one
## both functions' own `length()` tests already refuse, whatever the rounding of a square root;
## a walker inside it is asked by the two functions exactly as before.
const _BEYOND_CONTACT_SQUARED := (Tuning.CROWD_YIELD_DISTANCE + Tuning.BUMP_CLEAR_RADIUS + 1.0) \
		* (Tuning.CROWD_YIELD_DISTANCE + Tuning.BUMP_CLEAR_RADIUS + 1.0)

## Speed of the deflection a contact gives the player. Well under `Tuning.WALK_SPEED`, so a bump
## knocks her off her line without steering her.
const BUMP_SHOVE_SPEED := 55.0

## How close two arrivals have to be for the box to be a *conflict* rather than a queue, and
## therefore for right-before-left to decide it instead of distance.
##
## A car's own length, near enough: closer than that and the second car is behind the first
## through the box rather than beside it. Wider and a car yields to somebody who was never in its
## way; narrower and a symmetric arrival is settled by a couple of pixels of float noise, which is
## right-before-left never actually running.
const CAR_JUNCTION_TIE := 60.0

## How long the exclamation mark stays up over the player after the last horn. Long enough to
## survive the gap between two cars in the same lane.
const CAR_WARNING_HOLD := 1.4

## How much of the separation the player takes; the pedestrian takes the rest. She is pushing
## a pram and they are not, and being shoved by strangers must never take the verb away.
const BUMP_PLAYER_SHARE := 0.3

## How far to either side of a checkpoint gate's own line a car may sit and still count as *in its
## lane*, so `Crowd._stop_for_gates()` can tell a car on the gate's own street from one on a
## different, unrelated corridor. A gate stands on the middle line of its road and a car drives a quarter of the
## road off it (`StreetLane.line()`): 24px on a road of 96px and 32px on one of 128px, the widest, and a few px
## more for a car still steering onto its line.
const GATE_LANE_TOLERANCE := 40.0

## How far to either side of its own line of travel a walker will look for a hut, in px
## (`WalkerDoorHold.LANE_TOLERANCE`, which says what lies how far off a walker's lane): it picks
## out the hut on the walker's own sidewalk and nothing else. The car's own equivalent is
## `GATE_LANE_TOLERANCE`, which is wide where this is narrow, because a carriageway is one lane of
## traffic and a sidewalk has a door structure standing across it.
const WALKER_DOOR_LANE_TOLERANCE := WalkerDoorHold.LANE_TOLERANCE

const BUMP_INNER_RADIUS := 30.0

## Tight, for the reason every crowd radius is tight: the jolt is a body's own source, so it takes
## the same shoulder from `Field.falloff` as everything else, and a wide one charges a bump she is walking
## away from for most of its tail. The cost at the moment of contact is set by the intensity.
const BUMP_OUTER_RADIUS := 62.0

## Centre-to-centre distance at which the player and a pedestrian are touching.
##
## It has to be **under half a lane spacing**, and that is the whole of why it is 14 rather than a
## body's width. The only line with no contact on it is the midline between two lanes; at 18 there
## is no such line anywhere on a two-tile pavement, and walking the arterial costs eleven bumps in
## forty seconds however carefully it is done. At 14, holding that line takes the same walk down to
## two, which is the difference between a toll and a decision.
##
## **How *wide* that clear line is matters as much as whether it exists**, and it is the half that
## is easy to leave unchecked. With lanes a tile apart it is `32 - 2 × 14` — four pixels, something
## a player is occasionally on rather than something she can aim at, worth 15.3 contacts down an
## arterial lane centre against the midline's none. The fix belongs in
## `CrowdLanes.SIDEWALK_LANE_SPREAD`, which moves the lanes apart, and deliberately **not** here:
## this number is what makes a contact mean *walking into somebody*, and buying the line by
## shrinking it would make one require a near-perfect overlap.
const BUMP_RADIUS := 14.0

const BUMP_DURATION := 1.2

## A contact is not a write to the baby's excitement meter — it agitates the *person* she walked into, and
## the crowd sums them like any other body. Excitement stays a pure query; a bump startles the
## agent, never the meter — the invariant the **events** skill and `docs/MECHANICS.md` hold.
##
## **A contact is about eleven points of a hundred-point meter**, so four or five of them lose a day
## on the crowd alone. It is the single most expensive instant on a pavement and it must not be the
## only thing in the game with an opinion: at sixteen points the crowd supplies nearly all of the
## excitement in a lost day and the authored content is decoration.
##
## Read it with `Tuning.CROWD_YIELD_DISTANCE`: people get out of her way, so a contact is what
## carelessness costs, and it costs less when it happens because it is not the whole game.
const BUMP_INTENSITY := 18.0

## Seconds a car has to have been stopped, dead level with a closed checkpoint gate, before it
## opens for it. *(2026-09-02, the player: "cars need to slow down to a full stop before the gate
## opens and they can go ahead again.")* See `Crowd._stop_for_gates()`.
const GATE_STOP_SECONDS := 1.2
## Whether this crowd currently holds `ATLAS_GROUP` — guards two different calls rather than one:
## `start_day()`'s own acquire, taken once on the first day a crowd is built rather than every day
## (PLAYTEST-109, "don't unload anything that might be needed in one day and in the next" — a page
## every day's crowd draws is needed in every one of them, so a release between two days is a
## reload, and `AtlasLibrary.acquire()`'s `load()` is a blocking call in a played moment); and
## `_exit_tree()`'s own release, since the finale's crowd (`main.gd`'s "nobody on the street
## today", which never calls `start_day()`) took nothing and must give nothing back either.
var _atlas_held := false

var _agents: Array[CrowdAgent] = []
## **The crowd as one set of things that charge the baby** (`CrowdSources`), handed to the world
## this crowd walks (`WorldContext.use_excitement_sources()`) and to the halo through it.
var _sources := CrowdSources.new(self)

## The ground a car stands on, a taxi's the same.
var _car := VehicleFootprint.of(VehicleFootprint.CROWD_CAR)

## The crowd as one set of things that charge the baby (`CrowdSources`): the live set, which
## every agent this crowd makes is heard in, so a caller holding it sees today's crowd.
func sources() -> CrowdSources:
	return _sources
## `_agents`' cars and its walkers, each in `_agents`' own order, sorted by `_sort_by_kind()` at
## the top of `_resolve_the_queues()` — the first thing every frame's traffic pass does — and read by
## everything after it in the same frame that is about one kind only: the queue, the turns, the
## junctions, the gates and the doors. **Sorted again when `_agents` is not who they were sorted from, rather than only when
## told**, because suites add and remove agents through `_agents` and `agents()` directly, and a list that waits to be told
## would leave such an agent out of the traffic with nothing to say so. **The crowd itself takes a body out through
## `_take_out_of_the_lists()` alone**, which forgets the sort too. A body's kind is taken before it joins the crowd.
var _cars: Array[CrowdAgent] = []
var _walkers: Array[CrowdAgent] = []
## Everybody `_cars` and `_walkers` were last sorted from; nobody once a body has been taken out of them.
var _sorted_from: Array[CrowdAgent] = []
## Whether new cars are held (`hold_new_cars()`), shared with every agent this crowd makes.
var _entry_hold := CarEntryHold.new()
## The cars parked while new cars were held: out of the simulation and out of the tree, so not
## stepped, not indexed, not drawn and holding no slot (the traffic index, the junction boxes and
## the gates are rebuilt from `_cars` every tick), and given back to the street by
## `let_cars_in()`.
var _parked: Array[CrowdAgent] = []
## The cars seated for day 1's opening shot (`seat_cars_for_the_shot()`), let go rather than parked.
var _shot_cars: Array[CrowdAgent] = []
## The way of the shot's camera and the cars laid out for it (`seat_cars_for_the_shot()`), null but while they are seated;
## the seconds each of `_shot_cars` is in the picture until, by its instance id; and the stream their looks are rolled on.
var _shot_way: CameraWay = null
var _shot_timetable: PanTimetable = null
var _shot_car_leaves: Dictionary[int, float] = {}
var _shot_rng: RandomNumberGenerator = null
## The room a seated car has in its lane, ahead and behind, in px: a few cars' gaps
## (`VehicleFootprint.least_gap()`).
var _shot_car_room := 2.0 * _car.least_gap(false)
## The seconds after a car of the timetable comes into the picture that are asked whether it is short of cars.
const SHOT_CAR_LEADS: Array[float] = [0.0, 0.4, 0.8]
## What the streets the box comes to are owed while the opening shot's camera carries it
## (`seat_walkers_for_the_shot()`), and the day's own count of walkers; null while the box is hers.
var _streets_coming_in: StreetsComingIn = null
## The stretches still owed a walker, the first come first (`_seat_the_walkers_coming_in()`).
var _seats_owed: Array[StreetsComingIn.Stretch] = []
var _day_walkers := 0
## How many stretches of street are asked for a seat in one tick, whether or not one is found: a street that
## comes into the box owes a few dozen walkers at once, a second before it can be seen.
const WALKER_SEATS_PER_TICK := 6
## Seconds until the next parked car re-enters, and the gap between two of them.
var _let_in_clock := 0.0
var _let_in_gap := 0.0
## The crosswalk cars are brought to one at a time while the others are held (`wait_with_a_car_at()`), null for none; how many
## were; whether another comes once none is on its way there (`send_cars_by()`), and the one that waits before it until then.
var _coming_by: CarsComingBy = null
var _brought_by := 0
var _brings_more := false
var _they_wait := false
var _waits_before_it: CrowdAgent = null
## Seconds until a place for such a car is looked for again, after there was none, and how long that is.
var _ask_again_in := 0.0
const ASK_AGAIN_FOR_A_PLACE := 0.25
## What says when new cars are held and let in (`CarFreeStart`), ticked with her position; null for
## a day that has none.
var _car_free_start: CarFreeStart = null

## The seconds the parked cars take to re-enter once let in, so they do not all arrive at the box's
## edge at once.
const LET_IN_OVER := 6.0
## The world the crowd's walkers and cars are drawn in (`WorldContext`), handed in by `setup()`.
var _world: WorldContext
## Today's streets as dawn left them (`DayStreets`), handed in by `setup()`: the region's doors and
## huts the crowd holds walkers at. Null for none, a rig with no streets behind it.
var _streets: DayStreets
var _map: CityMap
## How far out the crowd watches a car so it can sound its horn at her (`Tuning.car_horn_watch()`), for the
## widest road of the map's streets: separate from `Tuning.CAR_ZEBRA_SIGHT`, which is the strike's own
## reach and the give-way scan's. The crowd-traffic skill's "The traffic fairness contract" says why
## there are two.
var _horn_watch := 0.0
## How a walker pushed out of her way moves (`_bump()`): over `_map` through the city's navigator,
## so a contact never shoves anybody into a wall, a barrier or a body.
var _navigator: Navigator
## What a pushed walker moves as: stopped by the ground, today's closures, the soft seals, every
## stationary body and the sidewalk lanes beside one that the crowd's walkers keep off
## (`Mover.WALKER_GROUND`), so a push never shoves one into a strip she could not pass, and not by a
## precinct's posts, which the crowd walks between as it always does (it has no body,
## `CityMap.post_tiles()`).
var _pushed := Mover.of(Mover.GROUND | Mover.CLOSED | Mover.SOFT_SEALS | Mover.WALKER_GROUND)
## Whom the crowd makes way for, bumps and strikes: handed in once the world is live and she walks it
## (`use_player()`, `WorldSimulation.meet_her()`), none until then and in a rig that has none.
var _player: Stroller
## Whether she wants to cross a street at its crosswalk, followed once a tick: what a car waits for there, and the
## events' cars after it (`crosswalk_wish()`).
var _wish: CrosswalkWish
## The main road's curbs as the walkers stand at them while their light is red, and the gap in the cars one of them looks
## for who does not wait for it (`WaitAtTheCurb`).
var _curbs: CurbPlaces
var _gap: GapInTheTraffic
## Who of the crowd is on a road, which its cars look at.
var _people := PeopleOnTheRoad.new()
## What its cars and an event's long one know of each other: the map's (`WorldMap.road_share()`), its own until it has one.
var _share := RoadShare.new()
var _asks_of_the_people := 0
## How long a horn is in the street she stands in, in seconds, read once a tick from her own tile.
var _horn_time := 0.0
## How far from her a car's way can still come to a crosswalk near her, in px.
var _asks_within := 0.0
## Which of `_cars` is the first whose turn it is to be asked while it stands (`_tell_the_cars_of_her()`).
var _asks_from := 0
## Where the patch of simulated streets stands, asked once a tick (`_follow_the_focus()`); none
## leaves the patch where `start_day()` put it.
var _focus: CrowdFocus
## The signals the crowd reports on (`EventBus`'s script), preloaded so the bus it is handed has a
## type to be held as.
const _BUS := preload("res://src/autoload/event_bus.gd")
## Where the crowd reports what happens to her: a bump (`crowd_bumped`), a car's strike
## (`hard_fail_triggered`) and a horn sounded at her (`car_near_miss`). Handed in by `use_bus()`;
## with none, a rig's, the crowd tells nobody.
var _bus: _BUS
## The patch of city being simulated. Held here, moved onto its focus source (`_focus`) every
## tick, and read by every agent when it recycles.
var _field: CrowdField
## Where the cars are, by lane. Filled by `space_out_the_traffic()` out of the buckets it already
## sorts, and read by a car deciding which arm of a junction to turn into. See `TrafficIndex`.
var _traffic := TrafficIndex.new()

## What the crowd and every agent it makes are equipped with, before the first day: what the
## screen shows (null for none: every agent drawn), the frame record's sink the crowd charges
## its time to, and the baked atlas pages its group is held on (`SimulationBuilder` hands the
## crowd what it is itself equipped with).
func equip(screen: CrowdView, frame_timing: CrowdTiming, library: AtlasLibrary) -> void:
	_view = screen
	_timing = frame_timing
	_atlas = library

## `--skip crowd` and `--skip motion` (`DevFlags.skip_words()`), named as
## `SimulationBuilder.leave_out()` is: whether every agent the crowd makes skips its own
## drawing, and whether the crowd's tick steps nobody.
func leave_out(drawing: bool, motion: bool) -> void:
	_skip_agent_drawing = drawing
	_skip_motion = motion

## Hands the crowd the index of where its cars are, which it fills every tick
## (`space_out_the_traffic()`), before a day starts: the agents a day makes are handed this one.
func use_traffic(index: TrafficIndex) -> void:
	_traffic = index
## What the screen shows, handed to every agent so none of them reaches for the viewport. See
## `CrowdView`. None is a crowd with no screen: every agent drawn, and the day's own radius for
## "out of sight". Handed in by `equip()` before the day's agents are made.
var _view: CrowdView = null
## What the crowd and its agents charge their time and their draws to. See `CrowdTiming`; the null
## sink until `equip()` hands another.
var _timing := CrowdTiming.new()
## The baked atlas pages the crowd holds `ATLAS_GROUP` on and every agent draws from
## (`AtlasLibrary`), handed in by `equip()` before the first day and on to every agent it makes;
## a crowd nobody equipped (a suite's) makes its own on its first day.
var _atlas: AtlasLibrary = null
## The lights on the spine. Owned by `City`; the clock is advanced here because this is the class
## a rig steps, and a rig that runs the traffic without running the signals is running a
## different city — see `step()`.
var _signals: TrafficSignals
## A day only ends once, so a second car cannot claim the same run.
var _struck := false
## The car that struck her, while the day it ended is the one being shown; null until one does
## (`car_that_struck_her()`).
var _striker: CrowdAgent = null
## `--skip motion`, handed in by `leave_out()`. `_physics_process` returns before the
## agents step while it is set, so nothing the crowd ticks (every agent's motion, the signals, the
## pockets, the traffic spacing, the index, the junctions, the gates, the doors, the player's own
## make-way and bump scan, the strike and the horn) runs, and the day's population stands where it
## was placed. `step()`, the rig's own tick, is left alone: a rig asked to walk the crowd walks it.
var _skip_motion := false
## `--skip crowd`, handed in the same way: every agent this makes skips its own drawing.
var _skip_agent_drawing := false
## Today's checkpoint gates that hold cars — `GateState`, set once a day by `DayDirector.start()`
## from `DayStreets.region_plan().gate_states()`, less every gate whose boom stays up for the
## traffic (`GateState.holds_cars()`, the main road's). Empty on any day before the wall stands, or in a rig with no
## city behind it. See `_stop_for_gates()`.
var _gates: Array[GateState] = []

## Where today's seals have left carriageway a car can drive into and not out of — a junction with
## all four arms held, and whatever stub of lane is shut in with it. Kept as one object for the day
## and handed to every agent. Walkers have no pocket: sealed-in ground is ground a person walks the
## whole of. See `CrowdPockets`.
var _pockets := CrowdPockets.new()

## Which tiles nothing stops a crowd body on, refreshed once a tick beside the pockets and handed to
## every agent (`ClearGround`). None is a crowd whose agents ask their kind about every tile they scan.
var _ground: ClearGround = ClearGround.new()

## Hands the crowd the record of clear ground its agents look up, or none, before a day starts: the
## agents a day makes are handed this one.
func use_clear_ground(ground: ClearGround) -> void:
	_ground = ground

## Whether a walker nobody sees goes on by a plan (`LanePlan`) until something has to be decided. Either
## way everybody walks and drives the same, tick for tick.
var _uses_plans := true

## Has the crowd's walkers go on by plans, or take the whole step on every tick, before a day starts.
func use_plans(now: bool) -> void:
	_uses_plans = now

## Today's checkpoint huts, as the crowd sees them — one `WalkerDoorHold` per door body that
## detains, rebuilt every `start_day` from `DayStreets.region_plan().door_plans()`. Empty before
## the wall stands or for a rig with no streets, which then holds nobody at anything. See
## `_hold_walkers_at_doors()`, and `WalkerDoorHold` for what a hut's own state actually is.
var _door_holds: Array[WalkerDoorHold] = []

## Today's checkpoint huts (`_door_holds`), for an event figure that queues at them as a walker does
## (`DoorHolds`); a new array every morning, so it is asked for each time and never kept.
func door_holds() -> Array[WalkerDoorHold]:
	return _door_holds

## Told today's gates, and keeps the ones the cars have to stop for. See `_gates`'s own doc for where
## the day's list comes from — `main.gd` is the wiring, not this class, since a `Crowd` has no
## route to the gates' state other than the region plan it already has through `setup()`. **A gate
## that does not hold cars is never the crowd's**: `_stop_for_gates()` never sees it, so no car is
## ever held at it and its boom, up from the morning, is never lowered.
func set_gates(gates: Array[GateState]) -> void:
	_gates = []
	for gate in gates:
		if gate.holds_cars():
			_gates.append(gate)

## The catalogue's `checkpoint_gate`, whose boom a gate's reach is read off (`_under_the_boom_within()`).
var _boom: EventDef

## **How near `gate`'s ground point her centre may come and still have some of her rig under its
## boom**: the boom's body (`checkpoint_gate`'s own shape, read off the row rather than copied here,
## **fitted to the street the gate stands on**: a boom takes its length from the road it lies across,
## `BodySpec.Span.ROAD`, so the catalogue's row, the widest street's, is asked for the gate's own with
## `EventDef.on_the_street_at()`) plus the furthest her rig reaches from her centre, which is the
## pram's body on her circumference ahead of her (`Tuning.PLAYER_BODY_RADIUS` +
## `Stroller.PRAM_BODY_RADIUS`, the reach `PosterWalls.PRESS_REACH` is built from too). Stated over
## the pram rather than over her alone, so an arm cannot come down on the pram she is pushing under
## it either.
func _under_the_boom_within(gate: GateState) -> float:
	return _boom.on_the_street_at(gate.ground_point()).solid_reach() \
			+ Tuning.PLAYER_BODY_RADIUS + Stroller.PRAM_BODY_RADIUS

## Whether she is standing under this gate's arm, so it must not come down on her. `false` before
## the first frame has found her, or in a rig with no player — nobody to lower it onto.
func _is_she_under(gate: GateState) -> bool:
	return _player != null \
			and _player.global_position.distance_to(gate.ground_point()) <= _under_the_boom_within(gate)

## Hands the crowd the world it is drawn in, the map it walks and drives, the lights its traffic
## obeys (`TrafficSignals`), today's streets (`DayStreets`, or null for none) and the navigator a
## push moves a walker by — the city's own (`City.navigator()`), or one over the map
## (`Navigator.new(map)`) for a rig that hands none. The simulation's builder stands a city's
## crowd and hands it the city's own (`SimulationBuilder`); a test hands a bare `WorldContext` and a
## map of its own. `rows` is the run's catalogue, which a boom's reach is read off
## (`_under_the_boom_within()`).
func setup(rows: EventCatalogue, world: WorldContext, map: CityMap, signals: TrafficSignals,
		streets: DayStreets, navigator: Navigator = null) -> void:
	_boom = rows.by_id("checkpoint_gate")
	_world = world
	_map = map
	_wish = CrosswalkWish.new(map, signals)
	_curbs = CurbPlaces.new(map, signals)
	_share = map.road_share()
	_gap = GapInTheTraffic.new(_cars, signals, _share)
	_asks_within = Tuning.CAR_JUNCTION_SIGHT + map.lattice().longest_period_px()
	_horn_watch = Tuning.car_horn_watch(map.lattice().widest_road_px())
	_navigator = navigator if navigator else Navigator.new(map)
	_signals = signals
	_streets = streets
	_field = CrowdField.new(map, map.tile_rect_to_world(
			Rect2i(Vector2i.ZERO, map.size_in_tiles())).get_center())

## Hands the crowd the player it makes way for. Called once the world is live and she walks it
## (`WorldSimulation.meet_her()`); null takes her away, and not the focus source `meet_her()` hands
## beside her (`use_focus()`): a teardown that frees her calls `meet_her(null)`, which drops both.
func use_player(player: Stroller) -> void:
	_player = player
	_wish.forget()
	for agent in _agents:
		agent.lane().strategy().be_told_of_her(WayPastHer.new())

## Whether she wants to cross at a crosswalk, as the crowd follows it: one object for the crowd's life, which the
## simulation's builder hands the events for their own cars.
func crosswalk_wish() -> CrosswalkWish:
	return _wish

## Hands the crowd the source that says where its patch of simulated streets stands (`CrowdFocus`):
## the patch is on it from here and follows it on every tick, `step()` and the live tick alike. The
## game hands one answering with her position, when she is handed in (`WorldSimulation.meet_her()`);
## a rig hands one answering a point it sets. None leaves the patch where `start_day()` put it; a
## source held when a day starts moves the patch off `start_day()`'s focus on the next tick, so a rig
## that starts a day somewhere other than where its last source stood hands none first.
func use_focus(focus: CrowdFocus) -> void:
	_focus = focus
	_follow_the_focus()

## Hands the crowd the bus it reports her bumps, a car's strike and a horn on. The game hands it
## the `EventBus` autoload as it stands the crowd (`SimulationBuilder`), before `setup()`; all three
## reports are about her, so nothing is said before she is handed in.
func use_bus(bus: _BUS) -> void:
	_bus = bus

## Clears yesterday's crowd and populates today's. The population is fixed for the day and
## comes from the act, not the day: the streets thin out as the occupation settles in, and
## act III's empty city is told here rather than announced anywhere.
##
## `focus` is where the day's crowd is built around — the doorstep, in a real run. It defaults
## to the middle of the map, which is what a rig with no player wants and, more to the point, is
## somewhere: leaving the field wherever the last caller put it makes a day's crowd depend on
## the order the tests before it ran in, and a field parked off the map builds the whole
## population on one pixel.
## `city_view` is the recipe-only overview: the field stays over the map and population scales
## by covered area at the existing field density. Ordinary calls retain their moving field.
## `walker_multiplier` and `car_multiplier` scale the act's walkers and cars: the run flow hands the
## day's crowd density (`DaySpec.crowd_density`) to both.
func start_day(day: int, rng: RandomNumberGenerator, focus := Vector2.INF,
		populate := true, city_view := false, uniform_walkers := false, walker_multiplier := 1.0,
		car_multiplier := 1.0) -> void:
	clear()
	# Taken on the first day only — see `_atlas_held`'s own doc for why a day's own end keeps
	# holding this rather than releasing it, and `_exit_tree()` for where it finally does.
	if not _atlas_held:
		if _atlas == null:
			_atlas = AtlasLibrary.new()
		_atlas.acquire(ATLAS_GROUP)
		_atlas_held = true
	_struck = false
	_striker = null
	# The lights go back to the top of their cycle with the traffic. They are a property of the
	# city rather than of the day, so leaving them running reads as the right thing — and it
	# breaks the invariant everything else here is built on: two attempts at the same day from the
	# same seed would then find the same cars at different lights and diverge on the first frame.
	# A day is reproducible or it is not, and this is not the place to spend that.
	if _signals:
		_signals.restart_cycle()
	_field.use_city_view(city_view)
	_field.use_uniform_walkers(uniform_walkers)
	_field.centre_on(focus if focus != Vector2.INF else _map.tile_rect_to_world(
			Rect2i(Vector2i.ZERO, _map.size_in_tiles())).get_center())
	_door_holds = []
	if _streets:
		var plan := _streets.region_plan()
		if plan:
			# Every door body that **detains** — the hut on each sidewalk. The boom over the road
			# detains nobody (`BodySpec.SolidWhen.WHILE_LOWERED`), and it
			# is the cars' in any case: `_stop_for_gates()` is its answer. Which hut a given walker
			# can be held at is a question about that walker's own line of travel rather than about
			# the row, and `_hold_walkers_at_doors()` answers it.
			for body in plan.door_plans():
				if not body.detains_her():
					continue
				var hold := WalkerDoorHold.new(_map.lattice())
				hold.stand_at(body.placed_at())
				_door_holds.append(hold)
	# Before either `_populate` call: `setup()` refuses a spot in a pocket the way it refuses one
	# behind a barrier, and a record built afterwards would refuse nothing on the morning it is most
	# needed. Today's seals are already planned by here — `EventManager.start_day` runs before this
	# in `DayDirector.start()` — and `refresh()` is what catches one that arrives later anyway.
	_pockets.refresh(_map)
	var act := Tuning.act_for_day(day)
	if populate:
		# The recipe overview covers more ground at the existing field's density. Ordinary
		# play keeps its local population and pays for no actors beyond the moving field.
		var area_scale := _map.world_size().x * _map.world_size().y \
				/ pow(Tuning.CROWD_FIELD_RADIUS * 2.0, 2.0) if city_view else 1.0
		var walkers := roundi(Tuning.crowd_pedestrians(act) * area_scale * walker_multiplier)
		if uniform_walkers:
			_populate_uniform_walkers(walkers, rng)
		else:
			_populate(CrowdAgent.Kind.WALKER, walkers, rng)
		_populate(CrowdAgent.Kind.CAR, roundi(Tuning.crowd_cars(act) * area_scale * car_multiplier),
				rng)
		# A morning started held has its cars parked, none of them near her door.
		if _entry_hold.holds():
			_park_every_car()
	# **The unpack the first frame would do anyway, done before the first frame is drawn.** The
	# morning places every car without consulting the ones already placed, so some of them start
	# inside each other and the first `space_out_the_traffic()` pulls them apart — a correction of up
	# to a car's length. A day is started from an *idle* frame, so the engine draws the placement
	# before it ever reaches the physics tick that resolves it, and the street she is standing in on
	# the first frame of a day is the one street that unpack is certain to be seen on. Running the
	# same resolve here means the state the first physics frame is handed is the state it would have
	# left, and there is nothing for it to correct.
	#
	# **This is not spacing the crowd in `start_day`**, which is a different thing and stays refused:
	# that would place cars at `VehicleFootprint.least_gap()` headway and turn a random morning into platoons,
	# which the balance suites read as a street busier than the day asked for. Nothing here chooses a
	# position. It is the front-to-back overlap resolve and only that, so a car that was not inside
	# another one does not move at all.
	#
	# **And the index is filled from it, since the first frame's looks read it before anything
	# else has.** A car turning or recycling on that frame asks `TrafficIndex` whether the road it
	# is about to take is free, and `clear()` has just emptied it — so without this every one of
	# them is told yes. See `_index_the_queues()`. Like the resolve, it moves nobody.
	_resolve_and_settle()

## The overlap resolve and the index filled from it, outside a tick, then every agent's drawn
## position put where the resolve left it: the agents' interpolation was reset when each entered the
## tree, before the resolve nudged some of the cars apart, and a nudge made after that would be
## drawn as a slide from the old spot across the first tick. Every path that resolves outside a
## tick (the day's start, which a checkpoint retry runs again, and an actor placed by hand) goes
## through here.
func _resolve_and_settle() -> void:
	_index_the_queues(_resolve_the_queues())
	for agent in _agents:
		agent.reset_physics_interpolation()

## Moves the patch of simulated streets onto where its focus source says, if it has one.
func _follow_the_focus() -> void:
	if _focus and _field:
		_field.centre_on(_focus.where())
	_seat_the_walkers_coming_in()

## A new agent with everything the crowd hands every one it makes: the flags it runs under, the
## day's traffic, doors, home segments and pockets, what the screen shows and what it charges its
## time to. It is made of the `kind` it will be placed as.
func _make_an_agent(kind: CrowdAgent.Kind) -> CrowdAgent:
	var agent := CrowdAgent.new(kind)
	agent.skip_drawing(_skip_agent_drawing)
	agent.use_crowd_parts(_traffic, _pockets, _view, _timing, _ground)
	agent.use_atlas(_atlas)
	agent.mood().hear_in(_sources)
	agent.use_entry_hold(_entry_hold)
	agent.use_plans(_uses_plans)
	agent.use_overhangs(_world.overhangs())
	return agent

## Exact authoring shares the live crowd's lane, pocket and junction machinery. A rejected
## placement is never replaced by a random one.
func add_recipe_actor(actor_name: String, kind: int, at: Vector2, heading: Vector2,
		speed: float, seed_value: int) -> Dictionary:
	var agent := _make_an_agent(kind as CrowdAgent.Kind)
	var problem := agent.setup_at(kind, _map, _field, seed_value, at, heading, speed)
	if not problem.is_empty():
		agent.free()
		return {"error": problem}
	var placed := agent.lane()
	for other in _agents:
		var there := other.lane()
		if placed.kind() == CrowdAgent.Kind.WALKER and there.kind() == CrowdAgent.Kind.WALKER \
				and at.distance_to(other.position) \
				< placed.shape().rounding_radius() + there.shape().rounding_radius():
			agent.free()
			return {"error": "walker placement overlaps an existing walker"}
		if placed.kind() == CrowdAgent.Kind.CAR and there.kind() == CrowdAgent.Kind.CAR \
				and agent.lane_key() == other.lane_key() \
				and absf(agent.queue_position() - other.queue_position()) < _car.least_gap(agent.travelling_vertically()):
			agent.free()
			return {"error": "car placement overlaps an existing traffic queue"}
	agent.lane().strategy().use_curbs(_curbs, _gap, _people)
	agent.name = actor_name
	_world.add_entity(agent)
	_agents.append(agent)
	_resolve_and_settle()
	return {"actor": agent, "error": ""}

## Makes today's crowd a task scene's: the field is the whole stretch and the crowd enters and
## leaves it at its ends (`CrowdField.use_stretch()`). Called by the scene once its starting
## population is placed.
func use_stretch() -> void:
	_field.use_stretch()
	# A plan knows of no end the street comes to.
	for agent in _agents:
		agent.end_the_plan()

## A capture can report what is actually present across its city view. Effective velocities
## include traffic braking, checkpoint holds and pockets; the sample does not invent motion.
func recipe_coverage() -> Dictionary:
	var counts := {"total": 0, "walkers": 0, "cars": 0, "moving": 0, "moving_cars": 0}
	var result: Dictionary = counts.duplicate()
	result["scope"] = "city" if _field.is_city_view() else "local"
	result["quadrants"] = {}
	for quadrant: String in ["nw", "ne", "sw", "se"]:
		result.quadrants[quadrant] = counts.duplicate()
	var middle := _map.world_size() * 0.5
	for agent in _agents:
		var at := agent.global_position
		var quadrant := ("n" if at.y < middle.y else "s") + ("w" if at.x < middle.x else "e")
		var local: Dictionary = result.quadrants[quadrant]
		var is_a_car := agent.lane().kind() == CrowdAgent.Kind.CAR
		var kind := "cars" if is_a_car else "walkers"
		result.total += 1
		result[kind] += 1
		local.total += 1
		local[kind] += 1
		if not _skip_motion and not agent.velocity().is_zero_approx():
			result.moving += 1
			local.moving += 1
			if is_a_car:
				result.moving_cars += 1
				local.moving_cars += 1
	return result

func clear() -> void:
	for agent in _agents:
		agent.queue_free()
	_free_the_parked()
	_agents.clear()
	_cars.clear()
	_walkers.clear()
	_sorted_from.clear()
	_shot_cars.clear()
	_shot_car_leaves.clear()
	_end_the_shots_seating()
	_coming_by = null
	_waits_before_it = null
	_streets_coming_in = null
	_seats_owed.clear()
	if _field:
		_field.outrun_the_walkers(false)
	# Nobody is standing at a checkpoint any more, and a hut that is still holding a freed walker
	# never lets anybody in again — see `WalkerDoorHold.empty()`.
	for hold in _door_holds:
		hold.empty()
	if _curbs:
		_curbs.empty()
	_people.empty()
	if _gap:
		_gap.empty()
	# With it, yesterday's traffic decides how many rolls one of today's cars needs to find a free
	# lane, and "the same day and seed rebuild the same crowd in the same places" stops being true.
	# The index is state about a frame, not about a run.
	_traffic.rebuild({})
	_traffic.rebuild_boxes({})
	# Does not touch `ATLAS_GROUP` — a page every day's crowd draws is never released between two
	# days, since a release only buys back a reload, and `AtlasLibrary.acquire()`'s `load()` is a
	# blocking call in a played moment (PLAYTEST-109, "don't unload anything that might be needed
	# in one day and in the next"). `_exit_tree()` is the only place this crowd gives it up, once
	# there is no more crowd coming to draw from it.

## The one place `ATLAS_GROUP` is released — reached however this crowd's life actually ends: the
## city torn down on quitting to the title screen mid-day, a test that frees its `City` directly,
## or, harmlessly, the finale's own crowd (`main.gd`'s "nobody on the street today"), which never
## called `start_day()` and so never took a reference to give back — `_atlas_held` is what tells
## those two apart. The library's counts outlive this node (the city's is the sitting's), so a
## reference not given back here is held for the rest of the process rather than for the rest of a
## day.
func _exit_tree() -> void:
	_free_the_parked()
	if _atlas_held:
		_atlas.release(ATLAS_GROUP)
		_atlas_held = false

## Agents alternate axes rather than rolling for one, so a crowd is never accidentally all
## north-south on a day when the coin came up that way.
func _populate(kind: CrowdAgent.Kind, count: int, rng: RandomNumberGenerator) -> void:
	for i in count:
		var agent := _make_an_agent(kind)
		agent.setup(kind, _map, _field, rng.randi(), 0.0 if i % 2 == 0 else 1.0)
		agent.lane().strategy().use_curbs(_curbs, _gap, _people)
		_world.add_entity(agent)
		_agents.append(agent)

## A recipe's even street population is sampled along actual eligible sidewalk lanes.
## Random corridor weights alone can leave a whole pictured side street empty by chance.
## Every candidate uses the same setup_at ground/body rules as an explicitly placed walker;
## after dawn these are ordinary agents, including their turns, collisions and recycling.
func _populate_uniform_walkers(count: int, rng: RandomNumberGenerator) -> void:
	var candidates: Array[CrowdAgent] = []
	for vertical: bool in [false, true]:
		var street := _map.lattice().streets(vertical)
		var crossing := _map.lattice().cross_streets(vertical)
		var corridors := _field.corridor_range(vertical)
		var along := _field.along_bounds(vertical)
		# The tiles that lie whole between the two bounds.
		var first := crossing.coordinate_at(along.x)
		if crossing.px_of(first) < along.x:
			first += 1
		for corridor in range(corridors.x, corridors.y + 1):
			for lane: int in street.sidewalk_lanes():
				for tile in range(first, crossing.coordinate_at(along.y)):
					if crossing.offset_at(tile) >= 0:
						continue
					var offsets := CrowdLanes.walkable_offsets(_map, vertical, corridor, tile)
					if not lane in offsets:
						continue
					var cross := CrowdLanes.walker_lane_centre(street, corridor, lane, offsets)
					var distance := crossing.axis().middle_of(tile)
					var at := Vector2(cross, distance) if vertical else Vector2(distance, cross)
					var heading := (Vector2.DOWN if vertical else Vector2.RIGHT) * (1 if rng.randf() < 0.5 else -1)
					var agent := _make_an_agent(CrowdAgent.Kind.WALKER)
					var problem := agent.setup_at(CrowdAgent.Kind.WALKER, _map, _field, rng.randi(), at, heading, -1)
					if problem.is_empty():
						agent.lane().strategy().use_curbs(_curbs, _gap, _people)
						candidates.append(agent)
					else:
						agent.free()
	var selected := {}
	for i in mini(count, candidates.size()):
		var index := floori((i + 0.5) * candidates.size() / mini(count, candidates.size()))
		selected[index] = true
		_world.add_entity(candidates[index])
		_agents.append(candidates[index])
	for index in candidates.size():
		if not selected.has(index):
			candidates[index].free()

# ----------------------------------------------------------------- traffic ---
# A car that knows about the player and about zebras and about nothing else on the road passes
# straight through the car in front of it whenever the two are at different speeds — which at this
# density is not an occasional glitch, it is what the road looks like.
#
# The decision is one pass over the crowd here rather than a probe per car, for the same reason
# the crowd finds who stands ahead of a car here (`LaneStrategy.be_told_of_her()`): the
# agents are already being walked once a frame, and a per-car search would be the same work done
# fifty times over.

## One tick of the crowd for a rig: the traffic is spaced out and the doors held, and then everybody
## moves — the live tick (`_tick_the_crowd()`) without the player half, since a rig has no player. A
## rig and the game run the same order.
##
## A headless rig that only walks the agents is not running the crowd the game runs. It is missing
## the separation pass, and it is also missing the **rebuild** underneath it:
## `TrafficIndex.claim()` is written to be thrown away once a tick, so with nothing throwing it away
## every recycle adds a car to a lane that never empties, and a `_recycle` scans all of them six
## times over.
##
## The world first and movement after, which is what a drawn frame did in the game: the tick before
## the agents' own frame. A car that moves into another's space is pulled apart by the next tick's
## resolve before anything reads it; see `crowd_rig.gd`, "cars do not drive through each other".
func step(delta: float) -> void:
	_advance_the_world(delta)
	_follow_the_focus()
	_step_the_agents(delta)

## Every agent's own step (`LaneMover.step()`), in the crowd's order: the last thing a tick does,
## live (`_tick_the_crowd()`) or in a rig (`step()`). Its own function so a probe can time it apart
## (`tests/probes/m159_crowd_tick_cost.gd`).
##
## Each agent gives way at its own step, between its proposal and its check, to the movers that keep
## their course (`LaneStrategy.give_way_on_the_step()`, the map's `SeparationPass`, gathered at the
## start of the tick in `_advance_the_world()`): the crowd yields (inbox #884 in plaid-raven).
func _step_the_agents(delta: float) -> void:
	var keepers := _map.course_keepers() if _map else null
	var inside := _field.well_inside() if _field else Rect2()
	var drawn := _view.drawn_box() if _view else Rect2()
	for agent in _agents:
		if not agent.goes_on_quietly(delta, keepers, inside, drawn):
			agent.step(delta)
	if _entry_hold.holds():
		_park_the_held_cars()
	elif _entry_hold.holds_a_patch():
		_park_the_cars_in_the_patch()

## The tick's shared first half, whatever is driving it: the movers the crowd gives way to, the
## day's signal clock, the map's own pockets, the traffic queue and the walkers' doors, in that
## order. `step()` (a rig's manual tick) and `_physics_process()` (the live tick) both run exactly
## this before `_step_the_agents()`, so the only difference between the two callers is the live
## tick's player half.
func _advance_the_world(delta: float) -> void:
	# **First the map's separation pass takes this tick's movers that keep their course**
	# (`SeparationPass.gather()`): the event figures, event cars and cordon officers, which have all
	# stepped already this tick, since `City` adds the event manager before the crowd. The box rule
	# below and every agent's own step read the one gathering.
	if _map:
		_map.course_keepers().gather()
	if _signals:
		_signals.advance(delta)
	# Both are made in `setup()`, and a crowd can tick before it, as a stand-in of a task scene's rig does.
	if _curbs:
		_curbs.refresh()
	if _gap:
		_gap.refresh()
	# A no-op on every frame but the one after a seal moves — see `CrowdPockets.refresh()`. Beside
	# the signal clock rather than inside `space_out_the_traffic()`, since it is a fact about the
	# day's map that both kinds read and not part of resolving a queue.
	_pockets.refresh(_map)
	if _ground != null:
		_ground.refresh(_map)
	_tick_the_car_free_start(delta)
	# Traffic has to queue whether or not anybody is watching: a car driving through another one
	# at the far end of the street is still a car driving through another one, and a test rig has
	# no player in it.
	space_out_the_traffic(delta)
	# And so does a queue at a checkpoint, for the same reason: a door with nobody watching it
	# still lets one walker through at a time.
	_hold_walkers_at_doors(delta)

## Tells every car how much clear road it has in front of it, and pulls apart any two that have
## ended up in the same piece of it.
##
## Cars are bucketed by the lane they are in, and a lane is sorted by how far along it each car
## is. That makes the whole thing one sort per lane rather than a comparison of every car
## against every other — which matters less for the frames than for the shape: "the car in
## front" is a property of a queue, and a queue is what a lane is.
##
## **The separation is positional, like the player's bump and for the same reason.** A brake is
## a *tendency*: it keeps a gap that already exists and it cannot open one that does not, so two
## cars that start inside each other both choose zero and stay there forever. Recycling puts a
## car into a lane at a point it cannot see, so that case is not hypothetical — it is most of the
## overlap a probe finds. Resolving the queue from the front backwards fixes a
## whole chain in one pass, and the correction is a few pixels except in the case it exists for.
func space_out_the_traffic(delta: float) -> void:
	var lanes := _resolve_the_queues()
	_keep_room_for_the_turning(lanes)
	_index_the_queues(lanes)
	_book_the_turns()
	_tell_the_cars_of_her(delta)
	_tell_the_cars_of_the_people()
	_give_way_at_junctions()
	_stop_for_gates(delta)

## The most cars whose way past her is worked out in one tick, while the ones that drive are no more: a junction full of
## cars that turn would cost a tick several ms otherwise.
const MOST_ASKED := 4

## **Tells the cars near her what she means to the way each will drive** (`LaneStrategy.way_past()`), which the junction's
## right of way and the car's own brake both read this tick. Asked once the queues are resolved, since a car behind one that
## stands asks no further than that.
##
## **Every car that drives is asked every tick, and the ones that stand share what is left of `MOST_ASKED`, one of them at
## the least, in turns.** One whose turn it is not keeps its last answer: one that stands for her stands a few ticks longer,
## and one that sets off drives on the next tick and is asked then.
func _tell_the_cars_of_her(delta: float) -> void:
	if _player == null:
		return
	var here := _player.global_position
	_wish.follow(delta, here, _player.velocity)
	_horn_time = Tuning.car_horn_time(_map.road_px_at(_map.world_to_tile(here)))
	var her := HerOnTheStreet.new(_player.ground(), _player.velocity, _wish.crossings(), _horn_time)
	var nobody := WayPastHer.new()
	var asked := 0
	var standing := PackedInt32Array()
	# The first of them whose turn it is.
	var first := 0
	var reach := _asks_within * _asks_within
	for i in _cars.size():
		var agent := _cars[i]
		if agent.global_position.distance_squared_to(here) > reach:
			agent.lane().strategy().be_told_of_her(nobody)
		elif not VehicleTouch.moves(agent.speed()):
			if i < _asks_from:
				first += 1
			standing.append(i)
		elif _ask(agent, her):
			asked += 1
	var left := maxi(1, MOST_ASKED - asked)
	for i in standing.size():
		var which := standing[(first + i) % standing.size()]
		if left == 0:
			_asks_from = which
			return
		if _ask(_cars[which], her):
			left -= 1

## Tells every car in its turn, every few ticks, what the people of the crowd who are on a road ask of it
## (`PeopleOnTheRoad`), which its brake and the junction's right of way read this tick.
func _tell_the_cars_of_the_people() -> void:
	_people.refresh()
	_asks_of_the_people = (_asks_of_the_people + 1) % PeopleOnTheRoad.ASKED_EVERY
	for which in range(_asks_of_the_people, _cars.size(), PeopleOnTheRoad.ASKED_EVERY):
		var car := _cars[which]
		_people.ask(car)
		car.lane().strategy().be_told_of_the_people(_people.room(), _people.waits_before_the_junction())

## Asks one car, and answers whether its way had to be worked out.
func _ask(agent: CrowdAgent, her: HerOnTheStreet) -> bool:
	var strategy := agent.lane().strategy()
	var answer := strategy.way_past(her)
	strategy.be_told_of_her(answer)
	return answer.is_worked_out()

## And the road a car in a turn has **booked** rather than reached. A turning car is still in the
## queue it came from — that is where its body is, and that is who has to keep a gap behind it —
## so nothing in the queue's resolve knows about the lane it is on its way into, and a second car
## would happily turn or recycle into the piece of it the first one is already committed to. See
## `CarStrategy._claim_the_turn()`; put into the index's rebuild rather than left to the claim alone
## so the reservation is visible to every car for the whole frame rather than only to the ones that
## happen to move after the turning one.
func _book_the_turns() -> void:
	for agent in _cars:
		if agent.is_turning():
			_traffic.claim(agent.turn_lane_key(), agent.turn_landing())

## The separation itself: cars bucketed by lane, each lane sorted along itself, and any two inside
## each other pulled apart from the front backwards. Returns the buckets, since the rest of the
## frame wants the same ones.
##
## **Its own function because the morning calls it too.** `start_day()` places a crowd without
## consulting itself and needs exactly this and nothing else — not the junction negotiation, not the
## gates, not the index rebuild, none of which moves a body. See `start_day()` for why that call is
## not the thing the crowd rules refuse.
func _resolve_the_queues() -> Dictionary:
	_sort_by_kind()
	var lanes := {}
	for agent in _cars:
		agent.lane().clear_what_is_ahead()
		var key := agent.lane_key()
		var lane_queue: Array[CrowdAgent]
		if lanes.has(key):
			lane_queue = lanes[key]
		else:
			lane_queue = []
			lanes[key] = lane_queue
		lane_queue.append(agent)

	for key: int in lanes:
		var queue: Array[CrowdAgent] = lanes[key]
		if queue.size() < 2:
			continue
		queue.sort_custom(func(a: CrowdAgent, b: CrowdAgent) -> bool:
			return a.queue_position() < b.queue_position())
		# Front to back, so a car pushed back is pushed against a neighbour that has not been
		# placed yet rather than one that has.
		var least := _car.least_gap(queue[0].travelling_vertically())
		for i in range(queue.size() - 2, -1, -1):
			var gap := queue[i + 1].queue_position() - queue[i].queue_position()
			if gap < least:
				queue[i].nudge_back(least - gap)
				gap = least
			queue[i].lane().follow_at_a_gap(gap, queue[i + 1].speed())
	return lanes

## Fills `_cars` and `_walkers` from `_agents` on a tick that finds somebody come or gone — see `_cars`. Walked in
## `_agents`' order, so every loop over one of them meets its agents in the order the loop over `_agents` it replaces did,
## and a frame decided in that order decides the same way.
func _sort_by_kind() -> void:
	if _agents == _sorted_from:
		return
	_sorted_from.assign(_agents)
	_cars.clear()
	_walkers.clear()
	for agent in _agents:
		if agent.lane().kind() == CrowdAgent.Kind.CAR:
			_cars.append(agent)
		else:
			_walkers.append(agent)

## The resolved buckets, as bare positions, handed to `TrafficIndex` for every look a car takes
## before it places itself — a turn's landing, a recycle's entry point, the arm it prefers.
##
## Built after the resolve rather than before it, so what a car sees is where everybody actually
## ended up this frame. **Its own function because the morning calls it too**: `clear()` empties the
## index, and a day whose first frame reads an empty one is a day whose first frame looks at an
## empty road — every turn committed on it checks its landing against nothing, books a spot a queued
## car is already standing on, and the queue's resolve shunts that car a car's length backwards
## whenever the turn arrives, which can be seconds later and in front of her.
func _index_the_queues(lanes: Dictionary) -> void:
	var index := {}
	for key: int in lanes:
		var queue: Array[CrowdAgent] = lanes[key]
		var positions := PackedFloat32Array()
		positions.resize(queue.size())
		for i in queue.size():
			positions[i] = queue[i].queue_position()
		index[key] = positions
	_traffic.rebuild(index)

## Gives a turning car's booked landing to the lane it is joining, as a leader for whoever is behind
## it there.
##
## **A lane makes room for a car that is coming; it is never rearranged once one has arrived.** A
## turn books its landing when it commits, which is up to `Tuning.CAR_JUNCTION_SIGHT` of run-up plus
## the whole arc before the car is actually standing there — and until now nothing in the exit lane
## knew. The traffic behind the booking drove into it, and the frame the car landed the front-to-back
## resolve above did the only thing it can: shunt the followers backwards, compounding down the
## queue, so an about-face into a queued lane moved the whole queue at once. That is the player's
## "a car doing a u-turn into a lane with traffic reset the other lane".
##
## The fix is the lane's **own following rule** rather than a second correction. The booking is
## treated as a stopped leader — `gap_ahead()` to it, `leader_speed` zero, since a spot on the road is
## not driving away — so the nearest follower eases off exactly the way it would for any car in
## front of it, and by the time the turn lands the gap is there. Only the car immediately behind the
## landing is told, because that is what a queue is: the ones behind *it* get their headway from it
## on the same pass, one frame later, which is the same one-frame staleness every other queue answer
## here already has.
##
## **Nobody ahead of the landing is touched.** They are driving away from it, and giving a car a
## leader that is behind it is how a queue deadlocks.
##
## **And only once the turning car has its box** (`LaneMover.has_the_box_it_turns_in()`). The landing is inside the
## box, so a car that came to it first and stopped there behind the booking would hold the box shut against the very
## car it is making room for, and both would stand for good. Until the turn has the box the crossing cars drive on
## through it, and once it has, the next one is still at its stop line.
##
## **A half turn keeps more room than a quarter turn** (`CarTurn.room_behind_landing()`): its body sweeps further back
## past the landing than the usual gap leaves between the landing and the nose of the car waiting there.
func _keep_room_for_the_turning(lanes: Dictionary) -> void:
	for agent in _cars:
		if not agent.has_the_box_it_turns_in():
			continue
		var queue: Array[CrowdAgent] = lanes.get(agent.turn_lane_key(), [] as Array[CrowdAgent])
		var landing := agent.turn_landing() - agent.turn_room_behind_landing()
		var follower: CrowdAgent = null
		var closest := INF
		for other in queue:
			# A turning car is still bucketed in the lane it came from, so it cannot be in this one —
			# but an arm turn's exit lane is somebody else's entry lane, and `other` may itself be
			# turning out of it. Its body is still here either way, which is what a gap is about.
			var behind := landing - other.queue_position()
			if behind <= 0.0 or behind >= closest:
				continue
			closest = behind
			follower = other
		if follower and closest < follower.lane().gap_ahead():
			follower.lane().follow_at_a_gap(closest, 0.0)

## Decides, once per frame and per junction, whose turn it is to be in the box.
##
## **A lane is a queue and a junction is a box, and only the queue was ever modelled.** Two cars
## on crossing arms each read a clear lane ahead, both entered, and `space_out_the_traffic` then
## did the only thing a positional resolve can do — move a body. Measured over ninety seconds of
## the arterial: 3,776 overlapping crossing-axis pairs, one in half of all frames, the deepest
## 39px into a 40px footprint. Every assertion about the traffic passed the whole time, because
## each car's own *lane* was legal on every frame.
##
## Three rules, and the order is the whole of it:
##
## - **Only crossing traffic conflicts.** Two cars meeting head-on at a box are in different lanes
##   and pass each other; holding them would stop the city dead for nothing. So occupancy is per
##   axis, and a car only ever waits for the other one.
## - **A car that cannot stop is already in the box.** It is counted as occupying it rather than
##   asked to brake, so nobody else is waved in on top of a car that is committed. This is the
##   zebra's commit rule (`CarStrategy._distance_to_stop_line`) applied to a box, and for the same reason:
##   braking too late means stopping *in* the thing.
## - **Of the cars that can clear the box, nearest first, and right before left when they arrive
##   together.** Distance alone leaves a symmetric arrival undecided, and right-before-left alone
##   deadlocks four cars in a ring. Taken in that order there is at most one winner per box per frame,
##   so nothing can gridlock: the loser is holding for a car that is by construction going. **A car
##   held at its line because the road beyond is full is no winner**, however near it is, or the
##   crossing street waits at an empty box for a car that waits for a queue.
func _give_way_at_junctions() -> void:
	# junction -> which axes are in the box: 1 for the north-south arm, 2 for the east-west one.
	var occupied := {}
	# junction -> the cars actually standing in it, so the rare pair that ends up in one together
	# can be told about each other. See `_collide_in_the_box`.
	var inside_the_box := {}
	var approaching := {}
	# junction -> each approaching car's `distance_to_junction()`, in `approaching`'s own order.
	# Read once here and handed to everything below that asks again: nothing in this function
	# moves a car, so a second reading is the same number paid for twice.
	var distances := {}
	for agent in _cars:
		agent.lane().find_no_junction_to_hold_at()
		# **A car in a turn holds the whole box rather than one arm of it.** Its path crosses both
		# axes, its tail is still in the way after its nose has left, and it is in there for the
		# length of a manoeuvre rather than for the length of a drive-through — so nothing else may
		# enter until it is out. That is also what keeps the queue behind it off its own back bumper:
		# a follower held at the stop line is a car's length clear of where the arc begins.
		#
		# **Which box a car holds, and on which axes, is `LaneMover.box_held()`'s answer** (inside it,
		# in a turn, or too close to stop short of it), the one a placement asks too.
		var held := agent.box_held()
		if held.z != 0:
			var held_box := Vector2i(held.x, held.y)
			occupied[held_box] = int(occupied.get(held_box, 0)) | (held.z & 3)
			if held.z & LaneMover.STANDS_IN_THE_BOX != 0:
				var in_this_box: Array[CrowdAgent]
				if inside_the_box.has(held_box):
					in_this_box = inside_the_box[held_box]
				else:
					in_this_box = []
					inside_the_box[held_box] = in_this_box
				in_this_box.append(agent)
			continue
		# **A car that turns round in the street is approaching nothing**, from when it commits to the
		# turn: it holds no box (`box_held()`: a turn in the street has none) and does not go as far as
		# the one ahead, so whether it could clear that one is not asked. Asked it, two cars turning
		# round before a box neither can enter, one from each side, would each take the other's booked
		# landing for the car in front and stand for good, at their lines or, on the arc, across both
		# lanes of the street.
		var turn := agent.lane().turn()
		if turn != null and turn.junction_box().x < 0:
			continue
		var distance := agent.distance_to_junction()
		if distance > Tuning.CAR_JUNCTION_SIGHT:
			continue
		var junction := agent.junction_ahead()
		var arriving: Array[CrowdAgent]
		var arriving_from: Array[float]
		if approaching.has(junction):
			arriving = approaching[junction]
			arriving_from = distances[junction]
		else:
			arriving = []
			arriving_from = []
			approaching[junction] = arriving
			distances[junction] = arriving_from
		arriving.append(agent)
		arriving_from.append(distance)

	if _share.is_asked():
		_share.tell(_where_the_cars_are(), occupied)
	# The boxes held now, for every placement this frame to look at: a car recycled or put down
	# is a placement, and one that lands in a box the crossing arm holds is inside a car the
	# negotiation below can do nothing about (see `CarStrategy.is_clear_of_crossing_traffic()`).
	_traffic.rebuild_boxes(occupied)

	for junction: Vector2i in inside_the_box:
		if int(occupied.get(junction, 0)) == 3:
			_collide_in_the_box(inside_the_box[junction])

	# A box an event's car takes is held on both axes: nobody enters it until that car is out.
	for box in _share.boxes_taken():
		occupied[box] = 3
		_traffic.hold_box(box, 3)
	# And one it comes to behind others is theirs: the queue before it goes first and the other arms wait.
	var cleared := _share.boxes_cleared()

	for junction: Vector2i in approaching:
		var queue: Array[CrowdAgent] = approaching[junction]
		var distance_of: Array[float] = distances[junction]
		var busy := int(occupied.get(junction, 0))
		var signalled := _signals != null and _signals.is_signalled(junction)
		# What keeps a car out whoever has right of way: an event's long car coming along another arm, a crossing car in the box, a red light, her at
		# the crosswalk beyond, no room beyond.
		var can_go: Array[bool] = []
		var has_a_turn: Array[bool] = []
		for i in queue.size():
			var vertical := queue[i].travelling_vertically()
			var crossing_is_in_the_box := (busy & (3 - (1 if vertical else 2))) != 0
			var strategy := queue[i].lane().strategy()
			var is_red := GiveWay.is_red(_signals, junction, vertical)
			var waits := strategy.waits_for_people() and strategy.has_stood_before_the_junction() < CarStrategy.STANDS_FOR_PEOPLE
			var makes_way := cleared.has(junction) and queue[i].heading().dot(cleared[junction]) < 0.5
			var is_free := not makes_way and not is_red and not waits and not strategy.past_her().holds_before_the_junction() \
					and _can_clear_the_box(queue[i], distance_of[i])
			strategy.be_told_of_the_junction(is_free, is_red)
			is_free = is_free and not strategy.waits_for_people()
			is_free = is_free and queue[i] != _waits_before_it
			can_go.append(is_free and not crossing_is_in_the_box)
			# One that has its turn at last, with only a crossing car in the box still, is let in next: nobody else drives in there.
			has_a_turn.append(is_free and strategy.has_its_turn())
		# Right of way is only negotiated where nothing is deciding it. A light decides it, and
		# two answers to the same question is how a junction stops meaning anything.
		var winner: CrowdAgent = null
		if not signalled:
			winner = _first_through(queue, distance_of, can_go if busy == 0 else has_a_turn)
		for i in queue.size():
			var agent := queue[i]
			var vertical := agent.travelling_vertically()
			var outranked := winner != null and winner.travelling_vertically() != vertical
			if outranked or not can_go[i]:
				agent.lane().find_a_junction_to_hold_at(
						maxf(0.0, GiveWay.stop_line(distance_of[i], Tuning.CAR_STOP_LINE_SPARE)))
			else:
				# The box is this car's to drive into, so a car put down this frame keeps out of its way
				# as if it held it already: it can be past stopping before the next tally.
				_traffic.hold_box(junction, 1 if vertical else 2)
	# Nor is a car put down in a box with somebody of the crowd on the road there.
	for where in _people.where_they_are():
		_traffic.hold_box(Vector2i(where.x, where.y), 3)

func _where_the_cars_are() -> Array[RoadShare.Car]:
	var ground := VehicleFootprint.of(VehicleFootprint.CROWD_CAR)
	var cars: Array[RoadShare.Car] = []
	for agent in _cars:
		cars.append(RoadShare.Car.new(agent.global_position, agent.heading(), ground.half_extents(agent.heading())))
	return cars

## Cars stop at a checkpoint gate exactly the way they stop at a red light: a hold found here, told
## to the car (`LaneMover.Lane.find_a_gate_to_hold_at()`) and consumed by `CarStrategy._give_way()`
## alongside the junction's hold and the zebra's own stop line, composing by the lowest speed the
## same way those two already do. *(2026-09-02, the player: "cars need to slow down to a full stop
## before the gate opens and they can go ahead again.")*
##
## **Not a junction box.** A gate stands at a segment's mouth, not at a lattice junction, so
## `_give_way_at_junctions()`'s own arbitration has nothing to arbitrate here — there is one axis
## of traffic and no crossing arm. What replaces the box is a timer: the nearest car within its own
## braking distance of the stop line holds there, and once it has been actually stopped (not merely
## slowing) for `GATE_STOP_SECONDS`, the gate raises and stays up for as long as any car
## remains within a car's length of it — a following platoon passes without the boom slamming shut
## between cars — then lowers and the timer resets for whoever queues next.
##
## **And it never lowers onto her.** A raised boom is ground she may walk under
## (`BodySpec.SolidWhen.WHILE_LOWERED`), and its body goes back down with the arm, so an arm that came
## down with her beneath it would put a solid body around her — a wall she is inside rather than in
## front of, which no warning can be an answer to. So a raised gate stays up for as long as she is
## under it as well as for as long as a car is near; cars keep passing under it meanwhile, which is
## the price of standing in a road. It is a precondition rather than a repair: the arm never moves
## while she is there, so nothing is ever put down and then moved off her.
##
## **Found by geometry alone, not by `_corridor`/`_along()`.** Those are `CrowdAgent`'s own private
## lane bookkeeping and a gate is not sited on a lane index; `heading()` and `global_position` are
## already public and are all the geometry a gate needs — the along/across split below is the same
## projection `RegionPlanner`'s own door bodies stand on, done from the car's side instead.
func _stop_for_gates(delta: float) -> void:
	# Cars only: a walker is never told of a gate to hold at, since only a car is ever made to hold
	# for one below.
	for agent in _cars:
		agent.lane().find_no_gate_to_hold_at()
	var count := _gates.size()
	if count == 0:
		return
	# **Each car looks only at the gates on its own line**, those within the lane tolerance of the
	# line it is driving along (`_gates_near_a_line()`), instead of every gate looking at every
	# car. The accumulators below are per gate and every gate sees the cars in the crowd's own
	# order, so what each gate ends up knowing is what the gate-by-gate scan found, tie for tie.
	var lines := _bucket_by_line(_gates.map(
			func(gate: GateState) -> Vector2: return gate.ground_point()))
	var nearest: Array[CrowdAgent] = []
	nearest.resize(count)
	var nearest_along := PackedFloat64Array()
	nearest_along.resize(count)
	nearest_along.fill(INF)
	var anybody_within_a_length := PackedByteArray()
	anybody_within_a_length.resize(count)
	for agent in _cars:
		var forward := agent.heading()
		var here := agent.global_position
		for index in _near_a_line(lines, count, forward, here, GATE_LANE_TOLERANCE):
			var offset: Vector2 = _gates[index].ground_point() - here
			var along := offset.dot(forward)
			var across := (offset - forward * along).length()
			if across > GATE_LANE_TOLERANCE:
				continue
			if absf(along) <= 2.0 * agent.nose():
				anybody_within_a_length[index] = 1
			if along <= 0.0 or along > Tuning.CAR_JUNCTION_SIGHT:
				continue
			if along < nearest_along[index]:
				nearest_along[index] = along
				nearest[index] = agent
	for index in count:
		var gate := _gates[index]
		var closest := nearest[index]
		if gate.is_boom_up():
			# Stays up for a platoon rather than slamming shut between cars, and over her while she
			# is under it; lowers the moment the road either side of it is actually clear.
			gate.set_boom_up(anybody_within_a_length[index] == 1 or _is_she_under(gate))
			if not gate.is_boom_up():
				gate.release_hold()
			continue
		if not closest or nearest_along[index] >= CarStrategy.braking_distance(closest.speed()) \
				+ _car.stop_line_setback(closest.travelling_vertically()):
			gate.release_hold()
			continue
		closest.lane().find_a_gate_to_hold_at(
				maxf(0.0, nearest_along[index] - _car.stop_line_setback(closest.travelling_vertically())))
		if closest.speed() < Tuning.CAR_STOPPED_SPEED:
			gate.hold_for(delta)
			if gate.held_for() >= GATE_STOP_SECONDS:
				gate.set_boom_up(true)

## How wide a bucket of `_bucket_by_line()` is. Wider than a lane tolerance's whole span (64px for a
## hut, 80px for a gate), so a body's reach covers two buckets at most.
const _LINE_BUCKET := 128.0

## Points sorted by the column and the row they stand on: `[columns, rows]`, each a dictionary from
## a bucket (`floori(coordinate / _LINE_BUCKET)`) to the indices of the points in it, ascending.
## A body travelling along a line can only be in front of a point whose other coordinate is within
## a tolerance of its own, which is the whole of what this is for.
func _bucket_by_line(points: Array) -> Array[Dictionary]:
	var columns := {}
	var rows := {}
	for index in points.size():
		var at: Vector2 = points[index]
		var column := floori(at.x / _LINE_BUCKET)
		var row := floori(at.y / _LINE_BUCKET)
		var in_column: Array[int]
		if columns.has(column):
			in_column = columns[column]
		else:
			in_column = []
			columns[column] = in_column
		in_column.append(index)
		var in_row: Array[int]
		if rows.has(row):
			in_row = rows[row]
		else:
			in_row = []
			rows[row] = in_row
		in_row.append(index)
	return [columns, rows]

## The indices of the points `_bucket_by_line()` holds that a body at `here` heading `forward` could
## have within `tolerance` of its line: a superset, every candidate still gets the exact test. A
## heading along neither axis (a car mid-turn) has no line to look along, so it is every point.
## Lowest bucket first and ascending inside one bucket, which is not the points' own order across
## two buckets — callers that break a tie by index say so.
func _near_a_line(lines: Array[Dictionary], count: int, forward: Vector2, here: Vector2,
		tolerance: float) -> Array[int]:
	var found: Array[int] = []
	if (forward.x == 0.0) == (forward.y == 0.0):
		for index in count:
			found.append(index)
		return found
	# Along a column (x fixed, heading north or south) the other coordinate is x.
	var buckets: Dictionary = lines[0] if forward.x == 0.0 else lines[1]
	var centre := here.x if forward.x == 0.0 else here.y
	# A pixel of margin beyond the tolerance, so a float on the edge of a bucket is still found.
	var first := floori((centre - tolerance - 1.0) / _LINE_BUCKET)
	var last := floori((centre + tolerance + 1.0) / _LINE_BUCKET)
	for bucket in range(first, last + 1):
		if buckets.has(bucket):
			found.append_array(buckets[bucket])
	return found

## Tells every walker which checkpoint hut, if any, is standing in front of it and how far off —
## the sidewalk's own version of `_stop_for_gates()` above, and computed the same way: from the
## walker's public geometry alone, never from `CrowdAgent`'s private lane bookkeeping, because a
## hut is sited across a street by the region plan rather than on a lane index.
##
## *(Playtest 58: "Held at the hut like her"; "four states walking -> waiting -> inspection ->
## emerging on the other side (with cooldown to not go back again) -> walking".)* **The four states
## are the walker's own** — see `WalkerStrategy.advance_the_door_hold()` — and what is decided here is
## only the two facts a walker cannot work out for itself: which hut is its, and how far away.
##
## Two clauses in the filter, `WalkerDoorHold.in_front_of()` (which an event figure that queues as a walker
## does asks too), are load-bearing:
##
## - **A hut has to be on the walker's own line**, within `WALKER_DOOR_LANE_TOLERANCE` of
##   it. That is what makes a door's two huts one each rather than both belonging to everybody, and
##   what leaves the boom to the cars on an ordinary street.
## - **And it has to stand in a corridor across that line.** A hut at its street's mouth is half a tile
##   from the junction, near enough to the crossing street's sidewalk lane to stop the people walking
##   past it there, who are not crossing anything.
func _hold_walkers_at_doors(delta: float) -> void:
	# **A day with no hut is a day this whole pass changes nothing**, which is every day before the
	# wall stands (`Tuning.REGION_WALL_FIRST_DAY`) and the busiest ones. `door_ahead` is only ever
	# set from a hut, so it is already null and `door_ahead_along` already `INF` for every walker,
	# and a walker with nothing ahead of it and nothing held is in `WALKING` with no hut and no
	# refusal, where `advance_the_door_hold()` reads three fields and returns. Huts are only ever
	# made in `start_day()`, with a new crowd behind them, so no walker can be holding one.
	if _door_holds.is_empty():
		return
	# Bucketed by the line each hut stands on, so a walker looks at the huts on its own line and not
	# at all of them.
	var lines := _bucket_by_line(_door_holds.map(
			func(hold: WalkerDoorHold) -> Vector2: return hold.stands_at()))
	for agent in _walkers:
		agent.lane().clear_the_door_ahead()
		_find_the_hut_in_front_of(agent, lines)
		agent.lane().strategy().advance_the_door_hold(delta)

func _find_the_hut_in_front_of(agent: CrowdAgent, lines: Array[Dictionary]) -> void:
	var forward := agent.heading()
	var vertical := agent.travelling_vertically()
	if (forward.x == 0.0) == (forward.y == 0.0):
		# No line to look along: every hut, in the day's order.
		for index in _door_holds.size():
			_consider_the_hut(agent, forward, vertical, index)
		return
	# Only the huts within the lane tolerance of the walker's own line can pass the exact test in
	# `_consider_the_hut()`; a pixel of margin keeps a float on a bucket's edge in.
	var buckets: Dictionary = lines[0] if forward.x == 0.0 else lines[1]
	var centre := agent.global_position.x if forward.x == 0.0 else agent.global_position.y
	var first := floori((centre - WALKER_DOOR_LANE_TOLERANCE - 1.0) / _LINE_BUCKET)
	var last := floori((centre + WALKER_DOOR_LANE_TOLERANCE + 1.0) / _LINE_BUCKET)
	for bucket in range(first, last + 1):
		if buckets.has(bucket):
			for index: int in buckets[bucket]:
				_consider_the_hut(agent, forward, vertical, index)

## One hut's chance to be the one in front of this walker: nearest wins, and the first in the day's
## order wins a tie in distance, as the scan in that order gave it (the buckets are visited lowest
## first, which across two of them is not that order).
func _consider_the_hut(agent: CrowdAgent, forward: Vector2, vertical: bool, index: int) -> void:
	var hold := _door_holds[index]
	var along := hold.in_front_of(agent.global_position, forward, vertical, hold.seen_from())
	if along == INF or along > agent.lane().door_ahead_along():
		return
	if along == agent.lane().door_ahead_along() and _door_holds.find(agent.lane().door_ahead()) < index:
		return
	agent.lane().see_a_door_ahead(hold, along)

## Whether there is somewhere on the far side for this car to be.
##
## The other half of *do not enter a junction you cannot leave*, and the half that decides whether
## a busy grid queues or seizes: a car that stops **inside** a box holds the crossing arm shut for
## as long as it is there, so one queue backing up through one junction takes the streets either
## side of it with it. Measured before this rule: five of forty-six cars parked in a box at any
## instant and over half the traffic stationary.
##
## The room behind the car in front is `CarStrategy.has_room_past_a_box()`'s answer, the one a car put
## down in a box is asked too. `distance` is the car's own `distance_to_junction()`, which its caller
## has already read.
##
## **It is the lane the car is in that is asked**, and a car that turns in the box leaves it by another, of which
## only the place its arc ends at is asked (`CarStrategy._has_room_to_land()`): one that turns into a full street
## stands in the box until the queue there moves.
func _can_clear_the_box(agent: CrowdAgent, distance: float) -> bool:
	var box := _map.lattice().cross_streets(agent.travelling_vertically()).width_px()
	var far_side := distance + box
	# **An event figure in its lane beyond the box is a car in front that does not move for it**: it
	# keeps its course and the car stands for it (inbox #884 in plaid-raven), moving or standing
	# (inbox #909 in freckled-moose), so a car that would have to stand in the box holds at the line instead, and no
	# leader's speed is credited. Looked for as far as the box's far side and a gap past it, which is
	# further than a car's brake looks.
	var needed := far_side + _car.least_gap(agent.travelling_vertically())
	if agent.lane().strategy().road_before_a_figure(needed + agent.nose()) < needed:
		return false
	return CarStrategy.has_room_past_a_box(agent.travelling_vertically(), far_side, agent.lane().gap_ahead(), agent.lane().leader_speed())

## Two cars from crossing arms that have ended up in the same box anyway.
##
## **It stays possible on purpose.** A car too close to stop carries on — the commit rule, the same
## one the zebra has — because braking too late means stopping *in* the junction, which is the
## thing all of this exists to prevent. So the rule makes a collision rare rather than impossible:
## measured over a minute of the arterial at act I density, none at all, against 3,776 overlapping
## pairs before the rule.
##
## What happens when it does is deliberately **not** a new catalogue row. An event nobody sees in a
## run is a silhouette, a docs table and a fairness contract spent on decoration, and the rule this
## project opens with is that a thing which changes no route decision is decoration. It is the
## mechanism the crowd already has instead: the collision **startles the bodies it happened to**,
## so it is loud exactly where it happened, it composes with everything else by plain addition, and
## nothing writes to the meter from outside. They stop dead and pull away again, which is what two
## drivers who have just hit each other do.
func _collide_in_the_box(here: Array[CrowdAgent]) -> void:
	for a in here.size():
		for b in range(a + 1, here.size()):
			var one := here[a]
			var two := here[b]
			if one.travelling_vertically() == two.travelling_vertically():
				continue
			var apart := (one.global_position - two.global_position).abs()
			if apart.y > _car.half_length(true) + _car.half_width(false) \
					or apart.x > _car.half_width(true) + _car.half_length(false):
				continue
			one.crashed_into()
			two.crashed_into()

## The one car that may take the box this frame or next, of those that nothing else keeps out of it (`can_go`), or
## null when there is none. Stable given a stable agent order, which is what makes a day's traffic
## reproducible from its seed. `distance_of` is each car's `distance_to_junction()`; both are in the
## queue's order.
func _first_through(queue: Array[CrowdAgent], distance_of: Array[float], can_go: Array[bool]) -> CrowdAgent:
	var best := -1
	for i in queue.size():
		if can_go[i] and (best < 0 or _goes_first(queue[i], distance_of[i], queue[best], distance_of[best])):
			best = i
	return queue[best] if best >= 0 else null

## Whether `a` has right of way over `b`: one that has stood its time first (`LaneStrategy.has_its_turn()`), then nearest
## first, and right before left when the two of them are arriving together. `CAR_JUNCTION_TIE` is what "together" means. Each distance is that
## car's own `distance_to_junction()`.
func _goes_first(a: CrowdAgent, a_distance: float, b: CrowdAgent, b_distance: float) -> bool:
	var has_a_turn := a.lane().strategy().has_its_turn()
	if has_a_turn != b.lane().strategy().has_its_turn():
		return has_a_turn
	var difference := a_distance - b_distance
	if absf(difference) > CAR_JUNCTION_TIE:
		return difference < 0.0
	return _is_to_the_right_of(a, b)

## Whether `a` is approaching from `b`'s right. Screen coordinates put +y south, so the right of
## a heading is a quarter turn *clockwise* on screen: east looks south, south looks west.
func _is_to_the_right_of(a: CrowdAgent, b: CrowdAgent) -> bool:
	var forward := b.heading()
	var right := Vector2(-forward.y, forward.x)
	return (a.global_position - b.global_position).dot(right) > 0.0

# ----------------------------------------------------------------- contact ---
# Without these three the crowd is a field with a picture attached: you could walk through a
# person, through a car, through a queue at a bus stop, and the only thing that would happen is
# that a number moves. That is a game where the route is never a decision — every pavement is
# identical and none of them can hurt you.
#
# All three mechanisms live here rather than in `CrowdAgent` because all three are about the
# *player*, and an agent has no business knowing the player exists. One linear scan, the same
# shape and cost as the crowd's half of what the baby asks every physics frame (`CrowdSources`).

func _physics_process(delta: float) -> void:
	if _timing.running():
		var outer := _timing.enter()
		_tick_the_crowd(delta)
		_timing.leave(outer)
	else:
		_tick_the_crowd(delta)

## The crowd's own tick, timed under the frame record's crowd bucket: the traffic is spaced out and
## the doors held, she is met, and then every agent steps — so a strike, a horn or a bump is decided
## against where the last tick's step left the agent, as it was when the agents moved a drawn frame
## after the tick.
func _tick_the_crowd(delta: float) -> void:
	# `--skip motion`'s own probe (docs/DECISIONS.md, M140, "the crowd's scripts parked"): returns
	# before the agents step, so nothing below runs this tick, and `start_day` still placed the whole
	# population, so the street stands full of standing people and parked cars.
	if _skip_motion:
		return
	_advance_the_world(delta)
	_follow_the_focus()
	_meet_the_player()
	_step_the_agents(delta)

## The tick's player half: who makes way for her, who she bumps, which car may strike her and which
## sounds its horn. Its own function beside `_advance_the_world()` so a probe can time the two halves
## apart (`tests/probes/m159_crowd_tick_cost.gd`); nothing else calls it.
func _meet_the_player() -> void:
	if not _player:
		return
	var here := _player.global_position
	var her_tile := _map.world_to_tile(here)
	var on_the_road := Tile.is_road(_map.tile_at(her_tile))
	var shove := Vector2.ZERO
	var closing := false

	# Where she is actually going, for the people about to be in the way of it. Zero while she is
	# standing still, which is right: nobody steps around somebody who is not coming.
	var going := _player.velocity
	if going.length() <= Tuning.IDLE_SPEED_THRESHOLD:
		going = Vector2.ZERO

	# The walkers from their own list and then the cars from theirs, so that nobody is asked its kind
	# and a car is looked at only while she is on the road.
	_sort_by_kind()
	for agent in _walkers:
		# Out of reach of both, which is most of the crowd: `make_way_for()` would return at its own
		# distance test and `_bump()` would release the contact and return nothing, so this is the one
		# thing either of them does for a walker this far off. See `_BEYOND_CONTACT_SQUARED` for why
		# the test cannot disagree with theirs.
		if agent.global_position.distance_squared_to(here) > _BEYOND_CONTACT_SQUARED:
			agent.be_touched(false)
			continue
		agent.lane().strategy().make_way_for(here, going)
		shove += _bump(agent, here)
	# One query, two watches. `CAR_ZEBRA_SIGHT` is the strike's own reach: it is about a car that has
	# already noticed her. The horn's watch is wider (`_horn_watch`), because a fast car's fairness
	# contract needs more warning than 200px of travel gives it; see `tests/test_tuning_fairness.gd`'s
	# traffic check and the crowd-traffic skill's "The traffic fairness contract".
	if on_the_road:
		for agent in _cars:
			var distance := agent.global_position.distance_to(here)
			if distance <= Tuning.CAR_ZEBRA_SIGHT and _strike(agent, here):
				return
			if distance <= _horn_watch:
				closing = _horn(agent, here) or closing

	if shove != Vector2.ZERO:
		_player.shove(shove.normalized() * BUMP_SHOVE_SPEED)
	# The exclamation mark says *the fairness contract is now about you and the clock has
	# started* — the load-bearing cue of the danger vocabulary, raised here because this is
	# where the danger it warns about is created. See docs/EVENTS.md, "The visual vocabulary".
	#
	# `SOON` rather than `NOW`: standing in the carriageway with a car coming is a spot that is
	# about to be bad, and the whole contract is that there is time to walk off it. The mark is
	# raised for the rest of the hold rather than for this frame, so it survives the gap between
	# two cars in the same lane instead of strobing.
	#
	# And it comes down the instant she is off the carriageway, or the marks arrive after the fact
	# and are no use. The hold is doing a real job and is not what to remove — a car cannot strike
	# her on the pavement at all, so the two cases the hold cannot tell apart are *between two
	# cars* and *over the kerb*, and the kerb is a fact this loop already has in hand. Only the
	# warning the traffic itself raised is taken down; see `Stroller.stand_down`.
	if closing:
		_player.warn(Stroller.Alert.SOON, CAR_WARNING_HOLD, WARNING_SOURCE)
	elif not on_the_road:
		_player.stand_down(WARNING_SOURCE)

## Displaces a pedestrian the player has walked into, startles them, and returns the share of
## the separation she takes herself.
##
## The separation is positional rather than a force, so two bodies can never end up inside
## each other however fast she is going — and the agent recovers on its own, because it steers
## back to its lane centre at `STEER_SPEED` like it does after any other displacement.
##
## Two things here were found by walking a rig down a real pavement and reading the meter,
## and neither is visible to a data-level test:
##
## - **Somebody bumped along their own line of travel steps aside.** Pushing them straight
##   down it separates nobody: she walks at 124 and they walk at 60, so a person bumped from
##   behind is ploughed along the pavement in front of her indefinitely — a forty-second walk
##   arrives at the far end pushing a wedge of pedestrians and taking 150 excitement per second.
## - **A contact startles once, not once per frame.** `touching` is the hysteresis. Otherwise
##   one person held in contact for half a second costs what walking through a crowd should.
## - **And a contact has to be able to end.** Two ways it cannot, and each on its own traps her in
##   a jolt that fires for as long as she stands there:
##
##   **A separation that resolves to exactly the radius `touching` is released at** leaves the pair
##   sitting on its own threshold, crossing it every other frame. A hysteresis one number wide is
##   not one; this is a band — pushed apart to `BUMP_CLEAR_RADIUS`, released past it.
##
##   **A walker steers back to its lane centre.** If she is *standing on* that centre it comes
##   straight back into her, so the contact resolves and re-forms. `step_aside` is the thing a
##   person actually does: it moves the walker's steering target a lane over for a couple of
##   seconds. Still positional, still nothing pushed at the player — only what the walker aims for.
func _bump(agent: CrowdAgent, here: Vector2) -> Vector2:
	var away := agent.global_position - here
	# None for somebody she is only walking alongside, inside the release band and never touched.
	var overlap := Bump.overlap(away.length(), agent.is_touched(), BUMP_RADIUS)
	if overlap == 0.0:
		agent.be_touched(false)
		return Vector2.ZERO
	var direction := Bump.direction(away, agent.heading())
	# Their share of the separation moves them only over ground they may stand on: against a wall,
	# a barrier or a body they slide along it or stay, and she takes her own share as she always does.
	var push := direction * overlap * (1.0 - BUMP_PLAYER_SHARE)
	agent.global_position += _navigator.step(agent.global_position, push, _pushed)
	agent.place_its_move()
	if not agent.is_touched():
		agent.be_touched(true)
		agent.mood().startle(BUMP_INTENSITY, BUMP_DURATION,
				BUMP_INNER_RADIUS, BUMP_OUTER_RADIUS)
		if _bus:
			_bus.crowd_bumped.emit(here)
	# Whichever way they were pushed, keep going that way: the walker's own steering is what
	# would otherwise undo the separation the instant it is made.
	agent.step_aside(direction, Tuning.BUMP_STEP_ASIDE, Tuning.BUMP_STEP_ASIDE_TIME)
	return -direction * overlap

## A car strike, which ends the day.
##
## Two things keep it fair, and both are geometry rather than a warning: the box is the front
## half of the car the player can see (from its centre forward, so she is safe behind a car that
## pulls away from her), and it only counts while she is standing on the carriageway. The kerb
## is the edge she chose to step over — the same shape of contract the alley robbery has,
## where the alley is the warning. See `tests/test_tuning_fairness.gd`'s traffic check.
func _strike(agent: CrowdAgent, here: Vector2) -> bool:
	if _struck or not CarStrike.hits(agent.global_position, agent.heading(), agent.speed(), here):
		return false
	_struck = true
	# Before the hard fail goes out: whoever ends the day reads it in that same call.
	_striker = agent
	if _bus:
		_bus.hard_fail_triggered.emit(CAR_STRIKE)
	return true

## The car whose strike ended the day, or null while none has struck her. Asked in the frame the
## day ends, by whoever shows what caused the loss (`DayDirector.finish_day()`).
func car_that_struck_her() -> CrowdAgent:
	return _striker if is_instance_valid(_striker) else null

## The horn, sounded at somebody standing in the lane this car is about to occupy. Returns
## true while the car is closing, which is what puts the mark over the player's head. Only ever
## called from within `_horn_watch` of her (`_meet_the_player()`), which is wider than
## the strike's own `CAR_ZEBRA_SIGHT` so a fast car's own cap on this — its travel in `_horn_time`, the horn of the road she stands on (`Tuning.car_horn_time()`) — is never the watch clipping it
## short instead.
##
## **The crowd finds her near the car**, which is a question about the pair of them, and tells the car where she is
## against its line (`LaneStrategy.find_her_ahead()`), ahead or behind and to either side, since a car that turns
## goes where its line does not. **Whether it sounds, and when, is the car's own** (`LaneStrategy.sounds_its_horn_at()`):
## by how far its own way goes before its horn's band (`CarStrategy.HORN_WIDTHS`, twice the strike's width) covers
## her, counted while it speeds up over the way it covers speeding up to its own speed.
func _horn(agent: CrowdAgent, here: Vector2) -> bool:
	var forward := agent.heading()
	var offset := here - agent.global_position
	var strategy := agent.lane().strategy()
	strategy.find_her_ahead(offset.dot(forward), offset.dot(Vector2(-forward.y, forward.x)), _horn_time)
	if not strategy.sounds_its_horn_at(_horn_time):
		return false
	if _bus and not agent.mood().is_startled():
		_bus.car_near_miss.emit(here)
	agent.mood().startle(Tuning.CAR_HORN_INTENSITY, Tuning.CAR_HORN_DURATION,
			Tuning.CAR_HORN_INNER_RADIUS, Tuning.CAR_HORN_OUTER_RADIUS)
	return true

## **Recycles every car a body has landed on, where nobody can see it go**: a car whose body
## covers a tile of `tiles` (`GroundShape.tiles_under()`, which always holds the tile its centre,
## so the tile of its lane it stands on, is in), told to leave where it is, out of her view
## (`LaneMover.leave_if_unseen()`). `tiles` is the ground the body stands on
## (`EventSpawner.footprint_of()`), which `EventStreaming` names to its listener once the
## body is recorded (`EventStreaming.use_body_listener()`): a unit drawn as she comes near it, day
## 13's swapped roadblock, a mast put up, a place put on her route and a siting moved.
##
## **Where the car comes from.** A unit draws only while no part of it is within the 900px stream
## radius of her, so a draw's bodies land about 870px or more from her, far past `OUT_OF_SIGHT`. The
## crowd's field reaches that far: its box's corners are 1,131px from her and a lane's entry band
## runs 420px (`LaneMover.ENTRY_SPREAD`) beyond the box's edge, up to 1,220px along a street. On a
## played day every car a draw reaches is out of her view and is recycled. A body put down near her
## (day 13's swapped roadblock stands across the nearest section beside her routes, out of her sight
## but often within `OUT_OF_SIGHT` of her) can have a car under it that this check counts as in her
## view; **that car is left alone**, it is in no pocket (`CarStrategy.begin_frame()` holds only a
## car in a sealed junction, `CrowdPockets`), and it drives out of the body as a walker walks out.
## The view check is the crowd's own contract for whoever calls it. **Only a car is recycled**: a
## walker standing in the new body walks out of it (`LaneMover._keep_out_of_a_body()`).
func recycle_cars_on(tiles: Array[Vector2i]) -> void:
	if tiles.is_empty():
		return
	var covered := {}
	for tile in tiles:
		covered[tile] = true
	for agent in _agents:
		var lane := agent.lane()
		if lane.kind() != CrowdAgent.Kind.CAR:
			continue
		for under in lane.shape().tiles_under(_map.grid(), agent.position, agent.heading()):
			if covered.has(under):
				agent.leave_if_unseen()
				break

# ------------------------------------------------------------ passers-by ---
# The one thing an event asks of the crowd and has done to it (`PassersBy`, wired by the composition
# root): which walker is a passer-by it may take, and the crowd giving that walker up. The crowd does all
# the choosing and all the moving (plaid-raven #884 stands: an event never reads the crowd but through
# these answers).

## The ground a walker may be **chosen** on, as the van's stop and the man's choice ask (`walker_near()`): the
## street's sidewalk and its crossings, where a crowd gathers at a corner. The crowd places walkers on every tile
## that is not a road (`WalkerStrategy.may_be_placed_on()`), so the tiles a take may be made on are named here
## and not left to where walkers happen to stand.
const CHOSEN_ON: Array[GameEnums.TileType] = [GameEnums.TileType.SIDEWALK, GameEnums.TileType.CROSSING]
## The ground the walker he is already after, and the one the crowd gives up, may stand on: the chosen tiles and
## the road, which a walker crossing the street walks over between a crossing's own tiles. Nobody is chosen on a
## road tile.
const KEPT_ON: Array[GameEnums.TileType] = [GameEnums.TileType.SIDEWALK, GameEnums.TileType.CROSSING,
		GameEnums.TileType.ROAD]

## **Where the nearest passer-by to `to` within `within` stands**, `Vector2.INF` for nobody: a walker the man may
## choose, on a sidewalk or a crossing tile (`CHOSEN_ON`), not held inside a checkpoint hut (nobody sees it),
## whose whole picture (`CrowdAgent.picture_box()`) is inside the world rect `inside` (her view). Nobody where the
## crowd is on a stretch (`CrowdField.has_stretch()`: a recycle in view there turns the walker round instead of
## removing it) and nobody before the day's crowd stands. It is the question of the van's stop and of the man's
## choice; `walker_still_near()` is the one about the walker he is already after.
func walker_near(to: Vector2, within: float, inside: Rect2) -> Vector2:
	var found := _passer_by_near(to, within, CHOSEN_ON, inside)
	return found.position if found != null else Vector2.INF

## **Where the walker a man is already after stands now**, found within `within` of where it stood a tick ago:
## `Vector2.INF` for nobody. Any walker on foot on a sidewalk, a crossing or a road tile (`KEPT_ON`: a walker
## crossing the street passes over road tiles between the crossing's own and must not stop being his in the middle
## of it), in her view or out of it, and not held at a hut. It is asked about the one he chose, never to choose.
func walker_still_near(at: Vector2, within: float) -> Vector2:
	var found := _passer_by_near(at, within, KEPT_ON, Rect2(), false)
	return found.position if found != null else Vector2.INF

## **Gives up the passer-by nearest `at` within `within`** (the walker `walker_still_near()` named a moment ago,
## on a sidewalk, a crossing or a road tile) and answers where it stood and the coat it wore, or null for nobody.
## The walker leaves through the crowd's one recycle path (`LaneMover.be_given_up()`): the population stays the
## day's, every slot and door hold it had is released by the function that always releases them, and it comes
## back in at the field's edge out of anybody's sight, in a new coat.
func give_up_the_walker_at(at: Vector2, within: float) -> PasserBy:
	var taken := _passer_by_near(at, within, KEPT_ON, Rect2(), false)
	if taken == null:
		return null
	var passer_by := PasserBy.standing_at(taken.position, taken.clothing_colour())
	taken.be_given_up()
	return passer_by

## The walker an event's question means: the nearest of the crowd's walkers on foot within `within` of `to` that
## stands on one of `tiles` and is not held inside a hut and, where `in_view`, whose whole picture is inside
## `inside`; null for none. Anything on any other ground (a park, a square, a courtyard, an alley, a playground, a
## forest) is nobody's passer-by: a take is a thing of the street.
func _passer_by_near(to: Vector2, within: float, tiles: Array[GameEnums.TileType], inside: Rect2,
		in_view := true) -> CrowdAgent:
	if _field == null or _field.has_stretch():
		return null
	var found: CrowdAgent = null
	var nearest := within
	for agent in _agents:
		if agent.is_car() or agent.is_held_at_a_door():
			continue
		var distance := agent.position.distance_to(to)
		if distance > nearest:
			continue
		if not tiles.has(_map.tile_type_at_world(agent.position)):
			continue
		if in_view and not inside.encloses(agent.picture_box()):
			continue
		found = agent
		nearest = distance
	return found

# ------------------------------------------------------------ car-free start ---

## Hands the crowd what says when new cars are held and let in (`CarFreeStart`), ticked with her
## position on every tick she is handed in; null takes it away.
func use_car_free_start(start: CarFreeStart) -> void:
	_car_free_start = start

func _tick_the_car_free_start(delta: float) -> void:
	if _car_free_start != null and _player != null:
		_car_free_start.watch_her(_player.global_position)
	_let_the_parked_in(delta)
	_seat_the_shots_next_car()

## **Holds new cars**: a car that would re-enter at the box's edge is parked instead, and every car
## nobody can see is parked at once; one in her view keeps driving and is parked when it leaves
## the box (nothing vanishes in view). The cars stay parked until `let_cars_in()`. It covers
## `hold_new_cars_in()`'s patch, which it replaces.
func hold_new_cars() -> void:
	_entry_hold.hold()
	for agent: CrowdAgent in _agents.duplicate():
		if agent.lane().kind() == CrowdAgent.Kind.CAR and agent.is_out_of_sight():
			_park(agent)

## **Holds the cars of one patch** of the city (`HeldGround`), and no others: every car
## inside it that nobody can see is parked at once and at every tick after, so none stands there
## when the patch comes into view and none re-enters there; a car in view is left driving (nothing
## vanishes in view), and every car outside the patch drives and re-enters as in play. A parked car
## re-enters through the ordinary recycle, at the box's edge out of sight, and is parked again at
## once if it lands in the patch, so the crowd keeps its count outside it. `hold_new_cars()` covers
## the patch and replaces it; `let_cars_in()` ends it.
func hold_new_cars_in(patch: HeldGround) -> void:
	_entry_hold.hold_in(patch)
	_park_the_cars_in_the_patch()

## **Seats cars in the picture of day 1's opening shot**, all along `way`, its camera's: the morning's density leaves the
## pan with a car in view now and then, the player asked for some driving, and the view outruns traffic (it travels
## faster than the fastest car), so a car is in it for a second or two. Which car is put down when and where is laid out
## here for the whole way, on `rng` (`PanTimetable`): the ones the way begins with stand at once, under the cut, and each
## later one is put down out of sight as its moment comes (`_seat_the_shots_next_car()`). They are the shot's alone: a hold
## lets go of any of them it would park (`_park()`), one that has been through the picture goes, and
## `let_go_of_the_shot_cars()` lets go of every one left, at the hand-over; the day's crowd keeps its own count.
func seat_cars_for_the_shot(way: CameraWay, rng: RandomNumberGenerator) -> void:
	var surveyor := _make_an_agent(CrowdAgent.Kind.CAR)
	surveyor.take_a_survey(CrowdAgent.Kind.CAR, _map, _field)
	_shot_way = way
	_shot_rng = rng
	_shot_timetable = PanTimetable.new(_map.lattice(), LanePlaces.new(_map, surveyor), way, _shot_car_room, rng)
	var now := way.now()
	var entry := _shot_timetable.next(now)
	while entry != null:
		if _is_short_of_cars(entry, now):
			_put_down_a_shot_car(entry, now)
		entry = _shot_timetable.next(now)
	_resolve_and_settle()

## **Ends the opening shot's seating**: every car seated for it is let go, in sight or not (the shot's
## picture is clear of them, and the view is hers again, so none is drawn), and the crowd holds nothing
## of the shot past this call. A shot car left
## in sight at the hand-over would drive into her first picture during the car-free start.
func let_go_of_the_shot_cars() -> void:
	_end_the_shots_seating()
	for agent: CrowdAgent in _shot_cars.duplicate():
		_park(agent)

func _end_the_shots_seating() -> void:
	_shot_way = null
	_shot_timetable = null
	_shot_rng = null

## **Puts every walker somewhere in the box as a morning does**, wherever it stands: for a cut of the view,
## which hides it (a skip of the opening shot). The box has moved further than anybody
## walks, and the streets of the new picture would stand empty.
func place_the_walkers_anew() -> void:
	var placed := 0
	for agent in _agents:
		if agent.lane().kind() == CrowdAgent.Kind.WALKER:
			agent.place_anew(0.0 if placed % 2 == 0 else 1.0)
			placed += 1

## **Peoples the streets of the opening shot**: the streets round where the box stands now get their people at
## once, under the cut, and from here every street the box comes to has as many on it as in play before it can be seen
## (`StreetsComingIn`, rolled on `rng`), until `let_go_of_the_shot_walkers()`. The seats go to walkers the box
## has left behind, and to a few more than the day's while none is free, since a busy street may come in
## before one goes out.
func seat_walkers_for_the_shot(rng: RandomNumberGenerator) -> void:
	_day_walkers = 0
	for agent in _agents:
		_day_walkers += int(agent.lane().kind() == CrowdAgent.Kind.WALKER)
	_field.outrun_the_walkers(true)
	_streets_coming_in = StreetsComingIn.new(_map, _field, _day_walkers, rng)
	_seat_the_walkers_coming_in(true)

## Ends `seat_walkers_for_the_shot()`: a walker who leaves the box re-enters at its edge again, and the
## walkers over the day's count go, the ones the box has left first and none that anybody can see.
func let_go_of_the_shot_walkers() -> void:
	if _streets_coming_in == null:
		return
	_streets_coming_in = null
	_seats_owed.clear()
	_field.outrun_the_walkers(false)
	var unseen: Array[CrowdAgent] = []
	var over := -_day_walkers
	for agent in _agents:
		if agent.lane().kind() == CrowdAgent.Kind.WALKER:
			over += 1
			if agent.is_out_of_sight():
				unseen.append(agent)
	unseen.sort_custom(func(a: CrowdAgent, b: CrowdAgent) -> bool:
		return a.position.distance_squared_to(_field.centre_point()) \
				> b.position.distance_squared_to(_field.centre_point()))
	for agent: CrowdAgent in unseen.slice(0, maxi(over, 0)):
		_take_out_of_the_lists(agent)
		# What it holds is given back: a hut, a place at a curb.
		agent.lane().strategy().on_recycled()
		agent.get_parent().remove_child(agent)
		agent.free()

## Seats a walker on each stretch of street the box has come to: so many asked a tick, all of them at once and
## in the view too `under_a_cut`.
func _seat_the_walkers_coming_in(under_a_cut := false) -> void:
	if _streets_coming_in == null:
		return
	_seats_owed.append_array(_streets_coming_in.owed())
	if _seats_owed.is_empty():
		return
	var left: Array[CrowdAgent] = []
	for agent in _agents:
		if agent.lane().kind() == CrowdAgent.Kind.WALKER and _field.has_left(agent.position):
			left.append(agent)
	for _ask in (_seats_owed.size() if under_a_cut else mini(WALKER_SEATS_PER_TICK, _seats_owed.size())):
		var stretch: StreetsComingIn.Stretch = _seats_owed.pop_front()
		if left.is_empty():
			_seat_one_more_walker(stretch, under_a_cut)
		elif left[left.size() - 1].seat_on(stretch.is_vertical(), stretch.corridor(), stretch.along(), under_a_cut):
			left.pop_back()

## Seats a walker over the day's count on `stretch`, none if it finds no room on it.
func _seat_one_more_walker(stretch: StreetsComingIn.Stretch, under_a_cut: bool) -> void:
	var agent := _make_an_agent(CrowdAgent.Kind.WALKER)
	agent.setup(CrowdAgent.Kind.WALKER, _map, _field, _streets_coming_in.roll_a_seed(), 0.0)
	agent.lane().strategy().use_curbs(_curbs, _gap, _people)
	if not agent.seat_on(stretch.is_vertical(), stretch.corridor(), stretch.along(), under_a_cut):
		agent.free()
		return
	_world.add_entity(agent)
	_agents.append(agent)

## Puts down the car of the shot's timetable whose moment has come, or lets go of one that has been through the picture:
## one of the two a tick. **An entry is asked about once**, whether its seconds in the picture are short of cars and whether
## there is room for it now: refused, it is gone, and a later one stands for the same seconds.
func _seat_the_shots_next_car() -> void:
	if _shot_timetable == null:
		return
	var now := _shot_way.now()
	var entry := _shot_timetable.next(now)
	if entry != null and _is_short_of_cars(entry, now) and _shot_timetable.is_unseen(entry.point_at(now), now) \
			and _put_down_a_shot_car(entry, now):
		return
	for agent in _shot_cars:
		if now > _shot_car_leaves[agent.get_instance_id()] and agent.is_out_of_sight():
			_let_go_of_a_shot_car(agent)
			return

## Whether the picture has fewer than `PanTimetable.CARS_IN_VIEW` seated cars in it at one of the seconds an entry comes
## into it, the cars driving on from now as they do.
func _is_short_of_cars(entry: PanTimetable.Entry, now: float) -> bool:
	for lead in SHOT_CAR_LEADS:
		var moment := maxf(entry.enters(), now) + lead
		if moment > entry.leaves():
			break
		var picture := _shot_timetable.picture_at(moment)
		var shown := 0
		for agent in _shot_cars:
			shown += int(picture.has_point(agent.position + agent.velocity() * (moment - now)))
		if shown < PanTimetable.CARS_IN_VIEW:
			return true
	return false

## Puts a car of the shot's timetable down where it is by now, and says whether there was room for it.
func _put_down_a_shot_car(entry: PanTimetable.Entry, now: float) -> bool:
	var lane := entry.lane()
	if not _has_room_in_a_lane(lane.key(), entry.along_at(now) * lane.direction()):
		return false
	var agent := _make_an_agent(CrowdAgent.Kind.CAR)
	var problem := agent.setup_at(CrowdAgent.Kind.CAR, _map, _field, _shot_rng.randi(), entry.point_at(now), lane.heading(),
			entry.speed())
	var rules := agent.lane().strategy()
	if not problem.is_empty() or not rules.is_clear_of_crossing_traffic():
		agent.free()
		return false
	rules.hold_the_box_here()
	_world.add_entity(agent)
	_agents.append(agent)
	_shot_cars.append(agent)
	_shot_car_leaves[agent.get_instance_id()] = entry.leaves()
	agent.reset_physics_interpolation()
	return true

## Whether no car stands within `_shot_car_room` of a place along a lane's queue (`LaneMover.queue_position()`): a car
## seated among a queue would be pushed apart from it by the next resolve, a jump the player could see.
func _has_room_in_a_lane(key: int, along: float) -> bool:
	for other in _agents:
		if other.is_car() and other.lane_key() == key and absf(other.queue_position() - along) < _shot_car_room:
			return false
	return true

## **The one way a single body leaves the crowd's lists**: `_agents`, the one of `_cars` and `_walkers` that holds it,
## and what those two were sorted from. A car parked at the end of `_agents` and let in again on the next tick leaves
## `_agents` reading as it did, so without that the sort would be left out and the car with it.
func _take_out_of_the_lists(agent: CrowdAgent) -> void:
	_agents.erase(agent)
	_cars.erase(agent)
	_walkers.erase(agent)
	_sorted_from.clear()

## Takes a car out of the crowd's lists, and out of the one the walkers' look at the traffic keeps from an earlier tick: it is
## no hindrance to anybody from here on, and it may be freed.
func _take_off_the_streets(car: CrowdAgent) -> void:
	_take_out_of_the_lists(car)
	if car == _waits_before_it:
		_waits_before_it = null
	if _gap:
		_gap.empty()

## Takes a car seated for the shot out of the crowd for good.
func _let_go_of_a_shot_car(agent: CrowdAgent) -> void:
	_take_off_the_streets(agent)
	_shot_cars.erase(agent)
	_shot_car_leaves.erase(agent.get_instance_id())
	agent.get_parent().remove_child(agent)
	agent.free()

## **Takes every car standing in `area` out of the world, in sight or not**: for a cut of the view, which
## hides what it takes (day 1's shot skipped to her door, `Main`). A car seated for the shot is let go,
## the day's are parked.
func park_cars_in(area: Rect2) -> void:
	for agent: CrowdAgent in _agents.duplicate():
		if agent.lane().kind() == CrowdAgent.Kind.CAR and area.has_point(agent.position):
			_park(agent)

## Lets cars in again, for good until the next hold: the parked cars re-enter through the ordinary
## recycle, one after another over `LET_IN_OVER` seconds.
func let_cars_in() -> void:
	_entry_hold.release()
	_let_in_gap = LET_IN_OVER / maxf(1.0, float(_parked.size()))
	_let_in_clock = 0.0
	_coming_by = null
	_waits_before_it = null

## **One of the held cars waits before a crosswalk** while the others stay held, the one over `street` at `junction`, an end of
## it: at the line of that junction, in the lane that comes down that street to it, out of her sight (`CarsComingBy`), until
## `send_cars_by()` or `let_cars_in()`.
func wait_with_a_car_at(street: StreetNetwork.Segment, junction: Vector2i) -> void:
	var surveyor := _make_an_agent(CrowdAgent.Kind.CAR)
	surveyor.take_a_survey(CrowdAgent.Kind.CAR, _map, _field)
	_coming_by = CarsComingBy.new(_map.lattice(), street, junction, LanePlaces.new(_map, surveyor))
	_brought_by = 0
	_brings_more = true
	_they_wait = true
	_ask_again_in = 0.0

## **The car that waits before the crosswalk drives**, and with `another_follows` one more is put down out of her sight once none is
## on its way there: one at a time, so that whoever stands at that curb sees a car come again. Without it the one on its way is the
## last. Asked on every tick.
func send_cars_by(another_follows: bool) -> void:
	_waits_before_it = null
	_they_wait = false
	_brings_more = another_follows

## Puts a parked car down on its way to that crosswalk when none is. Where there is no place for one, none is looked for again
## until `ASK_AGAIN_FOR_A_PLACE` is over: a refusal lasts for many ticks, and each look would cost its tick.
##
## **The people at the curb let it go at once** (`LaneStrategy.has_stood_its_time_already()`): held for whoever steps out
## next, it would stand there until she is over the road, out of her sight.
func _bring_a_car(delta: float) -> void:
	if _coming_by == null or not _brings_more or _parked.is_empty() or _coming_by.lane() == null or _is_one_on_its_way():
		return
	_ask_again_in -= delta
	if _ask_again_in > 0.0:
		return
	_ask_again_in = ASK_AGAIN_FOR_A_PLACE
	var lane := _coming_by.lane()
	var at := _coming_by.place_for_one(_field.looking_at(), Tuning.OUT_OF_SIGHT + _car.half_length(lane.is_vertical()),
			_field.half_extent())
	if at == Vector2.INF or not _has_room_in_a_lane(lane.key(), at.dot(lane.heading())):
		return
	var agent := _make_an_agent(CrowdAgent.Kind.CAR)
	# The slowest a car drives, so that she sees it come.
	var problem := agent.setup_at(CrowdAgent.Kind.CAR, _map, _field, hash(Vector2i(lane.key(), _brought_by)), at,
			lane.heading(), Tuning.CAR_SPEED.x)
	var rules := agent.lane().strategy()
	if not problem.is_empty() or not rules.is_clear_of_crossing_traffic():
		agent.free()
		return
	rules.hold_the_box_here()
	rules.has_stood_its_time_already()
	if _they_wait:
		_waits_before_it = agent
	_world.add_entity(agent)
	_agents.append(agent)
	agent.reset_physics_interpolation()
	_brought_by += 1
	# A car was put down, so nothing was refused: the next one is looked for as soon as it is wanted.
	_ask_again_in = 0.0
	# It is one of the day's own cars: a parked one goes for it.
	var parked: CrowdAgent = _parked.pop_back()
	parked.free()

## Whether a car is in the lane that comes to that crosswalk, before it.
func _is_one_on_its_way() -> bool:
	for other in _agents:
		if other.is_car() and other.lane_key() == _coming_by.lane().key() and _field.is_well_inside(other.position) \
				and _coming_by.before_the_crosswalk(other.position) > 0.0:
			return true
	return false

func _park_every_car() -> void:
	for agent: CrowdAgent in _agents.duplicate():
		if agent.lane().kind() == CrowdAgent.Kind.CAR:
			_park(agent)

## Parks the cars standing out of sight inside the held patch, at once and after every tick's step.
func _park_the_cars_in_the_patch() -> void:
	for agent: CrowdAgent in _agents.duplicate():
		if agent.lane().kind() == CrowdAgent.Kind.CAR and _entry_hold.covers(agent.position) \
				and agent.is_out_of_sight():
			_park(agent)

## Parks the cars that met the hold when they would have been recycled, after the agents' step.
func _park_the_held_cars() -> void:
	for agent: CrowdAgent in _agents.duplicate():
		if agent.is_held_back():
			_park(agent)

## Takes a car out of the simulation and the tree. Nothing is released one by one: every slot a car
## holds (its lane's place in `TrafficIndex`, its box, its gate) is rebuilt each tick from the cars
## that are in `_agents`, so a parked car holds none.
func _park(agent: CrowdAgent) -> void:
	# A car seated for the shot is not the day's: it is let go rather than parked, so it never
	# re-enters when the cars are let in.
	if _shot_cars.has(agent):
		_let_go_of_a_shot_car(agent)
		return
	_take_off_the_streets(agent)
	if agent.get_parent() != null:
		agent.get_parent().remove_child(agent)
	_parked.append(agent)

func _let_the_parked_in(delta: float) -> void:
	_bring_a_car(delta)
	if _entry_hold.holds() or _parked.is_empty():
		return
	_let_in_clock -= delta
	if _let_in_clock > 0.0:
		return
	_let_in_clock = _let_in_gap
	var agent: CrowdAgent = _parked.pop_front()
	_world.add_entity(agent)
	_agents.append(agent)
	agent.re_enter()

func _free_the_parked() -> void:
	for agent in _parked:
		agent.free()
	_parked.clear()

func agent_count() -> int:
	return _agents.size()

func agents() -> Array[CrowdAgent]:
	return _agents
