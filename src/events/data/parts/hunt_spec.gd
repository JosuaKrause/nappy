class_name HuntSpec
extends RefCounted
## **How a row hunts her once the resistance has heated it past its rung's threshold**: the
## behaviour `EventDef.at_heat()` attaches to its copy, authored on the cold row
## (`EventDef.answers_to_heat()` says which rows have one). One of two shapes, never both:
##
## - **A vehicle that lets men out** (`lets_out()`): once it notices her it stops and lets that many
##   men out on foot, who pursue her (`EventInvestigation`); the vehicle itself never chases. The
##   patrol car on the `PRESSES` rung lets one out, the two vans on the `HUNTS` rung two.
## - **A man who pursues her himself** (`pursuit()`): the roadblock's guard, whose hunting copy takes
##   this `PursuitSpec` at the ladder's own speed and notice.
##
## **It carries its rung**: a row answers to heat exactly when it holds one. `pressing()` is the `PRESSES` rung, the patrol that
## investigates and never hunts; `letting_out()` and `pursuing()` are the `HUNTS` rung. A value: built
## once by a factory, never changed, held by the cold row and by its heated copy alike.
##
## Its numbers are the row's; when it starts and how far off it notices her are the rung's
## (`EventDef.HEAT_INVESTIGATES_LEVEL` and `EventDef.HEAT_INVESTIGATE_WITHIN` for `PRESSES`,
## `EventDef.HEAT_HUNTS_LEVEL` and `EventDef.HEAT_HUNTS_WITHIN` for `HUNTS`).

## Which rung of the resistance's ladder it answers on.
enum Rung {
	## **More of them, and more expensive to stand near, and past a threshold it investigates**: it
	## never ends the day, and the man it lets out costs her when he reaches her rather than
	## ending the day (`PursuitSpec.stop_excitement()`).
	PRESSES,
	## **It stops being a place and starts being a hunter**: the lethal rung, whose catch ends the day.
	HUNTS,
}

var _rung := Rung.HUNTS

## How many men the vehicle lets out once it stops for her, or 0 for a hunt that pursues.
## *(Inbox #669 in coral-lark: "Van stops, men get out" — men, so more than one; two for a van is
## chosen while building, open to overturn.)*
var _lets_out := 0

## How the hunting copy pursues her, or null for a vehicle that lets men out.
var _pursuit: PursuitSpec = null

## **Whether the hunting copy's own catch ends the day**, which the copy takes as its
## `EventDef.lethal()`: the roadblock's guard, a man whose catch is a pursuer's, at a man's reach rather
## than at his band's core. A vehicle that lets men out keeps its cold row's lethality; its men's
## catch is their own row's (`EventCatalogue.man_out_of()`).
var _catch := LethalSpec.none()

## **Whether the men it lets out get out no nearer her than their least gap**
## (`PursuitSpec.least_gap_beside_her()`): the vehicle does not stop for her while a place they may get
## out is nearer her than that, so a man who charges her never gets out too near for her to answer his
## raised hand. Said by the van whose men come for her; the patrol car's catch is a stop and the raid's
## vans stand where they stand.
var _keeps_his_least_gap := false

## **Whether the man it lets out warns by his raised hand alone** (`WarningSpec.by_the_raised_hand_alone()`):
## through the second he stands with his hand up he raises neither the mark over her head nor the doubled
## caret. Said by the unmarked van and the escape van, whose man comes for her or takes a passer-by and must
## give the same warning either way, told apart only by the one he looks at; a setting of its own, so a vehicle given a least gap for its own reasons does
## not silently lose the mark for a lethal man.
var _its_man_warns_by_his_hand_alone := false

## **Whom the men it lets out come after**: a passer-by (`TakeSpec`), or null for a man who comes for her.
## Said by the van's cold copy, whose man's errand is a passer-by and never her day; he asks the crowd through
## `PassersBy` and walks back with nobody only when none is reached. The rung's copy leaves it out and its man comes for her.
var _take: TakeSpec = null

## **What the counter calls the men it lets out**, or "" for men counted under their own row
## (`EventDef.charges_counted_as()`). Said by the unmarked van, whose two kinds of man are counted apart
## for analysis though she cannot tell the vans apart until the man is out.
var _counts_its_men_as := ""

## **Whether a catch by the men it lets out is the vehicle's**: the day is lost to the vehicle's id
## (`EventInstance.loss_cause()`), which selects the vehicle's own line and counts under the vehicle's
## name, where the raid's men are caught under their own.
var _names_its_mens_catch := false

## **How many of the vehicles this hunt is on come for her, as one in this many**: the other vehicles,
## which are the row's cold copy, take a passer-by (`EventDirector` draws which each one is from a bag of
## this many marbles, one of them "for her", refilled when it runs empty: each run of this many drawn
## in turn, the first of the day and the next, holds exactly one that comes for her; a run that
## straddles a refill need not).
## 1 for a hunt that every vehicle keeps. Said by the unmarked van's rung, whose live hunt is the
## taker's below the rung and the one that comes for her from it (`one_in()`); the escape's van is
## the same hunt at one in one.
var _comes_for_her_one_in := 1

