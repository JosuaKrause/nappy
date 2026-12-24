class_name WindowGlass
extends RefCounted
## **The lit glass of the houses' windows, for a shine the day's light does not dim** (`WindowShine`, on with
## `--window-shine`): for a window of a front, or for what moves behind one, the picture of its glass alone, and how
## strongly it is laid.
##
## **The glass is where the light changes the picture**: the pixels in which a window's lit picture differs from its dark
## one, so the frame, the sill, the flowers, the bars and a tall window's balcony stay as dim as the wall.
## **In it the picture is what the front shows by day**, the lit window with everything laid over it, so that in full
## daylight the shine changes nothing and it comes on with the dusk; where something solid lies over the glass, as a fire
## escape's iron, there is none.
##
## Each picture is worked out once and kept.

## From this opacity on what lies over the glass is solid and nothing shines through it: a shade is well under it.
const _SOLID := 0.9

var _strength: float
var _image_of: Callable
var _images: Dictionary[StringName, Image] = {}
# Per lit window picture, one byte a pixel: 1 where the light changes it.
var _glass: Dictionary[StringName, PackedByteArray] = {}
var _made: Dictionary[String, Texture2D] = {}

## One picture of glass and where it lies, from the same origin as what it was asked for.
class Pane extends RefCounted:
	var _picture: Texture2D
	var _corner: Vector2

	func _init(picture_of_it: Texture2D, corner_of_it: Vector2) -> void:
		_picture = picture_of_it
		_corner = corner_of_it

	func picture() -> Texture2D:
		return _picture

	func corner() -> Vector2:
		return _corner

## Where a part of a front is drawn, from the front's foot, and which piece of its picture that is.
class Place extends RefCounted:
	var _at: Rect2i
	var _shown: Rect2i

	func _init(where: Rect2i, piece_shown: Rect2i) -> void:
		_at = where
		_shown = piece_shown

	func at() -> Rect2i:
		return _at

	func shown() -> Rect2i:
		return _shown

## `strength` is how strongly the glass is laid, 0 to 1, and `image_of` answers a region's pixels in RGBA8
## (`func(picture: StringName) -> Image`, `reading()` for the atlas's).
func _init(strength_of_it: float, image_of: Callable) -> void:
	_strength = strength_of_it
	_image_of = image_of

## One over the pictures of `atlas`. **The pages the fronts and the moving rooms draw from are read back here, when it
## is made**, and never later: a page read back while a canvas item is drawing hangs a windowed run.
static func reading(atlas: AtlasLibrary, strength_of_it: float) -> WindowGlass:
	var table := AtlasTable.baked()
	var pages: Dictionary[StringName, Image] = {}
	for group: StringName in [CityKit.ATLAS_GROUP, RoomMoves.ATLAS_GROUP]:
		pages[group] = atlas.page_image(group)
	return WindowGlass.new(strength_of_it, func(picture: StringName) -> Image:
		var part := table.region_rect(picture)
		var size := table.native_size(picture)
		var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		image.blit_rect(pages[table.group_of(picture)], part, table.part_at(picture))
		return image)

func strength() -> float:
	return _strength

## The panes of every lit window among `laid`, a front's parts in the order they are laid (`HouseFront.laid()`),
## measured from the front's foot.
func of_front(laid: Array[HouseFront.Laid]) -> Array[Pane]:
	var found: Array[Pane] = []
	var places: Array[Place] = []
	for i in laid.size():
		if not CityKit.is_a_lit_window(laid[i].part().picture()):
			continue
		if places.is_empty():
			for part in laid:
				places.append(_place(part))
		var pane := _of_window(laid, places, i)
		if pane != null:
			found.append(pane)
	return found

