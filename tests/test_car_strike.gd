extends RefCounted
## **A car's strike box, asked along a straight way, and the straight form of it agree**: `CarStrike.straight_on_until()`
## is what a car's way to her is on a straight (`CarStrategy._way_to()`, and the lane a turn lands it on,
## `CarTurn.strikes_after()`), worked out rather than asked, and `CarStrike.hits()` is the box the game strikes with.
## Somebody `ahead` px in front of a car's centre and `across` px beside its line is first covered, as the car drives
## straight on, after the distance the straight form gives, to within the step the box is asked at, and never where it
## gives none. Asked on a grid on both sides of the line, behind the car to past where a horn reaches, and a tenth of
## a px either side of the box's half width and length, on a car pointing each of the four ways and one at a slant.

## How far apart the box is asked along the way, in px: what the two may differ by.
const STEP := 0.25
## How far along a straight way the box is asked, in px: past the furthest the grid stands from the car.
const WAY := 400.0

func run(t: TestRunner) -> void:
	var asked := 0
	var covered := 0
	var wrong: Array[String] = []
	for heading: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP, Vector2(3.0, 4.0) / 5.0]:
		var side := Vector2(-heading.y, heading.x)
		var centre := Vector2(500.0, 300.0)
		for ahead: float in [-40.0, -0.5, 0.5, 13.0, 25.9, 26.1, 40.0, 90.0, 230.0, 350.0]:
			for across: float in [-30.0, -15.0, -14.1, -13.9, -7.0, 0.0, 7.0, 13.9, 14.1, 15.0, 30.0]:
				var here := centre + heading * ahead + side * across
				var swept := INF
				var at := 0.0
				while at <= WAY:
					if CarStrike.hits(centre + heading * at, heading, Tuning.CAR_STRIKE_MIN_SPEED, here):
						swept = at
						break
					at += STEP
				var worked := CarStrike.straight_on_until(ahead, across)
				asked += 1
				if swept < INF:
					covered += 1
				if (swept == INF) != (worked == INF) or (swept < INF and absf(swept - worked) > STEP + 0.001):
					wrong.append("%s, %.1f ahead and %.1f beside: swept %.2f, worked %.2f"
							% [heading, ahead, across, swept, worked])
	t.check(wrong.is_empty(), "the straight form agrees with the box asked along a straight way: %s" % [wrong])
	t.check(covered > 0 and covered < asked, "some places are covered (%d) and some are not, of %d asked"
			% [covered, asked])
