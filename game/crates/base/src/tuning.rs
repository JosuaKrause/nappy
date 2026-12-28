//! Central balance table. Every gameplay constant lives here so tuning is one file.
//!
//! See docs/MECHANICS.md for the reasoning behind these numbers.
//!
//! Replaces `src/autoload/tuning.gd`.

use crate::floats::{clampf, lerpf, maxf};
use crate::words::fixed;
use crate::{Cell, Vec2, VehicleFootprint, field, pursuit, vehicle_footprint};

/// Steps of the game in a second, each `1.0 / STEPS_PER_SECOND` long whatever the pictures do: the old project's physics
/// ticks. A phone that falls behind takes fewer steps, never longer or shorter ones.
pub const STEPS_PER_SECOND: i64 = 30;

/// How fast she walks, in px of ground a second, whichever way she goes: a block and the street beside it in
/// 4.9 s across the screen and 5.0 up it. *(inbox #2566 in fluffy-koala, the player, after playing it: "I do
/// like the overall horizontal speed though"; and "the horizontal and vertical block walking time should be the
/// same", inbox #2565.)* What is timed to her walk is worked out from it, or says beside itself why it is not.
pub const WALK_SPEED: f64 = 124.2;

/// How fast she runs: 1.83 times her walk. *(PLAYTEST-27: "there should only ever be one speed (plus a second
/// via running)".)*
pub const RUN_SPEED: f64 = 226.8;

/// How quickly she gets up to speed, in px a second each second: a walk from standing in 0.13 s. In proportion
/// to her speeds, so a tap of a key moves her as many of the city's tiles as its length says and no more.
pub const ACCELERATION: f64 = 945.0;

/// How quickly she slows, in px a second each second, whether she lets go or is steered aside or back the way
/// she came (`quickness()`): down from a walk in 0.08 s, and round from a walk into a run the other way in 0.32
/// s, which every chase's answer is counted with. **What counts here is the ground it takes**, 5 px from a
/// walk: what comes at her closes at a multiple of her speeds, so a turn that takes more ground is a late
/// answer that is caught.
pub const FRICTION: f64 = 1640.0;

/// Below this speed the player counts as idle (sleepiness drains).
pub const IDLE_SPEED_THRESHOLD: f64 = 12.0;

pub const METER_MAX: f64 = 100.0;

/// The pitch these three make together is the whole loop: **an ordinary street makes real progress and never
/// enough.** A whole day of clean street walking reaches 88% of the meter (a 210s day at this rate —
/// `DAY_LENGTH_SECONDS`), so the walk out is worth something and the walk out alone can never finish. Only calm
/// ground can, which is what stops a day being winnable by circling the doorstep and the city being decoration.
///
/// `tests/test_meters.gd` holds both halves in terms of `day_length()` rather than in numbers, so a change to
/// the length of a day cannot quietly make the street sufficient again.
pub const SLEEPINESS_GAIN_WALKING: f64 = 0.42;

/// How much faster calm ground fills the meter than an ordinary street. A four-block zone is **11.9s from
/// empty**, against a whole day of clean pavement reaching three quarters of the bar.
///
/// Deliberately generous once the park is reached, because **the day is meant to be lost on the way there and
/// not in it.** That makes this the constant that decides whether a day is winnable at all once she arrives,
/// and it is why it moves whenever the walk out gets harder: leaving the reward the same length while adding to
/// the journey turns a park from a reward into a wait, and a calm stretch that reads as a wait is the failure
/// this number exists to prevent.
///
/// It also has to be visibly faster than the pavement, not merely faster. A small multiple of a rate nobody can
/// see does not read as a reward at all.
///
/// **Its other end is the walk across the park**: one walk from corner to corner of a four-block zone, 11.0s at
/// her walk, may not fill the meter by itself, or arriving is the whole game. So a zone that grows, or a slower
/// walk, asks a lower number here, and a faster one bears a higher (`tests/test_generator.gd` holds it, for
/// every shape of zone).
pub const SLEEPINESS_CALM_ZONE_MULTIPLIER: f64 = 20.0;

/// While excitement is at or above this, sleepiness is frozen.
pub const EXCITEMENT_CALM_THRESHOLD: f64 = 35.0;

/// A sleeping baby woken above this goes back to AWAKE.
pub const EXCITEMENT_WAKE_THRESHOLD: f64 = 60.0;

/// **The bar has to be seen falling on ground with nothing on it.** The walking rate is set from a *net*
/// measurement rather than from taste: the quietest ordinary pavement with the day's own crowd on it and
/// nothing authored in range loads about 2.5/s, so this is what is left over, and what is left over is what the
/// player watches. At 6.0 a quiet street nets about 3.8/s downward — a full meter in a little over twenty-five
/// seconds of walking — where 3.5 left 1.2/s and eighty-five seconds, which reads as a bar that is not moving.
///
/// **Its ceiling is the catalogue, and it is close.** A row costs more to walk through than around exactly
/// while its mean emission along the line beats this number, and the two quietest rows that still have to cost
/// — `busker` and `alley_mouse` — mean 6.71 and 6.75. Above about 6.7 they turn free and the catalogue loses
/// two rows rather than gaining a rate; `tests/test_events_costs.gd` is what says so out loud.
pub const EXCITEMENT_DECAY_WALKING: f64 = 6.0;

/// What a `chatting_mother` conversation adds over its whole `detains_for()`, while the baby is awake —
/// "consumes 25%" in the player's own words (`docs/playtests/PLAYTEST-18.md` finding 4, read as *adds 25
/// points*, because the same sentence calls the awake case an overstimulation risk). Divided by `detains_for()`
/// for the flat per-second rate a captured player is charged while she is inside the conversation; zero while
/// asleep, which is what makes it a *pure* time loss then — see `EventInstance::current_intensity()`.
pub const CHAT_EXCITEMENT: f64 = 25.0;

/// Points of the meter a source has to be *projected* to net her over `EXPECTED_IMPACT_HORIZON`, beyond what it
/// already lands, before it earns an amber caret: the projection carries her on walking the way she is
/// (PLAYTEST-115 7), and a thing already landing on her with nothing about to change has no gain and carries
/// none, but for the one exception of a pursuer whose catch is a stop, whose stop is counted whole when he is
/// about to land it (`ExcitementSource::expected_impact_at()`) — and the same points a source's halo rim reads
/// fully red once it has *actually* landed them. One number for both directions, because an amount means the
/// same thing whether it already happened or is about to. *(2026-09-08, the player, on a five-second horizon
/// and a line at 40 of the 100-point meter: "both sound good to me".)*
///
/// The rule is about **expected impact**, not about whether a danger changes over time or what a row is
/// declared to cost on paper — asking either of those marks a burning building and not the fire engine that
/// made it, or a pedestrian who never does. See `ExcitementSource::expected_impact_at()` and
/// `EventLook::_wants_a_mark()`.
pub const EXPECTED_IMPACT_POINTS: f64 = METER_MAX * 0.4;

/// How far forward a source's own motion is projected for the caret, and — the same figure read backward — how
/// wide every source's sliding window of `landed()` points is (`ExcitementSource::WINDOW`). *(2026-09-08, the
/// player, confirming both halves of the same figure: "both sound good to me".)* One horizon serves past and
/// future alike: the halo is red at `EXPECTED_IMPACT_POINTS` landed over the last five seconds, the caret is
/// amber at the same points expected over the next five.
pub const EXPECTED_IMPACT_HORIZON: f64 = 5.0;

/// Hard-fail events must give twice the escape margin of an ordinary event.
pub const TELEGRAPH_HARD_FAIL_MARGIN: f64 = 2.0;

pub const RUN_LENGTH_DAYS: i64 = 14;

/// How many days a run may lose before it is over.
///
/// **A nerve is an attempt, not a day thrown away.** A lost day is retried and the calendar does not advance,
/// so a nerve costs only the time it took to lose — which is why the number can be this generous. It is the
/// budget for *learning* a day, and a run that ends before act II ends before the game has shown what it is.
///
/// Asked for rather than derived, and still unmeasured: the run log's `nerve` entries say where they went. See
/// `docs/TODO.md`'s open question.
pub const STARTING_NERVES: i64 = 5;

/// A day is aimed at **about a minute of play**, with dusk as the grace rather than the target: a day walked
/// well is over in a minute, and the rest of the clock is there for a day that goes wrong — a bad route, a park
/// that turned out to be spoiled, a baby woken on the way home. An ordinary day (1 to 5) carries three and a
/// half minutes of that grace; curfew trims it to three, which is what keeps a curfew day reading as visibly
/// shorter.
///
/// **Dusk must not become the typical length.** A day long enough that the clock is what stands between the
/// player and the end of it is a game about waiting rather than about routing.
pub const DAY_LENGTH_SECONDS: f64 = 210.0;

/// Curfew (day 6 on) day length — kept shorter than an ordinary day so the curfew still reads as a tightening
/// once it starts.
pub const CURFEW_DAY_LENGTH_SECONDS: f64 = 180.0;

/// Five of the eight tasks the calendar carries (`ResistanceSteps::_build()`, days 6 to 13), so a player who
/// skips or fails three still reaches the good ending. The day-14 sabotage is a must on top of it:
/// `RunCalendar::earned_good_ending()` asks for both.
pub const RESISTANCE_GOAL: i64 = 5;

/// **How many of the resistance's tags stand on the walls after each count of tasks done**, by the count read
/// at dawn (index 0 to 8, the eight tasks of days 6 to 13; a ninth counts as the eighth). None at the start, so
/// a player who never helps sees clean walls, and a few more for each task *(inbox #2268 in fluffy-finch, the
/// player deciding the progression: "graffiti should progress how you suggested")*. A tag never moves and a new
/// task only adds, so each step of the table is how many places one task takes (`GraffitiPlaces`) and the table
/// is what `Graffiti` stands. Four a task is the plan's pick, open to the player's overturn; five is the next
/// value if playing shows the growth too faint.
pub const GRAFFITI_AFTER_TASKS: &[i64] = &[0, 4, 8, 12, 16, 20, 24, 28, 32];

/// Day 13's column: this many army trucks down the main road, one behind the other this far apart.
pub const COLUMN_TRUCKS: i64 = 3;

pub const COLUMN_SPACING: f64 = 128.0;

