class_name SceneData
extends RefCounted
## One street of the game written down by `street_recorder.gd`, with the atlas pages it is drawn from:
## the things in the order the game draws them, and how they move on for the measurement.

class Piece extends RefCounted:
	var page := ""
	var source := Rect2()
	var rect := Rect2()
	var mirrored := false
	var tint := Color.WHITE
	## The row of the ground it stands on.
	var foot := 0.0
	## How its height goes: `up`, `map` (the car's height picture), `box` or `roof` (`wall` rows).
	var rises := "up"
	var wall := 0.0
	## Its pictures over one walk, for what walks; empty for the rest.
	var walk: Array[Rect2] = []

class Thing extends RefCounted:
	var kind := ""
	var row := 0.0
	var pieces: Array[Piece] = []
	var shadow: Piece = null
	var pace := Vector2.ZERO
	## Where it has moved to from where it was written down, and the picture of its walk.
	var at := Vector2.ZERO
	var frame := 0
	var turned_a_picture := false

const FRAMES := 8
## Seconds a walker takes for one picture, and how long it goes one way before it comes back.
const PICTURE_SECONDS := 0.11
const LEG_SECONDS := 1.6

var view := Rect2()
var things: Array[Thing] = []
var shadows: Array[Piece] = []
var pages := {}
var page_images := {}
var ground: Texture2D = null

static func picture(file: String) -> Image:
	var image := Image.new()
	image.load_png_from_buffer(FileAccess.get_file_as_bytes(file))
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	return image

## Reads `name`; with `one_page` every page is laid on one picture, so that nothing switches textures.
func _init(name: String, one_page: bool) -> void:
	var read: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.street.json" % name))
	view = _rect(read["view"])
	view.position = Vector2(_off_the_edge(view.position.x), _off_the_edge(view.position.y))
	var regions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/regions.json"))
	var name_at := {}
	var at_name: Dictionary = regions["regions"]
	for key: String in at_name:
		var entry: Dictionary = at_name[key]
		name_at["%s %s" % [entry["group"], _rect(entry["rect"])]] = key
	for written: Dictionary in read["things"]:
		things.append(_thing(written, name_at, at_name))
	for written: Dictionary in read["shadows"]:
		written["page"] = "shadows"
		written["foot"] = 0.0
		written["rises"] = "up"
		written["tint"] = Color(0.0, 0.0, 0.0, 0.28).to_html()
		_hand_over(_piece(written))
	var used := {"shadows": true}
	for thing in things:
		for piece in thing.pieces:
			used[piece.page] = true
	for page: String in used:
		page_images[page] = picture("res://data/%s.bin" % page)
	page_images["heights"] = _heights(at_name)
	if one_page:
		_lay_on_one_page()
	for page: String in page_images:
		pages[page] = ImageTexture.create_from_image(page_images[page] as Image)
	if FileAccess.file_exists("res://data/%s.ground.bin" % name):
		ground = ImageTexture.create_from_image(picture("res://data/%s.ground.bin" % name))

## A camera whose pixels lie on the very edge between two of a picture's, to less than the graphics card
## tells apart, shows either of the two as the card rounds; no way is at fault, so it moves off the edge.
func _off_the_edge(at: float) -> float:
	return at + 0.01 if absf(fposmod(at + 0.125, 0.25) - 0.125) < 0.005 else at

func _rect(four: Array) -> Rect2:
	return Rect2(float(four[0]), float(four[1]), float(four[2]), float(four[3]))

func _piece(written: Dictionary) -> Piece:
	var piece := Piece.new()
	piece.page = written["page"]
	piece.source = _rect(written["source"])
	piece.rect = _rect(written["rect"])
	piece.foot = written["foot"]
	piece.rises = written["rises"]
	piece.wall = written.get("wall", 0.0)
	piece.mirrored = written.get("mirrored", false)
	piece.tint = Color.html(str(written.get("tint", "ffffffff")))
	return piece

func _thing(written: Dictionary, name_at: Dictionary, at_name: Dictionary) -> Thing:
	var thing := Thing.new()
	thing.kind = written["kind"]
	thing.row = written["row"]
	for line: Dictionary in written["cards"]:
		var piece := _piece(line)
		var name := str(name_at.get("%s %s" % [piece.page, piece.source], ""))
		if thing.kind == "walker" and name.get_slice("_", name.get_slice_count("_") - 1).is_valid_int():
			var stem := name.substr(0, name.rfind("_") + 1)
			for frame in FRAMES:
				var entry: Dictionary = at_name[stem + str(frame)]
				piece.walk.append(_rect(entry["rect"]))
		if thing.kind in ["walker", "car"] and thing.pieces.is_empty():
			thing.pace = _pace(name, piece.mirrored) * (60.0 if thing.kind == "walker" else 140.0)
		thing.pieces.append(piece)
	return thing

