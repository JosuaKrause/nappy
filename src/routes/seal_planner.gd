class_name SealPlanner
extends RefCounted
## Seals the streets off the day's route tree — every one of them before the gatehouse day, a share
## of them from it — and, through the same `plan_day()`, every street off the escape city's two
## chains (`DaySpec`'s seal settings, `RouteSource` for the walk either way).
##
## The design is `docs/DECISIONS.md`, "Nothing off the path". The corridor
## (`RouteTree.for_day`) is the day's only free way through; everything else in the lattice is
## closed, not merely dearer. This is where "closed" becomes an actual placement rather than a
## sentence.
##
## **A seal is a fact about where she may walk, so it is planned beside `ClosurePlanner`** — the
## other pass that decides what a day's streets do — **and counted apart from the catalogue's
## events**, whose bags exist to decide variety rather than to price the city's walls. It is
## hooked in at `EventManager.start_day`, after `EventScheduler.build_day` has drawn the day's
## locations, so the two never compete for ground.
##
## **Two strengths.** A **hard** seal stands several bodies across the whole street width —
## sidewalk, road and sidewalk — so nothing gets past it at all. A **soft** seal takes both
## pavements and leaves the carriageway open: "since a street is sidewalk|road|sidewalk, the road
## is always still there, so it costs time and exposure, never the day" (`construction`'s own
## docstring). Both read as *closed*; only the price differs.
##
## **The candidates are data, and the placement is generic over them.** *(2026-09-03: "code should
## be that updating the list of candidates is enough and no other code changes need to happen to go
## to 8 seal pictures".)* A `Candidate` names what to place, whether it seals hard or soft, the
## first day it may, and at most whether it is made for pedestrian streets only, and nothing else
## about *where* — `plan_day` works out every site from the street lattice and the day's tree, the
## same way for any def a candidate names.
##
## **The list carries nine distinct seal pictures** (`docs/DECISIONS.md`, "Eight seal pictures", and
## the works fence beside them),
## so no single barrier is the city's signature. `barricade_seal` uses the catalogue's own
## furniture; `construction_pair`, `cafe_pair`, `market_pair` and `delivery_pair` provide the
## supporting soft-furniture variants. `fallen_tree_seal`, `car_accident_seal`,
## `skip_scaffolding_pair`, `burst_main_seal`, `works_fence_seal`, `moving_van_pair`,
## `burnt_out_car_seal` and `collapsed_frontage_seal` are dedicated seal drawings, each backed by its own `SCRIPTED`,
## `scripted_day = 0`, `intensity = 0.0` row in `EventCatalogue` — see the class doc there, "seal
## pictures". `homeless_yeller` is excluded because it carries no `obstructs_within()`, so it
## obstructs nothing and a pavement with only that on it is not sealed, soft or otherwise.
##
## **A sealed street's def is never the catalogue's own row.** `sealed_variant` copies it and
## strips `aftermath`: the catalogue's `barricade` leaves a permanent scar and moves a block's arc
## (`EventSpawner._mark_the_block`) because *that* barricade is the aftermath of something that
## happened. A seal is a fact about *today's* tree — tomorrow's may run straight down this same
## street — so a seal that scarred the city would seal it for the rest of the run, which is a
## closure no `RouteTree` decided on. The same copy also disables `EventInstance`'s
## pavement auto-centring for the hard band, which places its own bodies precisely; see
## `_hard_positions`.
##
## **A seal never stands in a street tree, and a felled one only stands where a tree stood.**
## `plan_day` puts a seal on the off-tree streets it seals whether or not `EventScheduler` would have
## offered that tile, so the scheduler's own refusal of a tree's ground cannot cover it — the
## refusal is applied here instead, at `_seal_along_tile`, which is the one place a seal's site is
## chosen. An ordinary seal steps along the street to the nearest tile whose cross-section is
## clear of pits; `fallen_tree_seal` does the opposite and stands **on** a pit, which it empties
## for the day, and it is offered only on a street `StreetTrees` actually planted (see
## `FALLEN_TREE_SEAL_ID`).
##
## **On a pedestrian street, only a seal that closes it.** A precinct is paved frontage to
## frontage with no carriageway, so a soft seal's open middle, or a crash's walkable pavements,
## would be a hole walkers walk through and she risks nothing in. A precinct is offered only the
## hard seals solid all across (`_closes_a_precinct()`), and a seal there spans it wall to wall.
##
## **The doorstep is exempt.** `ClosurePlanner.home_street(map)` is never sealed, for the same
## reason it is never closed: the home is a notch with one exit, so sealing it seals her in.
##
## **On the days she walks a tutorial route, nothing leaves it past its first block**
## (`DaySpec.tutorial_walk()`, `TutorialRoute`, handed in by `DayPlanner`): the day's tree has
## no other branch there, so every side street off it is already one this pass seals, and it seals
## each at its mouth on the route, never thinned (`_seal_a_mouth()`), a mouth the route names a picture
## for taking that picture where it is placed (`_seal_a_named_mouth()`), and walls every through-alley
## mouth on a lesson street (`_seal_alley_mouths()`). Both stand between the route and ground the
## route's kept ground already cuts off from the first block, so the second calm area
## the generator's second opinion asked of the laid route (`TutorialRoute.reaches_a_second_area()`)
## stays reachable.
##
## **The streets a route leaves open carry no seal** (`TutorialRoute.leaves_open()`): its own park
## street, and on day 2 day 1's park street too, where the remembered streets lead and the way
## overshoots into a dead end at the far junction, whose three other arms are sealed at their mouths
## as the route's other side streets are. The remembered streets themselves are the route's, so they
## are on day 2's tree and no seal reaches them *(minty-dolphin #834, the player: "spoiled actually
## teaches the lesson. there should be a path that touches the first day's park")*. Leaving a street
## unsealed only adds ground she can reach, so no guarantee here rests on the walk: it is the
## **city** skill's one exception, a pass that only removes obstruction.
##
## **The main road is exempt too, and that is a decision rather than an oversight.** *(2026-09-03,
## playtest 22: "a path should never go alongside the main road — main road by itself can be
## considered a blocker — paths can only cross the main road".)* `RouteTree` now refuses to route
## a strand along it (see its own class doc, "The main road"), so the spine is off the tree on
## every day by construction — which would make the loop below seal every segment of it, sidewalk
## to sidewalk, on every day of the run. It is already the worst ground in the game to stand on
## (`City.EXCITEMENT_DECAY_MAIN_ROAD_MULTIPLIER`, a sliver of an ordinary street's 1.0), so making
## it *not a route* is enough — sealing it on top would be the harm playtest 22 reported rather than
## the fix, and `docs/CITY.md`'s constraint that she may cross it wherever she likes stands unmoved.
##
## **The winnability guarantee is not re-proved here, it is true by construction.** A seal never
## stands on tree ground or on the home street — the two things `RouteTree`/`ClosurePlanner`
## already guarantee a route through — so nothing here can cut the corridor. `tests/test_seals.gd`
## measures this over many seeds and days rather than asserting it at runtime, which is
## the reading of what changes here: the catalogue's own placements are asked the day's route rules
## as they are placed (`StreetInvalidation`, `RouteGroundRule`); this placement needs no such rule
## because nothing it does can break the thing it is measured against.
##
## **"Tree ground" includes the join, now.** `RouteTree._grow_the_trunk()` guarantees a coloured
## path from the home street outward to the rest of the tree even where every branch's own random
## walk happened to reach home a different way, so the sentence above did not have to grow a second
## clause for it — a seal never standing on tree ground already covers the ground between the
## doorstep and the corridor, because that ground is now tree ground like any other.
##
## **A final pass thins the seals**, after every street it seals has one: a small fraction of
## the day's soft pairs drop one body, so a wrong turn stays open long enough to be taken rather
## than reading as a wall on sight. See `_thin_soft_pairs` for why this is not the repair pass
## `CLAUDE.md` warns against.
##
## **Alleys are not streets, and that is why they stay open by construction** — `StreetNetwork.
## segments()` never contains one, so the loop above never seals one. What is sealed here instead
## is a through-alley's *mouth*, and only when neither street it connects to is on today's tree:
## an alley that touches the corridor at either end is the way round a wall the design asks for,
## and one that touches it at neither end would only ever bridge two sealed streets — a second
## city behind the walls rather than a door through them. **And even then, only sometimes** —
## `ALLEY_MOUTH_SEAL_CHANCE` rolls each qualifying alley rather than sealing every one of
## them every day, so the alley reads as an occasional exception rather than a wall of its own. See
## `_seal_alley_mouths`.
##
## **On a day the region wall stands, only a share of those streets and alleys is sealed**
## (`GATEHOUSE_DAY_SEAL_SHARE`, asked of `DaySpec.region_wall_stands()`): the wall divides the city
## into regions, and the player found the two together much harder to navigate. See
## `_seals_this_street`.
##
## **A crossing alley — one whose two mouths open onto two different regions' ground — is never one
## of these candidates**, whichever way the tree runs. `RegionPlanner` already decides it as a door
## or a wall of its own, from `Tuning.REGION_WALL_FIRST_DAY` on, and hands its rect's `position` to
## `skip` so this pass never rolls for it too. See `docs/CITY.md`, "Regions and the wall".

## The chance a through-alley disconnected from the day's tree actually gets walled at both mouths,
## rolled once per qualifying alley. *(Playtest 25, finding 5: "the probability of blocking off
## alleys should be way lower" — and, on which half of "alley" that covers, "at least for full
## blockages -- robbers can be frequent".)* Before this it was 1.0 in code rather than in a
## constant: `SealPlanner._seal_alley_mouths` walled every qualifying alley, every day, with no roll
## at all.
##
## **Started low rather than derived**, the same way `SEAL_THINNING_FRACTION` was: too high and
## alleys read as closed off wholesale again, which is the complaint; too low and the class doc's
## own reason for sealing one at all — an alley walled at neither end, with both its streets sealed,
## is a shortcut between two places the day has already said no to — stops mattering. Move this
## against a played day rather than an argument. `alley_robbery`'s own frequency is untouched: the
## player was explicit that the event and the physical blockage are two different things wearing one
## word.
const ALLEY_MOUTH_SEAL_CHANCE := 0.15
## **From the gatehouse day on, fewer hard blockers off the day's route tree** — *(azure-puffin,
## point 4: "when the guard houses are set up the city gets much harder to navigate let's loosen the
## density of the hard blocking events in that case"; asked which, "fewer of all three. gatehouses
## stay and remain on the actual paths".)* The region wall and its doors divide the city into
## regions from `Tuning.REGION_WALL_FIRST_DAY`, so on a day the wall stands
## (`DaySpec.region_wall_stands()`) the three things that close the ground off the tree are thinned,
## each by one share below. Nothing about the tree, the routing or the region plan changes: these
## only take blockers away, and a blocker taken away only adds ground she can reach (the **city**
## skill's one monotonic exception), so every reachability guarantee stays true.
##
## **How much is a proposal, not something the player asked for** — they said *fewer*, not how many
## — so each share is a half and each is its own constant, to be moved against a played day.
##
## The share of off-tree streets `SealPlanner.plan_day` still seals, rolled once per street that
## would otherwise carry a seal; the same share multiplies `ALLEY_MOUTH_SEAL_CHANCE` for a
## through-alley's mouths.
const GATEHOUSE_DAY_SEAL_SHARE := 0.5
## The fraction of the day's **soft** seal pairs that lose one body in the final thinning pass, so
## a wrong turn stays open long enough to be taken and discovered rather than reading as a wall on
## sight. *(Playtest 22, finding 6: "the guidance is there and properly pushes the player in the
## right direction but it feels a bit on guardrails… subtlety is key".)*
##
## **This is the dial the whole pass is about, and it is started small on purpose.** Too low and
## the walls stay too visible to ever be walked into by accident; too high and the corridor stops
## being the way through, which is M64's central claim. `SealPlanner._thin_soft_pairs` is the pass;
## move this against a played day rather than an argument.
const SEAL_THINNING_FRACTION := 0.08

## The most tiles in from its mouth a region wall stands (`place_hard_on()`): farther in, she does not see it from the far
## side of the junction.
const WALL_MOST_TILES_IN := 3

enum Strength { HARD, SOFT }

## One thing the day may place as a seal. `def_ids` is one entry for `HARD` — spans the whole
## street, see `_hard_positions` — and two for `SOFT`, one per pavement; the two may name the same
## row twice or two different ones, both are "two obstacles facing each other" per the design.
class Candidate extends RefCounted:
	var id := ""
	var strength := Strength.SOFT
	var def_ids: Array[String] = []
	## The rows of every second street that runs across the screen, where the picture has another pair for those; empty
	## where it has one pair for all (`_rows_on()`).
	var other_ids_across: Array[String] = []
	## The first day the picture may seal a street, on top of its rows' own
	## (`EventDef.own_first_day()`): a scripted row's first day is its act's, so a picture that
	## waits past it says so here rather than in the row (`_eligible()`).
	var first_day := 1
	## Whether the picture seals only a pedestrian street (`offers()`): a picture made for the
	## streets where only a seal solid all across may stand, so every other street's draw is left
	## as it was without it.
	var pedestrian_streets_only := false

## The table's pictures. Built fresh by every call, so no caller holds another's table.
static func candidates() -> Array[Candidate]:
	return _build_candidates()

## The production picture called `id`, or null when there is none.
static func candidate_named(id: String) -> Candidate:
	for candidate in candidates():
		if candidate.id == id:
			return candidate
	return null

## The only place a new picture is added. See the class doc.
##
## **The seal pictures** (the design is the record `docs/DECISIONS.md` names "Eight seal pictures"): reusable catalogue
## furniture and dedicated seal drawings share this one candidate list. The placement stays
## generic because adding or replacing a picture changes only an entry here. `barricade_seal`
## supplies the named stacked-barricade picture without a duplicate candidate.
static func _build_candidates() -> Array[Candidate]:
	return [
		_candidate("barricade_seal", Strength.HARD, ["barricade"]),
		_candidate("construction_pair", Strength.SOFT, ["construction", "construction"]),
		_candidate("cafe_pair", Strength.SOFT, ["cafe_tables", "cafe_tables"]),
		_candidate("market_pair", Strength.SOFT, ["market_stall", "market_stall"]),
		_candidate("delivery_pair", Strength.SOFT, ["delivery_van", "delivery_van"]),
		_candidate("fallen_tree_seal", Strength.HARD, ["fallen_tree"]),
		# From day 2 *(minty-dolphin #834, the player: "yes, let's keep things light on day 1. move it
		# to day 2")*: the row is act I's and offered from the act's first day, so the picture waits.
		_candidate("car_accident_seal", Strength.HARD, ["car_accident"], 2),
		# On every second street across the screen a dumpster on either sidewalk, the upper one's chute below a window: the
		# orchestrating session's pick, open to the player's overturn.
		_a_pair_with_another("skip_scaffolding_pair", ["scaffolding", "skip"], ["skip", "skip"]),
		_candidate("burst_main_seal", Strength.HARD, ["burst_water_main"]),
		# Act I's second picture solid all across, so a pedestrian street has two on days 1 to 3
		# (`_closes_a_precinct()`); offered there only, so every other street's draw is unchanged.
		_candidate("works_fence_seal", Strength.HARD, ["works_fence"], 1, true),
		_candidate("moving_van_pair", Strength.SOFT, ["moving_van", "moving_van"]),
		_candidate("burnt_out_car_seal", Strength.HARD, ["burnt_out_car"]),
		_candidate("collapsed_frontage_seal", Strength.HARD, ["collapsed_frontage"]),
	]

