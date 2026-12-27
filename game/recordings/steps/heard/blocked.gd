extends BlockedLayer
## **The day's shut ground, with each tile noted** that a body is laid on or taken from, and what stops a mover there after
## it, as `Mover` numbers the layers.

const Notes := preload("res://game/recordings/steps/heard/notes.gd")
const LAYERS: Array[int] = [Mover.POSTS, Mover.CLOSED, Mover.SOFT_SEALS, Mover.BODIES, Mover.LANES_UP, Mover.LANES_ACROSS,
		Mover.WALKER_GROUND, Mover.BODIES_THAT_STAY]


## Overrides BlockedLayer.obstruct.
func obstruct(owner: int, tiles: Array[Vector2i], shut: ShutLanes, gives_way := false) -> void:
	super(owner, tiles, shut, gives_way)
	if not tiles.is_empty():
		_note(tiles, shut)


## Overrides BlockedLayer.release.
func release(owner: int) -> void:
	var laid: bool = _owners.has(owner)
	var tiles: Array[Vector2i] = []
	var shut: ShutLanes = null
	if laid:
		tiles.assign(_owners[owner] as Array)
		shut = _shut_by[owner]
	super(owner)
	if laid:
		_note(tiles, shut)


## The tiles of the body, then those of the lanes it shuts beside itself, each once.
func _note(tiles: Array[Vector2i], shut: ShutLanes) -> void:
	var noted := {}
	for some: Array in [tiles, shut.up(), shut.across(), shut.walkers()]:
		for tile: Vector2i in some:
			if noted.has(tile):
				continue
			noted[tile] = true
			var by := 0
			for layer in LAYERS:
				if blocks(tile, layer):
					by |= layer
			Notes.ground.append_array([tile.x, tile.y, by])
