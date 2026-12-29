//! What every row of the catalogue owes her before it may stand in the game: a warning she can act on, a price that
//! puts it where the day can use it, and a coming that is told where it is dangerous. Its body and its street are in
//! [`ground`], what she is told and shown in [`looks`], and what the heat of a run turns a row into in [`heat`].
//!
//! Carries over `tests/test_events_catalogue.gd`, `test_events_pursuit.gd`, `test_pursuer_on_foot.gd`,
//! `test_events_scheduler.gd`, `test_events_placement.gd`, `test_tutorial_dog.gd` and `test_heat.gd`, each as far as
//! the rows alone answer it.

mod ground;
mod heat;
mod looks;

use super::EventCatalogue;
use crate::event_def::SpawnMode;
use crate::event_rules::{WALL_WORTH_OF_COST, leaves_no_line_along_a_sidewalk, role_for};
use crate::pursuit_spec::Start;
use crate::{EventDef, RouteSpec};
use base::floats::{is_equal_approx, maxf};
use base::{
    BlockerRole, Cell, CitySizes, OrderedMap, StreetLattice, StreetSizes, offscreen, pursuit,
    tuning,
};
use std::rc::Rc;

/// The lattice the game lays its cities out on.
fn game() -> Rc<StreetLattice> {
    Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None))
}

/// One direction of street: its road in tiles, and its sidewalk and road in px where their tiles are not 32 px.
struct Street {
    road: i64,
    sidewalk_px: i64,
    road_px: i64,
}

impl Street {
    fn of(road: i64) -> Self {
        Self::in_px(road, 0, 0)
    }

    fn in_px(road: i64, sidewalk_px: i64, road_px: i64) -> Self {
        Self {
            road,
            sidewalk_px,
            road_px,
        }
    }

    fn sizes(&self, sidewalk: i64) -> StreetSizes {
        let px = |given: i64, tiles: i64| if given != 0 { given } else { tiles * 32 };
        StreetSizes::new(
            px(self.sidewalk_px, sidewalk),
            px(self.road_px, self.road),
            sidewalk,
            self.road,
        )
    }
}

/// A lattice of square blocks of `block` tiles with sidewalks of `sidewalk`, its streets running across the screen
/// and up it each as handed.
fn streets(block: i64, sidewalk: i64, across: Street, up: Street) -> Rc<StreetLattice> {
    let game = CitySizes::of_the_game();
    let rows = game
        .house_rows()
        .min((block - tuning::ALLEY_WIDTH_TILES) / 4 * 2);
    let sizes = CitySizes::new(
        Cell::new(block as i32, block as i32),
        Cell::new(32, 32),
        &up.sizes(sidewalk),
        &across.sizes(sidewalk),
        rows,
        game.archways(),
        game.roof_reach(),
    );
    Rc::new(StreetLattice::new(&sizes, None))
}

/// Streets seven tiles wide up the screen and six across it, which a reader that takes the other direction's width
/// gets wrong.
fn seven_up_six_across() -> Rc<StreetLattice> {
    streets(8, 2, Street::of(2), Street::of(3))
}

/// Streets nine tiles wide up the screen and eight across it, wider than the game's.
fn nine_up_eight_across() -> Rc<StreetLattice> {
    streets(8, 2, Street::of(4), Street::of(5))
}

/// The widths the player chose for the city's streets, whose tiles across a street are not 32 px.
fn the_players_streets() -> Rc<StreetLattice> {
    streets(10, 2, Street::in_px(2, 72, 96), Street::in_px(3, 80, 128))
}

fn every_lattice() -> [Rc<StreetLattice>; 4] {
    [
        game(),
        seven_up_six_across(),
        nine_up_eight_across(),
        the_players_streets(),
    ]
}

fn catalogue_on(lattice: &Rc<StreetLattice>) -> EventCatalogue {
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), lattice)
}

/// The shipped catalogue on the game's streets.
fn catalogue() -> EventCatalogue {
    catalogue_on(&game())
}