func _pace(name: String, mirrored: bool) -> Vector2:
	var way := Vector2.ZERO
	if "side" in name or "diagonal" in name:
		way.x = -1.0 if mirrored else 1.0
	if "front" in name:
		way.y = 1.0
	elif "back" in name:
		way.y = -1.0
	return way.normalized()

## Gives a walker its own shadow, which then goes with it; the rest lie where they are.
func _hand_over(shadow: Piece) -> void:
	var feet := shadow.rect.position + Vector2(26.0, 7.0)
	for thing in things:
		if thing.kind == "walker" and thing.shadow == null and not thing.pieces.is_empty() \
				and absf(thing.pieces[0].rect.get_center().x - feet.x) < 0.1 and absf(thing.row - feet.y) < 0.1:
			thing.shadow = shadow
			return
	shadows.append(shadow)

## The height pictures of the car laid out as the crowd's page is, so that a car's picture and its
## heights are read at the same place: the height in red, the car's own cover in alpha.
func _heights(at_name: Dictionary) -> Image:
	var crowd := picture("res://data/crowd.bin")
	var page := Image.create_empty(crowd.get_width(), crowd.get_height(), false, Image.FORMAT_RGBA8)
	for view_name: String in ["side", "front", "back", "front_diagonal", "back_diagonal"]:
		var high := picture("res://data/car_%s_height.bin" % view_name)
		var spots: Array[Vector2i] = []
		for layer: String in ["body", "trim", "wheels"]:
			var entry: Dictionary = at_name["crowd/car_%s_%s" % [view_name, layer]]
			spots.append(Vector2i(_rect(entry["rect"]).position))
		for y in high.get_height():
			for x in high.get_width():
				var clear := 1.0
				for spot in spots:
					clear *= 1.0 - crowd.get_pixelv(spot + Vector2i(x, y)).a
				for spot in spots:
					page.set_pixelv(spot + Vector2i(x, y), Color(high.get_pixel(x, y).r, 0.0, 0.0, 1.0 - clear))
	return page

const SHEET := 2048

func _lay_on_one_page() -> void:
	var sheet := Image.create_empty(SHEET, SHEET, false, Image.FORMAT_RGBA8)
	var high := Image.create_empty(SHEET, SHEET, false, Image.FORMAT_RGBA8)
	var at := Vector2i.ZERO
	var shelf := 0
	var moved := {}
	var names := page_images.keys()
	names.erase("heights")
	names.sort_custom(func(a: String, b: String) -> bool:
		return (page_images[a] as Image).get_height() > (page_images[b] as Image).get_height())
	for page: String in names:
		var image: Image = page_images[page]
		if at.x + image.get_width() > SHEET:
			at = Vector2i(0, at.y + shelf)
			shelf = 0
		shelf = maxi(shelf, image.get_height())
		if at.y + image.get_height() > SHEET:
			push_error("the pages do not fit on one")
		sheet.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), at)
		if page == "crowd":
			high.blit_rect(page_images["heights"] as Image, Rect2i(Vector2i.ZERO, image.get_size()), at)
		moved[page] = Vector2(at)
		at.x += image.get_width()
	var pieces: Array[Piece] = shadows.duplicate()
	for thing in things:
		pieces.append_array(thing.pieces)
		if thing.shadow != null:
			pieces.append(thing.shadow)
	for piece in pieces:
		var by: Vector2 = moved[piece.page]
		piece.source.position += by
		for i in piece.walk.size():
			piece.walk[i].position += by
		piece.page = "one"
	page_images = {"one": sheet, "heights": high}

## Moves the street to `seconds` after it was written down.
func go_to(seconds: float) -> void:
	var leg := fposmod(seconds, LEG_SECONDS * 2.0)
	var gone := leg if leg < LEG_SECONDS else LEG_SECONDS * 2.0 - leg
	var frame := int(seconds / PICTURE_SECONDS) % FRAMES
	for thing in things:
		if thing.pace == Vector2.ZERO:
			continue
		thing.at = thing.pace * gone
		thing.turned_a_picture = false
		if not thing.pieces[0].walk.is_empty() and thing.frame != frame and seconds > 0.0:
			thing.frame = frame
			thing.turned_a_picture = true
			for piece in thing.pieces:
				piece.source = piece.walk[frame]
