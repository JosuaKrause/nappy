use super::{
    CrosswalkWish, Gives, HerCrossing, HerOnTheStreet, WarningClock, add_what_it_will_give,
    all_that_lands, bump_direction, bump_overlap, expected_impact, is_short_of_road,
    junction_boxes, mark_over_her, middle_of_the_fire, net_landed, plans_near, stands_in_a_pit,
    stands_over_a_foot, startle_left,
};
use crate::{
    Alert, AllThatLands, BabyNow, Brakes, EventNow, EventPhase, FakeCity, FakeEvents, FakeSources,
    FrontParts, GuardNow, HerNow, SourceId,
};
use base::{
    Cell, CellRect, CitySizes, GroundRule, HerGround, OrderedMap, Rect, StreetId, StreetLattice,
    TileType, Vec2, tuning,
};
use facts::{
    BodyStance, CityDraft, CityFixtures, CityNow, EventPlan, OpenGround, PrecinctSpan, Today,
    TrafficSignals, WorldMap,
};
use rows::city_kit::Entrance;
use rows::picture_sizes::PictureSize;
use rows::{EventCatalogue, EventDef, Fixture, PictureSizes, fixture::Kind as FixtureKind};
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
    // With her stroller 30 px off, as far as that reaches.
    let mut her = her;
    let pram = Vec2::new(130.0, 100.0);
    her.ground = HerGround::with_stroller(Vec2::new(100.0, 100.0), pram, 10.0);
    assert_eq!(
        her.leans_over(&her.crossings[0]),
        Rect::new(-46.0, -46.0, 156.0, 124.0)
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

/// Crosswalks over one road of a town drawn by hand, and where its curbs are. Every question is asked of a street that
/// runs up the picture and of one that runs across it, so a place and a pace are given as the wish counts them: across
/// the street, from its low side to its high one, and along it.
struct Town {
    city: FakeCity,
    lights: TrafficSignals,
    runs_up: bool,
    /// The px across the street where its sidewalk begins, its road begins and ends, and its sidewalk ends.
    edge: f64,
    low: f64,
    high: f64,
    far_edge: f64,
    /// The ends of each crosswalk's paint along the street, in px, from the low end up.
    paints: Vec<(f64, f64)>,
    /// The first of them.
    paint: (f64, f64),
}

/// The street that is painted, by its number, and the crossing street the block with the paint follows: two numbers that
/// differ, so that a junction asked the wrong way round is another one.
const PAINTED_STREET: i64 = 1;
const BEFORE_THE_BLOCK: i64 = 2;

/// Streets drawn over four blocks each way with the main road the `main`th running up, and over the painted street that
/// runs up the picture (`runs_up`) or across it a crosswalk two tiles long at each of the tiles `from` of one block.
fn town_over(lattice: &StreetLattice, runs_up: bool, main: i64, from: &[i64]) -> Town {
    let size = lattice.box_origin(Cell::ONE * 4) + lattice.box_size();
    let (street, crossing) = (lattice.streets(runs_up), lattice.cross_streets(runs_up));
    let block = crossing.start_of(BEFORE_THE_BLOCK) + crossing.width();
    let painted_tiles: Vec<i64> = from
        .iter()
        .flat_map(|from| [block + from, block + from + 1])
        .collect();
    let rows: Vec<String> = (0..size.y)
        .map(|y| {
            (0..size.x)
                .map(|x| {
                    let (x, y) = (i64::from(x), i64::from(y));
                    let (cross, along) = if runs_up { (x, y) } else { (y, x) };
                    let ours = street.offset_at(cross);
                    let other = crossing.offset_at(along);
                    let our_road = ours >= 0 && street.is_road(ours);
                    if our_road
                        && street.index_at(cross) == PAINTED_STREET
                        && painted_tiles.contains(&along)
                    {
                        'x'
                    } else if our_road || (other >= 0 && crossing.is_road(other)) {
                        '='
                    } else if ours >= 0 || other >= 0 {
                        '.'
                    } else {
                        '#'
                    }
                })
                .collect()
        })
        .collect();
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    let mut draft = CityDraft::drawn(lattice, &rows).expect("it is well drawn");
    draft.lay_main_road(main);
    let map = draft.laid().clone();
    let axis = lattice.grid().axis(runs_up);
    let paints: Vec<(f64, f64)> = from
        .iter()
        .map(|from| (axis.start_of(block + from), axis.start_of(block + from + 2)))
        .collect();
    let edge = street.start_px(PAINTED_STREET);
    let low = edge + street.sidewalk_px();
    Town {
        lights: TrafficSignals::new(&map),
        city: FakeCity::new(map),
        runs_up,
        edge,
        low,
        high: low + street.road_px(),
        far_edge: edge + street.width_px(),
        paint: paints[0],
        paints,
    }
}

/// The town of the game's sizes with one crosswalk.
fn town(runs_up: bool, main: i64) -> Town {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    town_over(&lattice, runs_up, main, &[3])
}

/// A px as a place holds it.
fn as_held(px: f64) -> f64 {
    Vec2::new(px, 0.0).x()
}

impl Town {
    fn middle_of_the_paint(&self) -> f64 {
        (self.paint.0 + self.paint.1) / 2.0
    }

    /// A place or a pace, from what it is across the street and along it.
    fn way(&self, across: f64, along: f64) -> Vec2 {
        if self.runs_up {
            Vec2::new(across, along)
        } else {
            Vec2::new(along, across)
        }
    }

    fn her_at(&self, cross: f64, along: f64, pace: (f64, f64)) -> HerNow {
        let mut her = HerNow::standing(self.way(cross, along), Vec2::RIGHT);
        her.velocity = self.way(pace.0, pace.1);
        her
    }

    /// The crosswalks that are hers after one more step of a second with her there.
    fn follow_at(
        &self,
        wish: &mut CrosswalkWish,
        cross: f64,
        along: f64,
        pace: (f64, f64),
    ) -> Vec<HerCrossing> {
        let her = self.her_at(cross, along, pace);
        wish.follow(1.0, &her, &self.city, &self.lights);
        wish.her_on_the_street(&her, &self.city).crossings
    }

    /// The same level with the middle of the first paint.
    fn follow(&self, wish: &mut CrosswalkWish, cross: f64, pace: (f64, f64)) -> Vec<HerCrossing> {
        self.follow_at(wish, cross, self.middle_of_the_paint(), pace)
    }

    /// The one crosswalk near her, asked of somebody who has just come.
    fn look_at(&self, cross: f64, along: f64, pace: (f64, f64)) -> HerCrossing {
        let found = self.follow_at(&mut CrosswalkWish::default(), cross, along, pace);
        assert_eq!(found.len(), 1, "at {cross} across and {along} along");
        found[0]
    }

    fn first_look(&self, cross: f64, pace: (f64, f64)) -> HerCrossing {
        self.look_at(cross, self.middle_of_the_paint(), pace)
    }

    /// The crosswalks near somebody who stands there and has just come.
    fn near(&self, cross: f64, along: f64) -> Vec<HerCrossing> {
        self.follow_at(&mut CrosswalkWish::default(), cross, along, (0.0, 0.0))
    }

    /// The road across from `from` to `to` along the street.
    fn whole_road(&self, from: f64, to: f64) -> Rect {
        let (from, to) = (as_held(from), as_held(to));
        Rect::at(
            self.way(self.low, from),
            self.way(self.high - self.low, to - from),
        )
    }

    /// The first paint's ground and no more.
    fn the_paint(&self) -> Rect {
        self.whole_road(self.paint.0, self.paint.1)
    }
}

const BOTH_WAYS: [bool; 2] = [true, false];
const STILL: (f64, f64) = (0.0, 0.0);

/// Whether she wanted the first crosswalk in each of `steps` more steps of standing at `cross`.
fn wanted_standing(town: &Town, wish: &mut CrosswalkWish, cross: f64, steps: usize) -> Vec<bool> {
    (0..steps)
        .map(|_| town.follow(wish, cross, STILL)[0].wants_to_cross)
        .collect()
}

#[test]
fn standing_at_a_curb_she_wants_to_cross_for_the_first_five_seconds_of_every_eleven() {
    for runs_up in BOTH_WAYS {
        let town = town(runs_up, -1);
        let mut want = vec![true; 5];
        want.extend([false; 6]);
        want.push(true);
        for curb in [town.low - 8.0, town.high + 8.0] {
            let mut wish = CrosswalkWish::default();
            assert_eq!(wanted_standing(&town, &mut wish, curb, 12), want);
            let crossing = town.first_look(curb, STILL);
            assert_eq!(crossing.ground, town.the_paint());
            assert_eq!(crossing.road_runs_up, runs_up);
            assert!(!crossing.steps_out);
            assert_eq!(crossing.hers_in, 0.0, "an ordinary street is hers at once");
        }
    }
}

#[test]
fn the_five_and_the_six_are_seconds_and_no_steps() {
    let town = town(true, -1);
    let her = town.her_at(town.low - 8.0, town.middle_of_the_paint(), STILL);
    let mut wish = CrosswalkWish::default();
    let wanted: Vec<bool> = (0..45)
        .map(|_| {
            wish.follow(0.25, &her, &town.city, &town.lights);
            wish.her_on_the_street(&her, &town.city).crossings[0].wants_to_cross
        })
        .collect();
    let mut want = vec![true; 20];
    want.extend([false; 24]);
    want.push(true);
    assert_eq!(wanted, want);
}

#[test]
fn walking_toward_the_road_she_steps_out_and_walking_away_she_wants_nothing() {
    for runs_up in BOTH_WAYS {
        let town = town(runs_up, -1);
        // From each curb, the way to the road and the way from it.
        for (curb, to_it) in [(town.low - 8.0, 100.0), (town.high + 8.0, -100.0)] {
            let toward = town.first_look(curb, (to_it, 0.0));
            assert!(toward.steps_out && toward.wants_to_cross);
            let away = town.first_look(curb, (-to_it, 0.0));
            assert!(!away.steps_out && !away.wants_to_cross);
            // Within 45 degrees of the way there, or of the way from it, and no more.
            let at = |degrees: f64, sign: f64| {
                let turn = degrees * base::angles::PI / 180.0;
                let (sine, cosine) = (base::angles::sin(turn), base::angles::cos(turn));
                town.first_look(curb, (sign * to_it * cosine, 100.0 * sine))
            };
            assert!(at(45.0, 1.0).steps_out);
            let beyond = at(46.0, 1.0);
            assert!(
                !beyond.steps_out && beyond.wants_to_cross,
                "she only stands"
            );
            assert!(!at(45.0, -1.0).wants_to_cross);
            assert!(at(46.0, -1.0).wants_to_cross);
            // As slow as she stands, no way she goes is a walk to the road or from it.
            let slow = town.first_look(curb, (to_it * 0.12, 0.0));
            assert!(!slow.steps_out && slow.wants_to_cross);
            assert!(town.first_look(curb, (to_it * 0.125, 0.0)).steps_out);
            assert!(town.first_look(curb, (-to_it * 0.12, 0.0)).wants_to_cross);
            assert!(!town.first_look(curb, (-to_it * 0.125, 0.0)).wants_to_cross);
        }
    }
}

#[test]
fn while_the_traffic_goes_past_her_one_step_to_the_road_holds_it_and_on_it_she_is_waited_for_for_good()
 {
    for runs_up in BOTH_WAYS {
        let town = town(runs_up, -1);
        let curb = town.low - 8.0;
        let mut wish = CrosswalkWish::default();
        assert!(!wanted_standing(&town, &mut wish, curb, 7)[6]);
        assert!(town.follow(&mut wish, curb, (100.0, 0.0))[0].wants_to_cross);
        assert_eq!(
            wanted_standing(&town, &mut wish, town.low + 16.0, 22),
            [true; 22]
        );
    }
}

#[test]
fn how_fast_she_walks_is_asked_of_the_ground_she_covers() {
    // A run of the game with everything half as fast up the screen: 7 px a second seen there are 14 on the ground.
    let rule = GroundRule::new(0.5, 1.0);
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), Some(&rule));
    for runs_up in BOTH_WAYS {
        let town = town_over(&lattice, runs_up, -1, &[3]);
        let toward = town.first_look(town.low - 8.0, (7.0, 0.0));
        assert_eq!(
            toward.steps_out, !runs_up,
            "toward a street across is up the screen"
        );
    }
}

