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
	for widths: float in [1.0, CarStrategy.HORN_WIDTHS]:
		for heading: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
			for ahead: float in [-40.0, -0.5, 0.5, 13.0, 28.3, 28.6, 40.0, 44.1, 44.4, 90.0, 230.0, 350.0]:
				for across: float in [-48.0, -46.8, -46.6, -30.1, -29.9, -23.5, -23.2, -15.1, -14.9, 0.0, 7.0,
						14.9, 15.1, 23.2, 23.5, 29.9, 30.1, 46.6, 46.8, 48.0]:
					var swept := _swept(heading, ahead, across, widths)
					var worked := CarStrike.straight_on_until(heading.x == 0.0, ahead, across, widths)
					asked += 1
					if swept < INF:
						covered += 1
					if (swept == INF) != (worked == INF) or (swept < INF and absf(swept - worked) > STEP + 0.001):
						wrong.append("%s at %.0f times as wide, %.1f ahead and %.1f beside: swept %.2f, worked %.2f"
								% [heading, widths, ahead, across, swept, worked])
					var here := CENTRE + heading * ahead + Vector2(-heading.y, heading.x) * across
					var covers := CarStrike.covers(CENTRE, heading, here, 1.0)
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

## How far a car pointing along `heading` from `CENTRE` drives straight on before its box `widths` times its width
## (`CarStrike.covers()`) first covers somebody `ahead` px in front of it and `across` px beside its line,
## asked every `STEP` px up to `WAY`; `INF` for never.
func _swept(heading: Vector2, ahead: float, across: float, widths: float) -> float:
	var here := CENTRE + heading * ahead + Vector2(-heading.y, heading.x) * across
	var at := 0.0
	while at <= WAY:
		if CarStrike.covers(CENTRE + heading * at, heading, here, widths):
			return at
		at += STEP
	return INF
