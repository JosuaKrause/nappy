//! One walker on a drawn street, with the cars, the lights and the places at a curb played by the fakes of `ports`: what
//! he does at a road, how whatever he holds there is given back, and how he meets ground that is shut.

use super::super::super::tests::bare_streets;
use super::super::Body;
use crate::walkers::{ClearGround, Field, Huts, Kit, Walker};
use base::{Cell, Rect, Vec2};
use facts::{BodyOwner, CityMap, CityNow, CrowdLanes, Moves, Today, TrafficSignals, WorldMap};
use ports::{
    ClearRuns, CrowdBody, CrowdField, CrowdId, CrowdView, FakeField, FakePastHer, FakeTraffic,
    FakeWays, SetDown, Streets, WalkerId,
};
use std::rc::Rc;

const STEP: f64 = 1.0 / 30.0;
/// The road he comes to and the street he walks along, by their numbers.
const ROAD: i64 = 4;
const STREET: i64 = 4;
const PACE: f64 = 60.0;

struct Street {
    map: CityMap,
    today: Today,
    kit: Kit,
    /// The cars, and the places at the curbs with their lights.
    cars: FakeTraffic,
    curbs: FakeTraffic,
    huts: Huts,
    field: Field,
    clear: ClearGround,
    moves: Moves,
    lights: TrafficSignals,
    is_seen: bool,
    ways: FakeWays,
}