/// How long the stop lasts: he stands with her while his field lands `EventCatalogue::OFFICER_STOP_EXCITEMENT`,
/// fading from twice its mean to nothing, and then walks back to the car. Short and sharp — "a sharp spike is a
/// short duration at high intensity" (the **events** skill) — so the cost is the moment he reaches her rather
/// than a field she can stroll out of.
pub const OFFICER_STOP_SECONDS: f64 = 1.0;

/// **How fast everything that comes after her goes**, in px/s (`charging_dog`, `alley_robbery`, the hunting
/// roadblock's guard, the man an investigating patrol lets out, the masked man on the stairs): **halfway
/// between her walk and her run**, 175.5, so walking away loses ground as fast as running away gains it, which
/// is what makes the two answers read as opposites. `unfair_in_pursuit` allows the band `WALK_SPEED +
/// PURSUIT_MIN_MARGIN` to `RUN_SPEED - PURSUIT_MIN_MARGIN` — 144 to 207 — and a second speed inside it would be
/// a second answer to "can I outrun this", which is the one question a pursuit is allowed to ask.
pub const PURSUER_SPEED: f64 = (WALK_SPEED + RUN_SPEED) * 0.5;

/// **The sizes a city is laid out by** are the constants below this one but `TILE_SIZE`: a block's width and depth, a
/// sidewalk and the road of each direction, the archways, the rows a building needs and a roof's reach. Only this
/// crate names them, and `CitySizes` alone reads them, so that a run on other sizes meets no reader that still holds
/// the game's: everything else asks the sizes of the lattice it is handed.
pub const TILE_SIZE: i64 = 32;

/// A block's width across the screen and its depth up it, in tiles.
pub(crate) const BLOCK_TILES_WIDE: i64 = 10; // read a lattice's sizes(), CitySizes

pub(crate) const BLOCK_TILES_DEEP: i64 = 12; // read a lattice's sizes(), CitySizes

/// One sidewalk's width, in tiles; a street has one on each side of its road. A 1-tile sidewalk leaves only 2px
/// of clearance for the rig, which makes walking a street feel like threading a needle.
pub(crate) const SIDEWALK_WIDTH: i64 = 2; // read a lattice's sizes(), CitySizes

/// How wide the road of a street running across the screen is, in tiles.
pub(crate) const ROAD_TILES_ACROSS: i64 = 2; // read a lattice's sizes(), CitySizes

/// How wide the road of a street running up the screen is, in tiles.
pub(crate) const ROAD_TILES_UP: i64 = 3; // read a lattice's sizes(), CitySizes

/// The four widths, in px: one sidewalk and the road of a street running across the screen, and of one running
/// up it.
pub(crate) const SIDEWALK_PX_ACROSS: i64 = 72; // read a lattice's sizes(), CitySizes

pub(crate) const ROAD_PX_ACROSS: i64 = 96; // read a lattice's sizes(), CitySizes

pub(crate) const SIDEWALK_PX_UP: i64 = 80; // read a lattice's sizes(), CitySizes

pub(crate) const ROAD_PX_UP: i64 = 128; // read a lattice's sizes(), CitySizes

/// How many archways each courtyard is cut with, one tile wide each and onto a street of its own, one or two.
/// With one, a court is a pocket with one door; with two it is a way through the block, in by one street and
/// out by the one across it (`CityGenerator`).
pub(crate) const COURTYARD_ARCHWAYS: i64 = 1; // read a lattice's sizes(), CitySizes

/// **The one number of the rows a building needs**: the fewest rows deep a building piece is, every one a row
/// of wall and the rest roof. At 2 a piece is one row of wall and one row of roof, and at 4 it is one floor
/// (two rows of wall) and two rows of roof. An even number of two or more.
pub(crate) const MIN_BUILDING_ROWS: i64 = 4; // read a lattice's sizes(), CitySizes

/// **How far a roof is drawn over the sidewalk behind its building, in px**, so that whoever walks at the
/// sidewalk's south edge is partly behind it. A picture's number: where she can walk does not know it. *(inbox
/// #2520: "let's do 16px -- that keeps the dog still visible / recognizable".)* So whatever can hurt her or
/// warn her at that edge stays recognizable beside the roof.
pub(crate) const ROOF_REACH_PX: i64 = 16; // read a lattice's sizes(), CitySizes

/// Odd on both axes, and that is a constraint rather than a coincidence: an odd lattice has a **middle block**,
/// and the home goes in it. See `CityGenerator::_place_home`.
///
/// **Eleven is room rather than a rule.** Nine is the smallest lattice on which the home can be central; eleven
/// is what a city with one spine, two precincts and a ring of frontages needs in order to have a middle you can
/// get lost in the middle of.
///
/// The size is what lets the two rules about the home both hold. It has to be central, and it has to be
/// `CityGenerator::MIN_HOME_TO_PARK_TILES` of walking from calm ground — and those pull against each other, so
/// the lattice has to be wide enough that the centre is still a long walk from the edge of anything. On a
/// lattice too small for both, the home gets walked outward until it is far enough, landing against the
/// boundary, where most directions are a wall.
///
/// Everything downstream of this is stated over it — the event locations per street, the crowd population per
/// corridor, the arterial index — so a change here is a change to the whole density table. **Re-measure rather
/// than convert.**
pub const CITY_BLOCKS: Cell = Cell::new(11, 11);

/// How fast whatever moves by the rule goes up and down the screen beside sideways. At 1 it goes as fast.
pub const SPEEDS_UP_THE_SCREEN: f64 = 1.0;

/// How far a reach goes up and down the screen beside sideways. At 1 it goes as far.
pub const DISTANCES_UP_THE_SCREEN: f64 = 1.0;

/// How much of its length ground running up the screen shows in the cars' pictures: the sine of the 40 degrees
/// their camera looks down. It is what the pictures are rendered from and no dial.
pub const PICTURES_UP_THE_SCREEN: f64 = 0.643;

/// How long a precinct is, in blocks. **Three, with an end you can see, because a precinct has to be a place
/// rather than a kind of street.** A whole corridor of it is not a precinct — a kind of street you meet every
/// third block is simply what a street is.
pub const PRECINCT_BLOCKS: i64 = 3;

/// Seconds the **side** street gets. The main road gets whatever the side street and the two ambers leave of
/// the cycle, which is most of it.
///
/// The side green is the one the player is actually spending: she crosses a main road while the main road is
/// red, which is while the side street is green. So it has to be long enough to walk the carriageway with the
/// doubled hard-fail margin a lethal thing owes — a light that turns while she is on the paint is the traffic
/// contract broken by the one thing that was supposed to be keeping it. `tests/test_tuning_fairness.gd` states
/// exactly that.
///
/// The amber is worked out from the box it clears (`signal_amber_seconds()`).
pub const SIGNAL_SIDE_GREEN_SECONDS: f64 = 5.0;

/// How many junctions apart a green wave repeats. **The whole cycle is derived from this**, and it is the
/// difference between a signalled spine and a car park.
///
/// Signals with arbitrary offsets stop a car at every junction it comes to: measured at act I density, two
/// thirds of the traffic was stationary at any instant and the mean speed on the arterial was a quarter of a
/// cruise. What fixes it is a *progression* — each junction's cycle starts one junction's travelling time after
/// the last.
///
/// **The wave serves one direction, not two, and no setting of this constant changes that.** With offsets
/// `j·travel`, a car passing junctions `j0 + d·h` at `t0 + h·travel` sees phase `t0 + j0·travel + h·travel·(1 +
/// d)`. Going **with** the wave (`d = -1`) the `h` term vanishes and the phase never moves — a perfect
/// progression. Going **against** it the phase advances `2·travel` per junction, which is constant only if the
/// cycle *divides* `2·travel`, and that is true only at `blocks = 1`.
///
/// Measured on the wave alone, twenty departures spread across a cycle, no traffic in it: **93% of arrivals
/// green with the wave, 51% against it** — and 51% is chance, because the main green is 47% of the cycle.
///
/// **A two-way wave is not available at any price here.** It needs `cycle = 2·travel` = 7.1s, and the side
/// green plus its two ambers is 9.8s before the main road gets a second. Widening `travel` instead means a
/// spine cruise under 100px/s, barely above a walk. Nor does another offset scheme do better on average: `θ =
/// travel` buys one direction a perfect run and leaves the other at chance (72% overall), while `θ = cycle/2`
/// puts *both* directions on a three-phase sweep at 47% each. **The asymmetric answer is the best one, not a
/// compromise.**
///
/// Three is what makes the cycle come out near a quarter of a minute: shorter and the side street's share stops
/// being long enough to cross on, longer and a red is a wait a player will not spend.
pub const SIGNAL_PROGRESSION_BLOCKS: i64 = 3;

pub const MAX_CALM_BLOCKS: i64 = 7;

/// Blocks per side of the **square** calm zone, which is the size every rate here is pitched against. Two. It
/// is a constant rather than a literal because a great deal of arithmetic follows from it — the normalisation
/// of the sleepiness curve above, and every test that states a relationship in terms of a full-sized zone — and
/// a 2 buried in five different files is how the next person changing this discovers the sixth.
pub const CALM_ZONE_BLOCKS: i64 = 2;

/// The footprints a multi-block calm area may have.
///
/// **A zone is a shape rather than a square**, and that is what the arithmetic has to respect: anything
/// downstream of `CALM_ZONE_BLOCKS` written as that integer squared is the square's answer wearing a general
/// one's clothes. What a footprint costs the lattice is stated over the rect — a `w x h` zone absorbs
/// `w*(h-1) + h*(w-1)` streets, which is four for the square and **one** for a rectangle — so a 2x1 is a lot of two
/// blocks with the single street between them painted over.
///
/// Both orientations are here on purpose. A city whose rectangles all run the same way is a rule somebody
/// learns once rather than a place, and the two are genuinely different to walk: a 27x12 strip is a length with
/// two ends, and which end you come in at is a route decision.
///
/// The rate curve covers them without a case: `sleepiness_calm_multiplier` is `1 / sqrt` of the block count, so
/// two blocks fill in 8.4s against the square's 11.9s and a 2x1 pays for about one traverse of its long side,
/// exactly as a square pays for one diagonal.
pub const CALM_ZONE_SHAPES: &[Cell] = &[
    Cell::new(CALM_ZONE_BLOCKS as i32, CALM_ZONE_BLOCKS as i32),
    Cell::new(CALM_ZONE_BLOCKS as i32, 1),
    Cell::new(1, CALM_ZONE_BLOCKS as i32),
];

