//! A straight way and one round a corner, asked against one crosswalk of hers in plain values. She stands at the origin.

use super::*;
use base::vehicle_footprint::{CROWD_CAR, VehicleFootprint};
use base::{CitySizes, GroundShape, Rect, StreetLattice, StreetSection, angles};
use facts::CrowdLanes;

const CRAWL: f64 = 30.0;
const BRAKES: Brakes = Brakes::Braking {
    hard: 320.0,
    gently: 90.0,
    crawl: CRAWL,
};
/// One that stands on the step it needs to, once it has driven 5 px.
const AT_ONCE: Brakes = Brakes::StandsAtOnce {
    drives_on: 5.0,
    gently: 0.0,
    crawl: 0.0,
};

fn car() -> VehicleFootprint {
    VehicleFootprint::drawn_at(&GroundShape::segment(11.0, 15.0))
}

/// A way straight up the screen, `beside` px beside her and beginning `before` px short of her.
fn way(beside: f64, before: f64) -> DrivenWay {
    let mut way = DrivenWay::new(&car());
    way.goes_straight(Vec2::new(beside, before), Vec2::UP, 300.0);
    way
}

/// A crosswalk over the way's road, from her feet on, hers in `hers_in` seconds.
fn crossing(hers_in: f64, steps_out: bool) -> HerCrossing {
    HerCrossing {
        ground: Rect::at(Vec2::new(5.0, -36.0), Vec2::new(120.0, 72.0)),
        road_runs_up: true,
        hers_in,
        wants_to_cross: steps_out,
        steps_out,
    }
}

fn on_the_street(ground: HerGround, going: Vec2) -> HerOnTheStreet {
    HerOnTheStreet {
        ground,
        going,
        crossings: Vec::new(),
        horn_seconds: 0.0,
    }
}

fn standing() -> HerOnTheStreet {
    on_the_street(HerGround::new(Vec2::ZERO), Vec2::ZERO)
}

fn answer(
    way: &DrivenWay,
    brakes: Brakes,
    her: &HerOnTheStreet,
    near: HerCrossing,
) -> PastHerAnswer {
    WayPastHer.of(way, brakes, her, &[near])
}

fn asked(way: &DrivenWay, near: HerCrossing) -> PastHerAnswer {
    answer(way, BRAKES, &standing(), near)
}

#[test]
fn a_way_over_none_of_her_ground_is_free() {
    let free = asked(&way(-60.0, 150.0), crossing(0.0, true));
    assert_eq!(free.pace, f64::INFINITY);
    assert_eq!(free.room, f64::INFINITY);
    assert!(!free.holds_before_the_junction);
    assert!(free.may_set_off && free.is_worked_out);
}

#[test]
fn the_pace_falls_as_she_can_be_there_sooner() {
    let near = asked(&way(50.0, 40.0), crossing(0.0, false)).pace;
    let far = asked(&way(110.0, 40.0), crossing(0.0, false)).pace;
    assert!(near >= CRAWL && near < far, "{near} {far}");
    assert_eq!(asked(&way(26.0, 0.0), crossing(0.0, false)).pace, 0.0);
    let past = asked(&way(50.0, -120.0), crossing(0.0, false));
    assert_eq!(past.pace, f64::INFINITY);
}

#[test]
fn it_goes_past_somebody_who_stands_clear_of_it_and_stands_once_she_steps_out() {
    let waits = asked(&way(31.0, 40.0), crossing(0.0, false));
    assert!(
        waits.pace >= CRAWL && !waits.holds_before_the_junction,
        "{waits:?}"
    );
    let steps = asked(&way(31.0, 0.0), crossing(0.0, true));
    assert_eq!(steps.pace, 0.0);
    assert!(steps.holds_before_the_junction);
}

