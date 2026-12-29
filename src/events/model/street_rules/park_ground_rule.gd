class_name ParkGroundRule
extends StreetRule
## **What a day stands in a park keeps off what stands there all run** (`ParkFurniture`): it leaves her way past everything
## solid there, the benches and the trees' trunks among them, and it stands on ground no tree hides, since the trees' crowns are
## drawn over whoever is behind them *(PLAYTEST-58: "trees make it harder to spot events like yeller, dog walker, etc.")*. The
## one place both are said, for everything a day puts into a park: the draw of a used park's own ground asks it as a rule of
## the day (`StreetInvalidation`), and the spoilers (`DawnSpoilers`) ask it for the tiles they may choose from, the best first
## (`best_first()`).
##
## **What is solid never bends and a crown does.** A thing beside a bench or a trunk would stand in her way, so no tile there is
## offered to anybody. A tile that is partly hidden is the next best place of a park that has no better one, so a spoiler takes the
## tile least hidden rather than none.
##
## It asks for no plan: what stands in a park is the city's, fixed for the run. Ground that is no park answers yes. Model: no
## node.

## How wide and how high somebody is drawn, standing: what is looked for behind the trees.
const SOMEBODY := Vector2(16.0, 46.0)
## How much of somebody may be hidden on the tiles offered first, and then on those offered where none of these will do.
const _HIDDEN: Array[float] = [0.0, 0.25, 0.6, 1.0]

var _map: CityMap
## Tile -> how much of somebody standing on it the trees hide.
var _hidden := {}

func _init(map: CityMap) -> void:
	_map = map

## Overrides StreetRule.reads_the_plans.
func reads_the_plans() -> bool:
	return false

## Overrides StreetRule.allows.
func allows(candidate: EventPlan, tile: Vector2i, _placed: Array[EventPlan], _around: Array[EventPlan]) -> bool:
	return not is_a_parks(tile) or _leaves_her_way(candidate.row(), tile) and _hidden_on(tile) <= _HIDDEN[0]

## **Those of `tiles`, in their order, where `row` leaves her way past everything solid, in lists of which each holds the one
## before it**: where no tree hides it, and then where more and more of it is hidden. One list, `tiles` itself, on ground that
## is no park.
func best_first(row: EventDef, tiles: Array[Vector2i]) -> Array[Array]:
	if not tiles.any(is_a_parks):
		return [tiles]
	var lists: Array[Array] = []
	for most in _HIDDEN:
		var offered: Array[Vector2i] = []
		offered.assign(tiles.filter(func(tile: Vector2i) -> bool: return _leaves_her_way(row, tile) and _hidden_on(tile) <= most))
		lists.append(offered)
	return lists

## Whether `tile` is ground of a park the rule asks about.
func is_a_parks(tile: Vector2i) -> bool:
	return _park_of(tile) != null

func _leaves_her_way(row: EventDef, tile: Vector2i) -> bool:
	var park := _park_of(tile)
	return park == null or park.leaves_her_way(_map.tile_to_world(tile), row.obstructs_within())

func _hidden_on(tile: Vector2i) -> float:
	if not _hidden.has(tile):
		var park := _park_of(tile)
		_hidden[tile] = park.share_hidden(_map.tile_to_world(tile), SOMEBODY) if park != null else 0.0
	var share: float = _hidden[tile]
	return share

## What stands in the park `tile` is of; null for a tile of no park.
func _park_of(tile: Vector2i) -> ParkFurniture:
	if not _map.tile_at(tile) in [GameEnums.TileType.PARK, GameEnums.TileType.PLAYGROUND]:
		return null
	return _map.park_furniture(_map.lot_holding(_map.tile_to_world(tile)))