pub const MAX_CALM_ZONES: i64 = 2;

pub const MAX_CUL_DE_SACS: i64 = 8;

/// The day she is sent to the power station's front door, which is the last day of the run. On this day only,
/// the corridor reaches the door (`RouteTree::for_day`) and the closures may not cut it off (`ClosurePlanner`);
/// on every other day nothing leads her there.
pub const POWER_STATION_DAY: i64 = RUN_LENGTH_DAYS;

pub const MAX_COURTYARD_BLOCKS: i64 = 3;

pub const MAX_APARTMENT_COMPLEXES: i64 = 1;

pub const ALLEY_WIDTH_TILES: i64 = 2;

/// Streets closed per day, by act. Deliberately light, because closures are **not** the main source of route
/// pressure: that is at the scale of a *block* — which side of the road to walk down, forty times a day — and a
/// closure count tuned as though it were the only pressure would be far too heavy underneath it. Four closed
/// streets of a few hundred is a city that has had a bad morning, not a city under siege.
pub const CLOSURES_PER_ACT: &[i64] = &[1, 2, 3, 4];

/// How deep the barrier across a closed street's mouth is, in pixels. Thin enough to read as a line drawn
/// across the road, thick enough that nothing walks through it in one frame.
pub const CLOSURE_BARRIER_DEPTH: f64 = 24.0;

/// How many regions the lattice's junctions are partitioned into. Four, the milestone's own recommendation: two
/// is a single dividing line and offers no real choice of which way round it; eight or nine — one per calm area
/// — puts most of the lattice's segments behind a wall and would almost never let "a region with no calm area
/// gets no doors off the main road" have anything to say, since nearly every region would hold exactly one calm
/// area and none would be empty.
pub const REGION_COUNT: i64 = 4;

/// The day the region wall starts standing. Before it the regions exist — the partition is a fact about the
/// city from generation on — but nothing is drawn: `RegionPlanner::plan_day` returns no walls and no doors.
/// Three task days after the first one, day 6 — *"we should also start with doors later since tasks should come
/// first"* — so the resistance has a reason to exist before the city starts dividing itself against her. Day 9
/// is also the day `ResistanceSteps` sends her across one of the doors this opens, on purpose: it is the day
/// she finds out whether a stroller gets through.
pub const REGION_WALL_FIRST_DAY: i64 = 9;

/// How much clear ground a region door keeps around each of its own bodies — a hut or a boom. No event may be
/// sited so that its own field (`EventDef::field_reach()`) reaches inside this radius of one, and no mover's
/// beat or path may run through it: the day's rules refuse the candidate (`DoorClearanceRule`), and
/// `EventDirector::due()` waits rather than siting one in front of her there. *(2026-09-20, the player: "there
/// should be a gap for events immediately surrounding the gates".)*
///
/// **Stated over the body, not over the release point, because a door works in both directions.** There are two
/// release points, one each side of the crossing, and a gap measured from the body covers both without either
/// having to be computed at placement.
///
/// **The number is the door's own field plus the clearance the release sets her down at.** She comes out
/// `obstructs_within() + PLAYER_BODY_RADIUS + CheckpointController::CHECKPOINT_RELEASE_MARGIN` (54px) from the
/// body that let her out, and the widest field a door's own structure carries is the gate's 120px
/// `outer_radius` — so from either release point she walks the full width of the door's own field, and then
/// some, before anything else can start charging her. At `WALK_SPEED` that is about a second and a half of
/// reading a street she has just been put down on, unpriced.
///
/// **It is a refusal at placement and never a pass that clears the ground afterwards**, the same rule every
/// closure and every event in this game is placed under: a row that cannot find ground outside every door
/// simply is not placed that day, which is the failure direction the rest of the scheduler already has. The
/// wall's own `roadblock` bodies are **not** given a gap — a wall is structure, it stands where the boundary
/// is, and dropping one would open a street the partition means to hold. What keeps a wall from summing with
/// the door it stands beside is `FieldSpec::as_one_barrier()` instead.
pub const CHECKPOINT_EVENT_GAP: f64 = 176.0;

/// Below this speed a car counts as actually stopped rather than still easing toward the line —
/// `Crowd::_stop_for_gates()`'s own clock for `Crowd::GATE_STOP_SECONDS` only runs while a car is this slow, or
/// a car that merely eased off on its approach would bank wait time it never spent waiting.
pub const CAR_STOPPED_SPEED: f64 = 5.0;

/// People, then cars, on the streets in each act. The city empties as the acts turn, and this is the cruellest
/// number in the game: from act III the streets are *quieter*, because there is nobody left going out on them.
/// The city becomes an easier place to put a baby to sleep, and that is the horror. Act IV puts a little back,
/// but it is not the same traffic.
///
/// The emptiness has to be **the empty pavement**, not an ambient band on the arterials: a city that empties
/// out invisibly is a difficulty change the player feels and cannot see.
///
/// **These are populations of the *field*, not of the city.** The crowd lives in a `CROWD_FIELD_RADIUS` box
/// that travels with the player, so the number here is what is on the streets *around her* rather than what is
/// scattered over ten thousand tiles. A whole-city figure reads about a third as dense as it looks — a hundred
/// cars over sixteen corridors is one every six seconds in your lane, which is a road you can ignore. **Measure
/// these, never convert them by area**: `tests/crowd_rig.gd`, "the road has to be waited for".
///
/// **A junction is a place a car can be stopped, which is what gives the road a capacity.** Without it two cars
/// on crossing arms drive through each other, the network's throughput is unbounded, and a car count means
/// whatever it happens to look like. With the box rationed, a car waiting at a light beside you is louder for
/// longer than one going past, so the same population puts the arterial floor over the ceiling
/// `tests/crowd_rig.gd` states — *"expensive to cross, not impossible"*.
///
/// **The honest answer to "the main road is too quiet" has twice been something other than more cars.** The
/// spine's share is decided by `CrowdLanes::_busyness` and by the axis roll, not by the population: with the
/// arterial weight spent on one axis rather than split across a phantom east-west one, the spine holds more of
/// the same total and adding cars only puts junction contention over the rate the suite allows.
pub const CROWD_PEDESTRIANS_PER_ACT: &[i64] = &[200, 150, 42, 70];

pub const CROWD_CARS_PER_ACT: &[i64] = &[34, 26, 8, 16];

/// Half-extent of the box the crowd lives in, in px. Everything inside it is simulated; anything that leaves it
/// is recycled to the far edge and walks back in.
///
/// The floor is the screen: an agent recycled at 800px from the camera is always off-screen when it appears,
/// whichever way the player is facing. The ceiling is honesty — a box much larger than this spends frames on
/// pavement nobody can see, which is the whole reason the crowd is a field.
pub const CROWD_FIELD_RADIUS: f64 = 800.0;

/// Speed range, min..max. Walkers are slower than the player on purpose: passing someone is something *she*
/// does, at a distance she chooses.
pub const PEDESTRIAN_SPEED: Vec2 = Vec2::new(46.0, 74.0);

/// **How many of the crowd wait for the light at the main road, of one**: they stand at the curb while the
/// light for people on foot is red, so that she learns from them that it is (the player: "let's have some
/// people who stop at the red light so the player gets the hint that the light is red", inbox #2693 in
/// azure-sparrow). The rest go over on red as soon as the cars let them, which the player finds fine. A pick,
/// set by how many reds show her somebody who stands and not for its own sake:
/// `tests/probes/mossy_goose_reds_with_somebody_waiting.gd` counts them. Who it is, `WaitAtTheCurb` says.
pub const CROWD_WAITS_AT_RED: f64 = 0.4;

/// Ordinary traffic outpaces a walk but never quite matches the fire engine: an emergency vehicle has to stay
/// the fastest thing on the road, or its long telegraph stops reading as urgency and starts reading as ordinary
/// traffic.
pub const CAR_SPEED: Vec2 = Vec2::new(130.0, 185.0);

pub const PEDESTRIAN_INNER_RADIUS: f64 = 22.0;

pub const PEDESTRIAN_OUTER_RADIUS: f64 = 30.0;

pub const CAR_INNER_RADIUS: f64 = 38.0;

pub const CAR_OUTER_RADIUS: f64 = 104.0;

/// Her own body's circle, in px, the pram not in it (`her_numbers::PRAM_BODY_RADIUS`).
///
/// It is the same 14 as `Crowd::BUMP_RADIUS` and they are not the same quantity: that one is a tuning of when a
/// *crowd contact* fires and is stated against the lane spacing, this one is how much room she physically takes
/// up. Either may move without the other.
pub const PLAYER_BODY_RADIUS: f64 = 14.0;

/// How far into a building the straight line from a source to her has to reach before the building stands
/// between them and the source's excitement stops reaching her, in px measured from the nearest open ground —
/// `CityMap::wall_between()`. *(plaid-wombat, inbox #554: "the blocking should happen in the middle of the wall
/// (or one tile deep)"; inbox #568: "half a tile was only supposed to be done if the wall is only one tile wide
/// otherwise it should be one tile".)*
///
/// **One tile, wherever the building is thicker than one tile.** So a line that clips a corner, runs along a
/// face or crosses only a building's outer tile blocks nothing, and a building two tiles thick blocks a line
/// across it only along its middle and not within a tile of an open end of it — see `CityMap::wall_between()`.
/// It has to stay **at most `TILE_SIZE`**, the depth `CityMap::wall_between()` can answer from a tile's eight
/// neighbours alone, and at least `THIN_WALL_SHIELD_DEPTH`. `tests/test_wall_shield.gd` holds both.
pub const WALL_SHIELD_DEPTH: f64 = TILE_SIZE as f64;

/// The same depth inside a wall only one tile thick, which never has a point a whole tile from open ground:
/// **half a tile, its middle**, so a line across it is still blocked there, square or slanted, anywhere but
/// within half a tile of an open end of it. It has to stay **over `PLAYER_BODY_RADIUS`**, or a pram whose body
/// pokes into a thin wall's edge is shielded by its own overlap, and **at most half a tile**, or a one-tile
/// wall could never block anything. `tests/test_wall_shield.gd` holds both.
pub const THIN_WALL_SHIELD_DEPTH: f64 = TILE_SIZE as f64 * 0.5;