static func _candidate(id: String, strength: int, def_ids: Array[String],
		first_day: int = 1, pedestrian_streets_only := false) -> Candidate:
	var found := Candidate.new()
	found.id = id
	found.strength = strength
	found.def_ids = def_ids
	found.first_day = first_day
	found.pedestrian_streets_only = pedestrian_streets_only
	return found

static func _a_pair_with_another(id: String, def_ids: Array[String], other_ids_across: Array[String]) -> Candidate:
	var found := _candidate(id, Strength.SOFT, def_ids)
	found.other_ids_across = other_ids_across
	return found

## The rows `candidate` puts on `segment`, by the street alone, so that a day asks for no draw.
static func _rows_on(candidate: Candidate, segment: StreetNetwork.Segment) -> Array[String]:
	if candidate.other_ids_across.is_empty() or not segment.horizontal:
		return candidate.def_ids
	var at := segment.tile_rect().position
	return candidate.def_ids if absi(hash(at)) % 2 == 0 else candidate.other_ids_across

# ------------------------------------------------------------------- planning ---

## Every seal for the walk `spec` describes: one per real street off the walk `route` hands in
## (`RouteSource.walks_the_street()`) that is not the street the walk starts in, the main road or a
## boundary — one in `GATEHOUSE_DAY_SEAL_SHARE` of them on a day the region wall stands
## (`DaySpec.region_wall_stands()`), and none on a street where no picture of the day stands clear of
## the end cell of a route to a park (`_picture_clear_of_the_walk()`) — thinned by a small fraction, plus the mouths of any
## through-alley the walk does not reach (`RouteSource.reaches_the_alley()`). Returned as
## `EventPlan` so the caller (`DayPlanner`, for a day and for the escape's city) can
## simply append them to the walk's plan.
##
## **A day and the escape's city are this one path with the spec's settings**, since the walk is
## what decides which streets are spared and the spec decides how the rest are closed. The escape's
## spec turns three of a day's habits off, each for a reason the finale changes:
##
## - **Its pictures are all hard** (`DaySpec.SealPictures.ESCAPE`, `_escape_candidates()`), so no soft
##   seal and no thinning: a soft seal leaves the carriageway open, which is exactly the wrong answer
##   when the brief is *"a single path through the city"*, and the thinning pass exists to let a wrong
##   turn be taken and discovered, which is a day's lesson rather than the climax's.
## - **The main road is sealed like anything else** (`DaySpec.seals_off_the_main_road()`). The day's
##   exemption is that `RouteTree` refuses to route along the spine and sealing it as well would
##   wall the one street she is meant to be free to cross. The escape's chains *end* on the spine —
##   the tunnel is at its north end and the bridge at its south — so the spine is chain ground where
##   they run on it and ordinary closed ground everywhere else, and leaving the rest of it open would
##   join the two chains at the one street that touches both exits.
## - **Every street and every alley mouth off the walk is sealed**
##   (`DaySpec.seals_off_every_other_street()`), rather than a share of them and a fraction of the
##   alleys: `ALLEY_MOUTH_SEAL_CHANCE` exists so an alley reads as an occasional exception on
##   an ordinary day; one open alley in the finale is a second way through.
##
## **The exempt street is the one the walk starts in** (`RouteSource.street_it_starts_in()`): a
## day's doorstep street, because the home is a notch with one exit and sealing that street seals her
## in, and in the escape the street she comes out of the service exit into, which sealing would be
## the same mistake one door along. *(2026-09-19: "pathing is not done from the spawn but from the
## original door which is incorrect".)* The escape seals the home street like any other, because on
## the last night nobody uses it.
##
## `skip` is a set of keys to leave alone on top of the ordinary exclusions — today's region
## boundary, both wall and door, from `Tuning.REGION_WALL_FIRST_DAY` on. It carries two kinds of
## key in one `Dictionary`, never colliding since they are different `Variant` types: a
## `StreetNetwork.Segment.key()` (`Vector3i`) for a boundary segment, checked in the loop below, and
## an alley rect's own `position` (`Vector2i`) for a **crossing alley**, checked by
## `_seal_alley_mouths`. **The wall is already the seal**, placed as its own hard band or alley-
## mouth pair by `RegionPlanner.plan_day` from the checkpoint row rather than from this candidate
## list, and a door is meant to stay a fully open crossing for the structure the milestone's second
## half places there — either would be two things standing in the same spot if this pass also
## sealed it. A `Dictionary` parameter rather than a reach into `_city` from here: `SealPlanner`
## stays a pure function of what it is handed, the same as every other call in this file.
##
## `held`, if given, gets every **hard** seal's segment held in it as it is placed —
## `CityMap.held` itself, in the ordinary caller (`EventManager.start_day`), which passes
## it in and then plans `EventScheduler.build_day` against it so a hard seal's ground is never
## also offered to a catalogue row. A soft seal is not marked: its carriageway is still walkable,
## and a café on it is the price of that route (`docs/TODO.md`, "Events spawn inside a fully
## blocked street"). Left null for a caller — a test, a rig — that only wants the placements.
##
## `tutorial` is today's tutorial route on the day she walks it (`DayStreets.tutorial_route()`,
## handed on by `DayPlanner`), null on every other day: each side street off it past its first
## block is sealed **at its mouth** on the route rather than mid-street, and every through-alley
## mouth on a lesson street is walled, so no way leaves the route past its first block. See
## `_seal_a_mouth()` and `_seal_alley_mouths()`.
##
## `doors` is today's region doors' plans (`RegionPlan.door_plans()`), which an alley-mouth seal
## stands clear of (`_alley_mouth_body_rect()`). Empty on a walk with no doors. `wall` is the region wall's bodies
## (`RegionPlan.wall_plans()`), which stand before a seal is planned: a parked vehicle of a seal is put down in none of
## them (`_seal_along_tile()`). `windows` is what the standing houses show a chute may hang from (`_hang_the_chutes()`);
## with none handed every dumpster stands without one.
##
## **A street kept open for the fire's engine** (`fires`, `FireStreets.keeps_open()`) is sealed with a soft picture alone,
## whose bodies stand on the two sidewalks and leave the road free, and left unsealed where none of those has a site on it.
##
## **A house front that fell lies before a house that lost it** (`falls`, what the standing houses offer, `CityFronts.falls()`): on a street
## it is drawn for it takes the first of the street's walls that has room, and a street with none is shut by another picture that shuts it
## whole (`_a_fall_on()`, `_instead_of_a_fall()`), so the same streets are shut either way. With none handed its heap lies in the middle
## of the street, before no house.
static func plan_day(rows: EventCatalogue, map: CityMap, spec: DaySpec, route: RouteSource,
		rng: RandomNumberGenerator, skip: Dictionary = {},
		held: HeldStreets = null, tutorial: TutorialRoute = null,
		doors: Array[EventPlan] = [], wall: Array[EventPlan] = [],
		windows: FrontPlaces = null, house_doors: FrontPlaces = null, fires: FireStreets = null,
		falls: FallPlaces = null) -> Array[EventPlan]:
	# The walker-facing half of a soft seal — see `CityMap.soft_sealed_tiles()` — is this function's
	# own output and nobody else's, so it is cleared and rebuilt here exactly the way `planned`
	# itself is, rather than trusting a caller to clear it first.
	map.clear_day_soft_seals()
	var planned: Array[EventPlan] = []
	var region := doors.duplicate()
	region.append_array(wall)
	if not route:
		map.set_seal_tree_pits([] as Array[Vector2i])
		return planned
	var day := spec.day_number()
	var pictures := _pictures_for(spec)
	var off_the_road: Array[Candidate] = []
	for picture in pictures:
		if _leaves_the_road_free(picture):
			off_the_road.append(picture)
	# The city's standing street trees, asked once rather than once per street. `trees` is the
	# ground no seal body may stand on (`_seal_along_tile` steps along the street until it is
	# clear); `lined` is which streets may carry a fallen tree at all; `emptied` collects the pits
	# today's fallen-tree seals take, handed to the map whole at the end so `City` knows which
	# trees are missing.
	var trees := map.fixtures().refused_tiles()
	# A copy: the streets no tree may fall on today are taken out of it below.
	var lined := map.fixtures().streets_with(Fixture.Kind.STREET_TREE).duplicate()
	if not spec.seals_off_the_main_road():
		_leave_out_streets_whose_tree_falls_on_the_main_road(rows, map, lined)
	var emptied: Array[Vector2i] = []
	# Soft pairs are collected as the whole `SitedSeal` rather than its bodies alone, because the
	# thinning pass below needs the street and the along tile back to shut the surviving side's own
	# pavement tiles in `CityMap.soft_sealed_tiles()` as well as to drop one body of the pair — see
	# `_thin_soft_pairs`.
	var soft_pairs: Array = []
	# On a day the region wall stands, only a share of the streets below is sealed at all — see
	# `_seals_this_street`. Asked once here so any other day draws nothing extra from `rng`.
	var thinned := spec.region_wall_stands() and not spec.seals_off_every_other_street()
	# The side streets off the tutorial route past its first block, each with the end (or both)
	# that opens onto the route; empty on a day that does not walk it.
	var mouths := _mouths_of(tutorial)
	# The mouths whose picture the route names (`TutorialRoute.named_mouths()`), by `mouth_key()`.
	var named: Dictionary = tutorial.named_mouths() if tutorial != null else {}
	for segment in map.street_network().segments():
		var key := segment.key()
		if skip.has(key):
			continue
		# The streets the tutorial route leaves open are off the tree (the route ends at its park's
		# junction) and stay open and empty on the day she walks the route: a body beside open grass
		# closes nothing, and would stand a tile or two from the one cell she steps off on; and on
		# day 2 day 1's park street is where the remembered way overshoots, ending at its far box.
		if tutorial != null and tutorial.leaves_open(segment):
			continue
		# A side street's mouth is sealed even where a branch runs along the street's far half (a
		# calm area that opens onto it): the mouth half is the route's kept ground, which no branch
		# takes (`TutorialRoute.kept_ground()`), so the seal there stands off the tree.
		if mouths.has(key) and _may_seal_off_the_walk(map, spec, route, segment):
			var ends: Array = mouths[key]
			for at_a: bool in ends:
				var at_mouth := _seal_a_mouth(rows, map, segment, at_a, pictures, day, rng,
						trees, route, planned, str(named.get(TutorialRoute.mouth_key(segment, at_a), "")))
				# A closed street's barrier stands across its mouth, wall to wall: that is what shuts it here.
				if not at_mouth or _is_closed(map, key):
					continue
				if windows != null:
					_hang_the_chutes(map, at_mouth, windows, trees, route, planned, [at_a])
				planned.append_array(at_mouth.bodies())
				if at_mouth.candidate.strength == Strength.SOFT:
					at_mouth.shut_the_sidewalk(map, true)
					at_mouth.shut_the_sidewalk(map, false)
				elif held != null:
					for why in at_mouth.holds_its_street_for():
						held.hold(key, why)
			continue
		if not may_seal(map, spec, route, segment):
			continue
		if thinned and not _seals_this_street(rng):
			continue
		var on_a_precinct := TutorialRoute.is_a_precinct(map, segment)
		var keeps_the_road := fires != null and fires.keeps_open(key)
		var candidate := _pick_candidate(rows, off_the_road if keeps_the_road else pictures, day, rng, lined.has(key),
				on_a_precinct)
		if not candidate:
			continue
		if falls != null and _is_a_fall(rows, candidate):
			var fall := _a_fall_on(rows, map, segment, candidate, day, falls, trees, route, region, house_doors)
			if fall != null:
				if not _is_closed(map, key):
					falls.let_fall(fall)
					var heap := SitedSeal.new(segment, candidate, [_heap_of(rows.by_id(candidate.def_ids[0]), fall)] as Array[EventPlan])
					planned.append_array(heap.bodies())
					if held != null:
						for why in heap.holds_its_street_for():
							held.hold(key, why)
				continue
			candidate = _instead_of_a_fall(rows, pictures, day, segment, lined.has(key), on_a_precinct)
			if not candidate:
				continue
		candidate = _picture_clear_of_the_walk(rows, map, segment, candidate, day, lined.has(key),
				on_a_precinct, trees, not spec.seals_off_the_main_road(), route, region, keeps_the_road)
		# A street closed for the day (`_is_closed()`) has its barriers and nothing else. The picture is drawn for it all the same (a
		# soft one's thinning in `_thin_soft_pairs()`), so that no other street's changes; not standing it only adds
		# ground, the same exception as below.
		if candidate != null and candidate.strength == Strength.HARD and _is_closed(map, key):
			continue
		# No picture of the day has a site clear of the end cells: the street carries no seal, which
		# only adds ground she can reach (the **city** skill's one monotonic exception). See
		# `_picture_clear_of_the_walk()`.
		if not candidate:
			continue
		var sited := seal_street(rows, map, segment, candidate, route, trees, emptied,
				not spec.seals_off_the_main_road(), region)
		if not _leaves_the_ways_in_open(map, sited, house_doors, trees, route, region):
			var offered := _others_offered(rows, map, segment, candidate, day, lined.has(key), on_a_precinct)
			var in_turn := _quiet_ones(rows, offered)
			in_turn.append(_what_the_next_number_draws(rows, pictures, day, rng, lined.has(key), on_a_precinct))
			in_turn = in_turn.filter(func(other: Candidate) -> bool: return not _is_a_fall(rows, other))
			var has_room := not sited.bodies().any(func(body: EventPlan) -> bool:
				return _has_no_room_for(map, body, trees, region))
			if not has_room:
				in_turn.append_array(offered)
			sited = _in_its_place(rows, map, sited, has_room, in_turn, route, trees, emptied,
					not spec.seals_off_the_main_road(), house_doors, region)
			# Nothing of the day has room there: the street carries no seal, the same exception as above.
			if sited == null:
				continue
		if sited.candidate.strength == Strength.SOFT:
			if windows != null:
				_hang_the_chutes(map, sited, windows, trees, route, region, [])
			soft_pairs.append(sited)
		else:
			planned.append_array(sited.bodies())
			if held != null:
				for why in sited.holds_its_street_for():
					held.hold(key, why)
	map.set_seal_tree_pits(emptied)
	planned.append_array(_thin_soft_pairs(map, soft_pairs, rng))
	var beside_the_mouths := doors.duplicate()
	for body in planned:
		if body.stands_on_its_ground():
			beside_the_mouths.append(body)
	planned.append_array(_seal_alley_mouths(rows, map, route, spec, rng, skip, tutorial, beside_the_mouths))
	return planned

# --------------------------------------------------------- the tutorial route ---

## The rows that teach one of day 1's lessons on the route by shutting her sidewalk (`DawnTutorial`): the moving
## van, the first thing she meets, and the delivery van two streets on.
const _TUTORIAL_LESSON_ROWS := [TutorialLessons.SHUTS_HER_FIRST_SIDEWALK, TutorialLessons.SHUTS_HER_SIDEWALK]

## How far across her line a soft pair at a side street's mouth may reach before it can refuse a
## lesson's tiles: the distance between the two lanes of a sidewalk where they are nearest, 36px on a street running
## across, over the construction pair's 32px reach, and so the widest that stays. A row reaching past it (the café tables' 56px, the
## market stall's 58px) beside a lesson's crossing can take both lanes, and `RouteLineRule` then
## refuses the lesson's row and removes it from the day. *Proposed, not asked for*: that distance is the
## builder's reading of where a lesson starts to be refused, open to overturn.
static func _tutorial_mouth_most_reach(lattice: StreetLattice) -> float:
	return lattice.nearest_far_lane_px()