#[test]
fn walking_along_the_curb_to_the_paint_she_steps_out_and_past_it_she_does_not() {
    for runs_up in BOTH_WAYS {
        let town = town(runs_up, -1);
        let curb = town.low - 8.0;
        for (along, to_it) in [(town.paint.0 - 40.0, 100.0), (town.paint.1 + 40.0, -100.0)] {
            assert!(town.look_at(curb, along, (0.0, to_it)).steps_out);
            assert!(!town.look_at(curb, along, (0.0, -to_it)).steps_out);
        }
        // From as far along as a car waits for somebody at the paint.
        for (from, to_it) in [(town.paint.0 - 56.0, 100.0), (town.paint.1 + 56.0, -100.0)] {
            assert!(town.look_at(curb, from, (0.0, to_it)).steps_out);
            let further = from - to_it * 0.005;
            assert!(!town.look_at(curb, further, (0.0, to_it)).steps_out);
        }
    }
}

#[test]
fn a_road_crossed_away_from_the_paint_was_not_crossed_at_the_crosswalk() {
    for runs_up in BOTH_WAYS {
        let town = town(runs_up, -1);
        let (west, east) = (town.low - 8.0, town.high + 8.0);
        let road = town.low + 16.0;
        for (off, is_at_the_paint) in [(56.0, true), (57.0, false)] {
            for along in [town.paint.0 - off, town.paint.1 + off] {
                let mut wish = CrosswalkWish::default();
                town.follow(&mut wish, west, STILL);
                town.follow_at(&mut wish, road, along, STILL);
                let over = town.follow(&mut wish, east, STILL);
                assert_eq!(over[0].wants_to_cross, !is_at_the_paint, "{off} off");
            }
        }
    }
}

