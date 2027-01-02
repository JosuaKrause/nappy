//! Where the guard of a mark may stand: near enough to notice whoever reads it, never so near that she reads it within his
//! reach.

use super::*;
use crate::testing::{Stage, town};
use base::{Cell, CellRect, TileType};
use facts::WorldMap;

/// How far along each place lies from the mark, for a way on that ends `end` px from it and he is wanted `wanted` px on.
fn stands(wanted: f64, end: f64) -> Vec<f64> {
    let robber = Stage::on(town()).rows.mark_guard();
    let at = Vec2::new(16.0, 320.0);
    let axis = Vec2::DOWN;
    let way = WayOn { axis, wanted, end };
    let places = way.places(at, &robber, MARK_GUARD_WITHIN);
    places.iter().map(|&place| (place - at).dot(axis)).collect()
}

/// What the distance is for: she reads the mark well within his notice.
#[test]
fn whoever_reads_a_mark_does_it_within_the_notice_of_its_guard() {
    let robber = Stage::on(town()).rows.mark_guard();
    assert!(MARK_GUARD_WITHIN + REACH < robber.notice_within());
    assert!(MARK_GUARD_WITHIN > nearest_to_the_mark(&robber));
}

#[test]
fn he_stands_where_he_is_wanted_but_no_farther_than_he_comes_from() {
    assert_eq!(
        stands(MARK_GUARD_WITHIN - 20.0, 400.0)[0],
        MARK_GUARD_WITHIN - 20.0
    );
    assert_eq!(
        stands(MARK_GUARD_WITHIN + 20.0, 400.0)[0],
        MARK_GUARD_WITHIN
    );
    // The way on ends before that.
    assert_eq!(stands(120.0, 120.0)[0], 120.0);
}

/// Where his ground is refused he goes on as far as he still comes from, then back, and only then past it.
#[test]
fn refused_he_stands_where_he_still_comes_before_he_stands_farther_off() {
    let along = stands(MARK_GUARD_WITHIN - 20.0, 400.0);
    assert!(along[1] > along[0] && along[1] <= MARK_GUARD_WITHIN);
    let first_past = along.iter().position(|&far| far > MARK_GUARD_WITHIN + 0.01);
    let (near_enough, past) = along.split_at(first_past.expect("the way goes on"));
    let robber = Stage::on(town()).rows.mark_guard();
    let nearest = near_enough.iter().copied().fold(f64::INFINITY, f64::min);
    assert!(nearest - nearest_to_the_mark(&robber) < 8.0);
    assert!(past.is_sorted() && past.iter().all(|&far| far <= 400.01));
}

/// Never so near that she reads it within his catch, whatever is refused.
#[test]
fn he_never_stands_within_his_catch_of_who_reads_the_mark() {
    let robber = Stage::on(town()).rows.mark_guard();
    let catch = nearest_to_the_mark(&robber);
    for (wanted, end) in [(20.0, 400.0), (20.0, 30.0), (200.0, 400.0)] {
        let along = stands(wanted, end);
        assert!(!along.is_empty());
        assert!(
            along.iter().all(|&far| far >= catch - 0.01),
            "{wanted} {end}"
        );
    }
}

/// Whoever waits by a mark stands clear of where she steps out of her door, by more than he keeps from the door.
#[test]
fn at_dawn_he_stands_clear_of_where_she_steps_out() {
    let mark = Vec2::new(1008.0, 912.0);
    let his = mark + Vec2::DOWN * MARK_GUARD_WITHIN;
    let stands = |home: Option<base::CellRect>| {
        let mut stage = crate::tasks::walk_tests::two_alleys_with(|draft| {
            if let Some(home) = home {
                draft.lay_home(home);
            }
        });
        let city = CityNow {
            map: &stage.city.map,
            today: &stage.city.today,
        };
        let marks = facts::ChalkMarks::of(city);
        let guard = stage.lend(|around, _| {
            set_over_the_mark(&marks, mark, ClearOf::TheDoor, MARK_GUARD_WITHIN, around)
        });
        guard.map(|id| stage.events.live.get(id).expect("he stands").place)
    };
    assert_eq!(stands(None), Some(his));
    // The notch of her door 233 px below him, within her clearance and beyond his notice of the doorstep.
    let notch = base::CellRect::new(27, 37, 1, 1);
    assert_ne!(stands(Some(notch)), Some(his));
}

