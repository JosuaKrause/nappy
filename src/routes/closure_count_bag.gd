class_name ClosureCountBag
extends RefCounted
## **How many streets each day of an act closes, drawn from a bag of count marbles** rather than a
## fixed quota, the way the route events are drawn from a marble bag (`docs/EVENTS.md`). *(golden-newt,
## gentle-owl #1189.)*
##
## **One bag an act.** Its marbles are one count for each day of the act, and its mean is the act's quota
## (`Tuning.CLOSURES_PER_ACT`) exactly: the quota on most days, and where the act is long enough one
## pair of days that trade, one a street fewer and one a street more. So a day can close one street
## fewer or one more than the quota, and an act closes what the quota says it does, whichever seed the
## run has. The bag is shuffled from the city's seed and the act (`hash("closures:seed:act")`), never
## from the day's stream, so a day's count is the same whichever day is planned first and a restart
## draws it again.
##
## **A day with a quota never draws none.** The pair trades down to the quota's one street and not
## below, so act I (quota one) is one street a day and nothing else: a day with no closure at all
## would leave day 1's tutorial walk and the first days' lessons with no street shut. The act's mean
## stays the quota, since a pair that cannot go down does not go up either.

## The count marbles of an act of `days` days whose quota is `quota`, in the order they were laid in
## the bag, before the shuffle: `quota` for every day, but one pair of days (when `days` is three or
## more and the quota two or more) where one day is a street fewer and the other a street more.
static func marbles(quota: int, days: int) -> Array[int]:
	var bag: Array[int] = []
	for i in days:
		bag.append(quota)
	if quota >= 2 and days >= 3:
		bag[0] = quota - 1
		bag[1] = quota + 1
	return bag

## The number of streets the day `day` closes in a city built from `city_seed`, before the
## gatehouse day's share (`ClosurePlanner.closures_wanted()`).
static func count_on(day: int, city_seed: int) -> int:
	var act := Tuning.act_for_day(day)
	var span := Tuning.act_days(act)
	var quota := Tuning.closures_for_day(day)
	var bag := marbles(quota, span.y - span.x + 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("closures:%d:%d" % [city_seed, act])
	for i in range(bag.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var kept := bag[i]
		bag[i] = bag[j]
		bag[j] = kept
	return bag[clampi(day - span.x, 0, bag.size() - 1)]