#[test]
fn further_than_half_the_sidewalk_from_the_road_only_walking_to_it_is_a_wish() {
    for runs_up in BOTH_WAYS {
        let town = town(runs_up, -1);
        let half = (town.low - town.edge) / 2.0;
        for (curb, out, to_it) in [(town.low, -1.0, 100.0), (town.high, 1.0, -100.0)] {
            assert!(town.first_look(curb + out * half, STILL).wants_to_cross);
            let further = curb + out * (half + 0.5);
            assert!(!town.first_look(further, STILL).wants_to_cross);
            let walks = town.first_look(further, (to_it, 0.0));
            assert!(walks.steps_out && walks.wants_to_cross);
            let goes_past = town.first_look(further, (0.0, 100.0));
            assert!(!goes_past.wants_to_cross, "going past behind the curb");
        }
    }
}

#[test]
fn at_the_very_edge_of_the_curb_she_stands_and_has_not_stepped_onto_the_road() {
    for runs_up in BOTH_WAYS {
        let town = town(runs_up, -1);
        for (curb, onto, to_it) in [(town.low, 0.5, 100.0), (town.high, -0.5, -100.0)] {
            let stands = town.first_look(curb, STILL);
            assert!(stands.wants_to_cross && !stands.steps_out);
            assert!(town.first_look(curb + onto, STILL).steps_out);
            // No way from the road leads from there, so walking off it is no leaving yet.
            assert!(town.first_look(curb, (-to_it, 0.0)).wants_to_cross);
            // Along the street there, the ground is the paint: it widens for somebody on the road.
            assert_eq!(town.first_look(curb, (0.0, 100.0)).ground, town.the_paint());
            assert_ne!(
                town.first_look(curb + onto, (0.0, 100.0)).ground,
                town.the_paint()
            );
        }
    }
}

#[test]
fn a_street_is_hers_to_the_far_edge_of_its_sidewalk() {
    for runs_up in BOTH_WAYS {
        let town = town(runs_up, -1);
        let walks = town.first_look(town.far_edge, (-100.0, 0.0));
        assert!(walks.steps_out && walks.wants_to_cross);
        let off = town.first_look(town.far_edge + 0.5, (-100.0, 0.0));
        assert!(!off.steps_out && !off.wants_to_cross);
    }
}

#[test]
fn off_the_street_nothing_of_the_step_before_is_left() {
    for runs_up in BOTH_WAYS {
        let town = town(runs_up, -1);
        let mut wish = CrosswalkWish::default();
        let walks = town.follow(&mut wish, town.high + 8.0, (-100.0, 0.0));
        assert!(walks[0].steps_out && walks[0].wants_to_cross);
        let off = town.follow(&mut wish, town.far_edge + 5.0, (-100.0, 0.0));
        assert!(!off[0].steps_out && !off[0].wants_to_cross);
    }
}

#[test]
fn what_she_had_stood_is_forgotten_once_she_is_at_no_curb() {
    for runs_up in BOTH_WAYS {
        let town = town(runs_up, -1);
        let curb = town.low - 8.0;
        let level = town.middle_of_the_paint();
        let away = [
            ("far along the street", curb, town.paint.1 + 100.0),
            ("off the street", town.edge - 8.0, level),
            ("back from the curb", town.edge + 8.0, level),
            ("beside the paint", curb, town.paint.1 + 12.5),
        ];
        for (how, cross, along) in away {
            let mut wish = CrosswalkWish::default();
            let stood = wanted_standing(&town, &mut wish, curb, 7);
            assert!(!stood[6], "the traffic goes on");
            town.follow_at(&mut wish, cross, along, STILL);
            let again = wanted_standing(&town, &mut wish, curb, 6);
            assert_eq!(again, [true, true, true, true, true, false], "{how}");
        }
    }
}

#[test]
fn somebody_who_comes_along_the_road_to_the_paint_has_crossed_when_she_leaves_it() {
    for runs_up in BOTH_WAYS {
        let town = town(runs_up, -1);
        let (west, road, east) = (town.low - 8.0, town.low + 16.0, town.high + 8.0);
        let far = town.paint.1 + 100.0;
        for curb in [west, east] {
            // Never at a curb, or at one that was left long ago: she begins at the second half all the same.
            for first in [None, Some(curb)] {
                let mut wish = CrosswalkWish::default();
                if let Some(first) = first {
                    town.follow(&mut wish, first, STILL);
                    town.follow_at(&mut wish, road, far, STILL);
                }
                town.follow(&mut wish, road, STILL);
                let mut want = vec![false; 6];
                want.push(true);
                assert_eq!(wanted_standing(&town, &mut wish, curb, 7), want);
            }
            // And the road left behind far along the street is not the one she steps off.
            let mut wish = CrosswalkWish::default();
            town.follow(&mut wish, road, STILL);
            town.follow_at(&mut wish, road, far, STILL);
            assert!(town.follow(&mut wish, curb, STILL)[0].wants_to_cross);
        }
    }
}