## Whether a side street's mouth on the tutorial route is never sealed with `candidate`, a soft
## pair: it holds a row that teaches one of the lessons, so a side street sealed with it would blur
## that lesson, or one whose reach across her line (`EventDef.line_reach()`) passes
## `_tutorial_mouth_most_reach()`. Every other soft pair offered that day may seal a mouth.
static func _is_left_out_of_a_mouth(rows: EventCatalogue, candidate: Candidate) -> bool:
	for id in candidate.def_ids:
		if _TUTORIAL_LESSON_ROWS.has(id) \
				or rows.by_id(id).line_reach() > _tutorial_mouth_most_reach(rows.lattice()):
			return true
	return false

## `tutorial`'s side streets past its first block (`TutorialRoute.side_street_mouths()`), by
## segment key, each with the ends of it that open onto the route (`true` for its `a` end).
static func _mouths_of(tutorial: TutorialRoute) -> Dictionary:
	var found := {}
	if tutorial == null:
		return found
	for mouth in tutorial.side_street_mouths():
		var segment: StreetNetwork.Segment = mouth[0]
		if not found.has(segment.key()):
			found[segment.key()] = []
		var ends: Array = found[segment.key()]
		ends.append(bool(mouth[1]))
	return found

## **A side street's mouth on the tutorial route, sealed**, or null where no picture is offered.
## The player asked that past the first block no valid route leaves the tutorial route, with both
## sidewalks of a side street blocked and the street itself open *(gentle-owl #1253, the player:
## "doesn't have to be a full hard seal -- street can be open -- just both sidewalks need to be
## blocked -- no valid route goes off of the tutorial route past the first block")*:
##
## **a soft pair**, drawn from the day's soft pictures less those left out
## (`_is_left_out_of_a_mouth()`). It is **never thinned**: a thinned pair would open the one way off
## the route the seal is there to close. No side street of the route is a precinct (the generator
## keeps precinct paving off the marked streets, `TutorialGround`), so a pair always closes it.
##
## **A mouth the route names a picture for** (`TutorialRoute.named_mouths()`) takes that picture where it
## is placed (`_seal_a_named_mouth()`), and the rolled pair where it is refused. The pair's roll is
## drawn first, whether or not the named picture stands, so the other mouths' rolls are the ones they would be.
##
## **At the mouth rather than mid-street**, so a step into a side street meets the seal at once
## rather than a dead end a few seconds later, which is day 2's lesson. It stands as near the
## route's junction box as it can while its body, and her own beside it, stay out of the box
## (`_body_in_a_mouth()`), so it never narrows the route's own line through the junction.
static func _seal_a_mouth(rows: EventCatalogue, map: CityMap, segment: StreetNetwork.Segment,
		at_a: bool, pictures: Array[Candidate], day: int, rng: RandomNumberGenerator,
		trees: Dictionary, route: RouteSource, standing: Array[EventPlan], named_picture := "") -> SitedSeal:
	var eligible: Array[Candidate] = []
	for candidate in pictures:
		if offers(rows, candidate, day, false, false) and _seals_a_tutorial_mouth(rows, candidate):
			eligible.append(candidate)
	# The pair's roll is drawn first and always, whether or not the named picture then stands, so the
	# stream every later seal rolls from is the one it would be with no named mouth.
	var picked: Candidate = null
	if not eligible.is_empty():
		picked = eligible[rng.randi_range(0, eligible.size() - 1)]
	if named_picture != "":
		var named := _seal_a_named_mouth(rows, map, segment, at_a, named_picture, day, trees, route)
		if named:
			return named
	if picked == null:
		return null
	# The rolled pair, or the next of the day's pairs with a place for both its bodies there. Where no pair has one, each
	# sidewalk takes the first of the pairs' things that has a place on it.
	var first := eligible.find(picked)
	var ids: Array[String] = []
	for step in eligible.size():
		var pair := eligible[(first + step) % eligible.size()]
		var bodies: Array[EventPlan] = []
		var rows_here := _rows_on(pair, segment)
		for side in rows_here.size():
			var body := _body_in_a_mouth(rows, map, segment, at_a, rows_here[side], side, trees, route, standing)
			if body != null:
				bodies.append(body)
		if bodies.size() == rows_here.size():
			return SitedSeal.new(segment, pair, bodies)
		ids.append_array(pair.def_ids)
	var mixed: Array[EventPlan] = []
	for side in 2:
		for id in ids:
			var body := _body_in_a_mouth(rows, map, segment, at_a, id, side, trees, route, standing)
			if body != null:
				mixed.append(body)
				break
	return SitedSeal.new(segment, picked, mixed)

## **A mouth's named picture, standing where it teaches**, or null where it is refused. The picture is
## the lesson, so it is never swapped for a narrower one: the caller rolls the soft pair instead. It
## stands on the first tile in from the junction box whose centre is past how far the picture's field
## reaches along the street (`EventDef.heard_within()`, 96px for the crash) and past its bodies and hers
## as long as the mouth's street makes them (`_reach_of()`), so the field reaches no tile of the box and
## the box and her line through it are free: the crash is felt walking up to the mouth, never from the
## route. It stands within the mouth's half of the street, which is the route's kept ground, so no other
## branch runs there: on a street running across, the crash's half of the street (120px) and her body
## put it on the fifth tile, 144px in, the last of the half; on one running up it needs the sixth and is
## refused. Refused where the tile lies past the mouth's half, where a street tree stands across that tile, where a body with hers beside it
## covers a cell the walk carries (`RouteSource.carries_a_route()`), where a tile of the box lies in the
## field, where the picture is not offered on that day or on that street, and where the mouth is a
## pedestrian street the picture does not close.
static func _seal_a_named_mouth(rows: EventCatalogue, map: CityMap, segment: StreetNetwork.Segment,
		at_a: bool, picture: String, day: int, trees: Dictionary, route: RouteSource) -> SitedSeal:
	var candidate := candidate_named(picture)
	if candidate == null or not offers(rows, candidate, day, false,
			TutorialRoute.is_a_precinct(map, segment)):
		return null
	var field_reach := 0.0
	for id in candidate.def_ids:
		field_reach = maxf(field_reach, rows.by_id(id).heard_within())
	var steps_in := _tiles_in_from_the_box(map, segment,
			maxf(field_reach, _reach_of(rows, candidate, map, segment)))
	var base: int = (segment.mouth_rect(at_a).position.x if segment.horizontal
			else segment.mouth_rect(at_a).position.y)
	var along := base + (1 if at_a else -1) * steps_in
	var rect := segment.tile_rect()
	if steps_in >= (rect.size.x if segment.horizontal else rect.size.y) / 2:
		return null
	if _stands_in_something(rows, map, segment, candidate, along, trees):
		return null
	var bodies := _place(rows, map, segment, candidate, along)
	if _reaches_a_tile(map, bodies, func(tile: Vector2i) -> bool:
			return route != null and route.carries_a_route(tile)):
		return null
	var junction := segment.a if at_a else segment.b
	var box_tiles := map.rect_tiles(map.lattice().box_rect(junction))
	for body in bodies:
		for tile in box_tiles:
			if _is_along_the_field(map, body, tile, segment, field_reach):
				return null
	return SitedSeal.new(segment, candidate, bodies)

## Whether `tile`'s centre lies in the field of a body standing on `segment`, whose spine runs across the
## street: within `field_reach` of it along the street.
static func _is_along_the_field(map: CityMap, body: EventPlan, tile: Vector2i,
		segment: StreetNetwork.Segment, field_reach: float) -> bool:
	var offset := map.tile_to_world(tile) - body.body_at()
	return absf(offset.x if segment.horizontal else offset.y) <= field_reach

## One line for the run log of each mouth `tutorial` names a picture for that the day's `seals` do not
## stand it in: the log says a named picture was refused its tile. Empty
## where every named picture stands, and on a day that walks no such route.
static func named_mouth_notes(map: CityMap, seals: Array[EventPlan], tutorial: TutorialRoute,
		day: int) -> Array[String]:
	var notes: Array[String] = []
	if tutorial == null:
		return notes
	var named := tutorial.named_mouths()
	for key: Vector4i in named:
		var segment := map.street_network().by_key(Vector3i(key.x, key.y, key.z))
		var candidate := candidate_named(str(named[key]))
		if segment == null or candidate == null:
			continue
		var stands := false
		for plan in seals:
			stands = stands or (plan.row_id() == candidate.def_ids[0]
					and segment.tile_rect().has_point(map.world_to_tile(plan.body_at())))
		if not stands:
			notes.append("day %d's tutorial: the %s is refused its tile at the mouth of street %s"
					% [day, candidate.id, segment.key()])
	return notes

## Whether `candidate` may seal a side street's mouth on the tutorial route: a soft pair not left out
## (`_is_left_out_of_a_mouth()`).
static func _seals_a_tutorial_mouth(rows: EventCatalogue, candidate: Candidate) -> bool:
	return candidate.strength == Strength.SOFT and not _is_left_out_of_a_mouth(rows, candidate)

## How far along `segment` from a body's centre `candidate` keeps her centre: its longest row's reach along its
## street (`BodySpec.half_along_its_street()`) as long as `segment`'s street makes it (`EventDef.on_the_street_at()`: a body that
## spans its street is as long as the street it stands on, where the catalogue's row is the widest
## street's), and her own body.
static func _reach_of(rows: EventCatalogue, candidate: Candidate, map: CityMap,
		segment: StreetNetwork.Segment) -> float:
	var on_it := map.tile_rect_to_world(segment.tile_rect()).get_center()
	var reach := 0.0
	for id in candidate.def_ids:
		reach = maxf(reach, rows.by_id(id).on_the_street_at(on_it).body().half_along_its_street(not segment.horizontal))
	return reach + Tuning.PLAYER_BODY_RADIUS

## How far a body in a mouth is moved along to look for a place, in px.
const _MOUTH_STEP := 8.0

## **The body of the row `id` that shuts one sidewalk of `segment` at its `at_a` mouth** (`side` 0 for the upper or left
## sidewalk, 1 for the other), or null where it has no place there: the nearest one to the route's junction box that keeps
## her own body beside it out of the box, so the seal never narrows the route's own line through the junction. The two
## bodies of a pair are asked apart, since a tree on one sidewalk says nothing of the other.
##
## **She meets it within the half of the street nearest the mouth**, the route's kept ground
## (`TutorialRoute.kept_ground()`): her middle gets no further in than that. And it ends short of the street's other
## junction as it does of this one. What it stands in, over or against is `_has_no_room_for()`'s to say, and it
## covers no cell the walk carries, a branch along the street's far half among them.
static func _body_in_a_mouth(rows: EventCatalogue, map: CityMap, segment: StreetNetwork.Segment, at_a: bool,
		id: String, side: int, trees: Dictionary, route: RouteSource, standing: Array[EventPlan]) -> EventPlan:
	var street := map.tile_rect_to_world(segment.tile_rect())
	var from := street.position if at_a else street.end
	var axis := Vector2.RIGHT if segment.horizontal else Vector2.DOWN
	var inward := axis if at_a else -axis
	var long := absf(axis.dot(street.size))
	var clear := Tuning.PLAYER_BODY_RADIUS
	var at := 0.0
	while at < long:
		at += _MOUTH_STEP
		var along_px := (from + inward * at).dot(axis)
		# The corner first: it is asked of the place alone, and building a body costs far more.
		if not RowGround.ends_at_its_corners(map, rows.by_id(id).body(), _soft_place(map, segment, side, along_px)):
			continue
		var body := _soft_body(rows, map, segment, id, side, along_px)
		var box := body.shut_ground().box()
		var ends := [inward.dot(box.position - from), inward.dot(box.end - from)]
		var starts: float = ends.min()
		var stops: float = ends.max()
		if starts > long * 0.5 + Tuning.PLAYER_BODY_RADIUS or stops > long - clear:
			return null
		if starts < clear or _has_no_room_for(map, body, trees, standing):
			continue
		if not _reaches_a_tile(map, [body], func(tile: Vector2i) -> bool:
				return route != null and route.carries_a_route(tile)):
			return body
	return null

## How many tiles in along `segment` from its junction box the first tile lies whose centre is `reach` or more from
## the box, whose own centre is half a tile in from its edge.
static func _tiles_in_from_the_box(map: CityMap, segment: StreetNetwork.Segment, reach: float) -> int:
	var tile := map.lattice().sizes().tile()
	return maxi(0, ceili(reach / float(tile.x if segment.horizontal else tile.y) - 0.5))

# ---------------------------------------------------------------- the escape ---

## Whether a chain actually **walks** this street, as opposed to clipping a corner of it.
##
## **Stated over the midpoint, because that is where a hard seal stands.** `_hard_positions` puts
## its bodies across the segment's own along-axis midpoint, so a street the chain only touches at
## one junction can be sealed there without closing anything the chain uses — and asking the looser
## question instead (does the chain touch this street at all) spares every street at every junction
## the walk turns at, which on a real city is three times as much open ground as the chain itself.
## *"No overlapping routes"* and *"nothing else open"* are the same requirement read twice, and
## this is where both of them are decided.
##
## Public because `FinalePlanner` asks the same question to decide where the finale's own events
## stand: the streets she can walk are the streets worth putting an army truck on, and two answers
## to that would put trucks on streets she cannot reach.
##
## `along` names a tile on the street's own along axis to ask about instead of the midpoint, which
## is what `plan_day` uses to check a position a seal has been stepped to in order to clear a street
## tree (`FinalePlanner.Plan.walks_the_street()`). `-1` is the midpoint, the same convention
## `_cross_section_tiles` already keeps.
##
## `open_cells` are the chain's, as cells of `cells` (`CityMap.route_cells()`).
static func runs_through(segment: StreetNetwork.Segment, cells: RouteCells, open_cells: Dictionary,
		along: int = -1) -> bool:
	for tile in _cross_section_tiles(segment, along):
		if open_cells.has(cells.cell_of(tile)):
			return true
	return false

## The escape's own seal pictures, in the brief's own words: *"burnt cars, blockades, craters,
## etc. block paths through the city."* All four are `intensity = 0.0` rows, which is the same
## rule the day's candidates keep — *"static blockages in general shouldn't increase excitement"* —
## and it matters more here than on a day, because a loud wall either side of a chain street
## would price the one route through the city as if she were walking through the walls.
##
## `roadblock` is deliberately not one of them
## for exactly that reason: it emits 13 over a 179px field and is manned, so a street lined with
## them would be the loudest thing on the map and none of it is ground she is meant to reach.
## Its guards appear in the finale anyway, on foot and hunting, which is what that row is here for.
##
## **The day gate passes every one of them**: `_eligible`/`EventDef.own_first_day()` answer which act a
## picture belongs to, and the escape is the night after the last of the fourteen days.
static func _build_escape_candidates() -> Array[Candidate]:
	return [
		_candidate("finale_burnt_cars", Strength.HARD, ["burnt_out_car"]),
		_candidate("finale_barricade", Strength.HARD, ["barricade"]),
		_candidate("finale_rubble", Strength.HARD, ["collapsed_frontage"]),
		_candidate("finale_craters", Strength.HARD, ["impact_crater"]),
	]

## The escape's four pictures, built fresh by every call like `candidates()`.
static func _escape_candidates() -> Array[Candidate]:
	return _build_escape_candidates()

## The pictures `spec` seals with (`DaySpec.seal_pictures()`).
static func _pictures_for(spec: DaySpec) -> Array[Candidate]:
	if spec.seal_pictures() == DaySpec.SealPictures.ESCAPE:
		return _escape_candidates()
	return candidates()

## Whether `segment` is the main road. See the class doc: never a seal candidate on a day, because
## `RouteTree` already refuses to route a strand along it, and sealing it too would wall the one
## street the design deliberately leaves open to cross. A spec that seals the main road
## (`DaySpec.seals_off_the_main_road()`) does not ask.
static func _is_the_main_road(map: CityMap, segment: StreetNetwork.Segment) -> bool:
	return map.is_main_road_segment(segment)