/// How far apart a contact is pushed, and how far apart it has to get before it counts as over.
///
/// **The two numbers that make a bump end**, and they have to be two.
///
/// Resolving the separation to exactly `Crowd::BUMP_RADIUS` — the distance at which `touching` flips back to
/// false — parks a resolved contact precisely on its own release threshold, where it flickers across it and
/// fires a fresh `Crowd::BUMP_INTENSITY` jolt every couple of frames for as long as the pair are near each
/// other. A contact that costs its jolt once is a decision; one that costs it ten times in two seconds is being
/// stuck to somebody, and three of those in half a minute is a lost day.
///
/// So it is a hysteresis band: pushed apart to `BUMP_CLEAR_RADIUS`, and `touching` is only released past it. A
/// bump therefore ends the frame it is resolved, and it can never re-fire without a genuine second approach.
///
/// Deliberately a small band. Widening it would widen the corridor she has to thread down a pavement, and the
/// note on `Crowd::BUMP_RADIUS` is what happens when that number grows.
pub const BUMP_CLEAR_RADIUS: f64 = 19.0;

/// How far across their own pavement somebody she walked into steps, and for how long.
///
/// **The half the hysteresis alone cannot fix.** A walker steers to its lane centre at
/// `CrowdAgent::STEER_SPEED`; if she is standing on that centre, the walker resolves out of the contact and
/// then immediately steers back into her, forever. The separation being positional is what stops them being
/// *inside* each other and cannot stop them being *against* each other.
///
/// So the person she walked into gets out of the way, which is what a person does. Positional still — it is a
/// target the walker steers to, not a force on the player — and clamped inside its own pavement band by
/// `CrowdAgent::step_aside`, because a walker that yields into the carriageway is a walker under a car.
///
/// **Past `BUMP_CLEAR_RADIUS` and short of the other lane**: she is on the walker's own line when it steps
/// over, so more than the radius leaves her clear of it, and the lanes of a footway are 52px apart at the
/// least, so it ends between them rather than on the line of somebody there.
pub const BUMP_STEP_ASIDE: f64 = 32.0;

pub const BUMP_STEP_ASIDE_TIME: f64 = 2.5;

/// How far ahead somebody notices a pram coming and moves over, and how near her line they have to be to
/// bother.
///
/// **This is what keeps pedestrians from being the thing that kills every run.**
///
/// The design is that the crowd is *expensive to be careless in and free to be careful in*, and the **ratio**
/// between those is what makes a pavement a decision — eleven contacts in forty seconds down a lane centre
/// against one holding the midline. Without a yield the ratio collapses to thirteen against fifteen on the
/// arterial and eleven against nine on a back street: no careful line, so the crowd is a toll rather than a
/// decision, and at ~30 points a contact it is a toll that ends the day.
///
/// **A careful line cannot be defended by geometry alone**, because anything that gives walkers reason to be
/// off their exact centre — junctions, recycling, the sidestep above — eats it. So the careful line is a
/// **behaviour**: somebody who sees a pram coming moves over. It prices the right thing, a contact being what
/// carelessness costs rather than what walking costs, and it stays honest three ways: they only move a lane,
/// they cannot move into the carriageway (`WalkerStrategy::_pavement_band`), and at `RUN_SPEED` she covers the
/// notice distance in 0.57s against the 0.36s they need to clear a lane, so **running still hits people**.
///
/// So the distance is seconds of her walking, a little over one.
pub const CROWD_YIELD_DISTANCE: f64 = 1.044 * WALK_SPEED;

/// Below this a car cannot run anybody over, however close they stand to it. A car halted at a zebra is
/// scenery, and walking into one must not end the day.
pub const CAR_STRIKE_MIN_SPEED: f64 = 20.0;

/// **What a time worked out from a street's px has over the shortest that is fair**, in seconds, before it is
/// rounded up to the next tenth (`_fair_with_a_spare()`): the horn's (`car_horn_time()`) and the amber's
/// (`signal_amber_seconds()`). More than three of the crowd's thirty ticks a second, so a horn heard a tick
/// late and a strike a tick early still leave her the whole of what is fair. The hundredth past a tenth is what
/// gives a road of 64 px a horn of 1.6 s and not of 1.5.
pub const FAIR_TIME_SPARE: f64 = 0.11;

/// **How many times over she can walk off a road while its horn sounds** (`car_horn_time()`). The fairness
/// contract asks for `TELEGRAPH_HARD_FAIL_MARGIN` of them (`required_horn_time()`); the rest is time to notice
/// and to choose, which walking faster does not shorten.
pub const CAR_HORN_CROSSINGS: f64 = 2.7;

/// The horn itself, as a jolt on the car that sounded it. A near miss costs something even when it is only a
/// near miss.
pub const CAR_HORN_INTENSITY: f64 = 18.0;

pub const CAR_HORN_DURATION: f64 = 0.9;

pub const CAR_HORN_INNER_RADIUS: f64 = 45.0;

/// Tight for the same reason as the rest of the crowd's radii, and still a good deal wider than the car itself:
/// a horn is meant to be heard from further away than an engine.
pub const CAR_HORN_OUTER_RADIUS: f64 = 132.0;

/// Traffic that queues instead of driving through itself. A car keeps `CAR_HEADWAY_TIME` seconds of clear road
/// in front of it and never closes to less than its own length plus a nose, `CAR_QUEUE_NOSE`
/// (`VehicleFootprint::least_gap()`).
///
/// The relationship that matters, and the one `tests/crowd_rig.gd` states: the headway has to be longer than
/// the *braking* time from cruise, or a car physically cannot honour it and the queue resolves by
/// interpenetration again. `CAR_BRAKE` is shared with the zebra, so this is free to check and cheap to get
/// wrong.
pub const CAR_HEADWAY_TIME: f64 = 0.85;

pub const CAR_QUEUE_NOSE: f64 = 14.0;

/// Deceleration when a car gives way at a crossing, the hardest it can push: what its stopping distance
/// (`CarStrategy::braking_distance()`) and the amber (`signal_amber_seconds()`) are worked out from.
pub const CAR_BRAKE: f64 = 320.0;

/// How far ahead a car looks for a crossing to give way at. The relationship that matters is `CAR_ZEBRA_SIGHT`
/// over `CarStrategy::braking_distance(CAR_SPEED.y)`, half a car and the room it stands short of the line
/// together: a car always has room to stop **at the line** for a zebra it can see, so giving way is never a
/// screech.
pub const CAR_ZEBRA_SIGHT: f64 = 200.0;

/// How far short of its line the nose of one of the crowd's cars, or of an event's at its real size, stands: at
/// a junction box, whose near edge is the crosswalk's (`GiveWay::stop_line()`), and at a gate
/// (`VehicleFootprint::stop_line_setback()`).
///
/// **Giving way is aimed at a place, and this is the place.** Braking toward *zero speed* from wherever a car
/// happens to notice leaves it wherever the curve runs out, usually most of a block short, while saying nothing
/// about not stopping on the paint. A car half a block back and a car parked on the crosswalk are the same
/// missing thing.
pub const CAR_STOP_LINE_SPARE: f64 = 8.0;

/// The same at a junction box for an event's car whose picture is not at its real size yet
/// (`EventDef::drives_at_its_real_size()`).
pub const CAR_STOP_LINE_SETBACK: f64 = 34.0;

/// How far out a car starts watching the junction it is coming to.
///
/// The relationship, the same one `CAR_ZEBRA_SIGHT` keeps and for the same reason: it has to exceed
/// `CarStrategy::braking_distance(CAR_SPEED.y)` by the setback and half a car, or a car that has only just seen
/// a box it must wait at cannot stop before it. Below that the give-way turns into a car standing in the middle
/// of the junction, which is the failure it exists to prevent rather than a milder version of it.
pub const CAR_JUNCTION_SIGHT: f64 = 200.0;

/// How fast a car takes a turn, in px of ground a second: what its wheels roll, which is seen shorter as the
/// car swings up the screen (`CarTurn::seen_pace_at()`).
///
/// **The radius is the city's geometry rather than a dial.** A turn is a circle on the ground between two lanes
/// (`CarTurn`), and the tightest one a car takes is the streets' own answer (`StreetLattice::tightest_turn()`),
/// the nearer of the two directions' lanes to its own curb: 32px, a street running up's. That is over the car's
/// own half width on the ground (23.2px, `VehicleFootprint`), under which an arc sweeps the body's inner flank
/// backwards through the centre of its own circle, which is a pivot rather than a turn. A turn into an arm that
/// cannot be taken at that radius or wider is refused, not squeezed. **The half turn in the street is tighter
/// in its middle**, 23.0px on a street running up, since between two curbs there is no wider one (`CarTurn`):
/// it is a hair under half the car's width, and the wide arcs before and after it are what makes it read as a
/// turn.
///
/// The speed is what makes a turn *read* as one. At the tightest arc the quarter turn is 50px of road, so
/// 60px/s spends 0.84s in it and the one over the far lane, a circle of 51.75, 1.4s — both long enough to
/// watch, where a car taking the same corner at its 130px/s cruise is through it in 0.39s and reads as the swap
/// this replaced. The relationship under it, which `tests/test_turns.gd` states: `CAR_TURN_SPEED² /
/// StreetLattice.tightest_turn()` is 112px/s² of lateral acceleration, under `CAR_BRAKE`'s 320 — a car is never
/// asked to corner harder than it can brake. It is also well over `CAR_STRIKE_MIN_SPEED`, so a turning car is
/// still a lethal one and a junction is not a safe place to stand.
///
/// **A car does not always reach it.** The approach eases from the moment the car knows it is turning, at
/// `CarStrategy::CAR_ZEBRA_APPROACH_BRAKE`, and what it knows is bounded by `LaneMover::lookahead()` — about a
/// hundred pixels of warning at an ordinary closure, which from cruise leaves it entering the arc at around
/// 130px/s and still braking. Lengthening the lookahead would buy the rest, and would also move which junction
/// a car turns at, which is a route decision rather than a turn.
pub const CAR_TURN_SPEED: f64 = 60.0;