#[test]
fn on_the_road_the_ground_that_is_hers_goes_as_far_as_she_comes_next() {
    for runs_up in BOTH_WAYS {
        let town = town(runs_up, -1);
        let on_it = town.low + 16.0;
        let still = town.first_look(on_it, STILL);
        assert!(still.steps_out && still.wants_to_cross);
        assert_eq!(still.ground, town.the_paint());
        let (from, to) = town.paint;
        let middle = town.middle_of_the_paint();
        let walks = town.first_look(on_it, (0.0, 100.0));
        assert_eq!(walks.ground, town.whole_road(from, middle + 60.0));
        let back = town.first_look(on_it, (0.0, -100.0));
        assert_eq!(back.ground, town.whole_road(middle - 60.0, to));
        // No further past the paint than a third of a second of her run.
        let cut = tuning::RUN_SPEED / 3.0;
        let runs = town.first_look(on_it, (0.0, 1000.0));
        assert_eq!(runs.ground, town.whole_road(from, to + cut));
        let runs_back = town.first_look(on_it, (0.0, -1000.0));
        assert_eq!(runs_back.ground, town.whole_road(from - cut, to));
    }
}

#[test]
fn past_the_paint_on_the_road_it_reaches_from_where_she_is_to_where_she_comes() {
    for runs_up in BOTH_WAYS {
        let town = town(runs_up, -1);
        let on_it = town.low + 16.0;
        let (from, to) = town.paint;
        let cut = tuning::RUN_SPEED / 3.0;
        // Level with her as far as she is, past either end.
        let past = town.look_at(on_it, to + 20.0, STILL);
        assert_eq!(past.ground, town.whole_road(from, to + 20.0));
        let short = town.look_at(on_it, from - 20.0, STILL);
        assert_eq!(short.ground, town.whole_road(from - 20.0, to));
        // Walking back toward it she still has what she stands on, and walking off it what she comes to.
        let back = town.look_at(on_it, to + 20.0, (0.0, -100.0));
        assert_eq!(back.ground, town.whole_road(from, to + 20.0));
        let on = town.look_at(on_it, from - 20.0, (0.0, 100.0));
        assert_eq!(on.ground, town.whole_road(from - 20.0, to));
        let off = town.look_at(on_it, to + 20.0, (0.0, 100.0));
        assert_eq!(off.ground, town.whole_road(from, to + cut));
        let off_below = town.look_at(on_it, from - 20.0, (0.0, -100.0));
        assert_eq!(off_below.ground, town.whole_road(from - cut, to));
    }
}

#[test]
fn walking_to_the_road_level_with_the_paint_she_has_what_she_cuts_too() {
    for runs_up in BOTH_WAYS {
        let town = town(runs_up, -1);
        let curb = town.low - 8.0;
        let middle = town.middle_of_the_paint();
        let (from, to) = town.paint;
        let straight = town.first_look(curb, (100.0, 0.0));
        assert_eq!(straight.ground, town.the_paint());
        let down = town.first_look(curb, (100.0, 100.0));
        assert_eq!(down.ground, town.whole_road(from, middle + 60.0));
        let up = town.first_look(curb, (100.0, -100.0));
        assert_eq!(up.ground, town.whole_road(middle - 60.0, to));
        // At the paint's very end it is so, and a px beyond it is not, though she walks to it.
        let at_the_end = town.look_at(curb, to, (100.0, 100.0));
        assert_eq!(at_the_end.ground, town.whole_road(from, to + 60.0));
        let beyond = town.look_at(curb, to + 20.0, (60.0, -100.0));
        assert!(beyond.steps_out);
        assert_eq!(beyond.ground, town.the_paint());
    }
}

#[test]
fn running_along_the_road_to_it_she_has_the_ground_beside_it() {
    for runs_up in BOTH_WAYS {
        let town = town(runs_up, -1);
        let on_it = town.low + 16.0;
        let (from, to) = town.paint;
        let cut = tuning::RUN_SPEED / 3.0;
        // Where she comes in six tenths of a second is as near as a car waits for somebody on the paint: 56 px.
        for (end, out) in [(to, 1.0), (from, -1.0)] {
            let comes = town.look_at(on_it, end + out * 116.0, (0.0, -out * 100.0));
            assert!(!comes.steps_out);
            let ends = if out > 0.0 {
                town.whole_road(from, to + cut)
            } else {
                town.whole_road(from - cut, to)
            };
            assert_eq!(comes.ground, ends);
            let farther = town.look_at(on_it, end + out * 116.5, (0.0, -out * 100.0));
            assert_eq!(farther.ground, town.the_paint());
            for pace in [0.0, out * 100.0] {
                let not = town.look_at(on_it, end + out * 116.0, (0.0, pace));
                assert_eq!(not.ground, town.the_paint(), "standing or running away");
            }
            // Off the road nobody is waited for beside the paint.
            let walker = town.look_at(town.low - 8.0, end + out * 116.0, (0.0, -out * 100.0));
            assert_eq!(walker.ground, town.the_paint());
        }
    }
}

#[test]
fn over_at_the_far_curb_she_has_crossed_and_back_at_her_own_she_only_gave_up() {
    for runs_up in BOTH_WAYS {
        let town = town(runs_up, -1);
        let (west, road, east) = (town.low - 8.0, town.low + 16.0, town.high + 8.0);
        for (from, to) in [(west, east), (east, west)] {
            let mut wish = CrosswalkWish::default();
            town.follow(&mut wish, from, STILL);
            town.follow(&mut wish, road, STILL);
            let mut want = vec![false; 6];
            want.push(true);
            assert_eq!(
                wanted_standing(&town, &mut wish, to, 7),
                want,
                "she crossed"
            );
            let mut wish = CrosswalkWish::default();
            wanted_standing(&town, &mut wish, from, 7);
            town.follow(&mut wish, road, STILL);
            let gave_up = wanted_standing(&town, &mut wish, from, 6);
            assert_eq!(gave_up, [true, true, true, true, true, false]);
            wish.forget();
            assert_eq!(wish, CrosswalkWish::default());
        }
    }
}

