use super::{
    CrosswalkWish, Gives, HerCrossing, HerOnTheStreet, WarningClock, add_what_it_will_give,
    all_that_lands, bump_direction, bump_overlap, expected_impact, is_short_of_road,
    junction_boxes, mark_over_her, net_landed, plans_near, stands_in_a_pit, stands_over_a_foot,
};
use crate::{
    Alert, AllThatLands, BabyNow, EventNow, EventPhase, FakeCity, FakeEvents, FakeSources,
    GuardNow, HerNow, SourceId,
};
use base::{
    Cell, CitySizes, GroundRule, HerGround, Rect, StreetId, StreetLattice, TileType, Vec2, tuning,
};
use facts::{
    BodyStance, CityDraft, CityFixtures, CityNow, EventPlan, OpenGround, PrecinctSpan, Today,
    TrafficSignals, WorldMap,
};
use rows::{EventCatalogue, EventDef, Fixture, fixture::Kind as FixtureKind};
use std::cell::RefCell;
use std::rc::Rc;

#[test]
fn a_warning_that_is_held_is_over_as_much_later() {
    let mut clock = WarningClock::default();
    assert!(!clock.has_run(100.0), "one that never began is never over");
    clock.start(10.0, 2.0);
    clock.hold(0.5);
    assert!(!clock.has_run(12.25));
    assert!((clock.left(12.25) - 0.25).abs() < 1e-12);
    assert!(clock.has_run(12.5));
}

/// Her at (100, 100) with no stroller, going `going`, with the crosswalks of `crossings`.
fn her(going: Vec2, crossings: &[Rect]) -> HerOnTheStreet {
    let crossing = |ground: &Rect| HerCrossing {
        ground: *ground,
        road_runs_up: false,
        hers_in: 0.0,
        wants_to_cross: false,
        steps_out: false,
    };
    HerOnTheStreet {
        ground: HerGround::new(Vec2::new(100.0, 100.0)),
        going,
        crossings: crossings.iter().map(crossing).collect(),
        horn_seconds: 1.0,
    }
}

#[test]
fn she_comes_as_far_as_she_reaches_touches_and_walks_in_six_tenths_of_a_second() {
    let stands = her(Vec2::ZERO, &[]);
    assert_eq!(stands.comes_to(), tuning::PLAYER_BODY_RADIUS + 1.0);
    let walks = her(Vec2::new(0.0, -100.0), &[]);
    assert_eq!(
        walks.comes_to(),
        tuning::PLAYER_BODY_RADIUS + 1.0 + 100.0 * 0.6
    );
    let mut with_stroller = stands;
    with_stroller.ground =
        HerGround::with_stroller(Vec2::new(100.0, 100.0), Vec2::new(130.0, 100.0), 10.0);
    assert_eq!(with_stroller.comes_to(), 41.0);
}

#[test]
fn a_crosswalk_of_hers_reaches_as_far_round_as_she_leans_and_a_car_stands_short() {
    let crossing = Rect::new(0.0, 0.0, 64.0, 32.0);
    let her = her(Vec2::new(100.0, 0.0), &[crossing]);
    // Her reach and the 6 px a vehicle stands short, on all four sides; how fast she goes does not count.
    let out = tuning::PLAYER_BODY_RADIUS + 6.0;
    assert_eq!(
        her.leans_over(&her.crossings[0]),
        Rect::new(-out, -out, 64.0 + 2.0 * out, 32.0 + 2.0 * out)
    );
}

#[test]
fn a_way_is_near_her_where_it_shares_ground_with_the_box_round_all_that_is_hers() {
    let alone = her(Vec2::ZERO, &[]);
    let out = alone.comes_to();
    let beside = |from: f64| Rect::new(from, 90.0, 20.0, 20.0);
    assert!(alone.is_near(beside(100.0 + out - 1.0)));
    assert!(
        !alone.is_near(beside(100.0 + out)),
        "an edge in common is not on it"
    );
    assert!(!alone.is_near(beside(300.0)));
    // A crosswalk far east of her: what lies between the two is in the one box round both.
    let crossing = Rect::new(400.0, 90.0, 32.0, 32.0);
    let with_one = her(Vec2::ZERO, &[crossing]);
    assert!(with_one.is_near(beside(250.0)));
    assert!(
        with_one.is_near(beside(432.0 + 19.0)),
        "what she leans over it counts"
    );
    assert!(!with_one.is_near(beside(432.0 + 20.0)));
    assert!(
        with_one.is_near(beside(100.0 - out - 19.0)),
        "and she herself still does"
    );
}

// ------------------------------------------------------------------------------------------------- the crosswalk wish

/// A crosswalk over one road of a town drawn by hand, and where its curbs are.
struct Town {
    city: FakeCity,
    lights: TrafficSignals,
    /// The px across the street where its road begins and ends.
    low: f64,
    high: f64,
    /// The ends of the paint along the street, in px.
    paint: (f64, f64),
}

/// Streets drawn over three blocks each way with the main road the `main`th running up, and one crosswalk two tiles long
/// over the second street that runs up, in the middle of a block.
fn town(main: i64) -> Town {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let size = lattice.box_origin(Cell::ONE * 3) + lattice.box_size();
    let street = lattice.up();
    let first_row = lattice.across().start_of(1) + lattice.across().width() + 3;
    let rows: Vec<String> = (0..size.y)
        .map(|y| {
            (0..size.x)
                .map(|x| {
                    let across = street.offset_at(i64::from(x));
                    let down = lattice.across().offset_at(i64::from(y));
                    let up_road = across >= 0 && street.is_road(across);
                    let painted = up_road
                        && street.index_at(i64::from(x)) == 1
                        && (first_row..first_row + 2).contains(&i64::from(y));
                    if painted {
                        'x'
                    } else if up_road || (down >= 0 && lattice.across().is_road(down)) {
                        '='
                    } else if across >= 0 || down >= 0 {
                        '.'
                    } else {
                        '#'
                    }
                })
                .collect()
        })
        .collect();
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    let mut draft = CityDraft::drawn(&lattice, &rows).expect("it is well drawn");
    draft.lay_main_road(main);
    let map = draft.laid().clone();
    let rows_px = lattice.grid().axis(true);
    let low = street.start_px(1) + street.sidewalk_px();
    Town {
        lights: TrafficSignals::new(&map),
        city: FakeCity::new(map),
        low,
        high: low + street.road_px(),
        paint: (rows_px.start_of(first_row), rows_px.start_of(first_row + 2)),
    }
}