## **Whether `segment` is a street the walk `spec` describes may seal at all**: a real street on
## `map`, off the walk `route` hands in, not the street the walk starts in, and not the main road
## unless the spec seals it (`DaySpec.seals_off_the_main_road()`). The one answer `plan_day()` asks of
## every street before it rolls for one, and the one a scene recipe's authored seal is held to
## (`SceneRecipeRuntime`), so an authored seal stands only where the day's own pass could have put
## one. `plan_day()`'s `skip` and its gatehouse-day share are its own, on top of this.
static func may_seal(map: CityMap, spec: DaySpec, route: RouteSource,
		segment: StreetNetwork.Segment) -> bool:
	return not route.walks_the_street(segment) and _may_seal_off_the_walk(map, spec, route, segment)

## `may_seal()` but for the walk's own streets: a real street, not the one the walk starts in, and
## not the main road unless the spec seals it.
static func _may_seal_off_the_walk(map: CityMap, spec: DaySpec, route: RouteSource,
		segment: StreetNetwork.Segment) -> bool:
	var key := segment.key()
	if not map.has_street(key):
		return false
	var home := route.street_it_starts_in()
	if home and key == home.key():
		return false
	return spec.seals_off_the_main_road() or not _is_the_main_road(map, segment)

## Whether a street the loop in `plan_day` would seal is sealed today, on a day the region wall
## stands — one roll per street against `GATEHOUSE_DAY_SEAL_SHARE`. *(azure-puffin, point 4: "when
## the guard houses are set up the city gets much harder to navigate let's loosen the density of the
## hard blocking events in that case"; "fewer of all three".)* The region wall already divides the
## city into regions on that day, and a seal on every street off the tree as well is what made it
## hard to navigate.
##
## **Spread evenly rather than kept near the rim**, the same way `_thin_soft_pairs` picks which
## pairs lose a body: an independent roll per street, so the streets left open are anywhere off the
## tree rather than a band of it. The tree itself, and so every route and distance, is untouched —
## the streets left open are still off the tree, they are only no longer walled.
##
## **Only ever a removal, so it is safe where a repair would not be**: every guarantee the sealing
## carries (`tests/test_seals.gd`) is about reaching somewhere, and a street left unsealed only adds
## ground she can reach — the **city** skill's monotonic exception, the same argument as the
## thinning pass's.
static func _seals_this_street(rng: RandomNumberGenerator) -> bool:
	return rng.randf() < GATEHOUSE_DAY_SEAL_SHARE

## The candidate id that is a felled street tree, and the one seal picture whose street is not a
## free choice: *(2026-09-11, the player: "fallen trees should only be possible on streets with
## trees and one spot should be empty (the fallen tree's spot)")*. Offered nowhere else — a gate
## rather than a preference — so a tree in the road is always one of that street's own.
const FALLEN_TREE_SEAL_ID := "fallen_tree_seal"

static func _pick_candidate(rows: EventCatalogue, pictures: Array[Candidate], day: int,
		rng: RandomNumberGenerator, street_has_trees: bool, on_a_precinct: bool) -> Candidate:
	var eligible: Array[Candidate] = []
	for candidate in pictures:
		if offers(rows, candidate, day, street_has_trees, on_a_precinct):
			eligible.append(candidate)
	if eligible.is_empty():
		return null
	return eligible[rng.randi_range(0, eligible.size() - 1)]

## Whether a house front may fall on `day`, so that whoever plans it has the houses to ask (`CityFronts.falls()`).
static func has_a_fall_on(rows: EventCatalogue, day: int) -> bool:
	return candidates().any(func(candidate: Candidate) -> bool: return _is_a_fall(rows, candidate) and _eligible(rows, candidate, day))

## Whether `candidate` is a house front that fell. It never takes another picture's place, since it needs a house of its own.
static func _is_a_fall(rows: EventCatalogue, candidate: Candidate) -> bool:
	return candidate.def_ids.any(func(id: String) -> bool:
		return rows.by_id(id) != null and rows.by_id(id).look().picture() == EventDef.Look.COLLAPSED_FRONTAGE)

## **The first wall of `falls` that can lie in `segment` today**, or null: with room for its heap, off the walk's ground, before no
## house's door and across no alley's mouth. Which side of the street is asked first is drawn from the street and the day, so that every
## side comes up as often as its streets do, and takes no number of the day's own draw.
static func _a_fall_on(rows: EventCatalogue, map: CityMap, segment: StreetNetwork.Segment, candidate: Candidate, day: int,
		falls: FallPlaces, trees: Dictionary, route: RouteSource, standing: Array[EventPlan], house_doors: FrontPlaces) -> WallFall:
	var mouths := _mouths_onto(map, segment)
	for fall in falls.on(segment.key(), absi(hash("fall:%d:%d:%s" % [map.city_seed(), day, segment.key()]))):
		var body := _heap_of(rows.by_id(candidate.def_ids[0]), fall)
		if not route.walks_the_street(segment, _tile_along(map, segment, body)) \
				and _may_stand_moved(map, segment, body, trees, route, standing, []) \
				and not _shuts_a_way_in(map, segment, body, house_doors, mouths):
			return fall
	return null

## The seal `row` lying as the heap of `fall`.
static func _heap_of(row: EventDef, fall: WallFall) -> EventPlan:
	var draft := sealed_draft(row, true)
	draft.body(BodySpec.filling_a_street(fall.heap(), row.lattice().across().width_px(), row.lattice().up().width_px()) \
			.walked_round().parked())
	return EventPlan.new(draft.build(), fall.middle())

## The picture that shuts `segment` where a fall was drawn for it and no wall can lie there: one of the day's other quiet pictures that
## shut the whole street, by the street and the day alone; null for a day with none.
static func _instead_of_a_fall(rows: EventCatalogue, pictures: Array[Candidate], day: int, segment: StreetNetwork.Segment,
		street_has_trees: bool, on_a_precinct: bool) -> Candidate:
	var others := _quiet_ones(rows, pictures.filter(func(other: Candidate) -> bool:
		return not _is_a_fall(rows, other) and offers(rows, other, day, street_has_trees, on_a_precinct)))
	return others[posmod(hash("fall:%d:%s" % [day, segment.key()]), others.size())] if not others.is_empty() else null

## Whether `candidate` leaves the road of a street that has one free: a pair on the two sidewalks.
static func _leaves_the_road_free(candidate: Candidate) -> bool:
	return candidate.strength == Strength.SOFT

## Whether `candidate` may seal a street on `day`: every row it names is available by then
## (`EventDef.own_first_day()`), a fallen tree only on a street with trees of its own
## (`street_has_trees`, `FALLEN_TREE_SEAL_ID`), on a pedestrian street
## (`on_a_precinct`, `TutorialRoute.is_a_precinct()`) only a picture that closes it
## (`_closes_a_precinct()`), and a picture made for pedestrian streets
## (`Candidate.pedestrian_streets_only`) on no other street. What `plan_day()` draws a street's picture from, and what a scene
## recipe's authored seal is held to (`SceneRecipeRuntime`).
static func offers(rows: EventCatalogue, candidate: Candidate, day: int,
		street_has_trees: bool, on_a_precinct: bool) -> bool:
	if candidate.id == FALLEN_TREE_SEAL_ID and not street_has_trees:
		return false
	if on_a_precinct and not _closes_a_precinct(rows, candidate):
		return false
	if candidate.pedestrian_streets_only and not on_a_precinct:
		return false
	return _eligible(rows, candidate, day)

## **Whether `candidate` closes a pedestrian street frontage to frontage**: a hard seal whose rows
## are solid all across their shape. A precinct is paved frontage to frontage and has no
## carriageway, so a seal there has nothing to leave open to be risked:
##
## - **no soft seal** *(tiny-lark #931, the player, asked what a soft seal should leave open on a
##   pedestrian street, picked "(c)": never place one there)*. A soft pair takes both sidewalks and
##   leaves the middle lanes open, which on a street with no traffic costs nothing to walk;
## - **no hard seal solid in parts** (`EventDef.is_solid_in_parts()`), the car accident, whose
##   pavements and debris are walkable and priced only by its field, so walkers walk through it.
##   A hard seal spans the street and nothing gets past it, which the crash is not; and a crash of
##   two cars on a street no car drives is no picture of anything. Left out by the reading of the
##   player's answer rather than by their words, open to their overturn.
##
## Generic over the candidate list, so a new picture is offered on a precinct or not by its own rows.
static func _closes_a_precinct(rows: EventCatalogue, candidate: Candidate) -> bool:
	if candidate.strength != Strength.HARD:
		return false
	for id in candidate.def_ids:
		var def := rows.by_id(id)
		if def and def.is_solid_in_parts():
			return false
	return true

static func _eligible(rows: EventCatalogue, candidate: Candidate, day: int) -> bool:
	if day < candidate.first_day:
		return false
	for id in candidate.def_ids:
		var def := rows.by_id(id)
		if not def or day < def.own_first_day():
			return false
	return true

## One seal sited on one street (`seal_street()`): the street, the picture and the bodies.
class SitedSeal extends RefCounted:
	var segment: StreetNetwork.Segment
	var candidate: Candidate
	var _bodies: Array[EventPlan] = []

	func _init(the_segment: StreetNetwork.Segment, the_candidate: Candidate,
			placed: Array[EventPlan]) -> void:
		segment = the_segment
		candidate = the_candidate
		_bodies = placed

	## The seal's bodies, as they stand on the street.
	func bodies() -> Array[EventPlan]:
		return _bodies

	## What a hard seal's street is held for: the seal, and its noise where that is what shuts the street
	## to her (`EventDef.shuts_a_street_by_its_noise()`).
	func holds_its_street_for() -> Array[HeldStreets.Why]:
		var whys: Array[HeldStreets.Why] = [HeldStreets.Why.SEAL]
		if _bodies.any(func(body: EventPlan) -> bool: return body.row().shuts_a_street_by_its_noise()):
			whys.append(HeldStreets.Why.NOISE)
		return whys

	## What follows an authored seal, which `seal_street()` leaves to its caller: a hard seal's
	## street held on the map, a soft seal's two sidewalks shut.
	func stand_whole(map: CityMap) -> void:
		if candidate.strength == Strength.HARD:
			for why in holds_its_street_for():
				map.hold_segment(segment.key(), why)
		else:
			shut_the_sidewalk(map, true)
			shut_the_sidewalk(map, false)

	## Shuts one pavement of a soft seal to walkers (`CityMap.soft_sealed_tiles()`): both lanes of
	## the near side (`near`, the lower end of the street's cross-section) or of the far one, at the
	## tile its body stands at there, and nothing where none does. `_thin_soft_pairs()` shuts the side of each body it
	## keeps, and a scene recipe's authored soft seal shuts both.
	func shut_the_sidewalk(map: CityMap, near: bool) -> void:
		for body in _bodies:
			var tile := map.world_to_tile(body.placed_at())
			var across := SealPlanner._sidewalk_band_tiles(segment, near, tile.x if segment.horizontal else tile.y)
			if across.has(tile):
				SealPlanner._mark_soft_sealed(map, across)

## **One seal on one street, at the site the day's own pass gives it**: where along the street it
## stands (`_seal_along_tile()`, off any standing tree, or on the pit a fallen tree empties into
## `emptied`), and its bodies there (`_place()`). The one entry both `plan_day()` and a scene
## recipe's authored seal (`SceneRecipeRuntime`) site a seal through, so an authored seal stands
## where the game would stand the same picture. What follows is the caller's: a hard seal's street
## held, a soft seal's pavements shut (`SitedSeal.shut_the_sidewalk()`).
##
## **Stepping off a tree may never step onto the walk.** The street was spared the walk as a whole,
## or at its own midpoint for a walk that answers there (a chain); a tile or two along from there
## can be ground the walk takes, and a seal placed on it would wall the one way through. So the
## moved position is asked the same question of `route`, and a move that would close the walk is
## refused — the seal stands in the tree instead, which is a picture overlapping a picture rather
## than a city with no way through it.
static func seal_street(rows: EventCatalogue, map: CityMap, segment: StreetNetwork.Segment,
		candidate: Candidate,
		route: RouteSource, trees: Dictionary, emptied: Array[Vector2i],
		keeps_the_main_road_open: bool, region: Array[EventPlan] = []) -> SitedSeal:
	var along := _seal_along_tile(rows, map, segment, candidate, trees, emptied,
			keeps_the_main_road_open, route, region)
	if route.walks_the_street(segment, along):
		along = -1
	return SitedSeal.new(segment, candidate, _place(rows, map, segment, candidate, along))

## Whether a seal of `candidate` standing at `along` on `segment` has a body that, with her own
## beside it, covers a cell the walk `route` carries (`RouteSource.carries_a_route()`), on a street
## that holds a tile of an end cell of the walk (`RouteSource.end_tiles()`): the street beside a park
## has the end cell of a route to it at either end, and a seal moved off one end to clear it must not
## stand on the junction box at the other, which a route runs through. With `end_cells_only`, only a
## tile of an end cell counts: the weaker clearance a site falls back to where no site clears the
## whole walk (`_seal_along_tile()`). False on every other street, so a street with no end cell is
## sealed where it always was, and for no route and for a walk with no end cells. The escape's chain has
## end cells only where it goes through a court: the archways' tiles it carries.
static func _covers_the_walk(rows: EventCatalogue, map: CityMap, segment: StreetNetwork.Segment,
		candidate: Candidate, along: int, route: RouteSource, end_cells_only := false) -> bool:
	if route == null:
		return false
	var ends := route.end_tiles()
	if ends.is_empty() or not _holds_an_end_tile(map, segment, ends):
		return false
	return _reaches_a_tile(map, _place(rows, map, segment, candidate, along),
			func(tile: Vector2i) -> bool:
				return ends.has(tile) if end_cells_only else route.carries_a_route(tile))

## Whether a body of `bodies`, with her own beside it, reaches the centre of a tile `counts` answers
## true for.
static func _reaches_a_tile(map: CityMap, bodies: Array[EventPlan], counts: Callable) -> bool:
	for body in bodies:
		for tile in body.shut_ground().tiles_within(map.grid(), Tuning.PLAYER_BODY_RADIUS):
			if bool(counts.call(tile)):
				return true
	return false

## Whether a tile of `ends` stands on `segment` or in the two tiles beyond either end of it, where the
## junction's box holds the cell beside it.
static func _holds_an_end_tile(map: CityMap, segment: StreetNetwork.Segment,
		ends: Dictionary) -> bool:
	for tile in map.rect_tiles(segment.tile_rect().grow(2)):
		if ends.has(tile):
			return true
	return false

