extends RefCounted
## How much hue a picture of the art holds, for a check that a light with no power shows no red, amber or green. A
## helper, not a suite: the runner loads only `test_*.gd`.

## **The most a solid pixel's channels may differ in a picture of a light with no power**, in levels of 255: its paint,
## the pale rim of a traffic light's plate and the button's box included, stays under it, and the glass of a lamp that is
## off, near black, is far under it. A dim red, amber or green glass is over it.
const UNLIT := 24

## The most the red, green and blue of one solid pixel (alpha over half) of `art/<picture>.png` differ, in levels of 255.
static func most(picture: StringName) -> int:
	var image := Image.load_from_file(ProjectSettings.globalize_path("res://art/%s.png" % picture))
	var found := 0
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x, y)
			if pixel.a > 0.5:
				var high := maxf(pixel.r, maxf(pixel.g, pixel.b))
				var low := minf(pixel.r, minf(pixel.g, pixel.b))
				found = maxi(found, roundi((high - low) * 255.0))
	return found