/// How close the player has to get before a planned event is actually put in the world.
///
/// Two floors, and the larger wins. The **screen**: half the viewport diagonal is 735px, so at 900 an event
/// always appears off-camera and never pops into an empty pavement. The **fairness contract**: the widest field
/// in the catalogue is 380px, so an event that streams in is already outside its own outer radius when it
/// becomes visible — which is what makes streaming an event legal at all. `tests/test_event_manager.gd` checks
/// the second against the catalogue.
pub const EVENT_STREAM_RADIUS: f64 = 900.0;

/// And how far past it an event has to get before it is taken away again, so an event on the boundary does not
/// flicker in and out as the player paces.
pub const EVENT_STREAM_HYSTERESIS: f64 = 260.0;

/// How far the camera leads the player, in px: across the screen, and `Stroller::OBLIQUE_Y` of it down the
/// screen or, before `CAMERA_LOOK_AHEAD_UP`, up it.
pub const CAMERA_LOOK_AHEAD: f64 = 46.0;

/// **How much further the camera leads her straight up the screen**, in px: the height of a grown figure from
/// its feet. Every figure stands upward from its feet, so something coming down the screen at her is whole in
/// the picture that much later than something coming up at her. With this the two are whole in the picture
/// equally far off (*inbox #2688 in azure-sparrow, the player: "up or down shouldn't really matter, no?"*).
/// Turned part of the way up, the share is `Stroller::_share_up()`'s.
pub const CAMERA_LOOK_AHEAD_UP: f64 = 42.0;

/// **How much further still the camera leads her the longer she keeps going one way** (`LeadGrowth`), in px,
/// whole after `LeadGrowth::WHOLE_AFTER`: across the screen, down it and up it *(inbox #2728 in silver-bunny,
/// the player: "in general we can let the camera smoothly move so she can see more ahead of her"; inbox #2741
/// in amber-marten: "80px looks good vertically. can be proportionally more horizontally")*. Down and up are
/// what the player saw as the 80 px clip. `--lead-grows` asks for another reach across and down.
pub const CAMERA_LEAD_GROWS_ACROSS: f64 = 110.0;

pub const CAMERA_LEAD_GROWS_DOWN: f64 = 45.0;

pub const CAMERA_LEAD_GROWS_UP: f64 = 33.0;

/// The furthest across `--lead-grows` may ask for: every distance that keeps a thing from appearing or going in
/// her view is worked from it, so each holds, and is the same, at whichever reach a run is played. Further, and
/// turning up the screen from a walk across would take her under a corner the thumbs' controls cover.
pub const CAMERA_LEAD_GROWS_ACROSS_MOST: f64 = 125.0;

/// The widest the view swings, in world px on either axis, for an explosion at full strength where she stands
/// (`ViewShake`): two screen pixels at zoom 2 for every one here. A first number, shown to the player before it
/// ships.
pub const VIEW_SHAKE_PX: f64 = 3.0;

/// What `OUT_OF_SIGHT` stands past the furthest corner of the view, in px, for the camera's smoothing, which
/// trails her by up to 10px at a run.
pub const OUT_OF_SIGHT_SPARE: f64 = 10.0;

/// Far enough from the player that nothing there can be seen, which is what *nothing vanishes while you are
/// looking at it* is measured against: `OUT_OF_SIGHT_SPARE` past the furthest corner the view reaches from her.
/// That corner is the view's own half extents (640x360 of world, the camera at zoom 2 over a 1280x720 viewport)
/// with the lead across in full, the furthest it may grow to included, while the further reach up is still in,
/// as after turning aside from a walk up, and an explosion's shake on both axes.
///
/// Not to be confused with `EVENT_STREAM_RADIUS`, which is deliberately about twice this: an event is put in
/// the world *long* before it can be seen, so that nothing is ever watched into existence. This is the other
/// end of the same rule — nothing is watched out of existence either.
///
/// The root of `VIEW_HALF_EXTENT.x + CAMERA_LOOK_AHEAD + CAMERA_LEAD_GROWS_ACROSS_MOST + VIEW_SHAKE_PX` squared and
/// `VIEW_HALF_EXTENT.y + CAMERA_LOOK_AHEAD_UP + VIEW_SHAKE_PX` squared, and `OUT_OF_SIGHT_SPARE` more. A constant cannot
/// take a root, so the sum is written out, and a test holds it to those numbers.
pub const OUT_OF_SIGHT: f64 = 552.8268600576063;

/// How far ahead of the player an `AHEAD` event crosses her line, in px. This is a *reaction window* stated as
/// a distance: the ground she walks in the two seconds she gets between seeing the cat crouch and reaching the
/// place it bolts through.
pub const AHEAD_LEAD_DISTANCE: f64 = 2.0 * WALK_SPEED;

/// Half the visible view along each axis, in px, from her: the camera sits on her at zoom 2 over a 1280x720
/// viewport, so the visible world is 640x360 — 320px sideways, 180px vertically.
///
/// **This replaces a flat cap that was sized for one axis and applied to both.** The old `SIGHT_AHEAD` (200px)
/// put anything `EventDirector` sited on the horizontal axis 120px inside the boundary there — on screen the
/// moment it appeared, whatever the vertical arithmetic said — which is exactly *"bikers / unleashed dogs all
/// pop in in front of the player instead of starting off screen"* (playtest 33, finding 8).
/// `offscreen::boundary()` asks the real question instead (`offscreen::boundary()`): how far to the edge of
/// this box *along the heading actually in play*.
pub const VIEW_HALF_EXTENT: Vec2 = Vec2::new(320.0, 180.0);

/// The share of what is drawn for an instance that has to be inside the view for it to count as seen: a sliver
/// at the edge does not. *(misty-newt: "(fully; or reasonably) visible on screen (just a part or too far off
/// the edge doesn't count)".)*
pub const ENCOUNTER_SEEN_SHARE: f64 = 0.8;

/// The default seconds of notice a row gives from off screen (`WarningSpec::badge_notice()`): for a row created
/// at once — a patrol sent down the road — the seconds it still has to be off screen once it is created, at the
/// speed the gap is actually closing. *(2026-09-07: "events that go towards the player (biker / pursuing dog)
/// should at least be 200ms off screen with a warning.")* A row warned of before it exists is placed just out
/// of sight instead (`PendingWarning`), and a pursuer warned first reads its own notice as its badge alone.
///
/// **Per-row rather than universal**, since playtest 34 asked for two rows to move in opposite directions on
/// the same day: `charging_dog` needs more of it (finding 2) and `cyclist` needs less notice (finding 3), which
/// his own warning time now answers rather than this. This constant stays as the default every row gets unless
/// it overrides.
pub const OFFSCREEN_NOTICE: f64 = 0.2;

/// She has to actually be going somewhere for something to happen in front of her. Below this there is no "in
/// front".
pub const AHEAD_MIN_SPEED: f64 = 40.0;

/// The day running stops being a bad idea and starts being the answer.
///
/// Day 3 is act I's last day and already the day it grows teeth — `reversing_lorry` arrives then, and `cyclist`
/// on day 2 — so this is the third of three escalations rather than a fourth kind of thing. It is also late
/// enough that a player has had two days of the meter to learn that running is expensive, which is what makes
/// being *made* to run land as a change of rules rather than as the rules finally being explained.
pub const RUN_TAUGHT_DAY: i64 = 3;

/// **How many times a lesson's thought bubble shows in a run**, then never again: "only a few times for each
/// new lesson" (curly-moose #819). A lost attempt gives its shows back, but for the walk home's one show
/// (`HintWatcher::stays_through_a_lost_day()`). Two bubbles have a number of their own: the one that points her
/// back to day 1's tutorial route shows every time (gentle-owl #1253), and the walk home's once in a run (inbox
/// #2853 in spotted-squirrel). *Proposed, not asked for:* three.
pub const HINT_SHOWS_PER_LESSON: i64 = 3;

/// How long a pursuer keeps coming once it turns lethal, before it gives up on her: **a long cap, not an end
/// she can walk out of**. *(Amendment 8 of M226, the player: "pursuers should never (or a long time) stop
/// pursuing if she walks -- that will make it impossible to walk away".)* Walking away loses by construction:
/// the pursuer is faster than a walk, and it keeps coming for longer than any start it can be given takes to
/// close at the 51px/s walking leaves it (from just off screen to her side, about 340px, that is under 7s).
/// Running is what ends a chase, at `PURSUIT_SHAKEN_OFF`'s rate, so the sprint is priced by how soon she runs,
/// never by this clock. A long cap rather than none, so a pursuer stood against a wall it cannot get round lets
/// go in the end rather than charging her from behind it for the rest of the day. Every pursuer holds it: the
/// day-3 dog, the resistance's sent robber and guard, the waiting robber and guard, the masked man, and what
/// hunts at heat (`tests/test_events_costs.gd`).
pub const PURSUIT_TIME: f64 = 30.0;

/// And the least a pursuer's speed may differ from either of hers.
///
/// The contract in one line: **walking must lose and running must win.** So its speed sits strictly between the
/// two, far enough into the band that the difference is worth acting on inside `PURSUIT_TIME`. The margin is
/// small at the top end on purpose — a run that only just outpaces it is a run she has to actually commit to.
pub const PURSUIT_MIN_MARGIN: f64 = 20.0;

/// And the least notice one has to give: its telegraph, during which it is visibly coming and emitting
/// `EventInstance::TELEGRAPH_INTENSITY_FRACTION`, but cannot yet end the day.
///
/// The least warning anything that arrives from off screen is owed, from its screen-edge badge to the earliest
/// it can reach her — flat, and not worked out from its field or its speed: a second, the player's time to
/// react. *(PLAYTEST-145: "to a human 100ms feels instant, 1s is time needed to react to something" · "the 2.9
/// is not important"; busy-quail, inbox #569: "1s warning should be enough -- there is enough screen space to
/// cross".)* `EventDef::minimum_telegraph()` answers it for every non-pursuer warned of before it exists
/// (`EventDef::warns_before_it_exists()`: the cyclist, the fire engine, day 13's column), whose place follows
/// her until it exists, so the walk out of its field that `required_telegraph_time()` prices is not a walk she
/// can take during the badge; an ordinary pursuer is owed `PURSUIT_MIN_NOTICE` of visible approach, while a
/// sent robber or guard arrives chasing after its badge alone. A row with an in-world telegraph owes the
/// minimum its field sets even when it has no coming badge (`EventDef::telegraphs_its_coming()` is false).
pub const OFFSCREEN_WARNING_MIN: f64 = 1.0;

