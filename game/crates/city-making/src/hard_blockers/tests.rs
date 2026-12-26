use super::*;
use crate::tests::stand_ins::{a_tree_on, sizes_named};

/// A city of nothing but streets and homes, and what is kept of it.
fn bare(witness: &[StreetId], calm: &[Cell]) -> (CityDraft, Purposes, Pieces, Kept) {
    let lattice = sizes_named("even");
    let mut city = CityDraft::new(&lattice, lattice.ground_rule());
    crate::street_layout::lay(&mut city);
    let mut purposes = Purposes::new();
    let mut pieces = Pieces::new();
    for block in CellRect::new(0, 0, 11, 11).cells() {
        purposes.insert(block, BlockPurpose::Residential);
        city.plan_block(block, BlockPlan::of(BlockPurpose::Residential));
        city.carve_block(block, BlockLayout::new());
        pieces.insert(block, Vec::new());
    }
    let home = city
        .laid()
        .street_network()
        .beside_block(Cell::new(5, 5), BlockSide::South);
    let kept = Kept {
        home: *home.unwrap(),
        areas: Vec::new(),
        witness: a_tree_on(city.so_far(), witness),
        calm: calm.iter().copied().collect(),
    };
    (city, purposes, pieces, kept)
}

fn street(x: i32, y: i32, runs_up: bool) -> StreetId {
    let junction = Cell::new(x, y);
    StreetId { junction, runs_up }
}

#[test]
fn as_many_dead_ends_are_made_as_are_drawn() {
    for roll in 0..12 {
        let (mut city, mut purposes, mut pieces, kept) = bare(&[], &[]);
        let mut blockers = Blockers {
            city: &mut city,
            purposes: &mut purposes,
            pieces: &mut pieces,
            kept,
        };
        blockers.place_dead_ends(&mut Random::new(roll), None);
        let wanted = Random::new(roll).randi_range(4, 8);
        assert_eq!(
            city.laid().streets_built_over().len() as i64,
            wanted,
            "{roll}"
        );
    }
}

#[test]
fn no_street_that_is_kept_is_a_candidate() {
    let on_the_tree = street(2, 2, false);
    let (mut city, mut purposes, mut pieces, kept) = bare(&[on_the_tree], &[Cell::new(8, 8)]);
    let gone = street(1, 1, true);
    city.mark_street_absent(gone);
    city.lay_main_road(4);
    let home = kept.home.key();
    let blockers = Blockers {
        city: &mut city,
        purposes: &mut purposes,
        pieces: &mut pieces,
        kept,
    };
    let found = blockers.dead_end_candidates(&mut Random::new(1));
    let has = |key: StreetId| found.iter().any(|street| street.key() == key);
    let round_the_calm = [
        street(8, 8, false),
        street(8, 8, true),
        street(8, 9, false),
        street(9, 8, true),
    ];
    for kept in [on_the_tree, gone, home, street(4, 2, true)]
        .iter()
        .chain(&round_the_calm)
    {
        assert!(!has(*kept), "{kept:?}");
    }
    assert!(has(street(2, 3, false)) && has(street(7, 8, true)) && has(street(4, 2, false)));
}

/// Each clause of a free pair, with a pair beside it that keeps it.
#[test]
fn a_pair_is_free_only_where_every_clause_is_kept() {
    let on_the_tree = street(2, 7, true);
    let (mut city, mut purposes, mut pieces, kept) = bare(&[on_the_tree], &[Cell::new(8, 7)]);
    purposes.insert(Cell::new(1, 1), BlockPurpose::Park);
    purposes.insert(Cell::new(1, 3), BlockPurpose::BigBuilding);
    city.record_zone_member(Cell::new(8, 2), Cell::new(8, 1));
    let blockers = Blockers {
        city: &mut city,
        purposes: &mut purposes,
        pieces: &mut pieces,
        kept,
    };
    let is_free = |x: i32, y: i32, across: i32, down: i32| {
        let pair = CellRect::new(x, y, across, down);
        blockers
            .street_of_a_free_pair(pair)
            .map(|street| street.key())
    };
    assert_eq!(is_free(2, 1, 2, 1), Some(street(3, 1, true)));
    assert_eq!(is_free(2, 1, 1, 2), Some(street(2, 2, false)));
    let refused = [
        (9, 1, 2, 1),
        (1, 9, 1, 2),
        (5, 6, 2, 1),
        (1, 1, 2, 1),
        (1, 3, 2, 1),
        (8, 2, 2, 1),
        (1, 7, 2, 1),
        (7, 7, 2, 1),
    ];
    for (x, y, across, down) in refused {
        assert_eq!(is_free(x, y, across, down), None, "{x}, {y}");
    }
}