/// Clear of its side she could still step into it before it stood: it crawls, and no slower, unless it does not crawl at
/// all. Somebody it would touch where she stands is not gone past, however slowly it may go.
#[test]
fn only_one_that_crawls_goes_past_and_only_while_it_leaves_her_clear() {
    let crawls = asked(&way(31.0, 0.0), crossing(0.0, false));
    assert_eq!(crawls.pace, CRAWL);
    assert!(!crawls.holds_before_the_junction, "it has a pace after all");
    let stands = answer(&way(31.0, 0.0), AT_ONCE, &standing(), crossing(0.0, false));
    assert_eq!(stands.pace, 0.0);
    assert!(stands.holds_before_the_junction);
    let at_her = asked(&way(27.0, 30.0), crossing(0.0, false));
    assert!(at_her.pace > 0.0 && at_her.pace < CRAWL, "{at_her:?}");
    assert!(at_her.holds_before_the_junction);
}

#[test]
fn it_is_not_free_before_her_stroller_is_past() {
    let ground = HerGround::with_stroller(Vec2::new(0.0, -34.0), Vec2::new(0.0, -48.0), 8.0);
    let her = on_the_street(ground, Vec2::ZERO);
    let answer = answer(&way(33.0, -62.0), BRAKES, &her, crossing(0.0, true));
    assert!(answer.pace < f64::INFINITY, "{answer:?}");
}

/// The answer of one coming down by `brakes`, its way straight up the screen beside her, its middle `ahead` px ahead of
/// her and its nose over her crosswalk, she `going` so.
fn behind_it(ahead: f64, going: Vec2, brakes: Brakes) -> PastHerAnswer {
    let road = HerCrossing {
        ground: Rect::at(Vec2::new(12.0, -ahead - 60.0), Vec2::new(120.0, 72.0)),
        road_runs_up: true,
        hers_in: 0.0,
        wants_to_cross: false,
        steps_out: false,
    };
    let her = on_the_street(HerGround::new(Vec2::ZERO), going);
    answer(&way(32.0, -ahead), brakes, &her, road)
}

/// She runs faster than any car drives, so it comes down before she is beside it, the further the nearer she is.
#[test]
fn it_counts_her_as_catching_up_from_behind_it() {
    let runs = Vec2::UP * tuning::RUN_SPEED;
    let near = behind_it(40.0, runs, BRAKES);
    let further = behind_it(55.0, runs, BRAKES).pace;
    assert!(near.pace > CRAWL && near.pace < further && further < fastest());
    assert!(!near.holds_before_the_junction && near.room == f64::INFINITY);
    assert_eq!(behind_it(150.0, runs, BRAKES).pace, f64::INFINITY);
    assert!(behind_it(55.0, Vec2::ZERO, BRAKES).pace > further);
    assert_eq!(behind_it(40.0, runs, AT_ONCE).pace, f64::INFINITY);
}

#[test]
fn before_she_has_the_right_only_the_seconds_to_it_count() {
    let never = asked(&way(50.0, 40.0), crossing(f64::INFINITY, true));
    assert_eq!(never.pace, f64::INFINITY);
    assert!(!never.holds_before_the_junction);
    let soon = asked(&way(50.0, 40.0), crossing(0.4, false)).pace;
    let hers = asked(&way(50.0, 40.0), crossing(0.0, false)).pace;
    assert!(soon > hers && soon < f64::INFINITY, "{soon} {hers}");
    let mut turns = way(50.0, 40.0);
    turns.turns_onto(true);
    assert_eq!(asked(&turns, crossing(f64::INFINITY, false)).pace, hers);
}

/// Hers so late that the fastest car stands in time, it is nothing to her yet; a moment sooner it counts.
#[test]
fn a_right_so_far_off_that_any_car_stands_in_time_holds_nobody() {
    let on_the_step = Brakes::NOTICES_WITHIN + (fastest() - CRAWL) / 320.0;
    let late = asked(&way(27.0, 0.0), crossing(on_the_step, true));
    assert_eq!((late.pace, late.room), (f64::INFINITY, f64::INFINITY));
    let sooner = asked(&way(27.0, 0.0), crossing(on_the_step - 0.01, true));
    assert!(sooner.pace < fastest(), "{sooner:?}");
}

