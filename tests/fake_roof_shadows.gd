extends RoofShadows
## The roofs' shadows as a suite answers them, handed to a building or to the ground's shadows the way
## the city hands the real ones: each question is answered with the patch the suite set and counted.

## The shade on every roof and on every yard, in the world's coordinates.
var roof_shade := ShadeArea.new()
var yard_shade := ShadeArea.new()
## What lies on the street, whole.
var street_shade := ShadeArea.new()
## How often a roof's shade was asked for, and the street's.
var roofs_asked := 0
var streets_asked := 0

func _init() -> void:
	super(null)

## Overrides RoofShadows.on_roof.
func on_roof(_lot: Rect2i) -> ShadeArea:
	roofs_asked += 1
	return roof_shade

## Overrides RoofShadows.on_yard.
func on_yard(_lot: Rect2i) -> ShadeArea:
	return yard_shade

## Overrides RoofShadows.on_street.
func on_street(tiles: Rect2i) -> ShadeArea:
	streets_asked += 1
	var here: Array[Rect2] = [Rect2(Vector2(tiles.position) * TILE, Vector2(tiles.size) * TILE)]
	return street_shade.within(here)
