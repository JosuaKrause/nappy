//! The way of a thing down the lane, on the drawn street: what its vehicle cannot drive is laid from farther back.

use super::*;
use crate::sent_to_her::testing::{StraightOn, Street, at, crossroads};
use ports::{LaysLegs, MayGoOn};
use std::cell::RefCell;

/// Legs whose vehicle can only drive a way that starts at or behind `limit`: the arc of its corner needs the room.
struct NeedsRoom {
    limit: f64,
}

impl LaysLegs for NeedsRoom {
    fn next_leg(&self, _: WhatStands<'_>, _: &dyn MayGoOn, asked: &LegAsk) -> Vec<Vec2> {
        vec![asked.at, asked.at + asked.heading * 200.0]
    }
    fn leg_out_by(
        &self,
        on: WhatStands<'_>,
        may: &dyn MayGoOn,
        asked: &LegAsk,
        _: Vec2,
    ) -> Vec<Vec2> {
        self.next_leg(on, may, asked)
    }
    fn driven(&self, _: WhatStands<'_>, _: &Rc<EventDef>, path: &[Vec2]) -> Vec<Vec2> {
        let fits = path.first().is_some_and(|first| first.x() <= self.limit);
        if fits { path.to_vec() } else { Vec::new() }
    }
}

#[test]
fn where_the_arc_does_not_fit_it_sets_off_up_to_two_tiles_farther_back() {
    let mut street = Street::new();
    let row = street.row("military_convoy").as_sent_ahead();
    assert!(row.is_warned_in_its_lane());
    let (place, her) = (at(Cell::new(20, 3)), at(Cell::new(30, 2)));
    let laid = |limit: f64, street: &mut Street| {
        let legs = NeedsRoom { limit };
        let ways = ClearWays::default();
        let mut around = street.around();
        around.legs = &legs;
        let by_road = ByRoad {
            row: &row,
            clear: ways.among_all(),
            around: &around,
        };
        let asked = &mut Asked::default();
        by_road
            .leg(place, her, Vec2::RIGHT, her, asked)
            .first()
            .copied()
    };
    for back in 0..=2 {
        let room = Vec2::new(f64::from(back) * TILE, 0.0);
        let found = laid(place.x() - room.x(), &mut street);
        assert_eq!(found, Some(place - room), "{back}");
    }
    assert_eq!(laid(place.x() - 3.0 * TILE, &mut street), None);
}

/// Legs that turn off toward her side of their street where the asker is by the top of the map, and go straight on
/// otherwise, written down as they are asked.
#[derive(Default)]
struct Written {
    next: RefCell<Vec<Vec2>>,
    out: RefCell<u32>,
    driven: RefCell<u32>,
}

impl LaysLegs for Written {
    fn next_leg(&self, _: WhatStands<'_>, _: &dyn MayGoOn, asked: &LegAsk) -> Vec<Vec2> {
        self.next.borrow_mut().push(asked.at);
        let on = asked.at + asked.heading * 200.0;
        if asked.at.y() < 100.0 {
            vec![asked.at, on + Vec2::new(0.0, asked.her.y())]
        } else {
            vec![asked.at, on]
        }
    }
    fn leg_out_by(
        &self,
        _: WhatStands<'_>,
        _: &dyn MayGoOn,
        asked: &LegAsk,
        out: Vec2,
    ) -> Vec<Vec2> {
        *self.out.borrow_mut() += 1;
        vec![asked.at, asked.at + out]
    }
    fn driven(&self, _: WhatStands<'_>, _: &Rc<EventDef>, path: &[Vec2]) -> Vec<Vec2> {
        *self.driven.borrow_mut() += 1;
        path.to_vec()
    }
}