#[test]
fn a_crosswalk_is_wanted_only_level_with_its_paint() {
    for runs_up in BOTH_WAYS {
        let town = town(runs_up, -1);
        let curb = town.low - 8.0;
        for (end, out) in [(town.paint.0, -1.0), (town.paint.1, 1.0)] {
            assert!(town.look_at(curb, end + out * 12.0, STILL).wants_to_cross);
            assert!(!town.look_at(curb, end + out * 12.5, STILL).wants_to_cross);
        }
    }
}

#[test]
fn of_two_crosswalks_each_is_wanted_and_stepped_onto_for_itself() {
    for runs_up in BOTH_WAYS {
        let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
        let town = town_over(&lattice, runs_up, -1, &[3, 7]);
        let curb = town.low - 8.0;
        let [first, second] = [town.paints[0], town.paints[1]];
        let grounds = |found: &[HerCrossing]| [found[0].ground, found[1].ground];
        // Both are near her, from the low end up, and standing at the one is no wish for the other.
        let at_the_first = town.follow(&mut CrosswalkWish::default(), curb, STILL);
        assert_eq!(
            grounds(&at_the_first),
            [town.the_paint(), town.whole_road(second.0, second.1)]
        );
        assert_eq!(at_the_first.len(), 2);
        assert!(at_the_first[0].wants_to_cross && !at_the_first[1].wants_to_cross);
        // Half way between, as near the one as the other, it is the further along she is at.
        let between = (first.1 + second.0) / 2.0;
        let look = |along, pace| town.follow_at(&mut CrosswalkWish::default(), curb, along, pace);
        let steps_out = |found: &[HerCrossing]| [found[0].steps_out, found[1].steps_out];
        assert_eq!(steps_out(&look(between, (0.0, 100.0))), [true, true]);
        assert_eq!(steps_out(&look(between, (0.0, -100.0))), [false, false]);
        // Walking to the second, the first is stepped onto with it only from as near as a car waits: 56 px.
        // Close to the curb, so that along the street is the way to the second paint from a few px short of it.
        let near = |off: f64| {
            let wish = &mut CrosswalkWish::default();
            town.follow_at(wish, town.low - 4.0, first.1 + off, (0.0, 100.0))
        };
        assert_eq!(steps_out(&near(56.0)), [true, true]);
        assert_eq!(steps_out(&near(57.0)), [false, true]);
    }
}

#[test]
fn a_crosswalk_is_hers_from_as_far_along_as_a_car_sees() {
    for runs_up in BOTH_WAYS {
        let town = town(runs_up, -1);
        let curb = town.low - 8.0;
        for (end, out) in [(town.paint.0, -1.0), (town.paint.1, 1.0)] {
            for off in 0..=240 {
                let off = f64::from(off) + 0.5;
                let found = town.near(curb, end + out * off);
                let want = usize::from(off <= 200.0);
                assert_eq!(found.len(), want, "{off} px off, {out}, {runs_up}");
                if want == 1 {
                    assert_eq!(found[0].ground, town.the_paint());
                }
            }
        }
        // And from 200 px itself. Asked short of the paint: past its far end, somebody exactly on a tile's edge that
        // far off is not looked for.
        let short = town.near(curb, town.paint.0 - 200.0);
        assert_eq!(short.len(), 1);
    }
}

#[test]
fn a_crosswalk_is_near_her_before_she_is_on_its_street() {
    for runs_up in BOTH_WAYS {
        let town = town(runs_up, -1);
        let level = town.middle_of_the_paint();
        // As far off the street as she runs while the fastest car notices her and comes to a stand.
        let stops_in = Brakes::NOTICES_WITHIN + tuning::CAR_SPEED.y() / tuning::CAR_BRAKE;
        let reach = tuning::RUN_SPEED * stops_in;
        for (edge, out) in [(town.edge, -1.0), (town.far_edge, 1.0)] {
            for off in [1.0, reach - 0.5] {
                let found = town.near(edge + out * off, level);
                assert_eq!(found.len(), 1, "{off} px off the street");
                assert_eq!(found[0].ground, town.the_paint());
                assert!(!found[0].wants_to_cross && !found[0].steps_out);
            }
            assert!(town.near(edge + out * (reach + 0.5), level).is_empty());
        }
    }
}

#[test]
fn at_the_curb_of_the_main_road_her_light_tells_her_and_standing_is_no_wish() {
    let mut town = town(true, PAINTED_STREET);
    let at_the_curb = town.low - 8.0;
    let stands = town.first_look(at_the_curb, STILL);
    assert!(!stands.wants_to_cross);
    let walks = town.first_look(at_the_curb, (100.0, 0.0));
    assert!(walks.wants_to_cross);
    let on_it = town.first_look(town.low + 16.0, STILL);
    assert!(on_it.wants_to_cross, "on its road she wants to cross");
    let junction = town.junction();
    assert_eq!(
        walks.hers_in,
        town.lights.seconds_until_green(junction, false)
    );
    town.lights.use_power(false);
    assert!(!town.first_look(at_the_curb, STILL).wants_to_cross);
    let dark = town.first_look(at_the_curb, (100.0, 0.0));
    assert_eq!(dark.hers_in, f64::INFINITY, "never, with the power out");
}

impl Town {
    /// The junction whose light the crosswalk over a street running up is told by: that of the crossing street before
    /// its block.
    fn junction(&self) -> Cell {
        Cell::new(PAINTED_STREET as i32, BEFORE_THE_BLOCK as i32)
    }

    /// Lets the light run until that crosswalk of the main road is hers, or until it is not.
    fn wait_until_hers(&mut self, hers: bool) {
        while (self.lights.seconds_until_green(self.junction(), false) == 0.0) != hers {
            self.lights.advance(0.5);
        }
    }

    fn seconds_to_green(&self) -> f64 {
        self.lights.seconds_until_green(self.junction(), false)
    }
}

