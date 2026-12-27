extends RefCounted
## **What was heard in the step under way**, by the subclasses beside this file and by the listeners of `record.gd`: the
## orders to her, the tiles laid shut or opened and what was told. It is empty again once a step is written.
##
## **A subclass is put on the living thing** (`put_on()`), so that nothing of the game is changed: each function of it notes
## what it is called with and calls the one it stands in front of.

const EVENTS := &"events"

## The orders to her: which, and four numbers, one after the other.
static var orders: Array = []
## The tiles laid or opened: x, y and what shuts it now.
static var ground: Array = []
## What was told: signal and about.
static var told: Array[String] = []


static func order(which: int, first := 0.0, second := 0.0, third := 0.0, fourth := 0.0) -> void:
	orders.append_array([which, first, second, third, fourth])


static func clear() -> void:
	orders.clear()
	ground.clear()
	told.clear()


## Has `thing` be of the class `script`, which extends its own, with every value it holds kept. Says whether it is.
static func put_on(thing: Object, script: GDScript) -> bool:
	if thing.get_script() == script:
		return true
	if script.get_base_script() != thing.get_script():
		push_error("steps: %s does not extend what it is put on" % script.resource_path)
		return false
	var kept := {}
	for property in thing.get_property_list():
		var usage: int = property["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE != 0:
			kept[property["name"]] = thing.get(property["name"] as String)
	thing.set_script(script)
	for named: String in kept:
		thing.set(named, kept[named])
		if not is_same(thing.get(named), kept[named]) and thing.get(named) != kept[named]:
			push_error("steps: %s lost its %s" % [script.resource_path, named])
			return false
	return true