/// Every row that is offered on some day of a run, day 0 of the scripted ones included, at no heat.
fn every(rows: &EventCatalogue) -> Vec<Rc<EventDef>> {
    let mut found: Vec<Rc<EventDef>> = Vec::new();
    for day in 0..=tuning::RUN_LENGTH_DAYS {
        for row in rows.available_on(day, 0) {
            if !found.iter().any(|other| Rc::ptr_eq(other, &row)) {
                found.push(row);
            }
        }
    }
    found
}

fn row(rows: &EventCatalogue, id: &str) -> Rc<EventDef> {
    rows.by_id(id)
        .unwrap_or_else(|| panic!("the catalogue has {id}"))
}

/// A contract every row keeps: `validate()` has nothing to say of it.
fn keeps_its_contracts(row: &EventDef) {
    let faults = row.validate();
    assert!(faults.is_empty(), "{}: {faults:?}", row.id());
}

/// Nothing in play asks a row for its faults, so the run's catalogue is asked here, row by row, for every row it holds:
/// the old game asked the same as it built them. The pattern names every field, so a row held in a new one does not
/// compile until it is asked too.
#[test]
fn every_row_the_catalogue_holds_is_fair() {
    let held = catalogue();
    let EventCatalogue {
        chargers: _,
        lattice: _,
        all,
        hot,
        building_fire,
        building_rat,
        explosion_outside,
        escape_van,
        lesson_dog,
        task_guard,
        men_out_of_vehicles,
        task_guard_sent,
    } = &held;
    assert!(!all.is_empty() && !hot.is_empty() && !men_out_of_vehicles.is_empty());
    let alone = [
        building_fire,
        building_rat,
        explosion_outside,
        escape_van,
        lesson_dog,
        task_guard,
        task_guard_sent,
    ];
    // The quiet dog walker of lesson (3), with the numbers `the-event-manager` hands it.
    let quiet = row(&held, "dog_walker")
        .as_sent_ahead()
        .as_coming_quietly(2.5, 32.0, "quiet_dog");
    keeps_its_contracts(&quiet);
    let heated = hot.iter().map(|(_, row)| row);
    let men = men_out_of_vehicles.iter().map(|(_, row)| row);
    for row in all.iter().chain(heated).chain(men).chain(alone) {
        keeps_its_contracts(row);
        // The copies what is sent to her is made from: a row the director sends ahead of her, and a row warned of, which is
        // one that says what its badge shows, or one a place or a lane sends.
        keeps_its_contracts(&row.as_sent_ahead());
        let has_a_badge = row.look().pictogram().is_some();
        if has_a_badge || row.is_set_off_by_a_place() || row.is_warned_in_its_lane() {
            keeps_its_contracts(&row.as_warned());
        }
        if let Some(called) = held.by_id(row.calls_in()) {
            keeps_its_contracts(&called.as_warned());
        }
    }
}

/// Carried from `tests/finale_rig.gd`: the roadblock is its barrier and its guard, and what it gives her is nothing,
/// cold on a day, hunting, and as the escape stands it, which is a day's at full resistance progress.
#[test]
fn a_roadblocks_band_has_no_field_on_a_day_or_in_the_escape() {
    let rows = catalogue();
    let cold = row(&rows, "roadblock");
    let day = rows.heated(&cold, tuning::RESISTANCE_GOAL);
    let escape = rows.escape_roadblock();
    assert!(Rc::ptr_eq(&escape, &day), "one row");
    assert!(escape.pursues() && escape.leaves_its_body() && escape.ends_the_day());
    for one in [&cold, &escape] {
        assert_eq!(one.peak(), 0.0);
    }
}