#[test]
fn what_she_stepped_onto_on_her_green_is_hers_until_she_is_off_that_road() {
    let mut town = town(true, PAINTED_STREET);
    let (curb, road) = (town.low - 8.0, town.low + 16.0);
    town.wait_until_hers(true);
    let mut wish = CrosswalkWish::default();
    assert_eq!(town.follow(&mut wish, road, STILL)[0].hers_in, 0.0);
    town.wait_until_hers(false);
    assert_eq!(town.follow(&mut wish, road, STILL)[0].hers_in, 0.0);
    let waits = town.seconds_to_green();
    assert_eq!(town.follow(&mut wish, curb, STILL)[0].hers_in, waits);
    assert_eq!(town.follow(&mut wish, road, STILL)[0].hers_in, waits);
    assert_eq!(
        town.follow(&mut wish, road, STILL)[0].hers_in,
        waits,
        "on red"
    );
}

#[test]
fn only_a_crosswalk_she_is_at_gives_her_the_main_road() {
    let mut town = town(true, PAINTED_STREET);
    let road = town.low + 16.0;
    for (off, is_at_it) in [(56.0, true), (57.0, false), (100.0, false)] {
        town.wait_until_hers(true);
        let mut wish = CrosswalkWish::default();
        town.follow_at(&mut wish, road, town.paint.1 + off, STILL);
        town.wait_until_hers(false);
        let want = if is_at_it {
            0.0
        } else {
            town.seconds_to_green()
        };
        assert_eq!(
            town.follow(&mut wish, road, STILL)[0].hers_in,
            want,
            "{off}"
        );
    }
}

#[test]
fn the_right_is_to_the_road_and_the_other_crosswalks_along_it_come_with_it() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let mut town = town_over(&lattice, true, PAINTED_STREET, &[3, 7]);
    let road = town.low + 16.0;
    town.wait_until_hers(true);
    let mut wish = CrosswalkWish::default();
    town.follow(&mut wish, road, STILL);
    town.wait_until_hers(false);
    let found = town.follow(&mut wish, road, STILL);
    assert_eq!([found[0].hers_in, found[1].hers_in], [0.0, 0.0]);
}

#[test]
fn walking_off_the_paint_on_the_road_she_keeps_the_right() {
    let mut town = town(true, PAINTED_STREET);
    let road = town.low + 16.0;
    town.wait_until_hers(true);
    let mut wish = CrosswalkWish::default();
    town.follow(&mut wish, road, STILL);
    town.wait_until_hers(false);
    town.follow_at(&mut wish, road, town.paint.1 + 100.0, STILL);
    assert_eq!(town.follow(&mut wish, road, STILL)[0].hers_in, 0.0);
}

#[test]
fn set_down_away_from_every_street_she_keeps_no_right() {
    let mut town = town(true, PAINTED_STREET);
    let road = town.low + 16.0;
    town.wait_until_hers(true);
    let mut wish = CrosswalkWish::default();
    town.follow(&mut wish, road, STILL);
    town.wait_until_hers(false);
    // In the middle of the block past the street, where neither that street nor the next is near.
    assert!(
        town.follow(&mut wish, town.far_edge + 160.0, STILL)
            .is_empty()
    );
    let back = town.follow(&mut wish, road, STILL);
    assert_eq!(back[0].hers_in, town.seconds_to_green());
}

#[test]
fn at_a_crosswalk_with_a_light_standing_is_no_wish() {
    // The painted street runs across, and the main road is the one before the block: its junction has lights.
    let mut town = town(false, BEFORE_THE_BLOCK);
    let curb = town.low - 8.0;
    let stands = town.first_look(curb, STILL);
    assert!(!stands.wants_to_cross && !stands.steps_out);
    assert_eq!(
        stands.hers_in, 0.0,
        "an ordinary street is hers, a light or none"
    );
    let walks = town.first_look(curb, (100.0, 0.0));
    assert!(walks.steps_out && walks.wants_to_cross);
    town.lights.use_power(false);
    assert!(
        town.first_look(curb, STILL).wants_to_cross,
        "the light is out"
    );
}

#[test]
fn a_crosswalk_on_the_main_roads_sidewalk_crosses_the_street_it_lies_over() {
    // The painted street runs across, and the crosswalk carries the main road's sidewalk over it: she is on the main
    // road's ground, and what she would cross there is not the main road.
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let mut town = town_over(&lattice, false, BEFORE_THE_BLOCK, &[-2]);
    let curb = town.low - 8.0;
    assert!(
        !town.first_look(curb, STILL).wants_to_cross,
        "its light tells her"
    );
    town.lights.use_power(false);
    assert!(town.first_look(curb, STILL).wants_to_cross);
}

#[test]
fn at_a_corner_she_has_the_crosswalks_of_both_streets_those_over_the_one_running_up_first() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let (up, across) = (lattice.up(), lattice.across());
    let size = lattice.box_origin(Cell::ONE * 3) + lattice.box_size();
    // The roads are painted over the two tiles before the junction, west of it and north of it.
    let (painted_up, painted_across) = (
        across.start_of(1) - 2..across.start_of(1),
        up.start_of(1) - 2..up.start_of(1),
    );
    let rows: Vec<String> = (0..size.y)
        .map(|y| {
            (0..size.x)
                .map(|x| {
                    let (x, y) = (i64::from(x), i64::from(y));
                    let (column, row) = (up.offset_at(x), across.offset_at(y));
                    let up_road = column >= 0 && up.is_road(column);
                    let across_road = row >= 0 && across.is_road(row);
                    if (up_road && painted_up.contains(&y))
                        || (across_road && painted_across.contains(&x))
                    {
                        'x'
                    } else if up_road || across_road {
                        '='
                    } else if column >= 0 || row >= 0 {
                        '.'
                    } else {
                        '#'
                    }
                })
                .collect()
        })
        .collect();
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    let draft = CityDraft::drawn(&lattice, &rows).expect("it is well drawn");
    let lights = TrafficSignals::new(draft.laid());
    let city = FakeCity::new(draft.laid().clone());
    // On the corner of the sidewalks north west of the junction.
    let corner = Vec2::new(up.start_px(1) + 10.0, across.start_px(1) + 10.0);
    let her = HerNow::standing(corner, Vec2::RIGHT);
    let mut wish = CrosswalkWish::default();
    wish.follow(1.0, &her, &city, &lights);
    let found = wish.her_on_the_street(&her, &city).crossings;
    let runs_up: Vec<bool> = found.iter().map(|one| one.road_runs_up).collect();
    assert_eq!(runs_up, [true, false]);
}

