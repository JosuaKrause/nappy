//! Replaces `src/events/data/event_catalogue.gd`.

use crate::{ChargerTiming, DaySpec, EventDef};
use base::{EventKind, OrderedMap, StreetLattice, tuning};
use std::rc::Rc;

use crate::catalogue_rows::{self, Writing};
use crate::event_def::Look;
use crate::pursuit_spec::Start;
use crate::{Aftermath, BodySpec, LethalSpec, LookSpec, PursuitSpec, TakeSpec, WarningSpec};
use base::GroundShape;

/// The id of the burnt-shell row, and the `run.attempt_spend().scars()` id day 3's fire leaves
/// (`_burning_building()`'s own `aftermath.scar_id()`): read by `EventDef::burns_its_front()` and by
/// `CityFronts::mark_the_burnt_frontage()`, which turns the building behind the scar burnt.
pub const BURNT_SHELL_ID: &str = "burnt_shell";

/// The other answer to *prevents the player from walking past it*: **off**, and one line from being on. True
/// makes the crash a row that ends the day (`ends_the_day()`), as a fire is, so the gaps end the day rather
/// than costing more of it than she can carry. The built default is the expensive reading, because a wall that
/// kills has no price to weigh and the verb of this game is *where do I walk*.
///
/// Flipping it takes the row's inner radius to `CAR_ACCIDENT_LETHAL_INNER_RADIUS` and its telegraph to the
/// doubled hard-fail margin; `EventCatalogue::_car_accident()` is the only reader of either.
pub const CAR_ACCIDENT_GAPS_ARE_LETHAL: bool = false;

/// What a car crash emits, per second at the middle of its own band: the one seal that makes any noise at all,
/// and the one place *a closure is silent* (`docs/CITY.md`) does not hold. Its body is the two cars and whoever
/// stands there (`CarCrash`), so the picture's own gaps are walkable ground and this is what stands in the way
/// instead.
///
/// **Set by the walk, not derived.** `tests/probes/m118_crash_gap.gd` walks the sidewalk gap and the gap beside
/// the cars at `tuning::WALK_SPEED` across several seeds and reports the **cheapest** line through them, since
/// a guarantee about a price is a guarantee about the price she can get. The price asked is over the
/// `tuning::METER_MAX / 2` line `tests/crowd_rig.gd` draws between *expensive* and *fatal*, deliberately on the
/// fatal side, so a meter that is not fresh cannot carry it: at this number the line costs a little under 64 of
/// the hundred points, from where the crash is first heard to where it is last heard. **It costs the same on
/// every street**, since she walks across the band and the field reaches as far along a wide street as along a
/// narrow one. `tests/test_seals.gd` asserts that walk rather than this number.
///
/// **What it buys is the meter, not the day**: the pram's nearly-crying cue is the turn-back signal, and a
/// fresh meter can still force the pass at the price of the rest of the day. `CAR_ACCIDENT_GAPS_ARE_LETHAL` is
/// the other reading, left switchable.
pub const CAR_ACCIDENT_INTENSITY: f64 = 64.0;

/// The radius that would end the day under `CAR_ACCIDENT_GAPS_ARE_LETHAL`, measured from the scene's own
/// centre. Above how far the cars reach from it, corners included, plus her 14px body, so she can reach the
/// thing that kills (`EventDef::validate()` refuses a lethal row whose body holds her outside its own inner
/// radius), and inside the 96px the crash is heard within.
pub const CAR_ACCIDENT_LETHAL_INNER_RADIUS: f64 = 90.0;

/// **How long a charger that waits for her warns before he charges**, in seconds, while she stays inside his
/// one radius (`PursuitSpec::warns_for()`, `EventInstance::warns_by_radius()`; inbox #788 in minty-lemur), and
/// how long a door's guard warns once she has crossed its line (`CheckpointController`). If she leaves the
/// radius the warning stops; if she stays, the charge starts. Shorter than the 2s the player found too long
/// (curly-moose #803), and as short as the radii it is played with allow: the measurement that keeps it fair is
/// per row (`tests/probes/charger_warning.gd`): a walker who turns back the moment his warning starts is out of
/// his radius before it runs out, and so is one he first sees just outside his stand-off, deep inside his
/// radius; one who stands in it is caught. The run plays it through `ChargerTiming`, so `--chargers` can try
/// another.
pub const CHARGER_WARNING: f64 = 1.75;

/// **How far every charger notices her against the radius its row is written with**: a factor on every written
/// notice radius (`ChargerTiming::notice()`), the waiting dog's 130px, the alley robber's 180px (and every man
/// drawn as him), the hunting roadblock's guard's and the hunting vans' `event_def::HEAT_HUNTS_WITHIN` and the
/// investigating patrol's `event_def::HEAT_INVESTIGATE_WITHIN`, since the player found 180px way too small for a
/// charger to notice her within, in general (curly-moose #803). Played with `CHARGER_WARNING`, and as wide as
/// that warning lets it be: the warning still runs out with her out of his radius in every walk
/// `tests/probes/charger_warning.gd` takes. The run plays it through `ChargerTiming`, so `--chargers` can try
/// another.
pub const CHARGER_REACH: f64 = 1.25;