/// The wall stands at the pinned end, reaches into the street and leaves the junction its crossings but the one that led in.
#[test]
fn a_wall_is_as_deep_as_a_building_needs_on_a_street_that_runs_up() {
    assert_eq!(
        [
            dead_end_wall_tiles(true, 4),
            dead_end_wall_tiles(false, 4),
            dead_end_wall_tiles(false, 1)
        ],
        [2, 4, 2]
    );
    for (key, at_a) in [(street(2, 2, false), true), (street(2, 2, true), false)] {
        let (mut city, mut purposes, mut pieces, kept) = bare(&[], &[]);
        let ground = city
            .laid()
            .street_network()
            .by_key(key)
            .unwrap()
            .tile_rect();
        let mut blockers = Blockers {
            city: &mut city,
            purposes: &mut purposes,
            pieces: &mut pieces,
            kept,
        };
        let pin = PinnedDeadEnd { street: key, at_a };
        blockers.place_dead_ends(&mut Random::new(3), Some(&[pin]));
        let wall = city.laid().streets_built_over()[&key];
        assert!(ground.encloses(wall));
        if at_a {
            assert_eq!(wall.position, ground.position);
            assert_eq!(wall.size.x, 2);
        } else {
            assert_eq!(wall.end(), ground.end());
            assert_eq!(wall.size.y, 4);
        }
        assert!(city.laid().building_lots().contains(&wall));
    }
}

#[test]
fn a_pinned_dead_end_that_may_not_be_one_is_told() {
    let (mut city, mut purposes, mut pieces, kept) = bare(&[], &[]);
    let home = kept.home.key();
    let mut blockers = Blockers {
        city: &mut city,
        purposes: &mut purposes,
        pieces: &mut pieces,
        kept,
    };
    let pin = PinnedDeadEnd {
        street: home,
        at_a: true,
    };
    blockers.place_dead_ends(&mut Random::new(3), Some(&[pin]));
    assert_eq!(city.laid().diagnostics(), ["dead_end.ineligible:(5, 6, 0)"]);
}

/// With one way left to a calm area, the street it is on may not go, and is there again after the asking.
#[test]
fn the_last_way_to_calm_ground_stays() {
    let (mut city, mut purposes, mut pieces, mut kept) = bare(&[], &[]);
    let network = city.laid().street_network().clone();
    let area = Cell::new(8, 8);
    let access = *network.beside_block(area, BlockSide::South).unwrap();
    let last = street(7, 9, false);
    let at_its_ends = [access.a(), access.b()].map(|end| network.at_junction(end));
    for other in at_its_ends.concat() {
        if other.key() != access.key() && other.key() != last {
            city.mark_street_absent(other.key());
        }
    }
    kept.areas.push(CalmArea {
        block: area,
        rect: CellRect::default(),
        access: vec![access],
    });
    let mut blockers = Blockers {
        city: &mut city,
        purposes: &mut purposes,
        pieces: &mut pieces,
        kept,
    };
    assert!(!blockers.take_the_street(last));
    assert!(blockers.city.laid().has_street(last));
    assert!(blockers.take_the_street(street(2, 2, false)));
    assert!(!blockers.city.laid().has_street(street(2, 2, false)));
}