#[test]
fn what_does_not_turn_on_where_she_stands_is_asked_of_the_legs_once() {
    let mut street = Street::new();
    let row = street.row("military_convoy").as_sent_ahead();
    let legs = Written::default();
    let ways = ClearWays::default();
    let mut around = street.around();
    around.legs = &legs;
    let by_road = ByRoad {
        row: &row,
        clear: ways.among_all(),
        around: &around,
    };
    let kept = &mut Asked::default();
    let (from, heading) = (Vec2::new(300.0, 300.0), Vec2::RIGHT);
    let straight = vec![from, from + heading * 200.0];
    for her in [1.0, 2.0] {
        let her = Vec2::new(her, 0.0);
        assert_eq!(by_road.next_leg(from, heading, her, kept), straight);
        assert_eq!(by_road.driven(&straight, kept), straight);
        assert_eq!(
            by_road.leg_out_by(from, heading, her, Vec2::UP, kept).len(),
            2
        );
    }
    let asked_once = (
        legs.next.borrow().len(),
        *legs.out.borrow(),
        *legs.driven.borrow(),
    );
    assert_eq!(asked_once, (1, 1, 1));
    // Another way out of the same place, another heading, is another ask.
    by_road.leg_out_by(from, heading, Vec2::ZERO, Vec2::DOWN, kept);
    by_road.next_leg(from, -heading, Vec2::ZERO, kept);
    assert_eq!((legs.next.borrow().len(), *legs.out.borrow()), (2, 2));
    // With her on the other side of the street's middle a corner may turn the other way: asked again, and answered for
    // where she is. On the same side it is the same answer.
    let corner = Vec2::new(300.0, 40.0);
    let ends_at = |her: f64, kept: &mut Asked| {
        let leg = by_road.next_leg(corner, heading, Vec2::new(0.0, her), kept);
        leg.last().map(|end| end.y())
    };
    assert_eq!(ends_at(1.0, kept), Some(41.0));
    assert_eq!(ends_at(2.0, kept), Some(41.0));
    assert_eq!(ends_at(1000.0, kept), Some(1040.0));
    assert_eq!(legs.next.borrow().len(), 4);
}

// On the crossroads: she is in the middle of a block, and a thing comes for her by the road.

/// What comes as `row` with her walking `heading`, its legs shut where `shut` says so.
fn sent(
    street: &mut Street,
    row: &Rc<EventDef>,
    heading: Vec2,
    shut: &dyn Fn(Vec2, Vec2) -> bool,
) -> Vec<Vec2> {
    let legs = StraightOn::but_where(shut);
    let mut around = street.around();
    around.legs = &legs;
    let (her, ways) = (around.her.place, ClearWays::default());
    if row.is_warned_in_its_lane() {
        beside_her(row, her, heading, &ways, &around)
    } else {
        toward_her(row, her, heading, &ways, &around)
    }
}

const OPEN: &dyn Fn(Vec2, Vec2) -> bool = &|_, _| false;

fn convoy(street: &Street) -> Rc<EventDef> {
    street.row("military_convoy").as_sent_ahead()
}

/// How far `place` is out of her picture along `way`, nothing where it is in it.
fn out_of_her_picture(street: &Street, place: Vec2, way: Vec2) -> f64 {
    let picture = street.view.picture;
    let edge = picture.center() + picture.size * 0.5 * way.dot(Vec2::ONE);
    (place - edge).dot(way)
}

/// The way of the first piece of a route.
fn first_way(path: &[Vec2]) -> Vec2 {
    (path[1] - path[0]).normalized()
}

#[test]
fn what_comes_by_the_road_comes_from_ahead_of_her_out_of_her_picture_and_past_her() {
    for (runs_up, heading) in [
        (false, Vec2::RIGHT),
        (false, Vec2::LEFT),
        (true, Vec2::DOWN),
        (true, Vec2::UP),
    ] {
        let mut street = crossroads(runs_up);
        let (her, lattice) = (street.her.place, street.ground.map.lattice().clone());
        for row in [convoy(&street), street.row("police_patrol").as_sent_ahead()] {
            let path = sent(&mut street, &row, heading, OPEN);
            assert!(path.len() >= 2, "{} {heading:?}", row.id());
            assert!(out_of_her_picture(&street, path[0], heading) > 0.0);
            assert_eq!(first_way(&path), -heading, "toward her");
            let end = *path.last().expect("an end");
            assert!((end - her).dot(heading) < 0.0, "{end:?} past her");
            if !row.is_warned_in_its_lane() {
                let (came, went) = ((path[0] - her).dot(heading), (her - end).dot(heading));
                assert!(
                    (came - went).abs() < 1.0,
                    "as far past her as it came to her"
                );
            }
            // In the lane of those who drive so, on her own street.
            let section = lattice.streets(runs_up);
            let way = -heading.dot(Vec2::ONE);
            let lane = CrowdLanes::lane_center(section, 1, CrowdLanes::road_lane(section, way));
            let across = if runs_up { path[0].x() } else { path[0].y() };
            assert_eq!(across, lane);
        }
    }
}