/// Carried from `tests/test_events_chat.gd`: the woman who stops her to talk reaches the far lane of a two-tile
/// sidewalk, and there is ground outside her reach where her field is at its strongest and no talk starts.
#[test]
fn a_talk_reaches_the_far_lane_and_stops_short_of_her_loudest_ground() {
    let talker = row(&catalogue(), "chatting_mother");
    assert!(talker.detains_for() > 0.0);
    assert!(talker.detain_distance() >= tuning::TILE_SIZE as f64);
    assert!(talker.detain_distance() < talker.core_within());
}

/// The days of a run on which `row` may appear.
fn days_of(row: &EventDef) -> Vec<i64> {
    (1..=tuning::RUN_LENGTH_DAYS)
        .filter(|day| row.available_on(*day))
        .collect()
}

#[test]
fn every_row_of_the_catalogue_is_on_some_day() {
    let rows = catalogue();
    let offered = every(&rows);
    assert!(!offered.is_empty());
    for row in rows.all() {
        assert!(
            offered.iter().any(|other| Rc::ptr_eq(other, row)),
            "{} is on no day of a run, so no sweep and no day meets it",
            row.id()
        );
    }
}

/// A player who walks away the moment an event shows itself clears it before it reaches her at full strength. What
/// is held against the floor is the warning, which for a row warned of before it exists is its badge and more.
#[test]
fn every_row_gives_her_time_to_walk_clear() {
    let rows = catalogue();
    for row in every(&rows) {
        assert!(!row.id().is_empty(), "every row has an id");
        keeps_its_contracts(&row);
        if !row.is_ambient() && (row.telegraphs_its_coming() || !row.comes_down_her_line()) {
            assert!(
                row.warning_time() + 0.001 >= row.minimum_telegraph(),
                "{} warns {:.2}s, under {:.2}s",
                row.id(),
                row.warning_time(),
                row.minimum_telegraph()
            );
        }
        assert!(
            row.heard_within() > row.core_within(),
            "{} has no falloff band to fade across",
            row.id()
        );
    }
    let playground = row(&rows, "playground");
    assert!(
        playground.is_ambient(),
        "it never appears, so it owes no warning"
    );
}

/// The rows that send a warning before they exist, or are sent so as to, owe one flat second to react, whatever
/// their field and speed, and their badge is up alone for at most a second.
#[test]
fn a_row_warned_of_first_is_owed_a_flat_minimum() {
    let rows = catalogue();
    let mut warned: Vec<Rc<EventDef>> = every(&rows)
        .into_iter()
        .filter(|row| row.warns_before_it_exists())
        .collect();
    let convoy = row(&rows, "military_convoy");
    let column = convoy.as_warned_first();
    warned.push(Rc::clone(&column));
    warned.push(row(&rows, "charging_dog").as_warned_first());
    for row in &warned {
        let named = row.id();
        assert!(
            row.warned_for() <= tuning::WARNING_ALONE_MAX + 0.001,
            "{named} is warned of {:.2}s before it exists",
            row.warned_for()
        );
        keeps_its_contracts(row);
        if row.pursues() {
            continue;
        }
        let mut wider = row.redraft();
        wider.field = row.field().reaching(row.heard_within() * 1.5);
        if row.moves() {
            wider.route = at_another_speed(row.route(), row.speed() * 1.5);
        }
        let wider = wider.build();
        assert!(
            is_equal_approx(row.minimum_telegraph(), tuning::OFFSCREEN_WARNING_MIN)
                && is_equal_approx(wider.minimum_telegraph(), row.minimum_telegraph()),
            "{named} does not owe the flat second whatever its field and speed"
        );
    }
    for id in [
        "cyclist",
        "fire_truck",
        "military_convoy",
        "charging_dog",
        "robber_giving_chase",
        "van_guard_giving_chase",
    ] {
        assert!(
            warned.iter().any(|row| row.id() == id),
            "{id} is not warned of first"
        );
    }
    assert!(
        is_equal_approx(column.telegraphs_for(), tuning::WARNING_ALONE_MAX)
            && convoy.telegraphs_for() > tuning::WARNING_ALONE_MAX,
        "the column's badge is cut to the ceiling and the planned convoy keeps its own"
    );
}

