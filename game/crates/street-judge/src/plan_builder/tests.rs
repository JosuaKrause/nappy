//! A route down a street: which way, how far, and past what.

use super::PlanBuilder;
use crate::drawn::{Street, a_street, a_street_with, key};
use base::{Cell, CellRect, Random, StreetId, TileType, Vec2};
use facts::{BodyOwner, CityNow, EventPlan, PlanId, WorldMap};
use ports::{BuildAsk, BuildsPlans, mover_for};
use rows::{EventDef, route_spec::Kind};
use std::rc::Rc;

/// The shortest way somebody who walks along a street takes, and no car at its real size.
fn walker(street: &Street, answers: impl Fn(&Rc<EventDef>) -> bool) -> Rc<EventDef> {
    let rows = street.rows.all().iter().filter(|row| {
        row.route().kind() == Kind::AlongStreet && !row.drives_at_its_real_size() && answers(row)
    });
    let found = rows.min_by_key(|row| row.route().tiles(false));
    Rc::clone(found.expect("somebody who walks"))
}

/// Where the way built from `tile` ends, kept to `within`.
fn end(
    city: CityNow<'_>,
    row: &Rc<EventDef>,
    tile: Cell,
    within: CellRect,
    seed: i64,
) -> Option<Cell> {
    let asked = BuildAsk {
        row: Rc::clone(row),
        tile,
        within,
        passes_todays_bodies: false,
    };
    let plan: EventPlan = PlanBuilder.build(city, &asked, &mut Random::new(seed))?;
    Some(city.world_to_tile(plan.walks()[1]))
}

/// A street far from every edge, with more room to the east.
const MIDDLE: (i32, i32) = (5, 5);

#[test]
fn where_the_whole_way_fits_both_ways_the_lower_half_of_the_coin_turns_him_back() {
    let street = a_street();
    let row = walker(&street, |_| true);
    let tile = street.tile(key(MIDDLE.0, MIDDLE.1), 3, 0);
    let mut turned = [0, 0];
    for seed in 0..40 {
        let back = Random::new(seed).randf() < 0.5;
        let goes = end(street.city(), &row, tile, CellRect::default(), seed).expect("a way");
        assert_eq!(goes.x < tile.x, back, "{seed}");
        turned[usize::from(back)] += 1;
    }
    assert!(turned[0] > 0 && turned[1] > 0);
}

#[test]
fn a_walker_who_set_out_on_a_street_stays_on_it() {
    let tile_of = |street: &Street| street.tile(key(MIDDLE.0, MIDDLE.1), 4, 0);
    let plain = a_street();
    let at = tile_of(&plain);
    let street = a_street_with(|draft| {
        for off in [-2, 2] {
            draft.set_tile(at + Cell::new(off, 0), TileType::QuietSquare);
        }
    });
    let row = walker(&street, |_| true);
    for seed in 0..6 {
        let goes = end(street.city(), &row, at, CellRect::default(), seed).expect("a tile");
        assert_eq!((goes - at).abs(), Cell::new(1, 0), "{seed}");
    }
}

#[test]
fn no_way_ends_by_the_citys_edge() {
    let street = a_street();
    let row = walker(&street, |_| true);
    let edge = street.map.lattice().cross_streets(true).period() as i32;
    let size = street.map.size_in_tiles();
    // Two tiles are left him each way, so he goes somewhere wherever the edge lets a way end.
    let down = |from: i32| {
        let within = CellRect::new(0, from - 2, 1, 5);
        let goes = end(street.city(), &row, Cell::new(0, from), within, 1);
        goes.map(|goes| (goes.y - from).abs())
    };
    assert_eq!(down(2), None);
    assert_eq!(down(edge * 3 + 6), Some(2));
    assert_eq!(down(size.y - 3), None);
    let across = |from: i32| {
        let within = CellRect::new(from - 2, 0, 5, 1);
        end(street.city(), &row, Cell::new(from, 0), within, 1)
    };
    assert_eq!(across(2), None);
    assert_eq!(across(size.x - 3), None);
}

#[test]
fn todays_bodies_stop_a_way_unless_the_asker_passes_them() {
    let street = a_street();
    let row = walker(&street, |row| {
        mover_for(row).is_blocked_by(facts::Mover::BODIES)
    });
    let tile = street.tile(key(MIDDLE.0, MIDDLE.1), 4, 0);
    let mut today = street.today.clone();
    let taken = [tile + Cell::new(-2, 0), tile + Cell::new(2, 0)];
    today.obstruct_tiles(BodyOwner::Plan(PlanId(1)), &taken, false);
    let city = CityNow {
        map: &street.map,
        today: &today,
    };
    let length = |passes: bool| {
        let asked = BuildAsk {
            row: Rc::clone(&row),
            tile,
            within: CellRect::default(),
            passes_todays_bodies: passes,
        };
        let plan = PlanBuilder
            .build(city, &asked, &mut Random::new(3))
            .expect("a way");
        (city.world_to_tile(plan.walks()[1]) - tile).abs().x
    };
    assert_eq!(length(false), 1);
    assert!(length(true) > 1);
}

