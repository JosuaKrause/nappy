class_name GroundRule
extends RefCounted
## **How a length running up the screen counts beside one running across it**, for one run: the one object that holds the
## shares, made once from the run's configuration (`RunConfig.ground_rule()`) and handed out by the map
## (`WorldMap.ground_rule()`). A reader names what its length is of and never reads a share.
##
## - **The share of speeds** (`travel()`): how fast a mover goes up and down the screen beside sideways. She walks by it.
## - **The share of distances** (`reach()`): how far a reach goes up and down the screen beside sideways. The one
##   length held over it is how near she comes to a dog that is quiet until she has seen it (`EventSeenWarning`);
##   every other reach is a circle on the screen.
## - **The pictures' share** (`drawn()`, `Tuning.PICTURES_UP_THE_SCREEN`): what the camera the cars are rendered from
##   shows, which a shape that has to match a picture is seen through. It is no setting.
##
## The first two are settings of the run, each from `LEAST` to 1 (`--up-the-screen <speeds> <distances>`). At 1 a px up
## the screen counts as a px across it.
##
## Never changes once made. Numbers only: no map and nothing that moves.

## The least either setting may be: a little under the 0.423 of its length a stride up the screen shows at in the
## parents' pictures, which are rendered from 25 degrees where the cars' are from 40.
const LEAST := 0.4

var _speeds: float
var _distances: float
var _travel: UnshortenedGround
var _reach: UnshortenedGround
var _drawn: UnshortenedGround
## What the setting said that makes no rule (`read()`), or `""`.
var _refusal := ""

func _init(speeds: float, distances: float) -> void:
	_speeds = speeds
	_distances = distances
	_travel = UnshortenedGround.new(speeds)
	_reach = UnshortenedGround.new(distances)
	_drawn = UnshortenedGround.new(Tuning.PICTURES_UP_THE_SCREEN)

## The rule the game ships.
static func shipped() -> GroundRule:
	return GroundRule.new(Tuning.SPEEDS_UP_THE_SCREEN, Tuning.DISTANCES_UP_THE_SCREEN)

## **The setting that gives the two shares**, by its name, which is the flag's own without its dashes and the page's
## parameter, with how its value is written: the same list `CitySizes.SETTINGS` is for the city's sizes.
const SETTINGS := {
	"up-the-screen": "two numbers from %.1f to 1, the speeds and the distances, as 0.643,1" % LEAST,
}

## **The shipped rule, or the one `asked` names in its place**: `asked` maps a name of `SETTINGS` to the words it was
## given. A value that makes no rule leaves the shipped one and says why (`refusal()`).
static func read(asked: Dictionary) -> GroundRule:
	var rule := shipped()
	for setting: String in SETTINGS:
		if not asked.has(setting):
			continue
		var said: String = asked[setting]
		var shares := said.split(",")
		if shares.size() == 2 and _is_a_share(shares[0]) and _is_a_share(shares[1]):
			rule = GroundRule.new(float(shares[0]), float(shares[1]))
		else:
			rule._refusal = "%s '%s' is not %s" % [setting, said, SETTINGS[setting]]
	return rule

static func _is_a_share(word: String) -> bool:
	return word.is_valid_float() and float(word) >= LEAST and float(word) <= 1.0

## Why the rule asked for is not this one, in one line, or `""` where it is or none was (`read()`).
func refusal() -> String:
	return _refusal

## The ground a mover covers: for a step, and for a length held against a mover's speed and a time.
func travel() -> UnshortenedGround:
	return _travel

## The ground a reach is held over: for how far something is heard, noticed or caught from.
func reach() -> UnshortenedGround:
	return _reach

## The ground the pictures show: for a shape that has to match one, as the arc of a car's turn does.
func drawn() -> UnshortenedGround:
	return _drawn

## Whether `other` has the same two settings.
func same_as(other: GroundRule) -> bool:
	return _speeds == other._speeds and _distances == other._distances

## The two settings as `--up-the-screen` takes them, the speeds and then the distances.
func words() -> String:
	return "%.3f %.3f" % [_speeds, _distances]