/// The route that walks at `speed` and is otherwise `route`.
fn at_another_speed(route: &RouteSpec, speed: f64) -> RouteSpec {
    let tiles = Cell::new(route.tiles(false) as i32, route.tiles(true) as i32);
    let mut other = RouteSpec::at(speed, route.kind()).up_to_a_side_of(tiles);
    if route.paces_a_beat() {
        other = other.pacing();
    }
    if route.parks_where_it_arrives() {
        other = other.parking_where_it_arrives();
    }
    other
}

/// A thing telegraphs its coming only if it is fast, comes at her and hits hard. The first four are fast and come at
/// her but hit her lightly, so they get no badge and no warning first; the fire engine hits hard and keeps both.
#[test]
fn only_what_is_fast_comes_at_her_and_hits_hard_is_warned_of_first() {
    let rows = catalogue();
    for id in ["loose_dog", "cat_dash", "schoolchildren", "street_chase"] {
        let row = row(&rows, id);
        assert!(
            !row.telegraphs_its_coming() && !row.warns_before_it_exists(),
            "{id} telegraphs its coming"
        );
        keeps_its_contracts(&row);
    }
    for id in ["cat_dash", "alley_mouse", "pigeon_flock", "police_patrol"] {
        let row = row(&rows, id);
        assert!(
            !row.telegraphs_its_coming() && row.warning_time() + 0.001 >= row.minimum_telegraph(),
            "{id} stands until she walks in and keeps its in-world warning"
        );
    }
    for id in ["loose_dog", "schoolchildren", "street_chase"] {
        let row = row(&rows, id);
        assert!(
            row.comes_down_her_line() && !row.ends_the_day(),
            "{id} comes down her own sidewalk and never ends the day"
        );
    }
    let truck = row(&rows, "fire_truck");
    assert!(
        truck.telegraphs_its_coming() && truck.warns_before_it_exists(),
        "fire_truck"
    );
}

/// A badge at the screen's edge is for anything lethal, and otherwise for what she cannot outwalk. Every row it is
/// shown for has a silhouette for it, and every row that ends the day has a reach to end it within.
#[test]
fn a_badge_is_for_what_is_lethal_or_cannot_be_outwalked() {
    let rows = catalogue();
    let walk = tuning::WALK_SPEED;
    let robber = row(&rows, "alley_robbery");
    assert!(robber.announces_its_coming(walk) && robber.announces_its_coming(walk * 10.0));
    let truck = row(&rows, "fire_truck");
    assert!(!truck.ends_the_day() && truck.announces_its_coming(walk));
    assert!(!truck.announces_its_coming(truck.approach_speed()));
    assert!(!row(&rows, "loose_dog").announces_its_coming(walk));
    assert!(!row(&rows, "dog_walker").announces_its_coming(walk));
    assert!(is_equal_approx(
        robber.approach_speed(),
        robber.chase_speed()
    ));
    for row in every(&rows) {
        if row.announces_its_coming(walk) {
            let icon =
                crate::event_pictures::icon_for(row.picture(), crate::barrier_kit::Force::Police);
            assert!(
                !icon.is_empty(),
                "{} is announced and has no silhouette",
                row.id()
            );
        }
        if row.ends_the_day() {
            assert!(
                row.lethal_reach() > 0.0,
                "{} ends the day within no reach",
                row.id()
            );
        }
    }
}