impl Town {
    fn middle_of_the_paint(&self) -> f64 {
        (self.paint.0 + self.paint.1) / 2.0
    }

    fn her_at(&self, x: f64, velocity: Vec2) -> HerNow {
        let mut her = HerNow::standing(Vec2::new(x, self.middle_of_the_paint()), Vec2::RIGHT);
        her.velocity = velocity;
        her
    }

    /// The crosswalks that are hers after one more step of a second with her at `x`, going `velocity`.
    fn follow(&self, wish: &mut CrosswalkWish, x: f64, velocity: Vec2) -> Vec<HerCrossing> {
        let her = self.her_at(x, velocity);
        wish.follow(1.0, &her, &self.city, &self.lights);
        wish.her_on_the_street(&her, &self.city).crossings
    }

    /// The one crosswalk near her, asked of somebody who has just come.
    fn first_look(&self, x: f64, velocity: Vec2) -> HerCrossing {
        let found = self.follow(&mut CrosswalkWish::default(), x, velocity);
        assert_eq!(found.len(), 1);
        found[0]
    }

    fn whole_road(&self, from: f64, to: f64) -> Rect {
        Rect::at(
            Vec2::new(self.low, from),
            Vec2::new(self.high - self.low, to - from),
        )
    }
}

#[test]
fn standing_at_a_curb_she_wants_to_cross_for_the_first_five_seconds_of_every_eleven() {
    let town = town(-1);
    let mut wish = CrosswalkWish::default();
    let at_the_curb = town.low - 8.0;
    let wanted: Vec<bool> = (0..12)
        .map(|_| town.follow(&mut wish, at_the_curb, Vec2::ZERO)[0].wants_to_cross)
        .collect();
    let mut want = vec![true; 5];
    want.extend([false; 6]);
    want.push(true);
    assert_eq!(wanted, want);
    let crossing = town.first_look(at_the_curb, Vec2::ZERO);
    assert_eq!(crossing.ground, town.whole_road(town.paint.0, town.paint.1));
    assert!(crossing.road_runs_up && !crossing.steps_out);
    assert_eq!(crossing.hers_in, 0.0, "an ordinary street is hers at once");
}

#[test]
fn walking_toward_the_road_she_steps_out_and_walking_away_she_wants_nothing() {
    let town = town(-1);
    let at_the_curb = town.low - 8.0;
    let toward = town.first_look(at_the_curb, Vec2::new(100.0, 0.0));
    assert!(toward.steps_out && toward.wants_to_cross);
    let along = town.first_look(at_the_curb, Vec2::new(60.0, 100.0));
    assert!(!along.steps_out, "more than 45 degrees off the way there");
    assert!(along.wants_to_cross, "she stands at the curb all the same");
    let away = town.first_look(at_the_curb, Vec2::new(-100.0, 0.0));
    assert!(!away.steps_out && !away.wants_to_cross);
    let slow = town.first_look(at_the_curb, Vec2::new(10.0, 0.0));
    assert!(!slow.steps_out, "as slow as that she stands");
}

#[test]
fn further_than_half_the_sidewalk_from_the_road_only_walking_to_it_is_a_wish() {
    let town = town(-1);
    let by_the_wall = town.low - 59.0;
    let stands = town.first_look(by_the_wall, Vec2::ZERO);
    assert!(!stands.wants_to_cross);
    let walks = town.first_look(by_the_wall, Vec2::new(100.0, 0.0));
    assert!(walks.steps_out && walks.wants_to_cross);
}

#[test]
fn on_the_road_the_ground_that_is_hers_goes_as_far_as_she_comes_next() {
    let town = town(-1);
    let on_it = town.low + 16.0;
    let still = town.first_look(on_it, Vec2::ZERO);
    assert!(still.steps_out && still.wants_to_cross);
    assert_eq!(still.ground, town.whole_road(town.paint.0, town.paint.1));
    let walks_down = town.first_look(on_it, Vec2::new(0.0, 100.0));
    let next = town.middle_of_the_paint() + 60.0;
    assert_eq!(walks_down.ground, town.whole_road(town.paint.0, next));
    // No further past the paint than a third of a second of her run, kept in 32 bits.
    let runs = town.first_look(on_it, Vec2::new(0.0, 1000.0));
    let cut = Vec2::new(0.0, town.paint.1 + tuning::RUN_SPEED / 3.0).y();
    assert_eq!(runs.ground, town.whole_road(town.paint.0, cut));
}

#[test]
fn over_at_the_far_curb_she_has_crossed_and_back_at_her_own_she_only_gave_up() {
    let town = town(-1);
    let (west, road, east) = (town.low - 8.0, town.low + 16.0, town.high + 8.0);
    let mut wish = CrosswalkWish::default();
    town.follow(&mut wish, west, Vec2::ZERO);
    town.follow(&mut wish, road, Vec2::ZERO);
    let crossed = town.follow(&mut wish, east, Vec2::ZERO);
    assert!(!crossed[0].wants_to_cross, "she begins at the second half");
    let mut wish = CrosswalkWish::default();
    for _ in 0..7 {
        town.follow(&mut wish, west, Vec2::ZERO);
    }
    town.follow(&mut wish, road, Vec2::ZERO);
    let gave_up = town.follow(&mut wish, west, Vec2::ZERO);
    assert!(gave_up[0].wants_to_cross, "and waits as before");
    wish.forget();
    assert_eq!(wish, CrosswalkWish::default());
}