#[test]
fn it_holds_before_the_junction_while_she_wants_to_cross_and_not_for_a_right_to_come() {
    assert!(asked(&way(50.0, 150.0), crossing(0.0, true)).holds_before_the_junction);
    assert!(!asked(&way(50.0, 150.0), crossing(0.0, false)).holds_before_the_junction);
    assert!(!asked(&way(50.0, 150.0), crossing(0.3, true)).holds_before_the_junction);
}

/// For her on the road in front of it, it may go up to 6 px short of her ground; not for one who walks off its line.
#[test]
fn for_her_on_the_road_it_may_go_no_further_than_short_of_her() {
    let ground = HerGround::new(Vec2::new(40.0, 0.0));
    let her = on_the_street(ground, Vec2::ZERO);
    // Its nose, 26 px ahead of its middle, comes to the crosswalk 36 px below her 88 px along a way from 150 px below.
    let room = answer(&way(32.0, 150.0), BRAKES, &her, crossing(0.0, true)).room;
    let ground_begins = 150.0 - 36.0 - car().half_length(true);
    assert_eq!(room, ground_begins - HerOnTheStreet::STANDS_SHORT);
    // Past the crosswalk's near edge already, it may go no further at all.
    let room = answer(&way(32.0, 39.0), BRAKES, &her, crossing(0.0, true)).room;
    assert_eq!(room, 0.0);
    let walks_off = on_the_street(ground, Vec2::new(60.0, 0.0));
    let free = answer(&way(0.0, 150.0), BRAKES, &walks_off, crossing(0.0, true));
    assert_eq!(free.room, f64::INFINITY);
    let walks_in = on_the_street(ground, Vec2::new(-60.0, 0.0));
    let held = answer(&way(0.0, 150.0), BRAKES, &walks_in, crossing(0.0, true));
    assert!(held.room < 150.0);
    let waits = answer(&way(32.0, 150.0), BRAKES, &her, crossing(0.0, false));
    assert_eq!(waits.room, f64::INFINITY, "at the curb she asks no room");
    // Standing clear beside its line she does not walk off it, nor walking away from it while still in front of it.
    let stands = answer(&way(0.0, 150.0), BRAKES, &her, crossing(0.0, true));
    assert!(stands.room < 150.0, "{stands:?}");
    let in_front = on_the_street(HerGround::new(Vec2::ZERO), Vec2::new(-60.0, 0.0));
    let leaves = answer(&way(10.0, 150.0), BRAKES, &in_front, crossing(0.0, true));
    assert!(leaves.room < 150.0, "{leaves:?}");
}

fn may(way: &DrivenWay, going: Vec2, road: f64) -> bool {
    WayPastHer.may_set_off(way, &on_the_street(HerGround::new(Vec2::ZERO), going), road)
}

/// In its lane, beside it and walking into its way, with no crosswalk and no right anywhere.
#[test]
fn one_that_stands_does_not_set_off_at_her_whoever_has_the_right() {
    let walk = Vec2::new(tuning::WALK_SPEED, 0.0);
    for (case, beside, before, going, sets_off) in [
        ("in front of it", 0.0, 80.0, Vec2::ZERO, false),
        ("further than it looks", 0.0, 280.0, Vec2::ZERO, true),
        ("beside its way", 60.0, 80.0, Vec2::ZERO, true),
        ("walking into its way", 60.0, 80.0, walk, false),
        ("walking away from it", 60.0, 80.0, -walk, true),
        ("walking into its side", 60.0, 0.0, walk, false),
        ("behind it", 0.0, -60.0, Vec2::ZERO, true),
    ] {
        assert_eq!(may(&way(beside, before), going, 200.0), sets_off, "{case}");
    }
    let mut corner = DrivenWay::new(&car());
    corner.goes_straight(Vec2::new(-80.0, 60.0), Vec2::UP, 60.0);
    corner.goes_straight(Vec2::new(-80.0, 0.0), Vec2::RIGHT, 200.0);
    assert!(
        !may(&corner, Vec2::ZERO, 200.0),
        "nor round a corner at her"
    );
    assert!(
        may(&corner, Vec2::ZERO, 50.0),
        "which is past the road asked about"
    );
    assert!(
        may(&DrivenWay::new(&car()), Vec2::ZERO, 200.0),
        "nor anything on no way"
    );
    // Running across the far leg and out of it again within the moment it looks ahead.
    let mut across = DrivenWay::new(&car());
    across.goes_straight(Vec2::new(-80.0, 60.0), Vec2::UP, 60.0);
    across.goes_straight(Vec2::new(-80.0, -40.0), Vec2::RIGHT, 200.0);
    let runs = Vec2::UP * tuning::RUN_SPEED;
    assert!(may(&across, Vec2::ZERO, 200.0));
    assert!(
        !may(&across, runs, 200.0),
        "she is in its way on her way over"
    );
}

