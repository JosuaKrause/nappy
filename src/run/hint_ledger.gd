class_name HintLedger
extends RunSubState
## How many times each thought-bubble hint has shown this run (`HintWatch`): the count that
## makes a bubble appear only a few times per lesson (`Tuning.HINT_SHOWS_PER_LESSON`) and never
## again. **A lost attempt gives its shows back**, so a day replayed is taught again the way the
## day-3 run lesson is (`HUD._teach_the_day()`), unless the lesson says its show stays counted
## (`record_show()`, `HintWatcher.stays_through_a_lost_day()`). Saved under a key of its own, so a save written
## before the bubbles loads with none shown.

const SAVE_KEY := "hints"

## Shows by hint id (`HintKind.id_of()`).
var _shown := {}
var _dawn_shown := {}

## Overrides RunSubState.slot.
func slot() -> Slot:
	return Slot.NESTED

## Overrides RunSubState.save_key.
func save_key() -> String:
	return SAVE_KEY

## How many times `hint` has shown this run.
func _shows_of(hint: StringName) -> int:
	return int(_shown.get(hint, 0))

## How many more times `hint` may show, `limit` being the most shows its lesson gets.
func shows_left(hint: StringName, limit: int) -> int:
	return maxi(limit - _shows_of(hint), 0)

## Whether `hint` may show once more, `limit` being the most shows its lesson gets.
func has_shows_left(hint: StringName, limit: int) -> bool:
	return shows_left(hint, limit) > 0

## What has been shown under ids that start with `hint/` (a thing's row or a case), by the part after the slash.
func shown_under(hint: StringName) -> Dictionary[StringName, int]:
	var found: Dictionary[StringName, int] = {}
	var prefix := "%s/" % hint
	for id: StringName in _shown:
		if String(id).begins_with(prefix) and _shows_of(id) > 0:
			found[StringName(String(id).trim_prefix(prefix))] = _shows_of(id)
	return found

## Counts one show of `hint` and answers how many it has had now. A show of a lesson that
## `stays_through_a_lost_day` is counted in the dawn's photograph too, so that no lost attempt gives it
## back; it is a show she has seen, and is never refunded.
func record_show(hint: StringName, stays_through_a_lost_day := false) -> int:
	_shown[hint] = _shows_of(hint) + 1
	if stays_through_a_lost_day:
		_dawn_shown[hint] = int(_dawn_shown.get(hint, 0)) + 1
	return _shows_of(hint)

## Gives back one show of `hint`, never below none: a bubble taken down before she could see it.
func refund_show(hint: StringName) -> void:
	_shown[hint] = maxi(_shows_of(hint) - 1, 0)

## Overrides RunSubState.reset.
func reset() -> void:
	_shown = {}
	_dawn_shown = {}

## Overrides RunSubState.photograph.
func photograph() -> void:
	_dawn_shown = _shown.duplicate()

## Overrides RunSubState.give_back.
func give_back() -> void:
	_shown = _dawn_shown.duplicate()

## Overrides RunSubState.to_data.
func to_data() -> Dictionary:
	return {"shown": _as_data(_shown), "dawn_shown": _as_data(_dawn_shown)}

## Overrides RunSubState.restore.
func restore(data: Dictionary) -> void:
	_shown = _from_data(data.get("shown", {}))
	_dawn_shown = _from_data(data.get("dawn_shown", {}))

static func _as_data(counts: Dictionary) -> Dictionary:
	var data := {}
	for hint: StringName in counts:
		data[String(hint)] = int(counts[hint])
	return data

static func _from_data(raw: Dictionary) -> Dictionary:
	var counts := {}
	for key: String in raw:
		counts[StringName(key)] = int(raw[key])
	return counts