#[test]
fn at_the_curb_of_the_main_road_her_light_tells_her_and_standing_is_no_wish() {
    let mut town = town(1);
    let at_the_curb = town.low - 8.0;
    let stands = town.first_look(at_the_curb, Vec2::ZERO);
    assert!(!stands.wants_to_cross);
    let walks = town.first_look(at_the_curb, Vec2::new(100.0, 0.0));
    assert!(walks.wants_to_cross);
    // The crosswalk's light is that of the junction its street's next box is.
    let lattice = town.city.map.lattice();
    let row = lattice
        .grid()
        .axis(true)
        .index_at(town.middle_of_the_paint());
    let junction = Cell::new(1, lattice.across().index_at(row) as i32);
    assert_eq!(
        walks.hers_in,
        town.lights.seconds_until_green(junction, false)
    );
    town.lights.use_power(false);
    let dark = town.first_look(at_the_curb, Vec2::new(100.0, 0.0));
    assert_eq!(dark.hers_in, f64::INFINITY, "never, with the power out");
}

#[test]
fn what_she_stepped_onto_on_her_green_is_hers_until_she_is_off_that_road() {
    let mut town = town(1);
    let (curb, road) = (town.low - 8.0, town.low + 16.0);
    let lattice = town.city.map.lattice();
    let row = lattice
        .grid()
        .axis(true)
        .index_at(town.middle_of_the_paint());
    let junction = Cell::new(1, lattice.across().index_at(row) as i32);
    let green_in = |town: &Town| town.lights.seconds_until_green(junction, false);
    while green_in(&town) != 0.0 {
        town.lights.advance(0.5);
    }
    let mut wish = CrosswalkWish::default();
    assert_eq!(town.follow(&mut wish, road, Vec2::ZERO)[0].hers_in, 0.0);
    while green_in(&town) == 0.0 {
        town.lights.advance(0.5);
    }
    assert_eq!(town.follow(&mut wish, road, Vec2::ZERO)[0].hers_in, 0.0);
    assert_eq!(
        town.follow(&mut wish, curb, Vec2::ZERO)[0].hers_in,
        green_in(&town)
    );
    assert_eq!(
        town.follow(&mut wish, road, Vec2::ZERO)[0].hers_in,
        green_in(&town)
    );
}

#[test]
fn a_crosswalk_further_than_a_car_sees_is_none_of_hers() {
    let town = town(-1);
    let mut her = town.her_at(town.low - 8.0, Vec2::ZERO);
    her.place = Vec2::new(her.place.x(), town.paint.1 + 201.0);
    let mut wish = CrosswalkWish::default();
    wish.follow(1.0, &her, &town.city, &town.lights);
    let seen = wish.her_on_the_street(&her, &town.city);
    assert!(seen.crossings.is_empty(), "{:?}", seen.crossings);
    her.place = Vec2::new(her.place.x(), town.paint.1 + 199.0);
    wish.follow(1.0, &her, &town.city, &town.lights);
    let seen = wish.her_on_the_street(&her, &town.city);
    assert_eq!(seen.crossings.len(), 1);
    assert_eq!(seen.going, her.velocity);
    assert_eq!(seen.ground, her.ground);
    let road = town.city.map.lattice().up().road_px();
    assert_eq!(seen.horn_seconds, tuning::car_horn_time(road));
}

// --------------------------------------------------------------------------------------------- the bumps and the sums

#[test]
fn a_contact_begins_within_reach_and_lasts_until_they_are_clear() {
    let clear = tuning::BUMP_CLEAR_RADIUS;
    assert_eq!(bump_overlap(10.0, false, 12.0), clear - 10.0);
    assert_eq!(bump_overlap(12.0, false, 12.0), 0.0);
    assert_eq!(bump_overlap(12.0, true, 12.0), clear - 12.0);
    assert_eq!(bump_overlap(clear, true, 30.0), 0.0);
    assert_eq!(
        bump_overlap(25.0, false, 30.0),
        0.0,
        "clear however far one reaches"
    );
}

#[test]
fn somebody_bumped_goes_straight_away_from_her_or_to_the_side_of_his_way() {
    let away = Vec2::new(3.0, 4.0);
    assert_eq!(bump_direction(away, Vec2::RIGHT), Vec2::new(-0.0, 1.0));
    assert_eq!(bump_direction(away, Vec2::DOWN), Vec2::new(1.0, -0.0));
    assert_eq!(
        bump_direction(away, Vec2::new(0.8, -0.6)),
        away.normalized()
    );
    assert_eq!(
        bump_direction(Vec2::RIGHT, Vec2::new(0.5, 0.866)),
        Vec2::RIGHT,
        "half along his way is still straight away"
    );
    assert_eq!(
        bump_direction(Vec2::new(0.0, 0.005), Vec2::DOWN),
        Vec2::RIGHT
    );
    assert_eq!(
        bump_direction(Vec2::new(0.0, 0.02), Vec2::RIGHT),
        Vec2::DOWN
    );
}

#[test]
fn a_source_nets_its_share_of_what_goes_out() {
    assert_eq!(net_landed(10.0, 40.0, 8.0), 8.0);
    assert_eq!(net_landed(10.0, 40.0, 80.0), 0.0);
    assert_eq!(net_landed(10.0, 0.0, 8.0), 0.0);
}

/// A source that gives `now` at first and `later` from a second on, and says what it was asked.
struct Growing {
    now: f64,
    later: f64,
    goes: Vec2,
    reckoned: bool,
    catches: f64,
    asked: RefCell<Vec<(Vec2, f64)>>,
}

impl Growing {
    fn standing(now: f64, later: f64) -> Self {
        Self {
            now,
            later,
            goes: Vec2::ZERO,
            reckoned: true,
            catches: 0.0,
            asked: RefCell::default(),
        }
    }
}

impl Gives for Growing {
    fn gives_at(&self, _world: &dyn WorldMap, at: Vec2, after: f64) -> f64 {
        self.asked.borrow_mut().push((at, after));
        if after < 1.0 { self.now } else { self.later }
    }
    fn horizon(&self) -> f64 {
        60.0
    }
    fn strikes(&self, _world: &dyn WorldMap, _her: &HerGround) -> bool {
        false
    }
    fn goes_at(&self) -> Vec2 {
        self.goes
    }
    fn is_reckoned_ahead(&self) -> bool {
        self.reckoned
    }
    fn costs_if_it_catches(&self, _at: Vec2) -> f64 {
        self.catches
    }
}