## **The patrol rung's hunt**: the vehicle stops for her and lets one man out, whose catch is a stop
## and not the end of the day.
static func pressing() -> HuntSpec:
	var spec := HuntSpec.new()
	spec._rung = Rung.PRESSES
	spec._lets_out = 1
	return spec

## A vehicle's hunt on the lethal rung: it stops for her and lets `men` out, at least one.
static func letting_out(men: int) -> HuntSpec:
	assert(men > 0, "a vehicle's hunt lets at least one man out")
	var spec := HuntSpec.new()
	spec._lets_out = men
	return spec

## A man's hunt on the lethal rung: he pursues her as `chase` says, and his catch, `catches`, ends
## the day.
static func pursuing(chase: PursuitSpec, catches: LethalSpec) -> HuntSpec:
	assert(chase != null, "a man's hunt pursues her as a pursuit says")
	assert(catches.ends_the_day(), "a man's hunt on the lethal rung ends the day")
	var spec := HuntSpec.new()
	spec._pursuit = chase
	spec._catch = catches
	return spec

## The same hunt whose men get out no nearer her than their least gap.
func keeping_his_least_gap() -> HuntSpec:
	var spec := _copy()
	spec._keeps_his_least_gap = true
	return spec

## The same hunt whose man warns by his raised hand alone.
func warning_by_his_raised_hand_alone() -> HuntSpec:
	var spec := _copy()
	spec._its_man_warns_by_his_hand_alone = true
	return spec

## The same hunt whose men take a passer-by as `take` says, instead of coming for her.
func taking_a_passer_by(take: TakeSpec) -> HuntSpec:
	assert(take != null, "a hunt that takes a passer-by says how")
	var spec := _copy()
	spec._take = take
	return spec

## The same hunt whose men are counted under `name` (`EventDef.charges_counted_as()`).
func counting_its_men_as(name: String) -> HuntSpec:
	assert(name != "", "a hunt that counts its men says under what name")
	var spec := _copy()
	spec._counts_its_men_as = name
	return spec

## The same hunt whose men's catch is named as the vehicle's.
func naming_its_mens_catch() -> HuntSpec:
	var spec := _copy()
	spec._names_its_mens_catch = true
	return spec

## The same hunt on one vehicle in `share`, the rest taking the row's cold copy's errand instead.
func one_in(share: int) -> HuntSpec:
	assert(share >= 1, "a hunt is on one vehicle in at least one")
	var spec := _copy()
	spec._comes_for_her_one_in = share
	return spec

## Whether it is the patrol rung's hunt, which investigates and never hunts.
func presses() -> bool:
	return _rung == Rung.PRESSES

## Of how many vehicles one is on this hunt (`one_in()`): 1 when every vehicle is.
func comes_for_her_one_in() -> int:
	return _comes_for_her_one_in

## How many men the vehicle lets out once it stops for her, or 0 for a hunt that pursues.
func lets_out() -> int:
	return _lets_out

## How the hunting copy pursues her, or null for a vehicle that lets men out.
func pursuit() -> PursuitSpec:
	return _pursuit

## Whether the hunting copy's own catch ends the day.
func ends_the_day() -> bool:
	return _catch.ends_the_day()

## The hunting copy's own catch: what its row holds in place of its cold row's, for a hunt that
## ends the day by it (`ends_the_day()`).
func catch() -> LethalSpec:
	return _catch

## Whether the men it lets out get out no nearer her than their least gap.
func keeps_his_least_gap() -> bool:
	return _keeps_his_least_gap

## Whether the man it lets out warns by his raised hand alone.
func warns_by_his_raised_hand_alone() -> bool:
	return _its_man_warns_by_his_hand_alone

## How the men it lets out take a passer-by, or null when they come for her.
func take() -> TakeSpec:
	return _take

## What the counter calls the men it lets out, or "" when it calls them by their row.
func its_men_counted_as() -> String:
	return _counts_its_men_as

## Whether a catch by the men it lets out is the vehicle's.
func names_its_mens_catch() -> bool:
	return _names_its_mens_catch

func _copy() -> HuntSpec:
	var spec := HuntSpec.new()
	spec._rung = _rung
	spec._lets_out = _lets_out
	spec._pursuit = _pursuit
	spec._catch = _catch
	spec._keeps_his_least_gap = _keeps_his_least_gap
	spec._its_man_warns_by_his_hand_alone = _its_man_warns_by_his_hand_alone
	spec._take = _take
	spec._counts_its_men_as = _counts_its_men_as
	spec._names_its_mens_catch = _names_its_mens_catch
	spec._comes_for_her_one_in = _comes_for_her_one_in
	return spec