/// How far past a door body's own solid edge the inspection starts (PLAYTEST-57).
///
/// **Stated over the hut, never over her.** Her centre is stopped `obstructs_within() +
/// Tuning.PLAYER_BODY_RADIUS` (32 + 14 = 46px) from a door body's centre, and further when the pram's own body
/// is between, so a trigger stated as a radius from the hut's *centre* has to be larger than whatever she
/// happens to be pushing. Measured from the hut's wall, one number covers every pram: 48px clears her own
/// body's 14px stand-off and the widest the pram has reached ahead of her, and starts the inspection while she
/// is still walking up. See `HoldSpec::past_its_edge()`.
pub const CHECKPOINT_DETAIN_REACH: f64 = 48.0;

/// Seconds a `checkpoint_hut` detention holds her. Short rather than heavier than `chatting_mother`'s 5s: a
/// toll paid at every crossing of a region wall has to stay cheap to repeat, where a conversation is spent
/// once. See `HoldSpec::detains_for()`.
pub const CHECKPOINT_DETAIN_SECONDS: f64 = 2.0;

/// Seconds between two off-screen explosions inside the building. Section one is relatively minimal and an
/// explosion is its only city-wide beat, so it is spaced like the director's own
/// `EventDirector::AHEAD_INTERVAL` band: eight of them over a 180s clock flash the hallway windows more than
/// once without the basement becoming a drum.
pub const FINALE_EXPLOSION_INTERVAL: f64 = 22.0;

/// **How far the escape city's explosion is heard**, in px: its field's outer radius (`_finale_explosion()`).
pub const FINALE_EXPLOSION_HEARD_WITHIN: f64 = 520.0;

/// **How long the escape city's explosion's bang lasts**, in seconds: a sharp spike is a short `duration` at
/// high peak, since there is no `impulse` field (`CLAUDE.md`, "Things deliberately not done"). What
/// `FINALE_EXPLOSION_SET_OFF_WITHIN` is set against.
pub const FINALE_EXPLOSION_SECONDS: f64 = 1.2;

/// **How near she comes to an escape city's explosion before its place sets it off**, in px
/// (`_finale_explosion()`, `SetOffWatch`): its field's reach and as far again as she runs while its badge is up
/// (`tuning::WARNING_ALONE_MAX`) and its bang lasts (`FINALE_EXPLOSION_SECONDS`), about 1020px. **Heading
/// straight at one, at a walk or a run, she hears none of its bang**: it reaches her only where she comes at it
/// from the side or turns toward it while it bangs. This is the least: `SetOffWatch` sets it off from further,
/// where it has to be further to stay out of her sight until its badge has run, so that the badge never comes
/// down without its bang.
pub const FINALE_EXPLOSION_SET_OFF_WITHIN: f64 = FINALE_EXPLOSION_HEARD_WITHIN
    + (tuning::WARNING_ALONE_MAX + FINALE_EXPLOSION_SECONDS) * tuning::RUN_SPEED;

/// **How far the escape city's explosion is felt as a shake of her view**, in px: half as far again as its
/// noise needs it set off (`FINALE_EXPLOSION_SET_OFF_WITHIN`, about 1530px), so that one going off out of her
/// sight shakes the view, about a third of the full shake where it goes off furthest, without its noise
/// reaching her (`FINALE_EXPLOSION_HEARD_WITHIN`). Open to the player (minty-lemur #785).
pub const FINALE_EXPLOSION_FELT_WITHIN: f64 = FINALE_EXPLOSION_SET_OFF_WITHIN * 1.5;

/// How long one vent blows, in seconds, once its notice is over: the *on* half of the on/off split, against the
/// periods above.
///
/// **Short against every period**, so a vent's corridor is open for longer than it is shut (the shortest period
/// leaves twice as long open again). A gap she can walk through is what she is waiting for, and
/// `BuildingPlan::FINALE_STEAM_PERIODS` states the floor under that gap. A vent closes a corridor with no way
/// round it, so the pocket between two of them is shut at both ends only for as long as the shorter of the two
/// overlaps, which is bounded by this.
pub const FINALE_STEAM_BLOWS_FOR: f64 = 2.0;

/// **What it costs when the man an investigating car let out reaches her**, in points of the excitement meter,
/// landed on her standing beside him: he stops her, and his own field charges this over
/// `tuning::OFFICER_STOP_SECONDS`, fading, before he walks back to his car (`PursuitSpec::stop_excitement()`;
/// inbox #669 in coral-lark).
///
/// **Substantial, and never the end of a day on its own**: nearly four contacts' worth (eleven points each,
/// `Crowd::BUMP_INTENSITY`) and well over a conversation's 25 (`tuning::CHAT_EXCITEMENT`), so being reached is
/// a thing she pays for rather than a bump; and under `tuning::METER_MAX` with the rest of the encounter (the
/// car is quiet from its stop until it has left her, `EventInstance::is_quiet_for_its_man()`), so from a calm
/// meter it never ends the day. Only a meter already high enough to carry her to the cap and past
/// `Baby::EXCITEMENT_OVERFLOW_TO_CRY` does. It is his field, spent in a second at its full width, so walking
/// away the instant he reaches her takes little of it off; a sleeping baby takes `Baby::SLEEPING_SENSITIVITY`
/// of it, as of everything.
///
/// **His amber caret before the stop stands only while this, times her sensitivity, is at least
/// `tuning::EXPECTED_IMPACT_POINTS`** (`EventExcitement::_expected_catch_at()`), and
/// `tests/test_event_carets.gd` holds the relationship.
pub const OFFICER_STOP_EXCITEMENT: f64 = 40.0;