fn found(her_velocity: Vec2, sensitivity: f64, total: f64, decay_taken: f64) -> AllThatLands {
    AllThatLands {
        her: HerGround::new(Vec2::ZERO),
        her_velocity,
        decay_rate: 3.0,
        sensitivity,
        total,
        decay_taken,
    }
}

#[test]
fn a_cost_ahead_is_what_it_gains_over_what_it_gives_now_in_five_seconds() {
    let open = OpenGround::new(GroundRule::shipped());
    let at = Vec2::new(100.0, 100.0);
    let mut growing = Growing::standing(2.0, 6.0);
    growing.goes = Vec2::RIGHT;
    // Three quarters of a second at 2 and four and a half at 6 (the first moment is a quarter from now), less 2 for five.
    assert_eq!(expected_impact(&growing, at, None, &open), 17.0);
    let asked = growing.asked.borrow();
    assert_eq!(asked.len(), 21);
    assert_eq!(asked[0], (at, 0.0));
    assert_eq!((asked[1].1, asked[20].1), (0.25, 5.0));
    assert_eq!(asked[20].0, at, "with no picture yet she stands");
}

#[test]
fn what_the_picture_found_moves_her_damps_the_gain_and_takes_the_decay() {
    let open = OpenGround::new(GroundRule::shipped());
    let at = Vec2::new(100.0, 100.0);
    let growing = Growing::standing(2.0, 6.0);
    let lands = found(Vec2::new(0.0, 8.0), 0.5, 34.0, 6.0);
    // The gain of 17 is damped to 8.5; of the 34 that land in all, 6 go out, its share 1.5.
    assert_eq!(expected_impact(&growing, at, Some(&lands), &open), 7.0);
    assert_eq!(growing.asked.borrow()[20].0, Vec2::new(100.0, 140.0));
}

#[test]
fn where_neither_moves_or_it_is_not_reckoned_ahead_only_a_catch_costs() {
    let open = OpenGround::new(GroundRule::shipped());
    let at = Vec2::ZERO;
    let mut still = Growing::standing(2.0, 6.0);
    assert_eq!(expected_impact(&still, at, None, &open), 0.0);
    let lands = found(Vec2::ZERO, 1.0, 40.0, 0.0);
    assert_eq!(expected_impact(&still, at, Some(&lands), &open), 0.0);
    still.catches = 9.0;
    assert_eq!(expected_impact(&still, at, None, &open), 9.0);
    let mut taken_as_it_is = Growing::standing(2.0, 6.0);
    taken_as_it_is.goes = Vec2::RIGHT;
    taken_as_it_is.reckoned = false;
    assert_eq!(expected_impact(&taken_as_it_is, at, None, &open), 0.0);
    let mut both = Growing::standing(2.0, 6.0);
    both.goes = Vec2::RIGHT;
    both.catches = 9.0;
    assert_eq!(
        expected_impact(&both, at, None, &open),
        17.0,
        "the greater of the two, never their sum"
    );
    let fading = Growing {
        goes: Vec2::RIGHT,
        ..Growing::standing(6.0, 2.0)
    };
    assert_eq!(
        expected_impact(&fading, at, None, &open),
        0.0,
        "never below nothing"
    );
}

#[test]
fn a_junction_box_holds_its_span_and_nothing_a_px_outside_it() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let streets = lattice.up();
    for index in [1, 3] {
        let low = junction_boxes::entry(streets, index, true);
        let high = junction_boxes::exit(streets, index, true);
        assert_eq!(
            (low, high),
            (streets.start_px(index.into()), streets.end_px(index.into()))
        );
        assert_eq!(junction_boxes::entry(streets, index, false), high);
        assert_eq!(junction_boxes::exit(streets, index, false), low);
        for inside in [low, high - 1.0, junction_boxes::center(streets, index)] {
            assert_eq!(junction_boxes::holding(streets, inside), Some(index));
        }
        assert_eq!(junction_boxes::holding(streets, low - 1.0), None);
        assert_eq!(junction_boxes::holding(streets, high), None);
    }
}

#[test]
fn short_of_inside_and_leaving_a_box_the_boxes_about_are_counted_by_the_way_one_goes() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let streets = lattice.up();
    for (forward, step) in [(true, 1), (false, -1)] {
        let short = junction_boxes::short_of(streets, 2, forward);
        assert_eq!(junction_boxes::ahead(streets, short, forward), 2);
        assert_eq!(junction_boxes::behind(streets, short, forward), 2 - step);
        assert_eq!(junction_boxes::past(streets, short, forward), 2);
        let inside = junction_boxes::center(streets, 2);
        assert_eq!(junction_boxes::ahead(streets, inside, forward), 2);
        assert_eq!(junction_boxes::behind(streets, inside, forward), 2);
        assert_eq!(junction_boxes::past(streets, inside, forward), 2 + step);
        let out = junction_boxes::exit(streets, 2, forward);
        assert_eq!(junction_boxes::behind(streets, out, forward), 2);
    }
}

#[test]
fn a_crosswalk_takes_in_all_of_her_along_the_street_only_while_she_steps_out() {
    let ground = Rect::at(Vec2::new(100.0, 100.0), Vec2::new(64.0, 40.0));
    let mut crossing = HerCrossing {
        ground,
        road_runs_up: true,
        hers_in: 0.0,
        wants_to_cross: true,
        steps_out: true,
    };
    // She stands on it, her stroller below its end and off to the east of it.
    let her = HerGround::with_stroller(Vec2::new(120.0, 135.0), Vec2::new(200.0, 160.0), 8.0);
    let whole = crossing.ground_with(&her);
    assert_eq!(whole.position, ground.position);
    assert_eq!(whole.end(), Vec2::new(ground.end().x(), 168.0));
    crossing.road_runs_up = false;
    assert_eq!(
        crossing.ground_with(&her).end(),
        Vec2::new(208.0, ground.end().y())
    );
    crossing.steps_out = false;
    assert_eq!(crossing.ground_with(&her), ground);
    assert_eq!(
        crossing.nearest_to(Vec2::new(0.0, 120.0)),
        Vec2::new(100.0, 120.0)
    );
    assert_eq!(crossing.nearest_to(Vec2::new(400.0, 400.0)), ground.end());
}

