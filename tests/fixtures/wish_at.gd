class_name WishAt
extends RefCounted
## What a `CrosswalkWish` says of the crosswalks over the streets of one direction (`runs_up` the screen or across it), for
## the suites that stand her at one and ask of her alone (`CrosswalkWish.crossings()`).

## Whether she wants to cross one of them.
static func wants(wish: CrosswalkWish, runs_up: bool) -> bool:
	return wish.crossings().any(func(one: HerCrossing) -> bool: return one.runs_up() == runs_up and one.wants_to_cross())

## Whether she is on the road at one of them or walks to it.
static func steps_out(wish: CrosswalkWish, runs_up: bool) -> bool:
	return wish.crossings().any(func(one: HerCrossing) -> bool: return one.runs_up() == runs_up and one.steps_out())

## Whether she, at `at`, is level with one of them.
static func is_level(wish: CrosswalkWish, runs_up: bool, at: Vector2) -> bool:
	return wish.crossings().any(func(one: HerCrossing) -> bool:
		var off := one.nearest_to(at) - at
		return one.runs_up() == runs_up and absf(off.y if runs_up else off.x) <= CrosswalkWish.CURB_PAST_THE_PAINT)

## Tells `car` what she means to its way, standing at `at` on `map`'s streets where `wish` has followed her: what the crowd
## tells every car once a tick, for a rig that steps the cars and has no player.
static func tells(car: CrowdAgent, map: WorldMap, wish: CrosswalkWish, at: Vector2) -> void:
	wish.follow(0.0, at, Vector2.ZERO)
	var strategy := car.lane().strategy()
	strategy.be_told_of_her(strategy.way_past(HerOnTheStreet.new(HerGround.new(at), Vector2.ZERO, wish.crossings(),
			Tuning.car_horn_time(map.road_px_at(map.world_to_tile(at))))))

## Tells `car` that nobody is there.
static func tells_of_nobody(car: CrowdAgent) -> void:
	car.lane().strategy().be_told_of_her(WayPastHer.new())
