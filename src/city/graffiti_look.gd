class_name GraffitiLook
extends RefCounted
## **What one of the resistance's tags looks like where it is sprayed**: which of the three signs,
## the two colors its layers are tinted in, and how far along the wall it is shifted. A value: the
## run's list of places hands one out for each place (`GraffitiPlaces.look()`), and a front draws
## it (`Building.hand_over_graffiti()`).
##
## **It names no picture.** Which region of the page a sign is drawn from is the drawer's to say,
## so the same look serves a wall and, later, a truck, each with its own pictures of the sign. The
## sign is never turned or mirrored: the closed eye upside down and the two birds turned a quarter
## read as other things.

## The three signs of the resistance: the sprout, the two birds and the closed eye.
enum Sign { SPROUT, TWO_BIRDS, CLOSED_EYE }

var _sign: Sign
var _fill: Color
var _outline: Color
var _shift: float

func _init(which: Sign, fill_colour: Color, outline_colour: Color, along: float) -> void:
	_sign = which
	_fill = fill_colour
	_outline = outline_colour
	_shift = along

## Sign `which` in color pair `pair` of `Palette.GRAFFITI_PAIRS` (taken round the four), shifted
## `shift` pixels along the wall, east positive.
static func of(which: Sign, pair: int, shift := 0.0) -> GraffitiLook:
	var colours: Array = Palette.GRAFFITI_PAIRS[posmod(pair, Palette.GRAFFITI_PAIRS.size())]
	var fill_colour: Color = colours[0]
	var outline_colour: Color = colours[1]
	return GraffitiLook.new(which, fill_colour, outline_colour, shift)

## Which of the three signs this is.
func which_sign() -> Sign:
	return _sign

## The color the sign's fill layer is tinted.
func fill() -> Color:
	return _fill

## The color the sign's outline layer, with its mist, is tinted.
func outline() -> Color:
	return _outline

## How many pixels along the wall the sign is shifted from its cell, east positive.
func shift() -> float:
	return _shift