/// What is handed on as he is put down: the way an unplanned one of his row faces there.
#[test]
fn he_is_put_down_facing_as_one_of_his_row_stands_there() {
    let mut stage = crate::tasks::walk_tests::two_alleys();
    let city = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let marks = facts::ChalkMarks::of(city);
    let mark = facts::WorldMap::tile_to_world(&stage.city, marks.tiles()[0]);
    stage.lend(|around, _| {
        set_over_the_mark(&marks, mark, ClearOf::TheDoor, MARK_GUARD_WITHIN, around)
    });
    let (_, spawn) = &stage.events.spawned[0];
    let city = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let faces = facts::unplanned_heading(&city, &spawn.row, spawn.at);
    assert_eq!(spawn.facing, faces);
    assert_ne!(faces, Vec2::ZERO);
}

/// Two alleys that lead through a whole block, an alley of eight tiles and a courtyard of four by four past a passage of
/// four. The mark of the alley of a whole block, the short one's and the passage's, each one tile in.
fn long_short_and_a_courtyard() -> (Stage, [Cell; 3]) {
    let lattice = crate::testing::lattice();
    let tiles = |count: i64| i32::try_from(count).expect("tiles");
    let corner = Cell::new(
        crate::testing::up_start(&lattice, 3) + tiles(lattice.up().width()),
        crate::testing::across_start(&lattice, 1) + tiles(lattice.across().width()),
    );
    let short = CellRect::at(corner + Cell::new(1, 0), Cell::new(1, 8));
    let passage = CellRect::at(corner + Cell::new(5, 0), Cell::new(1, 4));
    let court = CellRect::at(corner + Cell::new(4, 4), Cell::new(4, 4));
    let stage = crate::tasks::walk_tests::two_alleys_with(|draft| {
        draft.fill_rect(short, TileType::Alley);
        draft.add_alley(short);
        draft.fill_rect(passage, TileType::Alley);
        draft.fill_rect(court, TileType::Courtyard);
        draft.add_courtyard(court);
    });
    let long = stage.city.map.alley_lots()[0];
    let marks = [long, short, passage].map(|lot| lot.position + Cell::DOWN);
    (stage, marks)
}

/// In an alley short enough he stands two thirds along it; in a longer one, and in a courtyard whose inner end is farther
/// off, as near as he comes from. The log tells them apart.
#[test]
fn a_longer_alley_and_a_deep_courtyard_have_him_as_near_as_he_comes_from() {
    let (stage, [long, short, court]) = long_short_and_a_courtyard();
    let city = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let marks = facts::ChalkMarks::of(city);
    let robber = stage.rows.mark_guard();
    let stands = |tile: Cell| {
        let mark = city.tile_to_world(tile);
        let places =
            places(city, &marks, mark, &robber, MARK_GUARD_WITHIN).expect("a mark's alley");
        let first = places.best_first[0];
        assert_eq!(spot(city, &marks, mark, &robber, MARK_GUARD_WITHIN), first);
        (places.kind, first, first.distance_to(mark))
    };
    let (kind, _, far) = stands(long);
    assert_eq!(
        (kind, far),
        ("near enough, in the alley", MARK_GUARD_WITHIN)
    );
    let (kind, first, far) = stands(short);
    let edges = alley::edges_of_a_through_alley(city, city.tile_to_world(short)).expect("an alley");
    let length = edges.near.distance_to(edges.far);
    let tile = f64::from(tuning::TILE_SIZE as i32);
    // As far again as the mark stands in from its mouth tile.
    let two_thirds = length * THROUGH_THE_ALLEY + tile;
    assert_eq!(kind, "two-thirds in");
    assert!((first.distance_to(edges.near) - two_thirds).abs() < 0.01 && far < MARK_GUARD_WITHIN);
    let (kind, first, far) = stands(court);
    assert_eq!(kind, "near enough, in the courtyard");
    assert!((far - MARK_GUARD_WITHIN).abs() < 0.01);
    assert_eq!(city.tile_at(city.world_to_tile(first)), TileType::Courtyard);
    // In no alley there is nowhere for him.
    let door = city.map.doorstep_world_position();
    assert_eq!(
        spot(city, &marks, door, &robber, MARK_GUARD_WITHIN),
        Vec2::INF
    );
}
