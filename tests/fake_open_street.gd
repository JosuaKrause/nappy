class_name FakeOpenStreet
extends OpenStreet
## A stand-in for the asker of whether the street straight on is open to her (`OpenStreet`), handed to `SeenThings` so its
## suite tests the sorting alone: it answers `open` whatever is asked, and keeps what it was asked. A helper, not a suite:
## the runner loads only `test_*.gd`.

## What every ask is answered.
var open := true
## The thing's place and its own box in the last ask, and how many asks there have been.
var last_at := Vector2.ZERO
var last_own := Rect2()
var asks := 0

func _init(is_open := true) -> void:
	super(null, null)
	open = is_open

## Overrides OpenStreet.is_open_through.
func is_open_through(_way: HerWay, at: Vector2, own: Rect2) -> bool:
	asks += 1
	last_at = at
	last_own = own
	return open