/// The longest a screen-edge badge is up alone, with nothing in the world, before the thing it warns of is
/// placed just out of sight where it points (`PendingWarning`). *(calm-kestrel, inbox #559: "it should *always*
/// show the warning for x seconds (never longer than 2s) without placing anything then place the object
/// immediately off screen so it will immediately start coming on the screen turning off the warning";
/// busy-quail, inbox #569: "1s warning should be enough -- there is enough screen space to cross -- let's apply
/// that to the others as well".)* A ceiling, not a length: a row whose own is already shorter keeps it, as the
/// day-3 dog keeps its half second (`EventDef::warned_for()`). `EventDef::validate()` refuses a row warned of
/// first whose badge alone (`EventDef::warned_for()`) is longer.
pub const WARNING_ALONE_MAX: f64 = 1.0;

/// An ordinary pursuer's telegraph is the **approach**: it exists and visibly closes on her the whole time it
/// telegraphs, unlike a row warned of before it exists (the fire engine, sited by a screen-edge badge with
/// nothing in the world until its telegraph is spent). A dog that has to bark for two seconds before it is
/// allowed to start running is not a dog. So the notice is the sight of it closing, and this is how much of
/// that she is owed before it can touch her: the day-3 dog's approach. Day 13's guard set on her by the task in
/// her view is the badge's kind instead: he stands with his warning up for `WARNING_ALONE_MAX`, a notice the
/// task gives this one instance (`EventInstance::notice_her_at()`), which no row's contract states.
///
/// **Two other kinds of pursuer are owed something else.** A sent robber or guard has no approach: its badge is
/// the notice, and an offscreen run can shake it off. A pursuer that sets off beside her (the man a vehicle
/// lets out) is the badge's kind too: it exists only to charge her, and what she is owed is the indicator that
/// it is about to, for at least the off-screen charger's `OFFSCREEN_WARNING_MIN` (inbox #764 in minty-lemur). A
/// checkpoint's guard owes none of his own: his warning came before he was set on her, a hut's guard's raised
/// hand from her crossing for `ChargerTiming::warning()` (`PursuitSpec::Start::ChargesAtOnce`). A pursuer
/// that waited for her warns on its own clock inside its one radius (`PursuitSpec::warns_for()`), so this floor
/// bounds nothing it does.
pub const PURSUIT_MIN_NOTICE: f64 = 1.5;

/// How long she has to be **running** before it gives up, in seconds.
///
/// The half that makes running **payable**, and the whole of what the chase costs when it is answered. Running
/// is `Baby::EXCITEMENT_FROM_RUNNING` a second, so a chase priced by its own clock costs the same whether she
/// reacted on the first frame or the last — a toll rather than a lesson.
///
/// **Stated over the player, not over the gap**, and the two are not the same rule in a real street. The same
/// idea as geometry — *the gap has been opening for this long* — is unusable: a run opens the gap at 51px/s
/// against the day-3 dog, less than a pixel a frame, so anything that momentarily stops her gaining ground
/// resets the timer to zero. A corner, a kerb, a pedestrian, the 0.32s the about-turn itself takes. The dog
/// then goes on chasing somebody who is visibly sprinting, which is the one outcome that makes the mechanic
/// unteachable.
///
/// The contract it used to carry is unaffected, because it never rested here — it rests on the speed clauses in
/// `unfair_in_pursuit`. A pursuer is faster than a walk and slower than a run by `PURSUIT_MIN_MARGIN` on both
/// sides, so **walking away still cannot end it** (she is never running, so this timer never starts) and
/// **running away always can**.
///
/// 0.35s is "almost immediately" and is about what the about-turn costs: the dog breaks off as she comes up to
/// speed rather than after she has opened thirty pixels of daylight on it. That is most of what the whole
/// answer costs her.
pub const PURSUIT_SHAKEN_OFF: f64 = 0.35;

/// Day index (1-based, inclusive) at which each act begins.
pub const ACT_START_DAYS: &[i64] = &[1, 4, 8, 12];

/// The first day the city visibly declines. Day 5 rather than day 4: `ACT_START_DAYS[1]` already turns the act
/// over on day 4, and a street that cracks on the same morning the block purposes and the crowd both shift
/// reads as one more thing changing at once rather than a decline that has been happening. One day later, the
/// ground catches up with what the act already told her.
pub const DEGRADATION_FIRST_DAY: i64 = 5;

/// Eccentricity of a moving emitter's field kernel, from its own speed — the shape the player asked for:
/// *"fields should be ellipses, not circles. the eccentricity should be determined by movement speed ... an
/// entity moving towards you has more of an effect than if it moves away or orthogonal. the entity itself lives
/// in one of the focus points."* Zero at a standstill, which is the plain disc every field always was; rises
/// with speed and is capped at `FIELD_ECCENTRICITY_MAX` so nothing ever flattens to a line. Fed to
/// `field::eccentricity()` and `field::scale()`, the polar conic and its own forward reach
/// (`GroundShape::eccentric_distance()` draws it).
///
/// **The cap is stated over `field::scale()`, not over `e` on its own.** A moving field's forward reach is `R ·
/// field::scale(e)` (see that function), so the cap has to be read as "how far past its own resting radius may
/// a field reach" rather than as a shape of the ellipse in isolation — at `FIELD_ECCENTRICITY_MAX` 0.5,
/// `field::scale` is exactly 2.0, so nothing in the game reaches more than twice its catalogued `outer_radius`
/// ahead of itself. Nothing in the catalogue is fast enough to reach it — the ceiling is a safety bound for a
/// future row, not a number any current one sits against.
///
/// **`field::FIELD_ECCENTRICITY_SPEED` is set against placement, not against taste.** A row's forward reach
/// growing past what its telegraph already priced is a fairness question; growing far enough to touch an
/// unvisited calm area it used to clear is a different one — `EventScheduler` refuses that placement outright
/// (`CalmAreas::unused_ground()`, `UnusedCalmRule`), so a row whose whole path is long enough to brush one can
/// lose its only site and simply not happen that day, however fair its telegraph is. The value was set by
/// measuring exactly that on the longest-routed scheduled row of the day (`docs/DECISIONS.md`, M114); no
/// scheduled row currently drives a route that long — the fire engine is summoned to a route ending at the fire
/// rather than planned — so `tests/test_events_scheduler.gd`'s `_test_a_retried_day_is_the_same_day` is the
/// guard for whichever row next does, and a value that makes a one-shot lose its only site fails there first.
///
/// A car at `CAR_SPEED.x` (130px/s) sits at e = 0.26 (forward reach 1.35R, rear 0.79R); a walker
/// (`PEDESTRIAN_SPEED`, 46-74px/s) at 0.09-0.15; the cyclist (165px/s) at 0.33; the cat (240px/s) at 0.48, just
/// under the cap.
pub const FIELD_ECCENTRICITY_MAX: f64 = 0.5;

pub const FINALE_DISTANT_FLASH_MEAN_SECONDS: f64 = 1.3;

/// How many masts a city carries. The orchestrator's own number, open to overturn: enough that one is never far
/// from a route without turning every street into one.
pub const MAST_COUNT: i64 = 6;

/// Masts go up overnight before this day and stand at the same places for the rest of the run — `docs/TODO.md`,
/// M180: "Masts go up overnight before day 5". One day ahead of `_loudspeaker()`'s old `scripted_day`, which
/// was the day she could first meet one; the mast itself is older than that by a night.
pub const MAST_FIRST_DAY: i64 = 5;

/// How quickly her velocity changes, in px a second each second, while she goes `going` and is steered
/// `steered`, both over the ground: by `ACCELERATION` from standing and along the way she goes, by `FRICTION`
/// with nothing pressed or steered straight across it or back, and between the two for a turn between, so a
/// step aside takes no more ground than a stop.
pub fn quickness(going: Vec2, steered: Vec2) -> f64 {
    if going == Vec2::ZERO {
        return ACCELERATION;
    }
    lerpf(
        FRICTION,
        ACCELERATION,
        maxf(going.normalized().dot(steered.normalized()), 0.0),
    )
}

/// How much faster again a **small** calm area fills it, as a curve over the lot's size.
///
/// The rate goes as `1 / sqrt(blocks)`, normalised so a `CALM_ZONE_BLOCKS`-square zone is the base: **20x for
/// four blocks (11.9s from empty), 28.3x for two (8.4s), 40x for one (6.0s)**.
///
/// **It divides by the side and not by the area, because a lap is a length.** A four-block zone is 27 tiles
/// across and 30 up and has a route through it; a single block is ten tiles across and twelve up and has a lap
/// round it. Paying inversely to the *width* of a lot pays each of them about the same for a lap, so a small
/// area stops being the weaker destination for a reason that has nothing to do with what it is for, and *which*
/// calm area to head for stays a real question — which is `docs/CITY.md`'s own argument for keeping
/// single-block calm in the mix.
///
/// The trap, since the two formulas look equally reasonable: dividing by the **block count** makes a single
/// block *four* times a four-block zone rather than twice it, because a factor of two in width is a factor of
/// four in area.
pub fn sleepiness_calm_multiplier(blocks: i64) -> f64 {
    let side = (blocks.max(1) as f64).sqrt();
    SLEEPINESS_CALM_ZONE_MULTIPLIER * CALM_ZONE_BLOCKS as f64 / side
}

/// Sleepiness per second on calm ground, for a lot of `blocks` blocks. The default is the
/// `CALM_ZONE_BLOCKS`-square zone, which is the size every other constant here is pitched against.
///
/// Where a caller has none of its own: `blocks` is `CALM_ZONE_BLOCKS * CALM_ZONE_BLOCKS`.
pub fn sleepiness_gain_calm(blocks: f64) -> f64 {
    SLEEPINESS_GAIN_WALKING * sleepiness_calm_multiplier(blocks as i64)
}

/// Streets closed on a given day.
pub fn closures_for_day(day: i64) -> i64 {
    of_act(CLOSURES_PER_ACT, act_for_day(day))
}

/// **The slowest a pursuer on foot may go**, in px/s: `PURSUIT_MIN_MARGIN` faster than a walk, so walking away
/// cannot end a chase. The band's one statement: `unfair_in_pursuit()` and the pace of the man who takes a
/// passer-by (`EventDef::runs_at_a_passer_by_outside_the_band()`) read it here.
pub fn pursuit_speed_floor() -> f64 {
    WALK_SPEED + PURSUIT_MIN_MARGIN
}