/// `person.svg` is 18px across. A man you edge past on a sidewalk rather than walk through.
pub const PERSON_BODY: f64 = 11.0;

/// Half of the one tile a blow shuts, which its cloud is drawn wider than. What makes a vent a **gate** rather
/// than a lane to thread is where it stands: on a cell where the basement corridor is one tile (32px) wide, her
/// centre is held 30px out and the walls leave it 16px either side of the middle, so there is no line past a
/// vent that is blowing, which is the whole of the timing puzzle.
pub const STEAM_VENT_BODY: f64 = 16.0;

/// How close a masked man gets before he has the baby. One number for both of them: the man on the escape's
/// stairs (`masked_pursuer`) and the guard who leaves a `roadblock` are the same figure, and a reach is a
/// property of a person rather than of where he stands. Stated here rather than at either row, so the two
/// cannot drift apart.
pub const MASKED_MAN_REACH: f64 = 28.0;

/// How close the masked man on the escape's stairs gets before he has the baby, inside the field he shares with
/// the roadblock's guard (`MASKED_MAN_REACH`): narrower, so a runner clears him (inbox #865 in minty-dolphin),
/// and wider than she can get from the middle of a flight, 11.5px of play either side of it, so nobody stands
/// aside on the stairs and lets him by.
pub const MASKED_PURSUER_CATCH: f64 = 23.5;

/// How long the masked man's badge is up alone before he sets off, in seconds: her step onto the door puts it
/// up, and he has to be in the world before the door has put her down on his stairs, where she would see him
/// appear (`InteriorScene::FADE_SECONDS`), so he runs through the rest of the black and the picture's coming.
pub const MASKED_PURSUER_BADGE_ALONE: f64 = 0.22;

/// How far from where the masked man starts, on the first steps of the top flight, she is put down on the
/// landing in the middle of his stairs, in px: the straight line, measured on the building
/// (`tests/test_building_plan.gd` compares the two). What his warning is counted from
/// (`EventDef::warning_time()`).
pub const MASKED_PURSUER_STARTS_WITHIN: f64 = 264.5;

/// `mast.svg` is thinner than a person: a pole, not a body to edge past. Solid enough that she cannot walk
/// through it; the field, not the pole, is what a route goes round.
pub const MAST_BODY: f64 = 6.0;

/// How far behind the loose dog its slack lead trails on the ground, in px (`LookSpec::trailing()`): what
/// `LooseDogLook` draws and everything the row can put on the screen includes.
pub const LOOSE_LEAD_REACH: f64 = 26.0;

/// How far behind their leader the schoolchildren string out, in px (`LookSpec::trailing()`): the furthest
/// child's slot in `FigureLook`, weave included, is within it, so everything the pack can put on the screen is
/// inside the box the no-pop-in question uses, and the pack is gone only once its last child is out of her
/// sight (`EventDef::out_of_sight_beyond()`).
pub const SCHOOLCHILDREN_TRAIL: f64 = 56.0;

/// How far behind the robber the policeman chasing him runs, in px (`LookSpec::trailing()`): where `FigureLook`
/// draws him, back along the ground the robber ran, so everything the pair can put on the screen is inside the
/// box the no-pop-in question uses, and the pair is gone only once the policeman is out of her sight
/// (`EventDef::out_of_sight_beyond()`).
pub const CHASE_TRAIL: f64 = 64.0;

/// How far day 13's guard comes after her before he gives up, in px of the streets he walks: about seven blocks
/// with their streets, 22 seconds at his pace. Walking away loses to him over it from anywhere he can see her.
pub const TASK_GUARD_CHASES_FOR_GROUND: f64 = 3900.0;

/// An unhurried walk, under half hers (`tuning::WALK_SPEED`, 124px/s): somebody going to a shift, and somebody
/// she can catch.
pub const NEIGHBOR_WALK_SPEED: f64 = 46.0;

/// How long before a walk would reach their middle the squirrels sit up, in seconds of her walking.
pub const SQUIRRELS_NOTICE_SECONDS: f64 = 1.3;

/// How much ground she walks while the alley mouse holds still, in px: it notices her at 150, so it dashes
/// across some 20 in front of her.
pub const MOUSE_HOLDS_FOR_GROUND: f64 = 129.0;

/// How fast the neighbor goes once warned: a run, not a walk.
pub const NEIGHBOR_RUN_SPEED: f64 = 150.0;

/// The van's body: a capsule of this radius round a spine of this half length, the picture's own 46px by 26px,
/// laid along its heading.
pub const VAN_BODY_RADIUS: f64 = 13.0;

pub const VAN_BODY_HALF_LENGTH: f64 = 10.0;