#[test]
fn a_plan_is_near_where_its_box_comes_within_the_spacing_or_its_own_field_and_half_a_px() {
    let rows = catalogue();
    let narrow = rows
        .all()
        .iter()
        .find(|row| row.field_reach() < 50.0 && row.has_a_body());
    let row = narrow.expect("a row that is heard near by");
    let plan = EventPlan::new(row, Vec2::new(500.0, 500.0), &[]);
    let unplaced = EventPlan::new(row, Vec2::INF, &[]);
    let held = plan.bounds();
    let reach = 200.0;
    let among = [&unplaced, &plan];
    let near = |corner: Vec2| plans_near(Rect::at(corner, Vec2::new(10.0, 10.0)), reach, &among);
    let level = held.position.y();
    // West, east, north and south of its box: just within the spacing and the half px, and just past it.
    {
        let (within, past) = (reach + 0.25, reach + 0.75);
        assert_eq!(
            near(Vec2::new(held.position.x() - 10.0 - within, level)),
            [1]
        );
        assert!(near(Vec2::new(held.position.x() - 10.0 - past, level)).is_empty());
        assert_eq!(near(Vec2::new(held.end().x() + within, level)), [1]);
        assert!(near(Vec2::new(held.end().x() + past, level)).is_empty());
        assert_eq!(
            near(Vec2::new(
                held.position.x(),
                held.position.y() - 10.0 - within
            )),
            [1]
        );
        assert!(
            near(Vec2::new(
                held.position.x(),
                held.position.y() - 10.0 - past
            ))
            .is_empty()
        );
        assert_eq!(
            near(Vec2::new(held.position.x(), held.end().y() + within)),
            [1]
        );
        assert!(near(Vec2::new(held.position.x(), held.end().y() + past)).is_empty());
    }
    // Its own field counts where it is wider than the spacing asked about.
    let wide = rows.all().iter().find(|row| row.field_reach() > 100.0);
    let loud = EventPlan::new(wide.expect("a loud row"), Vec2::new(500.0, 500.0), &[]);
    let beyond = Rect::at(
        Vec2::new(loud.bounds().end().x() + 90.0, loud.bounds().position.y()),
        Vec2::new(10.0, 10.0),
    );
    assert_eq!(plans_near(beyond, 0.0, &[&loud]), [0]);
}

fn catalogue() -> EventCatalogue {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice)
}

/// Whether a body of `row` at `at` stands over a foot, and in a pit, of a city that holds `standing` alone.
fn stands(row: &EventDef, at: Vec2, standing: &[Fixture]) -> (bool, bool) {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let mut draft = CityDraft::new(&lattice, GroundRule::shipped());
    let grid = draft.laid().grid().clone();
    draft.lay_fixtures(CityFixtures::new(standing, &grid));
    let map = draft.laid().clone();
    let today = Today::new(&map);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    (
        stands_over_a_foot(now, row, at, Vec2::DOWN),
        stands_in_a_pit(now, row, at, Vec2::DOWN),
    )
}

/// Where the first piece of a body of `row` built at `at` stands, in a city with nothing on it.
fn stands_at(row: &Rc<EventDef>, at: Vec2) -> Vec2 {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let map = CityDraft::new(&lattice, GroundRule::shipped())
        .laid()
        .clone();
    let today = Today::new(&map);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    BodyStance::of(&now, row, at, Vec2::DOWN).pieces()[0].center()
}

#[test]
fn a_body_that_stands_over_a_lamps_foot_is_refused_and_one_that_parks_over_a_trees_pit() {
    let rows = catalogue();
    let pick = |parks: bool, ranks: bool| {
        let found = rows.all().iter().find(|row| {
            row.has_a_body()
                && row.stands_in_ranks() == ranks
                && row.body().keeps_off_tree_pits() == parks
        });
        Rc::clone(found.expect("such a row"))
    };
    let (stall, van) = (pick(false, false), pick(true, false));
    let at = Vec2::new(1500.0, 1500.0);
    let fixture = |kind, row: &Rc<EventDef>| {
        let place = stands_at(row, at);
        let street = StreetId {
            junction: Cell::new(1, 1),
            runs_up: true,
        };
        Fixture::new(
            kind,
            place,
            (place / 32.0).floor().to_cell(),
            street,
            Vec2::ZERO,
        )
    };
    let lamp = |row: &Rc<EventDef>| {
        let place = stands_at(row, at);
        let tile = (place / 32.0).floor().to_cell();
        [Fixture::in_a_crossing(
            FixtureKind::StreetLamp,
            place,
            tile,
            Cell::LEFT,
        )]
    };
    let tree = |row: &Rc<EventDef>| [fixture(FixtureKind::StreetTree, row)];
    assert_eq!(stands(&stall, at, &[]), (false, false));
    assert_eq!(stands(&stall, at, &lamp(&stall)), (true, false));
    assert_eq!(
        stands(&stall, at, &tree(&stall)),
        (false, false),
        "a stall may stand on a pit"
    );
    assert_eq!(stands(&van, at, &tree(&van)), (true, true));
    assert_eq!(stands(&van, at, &lamp(&van)), (true, false));
    let ranks = rows
        .all()
        .iter()
        .find(|row| row.stands_in_ranks() && row.has_a_body());
    let ranks = ranks.expect("a row in ranks");
    assert_eq!(stands(ranks, at, &lamp(ranks)), (false, false));
    assert_eq!(stands(ranks, at, &tree(ranks)), (false, false));
}

/// A city whose second street across has its road all the way, paved over the blocks of `paved`, and whether the road
/// before the front at `column` there is too short for the engine.
fn is_short(column: i32, paved: &[(i64, i64)]) -> bool {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let across = lattice.across();
    let row = across.start_of(1) as i32;
    let road = row + across.road_start() as i32;
    let mut draft = CityDraft::new(&lattice, GroundRule::shipped());
    let wide = draft.laid().size_in_tiles().x;
    for x in 0..wide {
        draft.set_tile(Cell::new(x, road), TileType::Road);
    }
    for &(from_block, to_block) in paved {
        draft.add_precinct(PrecinctSpan {
            runs_up: false,
            corridor: 1,
            from_block,
            to_block,
        });
    }
    let map = draft.laid().clone();
    let today = Today::new(&map);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    is_short_of_road(now, Cell::new(column, row))
}