## The pane of what moves behind the lit window with the picture `window`, `piece` as it is laid on that window,
## measured from the window picture's top left corner; null where the piece shows a dark window.
func of_a_piece(window: StringName, piece: RoomMoves.Piece) -> Pane:
	if CityKit.is_a_dark_window(piece.picture()):
		return null
	var key := "%s|%s|%s|%s" % [window, piece.picture(), piece.part(), piece.corner()]
	if not _made.has(key):
		var image := _pixels(piece.picture())
		if piece.part().has_area():
			image = image.get_region(Rect2i(piece.part()))
		var mask := _mask_of(window)
		var size := _pixels(window).get_size()
		var corner := Vector2i(piece.corner())
		var cut := image.duplicate() as Image
		for y in cut.get_height():
			for x in cut.get_width():
				var at := corner + Vector2i(x, y)
				if not Rect2i(Vector2i.ZERO, size).has_point(at) or mask[at.y * size.x + at.x] == 0:
					cut.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
		_made[key] = ImageTexture.create_from_image(cut)
	return Pane.new(_made[key], piece.corner())

func _place(laid: HouseFront.Laid) -> Place:
	var piece := laid.piece(Vector2(_pixels(laid.part().picture()).get_size()))
	var corner := laid.at() - laid.part().ground_point() + piece.position
	return Place.new(Rect2i(Vector2i(corner.round()), Vector2i(piece.size.round())), Rect2i(piece))

## The pane of the window at `index` of `laid`, under everything laid after it.
func _of_window(laid: Array[HouseFront.Laid], places: Array[Place], index: int) -> Pane:
	var window := laid[index].part().picture()
	var mine := places[index]
	if not mine.at().has_area():
		return null
	var over: Array[int] = []
	var key := "%s|%s" % [window, mine.shown()]
	for i in range(index + 1, laid.size()):
		if places[i].at().intersects(mine.at()):
			over.append(i)
			key += "|%s %s %s" % [laid[i].part().picture(), places[i].at().position - mine.at().position,
					places[i].shown()]
	if not _made.has(key):
		var image := _composed(window, laid, places, index, over)
		_made[key] = ImageTexture.create_from_image(image)
	return Pane.new(_made[key], Vector2(mine.at().position))

## The lit window at `index` as the front shows it, with the parts `over` it laid on as the front lays them, cut to
## the glass that nothing solid covers.
func _composed(window: StringName, laid: Array[HouseFront.Laid], places: Array[Place], index: int,
		over: Array[int]) -> Image:
	var at := places[index].at()
	var shown := places[index].shown()
	var image := _pixels(window).get_region(shown)
	var cover := Image.create_empty(at.size.x, at.size.y, false, Image.FORMAT_RGBA8)
	for i in over:
		var from := _pixels(laid[i].part().picture())
		image.blend_rect(from, places[i].shown(), places[i].at().position - at.position)
		cover.blend_rect(from, places[i].shown(), places[i].at().position - at.position)
	var mask := _mask_of(window)
	var width := _pixels(window).get_width()
	for y in image.get_height():
		for x in image.get_width():
			var lies := mask[(shown.position.y + y) * width + shown.position.x + x] == 1 \
					and cover.get_pixel(x, y).a < _SOLID
			var colour := image.get_pixel(x, y)
			colour.a = 1.0 if lies else 0.0
			image.set_pixel(x, y, colour)
	return image

func _pixels(picture: StringName) -> Image:
	if not _images.has(picture):
		var image: Image = _image_of.call(picture)
		_images[picture] = image
	return _images[picture]

## Where the light changes the lit window picture `window`, a byte a pixel.
func _mask_of(window: StringName) -> PackedByteArray:
	if not _glass.has(window):
		var lit := _pixels(window)
		var dark := _pixels(CityKit.dark_window_of(window))
		var mask := PackedByteArray()
		mask.resize(lit.get_width() * lit.get_height())
		for y in lit.get_height():
			for x in lit.get_width():
				var a := lit.get_pixel(x, y)
				var b := dark.get_pixel(x, y)
				var apart := maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))
				mask[y * lit.get_width() + x] = int(a.a > 0.0 and apart > 0.02)
		_glass[window] = mask
	return _glass[window]