/// The peak of the van's field, in points a second: lower than a wall's, since it is a car that passes her in a
/// lane and not a place she is kept away from, and low enough that a drive-by costs her no more than twice a
/// patrol car's pass where that pass nets above zero (`docs/COSTS.md` prices the pass net of the walking
/// decay). Measured (`tests/probes/brisk_marmot_van_cost.gd`).
pub const VAN_PEAK: f64 = 9.5;

/// The van's telegraph, over the 3.1s `tuning::unfair_warning_for()` asks of a row at this speed and field. The van
/// that is sent is warned of by its badge instead (`SentAhead::warned_first()`).
pub const VAN_TELEGRAPH: f64 = 4.4;

/// The lowered boom's body is the arm: a capsule laid across the street (`BodySpec::across_its_street()`), its
/// spine reaching from either side of the gate's ground point to the rounding's start and rounded by 12px, so
/// it reaches half the road either way (`BodySpec::Span::Road`): 48px on a road of 96px, with a spine 36px
/// either side (64 and 52 on a road of 128). **Flat along the arm**: her centre stands at most 38px off the
/// street's middle between the two huts' bodies on a street running across (each stands 84px off and reaches
/// 32, and her body is 14px; 58px on a street running up, its huts 104px off), so every point she can press the
/// arm at lies on its straight side, where a 32px disc slid her round its edge toward the hut beside it. **Its
/// reach is half the road, the disc's**: the arm's ends are tangent to the huts' bodies as the disc was, on
/// whichever street the door stands, every reach read off the row (the planners' clearances, the rig's ground
/// under the boom, how near the arm may be to her before it stays up) is unchanged on the road it was written
/// for, and the lane tiles the disc covered, whose centres lie on the spine, stay covered. Each of the two
/// roads has a picture of its own (`BarrierKit::boom()`).
pub const CHECKPOINT_BOOM_RADIUS: f64 = 12.0;

/// Every event in the game, defined in code: reviewable in a diff, validated on load, and assertable over the
/// whole catalogue in a test. See docs/EVENTS.md for the catalogue table and the reasoning behind each row.
#[derive(Clone, Debug)]
pub struct EventCatalogue {
    /// **How this catalogue plays every charger's warning and notice** (`ChargerTiming`): what every row below
    /// is built from, handed in when the catalogue is made.
    chargers: ChargerTiming,
    /// How the city's streets are laid out: what every row that is measured by a street is built from.
    lattice: Rc<StreetLattice>,
    all: Vec<Rc<EventDef>>,
    /// Every row at every level of heat it answers to, keyed by its id and the level. See `heated()`.
    hot: OrderedMap<(&'static str, i64), Rc<EventDef>>,
    /// The building's three derived rows, built once. See `building_fire()`, `explosion_outside()` and
    /// `building_rat()`.
    building_fire: Rc<EventDef>,
    building_rat: Rc<EventDef>,
    explosion_outside: Rc<EventDef>,
    escape_van: Rc<EventDef>,
    lesson_dog: Rc<EventDef>,
    task_guard: Rc<EventDef>,
    /// Derived copies of the pursuer on foot, as he gets out of a vehicle, keyed by his row's id, whether his
    /// catch is a stop, whether he keeps his least gap and whether he warns by his raised hand alone. See
    /// `man_out_of()`.
    task_guard_sent: Rc<EventDef>,
    /// **What an explosion leaves in the road, one lane wide**, and it stays there for the rest of the sequence
    /// like `impact_crater`: `duration` 0, silent, solid, and its radii `barricade`'s for the same reason as
    /// that row's.
    ///
    /// **One lane, so the trucks come past it** *(minty-lemur #785: what she meets in the escape is trucks
    /// first, then explosions; craters already there when she walks towards them; PLAYTEST-50: impact craters
    /// of various sizes, 1x1, 2x2 and 3x3 tiles)*. A burst goes off on a road tile, the middle of one lane of
    /// its street's two, and `impact_crater_1x1.svg` is 32px across, so `point(16)` covers the middle of that
    /// lane's tile and of no other (`GroundShape::tiles_under()`): the other lane stays a car's, and a truck
    /// sent down her street drives round the hole in it (`WayOn::driven()`) where a crater across the whole
    /// road would refuse every truck for the streets either side of it. She walks round it as round any body.
    /// The 2x2 crater stays where no truck drives: across the streets the escape seals (`SealPlanner`'s
    /// `finale_craters`, `impact_crater`).
    ///
    /// **The body is the picture**, as `impact_crater`'s: `point(16)` is half the picture's width, so the
    /// ground she cannot walk on is the hole she can see. Built once, so the row the explosion leaves
    /// (`Aftermath::then()`) is this catalogue's own `lane_crater`, the very row `by_id()` answers.
    the_lane_crater: Rc<EventDef>,
}

impl EventCatalogue {
    /// Builds every row there is, the ones made out of another included: the heated, the man out of each vehicle in each
    /// of his ways, the building's, the lesson's and the task's. **Nothing is made on being asked**, so a catalogue is
    /// only read afterwards and every question answers the same `Rc`. The composition root makes the run's once, from
    /// `RunConfig::charger_timing()`, and hands it to every reader of a row: one that made its own would play the chargers at
    /// another timing. `lattice` is how the streets of the run's city are laid out, the one its map is made with, since a
    /// band across a street is as wide as the street. The explosion is handed the catalogue's own crater,
    /// so the row it leaves is the row `by_id()` answers.
    ///
    /// It stops the program on a row that `EventDef::validate()` has anything to say of.
    pub fn new(chargers: &ChargerTiming, lattice: &Rc<StreetLattice>) -> Self {
        let lattice = Rc::clone(lattice);
        let writing = Writing {
            lattice: &lattice,
            chargers,
        };
        let all = catalogue_rows::build(writing);
        let find = |id: &str| {
            Rc::clone(
                all.iter()
                    .find(|def| def.id() == id)
                    .expect("the catalogue has the row"),
            )
        };
        let mut hot = OrderedMap::new();
        for def in &all {
            if def.answers_to_heat() {
                for level in 1..Self::heat_levels() {
                    hot.insert((def.id(), level), def.at_heat(level, chargers));
                }
            }
        }
        let mut fire = Self::without_its_aftermath(&find("burning_building")).redraft();
        fire.body = BodySpec::solid(GroundShape::point(30.0)).unmet().parked();
        fire.field = find("burning_building")
            .field()
            .at_peak(18.0)
            .pulsing_every(3.0);
        fire.not_sited_from_her_walk();
        fire.scripted_on(0, 1);
        fire.ground(&[]);
        let source = find("finale_explosion");
        let mut bang = Self::without_its_aftermath(&source).redraft();
        bang.field = source.field().through_walls();
        bang.warning = WarningSpec::lasting(crate::warning_spec::DEFAULT_SECONDS);
        bang.set_off_within = 0.0;
        bang.repeat_every = FINALE_EXPLOSION_INTERVAL;
        let mut rat = find("alley_mouse").redraft();
        rat.look = LookSpec::of(Look::Rat);
        let abduction = find("abduction");
        let hot_van = hot
            .get(&(abduction.id(), tuning::RESISTANCE_GOAL))
            .cloned()
            .unwrap_or_else(|| Rc::clone(&abduction));
        let mut van = hot_van.redraft();
        van.hunts = None;
        van.hunting = van.hunting.as_ref().map(|hunt| hunt.one_in(1));
        let mut lesson = catalogue_rows::charging_dog(writing).redraft();
        lesson.id = "charging_dog_tutorial";
        let mut guard = catalogue_rows::alley_robbery(writing).redraft();
        guard.id = "task_guard";
        guard.duration = TASK_GUARD_CHASES_FOR_GROUND / tuning::PURSUER_SPEED;
        let sent = catalogue_rows::robber_giving_chase(writing);
        let mut sent_draft = sent.redraft();
        sent_draft.id = "task_guard_sent";
        sent_draft.warning = sent.warning().badged_for(tuning::WARNING_ALONE_MAX);
        sent_draft.counts_charges_as = "task_guard";
        let the_lane_crater = catalogue_rows::build_lane_crater(writing);
        Self {
            chargers: chargers.clone(),
            building_fire: fire.build(),
            building_rat: rat.build(),
            explosion_outside: bang.build(),
            escape_van: van.build(),
            lesson_dog: lesson.build(),
            task_guard: guard.build(),
            task_guard_sent: sent_draft.build(),
            the_lane_crater,
            all,
            hot,
            lattice,
        }
    }