#[test]
fn a_street_is_short_of_road_only_where_paving_leaves_neither_side_room_for_the_engine() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let up = lattice.up();
    let block = |index: i64| up.block_middle(index) as i32;
    let front = block(5);
    assert!(
        !is_short(front, &[]),
        "no paving, however near the map ends"
    );
    assert!(is_short(front, &[(4, 4), (6, 6)]), "paving to either side");
    assert!(is_short(front, &[(5, 5)]), "its own stretch paved");
    assert!(
        !is_short(front, &[(4, 4)]),
        "one side is enough, and the other has room"
    );
    assert!(!is_short(front, &[(6, 6)]));
    assert!(
        !is_short(front, &[(0, 0), (10, 10)]),
        "far enough off on both sides"
    );
    // Off the street, where the tile is on none across the screen.
    let lattice_row = lattice.across().start_of(1) as i32 - 2;
    let mut draft = CityDraft::new(&lattice, GroundRule::shipped());
    draft.add_precinct(PrecinctSpan {
        runs_up: false,
        corridor: 1,
        from_block: 0,
        to_block: 10,
    });
    let map = draft.laid().clone();
    let today = Today::new(&map);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    assert!(!is_short_of_road(now, Cell::new(front, lattice_row)));
}

#[test]
fn all_that_lands_is_every_owners_series_damped_and_added_with_what_goes_out_meanwhile() {
    let open = OpenGround::new(GroundRule::shipped());
    let first = FakeSources(vec![(SourceId::Bump(1), 2.0, 0.0, false)]);
    let second = FakeSources(vec![(SourceId::Bump(2), 4.0, 0.0, false)]);
    let mut her = HerNow::standing(Vec2::new(10.0, 20.0), Vec2::RIGHT);
    her.velocity = Vec2::new(30.0, 0.0);
    let mut baby = BabyNow::awake();
    (baby.decay_rate, baby.sensitivity) = (2.0, 0.5);
    let lands = all_that_lands(&[&first, &second], &open, &her, &baby);
    // Twenty moments a quarter second apart of 3 a second, of which 2 go out again from an empty bar.
    assert_eq!(lands.total, 15.0);
    assert_eq!(lands.decay_taken, 10.0);
    assert_eq!(
        (lands.her_velocity, lands.decay_rate, lands.sensitivity),
        (her.velocity, 2.0, 0.5)
    );
    assert_eq!(lands.her, her.ground);
}

/// Gives its place's x and how long after now it is asked, and writes down nothing: enough to see where and when.
struct Tells {
    goes: Vec2,
    reckoned: bool,
}

impl Gives for Tells {
    fn gives_at(&self, _world: &dyn WorldMap, at: Vec2, after: f64) -> f64 {
        at.x() + after
    }
    fn horizon(&self) -> f64 {
        5.0
    }
    fn strikes(&self, _world: &dyn WorldMap, _her: &HerGround) -> bool {
        false
    }
    fn goes_at(&self) -> Vec2 {
        self.goes
    }
    fn is_reckoned_ahead(&self) -> bool {
        self.reckoned
    }
}

#[test]
fn a_series_is_asked_where_she_will_be_and_holds_what_is_given_now_where_nothing_moves() {
    let open = OpenGround::new(GroundRule::shipped());
    let mut her = HerNow::standing(Vec2::new(8.0, 0.0), Vec2::RIGHT);
    let series = |source: &Tells, her: &HerNow| {
        let mut series = [1.0; 3];
        add_what_it_will_give(source, her, &open, &mut series);
        series
    };
    let still = Tells {
        goes: Vec2::ZERO,
        reckoned: true,
    };
    assert_eq!(
        series(&still, &her),
        [9.0; 3],
        "what it gives now, added to what is there"
    );
    let goes = Tells {
        goes: Vec2::RIGHT,
        reckoned: true,
    };
    assert_eq!(series(&goes, &her), [9.25, 9.5, 9.75]);
    her.velocity = Vec2::new(4.0, 0.0);
    assert_eq!(series(&still, &her), [10.25, 11.5, 12.75]);
    let taken_as_it_is = Tells {
        goes: Vec2::RIGHT,
        reckoned: false,
    };
    assert_eq!(series(&taken_as_it_is, &her), [9.0; 3]);
    let nothing = Tells {
        goes: Vec2::ZERO,
        reckoned: true,
    };
    let away = HerNow::standing(Vec2::new(-8.0, 0.0), Vec2::RIGHT);
    assert_eq!(
        series(&nothing, &away),
        [1.0; 3],
        "nothing that is not above zero is held"
    );
}

/// The mark for one event of `row`, `gap` px outside its core to the east of her, changed by `with`.
fn mark(row: &Rc<EventDef>, gap: f64, with: impl FnOnce(&mut EventNow)) -> Alert {
    let her = HerNow::standing(Vec2::ZERO, Vec2::RIGHT);
    let mut event = EventNow::standing(row, Vec2::new(row.core_within() + gap, 0.0));
    with(&mut event);
    let mut events = FakeEvents::default();
    events.live.seat_made(|id| EventNow { id, ..event });
    mark_over_her(&events, &OpenGround::new(GroundRule::shipped()), &her).0
}

fn a_deadly_row() -> Rc<EventDef> {
    let rows = catalogue();
    let found = rows
        .all()
        .iter()
        .find(|row| row.ends_the_day() && !row.drives());
    Rc::clone(found.expect("a row that ends the day"))
}