// --------------------------------------------------------------------------------------- the berth beside her ---

/// The game's street running up the screen or across it, and the lane of it whose traffic goes the way its places grow.
fn road(runs_up: bool) -> (StreetSection, StreetLane, f64) {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let street = lattice.streets(runs_up).clone();
    let offset = CrowdLanes::road_lane(&street, 1.0);
    let line = CrowdLanes::lane_center(&street, 2, offset);
    let lane = street.lane(offset).expect("a lane of the road");
    (street, lane, line)
}

/// A place `on` px along a street that runs up the screen or across it, `over` px across it.
fn world(runs_up: bool, on: f64, over: f64) -> Vec2 {
    if runs_up {
        Vec2::new(over, on)
    } else {
        Vec2::new(on, over)
    }
}

/// One drives the lane from the street's beginning, and she is `her` with her going `going`.
fn beside(her: HerGround, going: Vec2, vehicle: VehicleFootprint, runs_up: bool, runs: f64) -> f64 {
    let (_, lane, line) = road(runs_up);
    WayPastHer.berth_beside(&BerthAsk {
        her,
        going,
        vehicle,
        lane,
        runs_up,
        line,
        at: world(runs_up, 0.0, line),
        heading: world(runs_up, 1.0, 0.0),
        runs,
    })
}

/// For her at the very edge of the curb one wider than the crowd's cars goes over the middle, clear of a car on the other
/// lane's line; a car stays in its own.
#[test]
fn a_wide_one_has_what_a_car_leaves_of_the_other_lane() {
    for runs_up in [true, false] {
        let (street, lane, _) = road(runs_up);
        let half_the_road = street.road_px() * 0.5;
        let her_side = street.middle_px(2) + lane.curb_side() * (half_the_road + 0.1);
        let stands = world(runs_up, 200.0, her_side);
        let stroller = stands + world(runs_up, tuning::PLAYER_BODY_RADIUS, 0.0);
        let cars = VehicleFootprint::of(CROWD_CAR);
        let truck = VehicleFootprint::of("fire_truck");
        let past_the_middle = |vehicle: VehicleFootprint| {
            let her = HerGround::with_stroller(stands, stroller, 8.0);
            let over = beside(her, Vec2::ZERO, vehicle, runs_up, 400.0);
            over + vehicle.half_width(runs_up) - half_the_road * 0.5
        };
        assert!(past_the_middle(cars) <= 0.0);
        let truck = past_the_middle(truck);
        assert!(truck > 0.0 && truck < half_the_road * 0.5 - cars.half_width(runs_up));
    }
}

