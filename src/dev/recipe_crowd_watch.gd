class_name RecipeCrowdWatch
extends RefCounted
## One `crowd` observation of a scene recipe, watched over the whole play: the scene plays among a
## living crowd if the walkers it asks for move in the picture at once on some tick, and the cars it
## asks for do on some tick. Which tick that is does not matter, and the walkers' need not be the
## cars', since where the camera, her pace or a car's wait puts somebody at any one moment is not
## what the scene holds. The runtime counts who moves in the picture each tick (`see()`); this keeps
## what it needs to answer at the end, and to say how many were met and when.

var _ticks := 0
var _walkers: Tally
var _cars: Tally

func _init(walkers: int, cars: int) -> void:
	_walkers = Tally.new("walker", walkers)
	_cars = Tally.new("car", cars)

## How many walkers and cars move in the picture on physics tick `tick`.
func see(tick: int, walkers: int, cars: int) -> void:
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
			"said": "over %d ticks, %s; %s" % [_ticks, _walkers.said(), _cars.said()]}

## The walkers or the cars of a watch.
class Tally:
	var _noun: String
	var _asked: int
	var _ticks := 0
	var _first_tick := -1
	var _most := 0
	var _most_tick := -1

	func _init(noun: String, asked: int) -> void:
		_noun = noun
		_asked = asked

	func see(tick: int, count: int) -> void:
		if count > _most:
			_most = count
			_most_tick = tick
		if _asked > 0 and count >= _asked:
			_ticks += 1
			if _first_tick < 0:
				_first_tick = tick

	func met() -> bool:
		return _asked == 0 or _first_tick >= 0

	## `asked`; `ticks`, on how many the asked number moved at once, and `first_tick` of them (-1
	## for none); `most` on one tick, and the first tick of that most (-1 for none).
	func record() -> Dictionary:
		return {"asked": _asked, "ticks": _ticks, "first_tick": _first_tick, "most": _most,
				"most_tick": _most_tick}

	func said() -> String:
		var most := "the most at once %s" % ("none" if _most == 0
				else "%d (tick %d)" % [_most, _most_tick])
		if _asked == 0:
			return "%ss: none asked, %s" % [_noun, most]
		var wanted := "%d %s%s asked" % [_asked, _noun, "" if _asked == 1 else "s"]
		if _first_tick < 0:
			return "%s and never that many, %s" % [wanted, most]
		return "%s and met on %d ticks, first at tick %d, %s" % [wanted, _ticks, _first_tick, most]