    /// **The run's catalogue for `timing` on `lattice`**: `held` when it is built from both already, a new one
    /// otherwise. `main.configure()` asks it, so that a recipe's boot, which configures a second time at the
    /// same timing, keeps the catalogue the first built and validated, and every reader of a row is handed the
    /// one catalogue.
    pub fn of_run(
        held: Option<EventCatalogue>,
        timing: &ChargerTiming,
        lattice: &Rc<StreetLattice>,
    ) -> Self {
        match held {
            Some(held) if held.chargers.same_as(timing) && Rc::ptr_eq(&held.lattice, lattice) => {
                held
            }
            _ => Self::new(timing, lattice),
        }
    }

    /// **The charger timing the game ships**: every charger warns for `CHARGER_WARNING` and notices her within
    /// `CHARGER_REACH` times the radius its row is written with.
    pub fn shipped_charger_timing() -> ChargerTiming {
        ChargerTiming::of(CHARGER_WARNING, CHARGER_REACH)
    }

    /// **How this catalogue plays every charger's warning and notice**: what its rows are built from, and what
    /// a door's crossing warns for (`EventManager` hands `CheckpointController` its `warning()`).
    pub fn charger_timing(&self) -> ChargerTiming {
        self.chargers.clone()
    }

    /// How the streets these rows stand on are laid out: the lattice a map for them is made with.
    pub fn lattice(&self) -> &Rc<StreetLattice> {
        &self.lattice
    }

    /// Every heat level a run can reach. Progress runs 0..`RESISTANCE_GOAL`; a task completed past the goal
    /// adds nothing, because full heat is the qualification rather than the last errand.
    pub fn heat_levels() -> i64 {
        tuning::RESISTANCE_GOAL + 1
    }

    /// Every row, built and validated once, in catalogue order: what `tools/cost_table.gd` walks, its table's
    /// fixed row order being this one. The game asks per day (`available_on()`, `of_kind()`, `by_id()`), and so
    /// does a suite (`CatalogueRows::every()`).
    pub fn all(&self) -> &[Rc<EventDef>] {
        &self.all
    }