/// Somebody at the curb behind its tail is nobody to it, but while she will be beside it within the seconds a vehicle
/// looks ahead for her: it steers only while it drives.
#[test]
fn it_keeps_over_for_her_beside_it_and_for_who_runs_up_on_it() {
    let (_, lane, line) = road(false);
    let car = VehicleFootprint::of(CROWD_CAR);
    let at_the_curb = line + lane.curb_side() * (car.half_width(false) + 10.0);
    let keeps = |along: f64, going: Vec2, across: f64, runs: f64| {
        let her = HerGround::new(Vec2::new(along, across));
        beside(her, going, car, false, runs)
    };
    let beside_it = keeps(0.0, Vec2::ZERO, at_the_curb, 200.0);
    let reach = HerGround::new(Vec2::ZERO).reach();
    let wanted = Berth::KEEPS_CLEAR + vehicle_touch::TOUCHES_WITHIN + reach - 10.0;
    assert!((beside_it - wanted).abs() < 1e-5, "{beside_it} {wanted}");
    let walks_away = Vec2::new(0.0, lane.curb_side() * tuning::WALK_SPEED);
    let still_beside = keeps(0.0, walks_away, at_the_curb, 200.0);
    assert_eq!(
        still_beside, beside_it,
        "one walking away counts where she is"
    );
    assert_eq!(keeps(0.0, Vec2::ZERO, at_the_curb, 0.0), 0.0, "it stands");
    let tail = car.half_length(false) + HerGround::new(Vec2::ZERO).reach();
    let runs = Vec2::RIGHT * tuning::RUN_SPEED;
    let catches = tuning::RUN_SPEED * vehicle_touch::SEES_HER_COME;
    for (behind, going, over) in [
        (tail + 5.0, Vec2::ZERO, 0.0),
        (tail + 5.0, -runs, 0.0),
        (tail + 5.0, runs, beside_it),
        (150.0, runs, beside_it),
        (tail + catches + 5.0, runs, 0.0),
    ] {
        assert_eq!(
            keeps(-behind, going, at_the_curb, 200.0),
            over,
            "{behind} {going:?}"
        );
    }
    // Ahead of it, past the end of what it drives and her own length, she is nobody yet.
    assert_eq!(
        keeps(200.0 + tail + 1.0, Vec2::ZERO, at_the_curb, 200.0),
        0.0
    );
    assert!(keeps(200.0 + tail - 1.0, Vec2::ZERO, at_the_curb, 200.0) > 0.0);
    // Past its line toward the middle of the road it is no business of the berth's.
    assert_eq!(keeps(0.0, Vec2::ZERO, line - lane.curb_side(), 200.0), 0.0);
    // For her who comes to the curb, not for her who walks from it.
    let from_the_wall = at_the_curb + lane.curb_side() * 40.0;
    for toward in [-1.0, 1.0] {
        let going = Vec2::new(0.0, toward * lane.curb_side() * tuning::WALK_SPEED);
        let over = keeps(0.0, going, from_the_wall, 200.0);
        assert_eq!(over > 0.0, toward < 0.0, "{toward}: {over}");
    }
}

// --------------------------------------------------------------------------------------- the reckonings it uses ---

/// On the step she is noticed nothing can be stood from, and after it as much as the brakes take off.
#[test]
fn what_a_car_stands_from_and_in_is_reckoned_from_noticing_her() {
    let notices = Brakes::NOTICES_WITHIN;
    assert_eq!(stands_in(BRAKES, notices), 0.0);
    assert_eq!(stands_in(BRAKES, notices + 0.5), CRAWL + 160.0);
    assert_eq!(stands_in(AT_ONCE, notices + 0.5), f64::INFINITY);
    assert_eq!(stands_after(BRAKES, CRAWL + 160.0), notices + 0.5);
    assert_eq!(stands_after(BRAKES, 0.0), notices);
    assert_eq!(stands_after(AT_ONCE, 100.0), notices);
}

#[test]
fn what_it_stands_from_within_a_road_is_nothing_on_no_road() {
    assert_eq!(stands_within(BRAKES, 0.0), 0.0);
    assert_eq!(stands_within(BRAKES, -20.0), 0.0);
    // It goes on for as long as it takes to notice her and then brakes down to the crawl.
    let from = stands_within(BRAKES, 100.0);
    let road = from * Brakes::NOTICES_WITHIN + (from * from - CRAWL * CRAWL) / 640.0;
    assert!((road - 100.0).abs() < 1e-9, "{road}");
    assert_eq!(stands_within(AT_ONCE, 5.0), 0.0);
    assert_eq!(stands_within(AT_ONCE, 5.5), f64::INFINITY);
}

