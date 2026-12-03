class_name HintPicture
extends RefCounted
## **What a thought bubble shows**: a picture made of layers, back to front, each a texture and the
## rectangle it fills in the picture's own pixels, and the picture's whole size. A value, built layer
## by layer (`with_layer()`) by whoever knows which in-game picture a hint is (`HintPictures`) and
## read by whoever lays it (`ThoughtBubble`), which scales the whole into the bubble's paper.

var _textures: Array[Texture2D] = []
var _rects: Array[Rect2] = []
var _tints: Array[Color] = []
var _size := Vector2.ZERO

## A picture `size` large, with no layer yet.
func _init(size: Vector2) -> void:
	_size = size

## Puts `texture` over the layers so far, the whole of it filling `rect` of the picture, in `tint`
## (white leaves the texture's own colours: the colour the street draws a crowd body in is its tint).
## Answers the picture, so the layers read in the order they are laid.
func with_layer(texture: Texture2D, rect: Rect2, tint := Color.WHITE) -> HintPicture:
	_textures.append(texture)
	_rects.append(rect)
	_tints.append(tint)
	return self

## How many layers the picture has.
func layer_count() -> int:
	return _textures.size()

## The texture of layer `index`, counted from the back.
func texture(index: int) -> Texture2D:
	return _textures[index]

## The rectangle layer `index` fills, in the picture's own pixels.
func rect(index: int) -> Rect2:
	return _rects[index]

## The colour layer `index` is laid in.
func tint(index: int) -> Color:
	return _tints[index]

## The picture's whole size, in its own pixels.
func size() -> Vector2:
	return _size
