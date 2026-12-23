class_name AskedAgain
extends RefCounted
## **When a place that was refused is asked for again**: once she has walked a tile from where it was refused, since
## standing still she would be answered the same, and `after` seconds after the refusal at the soonest, since the search
## for a place can cost a millisecond and one place in fifty has none for a while. What an owed pursuer (`WarningBoard`),
## a fire with no engine yet (`EventSpawner`) and a badge whose time is up (`PendingWarning`) all wait by.

## How long after a refusal the same is asked again at the soonest, in seconds: the director's own cadence for a
## placement that failed.
const AFTER := 1.0

var _after := AFTER
var _refused_at := Vector2.INF
var _left := 0.0

func _init(after := AFTER) -> void:
	_after = after

## It was asked with her standing at `her`, and there was none.
func refuse(her: Vector2) -> void:
	_refused_at = her
	_left = _after

## Whether it was refused at all yet.
func was_refused() -> bool:
	return _refused_at != Vector2.INF

## Whether it may be asked now, `delta` seconds after this was last asked, with her at `her`: at once where nothing was
## refused yet.
func is_due(delta: float, her: Vector2) -> bool:
	if not was_refused():
		return true
	_left -= delta
	return _left <= 0.0 and _refused_at.distance_to(her) >= Tuning.TILE_SIZE