#[test]
fn further_back_it_may_go_as_much_faster_as_it_comes_down_gently() {
    let came_down = |speed: f64, road: f64| (speed * speed + 180.0 * road).sqrt();
    assert_eq!(comes_down_to(BRAKES, 10.0, 100.0), came_down(10.0, 100.0));
    let at_once = Brakes::StandsAtOnce {
        drives_on: 5.0,
        gently: 90.0,
        crawl: CRAWL,
    };
    assert_eq!(comes_down_to(at_once, 0.0, 105.0), came_down(CRAWL, 100.0));
    assert_eq!(comes_down_to(at_once, 0.0, 5.0), 0.0);
    assert_eq!(comes_down_to(at_once, 50.0, 3.0), 50.0);
    assert_eq!(comes_down_to(AT_ONCE, 0.0, 10.0), f64::INFINITY);
}

#[test]
fn she_is_on_a_crosswalk_no_sooner_than_she_can_get_to_it() {
    let her = HerGround::new(Vec2::ZERO);
    let mut over = crossing(0.0, false);
    over.ground = Rect::new(-10.0, -36.0, 120.0, 72.0);
    assert_eq!(is_on_it_in(&over, &her, Vec2::ZERO), 0.0);
    over.ground = Rect::new(100.0, -36.0, 120.0, 72.0);
    let seconds = is_on_it_in(&over, &her, Vec2::ZERO);
    let way = 100.0 - her.reach();
    assert_eq!(seconds, her.seconds_to_reach(way, Vec2::RIGHT, Vec2::ZERO));
    assert!(seconds > 0.0);
}

/// A crosswalk up the street from her: her right to it counted from when she can first be there changes nothing.
#[test]
fn her_right_counts_for_nothing_before_she_can_be_on_the_crosswalk() {
    let mut far = crossing(0.0, false);
    far.ground = Rect::new(5.0, -170.0, 120.0, 72.0);
    let on_it = is_on_it_in(&far, &HerGround::new(Vec2::ZERO), Vec2::ZERO);
    assert!(on_it > Brakes::NOTICES_WITHIN);
    let way = way(31.0, 40.0);
    let now = asked(&way, far).pace;
    far.hers_in = on_it;
    assert_eq!(asked(&way, far).pace, now);
    assert!(now < f64::INFINITY);
}

/// A vehicle still coming to her crosswalk counts from as far short of it as her ground reaches over its edge.
#[test]
fn it_counts_from_where_she_may_lean_over_the_crosswalks_edge() {
    let mut up = crossing(0.0, false);
    up.ground = Rect::new(5.0, -129.0, 120.0, 72.0);
    let way = way(31.0, 150.0);
    let her = HerGround::new(Vec2::ZERO);
    let piece = &way.pieces()[0];
    let leans = up
        .ground_with(&her)
        .grow(her.reach() + HerOnTheStreet::STANDS_SHORT);
    let first = piece.there().over(leans, piece.length()).x();
    let touched = piece.there().seconds_until_touched(&her, Vec2::ZERO, first);
    let soonest = maxf(touched, is_on_it_in(&up, &her, Vec2::ZERO));
    let may = comes_down_to(BRAKES, stands_in(BRAKES, soonest), first);
    assert_eq!(asked(&way, up).pace, may);
}

