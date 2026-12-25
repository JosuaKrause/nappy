class_name RecipeCrowdWatch
extends RefCounted
## One `crowd` observation of a scene recipe, watched over the whole play: the scene plays among a
## living crowd if the walkers it asks for move in the picture at once on some tick, and the cars it
## asks for do on some tick. Which tick that is does not matter, and the walkers' need not be the
## cars', since where the camera, her pace or a car's wait puts somebody at any one moment is not
## what the scene holds. The runtime counts the crowd each tick (`Seen`, handed to `see()`); this
## keeps what it needs to answer at the end, to say how many were met and when, and, where nobody
## moved in the picture, whether the crowd held nobody, never came into it or stood there.

var _ticks := 0
var _walkers: Tally
var _cars: Tally

func _init(walkers: int, cars: int) -> void:
	_walkers = Tally.new("walker", walkers)
	_cars = Tally.new("car", cars)

## The crowd's walkers and cars on physics tick `tick`.
func see(tick: int, walkers: Seen, cars: Seen) -> void:
	_ticks += 1
	_walkers.see(tick, walkers)
	_cars.see(tick, cars)

## Whether each kind asked for has moved in the picture in its asked number at once.
func met() -> bool:
	return _walkers.met() and _cars.met()

## What the manifest keeps of the watch: how many ticks were watched, what was met of each kind
## (`Tally.record()`), and all of it in one sentence.
func record() -> Dictionary:
	return {"ticks_watched": _ticks, "walkers": _walkers.record(), "cars": _cars.record(),
			"said": "over %s, %s; %s" % [_counted(_ticks, "tick"), _walkers.said(), _cars.said()]}

static func _counted(count: int, of: String) -> String:
	return "%d %s%s" % [count, of, "" if count == 1 else "s"]

## One kind of the crowd on one tick, counted a body at a time (`add()`).
class Seen:
	var _held := 0
	var _shown := 0
	var _moving := 0

	## One body of the kind, in the picture or not, moving or standing.
	func add(in_picture: bool, moving: bool) -> void:
		_held += 1
		if in_picture:
			_shown += 1
			if moving:
				_moving += 1

	## How many the crowd holds.
	func held() -> int:
		return _held

	## How many of them are in the picture.
	func shown() -> int:
		return _shown

	## How many of those in the picture move.
	func moving() -> int:
		return _moving

## The walkers or the cars of a watch.
class Tally:
	var _noun: String
	var _asked: int
	var _ticks := 0
	var _first_tick := -1
	var _most := 0
	var _most_tick := -1
	var _most_held := 0
	var _most_shown := 0

	func _init(noun: String, asked: int) -> void:
		_noun = noun
		_asked = asked

	func see(tick: int, seen: Seen) -> void:
		_most_held = maxi(_most_held, seen.held())
		_most_shown = maxi(_most_shown, seen.shown())
		var count := seen.moving()
		if count > _most:
			_most = count
			_most_tick = tick
		if _asked > 0 and count >= _asked:
			_ticks += 1
			if _first_tick < 0:
				_first_tick = tick

	func met() -> bool:
		return _asked == 0 or _first_tick >= 0

	## `asked`; `ticks`, on how many the asked number moved in the picture at once, and `first_tick`
	## of them (-1 for none); `most` moving there on one tick, and the first tick of that most (-1
	## for none); `held`, the most the crowd held on one tick, and `shown`, the most in the picture
	## on one, moving or not.
	func record() -> Dictionary:
		return {"asked": _asked, "ticks": _ticks, "first_tick": _first_tick, "most": _most,
				"most_tick": _most_tick, "held": _most_held, "shown": _most_shown}

	func said() -> String:
		var most := "the most at once %s" % ("none" if _most == 0
				else "%d (tick %d)" % [_most, _most_tick])
		if _asked == 0:
			return "%ss: none asked, %s" % [_noun, most]
		var wanted := "%s asked" % RecipeCrowdWatch._counted(_asked, _noun)
		if _first_tick >= 0:
			return "%s and met on %s, first at tick %d, %s" % [
					wanted, RecipeCrowdWatch._counted(_ticks, "tick"), _first_tick, most]
		if _most_held == 0:
			return "%s and the crowd held none" % wanted
		if _most_shown == 0:
			return "%s and none of the crowd's %d ever came into the picture" % [wanted, _most_held]
		if _most == 0:
			return "%s and none in the picture ever moved, up to %d standing there" % [
					wanted, _most_shown]
		return "%s and never that many, %s" % [wanted, most]
