class_name Shipped
extends RefCounted
## **The catalogue at the shipped charger timing**, the one the game plays a run on when it
## plays every charger as shipped, built and validated once a process: what every suite, rig and
## probe hands the pieces it builds where the game hands the run's catalogue. A suite asking
## what another timing builds makes a catalogue of its own (`EventCatalogue.new()`). A helper,
## not a suite: the runner loads only `test_*.gd`.

static var _shipped: EventCatalogue = null

## The shipped catalogue.
static func rows() -> EventCatalogue:
	if _shipped == null:
		_shipped = EventCatalogue.new(EventCatalogue.shipped_charger_timing(), Lattices.game())
	return _shipped

## **The same catalogue on streets of square tiles** (`Lattices.square_tiles()`): what a case worked out by hand in tiles
## and px of such streets hands the pieces it builds, its rows fitted to those streets.
static func square_tile_rows() -> EventCatalogue:
	if _square_tiles == null:
		_square_tiles = EventCatalogue.new(EventCatalogue.shipped_charger_timing(), Lattices.square_tiles())
	return _square_tiles

static var _square_tiles: EventCatalogue = null

## **Whether `def` is on the lethal rung of the heat ladder**, read off what its copy at the heat that
## hunts does: the roadblock's guard pursues, a vehicle lets out men whose catch ends the day. The
## patrol car's men press, so it is not.
static func is_on_the_lethal_rung(def: EventDef) -> bool:
	if not def.answers_to_heat():
		return false
	var hot := rows().heated(def, EventDef.HEAT_HUNTS_LEVEL)
	return hot.pursues() or (hot.investigates() and not hot.presses_by_its_men())

## **The patrol car as it is sent once it investigates** (`EventDef.HEAT_INVESTIGATES_LEVEL`): a
## vehicle whose live hunt presses, so the man it lets out stops her and does not end the day.
static func investigating_patrol() -> EventDef:
	return rows().heated(rows().by_id("police_patrol"), EventDef.HEAT_INVESTIGATES_LEVEL)

## **The unmarked van as it is sent at the heat that hunts** (`EventDef.HEAT_HUNTS_LEVEL`): a
## vehicle whose live hunt lets men out whose catch ends the day.
static func hunting_van() -> EventDef:
	return rows().heated(rows().by_id("abduction"), EventDef.HEAT_HUNTS_LEVEL)