#[test]
fn a_patrol_that_could_not_go_on_past_her_is_not_sent() {
    let mut street = crossroads(false);
    let her = street.her.place;
    let patrol = street.row("police_patrol").as_sent_ahead();
    let shut = |at: Vec2, _: Vec2| at.x() < her.x();
    assert!(sent(&mut street, &patrol, Vec2::RIGHT, &shut).is_empty());
    // Nor to one who is off the sidewalk, or crosses the road.
    assert!(sent(&mut street, &patrol, Vec2::DOWN, OPEN).is_empty());
    let on_the_road = Vec2::new(her.x(), her.y() + 100.0);
    street.stand_her_at(on_the_road);
    assert!(sent(&mut street, &patrol, Vec2::RIGHT, OPEN).is_empty());
}

/// From where to where the road of her own street is, across it.
fn road_of_her_street(street: &Street, runs_up: bool) -> std::ops::Range<f64> {
    let section = street.ground.map.lattice().streets(runs_up);
    let from = section.start_px(1) + section.sidewalk_px();
    from..from + section.road_px()
}

/// Where her own street has no way for it, it comes down the next street that crosses hers and turns the corner toward her,
/// if that box is in her view.
#[test]
fn with_no_room_in_her_street_it_comes_round_the_next_corner_toward_her() {
    for (runs_up, side, heading, is_seen) in [
        (false, 1.0, Vec2::RIGHT, true),
        (false, 0.0, Vec2::RIGHT, true),
        (true, 1.0, Vec2::DOWN, false),
    ] {
        let mut street = crossroads(runs_up);
        if side < 1.0 {
            // On the lower sidewalk: the corner is turned the other way round.
            let lower = street.her.place + Vec2::new(0.0, 200.0);
            street.stand_her_at(lower);
        }
        let her = street.her.place;
        let row = convoy(&street);
        let road = road_of_her_street(&street, runs_up);
        let across = |at: Vec2| if runs_up { at.x() } else { at.y() };
        let beside = |at: Vec2, going: Vec2| going == -heading && road.contains(&across(at));
        let path = sent(&mut street, &row, heading, &beside);
        assert_eq!(!path.is_empty(), is_seen, "{heading:?}");
        if !is_seen {
            continue;
        }
        assert_eq!(
            first_way(&path).dot(heading),
            0.0,
            "down the crossing street"
        );
        assert!(path[0].x() > her.x() + 160.0);
        assert!((path[0].y() - her.y()).abs() > tuning::VIEW_HALF_EXTENT.y());
        let end = path[path.len() - 1];
        assert!(end.x() < path[0].x(), "it turns toward her: {path:?}");
    }
}

#[test]
fn one_who_stands_in_a_junction_is_met_down_the_street_she_walks_along() {
    let mut street = crossroads(false);
    let lattice = street.ground.map.lattice().clone();
    let corner = Vec2::new(
        lattice.up().start_px(1) + 20.0,
        lattice.across().end_px(1) - 20.0,
    );
    street.stand_her_at(corner);
    let row = convoy(&street);
    for heading in [Vec2::RIGHT, Vec2::DOWN] {
        let path = sent(&mut street, &row, heading, OPEN);
        assert_eq!(first_way(&path), -heading);
    }
}

/// Its badge is never followed by nothing: wherever she runs while it is up, it has a way from there.
#[test]
fn no_badge_goes_up_for_a_thing_that_would_have_no_way_once_she_has_run_on() {
    let row = convoy(&crossroads(true));
    let she_runs = tuning::RUN_SPEED * row.warned_for();
    for (shut_from, comes) in [(she_runs * 0.95, false), (she_runs * 3.0, true)] {
        // In a street whose next box is too far off to be another way.
        let mut street = crossroads(true);
        let her = street.her.place;
        let shut = |at: Vec2, _: Vec2| at.y() - her.y() >= shut_from;
        let path = sent(&mut street, &row, Vec2::DOWN, &shut);
        assert_eq!(!path.is_empty(), comes, "shut from {shut_from} px on");
    }
}