## **The picture a street is sealed with, kept clear of the walk's end cells where one is.** `candidate`
## when some site on `segment` has its bodies, with hers beside them, clear of every cell the walk
## carries there (`_covers_the_walk()`), which a street with an end cell at each end denies the pictures
## that reach 3.4 tiles from their middle (the fallen tree, the car crash) and the burst water main; a fallen house front is sited on
## its own (`_a_fall_on()`) and never handed in; otherwise the first of the day's other pictures that does have one, a
## picture of the same strength before any other and the narrowest first. What she meets is the
## narrowest picture the day offers: a line of burnt-out cars in place of a wider hard seal, and where no
## hard picture is narrower (a soft seal's pair reaches less far) a pair of delivery vans, which leaves
## the carriageway open, so that street costs her time instead of being shut.
##
## **Where no picture clears the whole walk, the end cells alone are kept clear**: the same order asked
## again, of a site clear of every tile of every end cell while a body may still reach the edge of a
## junction box a route runs through, as a seal at a street's middle does on any day. That is the case
## of a street with an end cell at one end and a route through the box and into the street at the other, which can leave
## no picture a site clear of both.
##
## **Null where no picture of the day has even that**, a street with an end cell at each end and no
## picture narrow enough to stand between them, and the street carries no seal (`plan_day()`): the end
## cell is the one way onto the park, and a seal over it would shut that way. Leaving a street unsealed
## only adds ground she can reach, so every reachability guarantee stays true (the **city** skill's one
## monotonic exception); it is decided before anything is placed, never a seal taken away. Draws nothing
## from the day's random stream.
##
## **The street the power station's door faces is asked too**, end cell or none: a vehicle too long to stand beside the
## door (`_shuts_the_station_door()`), the moving van, has no site there, and the narrowest of the day's other pictures
## stands in its place. **So is every street a crash is drawn for**, whose onlookers keep out of the ways in
## (`_has_somebody_in_a_way_in()`). Where `keeps_the_road`, only a picture that leaves the road free is asked
## (`_leaves_the_road_free()`).
static func _picture_clear_of_the_walk(rows: EventCatalogue, map: CityMap,
		segment: StreetNetwork.Segment, candidate: Candidate, day: int, street_has_trees: bool,
		on_a_precinct: bool, trees: Dictionary, keeps_the_main_road_open: bool,
		route: RouteSource, region: Array[EventPlan], keeps_the_road := false) -> Candidate:
	# A pair's bodies are as long as their models, so trees on both curbs can leave one no place on any street.
	var may_have_no_site := route != null and not route.end_tiles().is_empty() \
			or _is_the_station_doors_street(map, segment) or candidate.strength == Strength.SOFT \
			or _has_people_beside(rows, candidate)
	if not may_have_no_site or _has_a_site_clear_of_the_walk(rows, map, segment, candidate, trees,
			keeps_the_main_road_open, route, region):
		return candidate
	var pictures := _others_offered(rows, map, segment, candidate, day, street_has_trees, on_a_precinct, keeps_the_road)
	for other in pictures:
		if _has_a_site_clear_of_the_walk(rows, map, segment, other, trees,
				keeps_the_main_road_open, route, region):
			return other
	pictures.push_front(candidate)
	for other in pictures:
		if _has_a_site_clear_of_the_walk(rows, map, segment, other, trees,
				keeps_the_main_road_open, route, region, true):
			return other
	return null

## The day's other pictures `segment` is offered (`offers()`), those as strong as `candidate` before any other and the
## narrowest first; where `keeps_the_road`, only those that leave the road free (`_leaves_the_road_free()`).
static func _others_offered(rows: EventCatalogue, map: CityMap, segment: StreetNetwork.Segment, candidate: Candidate,
		day: int, street_has_trees: bool, on_a_precinct: bool, keeps_the_road := false) -> Array[Candidate]:
	var pictures: Array[Candidate] = []
	for other in candidates():
		if other.id != candidate.id and not _is_a_fall(rows, other) and offers(rows, other, day, street_has_trees, on_a_precinct) \
				and (not keeps_the_road or _leaves_the_road_free(other)):
			pictures.append(other)
	pictures.sort_custom(func(a: Candidate, b: Candidate) -> bool:
		var kin_a := a.strength == candidate.strength
		if kin_a != (b.strength == candidate.strength):
			return kin_a
		return _widest_reach(rows, map, segment, a) < _widest_reach(rows, map, segment, b))
	return pictures

## The pictures of `offered` that shut a whole street and cost her nothing to be near, in the order they stand in.
static func _quiet_ones(rows: EventCatalogue, offered: Array[Candidate]) -> Array[Candidate]:
	return offered.filter(func(other: Candidate) -> bool:
		return other.strength == Strength.HARD and other.def_ids.all(func(id: String) -> bool:
			return not rows.by_id(id).has_a_field()))

## What the day would seal such a street with next (`_pick_candidate()`), read off a copy of `rng`, so that every street
## after it is sealed as it would have been.
static func _what_the_next_number_draws(rows: EventCatalogue, pictures: Array[Candidate], day: int, rng: RandomNumberGenerator,
		street_has_trees: bool, on_a_precinct: bool) -> Candidate:
	var next := RandomNumberGenerator.new()
	next.seed = rng.seed
	next.state = rng.state
	return _pick_candidate(rows, pictures, day, next, street_has_trees, on_a_precinct)

## How far the widest body of `candidate` on `segment` reaches: its blocking radius and her body's.
static func _widest_reach(rows: EventCatalogue, map: CityMap, segment: StreetNetwork.Segment,
		candidate: Candidate) -> float:
	var widest := 0.0
	for body in _place(rows, map, segment, candidate, -1):
		widest = maxf(widest, body.blocking_radius())
	return widest + Tuning.PLAYER_BODY_RADIUS

## Whether some site for `candidate` on `segment` clears the walk there (with `end_cells_only`, its end
## cells alone; `_covers_the_walk()`): a pit for a fallen tree, a tile of the street (not across a
## standing tree) for any other.
static func _has_a_site_clear_of_the_walk(rows: EventCatalogue, map: CityMap,
		segment: StreetNetwork.Segment, candidate: Candidate, trees: Dictionary,
		keeps_the_main_road_open: bool, route: RouteSource, region: Array[EventPlan],
		end_cells_only := false) -> bool:
	if candidate.id == FALLEN_TREE_SEAL_ID:
		return _pit_to_fell(rows, map, segment, candidate, keeps_the_main_road_open, route,
				end_cells_only) != null
	var rect := segment.tile_rect()
	var base: int = rect.position.x if segment.horizontal else rect.position.y
	var count: int = rect.size.x if segment.horizontal else rect.size.y
	for along in range(base, base + count):
		if not _stands_in_something(rows, map, segment, candidate, along, trees, region) \
				and not _covers_the_walk(rows, map, segment, candidate, along, route,
				end_cells_only):
			return true
	return false

## Where along `segment` this seal's bodies stand, as a tile coordinate on the street's own along
## axis — and, for a fallen tree, which pit that empties.
##
## **A seal never stands on a line of tiles across the street that holds a tree** (a row of wrecks, deeper along the street than a
## tile, can still reach the pit on the line beside it), nor a parked vehicle of one on a fixture's foot or in a body of the wall and the
## doors of the `region`, which stand already, nor any vehicle of one across the power station's door. A seal is one of
## the day's bodies like any other (`docs/EVENTS.md`, "Where in the city, and why"), but it does not come through the scheduler's
## candidate ground: `plan_day` puts one on each off-tree street it seals whether or not the scheduler
## would have offered that tile. So the refusal is applied here instead, at the one place a seal's
## site is chosen — the tile nearest the street's own midpoint whose cross-section carries no
## standing tree, searched outward from the middle so an ordinary seal barely moves. A street is
## one block long and the trees' spacing, two blocks and more (`StreetTrees`), allows at most one pit per kerb on it, so
## a clear tile always exists; the midpoint is the fallback rather than a promise.
##
## **The fallen tree is the exception, and it is the exception in the other direction**: it stands
## *on* a pit, which it then empties, so the tree lying in the road is the one missing from the
## row. `emptied` collects those pits for `CityMap.set_seal_tree_pits`.
##
## **A fallen tree stays off the main road's carriageway** (`keeps_the_main_road_open`, every day but
## the escape's): the nearest pit whose bodies' discs (`EventPlan.blocking_radius()`) cover none of
## it, since a pit one tile in from a side street's end puts the disc into the junction box the
## main road's cars cross (`_pit_to_fell()`). A street with no such pit is not offered the fallen tree
## (`plan_day()` leaves it out of `lined`).
##
## **A seal stands clear of the walk where the street lets it** (`route`): the site nearest the middle
## whose bodies, with hers beside them, cover no cell the walk carries (`_covers_the_walk()`), and
## for a fallen tree the nearest pit that clears it, so the end cell of a route to the park beside the
## street stays ground she can stand on. A street with no such site is handed another picture, the
## narrowest of the day with one (`_picture_clear_of_the_walk()`); where no picture has one, the site
## nearest the middle clear of every tile of the end cells, whose bodies may reach the edge of the box at
## the street's other end. `plan_day()` seals no street where no picture has even that, so only a seal
## a scene recipe authors (`seal_street()`) can reach the last fallback, the middle or the nearest pit.
static func _seal_along_tile(rows: EventCatalogue, map: CityMap, segment: StreetNetwork.Segment,
		candidate: Candidate, trees: Dictionary, emptied: Array[Vector2i],
		keeps_the_main_road_open: bool, route: RouteSource = null, region: Array[EventPlan] = []) -> int:
	var rect := segment.tile_rect()
	var base: int = rect.position.x if segment.horizontal else rect.position.y
	var count: int = rect.size.x if segment.horizontal else rect.size.y
	var middle := base + count / 2
	if candidate.id == FALLEN_TREE_SEAL_ID:
		var centre := map.tile_rect_to_world(rect).get_center()
		var pit := _pit_to_fell(rows, map, segment, candidate, keeps_the_main_road_open, route)
		if not pit:
			pit = _pit_to_fell(rows, map, segment, candidate, keeps_the_main_road_open, route, true)
		if not pit:
			pit = _pit_to_fell(rows, map, segment, candidate, keeps_the_main_road_open)
		if pit:
			emptied.append(pit.tile())
			return pit.tile().x if segment.horizontal else pit.tile().y
		return middle
	for end_cells_only: bool in [false, true]:
		for step in count:
			# The middle first, then one tile either side of it, then two, and so on.
			var offset := (step + 1) / 2 * (-1 if step % 2 == 1 else 1)
			var along := middle + offset
			if along < base or along >= base + count:
				continue
			if not _stands_in_something(rows, map, segment, candidate, along, trees, region) \
					and not _covers_the_walk(rows, map, segment, candidate, along, route,
					end_cells_only):
				return along
	return middle

## Takes out of `lined` the streets whose every pit would put a fallen tree's body on the main road's
## carriageway (`_pit_to_fell()`), so no fallen tree is drawn for them.
static func _leave_out_streets_whose_tree_falls_on_the_main_road(rows: EventCatalogue,
		map: CityMap, lined: Dictionary) -> void:
	var fallen := candidate_named(FALLEN_TREE_SEAL_ID)
	for key: Vector3i in lined.keys():
		if not _pit_to_fell(rows, map, map.street_network().by_key(key), fallen, true):
			lined.erase(key)

## The pit a fallen tree on `segment` empties: the one nearest the street's middle, with
## `keeps_the_main_road_open` the nearest one no body of the seal reaches the main road from, and with
## `route` the nearest one whose bodies clear the walk there (`_covers_the_walk()`, with
## `end_cells_only` its end cells alone). Null when the street has no such pit.
static func _pit_to_fell(rows: EventCatalogue, map: CityMap, segment: StreetNetwork.Segment,
		candidate: Candidate, keeps_the_main_road_open: bool,
		route: RouteSource = null, end_cells_only := false) -> Fixture:
	var centre := map.tile_rect_to_world(segment.tile_rect()).get_center()
	for pit in map.fixtures().nearest_first(Fixture.Kind.STREET_TREE, segment.key(), centre):
		var along := pit.tile().x if segment.horizontal else pit.tile().y
		if keeps_the_main_road_open and _covers_the_main_road(rows, map, segment, candidate, along):
			continue
		if not _covers_the_walk(rows, map, segment, candidate, along, route, end_cells_only):
			return pit
	return null

## Whether a seal of `candidate` standing at `along` on `segment` closes ground on the main road's
## carriageway: a body's disc covers some of it.
static func _covers_the_main_road(rows: EventCatalogue, map: CityMap,
		segment: StreetNetwork.Segment, candidate: Candidate, along: int) -> bool:
	for body in _place(rows, map, segment, candidate, along):
		if map.main_road_has_any_of(body.shut_ground().tiles_within(map.grid())):
			return true
	return false

## Whether a seal of `candidate` standing at `along` on `segment` stands in a street tree: one of `trees` is on that line
## of tiles across the street. Or whether a thing of a pair there would pass its house's corner
## (`_would_pass_a_corner()`). Or whether a parked vehicle of the seal, which lies over the tiles either side of it too,
## reaches a tree's pit, a fixture's foot or a body of the wall and the doors of the `region`. Or whether a vehicle of it, a
## burnt-out car included, stands across the power station's door (`_shuts_the_station_door()`), or somebody who looks on
## at it in a way in (`_has_somebody_in_a_way_in()`).
static func _stands_in_something(rows: EventCatalogue, map: CityMap, segment: StreetNetwork.Segment,
		candidate: Candidate, along: int, trees: Dictionary,
		region: Array[EventPlan] = []) -> bool:
	for tile in _cross_section_tiles(segment, along):
		if trees.has(tile):
			return true
	if candidate.strength == Strength.SOFT and _would_pass_a_corner(rows, map, segment, candidate, along):
		return true
	var is_at_the_station := _is_the_station_doors_street(map, segment)
	if candidate.strength == Strength.HARD and not is_at_the_station and not _has_people_beside(rows, candidate):
		return false
	for body in _place(rows, map, segment, candidate, along):
		if _has_somebody_in_a_way_in(map, segment, body):
			return true
		if is_at_the_station and _shuts_the_station_door(map, segment, body):
			return true
		if body.stands_on_its_ground() and _has_no_room_for(map, body, trees, region):
			return true
	return false

## Whether `body`, solid on its model's own ground, has no room where it stands: a street tree or its pit, a fixture's foot
## or one of `standing` is in its way, or the house it leans on is missing. The house's corner is asked where a place is
## picked, of the place alone, before a body is built (`_would_pass_a_corner()`, `_body_in_a_mouth()`).
static func _has_no_room_for(map: CityMap, body: EventPlan, trees: Dictionary, standing: Array[EventPlan]) -> bool:
	if trees.has(map.world_to_tile(body.placed_at())) or _has_no_front_to_lean_on(map, body):
		return true
	if map.fixtures().has_a_pit_under(body.shut_ground().box()) \
			or map.fixtures().has_a_foot_under(BodyStance.of_plan(map, body).pieces()):
		return true
	return standing.any(func(other: EventPlan) -> bool: return body.shares_ground_with(other))

## Whether somebody stands beside a body of `candidate` (`BodySpec.with_people_beside()`), as those who look on at a crash do.
static func _has_people_beside(rows: EventCatalogue, candidate: Candidate) -> bool:
	return candidate.def_ids.any(func(id: String) -> bool:
		return not rows.by_id(id).body().people_beside().is_empty())

## **Whether somebody who stands beside `body` on `segment` is in a way she may have to go in or out by**: before the mouth
## of an alley or an archway (`_mouths_onto()`), behind which are every chalk mark and the calm of a courtyard, or before the
## power station's door, with less than her own width left free there in one piece. A house's door is no such way: nobody
## goes in at one, so he may stand there. False for a body with nobody beside it.
static func _has_somebody_in_a_way_in(map: CityMap, segment: StreetNetwork.Segment, body: EventPlan) -> bool:
	if body.row().body().people_beside().is_empty():
		return false
	var ways: Array[Rect2i] = []
	for mouth: Array[Vector2i] in _mouths_onto(map, segment):
		ways.append(Rect2i(mouth[0], mouth[-1] - mouth[0] + Vector2i.ONE))
	if _is_the_station_doors_street(map, segment):
		ways.append(map.power_station_door_tiles())
	var axis := Vector2.RIGHT if segment.horizontal else Vector2.DOWN
	var ground := body.body_ground()
	return ways.any(func(way: Rect2i) -> bool:
		var strip := map.tile_rect_to_world(way)
		return ground.widest_way_through(strip, axis) < minf(Tuning.PLAYER_BODY_RADIUS * 2.0, axis.dot(strip.size)))

