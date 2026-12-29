class_name WorldContext
extends Node2D
## What the baby is allowed to ask about the world.
##
## `Baby` must never know what an event or a tile type is — it only asks "how loud is it
## here, and what is this ground doing to me". The debug world answers with hand-placed test data;
## the generated city and the event manager answer for real. Adding an event type therefore never
## touches the meter code.
##
## **Four questions, and neither of the ground ones is a bool.** Recovery is a rate — calm,
## precinct, ordinary street, main road — and so is how fast the sleepiness fills, because a
## single-block calm area fills the meter twice as fast as a four-block one. The rule that keeps
## this interface small is worth stating: **a new question generalises an old answer instead of
## sitting beside it.** A question that is a special case of one of these four is exactly what
## that rule exists to stop.
##
## **`excitement_sources_at()` is the one exception, and it generalises rather than sits beside.**
## It returns every body that charges her at a point as `[source, contribution]` pairs, so `Baby`
## can sum them for the meter and trace what actually lands on it back to whichever body put it
## there.
##
## **How loud it is here is answered by what stands in the world, never summed by the world**: the
## sets of things that charge her (each an `ExcitementSources`), the events' and the crowd's where
## there is one, handed to the world by the simulation's builder as it stands them
## (`use_excitement_sources()`, from `SimulationBuilder`): the city's both, the building's its
## events. The city and the building answer the baby the same way, through this one combination,
## and the halo reads the same sets.
##
## Whether a point is calm ground at all is the map's question (`CityMap.is_calm_zone()`), for the
## debug overlay and the telemetry, which genuinely do want the yes/no. It is not on this interface
## because `Baby` has no use for it.

## What this ground multiplies the sleepiness gain by while she walks. 1.0 is anywhere that is not
## calm; calm ground is worth many times that, and a small calm area more again.
func sleepiness_multiplier(_world_position: Vector2) -> float:
	return 1.0

## What this ground multiplies the excitement decay by. 1.0 is an ordinary street.
##
## Asked every frame, so the world answers from the tile she is standing on rather than from
## anything it has to search for.
func decay_multiplier(_world_position: Vector2) -> float:
	return 1.0

## Alleys apply a constant excitement trickle. Shortcuts that cost you.
func is_alley(_world_position: Vector2) -> bool:
	return false

## **The sets of things that charge her here**, in the order their pairs are summed: the events
## standing in this world first (`EventSources`), then the crowd on its streets where there is one
## (`CrowdSources`). Empty where nothing stands, as while the building is walked empty or in the
## debug world.
var _excitement_sources: Array[ExcitementSources] = []

## Hands the world the sets of things that charge her in it, in the order their pairs are summed
## (`SimulationBuilder`, as it stands the world's simulation).
func use_excitement_sources(sets: Array[ExcitementSources]) -> void:
	_excitement_sources = sets

## Every active source contributing at this point, as `[source, contribution]` pairs
## (`ExcitementSource`), so `Baby` can sum them for the meter and trace each point that lands on it
## back to whatever put it there, for `ExcitementHalo`'s colour. Events and the crowd are the same kind of quantity to the baby, so their pairs simply
## concatenate, **unless she is inside a held door, where its toll is the whole answer**
## (`ExcitementSources.all_at()`, which states that rule once). Empty for a world with no sets.
func excitement_sources_at(world_position: Vector2) -> Array:
	return ExcitementSources.all_at(_excitement_sources, world_position)

# ------------------------------------------------------------ the draw layers ---
# Not a question the baby asks: the world's own service to whatever it is handed to — an event
# manager and its events, the crowd, the resistance, `main` putting her down.

## Adds `node` to this world, drawn on `layer` (`DrawLayer.Layer`; an `int` for the reason
## `DrawLayer._z_of()` gives): `ENTITIES`, the y-sorted layer everything standing on the ground
## sorts in at its feet, unless the caller asks for another.
func add_entity(node: Node, layer: int = DrawLayer.Layer.ENTITIES) -> void:
	layers().node(layer).add_child(node)

## **The park's people standing in `area`** (`ParkFigure`, the figures every park has) and not
## yet gone, for what empties a park while she walks: day 12's cordon, which walks them out
## (`ParkCordon`). None in this base, a world with no parks.
func park_people_within(_area: Rect2) -> Array[ParkFigure]:
	var none: Array[ParkFigure] = []
	return none

## The nodes this world draws its layers in. The city and the building hand over the ones their
## scenes hold when they are built; any other layer, and every layer of a test's stand-in world,
## gets a node of its own the first time something is added to it.
func layers() -> WorldLayers:
	if _layers == null:
		_layers = WorldLayers.new(self)
	return _layers

var _layers: WorldLayers

## Where something of this world's frame hangs over whoever stands in the street, so a mark there is drawn
## over it. The city adds its edge's pieces as it stands them; any other world has none.
func overhangs() -> Overhangs:
	if _overhangs == null:
		_overhangs = Overhangs.new()
	return _overhangs

var _overhangs: Overhangs

# ------------------------------------------------------------- the player's walk ---

## **Something going off outside this world's walls**, as a row from outside comes
## (`FieldSpec.through_walls()`, asked by `EventManager`): the world shows it the one way it can be seen
## from inside. The building lights every window at once; a world with no walls between her and the
## street shows nothing for it.
func bang_outside() -> void:
	pass

## **The light this world lays over everything it draws**, multiplied over it: what shines by itself wears its
## inverse to keep its own color (`BuildingRooms.own_light()`). White, no light of its own, but in the
## building, which is lit part by part.
func light_over_everything() -> Color:
	return modulate

## What this world's ground does to her each frame she walks it, asked by the run flow
## (`main`) of the world she walks: the building's doors fade her through and its light follows the
## part she is in. Nothing in a world whose ground does nothing to her walk.
func process_player(_player: Node2D, _delta: float) -> void:
	pass
