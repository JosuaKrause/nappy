class_name Graffiti
extends RefCounted
## **How many of the resistance's tags stand today, and which look each wall wears**: the one place
## that derives it, from the run's list of places (`GraffitiPlaces`) and the tasks the resistance has
## done. After `n` tasks the first `Tuning.GRAFFITI_AFTER_TASKS[n]` places of the list stand, so a
## player who never helps sees clean walls and each task done adds a few *(inbox #2259 in
## fluffy-finch: "sparingly put grafiti on buildings and posters later in the game (as another
## indication of resistance -- maybe only if the player progresses"; inbox #2268 in fluffy-finch:
## "graffiti should progress how you suggested")*. A tag never moves and never changes its look; a
## count that goes down, as a lost day's give-back can, takes the newest off.
##
## **The count is read once at dawn** (`count_the_tasks()`, told by the city's own word that the
## day is dressed, before the walls are), and this holds the number it counted, never the run's
## live one: a task done today shows tomorrow, and the walls she walks past do not change under
## her. Nothing is saved: the list comes from the seed and the count from the run.
##
## **The list also decides where the dawn hangs no first sheet** (`keeps_bare()`, the wall places of
## `GraffitiPlaces`), so the run's list is known to the walls before their first pasting.
##
## Its readers are the poster walls, which hand each front its tags and ask at each dawn which cells
## to leave free of a first sheet (`PosterWalls.wear()`).

## The run's places, in the order they go up.
var _places: GraffitiPlaces
## The resistance's part of the run, whose progress is the count; null where there is none to read.
var _resistance: ResistanceRunState
## How many places stand, as last counted.
var _standing := 0

func _init(places: GraffitiPlaces, resistance: ResistanceRunState) -> void:
	_places = places
	_resistance = resistance

## Graffiti with no places and nothing to count: no tag anywhere, whatever is asked. What the walls
## wear until they are handed the run's.
static func none() -> Graffiti:
	var nowhere: Array[Vector2i] = []
	return Graffiti.new(GraffitiPlaces.of(nowhere, Vector2i.ZERO, RandomNumberGenerator.new()),
			null)

## Counts the tasks the resistance has done now and stands that many steps of the table, until the
## next count. A count past the table's end stands its last step: the last night's step is a ninth,
## and the eighth already stands every tag.
func count_the_tasks() -> void:
	var tasks := _resistance.progress() if _resistance != null else 0
	var table := Tuning.GRAFFITI_AFTER_TASKS
	tasks = clampi(tasks, 0, table.size() - 1)
	_standing = mini(table[tasks], _places.size())

## The look the wall in front of `tile` wears, or null where no tag stands.
func tag_at(tile: Vector2i) -> GraffitiLook:
	var i := _places.index_of(tile)
	if i < 0 or i >= _standing:
		return null
	return _places.look(i)

## Whether the dawn's pasting keeps the wall in front of `tile` clear of a first sheet: it is a wall
## place of the list (`GraffitiPlaces.is_wall_place()`), so that at least half of the tags are seen
## on bare wall (the others stand on bare wall until a dawn or a crew pastes a sheet there) *(inbox #2259 in fluffy-finch: "on buildings and posters")*. The answer
## is the same at no task and at eight, since it reads the list and no count: it tells nothing about
## the tasks.
func keeps_bare(tile: Vector2i) -> bool:
	return _places.is_wall_place(_places.index_of(tile))

## Whether the list has a place in front of `tile`, whether or not its tag stands yet: a sheet hangs there from the
## first dawn where a shop's glass holds no paint. It tells nothing about the tasks, as `keeps_bare()` does not.
func has_a_place_at(tile: Vector2i) -> bool:
	return _places.index_of(tile) >= 0

## How many tags stand, as last counted.
func standing() -> int:
	return _standing
