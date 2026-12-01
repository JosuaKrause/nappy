extends SceneTree
func _init() -> void:
	var img := Image.create(20, 20, false, Image.FORMAT_RGBA8)
	img.fill(Color.RED)
	var base := ImageTexture.create_from_image(img)
	var at := AtlasTexture.new()
	at.atlas = base
	at.region = Rect2(4, 4, 10, 10)
	at.margin = Rect2(3, 3, 6, 6)
	var got := at.get_image()
	print("AtlasTexture size ", at.get_size(), " get_image size ", got.get_size() if got != null else Vector2i.ZERO)
	quit()
