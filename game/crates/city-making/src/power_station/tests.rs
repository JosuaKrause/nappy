use super::*;
use crate::tests::stand_ins::{NothingRefused, OneRegion, bare, sizes_named};
use facts::record::Recorded;
use facts::{CityDraft, CityNow, LessonWalk, RouteTree, TutorialRoute};

fn pair(x: i32, y: i32) -> CellRect {
    CellRect::new(x, y, 2, 1)
}

#[test]
fn industrial_ground_comes_first_then_half_of_it_then_the_nearest() {
    let industrial: CellSet = [Cell::new(4, 4), Cell::new(5, 4), Cell::new(8, 8)]
        .into_iter()
        .collect();
    let ranks = [pair(4, 4), pair(7, 8), pair(6, 7), pair(1, 1)].map(|at| rank(at, &industrial));
    assert_eq!(ranks, [0, 1, 3, 6]);
    let none = CellSet::new();
    assert_eq!(rank(pair(1, 1), &none), rank(pair(6, 6), &none));
    // By rank, by the pool's order where that is alike, and none that is two blocks deep.
    let pool = [
        pair(1, 1),
        CellRect::new(4, 4, 1, 2),
        pair(7, 8),
        pair(8, 8),
        pair(4, 4),
    ];
    assert_eq!(
        in_the_order_tried(&pool, &industrial),
        [pair(4, 4), pair(7, 8), pair(8, 8), pair(1, 1)]
    );
}

#[test]
fn a_door_is_four_blocks_away_and_the_nearer_one_is_tried_first() {
    let lattice = sizes_named("even");
    let mut city = facts::CityDraft::new(&lattice, lattice.ground_rule());
    let doors = |city: &facts::CityDraft, at: CellRect| {
        let found = door_blocks(city.laid(), at);
        found
            .into_iter()
            .map(|(block, _)| block)
            .collect::<Vec<_>>()
    };
    assert_eq!(doors(&city, pair(2, 2)), [Cell::new(3, 2), Cell::new(2, 2)]);
    assert_eq!(
        doors(&city, pair(2, 4)),
        [Cell::new(2, 4)],
        "the other is three away"
    );
    let south = city
        .laid()
        .street_network()
        .beside_block(Cell::new(3, 2), BlockSide::South);
    let key = south.unwrap().key();
    city.mark_street_absent(key);
    assert_eq!(
        doors(&city, pair(2, 2)),
        [Cell::new(2, 2)],
        "its street is gone"
    );
}

#[test]
fn the_door_is_in_the_middle_of_the_blocks_south_side() {
    let lattice = sizes_named("even");
    let lot = lattice.block_rect(Cell::new(2, 2));
    let door = door_rect(Cell::new(2, 2), &lattice);
    assert_eq!(door, CellRect::new(lot.position.x + 4, lot.end().y, 2, 1));
}

/// A candidate whose door turns out to be in her region is taken down whole: every tile, plan, hole, street and purpose is
/// what it was, so that a pair that shares a block with it is still free.
#[test]
fn a_station_that_is_taken_down_leaves_the_city_as_it_was() {
    let (mut city, mut purposes, mut pieces, kept) = bare(&[], &[]);
    let (west, east) = (Cell::new(2, 1), Cell::new(3, 1));
    for (block, purpose) in [
        (west, BlockPurpose::Industrial),
        (east, BlockPurpose::Commercial),
    ] {
        let lot = city.laid().lattice().block_rect(block);
        let mut layout = BlockLayout::new();
        layout.carve_square(CellRect::new(lot.position.x, lot.position.y, 4, 4));
        purposes.insert(block, purpose);
        city.plan_block(block, BlockPlan::of(purpose));
        city.carve_block(block, layout);
        pieces.insert(block, vec![lot]);
    }
    // Her door is what says which region is hers.
    crate::home::place(&mut city, &mut pieces);
    // The stand-in writes the same regions at each candidate, which is not taken back.
    city.record_junction_regions(&[0; 144]);
    let written = |city: &facts::CityDraft| city.laid().to_json().write("", false);
    let before = (written(&city), purposes.clone(), pieces.clone());

    let mut blockers = Blockers {
        city: &mut city,
        purposes: &mut purposes,
        pieces: &mut pieces,
        kept,
    };
    let pool = [pair(2, 1), pair(3, 1)];
    place(&mut blockers, &pool, None, &OneRegion);
    for at in pool {
        assert!(blockers.street_of_a_free_pair(at).is_some(), "{at:?}");
    }
    assert_eq!(purposes, before.1);
    assert_eq!(pieces, before.2);
    assert_eq!(written(&city), before.0);
}

#[test]
fn a_door_in_a_block_of_odd_width_leans_west() {
    let game = base::CitySizes::of_the_game();
    let street = base::StreetSizes::new(64, 64, 2, 2);
    let sizes = base::CitySizes::new(
        Cell::new(9, 8),
        Cell::new(32, 32),
        &street,
        &street,
        2,
        1,
        game.roof_reach(),
    );
    let lattice = base::StreetLattice::new(&sizes, None);
    let lot = lattice.block_rect(Cell::new(2, 2));
    let door = door_rect(Cell::new(2, 2), &lattice);
    assert_eq!(door, CellRect::new(lot.position.x + 3, lot.end().y, 2, 1));
}

/// Her region round her door, and no region anywhere else.
struct NoRegionElsewhere;

impl CityChecks for NoRegionElsewhere {
    fn runs_routes(&self, city: CityNow<'_>) -> RouteTree {
        NothingRefused.runs_routes(city)
    }
    fn lesson_route(&self, city: CityNow<'_>, walk: &LessonWalk) -> Option<TutorialRoute> {
        NothingRefused.lesson_route(city, walk)
    }
    fn assign_regions(&self, city: &mut CityDraft, _: &mut base::Random) {
        let home = city.laid().home_street().a();
        let regions: Vec<i32> = CellRect::new(0, 0, 12, 12)
            .cells()
            .map(|at| {
                if (at - home).abs().x + (at - home).abs().y > 2 {
                    -1
                } else {
                    0
                }
            })
            .collect();
        city.record_junction_regions(&regions);
    }
}

#[test]
fn a_door_on_a_street_with_no_region_is_not_in_hers() {
    let (mut city, mut purposes, mut pieces, kept) = bare(&[], &[]);
    crate::home::place(&mut city, &mut pieces);
    let mut blockers = Blockers {
        city: &mut city,
        purposes: &mut purposes,
        pieces: &mut pieces,
        kept,
    };
    place(&mut blockers, &[pair(2, 1)], None, &NoRegionElsewhere);
    assert_eq!(city.laid().power_station_blocks(), pair(2, 1));
}