/// The dog walker, the patrol and the convoy are sent ahead of her and drawn by no unit on any day; the copy sent
/// keeps its own contracts, and a row that is not sent is its own copy.
#[test]
fn a_row_sent_ahead_of_her_keeps_its_contracts() {
    let rows = catalogue();
    for id in ["dog_walker", "police_patrol", "military_convoy"] {
        let row = row(&rows, id);
        let drawn = (1..=tuning::RUN_LENGTH_DAYS).any(|day| row.is_drawn_by_units(day, ""));
        assert!(row.is_sent_ahead() && !drawn, "{id} is drawn by a unit");
        let sent = row.as_sent_ahead();
        assert!(
            !Rc::ptr_eq(&sent, &row) && sent.is_sent_ahead(),
            "{id} is sent as itself"
        );
        keeps_its_contracts(&sent);
    }
    let walker = row(&rows, "dog_walker").as_sent_ahead();
    assert!(
        walker.comes_down_her_line()
            && !walker.warns_before_it_exists()
            && !walker.announces_its_coming(tuning::WALK_SPEED)
            && walker.heard_within() < offscreen::min_boundary(),
        "dog_walker is created outside its own field with no badge"
    );
    let patrol = row(&rows, "police_patrol").as_sent_ahead();
    assert_eq!(
        patrol.spawn_mode_on(tuning::RUN_LENGTH_DAYS),
        SpawnMode::TowardPlayer
    );
    assert!(!patrol.comes_down_her_line() && !patrol.warns_before_it_exists());
    let convoy = row(&rows, "military_convoy").as_sent_ahead();
    assert!(convoy.is_warned_in_its_lane() && convoy.warns_before_it_exists());
    assert!(is_equal_approx(
        convoy.minimum_telegraph(),
        tuning::OFFSCREEN_WARNING_MIN
    ));
    assert!(convoy.warned_for() <= tuning::WARNING_ALONE_MAX + 0.001);
    assert!(convoy.warning_time() + 0.001 >= convoy.minimum_telegraph());
    let cafe = row(&rows, "cafe_tables");
    assert!(!cafe.is_sent_ahead() && Rc::ptr_eq(&cafe.as_sent_ahead(), &cafe));
    assert!(cafe.is_drawn_by_units(1, ""));
}

/// The copy made of a row to warn of it first keeps the solid pieces of its body, or a row of several parts would go
/// back to one body spanning its whole shape.
#[test]
fn a_row_warned_first_by_a_copy_keeps_its_pieces() {
    let crash = row(&catalogue(), "car_accident");
    let pieces = crash.body().declared_pieces().len();
    assert!(pieces >= 2, "a crash is more than one part");
    let mut widened = crash.redraft();
    widened.warning = crate::WarningSpec::lasting(5.0);
    widened.look = widened.look.announced_as(crate::Pictogram::Van);
    let warned = widened.build().as_warned_first();
    keeps_its_contracts(&warned);
    assert_eq!(warned.body().declared_pieces().len(), pieces);
}

/// A protest is placed as friction, so a day may put one on a route she walks; a wall goes on none.
#[test]
fn a_protest_is_something_she_can_be_routed_through() {
    let protest = row(&catalogue(), "protest");
    let day = protest.own_first_day();
    let role = role_for(&protest.for_day(day), day);
    assert_eq!(
        role,
        BlockerRole::Friction,
        "protest: {:.1} to walk through, where {WALL_WORTH_OF_COST:.1} makes a wall",
        protest.walk_through_cost()
    );
}

/// Barrier structures collapse to one field where they stand together, so what one of them bills over the hold has to
/// stay under what the hold itself charges, or the field is the door's price and the detention is decoration.
#[test]
fn one_barrier_costs_less_than_the_hold_it_stands_at() {
    let mut barriers = 0;
    for row in every(&catalogue()) {
        if !row.counts_as_one_barrier() {
            continue;
        }
        barriers += 1;
        let over_a_hold = row.peak() * super::CHECKPOINT_DETAIN_SECONDS;
        assert!(
            over_a_hold < tuning::CHAT_EXCITEMENT,
            "{} bills {over_a_hold:.1} over a hold",
            row.id()
        );
    }
    assert!(barriers > 0);
}