#[test]
fn a_world_without_streets_has_nobody_at_a_curb() {
    let town = town(true, -1);
    let her = town.her_at(town.low - 8.0, town.middle_of_the_paint(), STILL);
    let mut wish = CrosswalkWish::default();
    wish.follow(1.0, &her, &town.city, &town.lights);
    wish.follow(
        1.0,
        &her,
        &OpenGround::new(GroundRule::shipped()),
        &town.lights,
    );
    assert_eq!(wish, CrosswalkWish::default());
}

#[test]
fn what_a_vehicle_is_told_of_her_is_her_ground_her_pace_and_the_horn_of_the_road_she_is_by() {
    for runs_up in BOTH_WAYS {
        let town = town(runs_up, -1);
        let mut her = town.her_at(town.low - 8.0, town.middle_of_the_paint(), (30.0, 40.0));
        let pram = her.place + Vec2::new(20.0, 10.0);
        her.ground = HerGround::with_stroller(her.place, pram, 8.0);
        let mut wish = CrosswalkWish::default();
        wish.follow(1.0, &her, &town.city, &town.lights);
        let told = wish.her_on_the_street(&her, &town.city);
        assert_eq!(told.going, her.velocity);
        assert_eq!(told.ground, her.ground);
        let lattice = town.city.map.lattice();
        let road = lattice.streets(runs_up).road_px();
        assert_eq!(told.horn_seconds, tuning::car_horn_time(road));
    }
}

#[test]
fn a_crosswalk_is_hers_against_one_that_turns_onto_it_at_once() {
    let crossing = HerCrossing {
        ground: Rect::new(0.0, 0.0, 10.0, 10.0),
        road_runs_up: true,
        hers_in: 3.0,
        wants_to_cross: true,
        steps_out: true,
    };
    assert_eq!(crossing.seconds_until_hers(false), 3.0);
    assert_eq!(crossing.seconds_until_hers(true), 0.0);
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
    // Met as he comes the other way, he goes to the side he is on all the same.
    assert_eq!(bump_direction(away, Vec2::LEFT), Vec2::new(-0.0, 1.0));
    // Dead ahead of him or dead behind, neither side is nearer, and it is the one a quarter turn on from his way.
    assert_eq!(
        bump_direction(Vec2::RIGHT, Vec2::RIGHT),
        Vec2::new(-0.0, 1.0)
    );
    assert_eq!(
        bump_direction(Vec2::LEFT, Vec2::RIGHT),
        Vec2::new(-0.0, 1.0)
    );
    // A shade more than half along his way is to his side already.
    let heading = Vec2::new(0.55, 0.835);
    assert_eq!(
        bump_direction(Vec2::RIGHT, heading),
        -Vec2::new(-heading.y(), heading.x())
    );
    // Two hundredths of a px apart is apart: she is not taken to stand on him.
    assert_eq!(
        bump_direction(Vec2::new(-0.02, 0.0), Vec2::DOWN),
        Vec2::LEFT
    );
}