#[test]
fn what_ends_the_day_is_marked_now_within_seven_tenths_of_a_second_of_closing() {
    let row = a_deadly_row();
    let west = |event: &mut EventNow| event.velocity = Vec2::new(-100.0, 0.0);
    assert_eq!(mark(&row, 69.0, west), Alert::Now);
    assert_eq!(mark(&row, 71.0, west), Alert::None);
    assert_eq!(
        mark(&row, 10.0, |_| {}),
        Alert::None,
        "it stands and so does she"
    );
    let away = |event: &mut EventNow| event.velocity = Vec2::new(100.0, 0.0);
    assert_eq!(mark(&row, -1.0, away), Alert::None);
    let on_her = |event: &mut EventNow| event.place = Vec2::new(0.5, 0.0);
    assert_eq!(mark(&row, 0.0, on_her), Alert::Now);
}

#[test]
fn a_telegraph_or_a_wait_is_marked_soon_over_the_rows_whole_reach() {
    let row = a_deadly_row();
    let whole = row.heard_within() - row.core_within();
    for waits in [false, true] {
        let warns = |event: &mut EventNow| {
            event.is.waiting = waits;
            event.is.telegraphing = !waits;
        };
        assert_eq!(mark(&row, whole - 1.0, warns), Alert::Soon);
        assert_eq!(mark(&row, whole + 1.0, warns), Alert::None);
    }
}

#[test]
fn a_gone_a_silent_or_a_harmless_thing_raises_nothing() {
    let row = a_deadly_row();
    let near = |event: &mut EventNow| event.velocity = Vec2::new(-100.0, 0.0);
    let with = |change: fn(&mut EventNow)| {
        mark(&row, 10.0, |event| {
            near(event);
            change(event);
        })
    };
    assert_eq!(with(|_| {}), Alert::Now);
    assert_eq!(with(|event| event.phase = EventPhase::Gone), Alert::None);
    assert_eq!(with(|event| event.phase = EventPhase::Leaving), Alert::Now);
    assert_eq!(
        with(|event| event.phase = EventPhase::BarrierAlone),
        Alert::None
    );
    assert_eq!(
        with(|event| event.is.warning_by_his_hand_alone = true),
        Alert::None
    );
    assert_eq!(with(|event| event.guard = Some(guard(true))), Alert::None);
    assert_eq!(with(|event| event.guard = Some(guard(false))), Alert::Now);
    let rows = catalogue();
    let harmless = rows
        .all()
        .iter()
        .find(|row| !row.ends_the_day() && !row.drives());
    assert_eq!(
        mark(harmless.expect("a harmless row"), 1.0, near),
        Alert::None
    );
}

fn guard(is_gone: bool) -> GuardNow {
    GuardNow {
        is_a_boom: false,
        is_raised: false,
        moved_at: 0.0,
        detains_her: true,
        detains_again: false,
        inspects_her: false,
        is_chatting: false,
        has_chatted: false,
        is_warning: false,
        is_gone,
        detain_distance: 40.0,
        detains_for: 1.0,
        feet: Vec2::ZERO,
    }
}

#[test]
fn a_car_of_the_events_marks_soon_where_it_closes_and_the_loudest_mark_names_the_first_that_raised_it()
 {
    let rows = catalogue();
    let car = rows.all().iter().find(|row| row.drives()).expect("a car");
    let deadly = a_deadly_row();
    let her = HerNow::standing(Vec2::ZERO, Vec2::RIGHT);
    let mut events = FakeEvents::default();
    let open = OpenGround::new(GroundRule::shipped());
    let mut add = |row: &Rc<EventDef>, place: Vec2, closes: bool| {
        let mut event = EventNow::standing(row, place);
        event.is.driving = closes;
        events.live.seat_made(|id| EventNow { id, ..event })
    };
    add(car, Vec2::new(10.0, 0.0), false);
    let closing = add(car, Vec2::new(20.0, 0.0), true);
    let first = add(&deadly, Vec2::new(0.5, 0.0), false);
    add(&deadly, Vec2::new(0.5, 0.0), false);
    let soon = add(car, Vec2::new(30.0, 0.0), true);
    let found = mark_over_her(&events, &open, &her);
    assert_eq!(found, (Alert::Now, Some(SourceId::Event(first))));
    events.live.take(first);
    let second = events.live.ids()[2];
    assert_eq!(
        mark_over_her(&events, &open, &her),
        (Alert::Now, Some(SourceId::Event(second)))
    );
    events.live.take(second);
    assert_eq!(
        mark_over_her(&events, &open, &her),
        (Alert::Soon, Some(SourceId::Event(closing)))
    );
    events.live.take(closing);
    assert_eq!(
        mark_over_her(&events, &open, &her),
        (Alert::Soon, Some(SourceId::Event(soon)))
    );
    events.live.take(soon);
    assert_eq!(mark_over_her(&events, &open, &her), (Alert::None, None));
}

#[test]
fn the_first_box_is_a_box_and_short_of_one_is_a_px_short() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let streets = lattice.up();
    assert_eq!(junction_boxes::holding(streets, 1.0), Some(0));
    assert_eq!(junction_boxes::holding(streets, -100_000.0), None);
    let start = streets.start_px(2);
    assert_eq!(junction_boxes::short_of(streets, 2, true), start - 1.0);
    let end = streets.end_px(2);
    assert_eq!(junction_boxes::short_of(streets, 2, false), end + 1.0);
}

#[test]
fn a_plan_off_a_corner_is_measured_straight_to_its_box() {
    let rows = catalogue();
    let row = rows.all().iter().find(|row| row.field_reach() < 50.0);
    let plan = EventPlan::new(row.expect("a quiet row"), Vec2::new(500.0, 500.0), &[]);
    let corner = plan.bounds().end();
    let near = |off: f64| {
        let at = corner + Vec2::new(off, off);
        plans_near(Rect::at(at, Vec2::new(5.0, 5.0)), 200.0, &[&plan])
    };
    // 140 px each way is 198 px off the corner, and 145 px each way 205 px.
    assert_eq!(near(140.0), [0]);
    assert!(near(145.0).is_empty());
}