    /// This row at a resistance level, derived once per run and kept: the cache in front of
    /// `EventDef::at_heat()`, because a day asks for the same heated row once per candidate placement.
    pub fn heated(&self, def: &Rc<EventDef>, level: i64) -> Rc<EventDef> {
        if !def.answers_to_heat() || level <= 0 {
            return Rc::clone(def);
        }
        self.hot
            .get(&(def.id(), level))
            .cloned()
            .unwrap_or_else(|| def.at_heat(level, &self.chargers))
    }

    /// **The roadblock the escape stands on its streets**: the row at full heat, its guards hunting, exactly as
    /// a day's at full resistance progress (inbox #771 in minty-lemur: luring away the guard is enough). Its
    /// band costs nothing and, once the guard on her side has left his post for good, the guard at the far post
    /// walks off too, as on every day (`_roadblock()`, `RoadblockFarGuard`).
    pub fn escape_roadblock(&self) -> Rc<EventDef> {
        self.heated(
            &self
                .by_id("roadblock")
                .expect("the catalogue has a roadblock"),
            tuning::RESISTANCE_GOAL,
        )
    }

    /// **The van the escape sends**: the unmarked van as it comes for her, every one, at every run heat (inbox
    /// #2016 in downy-owl: "there should be another van that attempts to grab the player with no normal person
    /// getting grabbed"; the escape has no people, so nobody is there to take). It is the row at full heat
    /// redrafted with no rung, so it answers to no heat (`EventDef::answers_to_heat()`) and `heated()` hands it
    /// back as it is whatever the run's resistance, the cache keyed on a row's id and the level never reaching
    /// it. A derived copy, built once and validated in `all()`.
    pub fn escape_van(&self) -> &Rc<EventDef> {
        &self.escape_van
    }

    /// **A row with the marks it leaves on a run taken off it**: the scar it records, the row it spawns when it
    /// finishes and the row it calls in when it is first seen. What the escape's rows are made of where those
    /// marks mean nothing: the building's fire whose fire engine has no street to come down, the explosion
    /// whose crater has no road to stand in indoors.
    ///
    /// A **derived copy, never a mutation**, for the reason `EventDef::at_heat()` gives. Its body is the row's
    /// own value, shared: a body is never changed in place.
    pub fn without_its_aftermath(def: &Rc<EventDef>) -> Rc<EventDef> {
        let mut draft = def.redraft();
        draft.aftermath = Aftermath::none();
        draft.build()
    }

    /// **The fire in the building's stairwell**: `burning_building` without its aftermath, and the whole hazard
    /// again. Outdoors the fire costs nothing and stands nothing on the sidewalk (the fire engine it calls in
    /// is the danger); neither belongs in a stairwell. So this one costs the meter while it burns and closes
    /// the shaft it stands in: a 30px body, 18 over the row's 60–260px field, and a 3s pulse, so it breathes
    /// between a quarter of that and all of it (11.25/s on average) and its rim breathes with it. The building
    /// places it (`BuildingPlan`), not her walk, so it is a scripted row on no day rather than a one-shot. Its
    /// id stays the row's, being the same fire to everything that counts or logs it.
    pub fn building_fire(&self) -> &Rc<EventDef> {
        &self.building_fire
    }

    /// **The explosion outside, as it reaches her inside the building**: `finale_explosion` without its crater,
    /// coming every `FINALE_EXPLOSION_INTERVAL` (`repeat_every`). Indoors there is nothing of it to see, so it
    /// is a beat: every window lights (the field passes through walls, `FieldSpec::through_walls()`,
    /// `WorldContext::bang_outside()`) and the row's own field (peak for its `duration`) charges her wherever
    /// she stands. No wall stops it: the bang has already come through them. The building places it where she
    /// is each time it comes, with its notice over, since what the windows say is that it has already happened
    /// (`BuildingPlan`). Its id stays the row's.
    pub fn explosion_outside(&self) -> &Rc<EventDef> {
        &self.explosion_outside
    }

    /// **What crosses the basement before her**: `alley_mouse` in every number, drawn as a rat from its model,
    /// since a mouse of its true size is five pixels long beside her and no animal to the eye. Its id stays the
    /// row's.
    pub fn building_rat(&self) -> &Rc<EventDef> {
        &self.building_rat
    }

    pub fn by_id(&self, id: &str) -> Option<Rc<EventDef>> {
        self.all.iter().find(|def| def.id() == id).cloned()
    }

    /// The loudspeaker mast (the first row that is one, in catalogue order): what the masts' sites, the day's
    /// masts and the resistance's mast task are made of.
    pub fn mast(&self) -> Option<Rc<EventDef>> {
        self.all.iter().find(|def| def.is_a_mast()).cloned()
    }

    /// **The day-3 lesson's own row for `row`**: for the charging dog, `charging_dog_tutorial`, the dog under
    /// an id of its own, which `EventDirector::_teach_the_run()` hands out in place of the first dog it sends
    /// on `tuning::RUN_TAUGHT_DAY`, so its GoatCounter counts (`seen-charging-dog-tutorial`, its
    /// `dog-tutorial-*` charges) are its own (inbox #849 in minty-dolphin); `row` itself for any other. A
    /// derived copy, built once: it shares the dog's picture and every number, and the day's roll never places
    /// it.
    pub fn lesson_of(&self, row: &Rc<EventDef>) -> Rc<EventDef> {
        if row.id() != "charging_dog" {
            return Rc::clone(row);
        }
        Rc::clone(&self.lesson_dog)
    }

