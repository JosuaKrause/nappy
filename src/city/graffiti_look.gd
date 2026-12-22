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
var _shift: float
var _pair: int

func _init(which: Sign, color_pair: int, along: float) -> void:
	_sign = which
	_pair = color_pair
	_shift = along

## Sign `which` in color pair `pair` of `Palette.GRAFFITI_PAIRS` (taken round the four), shifted
## `shift` pixels along the wall, east positive.
static func of(which: Sign, pair: int, shift := 0.0) -> GraffitiLook:
	return GraffitiLook.new(which, posmod(pair, Palette.GRAFFITI_PAIRS.size()), shift)

## Which of the three signs this is.
func which_sign() -> Sign:
	return _sign

## Which of `Palette.GRAFFITI_PAIRS` it is sprayed in.
func pair() -> int:
	return _pair

## How many pixels along the wall the sign is shifted from its cell, east positive.
func shift() -> float:
	return _shift