/// **The fastest a pursuer on foot may go**, in px/s: `PURSUIT_MIN_MARGIN` slower than a run, so running away
/// always ends a chase.
pub fn pursuit_speed_ceiling() -> f64 {
    RUN_SPEED - PURSUIT_MIN_MARGIN
}

/// The pursuit fairness contract, and the one place it is stated.
///
/// `unfair_warning_for`'s escape-distance rule is about walking out of a *field*, and a pursuer has no field to
/// walk out of — it follows. So it needs its own contract, and `docs/TODO.md` said what it would have to be
/// stated over before there was anything to state it about: `RUN_SPEED`.
///
/// The clauses, each of them one of the ways a pursuit can be unfair:
///
/// - **Walking must lose.** Faster than `WALK_SPEED` by a real margin, or the mechanic teaches nothing — she
///   strolls away and the run key stays a trap.
/// - **Running must win.** Slower than `RUN_SPEED` by the same margin, or it is not a lesson, it is a death
///   sentence with a keypress attached.
/// - **It must let go in the end**, within `PURSUIT_TIME` (a long cap, amendment 8 of M226), so a pursuer stuck
///   against a wall does not charge her for the rest of the day. Running ends it long before, at
///   `PURSUIT_SHAKEN_OFF`'s rate, so the cap is never what a runner pays for.
/// - **Running has to open more than the radius that ends the day**, over the whole chase. Otherwise running is
///   the correct answer and still not enough.
/// - **An ordinary pursuer's notice is the sight of it coming**, at least `PURSUIT_MIN_NOTICE`. A sent pursuer
///   (`PursuitSpec::Start::ArrivesChasing`) has its badge alone, checked by `EventDef::validate()`, and
///   running may shake it off while it is still offscreen. One that sets off beside her
///   (`PursuitSpec::Start::SetsOffBesideHer`) stands with its warning up for its notice and is owed the
///   badge's heads-up, `OFFSCREEN_WARNING_MIN`, rather than an approach she never sees.
/// - **The chase outlasts being outrun**: one no longer than `PURSUIT_SHAKEN_OFF` ends before anything she does
///   can end it.
/// - **A pursuer that waited for her warns inside its one radius for its `PursuitSpec::warns_for()` and charges
///   if she is still inside once that has run** (`EventInstance::warns_by_radius()`; inbox #788 in
///   minty-lemur). Leaving the radius first is never charged, and once charged walking loses and running wins
///   by the speed clauses above. `tests/test_events_pursuit.gd` walks it.
/// - **It stands off inside its own field.** A pursuer holding a stand-off outside `outer_radius` emits nothing
///   at her for the whole of the phase that is supposed to *be* the warning: no meter, no `!` over her head,
///   and a telemetry entry that cannot say what raised the mark. This one was found by walking a rig rather
///   than by reading it.
/// - **A pursuer put down beside her keeps a least gap** (`pursuit::least_gap_beside_her()`) when its
///   vehicle says so, and her answer to his raised hand is possible inside his notice: she can be running away
///   at full speed by the time it is over.
/// - **It notices her from outside its own stand-off**, or the notice is spent somewhere it was never going to
///   move from and the telegraph is a formality. (Only a row that waits for her, `EventDef::waits_for_her()`.)
/// - **It cannot notice her from outside its own field.** What she is owed before a lethal thing starts making
///   decisions about her is the chance to have felt it: the meter is the only thing that says a stranger in an
///   alley is worth crossing the road for, and it says nothing at all past `outer_radius`. (Only a row with a
///   notice radius, `EventDef::notice_within()`.)
///
/// **Two clauses that used to be here are gone, and their absence is the design.** The chase used to end at a
/// *distance*, so the contract needed "walking cannot reach it inside the chase" and "running can" — two
/// inequalities in the same three numbers, pulling opposite ways, which is why widening a stand-off silently
/// ate an escape and a robber's trigger once had an eleven-pixel window to live in. `PURSUIT_SHAKEN_OFF` ends
/// it at a *rate* instead, and the first two clauses above then make both facts true by construction: nothing
/// slower than the pursuer can open the gap at all, and nothing faster can fail to.
///
/// **What this contract still cannot see**, and it is why the rig exists: every clause is about the pursuer,
/// and none is about *her*. She is usually walking into the thing when it lunges, and turning round costs
/// ground before the run gains any — so a row can satisfy every line below and still leave a
/// two-tenths-of-a-second window. See `pursuit::standoff()`. The rig in `tests/test_events_pursuit.gd` that
/// has to accelerate is what checks the half this cannot.
///
/// Answers the first clause `chase` breaks, in the order above, as the one sentence the log is told, and nothing
/// for a fair one.
pub fn unfair_in_pursuit(chase: &Chase) -> Vec<String> {
    first_unfair_clause(chase).into_iter().collect()
}

/// What [`unfair_in_pursuit`] weighs of one pursuer.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Chase<'a> {
    /// The row's name, for the sentence.
    pub id: &'a str,
    /// Its pace in px/s.
    pub speed: f64,
    /// How long it keeps after her, in seconds.
    pub chase_time: f64,
    /// The radius that ends the day.
    pub inner: f64,
    /// How long it warns before it lunges.
    pub telegraph: f64,
    /// How near she has to be for it to notice her, 0 for one that does not wait for her.
    pub notice_within: f64,
    /// Where its field ends, 0 for a pursuer without one.
    pub outer: f64,
    /// The reach its stand-off is measured from where that is not `inner`, or 0.
    pub standoff_from: f64,
    /// Whether it is sent and comes chasing from its first moment.
    pub arrives_chasing: bool,
    /// Whether it is put down beside her and sets off from there.
    pub sets_off_beside_her: bool,
    /// How near to her it may be put down, or 0 for one that says nothing of it.
    pub least_gap: f64,
}

/// How long a car takes to get from one junction to the next at a middling cruise. The unit the whole signal
/// cycle is built out of; see `SIGNAL_PROGRESSION_BLOCKS`. `apart` is the distance in px from one junction of
/// the main road to the next (`TrafficSignals`).
pub fn signal_travel_seconds(apart: f64) -> f64 {
    apart / ((CAR_SPEED.x() + CAR_SPEED.y()) * 0.5)
}

/// One full cycle of a signalled junction, both arms and both ambers.
pub fn signal_cycle_seconds(apart: f64) -> f64 {
    2.0 * SIGNAL_PROGRESSION_BLOCKS as f64 * signal_travel_seconds(apart)
}

/// What is left of the cycle for the main road, which is most of it — the spine carries five times an ordinary
/// street's traffic, so an even split starves it and backs the queue through the junction behind. `box` is the
/// junction box's length along the main road, in px, which the amber clears.
pub fn signal_main_green_seconds(apart: f64, box_px: f64) -> f64 {
    signal_cycle_seconds(apart) - SIGNAL_SIDE_GREEN_SECONDS - signal_amber_seconds(box_px) * 2.0
}

/// **The amber between the two arms of a junction whose box is `box` px long along the main road**: 2.4 s on a
/// box of 240 px and 2.8 s on one of 288.
///
/// It is a clearance period rather than a warning — the crossing arm stays red through it, and a car too close
/// to stop is treated as already in the box — so it is as long as a car that commits as it begins takes to
/// clear the box for whoever walks on the side street's green: the last distance the slowest car can stop in,
/// the box, and the front half of its body heading up the screen, as the main road runs, which is the half that
/// kills.
pub fn signal_amber_seconds(box_px: f64) -> f64 {
    let commits_at = CAR_SPEED.x() * CAR_SPEED.x() / (2.0 * CAR_BRAKE);
    let front_half = VehicleFootprint::of(vehicle_footprint::CROWD_CAR).half_length(true);
    fair_with_a_spare((commits_at + box_px + front_half) / CAR_SPEED.x())
}

/// **Seconds of its own travel before its nose reaches her at which a car sounds its horn at somebody in its
/// lane on a road `road_width` px wide**: 2.2 s on 96 px and 2.9 on 128, counted over the way a car speeding up
/// covers speeding up (`CarStrategy::travel_speeding_up()`). The crowd's cars (`Crowd::_horn()`) and the cars
/// of the events (`EventCarDriving`) alike, each asked for the road she stands on (`WorldMap::road_px_at()`).
/// This is the traffic fairness contract, and `tests/test_tuning_fairness.gd` holds the warning she gets to it.
pub fn car_horn_time(road_width: f64) -> f64 {
    fair_with_a_spare(road_width * CAR_HORN_CROSSINGS / WALK_SPEED)
}

/// Shortest horn a lethal car may fairly give on a road `road_width` px across, which is what she has to clear
/// when it goes: long enough to walk out of the carriageway before the car arrives, with the same doubled
/// margin every other hard fail gets. What `tests/test_tuning_fairness.gd` and the lethal vehicles' tests hold
/// their warning to.
pub fn required_horn_time(road_width: f64) -> f64 {
    road_width * TELEGRAPH_HARD_FAIL_MARGIN / WALK_SPEED
}

/// **How far from her the crowd asks a car whether it sounds its horn**, on streets whose widest road is
/// `widest_road` px: as far as the fastest car drives in the longest horn there is, and half a car at its
/// longest, heading across the screen, since the horn is timed from the nose and the distance is to the car's
/// middle. Any nearer and the watch, not the car's speed, would say when she is warned.
pub fn car_horn_watch(widest_road: f64) -> f64 {
    let half_car = VehicleFootprint::of(vehicle_footprint::CROWD_CAR).half_length(false);
    CAR_SPEED.y() * car_horn_time(widest_road) + half_car
}

/// People on the streets in a given act.
pub fn crowd_pedestrians(act: i64) -> i64 {
    of_act(CROWD_PEDESTRIANS_PER_ACT, act)
}

/// Cars on the roads in a given act.
pub fn crowd_cars(act: i64) -> i64 {
    of_act(CROWD_CARS_PER_ACT, act)
}

/// The longest act, in days. What the calm-area floor is stated over.
pub fn longest_act_days() -> i64 {
    let mut longest = 0;
    for act in 0..ACT_START_DAYS.len() as i64 {
        let span = act_days(act + 1);
        longest = longest.max(i64::from(span.y - span.x + 1));
    }
    longest
}