/// The food cart is a pinch: friction on every day it stands, with a line left past it on its sidewalk.
#[test]
fn the_food_cart_is_a_pinch_and_never_a_wall() {
    let cart = row(&catalogue(), "food_cart");
    let days = days_of(&cart);
    assert!(!days.is_empty());
    for day in days {
        assert_eq!(
            role_for(&cart.for_day(day), day),
            BlockerRole::Friction,
            "food_cart on day {day}: {:.1} to walk through",
            cart.walk_through_cost()
        );
    }
    assert!(
        !leaves_no_line_along_a_sidewalk(&cart),
        "food_cart leaves no line past it"
    );
}

/// The repair van is a wall by fit and by nothing else: no line is left along its sidewalk, and it neither ends the
/// day, nor costs what a wall costs, nor is heard across the street.
#[test]
fn the_repair_van_is_a_wall_by_fit_and_not_by_cost() {
    let van = row(&catalogue(), "repair_van");
    let days = days_of(&van);
    assert!(!days.is_empty());
    for day in days {
        assert_eq!(
            role_for(&van.for_day(day), day),
            BlockerRole::Wall,
            "repair_van on day {day}"
        );
    }
    assert!(leaves_no_line_along_a_sidewalk(&van), "repair_van");
    assert!(
        !van.ends_the_day() && !van.reaches_the_far_lane(),
        "repair_van"
    );
    assert!(
        van.walk_through_cost() < WALL_WORTH_OF_COST,
        "repair_van costs {:.1}",
        van.walk_through_cost()
    );
}

#[test]
fn the_street_chase_is_day_3s_and_harms_nobody() {
    let chase = row(&catalogue(), "street_chase");
    assert_eq!(days_of(&chase), [3], "street_chase's days");
    assert!(!chase.ends_the_day() && !chase.pursues(), "street_chase");
}

/// The dash across the widest street takes it its crossing and 0.2 s more, on every lattice.
#[test]
fn the_cat_lasts_its_crossing_of_the_widest_street() {
    for lattice in [game(), seven_up_six_across()] {
        let cat = row(&catalogue_on(&lattice), "cat_dash");
        let crossing = 2.0 * lattice.widest_street_px() / cat.speed();
        assert!(
            (cat.lasts_for() - (crossing + 0.2)).abs() <= 0.001,
            "cat_dash lasts {:.3}s on streets of {} tiles",
            cat.lasts_for(),
            lattice.widest_street()
        );
    }
}

/// A set piece is met wherever she goes, so a one-shot not sited from her walk is refused.
#[test]
fn a_one_shot_is_sited_on_her_way() {
    let rows = catalogue();
    for row in every(&rows) {
        assert!(!row.is_a_one_shot_off_her_way(), "{}", row.id());
    }
    let mut unsited = row(&rows, "burning_building").redraft();
    unsited.not_sited_from_her_walk();
    assert!(unsited.build().is_a_one_shot_off_her_way());
    assert!(!row(&rows, "delivery_van").is_a_one_shot_off_her_way());
}

/// A lunge from inside the catch would be over before she could answer it: every pursuer lunges from its own catch,
/// but the robbers, whose lunge is further out.
#[test]
fn no_pursuer_lunges_from_inside_its_catch() {
    let rows = catalogue();
    let robbers = [
        "alley_robbery",
        "robber_giving_chase",
        "policeman_giving_chase",
        "guardsman_giving_chase",
    ];
    for row in every(&rows) {
        assert!(!row.lunge_is_inside_the_catch(), "{}", row.id());
        if row.pursues() && !robbers.contains(&row.id()) {
            assert!(
                is_equal_approx(row.standoff_reach(), row.lethal_reach()),
                "{} does not lunge from its own catch",
                row.id()
            );
        }
    }
    let robbery = row(&rows, "alley_robbery");
    let lunging = |reach: f64| {
        let mut draft = robbery.redraft();
        draft.pursuit = robbery.pursuit().map(|chase| chase.lunging_from(reach));
        draft.build().lunge_is_inside_the_catch()
    };
    assert!(lunging(10.0));
    assert!(!lunging(robbery.lethal_reach()) && !lunging(0.0));
}

