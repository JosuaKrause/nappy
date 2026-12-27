extends RefCounted
## **Which subclass is put on what.** A node gets its own as it comes into the tree; what is no node is looked for before each
## step, since the day makes some of it anew.

const Notes := preload("res://game/recordings/steps/heard/notes.gd")
const State := preload("res://game/recordings/steps/state.gd")
const MainScript := preload("res://src/main.gd")
const Parts := preload("res://game/recordings/steps/heard/parts.gd")
const Manager := preload("res://game/recordings/steps/heard/manager.gd")
const Town := preload("res://game/recordings/steps/heard/crowd.gd")
const Event := preload("res://game/recordings/steps/heard/event.gd")
const Resistance := preload("res://game/recordings/steps/heard/resistance.gd")
const WayFinder := preload("res://game/recordings/steps/heard/navigator.gd")
const Siting := preload("res://game/recordings/steps/heard/siting.gd")
const View := preload("res://game/recordings/steps/heard/view.gd")
const Judge := preload("res://game/recordings/steps/heard/judge.gd")
const Locations := preload("res://game/recordings/steps/heard/locations.gd")
const OnTheWay := preload("res://game/recordings/steps/heard/walk_siting.gd")
const Hut := preload("res://game/recordings/steps/heard/hut.gd")
const Huts := preload("res://game/recordings/steps/heard/huts.gd")


## The subclass for `node`, or null for one nobody listens to.
static func of_a_node(node: Node) -> GDScript:
	if node is EventInstance:
		return Event
	if node is EventManager:
		return Manager
	if node is Crowd:
		return Town
	if node is ResistanceDirector:
		return Resistance
	if node is Baby:
		return Parts.OfBaby
	if node is PosterWalls:
		return Parts.OfPosterWalls
	if node is HintWatch:
		return Parts.OfHintWatch
	if node is TelemetryObserver:
		return Parts.OfTelemetryObserver
	if node is ContactPoint:
		return Parts.OfContactPoint
	return null


## What is no node and has to be heard today, each with its subclass.
static func of_the_day(main: MainScript, state: State) -> Array[Array]:
	var manager := state.manager()
	var resistance: Object = main.get("_resistance") as Object
	var world := manager.world
	var ahead: EventsAhead = manager.get("_ahead") as EventsAhead
	var found: Array[Array] = [
		[world.navigator(), WayFinder], [manager.get("_spawn_siting"), Siting], [world.get("_visible"), View],
		[manager.walk_events().get("_locations"), Locations], [manager.get("_door_holds"), Huts],
	]
	if resistance != null:
		found.append([resistance.get("_spawn_siting"), Siting])
	for named: String in ["_siting", "_prepared_siting"]:
		var siting: Object = ahead.get(named) as Object
		if siting != null:
			found.append([siting, OnTheWay])
			found.append([siting.get("_judge"), Judge])
	if state.crowd() != null:
		for hut in state.crowd().door_holds():
			found.append([hut, Hut])
	return found.filter(func(pair: Array) -> bool: return pair[0] != null)


## Numbers the walkers and the huts of the step that begins, and stands in front of the day's rule on who may go on.
static func get_ready(state: State) -> void:
	var manager := state.manager()
	Notes.live = func() -> Array: return manager.world.instances()
	Notes.walkers.clear()
	for agent in state.bodies(CrowdAgent.Kind.WALKER):
		Notes.walkers[agent.get_instance_id()] = Notes.walkers.size()
	if state.crowd() != null:
		var huts := state.crowd().door_holds()
		for i in huts.size():
			huts[i].call("be_the_hut", i)
	var ahead: EventsAhead = manager.get("_ahead") as EventsAhead
	var way_on: WayOn = ahead.director().way_on() if ahead.director() else null
	if way_on == null:
		return
	var rule: Callable = way_on.get("_may_take")
	if rule.is_valid() and not (rule.get_object() is Rule):
		var heard := Rule.new()
		heard.asks = rule
		_rule = heard
		way_on.set("_may_take", heard.may_take)


static var _rule: Rule


static func forget() -> void:
	_rule = null


## The day's rule on whether a row may take a leg of a way.
class Rule extends RefCounted:
	var asks: Callable

	func may_take(leg: Variant, row: EventDef) -> bool:
		var key := Notes.ask(6, "may_take", [Notes.row(row)] + Notes.places(leg))
		var its: bool = asks.call(leg, row)
		Notes.answer(6, key, [int(its)])
		return its