#[test]
fn a_parked_vehicle_keeps_off_a_pit_under_the_strip_that_is_hidden_behind_it_too() {
    let rows = catalogue();
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let map = CityDraft::new(&lattice, GroundRule::shipped())
        .laid()
        .clone();
    let today = Today::new(&map);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    // On a sidewalk of a street across the screen, where a parked vehicle hides ground behind it.
    let at = Vec2::new(
        lattice.up().start_px(3) + 500.0,
        lattice.across().start_px(1) + 20.0,
    );
    let hides = |row: &&Rc<EventDef>| {
        if !(row.has_a_body() && !row.stands_in_ranks() && row.body().keeps_off_tree_pits()) {
            return false;
        }
        let stance = BodyStance::of(&now, row, at, Vec2::DOWN);
        let top = stance.ground_it_covers().bounds(0.0).position.y();
        row.body().stands_on_its_ground() && stance.parked_ground().position.y() < top - 1.0
    };
    let van = Rc::clone(rows.all().iter().find(hides).expect("such a row"));
    let parked = BodyStance::of(&now, &van, at, Vec2::DOWN).parked_ground();
    // A tree whose pit reaches a px into the strip and no further.
    let place = Vec2::new(
        parked.center().x(),
        parked.position.y() - tree_pit_reach() + 1.0,
    );
    let street = StreetId {
        junction: Cell::new(1, 1),
        runs_up: true,
    };
    let tile = (place / 32.0).floor().to_cell();
    let tree = Fixture::new(FixtureKind::StreetTree, place, tile, street, Vec2::ZERO);
    assert!(stands(&van, at, &[tree]).1);
}

/// How far a tree's pit reaches round it, read off the city's own answer.
fn tree_pit_reach() -> f64 {
    let street = StreetId {
        junction: Cell::new(1, 1),
        runs_up: true,
    };
    let at = Vec2::new(500.0, 500.0);
    let tree = Fixture::new(
        FixtureKind::StreetTree,
        at,
        Cell::new(15, 15),
        street,
        Vec2::ZERO,
    );
    let fixtures = CityFixtures::new(&[tree], &base::TileGrid::even());
    let hits = |off: f64| {
        let ground = Rect::at(Vec2::new(500.0 + off, 500.0), Vec2::new(1.0, 1.0));
        fixtures.has_a_pit_under(ground)
    };
    f64::from(
        (0..200)
            .rev()
            .find(|off| hits(f64::from(*off)))
            .expect("a pit"),
    ) + 1.0
}

/// A drawn city with the road of its second street across over `road` columns and paved over the blocks of `paved`,
/// and for every column there whether the front at it is short of road.
fn short_columns(road: std::ops::Range<i32>, paved: &[i64]) -> Vec<bool> {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let across = lattice.across();
    let row = across.start_of(1) as i32;
    let mut draft = CityDraft::new(&lattice, GroundRule::shipped());
    for x in road.clone() {
        draft.set_tile(
            Cell::new(x, row + across.road_start() as i32),
            TileType::Road,
        );
    }
    for &block in paved {
        draft.add_precinct(PrecinctSpan {
            runs_up: false,
            corridor: 1,
            from_block: block,
            to_block: block,
        });
    }
    let map = draft.laid().clone();
    let today = Today::new(&map);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    road.map(|x| is_short_of_road(now, Cell::new(x, row)))
        .collect()
}

#[test]
fn a_front_between_two_paved_stretches_is_short_just_where_neither_side_has_the_engines_room() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let up = lattice.up();
    let engine = base::VehicleFootprint::of("fire_truck").half_length(false);
    let room = 835.0 + 226.8 + 125.0 + 2.0 * engine;
    let (row, wide) = (
        lattice.across().start_of(1) as i32,
        CityDraft::new(&lattice, GroundRule::shipped())
            .laid()
            .size_in_tiles()
            .x,
    );
    let short = short_columns(0..wide, &[3, 7]);
    let mut draft = CityDraft::new(&lattice, GroundRule::shipped());
    for block in [3, 7] {
        draft.add_precinct(PrecinctSpan {
            runs_up: false,
            corridor: 1,
            from_block: block,
            to_block: block,
        });
    }
    let map = draft.laid().clone();
    let grid = map.grid();
    let road = row + lattice.across().road_start() as i32;
    let driveable = |x: i32| map.is_driveable_at(false, Cell::new(x, road));
    let mut kinds = [0, 0];
    for x in up.block_middle(3) as i32..up.block_middle(7) as i32 {
        if !driveable(x) {
            continue;
        }
        let from = (0..x).rev().find(|x| !driveable(*x)).expect("paving west");
        let to = (x..wide).find(|x| !driveable(*x)).expect("paving east");
        let middle = grid.middle_of(Cell::new(x, road)).x();
        let west = middle - grid.start_of(Cell::new(from + 1, road)).x();
        let east = grid.start_of(Cell::new(to, road)).x() - middle;
        let want = west < room && east < room;
        assert_eq!(
            short[x as usize], want,
            "column {x}: {west} and {east} of {room}"
        );
        kinds[usize::from(want)] += 1;
    }
    assert!(kinds[0] > 0 && kinds[1] > 0, "{kinds:?}");
}

#[test]
fn a_road_that_ends_at_no_paving_is_never_short_however_near_it_ends() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let middle = lattice.up().block_middle(5) as i32;
    // Ten tiles of road, and paving far off on the same street.
    let short = short_columns(middle - 5..middle + 5, &[0]);
    assert!(short.iter().all(|short| !short), "{short:?}");
}

#[test]
fn nothing_is_now_until_it_is_closing_and_her_own_walk_counts() {
    let row = a_deadly_row();
    assert_eq!(
        mark(&row, -1.0, |_| {}),
        Alert::None,
        "inside its core and still"
    );
    let mut her = HerNow::standing(Vec2::ZERO, Vec2::RIGHT);
    her.velocity = Vec2::new(100.0, 0.0);
    let event = EventNow::standing(&row, Vec2::new(row.core_within() + 60.0, 0.0));
    let mut events = FakeEvents::default();
    events.live.seat_made(|id| EventNow { id, ..event });
    let open = OpenGround::new(GroundRule::shipped());
    assert_eq!(mark_over_her(&events, &open, &her).0, Alert::Now);
    her.velocity = Vec2::new(-100.0, 0.0);
    assert_eq!(mark_over_her(&events, &open, &her).0, Alert::None);
}
