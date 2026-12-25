class_name DogLook
extends EventLook
## What the three rows with a dog share: when the dog barks, and that a dog on its way is drawn anew in every frame.
## Each has a look of its own, since each does something else with its dog: one is walked (`DogWalkerLook`), one runs
## loose (`LooseDogLook`), and one waits for her and comes at her (`ChargingDogLook`).

## **The dog barks when its noise is loudest**: its mouth is open while the field's beat is between these two shares
## of its peak, which it passes on the way up and again on the way down, so it barks twice in short order around the
## top of every beat. Quiet, as in its warning or while it comes quietly, it does not bark.
const BARKS_FROM := 0.89
const BARKS_UP_TO := 0.978

## Whether its mouth is open for a bark now.
func _barks() -> bool:
	var share := _share_of_its_peak_now()
	return share >= BARKS_FROM and share < BARKS_UP_TO

## Overrides EventLook._picture_never_settles.
func _picture_never_settles() -> bool:
	return event.gait_is_moving() or super()
