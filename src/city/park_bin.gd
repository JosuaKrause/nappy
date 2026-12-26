class_name ParkBin
extends RefCounted
## **The trash can of a park**, which is the streets': its picture with little in it, its shadow, and the ground its foot covers.
## Data: it names pictures and loads none.

const PICTURE := &"illustrated/street-fixtures/bin_empty"
const SHADOW := &"illustrated/long-shadows/bin"
## The page its picture is baked on, the street's fixtures'.
const ATLAS := &"street_kit"

## The middle of its foot on its picture and on its shadow, in px from the top left corner.
const GROUND := Vector2(11.0, 26.0)
const SHADOW_GROUND := Vector2(24.0, 5.0)
## The ground its foot covers, from that point.
const FOOT := Rect2(-7.5, -5.0, 15.0, 10.0)
const _CANVAS := Vector2(22.0, 33.0)

## What it is drawn over, from its ground point.
static func drawn() -> Rect2:
	return Rect2(-GROUND, _CANVAS)
