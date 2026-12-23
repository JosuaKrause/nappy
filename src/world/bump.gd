class_name Bump
extends RefCounted
## **The geometry of a bump**: when she and somebody who walks are in contact, and which way the two
## are moved apart. One rule for everybody who walks, the crowd's walkers (`Crowd`) and the figures of
## the events (`EventBump`); how hard, how loud and who moves how far stay with whoever asks.

## **How far the two overlap**, in px, `distance` apart: 0 where there is no contact. A contact begins
## within `reach` and lasts, once it has begun (`touched`), until the two are `Tuning.BUMP_CLEAR_RADIUS`
## apart, so a pair just moved apart is not on the threshold of the next contact.
static func overlap(distance: float, touched: bool, reach: float) -> float:
	if distance >= Tuning.BUMP_CLEAR_RADIUS or (distance >= reach and not touched):
		return 0.0
	return Tuning.BUMP_CLEAR_RADIUS - distance

## **Which way somebody who heads along `heading` is moved**, a unit vector, standing `away` from her:
## straight away from her, or to the side of his way where that is along it, since somebody pushed
## down his own line is ploughed ahead of her and never gets out of the way.
static func direction(away: Vector2, heading: Vector2) -> Vector2:
	var out := away.normalized() if away.length() > 0.01 else Vector2.RIGHT
	if absf(out.dot(heading)) <= 0.5:
		return out
	var side := Vector2(-heading.y, heading.x)
	return side if side.dot(away) >= 0.0 else -side

## **How much of a startle is left**, from 1 as it begins down to 0 in a straight line, `seconds` before the end
## of one that lasts `lasts`.
static func startle_left(seconds: float, lasts: float) -> float:
	return clampf(seconds / lasts, 0.0, 1.0)