## Whether `segment` is the street the power station's front door faces, which always runs across the screen.
static func _is_the_station_doors_street(map: CityMap, segment: StreetNetwork.Segment) -> bool:
	var street := map.power_station_door_street()
	return street != null and street.key() == segment.key()

## **Whether `body`, a vehicle on the street the power station's door faces, stands across the door or past an end of the
## street.** The door is where the neighbor goes in to work every morning (minty-hedgehog #449), at the middle of its
## street, where a seal stands first. Across it is with no tile of the door's left that she could stand on beside the
## body. A vehicle moved off the door may not reach into the junction instead, over the crossing street's sidewalk, so one
## too long to stand between the two has no place there and the street takes another picture
## (`_picture_clear_of_the_walk()`). The same is asked of what fills its street, a fallen house front's heap among them. False for a
## body that shuts no rectangle.
static func _shuts_the_station_door(map: CityMap, segment: StreetNetwork.Segment, body: EventPlan) -> bool:
	if not body.shuts_a_rectangle():
		return false
	var ground := body.shut_ground()
	var box := ground.box()
	var street := map.tile_rect_to_world(segment.tile_rect())
	if box.position.x < street.position.x or box.end.x > street.end.x:
		return true
	for tile in map.rect_tiles(map.power_station_door_tiles()):
		if not ground.is_within(map.tile_to_world(tile), Tuning.PLAYER_BODY_RADIUS):
			return false
	return true

static func _place(rows: EventCatalogue, map: CityMap, segment: StreetNetwork.Segment,
		candidate: Candidate, along: int) -> Array[EventPlan]:
	if candidate.strength == Strength.HARD:
		return _place_hard(rows, map, segment, candidate.def_ids[0], along)
	return _place_soft(rows, map, segment, _rows_on(candidate, segment), along)

## A hard seal: the named row, repeated across the street's whole width so nothing can slip past
## on either side of it. See `_hard_positions` for how many copies that takes and why the count
## is a function of the row's own `obstructs_within()` rather than a fixed number.
static func _place_hard(rows: EventCatalogue, map: CityMap, segment: StreetNetwork.Segment,
		def_id: String, along: int = -1) -> Array[EventPlan]:
	var def := sealed_variant(rows.by_id(def_id), true)
	var planned: Array[EventPlan] = []
	var positions := _hard_positions(map, segment, def, along)
	for place in positions.size():
		planned.append(EventPlan.new(def.in_a_row_from(positions[0], place), positions[place]))
	return planned

## The public entry point to a **mouth** placement, for a caller outside the candidate list above.
## `RegionPlanner` uses this to build the region wall's own bodies from the `roadblock` row, which
## is not one of this file's seal pictures — the wall is a fact about where a region's
## perimeter runs, not a candidate this pass ever rolls for itself.
##
## **One tile deep, at `at_a`'s end, not the segment's midpoint** — the region wall's own geometry,
## different from `_place_hard`'s: a region boundary is not met the way an ordinary seal is, it
## bounds two regions from one end, and the whole of the segment's ground on the far side of the
## wall stays walkable right up to the one-tile band the wall itself occupies. Where the wall stands
## in from its mouth (below), the strip before it is walked from the near end.
##
## **The row's own shape is overridden to a point** of `Tuning.TILE_SIZE` (32px), so that the row's full
## band (84px either way on a street running across, 104 on one running up) does not reach over a through-alley's
## mouth at the next street along, which it would at the row's own width.
##
## **The bodies stand by the street's bands** (`StreetSpread.by_bands()`): one on each sidewalk and one on the road,
## the same three positions the checkpoint's own door structure stands its hut/gate/hut on, see
## `RegionPlanner`, on a street of any width.
##
## **The middle of three posts no guard.** *(2026-09-25, PLAYTEST-135, statement 8: "maybe four?
## one on each sidewalk. would that cover everything?")* Three bodies at a street's width are
## sidewalk, road, sidewalk — the order `StreetSpread.ROAD` names, which `RegionPlanner._add_door_bodies`
## reads its own road body by — and a crossing's two sidewalk bodies keep the row's own default two guards
## each (`LookSpec.guard_sides()`) while the road body between them draws none, so a crossing posts
## four rather than six. The choice is carried on the placement: `_the_walls_road_body()` builds a
## redraft of the shared def with its look's guard sides emptied —
## `_draw_roadblock()` never has to guess a body's position back out of where it happens to stand.
##
## **The road's body spans its road**, as a door's boom does (`BodySpec.Span.ROAD`), and stays one
## tile in reach along the street, so it lies over no alley's mouth however wide the road is. What
## is left open across the street is the seam between a sidewalk's body and the edges of its own
## sidewalk: half of what the sidewalk is wider than the body, 4px on a sidewalk of 72px and 8px
## on one of 80.
##
## **Where along its street it stands.** Its bodies stand before no way in, over no fixture's foot and in no tree's pit
## where they can: at the mouth, or else the fewest tiles in from the junction at which all three hold, at most
## `WALL_MOST_TILES_IN`, the light or the tree left standing before it. A way in is a house's door (one of
## `house_doors`) or an alley's or archway's mouth (`_shuts_a_way_in()`); the power station's door, in the middle of a
## street at least ten tiles long, is out of a wall's reach. Where no tile it may stand on (`_farthest_in_of_a_wall()`)
## has all three, it takes the fewest tiles in among those that give up the least: a way in is kept open before a
## light's foot is kept clear of, and a light before a tree's pit (`_what_a_wall_spoils()`). A traffic light it then
## stands over is taken down for the day (`lights_in_a_wall()`): the light of the road the wall shuts. A tree stays, in
## the wall.
static func place_hard_on(rows: EventCatalogue, map: CityMap, segment: StreetNetwork.Segment,
		def_id: String, at_a: bool, house_doors: FrontPlaces = null) -> Array[EventPlan]:
	var candidate := rows.by_id(def_id)
	var sealed := sealed_draft(candidate, true)
	# A solid body of a point of `Tuning.TILE_SIZE` is what a body this narrow actually is here,
	# whatever shape the row carries as a catalogue candidate; the rest of what its body says is kept.
	sealed.body(candidate.body().reshaped(GroundShape.point(Tuning.TILE_SIZE)))
	var def := sealed.build()
	var road_def := _the_walls_road_body(def)
	var rule := FixtureGroundRule.new(map)
	var mouths := _mouths_onto(map, segment)
	var best: Array[EventPlan] = []
	var best_spoils := 0
	for tiles_in in _farthest_in_of_a_wall(map, segment, at_a) + 1:
		var planned := _a_wall_in_from_its_mouth(map, segment, at_a, tiles_in, def, road_def)
		var spoils := _what_a_wall_spoils(map, segment, planned, rule, house_doors, mouths)
		if best.is_empty() or spoils < best_spoils:
			best = planned
			best_spoils = spoils
		if spoils == 0:
			break
	return best

## **What `wall`, standing across `segment`, is in the way of**, as one number that is greater for what matters more: 4
## where a body of it leaves her no place before a way in (`_shuts_a_way_in()`), 2 more where one is over a fixture's
## foot, 1 more where one is in a tree's pit. 0 where it is in the way of nothing.
static func _what_a_wall_spoils(map: CityMap, segment: StreetNetwork.Segment, wall: Array[EventPlan],
		rule: FixtureGroundRule, house_doors: FrontPlaces, mouths: Array[Array]) -> int:
	var at_a_way_in := false
	var over_a_foot := false
	var in_a_pit := false
	for body in wall:
		at_a_way_in = at_a_way_in or _shuts_a_way_in(map, segment, body, house_doors, mouths)
		over_a_foot = over_a_foot or map.fixtures().has_a_foot_under(BodyStance.of_plan(map, body).pieces())
		in_a_pit = in_a_pit or rule.stands_in_a_pit(body.row(), body.placed_at(), body.faces())
	return 4 * int(at_a_way_in) + 2 * int(over_a_foot) + int(in_a_pit)

## **Where the traffic lights of `segment` stand that a body of `wall`, the region wall across it, stands over**: what a
## wall that had no tile clear of them takes down for the day (`RegionPlan.take_down_lights()`). The signals keep their
## times; the street's cars never come, since it is held.
static func lights_in_a_wall(map: CityMap, segment: StreetNetwork.Segment, wall: Array[EventPlan]) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for body in wall:
		for light in map.fixtures().under(Fixture.Kind.TRAFFIC_LIGHT, BodyStance.of_plan(map, body).pieces()):
			if segment.tile_rect().has_point(light.tile()) and not found.has(light.place()):
				found.append(light.place())
	return found

## The region wall's three bodies across `segment`, `tiles_in` tiles in from the mouth at `at_a`'s end.
static func _a_wall_in_from_its_mouth(map: CityMap, segment: StreetNetwork.Segment, at_a: bool, tiles_in: int,
		def: EventDef, road_def: EventDef) -> Array[EventPlan]:
	var row := segment.mouth_rect(at_a)
	var inward := Vector2i.RIGHT if segment.horizontal else Vector2i.DOWN
	row.position += inward * (tiles_in if at_a else -tiles_in)
	var positions := StreetSpread.by_bands(map.tile_rect_to_world(row), segment.horizontal, segment.section())
	var planned: Array[EventPlan] = []
	for i in positions.size():
		planned.append(EventPlan.new(road_def if i == StreetSpread.ROAD else def, positions[i]))
	return planned

## **The most tiles in from its mouth a region wall on `segment` may stand**, the mouth being the end it bounds:
## `WALL_MOST_TILES_IN`, short of the street's other end by two tiles, and short of the first alley or archway that opens
## onto the street from that end by a tile more, since its bodies reach into the tiles beside their own and an opening
## before the wall would let her round the region's boundary (`_mouths_onto()`).
static func _farthest_in_of_a_wall(map: CityMap, segment: StreetNetwork.Segment, at_a: bool) -> int:
	var rect := segment.tile_rect()
	var long := rect.size.x if segment.horizontal else rect.size.y
	var farthest := mini(long - 3, WALL_MOST_TILES_IN)
	for mouth: Array[Vector2i] in _mouths_onto(map, segment):
		for tile in mouth:
			var along := tile.x - rect.position.x if segment.horizontal else tile.y - rect.position.y
			farthest = mini(farthest, (along if at_a else long - 1 - along) - 2)
	return maxi(farthest, 0)

## The region wall's own road body: `def` with its posted guards removed on both sides and its body
## as long as the road it stands on is wide, its depth kept (`BodySpec.Span.ROAD`, which the plan
## fits to its street), standing between two sidewalk bodies that keep `def` unchanged. A redraft
## rather than a change of `def` itself: the two sidewalk positions above still hand out the same
## shared def, and giving it no guards would take theirs too.
static func _the_walls_road_body(def: EventDef) -> EventDef:
	var draft := def.redraft()
	draft.look(def.look().guarded_on([] as Array[int]))
	draft.body(def.body().spanning(BodySpec.Span.ROAD))
	return draft.build()

## A soft seal: one body per pavement, put on the lane nearest the kerb, which is where a parked row
## like `delivery_van` is placed, and standing across its pavement as its row does
## (`SidewalkStance`), which shuts it.
static func _place_soft(rows: EventCatalogue, map: CityMap, segment: StreetNetwork.Segment,
		def_ids: Array[String], along: int = -1) -> Array[EventPlan]:
	var middle := map.tile_to_world(_cross_section_tiles(segment, along)[0])
	var planned: Array[EventPlan] = []
	for side in def_ids.size():
		planned.append(_soft_body(rows, map, segment, def_ids[side], side, middle.x if segment.horizontal else middle.y))
	return planned

## Where a soft seal's body stands on one sidewalk of `segment` (`side` 0 for the upper or left one, 1 for the other),
## `along_px` down the street's own axis.
static func _soft_place(map: CityMap, segment: StreetNetwork.Segment, side: int, along_px: float) -> Vector2:
	var lane := map.tile_to_world(_cross_section_tiles(segment)[segment.section().curb_lanes()[side]])
	return Vector2(along_px, lane.y) if segment.horizontal else Vector2(lane.x, along_px)

## The body of the row `id` there.
static func _soft_body(rows: EventCatalogue, map: CityMap, segment: StreetNetwork.Segment, id: String, side: int,
		along_px: float) -> EventPlan:
	var body := EventPlan.new(sealed_variant(rows.by_id(id), false), _soft_place(map, segment, side, along_px))
	# A van of the pair heads the way the traffic beside its own sidewalk goes, so the two head apart.
	PlanBuilder.park_along(map, body)
	return body

## Whether a thing of the pair `candidate` would pass its house's corner with the seal at `along` on `segment`
## (`RowGround.ends_at_its_corners()`), asked of where each would stand, before either is built.
static func _would_pass_a_corner(rows: EventCatalogue, map: CityMap, segment: StreetNetwork.Segment,
		candidate: Candidate, along: int) -> bool:
	var middle := map.tile_to_world(_cross_section_tiles(segment, along)[0])
	var ids := _rows_on(candidate, segment)
	for side in ids.size():
		var at := _soft_place(map, segment, side, middle.x if segment.horizontal else middle.y)
		if not RowGround.ends_at_its_corners(map, rows.by_id(ids[side]).body(), at):
			return true
	return false

## How far along its street a dumpster is moved to stand below a window, in px: a bay and a half.
const _TO_A_WINDOW := 96.0

## **Hangs the chute of each dumpster of `sited` that can have one** (`SidewalkFilling.Picture.hangs_from_a_window()`): it is
## turned to the house at its back and moved along its street, `_TO_A_WINDOW` at most, until its middle is below the nearest
## of `windows` where it has room (`_may_stand_moved()`). One with no such window stands where it stood, without a chute.
static func _hang_the_chutes(map: CityMap, sited: SitedSeal, windows: FrontPlaces, trees: Dictionary,
		route: RouteSource, standing: Array[EventPlan], mouths: Array) -> void:
	var bodies := sited.bodies()
	for i in bodies.size():
		var body := bodies[i]
		if body.row().body().fills_as() == &"":
			continue
		var turned := _turned_to_the_house(body, body.placed_at())
		var stance := BodyStance.of_plan(map, turned)
		if not stance.filling_picture().hangs_from_a_window():
			continue
		var foot := Vector2(stance.center().x, stance.footprint().position.y)
		for x in windows.near(foot, _TO_A_WINDOW):
			var below := _turned_to_the_house(body, body.placed_at() + Vector2(x - foot.x, 0.0))
			if _may_stand_moved(map, sited.segment, below, trees, route, standing, mouths):
				bodies[i] = below
				break

## **Whether `sited` leaves the ways in on its street open, what shuts its street from house to house (`StreetLoop`) moved
## to where it does**: to the place nearest where it was sited that has room for all of its ground (`_may_stand_moved()`: no
## tree, no fixture, clear of both crossing streets' sidewalks) and stands before no house's door and across no alley's mouth
## (`_shuts_a_way_in()`). False where the street has no such place: it is moved to the nearest one with room, if there is
## one, and `plan_day()` asks for another picture (`_in_its_place()`). No other seal is asked: those that shut a street in one
## row are as short along it as a door is wide, and a soft seal's bodies leave the road open.
static func _leaves_the_ways_in_open(map: CityMap, sited: SitedSeal, house_doors: FrontPlaces, trees: Dictionary,
		route: RouteSource, standing: Array[EventPlan]) -> bool:
	return not sited.bodies().any(func(body: EventPlan) -> bool: return body.row().body().loops_as() != &"") \
			or _is_moved_off_the_ways_in(map, sited, house_doors, trees, route, standing)