/// A way up the screen that bends toward her, its places asked one by one: whatever is passed over along the arc
/// holds it down no more than what was asked.
#[test]
fn no_place_of_an_arc_it_passes_over_holds_it_down_more() {
    let places: Vec<(Vec2, Vec2)> = (0..80)
        .map(|i| {
            let turned = f64::from(i) * 0.02;
            let (sine, cosine) = (angles::sin(turned), angles::cos(turned));
            let at = Vec2::new(260.0 - 200.0 * (1.0 - cosine), 200.0 - 200.0 * sine);
            (at, Vec2::new(-sine, -cosine))
        })
        .collect();
    let near = HerCrossing {
        ground: Rect::new(-100.0, -36.0, 300.0, 72.0),
        ..crossing(0.0, false)
    };
    for brakes in [BRAKES, AT_ONCE] {
        let mut whole = DrivenWay::new(&car());
        for &(at, heading) in &places {
            whole.passes(at, heading);
        }
        let each = places.iter().enumerate().map(|(before, &(at, heading))| {
            let mut alone = DrivenWay::new(&car());
            // As much road before the place, far off everything.
            let far = Vec2::new(5000.0, 5000.0);
            alone.goes_straight(far, Vec2::UP, 4.0 * before as f64);
            alone.passes(at, heading);
            answer(&alone, brakes, &standing(), near).pace
        });
        let least = each.fold(f64::INFINITY, f64::min);
        assert_eq!(answer(&whole, brakes, &standing(), near).pace, least);
    }
}

/// The road a car needs to stand from `speed`, its noticing her included.
fn road_to_stand_from(speed: f64) -> f64 {
    speed * Brakes::NOTICES_WITHIN + (speed * speed - CRAWL * CRAWL) / 640.0
}

/// The pace is the speed it stands from at a place before she could be there: found by halves, it is taken on the side
/// that is sure.
#[test]
fn the_pace_is_one_it_stands_from_before_she_could_be_there() {
    let her = HerGround::new(Vec2::ZERO);
    for (beside, before) in [(50.0, 40.0), (70.0, 80.0), (110.0, 120.0)] {
        let way = way(beside, before);
        let pace = asked(&way, crossing(0.0, false)).pace;
        let on = road_to_stand_from(pace);
        let there = way.pieces()[0].there();
        let seconds = there.seconds_until_touched(&her, Vec2::ZERO, on);
        assert!(
            stands_in(BRAKES, seconds) >= pace - 1e-9,
            "{beside} {before}"
        );
    }
}

#[test]
fn from_behind_her_the_pace_is_one_it_stands_from_before_she_could_be_in_front() {
    let her = HerGround::new(Vec2::ZERO);
    for (ahead, going) in [(40.0, Vec2::UP * tuning::RUN_SPEED), (55.0, Vec2::ZERO)] {
        let pace = behind_it(ahead, going, BRAKES).pace;
        let way = way(32.0, -ahead);
        let there = way.pieces()[0].there();
        let seconds = there.seconds_until_in_front(&her, going, road_to_stand_from(pace));
        assert!(stands_in(BRAKES, seconds) >= pace - 1e-9, "{ahead}");
    }
}

/// The table of places beside and in front of one of the crowd's cars that stands (`tests/way_table_rig.gd`): it does
/// not set off where its way would touch her and does where it passes clear, up the screen and across it.
#[test]
fn a_car_does_not_set_off_at_any_place_of_the_table_its_way_touches() {
    let car = VehicleFootprint::of(CROWD_CAR);
    for heading in [Vec2::UP, Vec2::DOWN, Vec2::RIGHT, Vec2::LEFT] {
        let mut way = DrivenWay::new(&car);
        way.goes_straight(Vec2::ZERO, heading, 400.0);
        let nose = car.half_length(heading.x() == 0.0);
        for ahead in [0.0, 10.0, 40.0, 60.0, 90.0] {
            for beside in [0.0, 10.0, 18.0, 28.0, 29.5, 40.0] {
                for side in [1.0, -1.0] {
                    let at = heading * (nose + ahead) + heading.orthogonal() * (beside * side);
                    let her = on_the_street(HerGround::new(at), Vec2::ZERO);
                    let sets_off = WayPastHer.may_set_off(&way, &her, 300.0);
                    assert_eq!(
                        sets_off,
                        beside >= 40.0,
                        "{heading:?} {ahead} {beside} {side}"
                    );
                }
            }
        }
    }
}