/// Nor where something would stand at its start by then: for one that comes down the crossing street, where it sets off
/// moves up and down with her too.
#[test]
fn no_badge_goes_up_for_a_thing_whose_start_would_be_taken_once_she_has_walked_on() {
    let row = convoy(&crossroads(false));
    let round_the_corner = |away: Option<f64>| {
        let mut street = crossroads(false);
        let road = road_of_her_street(&street, false);
        let shut = |at: Vec2, going: Vec2| going == Vec2::LEFT && road.contains(&at.y());
        let path = sent(&mut street, &row, Vec2::RIGHT, &shut);
        let Some(away) = away else {
            return path;
        };
        street.plan("dog_walker", path[0] - first_way(&path) * away);
        sent(&mut street, &row, Vec2::RIGHT, &shut)
    };
    let other_way = |path: &[Vec2]| path.is_empty() || first_way(path) != Vec2::DOWN;
    assert_eq!(first_way(&round_the_corner(None)), Vec2::DOWN);
    assert!(other_way(&round_the_corner(Some(300.0))), "taken by then");
    let far = tuning::RUN_SPEED * row.warned_for() * 3.0;
    assert!(
        !other_way(&round_the_corner(Some(far))),
        "she never gets there"
    );
}

#[test]
fn its_way_through_the_box_she_walked_into_is_laid_from_before_the_box() {
    let mut street = crossroads(false);
    let (her, row) = (street.her.place, convoy(&street));
    let box_behind = street.ground.map.lattice().up().end_px(1);
    let legs = StraightOn::but_where(OPEN);
    let ways = ClearWays::default();
    let mut around = street.around();
    around.legs = &legs;
    beside_her(&row, her, Vec2::RIGHT, &ways, &around);
    let asked = legs.asked.borrow();
    let nearest = asked
        .iter()
        .map(|(at, _)| at.x())
        .fold(f64::INFINITY, f64::min);
    let from_the_ends = asked.iter().filter(|(at, _)| at.x() > box_behind).count();
    assert!(from_the_ends > 0);
    // Only where a way ends, 200 px on, is anything asked within it.
    assert!(
        nearest >= box_behind + 1.0 - 200.0,
        "{nearest} in {box_behind}"
    );
}

#[test]
fn one_whose_place_is_past_her_has_no_way_to_her() {
    let mut street = crossroads(false);
    let (her, row) = (street.her.place, convoy(&street));
    let legs = StraightOn::but_where(OPEN);
    let ways = ClearWays::default();
    let mut around = street.around();
    around.legs = &legs;
    let clear = ways.among_all();
    let by_road = ByRoad {
        row: &row,
        clear,
        around: &around,
    };
    let lane = Vec2::new(0.0, 60.0);
    for (ahead, comes) in [(400.0, true), (-8.0, false)] {
        let place = her + lane + Vec2::RIGHT * ahead;
        let leg = by_road.leg(place, her, Vec2::LEFT, her, &mut Asked::default());
        assert_eq!(!leg.is_empty(), comes, "{ahead}");
    }
}

/// The street it comes down is tried from both its ends.
#[test]
fn with_one_end_of_the_crossing_street_shut_it_comes_from_the_other() {
    let mut street = crossroads(false);
    let (her, row) = (street.her.place, convoy(&street));
    let road = road_of_her_street(&street, false);
    for (shut_end, comes) in [(Vec2::UP, Vec2::UP), (Vec2::DOWN, Vec2::DOWN)] {
        // One that comes from the top is asked for just above the box, one from below just under it.
        let shut = |at: Vec2, going: Vec2| {
            going == Vec2::LEFT
                && (road.contains(&at.y()) || (at.y() < road.start) == (shut_end == Vec2::UP))
        };
        let path = sent(&mut street, &row, Vec2::RIGHT, &shut);
        assert_eq!(first_way(&path), comes);
        assert!((path[0] - her).dot(comes) < 0.0, "from its end");
    }
}