/// Every pursuer on foot, and every man who runs at a passer-by, is faster than a walk and slower than a run.
#[test]
fn every_pursuer_is_faster_than_a_walk_and_slower_than_a_run() {
    let (floor, ceiling) = (
        tuning::pursuit_speed_floor(),
        tuning::pursuit_speed_ceiling(),
    );
    assert!(floor > tuning::WALK_SPEED && ceiling < tuning::RUN_SPEED && floor < ceiling);
    for row in every(&catalogue()) {
        if let Some(chase) = row.pursuit() {
            assert!(
                chase.speed() >= floor && chase.speed() <= ceiling,
                "{} pursues at {:.0}px/s",
                row.id(),
                chase.speed()
            );
        }
        assert!(!row.runs_at_a_passer_by_outside_the_band(), "{}", row.id());
    }
}

/// A pursuer that walks in on her, rather than setting off beside her or arriving chasing, holds off outside the
/// radius that ends the day, is sited far enough out to close rather than back away through its own warning, and
/// notices her before it has stopped coming.
#[test]
fn a_pursuer_leaves_room_to_answer_and_is_sited_in_view() {
    let floor_lead = offscreen::min_boundary();
    let mut pursuers = 0;
    for row in every(&catalogue()) {
        if !row.pursues()
            || row.starts_by(Start::SetsOffBesideHer)
            || row.starts_by(Start::ArrivesChasing)
            || row.starts_by(Start::ChargesAtOnce)
        {
            continue;
        }
        pursuers += 1;
        let named = row.id();
        let standoff = pursuit::standoff(row.chase_speed(), row.standoff_reach());
        assert!(
            standoff > row.core_within(),
            "{named} holds off inside its core"
        );
        assert!(
            standoff < floor_lead,
            "{named} stands off at {standoff:.0}px"
        );
        if row.notice_within() > 0.0 {
            assert!(
                row.notice_within() > standoff,
                "{named} notices her standing still"
            );
        }
    }
    assert!(pursuers >= 2);
}

/// The robbers a task sends at her are warned of as the dog is and chase as long.
#[test]
fn the_tasks_pursuers_are_fitted_to_the_dog() {
    let rows = catalogue();
    let dog = row(&rows, "charging_dog");
    for id in ["robber_giving_chase", "van_guard_giving_chase"] {
        let row = row(&rows, id);
        assert!(
            row.warns_before_it_exists() && row.starts_by(Start::ArrivesChasing),
            "{id}"
        );
        assert!(
            is_equal_approx(row.warned_for(), dog.warned_for())
                && is_equal_approx(row.lasts_for(), dog.lasts_for()),
            "{id} does not have the dog's badge and chase"
        );
    }
}

/// The two men in uniform are the robber's chase: the same badge, chase, catch and cost, and no day's roll offers
/// either.
#[test]
fn the_men_in_uniform_are_the_robbers_chase_and_no_days_roll() {
    let rows = catalogue();
    let robber = row(&rows, "robber_giving_chase");
    let reach = |row: &EventDef| row.ground_shape().map(|shape| shape.reach());
    for id in ["policeman_giving_chase", "guardsman_giving_chase"] {
        let man = row(&rows, id);
        assert!(
            man.warning().is_warned_first() && man.starts_by(Start::ArrivesChasing),
            "{id}"
        );
        assert_eq!(man.telegraphs_for(), 0.0, "{id} has a closing in");
        assert!(
            is_equal_approx(man.warned_for(), robber.warned_for())
                && man.warned_for() <= tuning::WARNING_ALONE_MAX
                && is_equal_approx(man.lasts_for(), tuning::PURSUIT_TIME)
                && man.pursues()
                && is_equal_approx(man.chase_speed(), robber.chase_speed())
                && is_equal_approx(man.lethal_reach(), robber.lethal_reach())
                && is_equal_approx(man.standoff_reach(), robber.standoff_reach())
                && is_equal_approx(man.peak(), robber.peak())
                && is_equal_approx(man.heard_within(), robber.heard_within())
                && reach(&man) == reach(&robber),
            "{id} is not the robber's chase"
        );
        keeps_its_contracts(&man);
        for day in 1..=tuning::RUN_LENGTH_DAYS {
            for heat in 0..EventCatalogue::heat_levels() {
                assert!(
                    rows.available_on(day, heat)
                        .iter()
                        .all(|row| row.id() != id),
                    "{id} is offered on day {day}"
                );
            }
        }
    }
}

