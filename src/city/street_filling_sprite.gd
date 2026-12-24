class_name StreetFillingSprite
extends ScenerySprite
## One piece of a thing that lies or stands across a closed street (`StreetFilling`): of the barriers at one of its ends, or of the road
## dug up between them. The pieces of one thing are one picture from house wall to house wall, each standing where its own foot does, so
## that whoever walks up to it is before one and behind the next. One of them has the long shadow of the whole.

var _shown: StreetFilling.Picture
var _piece: StreetFilling.Piece
var _casts_the_shadow: bool
var _atlas: AtlasLibrary = null
var _drawer: SceneryDrawer = null
var _shadow: GroundShadow = null

## Handed what it shows and which piece of it, whether the shadow of the whole is its own to cast, the library its pictures are read
## from and what they are laid through.
func _init(shown: StreetFilling.Picture, piece: StreetFilling.Piece, casts_the_shadow: bool, library: AtlasLibrary,
		drawer: SceneryDrawer) -> void:
	_shown = shown
	_piece = piece
	_casts_the_shadow = casts_the_shadow
	_atlas = library
	_drawer = drawer

func _enter_tree() -> void:
	_atlas.acquire(_shown.page())

func _exit_tree() -> void:
	_atlas.release(_shown.page())

func _ready() -> void:
	if not _casts_the_shadow:
		return
	_shadow = GroundShadow.under(self, _atlas)
	if _shadow != null:
		_shadow.cast_picture(_shown.shadow(), _from_its_foot(_shown.middle_of_the_shadow()))

func _draw() -> void:
	if not residence().is_resident():
		return
	var texture := _atlas.region(_shown.picture())
	var part := _piece.part() if _piece.part().has_area() else Rect2(Vector2.ZERO, texture.get_size())
	_drawer.draw(self, texture, Rect2(_from_its_foot(_shown.middle()) + part.position, part.size), _piece.part())

## Where the top left corner of a canvas lies from this piece's foot, the middle of the street being at `middle` on it.
func _from_its_foot(middle: Vector2) -> Vector2:
	return -middle - Vector2(0.0, _piece.foot())