/// How many calm areas a city has to have: one per day of the longest act, plus one in reserve.
/// `tests/test_tuning_fairness.gd` holds `CityGenerator::MIN_CALM_BLOCKS` to at least this.
pub fn calm_areas_needed() -> i64 {
    longest_act_days() + 1
}

/// The first and last day of the act `act` (1-based, inclusive), as `Cell(first, last)`: the last act runs to
/// the end of the run.
pub fn act_days(act: i64) -> Cell {
    let index = act_index(act, ACT_START_DAYS.len());
    let first = ACT_START_DAYS[index];
    let last = ACT_START_DAYS
        .get(index + 1)
        .map_or(RUN_LENGTH_DAYS, |next| next - 1);
    Cell::new(first as i32, last as i32)
}

/// Returns the 1-based act number for a given 1-based day.
pub fn act_for_day(day: i64) -> i64 {
    let mut act = 1;
    for (nth, first) in (1..).zip(ACT_START_DAYS) {
        if day >= *first {
            act = nth;
        }
    }
    act
}

/// Length of a given day in seconds: an ordinary day (1 to 5) or, once curfew is announced (day 6 on), the
/// shorter curfew day.
pub fn day_length(day: i64) -> f64 {
    if day >= 6 {
        return CURFEW_DAY_LENGTH_SECONDS;
    }
    DAY_LENGTH_SECONDS
}

/// The one density every visible sign of decline reads — cracked ground, litter, sacks, shuttered fronts — so
/// the city degrades as one thing rather than as several unrelated rolls. Zero before `DEGRADATION_FIRST_DAY`,
/// rising the way the day's events rise, to 1.0 on the run's last day. A per-block factor (a `BURNT_OUT` block
/// further gone than a `RESIDENTIAL` one) can multiply this later; nothing below reads anything but this one
/// number today.
pub fn degradation_for(day: i64) -> f64 {
    if day < DEGRADATION_FIRST_DAY {
        return 0.0;
    }
    clampf(
        (day - DEGRADATION_FIRST_DAY + 1) as f64
            / (RUN_LENGTH_DAYS - DEGRADATION_FIRST_DAY + 1) as f64,
        0.0,
        1.0,
    )
}

/// The fairness contract from docs/EVENTS.md: a player who starts walking away the instant an event becomes
/// visible must clear its outer radius before it reaches full intensity.
///
/// `warning` is the seconds from that instant to the earliest it can reach her — `EventDef::warning_time()`,
/// which for a row in the world while it telegraphs is its telegraph. Held against `required_telegraph_time()`.
/// A row warned of before it exists is checked by `unfair_warning_before_it_is_there()` instead.
///
/// Answers why the geometry is unfair, as the sentence the log is told, or `None` for a fair one.
///
/// Where a caller has none of its own: `speed` is `0.0`.
pub fn unfair_warning_for(
    id: &str,
    warning: f64,
    inner_radius: f64,
    outer_radius: f64,
    hard_fail: bool,
    speed: f64,
) -> Option<String> {
    let required = required_telegraph_time(inner_radius, outer_radius, hard_fail, speed);
    if warning + 0.001 < required {
        return Some(format!(
            "Unfair event '{id}': warned {}s before it can reach her < required {}s \
             (inner {}, outer {}, hard_fail {hard_fail})",
            fixed(warning, 2),
            fixed(required, 2),
            fixed(inner_radius, 0),
            fixed(outer_radius, 0),
        ));
    }
    None
}

/// The same contract for a row warned of before it exists, whose minimum is not its geometry's: `warning`
/// (`EventDef::warning_time()`, from its badge to its reach) against `minimum`
/// (`EventDef::minimum_telegraph()`: `OFFSCREEN_WARNING_MIN`). Answers
/// why it is short, or `None`.
pub fn unfair_warning_before_it_is_there(id: &str, warning: f64, minimum: f64) -> Option<String> {
    if warning + 0.001 < minimum {
        return Some(format!(
            "Unfair event '{id}': warned {}s before it can reach her < required {}s",
            fixed(warning, 2),
            fixed(minimum, 2),
        ));
    }
    None
}

/// Shortest telegraph an event with this geometry may have and still be fair. Kept separate from
/// unfair_warning_for() so tests can check the contract without tripping the error it raises.
///
/// A stationary event only has to be walked out of, so the escape distance is the falloff band. An event
/// travelling FASTER than the player sweeps its whole outer radius across the street instead — you cannot
/// outwalk it, you can only get off its line — so the escape distance is the full radius. An event slower than
/// walking pace (a dog walker) can simply be walked away from, so it uses the stationary rule.
///
/// **Both distances are stated over the row's own forward reach, `outer_radius · field::scale(e)`, not the
/// catalogued `outer_radius` alone** — a moving field now reaches further ahead of itself than it is wide (see
/// `field::scale()`), and the escape she is owed is the ground she actually has to clear, not the number the
/// row was authored with. The band case scales the same way: `(outer_radius − inner_radius) · field::scale(e)`
/// is the band's own width stretched forward, since the near edge of an approaching field arrives sooner too.
/// `e` is zero for a stationary row, where `field::scale(0)` is 1.0 and both escapes are exactly what they
/// always were.
///
/// Where a caller has none of its own: `speed` is `0.0`.
pub fn required_telegraph_time(
    inner_radius: f64,
    outer_radius: f64,
    hard_fail: bool,
    speed: f64,
) -> f64 {
    let margin = if hard_fail {
        TELEGRAPH_HARD_FAIL_MARGIN
    } else {
        1.0
    };
    let scale = field::scale(field::eccentricity(speed));
    let escape = if speed > WALK_SPEED {
        outer_radius * scale
    } else {
        (outer_radius - inner_radius) * scale
    };
    escape * margin / WALK_SPEED
}

/// The entry of a table by act for the act `act`, its first or last for an act the table does not have.
fn of_act(table: &[i64], act: i64) -> i64 {
    table[act_index(act, table.len())]
}

/// `clampi(act - 1, 0, size - 1)`.
fn act_index(act: i64, size: usize) -> usize {
    (act - 1).clamp(0, size as i64 - 1) as usize
}

/// A warning with its spare, rounded up to a tenth of a second.
fn fair_with_a_spare(shortest: f64) -> f64 {
    ((shortest + FAIR_TIME_SPARE) * 10.0).ceil() / 10.0
}

/// The clause [`unfair_in_pursuit`] answers with.
fn first_unfair_clause(chase: &Chase) -> Option<String> {
    let Chase {
        id,
        speed,
        chase_time,
        inner,
        telegraph,
        notice_within,
        outer,
        standoff_from,
        arrives_chasing,
        sets_off_beside_her,
        least_gap,
    } = *chase;
    let px = |value: f64| fixed(value, 0);
    let seconds = |value: f64| fixed(value, 1);
    if speed < pursuit_speed_floor() {
        return Some(format!(
            "Unfair pursuit '{id}': {}px/s is not enough faster than a walk ({})",
            px(speed),
            px(WALK_SPEED)
        ));
    }
    if speed > pursuit_speed_ceiling() {
        return Some(format!(
            "Unfair pursuit '{id}': {}px/s cannot be outrun ({})",
            px(speed),
            px(RUN_SPEED)
        ));
    }
    if chase_time <= 0.0 || chase_time > PURSUIT_TIME * 2.0 {
        return Some(format!(
            "Unfair pursuit '{id}': a {}s chase is not something a run can end",
            seconds(chase_time)
        ));
    }
    let opened = (RUN_SPEED - speed) * chase_time;
    if opened < inner {
        return Some(format!(
            "Unfair pursuit '{id}': running opens {}px over {}s, less than the {}px that ends the day",
            px(opened),
            seconds(chase_time),
            px(inner)
        ));
    }
    let least_notice = if sets_off_beside_her {
        OFFSCREEN_WARNING_MIN
    } else {
        PURSUIT_MIN_NOTICE
    };
    if !arrives_chasing && telegraph < least_notice {
        return Some(format!(
            "Unfair pursuit '{id}': {}s of notice is not enough ({}s)",
            seconds(telegraph),
            seconds(least_notice)
        ));
    }
    if chase_time <= PURSUIT_SHAKEN_OFF {
        return Some(format!(
            "Unfair pursuit '{id}': a {}s chase is shorter than the {}s of being outrun that ends it, \
             so nothing she does matters",
            seconds(chase_time),
            seconds(PURSUIT_SHAKEN_OFF)
        ));
    }
    let forward_reach = outer * field::scale(field::eccentricity(speed));
    let measured_from = if standoff_from > 0.0 {
        standoff_from
    } else {
        inner
    };
    let standoff = pursuit::standoff(speed, measured_from);
    if standoff > forward_reach && outer > 0.0 {
        return Some(format!(
            "Unfair pursuit '{id}': it stands off at {}px and reaches {}px, so its whole notice is \
             spent outside its own field",
            px(standoff),
            px(forward_reach)
        ));
    }
    if least_gap > 0.0 {
        if !pursuit::leaves_her_room_to_answer(least_gap, measured_from) {
            return Some(format!(
                "Unfair pursuit '{id}': it is put down {}px from her, less than the {}px that leaves \
                 her room to answer his raised hand",
                px(least_gap),
                px(pursuit::least_gap_beside_her(measured_from))
            ));
        }
        if !pursuit::lasts_until_she_can_run(telegraph) {
            return Some(format!(
                "Unfair pursuit '{id}': {}s of notice is less than the {}s she needs to be running \
                 away from a walk toward him",
                fixed(telegraph, 2),
                fixed(pursuit::time_to_run_from_a_walk(), 2)
            ));
        }
    }
    if notice_within <= 0.0 {
        return None;
    }
    if notice_within <= standoff {
        return Some(format!(
            "Unfair pursuit '{id}': it notices her at {}px and stands off at {}px, so its whole \
             notice is spent standing still",
            px(notice_within),
            px(standoff)
        ));
    }
    if notice_within > forward_reach {
        return Some(format!(
            "Unfair pursuit '{id}': it notices her at {}px and reaches {}px, so it decides about her \
             before she can feel it at all",
            px(notice_within),
            px(forward_reach)
        ));
    }
    None
}

#[cfg(test)]
mod tests;