/// What a row leaves behind and what it calls in on being seen are rows of the catalogue, and the fire engine, which
/// only a fire calls, is on no day.
#[test]
fn what_a_row_leaves_and_calls_in_exists() {
    let rows = catalogue();
    let mut called = 0;
    for row in every(&rows) {
        for named in [row.leaves_behind(), row.calls_in()] {
            assert!(
                named.is_empty() || rows.by_id(named).is_some(),
                "{} names '{named}'",
                row.id()
            );
        }
        called += i64::from(!row.calls_in().is_empty());
    }
    assert!(called > 0);
    assert!(
        days_of(&row(&rows, "fire_truck")).is_empty(),
        "fire_truck is on a day"
    );
}

/// What ends the day is avoided by its whole field, and no row is avoided for less than its own body.
#[test]
fn a_lethal_rows_line_reach_is_its_whole_field() {
    let mut lethal = 0;
    for row in every(&catalogue()) {
        if row.ends_the_day() {
            lethal += 1;
            assert!(
                is_equal_approx(
                    row.line_reach(),
                    maxf(row.heard_within(), row.obstructs_within())
                ),
                "{} reaches {:.0}px",
                row.id(),
                row.line_reach()
            );
        }
        assert!(
            row.line_reach() >= row.obstructs_within() || row.body().stands_on_its_ground(),
            "{} reaches less than its body",
            row.id()
        );
    }
    assert!(lethal > 0);
}

/// The dog charges at once on the day that teaches the run, and from the day after waits for her within its own
/// field, outside where it stands off.
#[test]
fn the_dog_waits_for_her_after_the_day_that_teaches_the_run() {
    let dog = row(&catalogue(), "charging_dog");
    assert!(!dog.for_day(tuning::RUN_TAUGHT_DAY).waits_for_her());
    let waiting = dog.for_day(tuning::RUN_TAUGHT_DAY + 1).notice_within();
    let standoff = pursuit::standoff(dog.chase_speed(), dog.core_within());
    assert!(waiting > 0.0 && waiting < dog.heard_within() && waiting > standoff);
    let later = dog.for_day(tuning::RUN_TAUGHT_DAY + 11).notice_within();
    assert!(is_equal_approx(later, waiting));
}

/// At the ends of the ranges of a sidewalk and a road and between, no row is refused, as written and as it stands on
/// each direction of street.
#[test]
fn no_row_is_refused_on_any_street_a_run_may_have() {
    use base::city_sizes::{ROAD_PX, SIDEWALK_PX};
    for setting in ["streets-up", "streets-across"] {
        for sidewalk in [SIDEWALK_PX.x, 80, SIDEWALK_PX.y] {
            for road in [ROAD_PX.x, ROAD_PX.y] {
                let mut asked = OrderedMap::new();
                asked.insert(setting.to_owned(), format!("{sidewalk},{road}"));
                let lattice = Rc::new(StreetLattice::new(&CitySizes::read(&asked), None));
                for row in every(&catalogue_on(&lattice)) {
                    let standing = [true, false]
                        .map(|up| row.on_the_street_at(ground::on_a_road(&lattice, up)));
                    for row in standing.iter().chain([&row]) {
                        let faults = row.validate();
                        assert!(
                            faults.is_empty(),
                            "{setting} {sidewalk},{road}: {} {faults:?}",
                            row.id()
                        );
                    }
                }
            }
        }
    }
}