impl Street {
    fn new() -> Self {
        let map = bare_streets();
        let today = Today::new(&map);
        let mut field = Field::new(&map);
        let city = CityNow {
            map: &map,
            today: &today,
        };
        field.center_on(city, Self::at(&map, 0.0));
        Self {
            kit: Kit::new(&map, &rows::PictureSizes::default()),
            huts: Huts::new(map.lattice()),
            lights: TrafficSignals::new(&map),
            map,
            today,
            field,
            cars: FakeTraffic::default(),
            curbs: FakeTraffic::default(),
            clear: ClearGround::default(),
            moves: Moves::default(),
            is_seen: true,
            ways: FakeWays::default(),
        }
    }
    /// The curb's edge, for somebody who goes right along the upper sidewalk's first lane, and so many px before it.
    fn at(map: &CityMap, before: f64) -> Vec2 {
        let (road, street) = (map.lattice().up(), map.lattice().across());
        let lanes = street.sidewalk_lanes();
        let line = CrowdLanes::walker_lane_center(street, STREET, lanes[0], lanes);
        Vec2::new(road.middle_px(ROAD) - road.road_px() * 0.5 - before, line)
    }
    fn short_of_the_curb(&self, body: &Body) -> f64 {
        Self::at(&self.map, 0.0).x() - body.core.lane.place.x()
    }
    fn with<T>(&mut self, act: impl FnOnce(&mut Streets<'_>) -> T) -> T {
        let city = CityNow {
            map: &self.map,
            today: &self.today,
        };
        self.clear.refresh(city);
        self.moves.keepers.gather(&self.moves.proposed);
        let everything = Rect::at(Vec2::ZERO, city.world_size()).grow(1000.0);
        let nowhere = Rect::at(Vec2::new(-9000.0, -9000.0), Vec2::ONE);
        let view = CrowdView {
            drawn: if self.is_seen { everything } else { nowhere },
            ..CrowdView::default()
        };
        let past_her = FakePastHer::default();
        let pockets = FakeField(Rect::default());
        act(&mut Streets {
            traffic: &mut self.cars,
            curbs: &mut self.curbs,
            huts: &mut self.huts,
            past_her: &past_her,
            turns: &past_her,
            ways: &self.ways,
            field: &self.field,
            pockets: &pockets,
            clear: &self.clear,
            view: &view,
            city,
            lights: &self.lights,
            moves: &mut self.moves,
        })
    }
    /// A walker so far before the curb who heeds a red light, or does not.
    fn walker(&mut self, before: f64, heeds: bool) -> Body {
        let seed = (1..)
            .find(|seed| {
                let share = (base::hash::hash_whole(*seed) % 1000) as f64 / 1000.0;
                (share < base::tuning::CROWD_WAITS_AT_RED) == heeds
            })
            .expect("some seed");
        let who = WalkerId(1);
        let kind = Box::new(Walker::new(who, self.kit.curb_grounds(), seed));
        let lattice = Rc::new(self.map.lattice().clone());
        let down = SetDown::Here {
            place: Self::at(&self.map, before),
            heading: Vec2::RIGHT,
            speed: Some(PACE),
        };
        self.with(|streets| Body::new(CrowdId::Walker(who), kind, &lattice, seed, down, streets))
            .expect("a sidewalk's lane takes him")
    }
    fn goes_for(&mut self, body: &mut Body, seconds: f64) {
        for _ in 0..(seconds / STEP).round() as u32 {
            let inside = self.field.well_inside();
            self.with(|streets| {
                if !body.goes_on_quietly(streets, STEP, inside) {
                    body.step(streets, STEP);
                }
            });
        }
    }
    fn waits(&mut self, before: f64) -> Body {
        self.cars.is_full = true;
        let mut body = self.walker(before, true);
        self.goes_for(&mut body, 3.0);
        assert!(!self.curbs.waiting.is_empty(), "he has a place at the curb");
        body
    }
}

#[test]
fn he_stands_at_the_curb_while_no_gap_comes_and_goes_over_once_one_does() {
    let mut street = Street::new();
    let mut body = street.waits(60.0);
    let stood = body.now().place;
    assert_eq!(body.now().velocity, Vec2::ZERO);
    let short = street.short_of_the_curb(&body);
    assert!(short > 0.0 && short < 30.0, "{short} px before the curb");
    street.goes_for(&mut body, 5.0);
    assert_eq!(body.now().place, stood, "for as long as no gap comes");
    street.cars.is_full = false;
    let road = street.map.lattice().up().road_px();
    let mut slowest = f64::INFINITY;
    for _ in 0..300 {
        street.goes_for(&mut body, STEP);
        let short = street.short_of_the_curb(&body);
        if short < 0.0 && short > -road {
            slowest = slowest.min(body.now().velocity.x());
            assert!(
                street.curbs.waiting.is_empty(),
                "nobody on the road has a place"
            );
            assert!(
                !street.cars.on_the_road.is_empty(),
                "and the cars know of him"
            );
        }
    }
    assert_eq!(slowest, PACE, "he does not stop or slow down on the road");
    assert!(street.short_of_the_curb(&body) < -road);
    assert!(
        street.cars.on_the_road.is_empty(),
        "over it he is off the road"
    );
}

#[test]
fn a_red_light_keeps_who_heeds_it_and_nobody_else() {
    for heeds in [true, false] {
        let mut street = Street::new();
        street.curbs.is_red = true;
        let mut body = street.walker(60.0, heeds);
        street.goes_for(&mut body, 4.0);
        assert_eq!(street.short_of_the_curb(&body) > 0.0, heeds);
        street.curbs.is_red = false;
        street.goes_for(&mut body, 3.0);
        assert!(street.short_of_the_curb(&body) < 0.0, "on green he goes");
    }
}

#[test]
fn who_is_told_that_a_car_cannot_stop_stands_on_the_road_until_it_is_by() {
    let mut street = Street::new();
    let mut body = street.walker(40.0, true);
    while street.short_of_the_curb(&body) > -10.0 {
        street.goes_for(&mut body, STEP);
    }
    let at = body.now().place;
    street.cars.before_a_car = vec![WalkerId(1)];
    body.end_the_plan();
    street.goes_for(&mut body, 1.0);
    assert_eq!(body.now().place, at);
    street.cars.before_a_car.clear();
    street.goes_for(&mut body, 1.0);
    assert!(body.now().place.x() > at.x() + 0.9 * PACE);
}

/// A place nobody gives back holds that curb for the rest of the day.
#[test]
fn every_way_out_gives_the_place_at_the_curb_back() {
    type Way = fn(&mut Body, &mut Streets<'_>);
    let ways: [(&str, Way); 4] = [
        ("given up", |body, streets| body.be_given_up(streets)),
        ("off the street", |body, streets| {
            body.go_off_the_street(streets)
        }),
        ("set down anew", |body, streets| {
            body.be_placed_anew(streets, 0.0)
        }),
        ("sent to an edge", |body, streets| {
            body.come_in_again(streets)
        }),
    ];
    for (what, way) in ways {
        let mut street = Street::new();
        let mut body = street.waits(50.0);
        street.with(|streets| way(&mut body, streets));
        assert!(street.curbs.waiting.is_empty(), "{what}");
    }
}

#[test]
fn who_steps_aside_at_the_curb_comes_back_to_his_place() {
    let mut street = Street::new();
    let mut body = street.waits(50.0);
    let stood = body.now().place;
    street.with(|streets| body.step_aside(streets, Vec2::DOWN, 20.0, 0.8));
    let mut farthest = 0.0;
    for _ in 0..120 {
        street.goes_for(&mut body, STEP);
        farthest = f64::max(farthest, (body.now().place.y() - stood.y()).abs());
    }
    assert!(farthest > 10.0, "he went {farthest} px to the side");
    assert!(
        body.now().place.distance_to(stood) < 0.01,
        "{:?}",
        body.now().place
    );
}

#[test]
fn he_goes_round_what_shuts_his_lane_and_turns_back_where_the_sidewalk_is_shut() {
    for is_whole in [false, true] {
        let mut street = Street::new();
        let mut body = street.walker(200.0, true);
        let lattice = street.map.lattice().clone();
        let start = body.now().place;
        let before = Vec2::new(start.x() + 96.0, start.y());
        let first = lattice.grid().tile_at(before);
        let rows = if is_whole {
            lattice.across().sidewalk_lanes().len() as i32 / 2
        } else {
            1
        };
        let shut: Vec<Cell> = (0..rows).map(|row| first + Cell::new(0, row)).collect();
        street
            .today
            .obstruct_tiles(BodyOwner::Garbage(0), &shut, false);
        let mut has_come_by = false;
        for _ in 0..120 {
            street.goes_for(&mut body, STEP);
            let tile = lattice.grid().tile_at(body.now().place);
            assert!(!shut.contains(&tile), "he stands in it at {tile:?}");
            has_come_by |= tile.x > first.x;
        }
        assert_eq!(has_come_by, !is_whole);
        assert_eq!(body.now().heading == Vec2::LEFT, is_whole);
    }
}

/// Off the picture he goes on by a plan; whatever is said to him ends it, or he walks on as if it had not been said.
#[test]
fn whatever_is_written_to_somebody_on_a_plan_ends_it() {
    type Write = fn(&mut Body, &mut Streets<'_>);
    let writes: [(&str, Write); 5] = [
        ("pushed", |body, streets| {
            body.be_pushed(streets, Vec2::new(0.0, 2.0))
        }),
        ("steps aside", |body, streets| {
            body.step_aside(streets, Vec2::DOWN, 20.0, 0.5)
        }),
        ("sees a hut", |body, _| {
            body.see_a_hut_ahead(Some((facts::GateId(0), 40.0)))
        }),
        ("set down anew", |body, streets| {
            body.be_placed_anew(streets, 1.0)
        }),
        ("told by the keeper", |body, _| body.end_the_plan()),
    ];
    for (what, write) in writes {
        let mut street = Street::new();
        street.is_seen = false;
        let mut body = street.walker(200.0, true);
        while !body.core.plan.is_laid() {
            street.goes_for(&mut body, STEP);
        }
        street.with(|streets| write(&mut body, streets));
        assert!(!body.core.plan.is_laid(), "{what}");
    }
}

#[test]
fn a_picture_that_begins_anew_begins_at_once() {
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    street.goes_for(&mut body, 0.5);
    assert!(
        body.seen().travelled > 0.0,
        "his first steps count the way he faces"
    );
    street.with(|streets| body.be_given_up(streets));
    assert_eq!(body.seen().travelled, 0.0);
}

#[test]
fn who_is_pushed_stands_there_for_everybody_at_once() {
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    let to = body.now().place + Vec2::new(3.0, 2.0);
    street.with(|streets| body.be_pushed(streets, Vec2::new(3.0, 2.0)));
    assert_eq!(body.now().place, to);
    assert_eq!(body.seen().place, to);
}

#[test]
fn who_is_pushed_against_shut_ground_stays_before_it() {
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    let from = body.now().place;
    let push = Vec2::new(0.0, -street.ways.tile);
    let shut = (from + push) / street.ways.tile;
    street.ways.shut.push(shut.floor().to_cell());
    street.with(|streets| body.be_pushed(streets, push));
    assert_eq!(body.now().place.x(), from.x());
    let taken = from.y() - body.now().place.y();
    assert!((0.0..32.0).contains(&taken), "he was moved by {taken} px");
    let posts = facts::Mover::of(super::super::PUSHED).is_blocked_by(facts::Mover::POSTS);
    assert!(!posts, "the crowd walks between the posts of a precinct");
}

#[test]
fn who_stepped_aside_on_his_way_comes_back_to_his_line() {
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    let line = body.now().place.y();
    street.with(|streets| body.step_aside(streets, Vec2::DOWN, 20.0, 0.5));
    street.goes_for(&mut body, 0.4);
    assert!(body.now().place.y() > line + 5.0);
    street.goes_for(&mut body, 1.5);
    assert_eq!(body.now().place.y(), line);
}

/// He has looked ahead from his tile already, so what is put down before him is met at the tile's edge.
#[test]
fn a_body_put_down_right_before_him_is_never_walked_into_and_between_two_he_turns_each_time() {
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    street.goes_for(&mut body, STEP);
    let grid = street.map.lattice().grid().clone();
    let here = grid.tile_at(body.now().place);
    let across_the_sidewalk =
        |x: i32| -> Vec<Cell> { (0..2).map(|row| Cell::new(x, here.y + row)).collect() };
    let shut = [
        across_the_sidewalk(here.x - 2),
        across_the_sidewalk(here.x + 1),
    ]
    .concat();
    street
        .today
        .obstruct_tiles(BodyOwner::Garbage(0), &shut, false);
    let edge = street.map.lattice().up().px_of(i64::from(here.x) + 1);
    let (mut turns, mut way) = (0, body.now().heading);
    for _ in 0..600 {
        street.goes_for(&mut body, STEP);
        let place = body.now().place;
        assert!(
            !shut.contains(&grid.tile_at(place)),
            "he stands in it at {place:?}"
        );
        assert!(
            place.x() <= edge - 1.0,
            "a px short of it, not at {place:?}"
        );
        turns += u32::from(body.now().heading != way);
        way = body.now().heading;
    }
    assert!(turns > 3, "he turned {turns} times in 20 seconds");
}

#[test]
fn a_body_is_out_of_view_once_its_nose_is() {
    let field = FakeField(Rect::at(Vec2::ZERO, Vec2::ONE * 200.0));
    let is_out = |off: f64| {
        let at = field.center() + Vec2::new(base::tuning::OUT_OF_SIGHT + off, 0.0);
        crate::walkers::is_out_of_view(at, 44.0, &field, &CrowdView::default())
    };
    assert!(!is_out(43.0) && is_out(45.0));
}