## **Moves the hard seal `sited` along its street, all its bodies together, to the nearest place where it leaves the ways in
## open**, and answers whether there is one: room for each body (`_may_stand_moved()`), before no house's door and across no
## alley's mouth (`_shuts_a_way_in()`). Where there is none it is moved to the nearest place with room, if there is one.
## What shuts a street from house to house is asked it, and so is every picture that would take its place, which may reach a
## door as well: one of those who look on at a crash stands by the houses. Not the fallen tree, which lies where its pit is.
static func _is_moved_off_the_ways_in(map: CityMap, sited: SitedSeal, house_doors: FrontPlaces, trees: Dictionary,
		route: RouteSource, standing: Array[EventPlan]) -> bool:
	var bodies := sited.bodies()
	var mouths := _mouths_onto(map, sited.segment)
	var with_room: Array[EventPlan] = []
	var is_open := false
	for by in _steps_along(map, sited.segment, bodies[0]):
		var moved := bodies.duplicate()
		if by != Vector2.ZERO:
			for i in bodies.size():
				moved[i] = EventPlan.new(bodies[i].row(), bodies[i].placed_at() + by)
		if moved.any(func(body: EventPlan) -> bool:
				return route.walks_the_street(sited.segment, _tile_along(map, sited.segment, body)) \
						or not _may_stand_moved(map, sited.segment, body, trees, route, standing, [])):
			continue
		is_open = not moved.any(func(body: EventPlan) -> bool:
				return _shuts_a_way_in(map, sited.segment, body, house_doors, mouths))
		if is_open or with_room.is_empty():
			with_room = moved
		if is_open:
			break
	for i in with_room.size():
		bodies[i] = with_room[i]
	return is_open

## **What seals the street of `sited`, a picture that would shut a way in there** (`_leaves_the_ways_in_open()`): the first of
## `in_turn` that shuts the whole street and leaves them all open, moved along it if need be
## (`_is_moved_off_the_ways_in()`). `plan_day()` hands the quiet ones first, the narrowest
## before the others (`_quiet_ones()`), then the one the day would draw next (`_what_the_next_number_draws()`), so that a crash, the
## one loud picture that shuts a street, stands there no more often than the day draws one. Where none does, `sited` stays before
## the door or the mouth.
##
## **It never stays where it has no room** (`has_room` false: in a street tree, on a fixture or in a body of the region's wall,
## `_has_no_room_for()`). `in_turn` then ends in every other picture the day offers the street, the loud one too, and what is
## taken is, in this order, one that shuts the whole street and leaves the ways in open, one that shuts it before a door or a mouth,
## and a pair on the two sidewalks. Null where none of them has a site either: the street is left without a seal, which only
## adds ground she can reach (the **city** skill's one monotonic exception), decided before anything is placed. The pit of a
## fallen tree that is taken goes into `emptied`.
static func _in_its_place(rows: EventCatalogue, map: CityMap, sited: SitedSeal, has_room: bool, in_turn: Array[Candidate],
		route: RouteSource, trees: Dictionary, emptied: Array[Vector2i], keeps_the_main_road_open: bool, house_doors: FrontPlaces,
		region: Array[EventPlan]) -> SitedSeal:
	var segment := sited.segment
	var mouths := _mouths_onto(map, segment)
	var before_a_way_in: SitedSeal = sited if has_room else null
	var emptied_before_it: Array[Vector2i] = []
	for strength: int in [Strength.HARD, Strength.SOFT]:
		for other in in_turn:
			if other.id == sited.candidate.id or other.strength != strength or not _has_a_site_clear_of_the_walk(rows, map,
					segment, other, trees, keeps_the_main_road_open, route, region):
				continue
			var emptied_by_it: Array[Vector2i] = []
			var instead := seal_street(rows, map, segment, other, route, trees, emptied_by_it, keeps_the_main_road_open, region)
			if strength == Strength.SOFT or not instead.bodies().any(func(body: EventPlan) -> bool:
					return _shuts_a_way_in(map, segment, body, house_doors, mouths)) \
					or other.id != FALLEN_TREE_SEAL_ID \
					and _is_moved_off_the_ways_in(map, instead, house_doors, trees, route, region):
				emptied.append_array(emptied_by_it)
				return instead
			if before_a_way_in == null:
				before_a_way_in = instead
				emptied_before_it = emptied_by_it
		if before_a_way_in != null:
			break
	emptied.append_array(emptied_before_it)
	return before_a_way_in

## How far `body` may be moved along `segment` in whole steps and keep its ground clear of both ends, no move first and
## then the nearest.
static func _steps_along(map: CityMap, segment: StreetNetwork.Segment, body: EventPlan) -> Array[Vector2]:
	var street := map.tile_rect_to_world(segment.tile_rect())
	var box := body.shut_ground().box()
	var axis := Vector2.RIGHT if segment.horizontal else Vector2.DOWN
	var back := axis.dot(box.position - street.position)
	var forth := axis.dot(street.end - box.end)
	var found: Array[Vector2] = [Vector2.ZERO]
	for step in range(1, floori(maxf(back, forth) / _MOUTH_STEP) + 1):
		var by := step * _MOUTH_STEP
		if by <= back:
			found.append(-axis * by)
		if by <= forth:
			found.append(axis * by)
	return found

## The tile coordinate `body` stands at on `segment`'s own along axis.
static func _tile_along(map: CityMap, segment: StreetNetwork.Segment, body: EventPlan) -> int:
	var tile := map.world_to_tile(body.placed_at())
	return tile.x if segment.horizontal else tile.y

## Whether `body` on `segment` leaves her no place to stand before a house's door, one of `house_doors`, or in one of the
## `mouths` that open onto it (`_mouths_onto()`).
static func _shuts_a_way_in(map: CityMap, segment: StreetNetwork.Segment, body: EventPlan,
		house_doors: FrontPlaces, mouths: Array[Array]) -> bool:
	var ground := body.body_ground()
	if house_doors != null and segment.horizontal:
		var box := ground.box(Tuning.PLAYER_BODY_RADIUS)
		var front := map.tile_rect_to_world(segment.tile_rect()).position.y
		for x in house_doors.near(Vector2(box.get_center().x, front), box.size.x * 0.5):
			if ground.is_within(Vector2(x, front + Tuning.PLAYER_BODY_RADIUS), Tuning.PLAYER_BODY_RADIUS):
				return true
	return mouths.any(func(mouth: Array[Vector2i]) -> bool:
		return mouth.all(func(tile: Vector2i) -> bool:
			return ground.is_within(map.tile_to_world(tile), Tuning.PLAYER_BODY_RADIUS)))

## The mouths of the alleys and archways that open onto `segment`, each as the tiles of the street before it.
static func _mouths_onto(map: CityMap, segment: StreetNetwork.Segment) -> Array[Array]:
	var rect := segment.tile_rect()
	var along := Vector2i.RIGHT if segment.horizontal else Vector2i.DOWN
	var across := Vector2i.ONE - along
	var long := rect.size.x if segment.horizontal else rect.size.y
	var found: Array[Array] = []
	for far: bool in [false, true]:
		var first := rect.position + (across * (rect.size - Vector2i.ONE) if far else Vector2i.ZERO)
		var to_the_house := across if far else -across
		var mouth: Array[Vector2i] = []
		for n in long + 1:
			if n < long and Tile.is_alley(map.tile_at(first + along * n + to_the_house)):
				mouth.append(first + along * n)
			elif not mouth.is_empty():
				found.append(mouth)
				mouth = [] as Array[Vector2i]
	return found

static func _turned_to_the_house(body: EventPlan, at: Vector2) -> EventPlan:
	var turned := EventPlan.new(body.row(), at)
	turned.face(Vector2.UP)
	return turned

## Whether `body` of a seal on `segment` may stand moved along it: room there (`_has_no_room_for()`), clear of both
## junctions, of the power station's door and of every cell the walk carries, nobody beside it in a way in
## (`_has_somebody_in_a_way_in()`), and, at a mouth of the tutorial's walk (each of
## `mouths` whether it is the street's `a` end), still met within the half of the street nearest it. A dumpster moved to a
## window keeps to its house by the clearance from the junctions, which is more than it draws past its ground.
static func _may_stand_moved(map: CityMap, segment: StreetNetwork.Segment, body: EventPlan, trees: Dictionary,
		route: RouteSource, standing: Array[EventPlan], mouths: Array) -> bool:
	var street := map.tile_rect_to_world(segment.tile_rect())
	var box := body.shut_ground().box()
	var axis := Vector2.RIGHT if segment.horizontal else Vector2.DOWN
	var from_a := axis.dot(box.position - street.position)
	var from_b := axis.dot(street.end - box.end)
	if minf(from_a, from_b) < Tuning.PLAYER_BODY_RADIUS:
		return false
	for at_a: bool in mouths:
		if (from_a if at_a else from_b) > axis.dot(street.size) * 0.5 + Tuning.PLAYER_BODY_RADIUS:
			return false
	if _has_no_room_for(map, body, trees, standing) or _has_somebody_in_a_way_in(map, segment, body) \
			or _is_the_station_doors_street(map, segment) and _shuts_the_station_door(map, segment, body):
		return false
	return not _reaches_a_tile(map, [body], func(tile: Vector2i) -> bool:
			return route != null and route.carries_a_route(tile))

## Whether `body` leans on a house (`SidewalkFilling.Picture.leans_on_a_front()`) and has none at its back all along it, or
## stands on a sidewalk that shows no front, so that there is no picture of it there.
static func _has_no_front_to_lean_on(map: CityMap, body: EventPlan) -> bool:
	if body.row().body().fills_as() == &"":
		return false
	var stance := BodyStance.of_plan(map, body)
	if not SidewalkFilling.of(body.row().body().fills_as()).stands_at(stance.sidewalk_place()):
		return true
	if not stance.filling_picture().leans_on_a_front():
		return false
	var ground := stance.footprint()
	var behind := Rect2(ground.position + Vector2(0.0, -1.0), Vector2(ground.size.x, 1.0))
	match stance.sidewalk_place():
		SidewalkFilling.Place.LEFT:
			behind = Rect2(ground.position + Vector2(-1.0, 0.0), Vector2(1.0, ground.size.y))
		SidewalkFilling.Place.RIGHT:
			behind = Rect2(Vector2(ground.end.x, ground.position.y), Vector2(1.0, ground.size.y))
	var first := map.world_to_tile(behind.position)
	var last := map.world_to_tile(behind.end - Vector2(0.5, 0.5))
	for x in range(first.x, last.x + 1):
		for y in range(first.y, last.y + 1):
			if map.tile_at(Vector2i(x, y)) != GameEnums.TileType.BUILDING:
				return true
	return false

## The final pass: drop one body of `SEAL_THINNING_FRACTION` of the day's soft pairs, so a
## wrong turn stays open long enough to be taken and discovered. *(Playtest 22, finding 6: "removing
## some obstacles randomly might lead the player down a bad path until they return to the actual
## path because they get stuck otherwise. this makes the actual path the player takes feel more
## organic, self-chosen, and earned.")*
##
## **Soft pairs only, by construction — never a hard seal or an alley mouth**, because neither is
## ever collected into `pairs`: `plan_day` only appends a `Strength.SOFT` placement here, and the
## hard and alley-mouth ones go straight into the day's plan untouched.
##
## **Drops one body of the pair, not the pair** — the smaller of the two readings `docs/TODO.md`
## names, taken because it is the one where the street still *looks* obstructed from the near side:
## an ordinary street with something on it, rather than a gate somebody visibly opened. The other
## body is never touched, so the pavement it stands on reads exactly as it did before. The
## alternative — drop the whole pair — is named there as cheap to pick instead if this reads as too
## subtle against a played day.
##
## **This is a removal pass and does not rediscover `CLAUDE.md`'s rule against repairing
## placements.** That rule guards against a later pass invalidating an earlier one's guarantee —
## the failure mode is a repair a reader cannot see was needed, resting a guarantee on code nothing
## checks. Removal cannot do that here: every guarantee the sealing carries
## (`tests/test_seals.gd`) is about *reaching* somewhere, and dropping a barrier only adds reachable
## ground, never takes it away. A pass that only ever removes obstruction is the one case `CLAUDE.md`
## names as safe.
##
## The pair of a closed street (`_is_closed()`) is drawn like the others and not kept: its barriers shut it.
static func _thin_soft_pairs(map: CityMap, pairs: Array, rng: RandomNumberGenerator) \
		-> Array[EventPlan]:
	var kept: Array[EventPlan] = []
	for sited: SitedSeal in pairs:
		var pair := sited.bodies()
		var stands := not _is_closed(map, sited.segment.key())
		if pair.size() == 2 and rng.randf() < SEAL_THINNING_FRACTION:
			var side := rng.randi_range(0, 1)
			if not stands:
				continue
			kept.append(pair[side])
			sited.shut_the_sidewalk(map, side == 0)
		elif stands:
			kept.append_array(pair)
			sited.shut_the_sidewalk(map, true)
			sited.shut_the_sidewalk(map, false)
	return kept

## Whether a road closure shuts the street `key` today. **No seal stands on such a street**: its barriers shut it at both ends, and
## a restaurant or a stall behind them would have come there through nothing (PLAYTEST-49, "inside fully blocked streets (eg tree)
## restaurants etc can still spawn which is silly").
static func _is_closed(map: CityMap, key: Vector3i) -> bool:
	return map.held_streets().is_for(key, HeldStreets.Why.CLOSURE)

## Both walker-lane tiles of one pavement side of `segment` — the whole width of it, not
## only the one a soft seal's own body stands on, so a walker on either lane of that pavement is
## shut out of it rather than only the one nearest the kerb. `near` is `side_a` in `_place_soft`'s
## own naming — the lower end of `_cross_section_tiles`' lattice order — and `false` is `side_b`.
static func _sidewalk_band_tiles(segment: StreetNetwork.Segment, near: bool,
		along: int = -1) -> Array[Vector2i]:
	var tiles := _cross_section_tiles(segment, along)
	if near:
		return tiles.slice(0, segment.section().road_start())
	return tiles.slice(segment.section().road_end())

static func _mark_soft_sealed(map: CityMap, tiles: Array[Vector2i]) -> void:
	for tile in tiles:
		map.seal_soft_tile(tile)

## A candidate's def, made safe to place as a seal rather than roll as an event. See the class
## doc for why the scar and the finish-spawn are stripped unconditionally, on every candidate,
## rather than only on the ones known to carry one today — a ninth candidate gets the same
## protection without anybody having to remember to ask for it.
##
## **Public rather than the file-private helper it started as**, because `RegionPlanner` needs the
## same protection for the region door's own hut and gate bodies, which are not one of this
## file's own candidates — see `place_hard_on()` and `RegionPlanner._alley_mouth_wall_body()`, which
## both go through `sealed_draft()`, for the precedent, and
## `RegionPlanner._add_door_bodies` for the new callers.
static func sealed_variant(def: EventDef, suppress_recenter: bool) -> EventDef:
	return sealed_draft(def, suppress_recenter).build()

## The draft of `sealed_variant()`, for a caller that changes a part of the sealed row too and
## builds it once.
##
## **The body's pieces matter here more than anywhere**, because this is the only path a crash is
## ever placed by: a copy that lost them would fall back to one body spanning the whole street,
## and nothing would fail — it would seal the gaps its picture shows. A redraft carries the row's
## body (`BodySpec`), pieces included.
static func sealed_draft(def: EventDef, suppress_recenter: bool) -> EventDraft:
	var draft := def.redraft()
	draft.aftermath(Aftermath.none())
	if suppress_recenter and (def.sidewalk_lane() == EventDef.Pavement.ANY
			or def.sidewalk_lane() == EventDef.Pavement.PARKED):
		draft.in_the_lane(EventDef.Pavement.AT_THE_KERB)
	return draft