#[test]
fn a_startle_is_whole_as_it_begins_and_gone_at_its_end() {
    assert_eq!(startle_left(1.2, 1.2), 1.0);
    assert_eq!(startle_left(0.0, 1.2), 0.0);
    assert_eq!(startle_left(0.6, 1.2), 0.5);
    assert_eq!(
        (startle_left(-1.0, 1.2), startle_left(2.0, 1.2)),
        (0.0, 1.0)
    );
    assert_eq!(startle_left(1.0, 4.0), 0.25, "of however long it lasts");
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
    caught_at: RefCell<Vec<Vec2>>,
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
            caught_at: RefCell::default(),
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
    fn costs_if_it_catches(&self, at: Vec2) -> f64 {
        self.caught_at.borrow_mut().push(at);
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
    assert_eq!(*growing.caught_at.borrow(), [at]);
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
    assert_eq!(
        *growing.caught_at.borrow(),
        [at],
        "where she is, not where she goes"
    );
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
    // Her stroller short of its low end, and west of it.
    let low = HerGround::with_stroller(Vec2::new(120.0, 115.0), Vec2::new(60.0, 80.0), 8.0);
    assert_eq!(crossing.ground_with(&low).position, Vec2::new(52.0, 100.0));
    assert_eq!(crossing.ground_with(&low).end(), ground.end());
    crossing.road_runs_up = true;
    assert_eq!(crossing.ground_with(&low).position, Vec2::new(100.0, 72.0));
    assert_eq!(crossing.ground_with(&low).end(), ground.end());
    crossing.road_runs_up = false;
    // Her own body where it reaches farthest: as wide as she is, past the end.
    let alone = HerGround::new(Vec2::new(120.0, 135.0));
    assert_eq!(
        crossing.ground_with(&alone).end().x(),
        ground.end().x(),
        "across the road nothing is added"
    );
    crossing.road_runs_up = true;
    let end = 135.0 + tuning::PLAYER_BODY_RADIUS;
    assert_eq!(crossing.ground_with(&alone).end().y(), end);
    crossing.road_runs_up = false;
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
    let beside_her = |event: &mut EventNow| {
        event.place = Vec2::new(1.5, 0.0);
        event.velocity = Vec2::new(100.0, 0.0);
    };
    assert_eq!(mark(&row, 0.0, beside_her), Alert::None);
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

/// A source that says it cannot come to her and would give without end if it were asked.
struct Unreachable;

impl Gives for Unreachable {
    fn gives_at(&self, _world: &dyn WorldMap, _at: Vec2, _after: f64) -> f64 {
        f64::INFINITY
    }
    fn horizon(&self) -> f64 {
        f64::INFINITY
    }
    fn strikes(&self, _world: &dyn WorldMap, _her: &HerGround) -> bool {
        false
    }
    fn is_out_of_reach(&self, _at: Vec2, _velocity: Vec2) -> bool {
        true
    }
}

#[test]
fn a_source_out_of_reach_is_left_out_of_the_series_without_being_asked() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let world = OpenGround::new(lattice.ground_rule());
    for velocity in [Vec2::ZERO, Vec2::RIGHT] {
        let her = HerNow::standing(Vec2::ZERO, velocity);
        let mut series = [1.5; 4];
        add_what_it_will_give(&Unreachable, &her, &world, &mut series);
        assert_eq!(series, [1.5; 4]);
    }
}

/// Every picture of the fire a width of its own, so that a middle says which were taken.
fn fire_sizes() -> PictureSizes {
    let widths = [
        ("window_alight", 2),
        ("window_tall_alight", 4),
        ("window_barred_alight", 6),
        ("window_open_alight", 8),
        ("window_open_barred_alight", 10),
        ("window_a", 900),
        ("door", 12),
        ("shop", 14),
        ("porch", 16),
        ("entrance_vase", 18),
        ("entrance_framed", 20),
        ("entrance_face", 22),
    ];
    let mut pictures = OrderedMap::new();
    for (name, wide) in widths {
        let size = PictureSize {
            native: Cell::new(wide, 10),
            drawn: CellRect::default(),
        };
        pictures.insert(format!("illustrated/front-fire/{name}_0"), size);
    }
    PictureSizes::new(pictures, OrderedMap::new())
}

/// The middle of a front with these windows and these cells of each list.
fn burns(change: impl FnOnce(&mut FrontParts)) -> Option<f64> {
    let mut parts = FrontParts::default();
    change(&mut parts);
    middle_of_the_fire(&parts, &fire_sizes())
}

/// A window with its ground point `x` along the front, on floor `level`, its column told by the place.
fn window(x: f64, level: i32) -> (Cell, Vec2) {
    (Cell::new(x as i32, level), Vec2::new(x, 0.0))
}

/// Each opening reaches from its ground point less where that lies on its fire's picture, for as wide as the picture.
#[test]
fn a_fire_is_as_wide_at_each_opening_as_the_picture_of_its_kind_of_fire() {
    let of_a_window = |level: i32, tall: bool, stone: bool| {
        burns(|front| {
            let (cell, at) = window(100.0, level);
            front.windows = vec![(cell, at)];
            front.tall = if tall { vec![cell] } else { vec![] };
            front.in_stone = if stone { vec![cell] } else { vec![] };
        })
    };
    // A window's point lies 1 px west of its picture, so the picture begins 1 px east of it: half its width on.
    let at = |wide: f64| Some(101.0 + wide / 2.0);
    assert_eq!(of_a_window(1, false, false), at(2.0));
    assert_eq!(of_a_window(1, true, false), at(4.0));
    assert_eq!(of_a_window(0, false, false), at(6.0));
    assert_eq!(of_a_window(1, false, true), at(8.0));
    assert_eq!(of_a_window(1, true, true), at(8.0), "stone before tall");
    assert_eq!(of_a_window(0, false, true), at(10.0));
    let door = burns(|front| front.entrance = Some(Vec2::new(100.0, 0.0)));
    assert_eq!(door, Some(106.0));
    let shop = burns(|front| front.shops = vec![Vec2::new(100.0, 0.0)]);
    assert_eq!(shop, Some(107.0));
    let porch = burns(|front| front.portico = Some(Vec2::new(100.0, 0.0)));
    assert_eq!(porch, Some(148.0));
    let stone = |which| burns(|front| front.stone_entrance = Some((which, Vec2::new(100.0, 0.0))));
    assert_eq!(stone(Entrance::WithAVase), Some(157.0));
    assert_eq!(stone(Entrance::FramingTheWindow), Some(157.0));
    assert_eq!(stone(Entrance::UnderAFace), Some(158.0));
}

#[test]
fn a_fire_reaches_from_the_west_end_of_what_burns_to_the_east_end_of_the_last() {
    let windows = vec![window(100.0, 1), window(300.0, 1), window(200.0, 1)];
    let all = burns(|front| front.windows = windows.clone());
    assert_eq!(all, Some((101.0 + 303.0) / 2.0));
    // A window the fire leaves out counts for nothing, at either end.
    let west_kept = burns(|front| {
        front.windows = windows.clone();
        front.kept_from_fire = vec![Cell::new(100, 1)];
    });
    assert_eq!(west_kept, Some((201.0 + 303.0) / 2.0));
    let east_kept = burns(|front| {
        front.windows = windows.clone();
        front.kept_from_fire = vec![Cell::new(300, 1)];
    });
    assert_eq!(east_kept, Some((101.0 + 203.0) / 2.0));
    let both = burns(|front| {
        front.windows = vec![window(100.0, 1)];
        front.entrance = Some(Vec2::new(10.0, 0.0));
    });
    assert_eq!(both, Some((10.0 + 103.0) / 2.0));
    assert_eq!(burns(|_| ()), None);
    let nothing = burns(|front| {
        front.windows = vec![window(100.0, 1)];
        front.kept_from_fire = vec![Cell::new(100, 1)];
    });
    assert_eq!(nothing, None);
}

/// Carried over from `tests/test_vehicle_kit.gd`: a door has its pictures wherever it is in view along a street, and
/// nowhere else. A vehicle lets somebody out where it stands, which is along a street, and a door in the side shows on
/// either side where both are seen edge on.
#[test]
fn a_door_has_its_pictures_where_it_is_in_view() {
    let mut doors = 0;
    for vehicle in rows::vehicle_kit::VehicleKit::all() {
        for way in vehicle.headings() {
            if !rows::vehicle_kit::STREET_WAYS.contains(&way) {
                assert!(
                    vehicle.doors(way).is_empty(),
                    "{} heading {way} has a door along no street",
                    vehicle.name()
                );
                continue;
            }
            let sector = rows::vehicle_kit::EIGHT_WAYS
                .iter()
                .position(|&of| of == way)
                .expect("a way of eight");
            let heading = Vec2::from_angle(sector as f64 * std::f64::consts::FRAC_PI_4);
            let mut owed = 0;
            if let Some(door) = super::VehicleDoor::of(vehicle.look(), heading) {
                // In the back whoever gets out stands behind the vehicle's middle, in the side beside it.
                let outs = if door.stands_at(0.0, 0, 1).y() > 0.0 {
                    vec![heading.orthogonal(), -heading.orthogonal()]
                } else {
                    vec![Vec2::DOWN]
                };
                for out in outs {
                    if door.is_in_view(heading, out) {
                        owed += door.pictures();
                    }
                }
            }
            assert_eq!(
                vehicle.doors(way).len(),
                owed as usize,
                "{} heading {way}: its pictures of a door",
                vehicle.name()
            );
            doors += owed;
        }
    }
    assert!(doors > 0, "no vehicle has a door to ask about");
}