    /// **The alley robber who guards a chalk mark**: the alley robbery row itself, standing in the mark's alley
    /// (`ResistanceDirector::_maybe_set_a_trap()`).
    pub fn mark_guard(&self) -> Rc<EventDef> {
        self.by_id("alley_robbery")
            .expect("the catalogue has the mark's guard")
    }

    /// **The guard a door sets on her when she walks under its raised boom**, the row `CheckpointController` is
    /// handed to send (`_door_guard()`).
    pub fn door_guard(&self) -> Rc<EventDef> {
        self.by_id("door_guard")
            .expect("the catalogue has the door's guard")
    }

    /// **Day 13's task guard: the alley robber, waiting in a band round the roadblock**
    /// (`ResistanceDirector::_maybe_set_a_trap()`), moved with her target (`EventManager::move_extra()`) and
    /// set on her when the roadblock's task is done. Every number and the picture are the alley robber's; the
    /// id, `task_guard`, is his own, so GoatCounter's seen, lost-day and charge counts tell him apart from the
    /// robber in an alley. **How long he chases is his own, stated as ground**
    /// (`TASK_GUARD_CHASES_FOR_GROUND`), since he alone is set on her from streets away and what he can reach
    /// decides which roadblocks he comes from. A derived copy, built once, as the catalogue's rows are never
    /// placed by the day's roll.
    pub fn task_guard(&self) -> &Rc<EventDef> {
        &self.task_guard
    }

    /// Every def that may appear on this day, in catalogue order, in the shape `heat` puts them in.
    ///
    /// Where a caller has none of its own: `heat` is `0`.
    pub fn available_on(&self, day: i64, heat: i64) -> Vec<Rc<EventDef>> {
        self.all
            .iter()
            .filter(|def| def.available_on(day))
            .map(|def| self.heated(def, heat))
            .collect()
    }

    /// Where a caller has none of its own: `heat` is `0`.
    pub fn of_kind(&self, kind: EventKind, day: i64, heat: i64) -> Vec<Rc<EventDef>> {
        self.available_on(day, heat)
            .into_iter()
            .filter(|def| def.is_of_kind(kind))
            .collect()
    }

    /// The day-10 neighbor: the same row walking home from out in the city along a path the director gives it,
    /// who **stops at the door** (its route parks where it arrives), walked home into the vans, which is the
    /// task lost, and who, warned first, runs (`departs_at`), which
    /// `EventInstance::leave_for_a_completed_task()` turns away from her. A copy rather than a second row,
    /// since it is the same person in the same picture.
    pub fn neighbor_heading_home(&self) -> Rc<EventDef> {
        let row = self
            .by_id("neighbor")
            .expect("the catalogue has the neighbor");
        let mut draft = row.redraft();
        draft.body = row.body().parked();
        draft.route = row.route().parking_where_it_arrives();
        draft.departs_at = NEIGHBOR_RUN_SPEED;
        draft.build()
    }

    /// The pursuer on foot on the walk `spec` describes: the policeman until guards walk the city, the
    /// guardsman once they do (`DaySpec::guards_walk_the_city()`: from day 9 on a day's, and in the escape's
    /// city).
    pub fn on_foot_on(&self, spec: &DaySpec) -> Rc<EventDef> {
        self.by_id(if spec.guards_walk_the_city() {
            "guardsman_giving_chase"
        } else {
            "policeman_giving_chase"
        })
        .expect("the catalogue has both men on foot")
    }

