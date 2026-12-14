extends Node2D
## Tints what falls from the roofs onto the street, for `roof_shadow_cases.gd`'s marked stills: drawn
## over everything, so that the part lying in a building's own shadow or under a building is seen.

const MARK := Color(1.0, 0.1, 0.1, 0.45)

var _fallen: ShadeArea

func _init(city: City) -> void:
	var shadows: RoofShadows = city.get("_roof_shadows")
	_fallen = shadows.on_street(Rect2i(Vector2i.ZERO, city.map().size_in_tiles()))
	z_index = RenderingServer.CANVAS_ITEM_Z_MAX

func _draw() -> void:
	var corners := _fallen.triangles()
	for i in range(0, corners.size(), 3):
		draw_colored_polygon(corners.slice(i, i + 3), MARK)
