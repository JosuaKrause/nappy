use super::{
    CrosswalkWish, Gives, HerCrossing, HerOnTheStreet, WarningClock, bump_direction, bump_overlap,
    expected_impact, net_landed,
};
use crate::{AllThatLands, FakeCity, HerNow};
use base::{Cell, CitySizes, GroundRule, HerGround, Rect, StreetLattice, Vec2, tuning};
use facts::{CityDraft, OpenGround, TrafficSignals, WorldMap};
use std::cell::RefCell;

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
