extends RuledLocationGround
## **What judges a place on the way, with what is asked of it noted.**

const Notes := preload("res://game/recordings/steps/heard/notes.gd")


## The thing it is put on is made already.
func _init() -> void:
	pass


## Overrides RuledLocationGround.offer_on.
func offer_on(def: EventDef, location: Location, tiles: Array[Vector2i], among: Array[EventPlan]) -> EventPlan:
	var over := [tiles.size()]
	for tile in tiles:
		over.append_array([tile.x, tile.y])
	var key := Notes.ask(5, "offer_on", [Notes.row(def)] + Notes.location(location) + over)
	var its := super(def, location, tiles, among)
	if its == null:
		Notes.answer(5, key, [0])
	else:
		var at := its.placed_at()
		var faces := its.faces()
		Notes.answer(5, key, [1, at.x, at.y, faces.x, faces.y] + Notes.places(its.walks()))
	return its