## The street's own cross-section, one tile per lane: sidewalk, sidewalk, road, road, sidewalk,
## sidewalk in lattice order, whichever axis the street runs on. `along` is the tile on the
## street's own along axis to take it at — `-1` for the middle of the block, which is where a seal
## stands unless a street tree is in the way (`_seal_along_tile`).
static func _cross_section_tiles(segment: StreetNetwork.Segment,
		along: int = -1) -> Array[Vector2i]:
	var rect := segment.tile_rect()
	var tiles: Array[Vector2i] = []
	if segment.horizontal:
		var x: int = along if along >= 0 else rect.position.x + rect.size.x / 2
		for row in rect.size.y:
			tiles.append(Vector2i(x, rect.position.y + row))
	else:
		var y: int = along if along >= 0 else rect.position.y + rect.size.y / 2
		for column in rect.size.x:
			tiles.append(Vector2i(rect.position.x + column, y))
	return tiles

## Where a hard seal's bodies stand (`StreetSpread.of_a_row()`), spaced so that they close the street edge to edge: the
## burnt-out cars end to end, touching, with what is left over of the street at the two walls, and every other row so
## that its circles cover it
## with no gap between them — the geometry a single `obstructs_within()` cannot promise on its own (a
## `barricade` at 62px reaches 124 of a street of 240 or 288, about half of it and not all of it).
##
## **The count is a function of the row's own radius, not a constant.** `copies` is the fewest
## bodies whose circles still touch their neighbours across the whole width, so a wider or
## narrower future hard candidate gets exactly the coverage its own `obstructs_within()` calls for —
## the count is derived, never chosen per row, which is the whole of what "generic over the
## candidate list" asks for here.
##
## Positioned in world space directly rather than snapped to a tile, and paired with
## `sealed_variant`'s pavement-side override: `EventInstance`'s own auto-centring would otherwise
## collapse two of these onto the same pavement-band midpoint and reopen the gap this exists to
## close.
## `along` narrows the rect to one tile on the street's own along axis, so the bodies land on the
## tile `_seal_along_tile` chose rather than on the street's midpoint; `-1` keeps the whole
## segment, whose along midpoint is the same thing when no street tree is in the way. The cross
## axis — the one the row actually covers — is untouched either way, which is why the
## edge-to-edge guarantee is unaffected by moving a seal a tile down the street.
static func _hard_positions(map: CityMap, segment: StreetNetwork.Segment,
		def: EventDef, along: int = -1) -> Array[Vector2]:
	var rect := segment.tile_rect()
	if along >= 0:
		rect = Rect2i(Vector2i(along, rect.position.y), Vector2i(1, rect.size.y)) \
				if segment.horizontal \
				else Rect2i(Vector2i(rect.position.x, along), Vector2i(rect.size.x, 1))
	return StreetSpread.of_a_row(map.tile_rect_to_world(rect), segment.horizontal, def.body())

# ----------------------------------------------------------------------- alleys ---

## Seals the mouths of every through-alley the walk does not reach
## (`RouteSource.reaches_the_alley()`: on a day, one that touches the tree at neither end) — and
## only a `ALLEY_MOUTH_SEAL_CHANCE` fraction of those, rolled once per qualifying alley, and on a
## day the region wall stands (`DaySpec.region_wall_stands()`) that fraction times
## `GATEHOUSE_DAY_SEAL_SHARE`, unless the spec seals every alley off the walk
## (`DaySpec.seals_off_every_other_street()`, the escape's), which rolls nothing. See the class
## doc, "What alleys are for" — the smallest reading of a detail the design leaves open, taken
## rather than guessed at: an alley that touches the corridor at either end is kept open outright
## (the way round a wall), and one that touches it at neither is a *candidate* to be walled at both
## ends rather than left as a shortcut between two sealed streets. **A candidate, not a certainty**
## — *(playtest 25, finding 5: "the probability of blocking off alleys should be way lower")* —
## since walling every one of them, every day, is what made an alley read as closed off wholesale
## rather than as the occasional exception the design wants.
##
## **On the day she walks the tutorial route, every through-alley mouth on a lesson street is
## walled, with no roll** (`TutorialRoute.alley_mouths()`): such an alley touches the tree, so
## the ordinary rule leaves it open, and past the route's first block it would be a way off the
## route no seal closes. Its other mouth is left as the day would leave it, which is open, since
## the alley reaches the tree.
static func _seal_alley_mouths(rows: EventCatalogue, map: CityMap, route: RouteSource,
		spec: DaySpec, rng: RandomNumberGenerator, skip: Dictionary = {},
		tutorial: TutorialRoute = null, doors: Array[EventPlan] = []) -> Array[EventPlan]:
	var planned: Array[EventPlan] = []
	var day := spec.day_number()
	var def_id := _alley_mouth_def(rows, _pictures_for(spec), day)
	if def_id == "":
		return planned
	var mouth_draft := sealed_draft(rows.by_id(def_id), true)
	var fills_as := rows.by_id(def_id).body().fills_as()
	if fills_as != &"":
		# As wide as the alley, where it is a sidewalk's width on a street.
		mouth_draft.body(BodySpec.filling_a_sidewalk(fills_as, 2.0 * alley_mouth_body_reach(map.lattice(), false),
				2.0 * alley_mouth_body_reach(map.lattice(), true)).walked_round().parked())
	var mouth_def := mouth_draft.build()
	var every := spec.seals_off_every_other_street()
	# On a day the region wall stands, the same share `_seals_this_street` keeps of the streets,
	# folded into the one roll each qualifying alley already gets rather than rolled a second time.
	var chance := ALLEY_MOUTH_SEAL_CHANCE
	if spec.region_wall_stands():
		chance *= GATEHOUSE_DAY_SEAL_SHARE
	# The tutorial route's alley mouths on its lesson streets, by alley, each with which mouth.
	var on_the_route := {}
	if tutorial != null:
		for mouth in tutorial.alley_mouths():
			var alley: Rect2i = mouth[0]
			if not on_the_route.has(alley.position):
				on_the_route[alley.position] = []
			var ends: Array = on_the_route[alley.position]
			ends.append(bool(mouth[1]))
	for rect in map.alley_lots():
		# A through-alley can be built over by a later generation pass (`CityGenerator.
		# _make_the_pair_solid`), which does not retract it from `CityMap.alley_lots()` — so the ground is
		# checked rather than trusted.
		if map.tile_at(rect.position) != GameEnums.TileType.ALLEY:
			continue
		# A crossing alley — one whose two mouths open onto two different regions' ground — is
		# `RegionPlanner`'s and nobody else's: it is already a door or a wall in today's region
		# plan, and `skip` is how the caller says so. See `SealPlanner.plan_day`'s own doc on the
		# two kinds of key `skip` carries.
		if skip.has(rect.position):
			continue
		var vertical := rect.size.x < rect.size.y
		if on_the_route.has(rect.position):
			var walled: Array = on_the_route[rect.position]
			for at_start: bool in walled:
				planned.append(_alley_mouth_plan(map, rect, vertical, at_start, mouth_def, doors))
			continue
		if route.reaches_the_alley(map, rect):
			continue
		# The roll is per qualifying alley, after the walk already decided which alleys are
		# candidates at all — so the fraction is of "alleys that would have been sealed", not of
		# every alley in the city.
		if not every and rng.randf() >= chance:
			continue
		planned.append(_alley_mouth_plan(map, rect, vertical, true, mouth_def, doors))
		planned.append(_alley_mouth_plan(map, rect, vertical, false, mouth_def, doors))
	return planned

## The one-tile-deep rect at one end of a through-alley, its end row: the mouth a barrier, hard or
## soft, stands at unless a door beside it moves it a tile deeper (`_alley_mouth_body_rect()`).
## Public because the tutorial route and the tests ask for the end row itself.
static func alley_mouth_rect(rect: Rect2i, vertical: bool, at_start: bool) -> Rect2i:
	if vertical:
		var y := rect.position.y if at_start else rect.end.y - 1
		return Rect2i(Vector2i(rect.position.x, y), Vector2i(rect.size.x, 1))
	var x := rect.position.x if at_start else rect.end.x - 1
	return Rect2i(Vector2i(x, rect.position.y), Vector2i(1, rect.size.y))

## The widest body the mouth of an alley running up the screen where `vertical`, and across it where not, takes: half
## the alley's width, `Tuning.ALLEY_WIDTH_TILES` tiles of a block (32px on the game's). A seal's mouth row is never
## wider (`_widest_that_fits_a_mouth()`) and the region wall's mouth body is cut to exactly this
## (`RegionPlanner._alley_mouth_wall_body`).
static func alley_mouth_body_reach(lattice: StreetLattice, vertical: bool) -> float:
	var tile := lattice.sizes().tile()
	return Tuning.ALLEY_WIDTH_TILES * (tile.x if vertical else tile.y) / 2.0

## **The one-tile-deep rect a body at one end of a through-alley stands in, clear of today's
## doors**: the alley's end row (`alley_mouth_rect()`), or the row one tile deeper into the alley
## where a body of `alley_mouth_body_reach()` at the end row would overlap one of `doors`' bodies.
##
## **A main-road door is what moves it.** Its gatehouses stand `RegionPlanner.MAIN_ROAD_DOOR_INSET`
## (2) tiles in from the junction, at the middle of the sidewalk, and a through-alley opens as many tiles from
## the junction as a house has rows at the least (`CityGenerator._alley_rect()`): four on the game's sizes, clear of
## it, and two in a run started on houses of two rows, where an alley's end row can lie
## 58px from a gatehouse, inside the two bodies' 64px. One tile deeper it is 89px away. A door off
## the main road stands on its mouth row, where no alley opens, and never moves one. The rule is the
## bodies' distance rather than the main road's name, so any door standing beside an alley's mouth
## moves it the same way, and so does a parked vehicle of a seal among `doors` whose ground the body at the end row would
## stand in (`EventPlan.body_ground()`). The region wall's body asks here, and a seal's that is round; one that fills the
## alley (`SidewalkFilling`) begins at the alley's edge and asks with its own rectangle (`_alley_mouth_plan()`).
## The alley stays shut at that end and the end row is left open, a nook of the
## sidewalk.
static func _alley_mouth_body_rect(map: CityMap, rect: Rect2i, vertical: bool, at_start: bool,
		doors: Array[EventPlan]) -> Rect2i:
	var mouth := alley_mouth_rect(rect, vertical, at_start)
	var at := map.tile_rect_to_world(mouth).get_center()
	var reach := alley_mouth_body_reach(map.lattice(), vertical)
	for door in doors:
		if door.body_ground().overlaps(ShutGround.disc(at, reach)) if door.stands_on_its_ground() \
				else door.obstructs_within() > 0.0 \
				and at.distance_to(door.placed_at()) < door.obstructs_within() + reach:
			var inward := Vector2i.DOWN if vertical else Vector2i.RIGHT
			mouth.position += inward if at_start else -inward
			return mouth
	return mouth

static func _alley_mouth_plan(map: CityMap, rect: Rect2i, vertical: bool, at_start: bool,
		def: EventDef, doors: Array[EventPlan]) -> EventPlan:
	if def.body().fills_as() == &"":
		return EventPlan.new(def, map.tile_rect_to_world(_alley_mouth_body_rect(map, rect, vertical, at_start, doors)).get_center())
	var mouth := alley_mouth_rect(rect, vertical, at_start)
	var plan := _filling_from(map, mouth, vertical, at_start, def)
	if doors.any(func(door: EventPlan) -> bool: return plan.shares_ground_with(door)):
		var inward := Vector2i.DOWN if vertical else Vector2i.RIGHT
		mouth.position += inward if at_start else -inward
		return _filling_from(map, mouth, vertical, at_start, def)
	return plan

## `def`, which fills an alley from wall to wall, begun at the outer edge of `mouth`, the row of tiles at the alley's
## `at_start` end: what is longer than the row goes on into the alley and not out of it. Its front looks out of the
## alley, at whoever comes along the street.
static func _filling_from(map: CityMap, mouth: Rect2i, vertical: bool, at_start: bool, def: EventDef) -> EventPlan:
	var out := Vector2.UP if vertical else Vector2.LEFT
	var row := map.tile_rect_to_world(mouth)
	var draft := def.redraft()
	draft.body(def.body().as_wide_as(row.size.x if vertical else row.size.y))
	var as_wide := draft.build()
	var centred := EventPlan.new(as_wide, row.get_center())
	centred.face(out if at_start else -out)
	var ground := centred.shut_ground().box()
	var before := row.position - ground.position if at_start else row.end - ground.end
	var plan := EventPlan.new(as_wide, centred.placed_at() + (Vector2(0.0, before.y) if vertical else Vector2(before.x, 0.0)))
	plan.face(centred.faces())
	return plan

## The public entry point to the same alley-mouth placement, for `RegionPlanner`'s own crossing-
## alley wall — one body per mouth, of the sealed roadblock row `def` (`sealed_draft()`) rather
## than of this file's own candidate list, the same relationship `place_hard_on` has to
## `_place_hard`. Clear of `doors` the same way (`_alley_mouth_body_rect()`).
static func alley_mouth_wall(map: CityMap, rect: Rect2i, vertical: bool, at_start: bool,
		def: EventDef, doors: Array[EventPlan]) -> EventPlan:
	return _alley_mouth_plan(map, rect, vertical, at_start, def, doors)

## The row of `pictures` that best fills a two-tile alley mouth today — the widest
## `obstructs_within()` among today's eligible rows, since a wider body leaves less of the mouth's own
## 64px open beside it, and never one wider than the mouth (`_widest_that_fits_a_mouth()`). Generic
## over the candidate list for the same reason `_place` is: a future candidate with a wider row
## simply wins this pick on the days it is eligible.
##
## **The soft rows, where the pictures have any**, since they are sidewalk-sized: a day's
## alley-mouth rows are its soft seals. Pictures that seal hard only — the escape's, sized for a
## street — offer every row, and fitting the mouth is what keeps the widest of them out of the
## buildings either side: the collapsed frontage stood its six tiles of timber across a two-tile
## alley and over the roofs. *(Inbox #785 in minty-lemur, 2026-10-18: "does the escape use the same
## placement rules as the regular game? it doesn't seem like it does. it should, though. I saw wood
## on the roof for example")*
static func _alley_mouth_def(rows: EventCatalogue, pictures: Array[Candidate],
		day: int) -> String:
	var any_soft := false
	for candidate in pictures:
		any_soft = any_soft or candidate.strength == Strength.SOFT
	var ids: Array[String] = []
	for candidate in pictures:
		if any_soft and candidate.strength != Strength.SOFT:
			continue
		for id in candidate.def_ids:
			var def := rows.by_id(id)
			if def and day >= def.own_first_day():
				ids.append(id)
	for id in ids:
		# As wide as what it fills, a mouth as well as a sidewalk, and shut whichever way it is met.
		if rows.by_id(id).body().fills_as() != &"" and SidewalkFilling.of(rows.by_id(id).body().fills_as()).turns():
			return id
	return _widest_that_fits_a_mouth(rows, ids)

## Of `ids`, the row with the widest `obstructs_within()` whose body still fits a through-alley's
## mouth, the narrower of the two ways an alley runs — `Tuning.ALLEY_WIDTH_TILES` across, so twice its radius no wider than that — or `""` when
## none does. The first of equals, in `ids`' own order.
static func _widest_that_fits_a_mouth(rows: EventCatalogue, ids: Array[String]) -> String:
	var mouth := 2.0 * minf(alley_mouth_body_reach(rows.lattice(), true), alley_mouth_body_reach(rows.lattice(), false))
	var best_id := ""
	var best_radius := 0.0
	for id in ids:
		var def := rows.by_id(id)
		if not def or def.obstructs_within() * 2.0 > mouth:
			continue
		if def.obstructs_within() > best_radius:
			best_radius = def.obstructs_within()
			best_id = id
	return best_id