#[test]
fn a_parked_vehicle_lies_along_its_street_and_a_way_has_no_room_within_a_block_of_the_edge() {
    let street = a_street();
    let van = street.row("delivery_van");
    let asked = BuildAsk {
        row: Rc::clone(&van),
        tile: Cell::new(1, street.tile(key(3, 3), 0, 0).y + 10),
        within: CellRect::default(),
        passes_todays_bodies: false,
    };
    let plan = PlanBuilder
        .build(street.city(), &asked, &mut Random::new(1))
        .expect("a van");
    assert_eq!(plan.faces().x(), 0.0, "{:?}", plan.faces());
    let size = street.map.size_in_tiles();
    let middle = size.y / 2;
    let room =
        |x: i32| PlanBuilder.room_along(street.city(), Cell::new(x, middle), Cell::new(1, 0));
    assert_eq!(room(size.x - 4), 0);
    assert!(room(size.x / 2) > 0);
}

#[test]
fn a_car_drives_the_middle_of_its_lane() {
    let street = a_street();
    let row = street
        .rows
        .all()
        .iter()
        .find(|row| row.drives_at_its_real_size() && row.route().kind() == Kind::AlongStreet)
        .expect("a car that drives");
    let lane = street.map.lattice().across().road_lanes()[0] as i32;
    let tile = street.tile(key(MIDDLE.0, MIDDLE.1), 3, lane);
    let asked = BuildAsk {
        row: Rc::clone(row),
        tile,
        within: CellRect::default(),
        passes_todays_bodies: false,
    };
    let plan = PlanBuilder
        .build(street.city(), &asked, &mut Random::new(1))
        .expect("a way");
    let middle = street.city().tile_to_world(tile).y;
    assert!(
        plan.walks().iter().all(|at| at.y == middle),
        "{:?} {middle}",
        plan.walks()
    );
}

#[test]
fn a_man_who_sets_out_by_the_citys_edge_takes_no_way_that_ends_there() {
    let street = a_street();
    let row = walker(&street, |_| true);
    let edge = street.map.lattice().cross_streets(false).period() as i32;
    let y = street.tile(key(MIDDLE.0, MIDDLE.1), 0, 0).y;
    let kept_to = |x: i32| CellRect::new(x, y, 5, 1);
    // Past the street along the edge, so that he walks along this one and not up that one.
    let beside = street.map.lattice().up().width() as i32 + 1;
    assert!(beside + 5 < edge);
    let none = end(
        street.city(),
        &row,
        Cell::new(beside, y),
        kept_to(beside),
        1,
    );
    assert_eq!(none, None);
    let further_in = Cell::new(edge + beside, y);
    let way = end(street.city(), &row, further_in, kept_to(edge + beside), 1);
    assert!(way.is_some());
}

/// The street from junction (5, 5) that runs up the screen or across it, and the tile `along` it on its first row of
/// sidewalk, a number below nothing counted back from its far end.
fn along_a_street(street: &Street, runs_up: bool, along: i32) -> Cell {
    let of = StreetId {
        junction: Cell::new(MIDDLE.0, MIDDLE.1),
        runs_up,
    };
    let run = street.map.street_network().by_key(of).expect("a street");
    let size = run.tile_rect().size;
    let length = if runs_up { size.y } else { size.x };
    let along = if along < 0 { length + along } else { along };
    if runs_up {
        street.tile(of, 0, along)
    } else {
        street.tile(of, along, 0)
    }
}

#[test]
fn a_stalls_front_looks_to_the_nearer_junction() {
    let street = a_street();
    let faces = |runs_up, along| {
        let tile = along_a_street(&street, runs_up, along);
        street.plan("market_stall", tile).faces()
    };
    assert_eq!(faces(true, 0), Vec2::UP);
    assert_eq!(faces(true, -2), Vec2::DOWN);
    assert_eq!(faces(false, 1), Vec2::LEFT);
    assert_eq!(faces(false, -2), Vec2::RIGHT);
}

#[test]
fn a_beat_is_as_long_as_the_side_of_the_block_its_street_runs_along() {
    let street = a_street();
    let block = street.map.lattice().block_size();
    assert_ne!(block.x, block.y, "the case this asks about");
    for runs_up in [true, false] {
        let tile = along_a_street(&street, runs_up, 3);
        for id in ["homeless_yeller", "chatting_mother"] {
            let plan = street.plan(id, tile);
            let [from, to] = [0, 1].map(|end| street.city().world_to_tile(plan.walks()[end]));
            let side = if runs_up {
                Cell::new(0, block.y)
            } else {
                Cell::new(block.x, 0)
            };
            assert_eq!((to - from).abs(), side, "{id}");
        }
    }
}

#[test]
fn a_way_keeps_one_period_of_the_streets_it_crosses_from_the_citys_wall() {
    let street = a_street();
    let lattice = street.map.lattice();
    let period = |runs_up| lattice.cross_streets(runs_up).period() as i32;
    let (across, up) = (period(true), period(false));
    assert_ne!(across, up, "the case this asks about");
    let size = street.map.size_in_tiles();
    let room = |x, y, way| PlanBuilder.room_along(street.city(), Cell::new(x, y), way) as i32;
    assert_eq!(room(10, 10, Cell::new(0, 1)), size.y - 1 - 10 - across);
    assert_eq!(room(100, 100, Cell::new(0, -1)), 100 - across);
    assert_eq!(room(10, 10, Cell::new(1, 0)), size.x - 1 - 10 - up);
    assert_eq!(room(100, 100, Cell::new(-1, 0)), 100 - up);
}
