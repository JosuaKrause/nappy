extends RefCounted
## What the engine traces of every picture that stands on a roof, and the shadow each throws: `outlines.txt`. A line
## `outline` is a picture, how large it is, and each outline as whole numbers from the picture's upper left corner, which is
## the form the bake gives them in; a line `thrown` is a picture, its scale, a duct's links (-1 for all else) and the
## outlines of its shadow about its foot.

const LINKS := 16


func record(folder: String, _is_large: bool, _root: Node) -> void:
	var library := AtlasLibrary.new()
	library.acquire(&"buildings")
	var silhouettes := RoofSilhouettes.new(library, Building.CASTS_ITS_OUTLINE)
	silhouettes._trace_all()
	var lines: PackedStringArray = []
	for picture in Building.CASTS_ITS_OUTLINE:
		var size := AtlasTable.baked().region_rect(picture).size
		var foot := Vector2(size.x * 0.5, size.y)
		var outlines: PackedStringArray = []
		for outline: PackedVector2Array in silhouettes._outlines[picture]:
			var numbers: PackedStringArray = []
			for at in outline:
				numbers.append(str(int(at.x + foot.x)))
				numbers.append(str(int(at.y + foot.y)))
			outlines.append(",".join(numbers))
		lines.append("outline %s %d,%d %s" % [picture, size.x, size.y, ";".join(outlines)])
	for picture in Building.CASTS_ITS_OUTLINE:
		lines.append(_thrown(picture, Building._roof_equipment_scale(picture), -1, silhouettes))
	for links in LINKS:
		lines.append(_thrown(Building.DUCT_RUN, 1.0, links, silhouettes))
	var file := FileAccess.open(folder.path_join("outlines.txt"), FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()


func _thrown(picture: StringName, scale: float, links: int, silhouettes: RoofSilhouettes) -> String:
	var pieces: PackedStringArray = []
	for piece in silhouettes.shadow_of(picture, scale, links)._pieces:
		pieces.append(piece.to_byte_array().hex_encode())
	return "thrown %s %s %d %s" % [picture, PackedFloat64Array([scale]).to_byte_array().hex_encode(), links,
			";".join(pieces)]