    /// **The man `vehicle` lets out on the walk `spec` describes** (`EventDef::investigates()`): the patrol
    /// car's one, the hunting raid's and unmarked van's two. `vehicle` is the row as it is sent, and the man is
    /// chosen from its live hunt (`EventDef::presses_by_its_men()`), so a vehicle that hunts under no heat is
    /// asked what it does and not what rung it stands on. He is the day's pursuer on foot (`on_foot_on()`: the
    /// policeman row through day 8, the guardsman row from day 9), his own row, getting out at the vehicle's
    /// door in her view (merry-stork; inbox #669 in coral-lark). **In play he is a guardsman but for one man**:
    /// what a day sends is fixed at its dawn from the tasks done before it, and one task counts a day from day
    /// 6, so the patrol car investigates (three tasks) from day 9 at the earliest and the hunting vans hunt
    /// (four) from day 10; the policeman a vehicle lets out is the cold unmarked van's man on day 8, who takes
    /// a passer-by and never her.
    ///
    /// **Out of a vehicle whose hunt presses (the patrol car), his catch is a stop, not the end of the day**
    /// (`PursuitSpec::stop_excitement()`, `OFFICER_STOP_EXCITEMENT`): when he reaches her he stops, his field
    /// lands a substantial cost on her, and he and every man his vehicle let out walk back to it. **Out of a
    /// hunting van his catch ends the day**, as the van's own hunt did (the unmarked van's men keep its
    /// lethality), and he walks back to it only once he has given up or run out his chase.
    ///
    /// **In view, so not the badge: he stands beside her with his hand raised, and then he charges** (inbox
    /// #764 in minty-lemur). He is not warned of before he exists and does not arrive chasing; he gets out with
    /// the sole purpose of charging her, beside her (`PursuitSpec::Start::SetsOffBesideHer`), so he charges
    /// whatever she does, and first shows that he is about to: he stands where he got out in his alert pose
    /// (`PursuitSpec::stands_for_its_notice()`) for `tuning::WARNING_ALONE_MAX`, the second an off-screen
    /// charger's badge is up alone, his lunge never firing early, and then he chases under the pursuit contract
    /// (`tuning::unfair_in_pursuit()`, which `all()` holds this copy to on load). Every other number is his own
    /// row's.
    ///
    /// **Out of a vehicle whose hunt keeps his least gap** (`EventDef::keeps_its_mens_least_gap()`, the
    /// unmarked van's), he is put down no nearer her than `pursuit::least_gap_beside_her()` of his own
    /// lunge, 120px, so she is never too near to answer his raised hand (`EventInvestigation`).
    ///
    /// **Out of a vehicle whose hunt says its man warns by his raised hand alone**
    /// (`EventDef::its_man_warns_by_his_raised_hand_alone()`, the unmarked van's and the escape van's, a
    /// setting of its own and not the least gap's), he raises neither the mark over her head nor the doubled
    /// red caret through his raised-hand second (`WarningSpec::by_the_raised_hand_alone()`), so the man who
    /// comes for her and the man who takes a passer-by look the same until the dangerous one charges. The
    /// raid's men keep the mark; the patrol car's man raises neither the mark nor the doubled red caret, since
    /// his catch is a stop and does not end the day (the mark goes up only for a thing that does): his warning
    /// is the car stopping to let him out and his raised hand, and the amber caret over him from the moment he
    /// is about to stop her.
    ///
    /// A derived copy rather than a catalogue row, as a heated row is: the same man, met another way.
    pub fn man_out_of(&self, vehicle: &EventDef, spec: &DaySpec) -> Rc<EventDef> {
        let named = if vehicle.names_its_mens_catch() {
            vehicle.id()
        } else {
            ""
        };
        Self::out_of(
            &self.on_foot_on(spec),
            vehicle.presses_by_its_men(),
            vehicle.keeps_its_mens_least_gap(),
            vehicle.its_man_warns_by_his_raised_hand_alone(),
            vehicle.takes_a_passer_by_by().as_ref(),
            vehicle.counts_its_men_as(),
            named,
        )
    }

    /// **Day 13's task guard, sent at her from out of her view**
    /// (`ResistanceDirector::_set_the_task_guard_on_her()`): the robber a task sends
    /// (`_robber_giving_chase()`), the same man the waiting guard is drawn as, warned of by the screen-edge
    /// badge alone for `tuning::WARNING_ALONE_MAX` rather than the day-3 dog's half second (a second on screen
    /// and a second off if they were not visible; inbox #764 in minty-lemur), then arriving charging. A derived
    /// copy, built once, under an id of its own, `task_guard_sent`, so GoatCounter tells him apart from the
    /// robber a task sends (inbox #849 in minty-dolphin); his charges count as the task guard's
    /// (`EventDef::charges_counted_as()`).
    pub fn task_guard_sent(&self) -> &Rc<EventDef> {
        &self.task_guard_sent
    }
}

impl EventCatalogue {
    fn writing(&self) -> Writing<'_> {
        Writing {
            lattice: &self.lattice,
            chargers: &self.chargers,
        }
    }

    /// The man a vehicle lets out, made from the man on foot with what the vehicle's row says of him.
    #[allow(clippy::too_many_arguments)] // one line each of what a vehicle says of its man
    fn out_of(
        on_foot: &Rc<EventDef>,
        stops: bool,
        keeps_his_gap: bool,
        hand_alone: bool,
        take: Option<&TakeSpec>,
        counted_as: &'static str,
        named_as: &'static str,
    ) -> Rc<EventDef> {
        let mut draft = on_foot.redraft();
        let warning = WarningSpec::lasting(tuning::WARNING_ALONE_MAX);
        draft.warning = if hand_alone {
            warning.by_the_raised_hand_alone()
        } else {
            warning
        };
        let mut chase = on_foot
            .pursuit()
            .expect("a man on foot pursues")
            .starting_by(Start::SetsOffBesideHer)
            .standing();
        if stops {
            draft.lethal = LethalSpec::none();
            chase = chase.stopping_her_for(OFFICER_STOP_EXCITEMENT);
        }
        if let Some(take) = take {
            draft.lethal = LethalSpec::none();
            draft.body = on_foot.body().walked_into();
            chase = chase.after_a_passer_by(take);
        }
        if keeps_his_gap {
            chase = chase.let_out_no_nearer_than(base::pursuit::least_gap_beside_her(
                on_foot.standoff_reach(),
            ));
        }
        draft.pursuit = Some(chase);
        if !counted_as.is_empty() {
            draft.counts_charges_as = counted_as;
        }
        if !named_as.is_empty() {
            draft.catch_named_as = named_as;
        }
        draft.build()
    }
}
