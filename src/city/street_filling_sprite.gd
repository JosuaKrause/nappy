class_name StreetFillingSprite
extends ScenerySprite
## One thing that lies or stands across a closed street (`StreetFilling`): the barriers at one of its ends, or the road dug up
## between them. One picture from house wall to house wall and its long shadow, standing where its nearest foot does.

var _shown: StreetFilling.Picture
var _atlas: AtlasLibrary = null
var _drawer: SceneryDrawer = null
var _shadow: GroundShadow = null

## Handed what it shows, the middle of the street it lies on, the library its pictures are read from and what they are laid through.
func _init(shown: StreetFilling.Picture, middle: Vector2, library: AtlasLibrary, drawer: SceneryDrawer) -> void:
	_shown = shown
	_atlas = library
	_drawer = drawer
	position = middle + Vector2(0.0, shown.front())

func _enter_tree() -> void:
	_atlas.acquire(_shown.page())

func _exit_tree() -> void:
	_atlas.release(_shown.page())

func _ready() -> void:
	_shadow = GroundShadow.under(self, _atlas)
	if _shadow != null:
		_shadow.cast_picture(_shown.shadow(), -_shown.middle_of_the_shadow() - Vector2(0.0, _shown.front()))

func _draw() -> void:
	if not residence().is_resident():
		return
	var texture := _atlas.region(_shown.picture())
	_drawer.draw(self, texture, Rect2(-_shown.middle() - Vector2(0.0, _shown.front()), texture.get_size()), Rect2())
