use super::*;
use crate::testing::{Ground, JUNCTION};

#[test]
fn her_way_runs_ten_tiles_down_the_middle_of_her_sidewalk() {
    let ground = Ground::new();
    let at = ground.at(ground.tile(0, 1, 0));
    let way = HerWay::straight_on(ground.now(), at, Vec2::RIGHT);
    assert_eq!(way.start(), Vec2::new(at.x(), ground.walk(0, 1).y()));
    assert_eq!(way.length(), 320.0);
    assert_eq!(way.direction(), Vec2::RIGHT);
}

#[test]
fn her_way_ends_where_the_street_shuts() {
    let mut ground = Ground::new();
    let ahead = [ground.tile(0, 4, 0), ground.tile(0, 4, 1)];
    ground.close(&ahead);
    let way = HerWay::straight_on(ground.now(), ground.walk(0, 1), Vec2::RIGHT);
    assert!(
        way.length() > 0.0 && way.length() < 3.0 * 32.0 + 32.0,
        "{}",
        way.length()
    );
}

#[test]
fn a_thing_farther_than_the_way_is_not_covered() {
    let ground = Ground::new();
    let way = HerWay::straight_on(ground.now(), ground.walk(0, 1), Vec2::RIGHT);
    assert!(way.covers(ground.walk(0, 5)));
    assert!(!way.covers(ground.walk(0, 14)));
    assert!(
        way.covers(way.start() + Vec2::new(330.0, 0.0)),
        "a tile past its end still counts"
    );
}

#[test]
fn a_way_begun_in_a_junction_comes_to_its_first_sidewalk_past_the_box() {
    let ground = Ground::new();
    let box_at = ground.lattice.box_rect(JUNCTION);
    let at = ground.walk(0, 0) - Vec2::new(64.0, 0.0);
    assert!(box_at.has_cell(ground.now().world_to_tile(at)));
    let way = HerWay::straight_on(ground.now(), at, Vec2::RIGHT);
    let first = way.first_sidewalk(ground.now()).expect("past the box");
    assert!(ground.band(0).has_cell(ground.now().world_to_tile(first)));
    let off_the_middle = Vec2::new(at.x(), ground.at(ground.tile(0, 0, 1)).y());
    let way = HerWay::straight_on(ground.now(), off_the_middle, Vec2::RIGHT);
    assert_eq!(
        way.start().y(),
        ground.walk(0, 0).y(),
        "in the box it lies on the sidewalk past it"
    );
}

#[test]
fn the_heading_is_taken_along_its_larger_part() {
    assert_eq!(axis_of(Vec2::new(0.8, 0.6)), Vec2::RIGHT);
    assert_eq!(axis_of(Vec2::new(-0.3, -0.9)), Vec2::UP);
    assert_eq!(axis_of(Vec2::ZERO), Vec2::DOWN);
}

#[test]
fn on_a_route_it_ends_where_the_route_turns() {
    let mut ground = Ground::new();
    ground.lay_route(true, false);
    let route = ground.route.clone().expect("laid");
    let at = ground.walk(0, 0);
    let straight = HerWay::straight_on(ground.now(), at, Vec2::LEFT);
    let cut = straight.as_far_as_on(&route, ground.now());
    assert!(
        cut.length() < straight.length(),
        "west of the box is no route"
    );
    let off = HerWay::straight_on(
        ground.now(),
        ground.walk(1, 2) + Vec2::new(0.0, 4000.0),
        Vec2::LEFT,
    );
    assert_eq!(
        off.as_far_as_on(&route, ground.now()),
        off,
        "off the route it is whole"
    );
}

#[test]
fn it_says_where_a_point_is_along_it_and_which_axis_its_street_runs() {
    let ground = Ground::new();
    let start = ground.walk(0, 1);
    let way = HerWay::straight_on(ground.now(), start, Vec2::RIGHT);
    let off = start + Vec2::new(50.0, 30.0);
    assert_eq!(way.nearest_to(off), start + Vec2::new(50.0, 0.0));
    assert_eq!(way.distance_to(off), 30.0);
    assert_eq!(way.street_runs(), base::Cell::new(1, 0));
    let down = HerWay::straight_on(ground.now(), start, Vec2::DOWN);
    assert_eq!(down.street_runs(), base::Cell::new(0, 1));
    let back = HerWay::straight_on(ground.now(), start, Vec2::LEFT);
    assert_eq!(back.street_runs(), base::Cell::new(1, 0));
    let up = HerWay::straight_on(ground.now(), start, Vec2::UP);
    assert_eq!(up.street_runs(), base::Cell::new(0, 1));
}
