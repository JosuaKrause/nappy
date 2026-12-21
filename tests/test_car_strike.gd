extends RefCounted
## **A car's box, asked along a straight way, and the straight form of it agree**: `CarStrike.straight_on_until()` is
## what a car's way to her is on a straight (`CarStrategy._way_to()`, and the lane a turn lands it on,
## `CarTurn.covered_after()`), worked out rather than asked, and `CarStrike.covers()` is the box, at the strike's half
## width the box the game strikes with (`CarStrike.hits()`) and at the horn's band the one it sounds its horn by.
## Somebody `ahead` px in front of a car's centre and `across` px beside its line is first covered, as the car drives
## straight on, after the distance the straight form gives, to within the step the box is asked at, and never where it
## gives none. Asked on a grid on both sides of the line, behind the car to past where a horn reaches, and a tenth of
## a px either side of each box's half width and of its length, on a car pointing each of the four ways and one at a
## slant. And the strike's box is the one `hits()` strikes with, at a speed that can strike and none below it.

## How far apart the box is asked along the way, in px: what the two may differ by.
const STEP := 0.25
## How far along a straight way the box is asked, in px: past the furthest the grid stands from the car.
const WAY := 400.0

func run(t: TestRunner) -> void:
	var asked := 0
	var covered := 0
	var wrong: Array[String] = []
	var unlike: Array[String] = []
	for half_width: float in [Tuning.CAR_STRIKE_HALF_WIDTH, CarStrategy.HORN_HALF_WIDTH]:
		for heading: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP, Vector2(3.0, 4.0) / 5.0]:
			for ahead: float in [-40.0, -0.5, 0.5, 13.0, 25.9, 26.1, 40.0, 90.0, 230.0, 350.0]:
				for across: float in [-30.0, -28.1, -27.9, -15.0, -14.1, -13.9, -7.0, 0.0, 7.0, 13.9, 14.1, 15.0, 27.9,
						28.1, 30.0]:
					var swept := _swept(heading, ahead, across, half_width)
					var worked := CarStrike.straight_on_until(ahead, across, half_width)
					asked += 1
					if swept < INF:
						covered += 1
					if (swept == INF) != (worked == INF) or (swept < INF and absf(swept - worked) > STEP + 0.001):
						wrong.append("%s at %.0fpx wide, %.1f ahead and %.1f beside: swept %.2f, worked %.2f"
								% [heading, half_width, ahead, across, swept, worked])
					var here := CENTRE + heading * ahead + Vector2(-heading.y, heading.x) * across
					var covers := CarStrike.covers(CENTRE, heading, here, Tuning.CAR_STRIKE_HALF_WIDTH)
					if CarStrike.hits(CENTRE, heading, Tuning.CAR_STRIKE_MIN_SPEED, here) != covers \
							or CarStrike.hits(CENTRE, heading, Tuning.CAR_STRIKE_MIN_SPEED - 0.1, here):
						unlike.append("%s, %.1f ahead and %.1f beside" % [heading, ahead, across])
	t.check(wrong.is_empty(), "the straight form agrees with the box asked along a straight way: %s" % [wrong])
	t.check(covered > 0 and covered < asked, "some places are covered (%d) and some are not, of %d asked"
			% [covered, asked])
	t.check(unlike.is_empty(), "the strike is the strike's box at a speed that can strike, and nothing below: %s"
			% [unlike])

## Where the car stands, in px: anywhere, since the box goes with it.
const CENTRE := Vector2(500.0, 300.0)

## How far a car pointing along `heading` from `CENTRE` drives straight on before its box `half_width` either side
## of its line (`CarStrike.covers()`) first covers somebody `ahead` px in front of it and `across` px beside its line,
## asked every `STEP` px up to `WAY`; `INF` for never.
func _swept(heading: Vector2, ahead: float, across: float, half_width: float) -> float:
	var here := CENTRE + heading * ahead + Vector2(-heading.y, heading.x) * across
	var at := 0.0
	while at <= WAY:
		if CarStrike.covers(CENTRE + heading * at, heading, here, half_width):
			return at
		at += STEP
	return INF
