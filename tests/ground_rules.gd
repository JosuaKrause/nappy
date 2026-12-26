class_name GroundRules
extends RefCounted
## **The ground rules a suite plays its case on** (`GroundRule`), and open ground under one. A helper, not a suite: the
## runner loads only `test_*.gd`.

## Both shares at 1, a px up the screen counting as a px across it.
static func plain() -> GroundRule:
	return GroundRule.new(1.0, 1.0)

## Rules whose two shares are the same, and rules whose two are apart, so a reader that asks the wrong one, or
## multiplies by a number of its own, is wrong on one of them. At 0.53 the ground her walk down the screen covers comes
## back from its seen velocity a hair over the walk itself.
static func of_every_kind() -> Array[GroundRule]:
	return [plain(), GroundRule.new(0.643, 0.643), GroundRule.new(0.8, 0.8), GroundRule.new(0.643, 1.0),
			GroundRule.new(1.0, 0.643), GroundRule.new(0.4, 0.9), GroundRule.new(0.53, 1.0)]

## Open ground (`WorldMap.open_ground()`) under `rule`.
static func open_ground(rule: GroundRule) -> WorldMap:
	var map := WorldMap.open_ground()
	map.use_ground_rule(rule)
	return map
