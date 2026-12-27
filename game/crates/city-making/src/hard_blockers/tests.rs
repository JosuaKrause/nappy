use super::*;
use crate::PinnedStation;
use crate::home::home_block;
use crate::shuffle::shuffle;
use crate::tests::stand_ins::{NothingRefused, bare};
use base::{OrderedSet, TileType};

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

/// No scene's choice is dropped: with more streets pinned than the city draws dead ends, each of them is one.
#[test]
fn more_pins_than_are_drawn_are_all_dead_ends() {
    let pins: Vec<PinnedDeadEnd> = (0..11)
        .map(|x| PinnedDeadEnd {
            street: street(x, 1, false),
            at_a: true,
        })
        .collect();
    for roll in 0..4 {
        let (mut city, mut purposes, mut pieces, kept) = bare(&[], &[]);
        let mut blockers = Blockers {
            city: &mut city,
            purposes: &mut purposes,
            pieces: &mut pieces,
            kept,
        };
        let there: Vec<PinnedDeadEnd> = pins
            .iter()
            .filter(|pin| blockers.city.laid().has_street(pin.street))
            .copied()
            .collect();
        assert!(there.len() > 8, "more than the most that are drawn");
        blockers.place_dead_ends(&mut Random::new(roll), Some(&there));
        let built = city.laid().streets_built_over();
        assert_eq!(built.len(), there.len(), "{roll}");
        assert!(there.iter().all(|pin| built.has(&pin.street)));
    }
}

/// The large buildings of a bare city with her door in it, placed from the draws of `seed`.
fn large_buildings(seed: i64, pinned: Option<PinnedStation>) -> CityDraft {
    let (mut city, mut purposes, mut pieces, kept) = bare(&[], &[]);
    crate::home::place(&mut city, &mut pieces);
    let mut blockers = Blockers {
        city: &mut city,
        purposes: &mut purposes,
        pieces: &mut pieces,
        kept,
    };
    blockers.place_big_buildings(&mut Random::new(seed), pinned, &NothingRefused);
    city
}

/// One or two, the station among them.
#[test]
fn a_city_has_one_large_building_or_two() {
    let many: OrderedSet<usize> = (0..12)
        .map(|seed| {
            large_buildings(seed, None)
                .laid()
                .big_building_pairs()
                .len()
        })
        .collect();
    assert!(many.has(&1) && many.has(&2) && many.len() == 2);
}

/// The station stands on the pinned pair with its door on the pinned block, whatever is drawn: no other large building
/// takes a block of it.
#[test]
fn a_pinned_station_is_placed_where_it_is_pinned() {
    let blocks = CellRect::new(2, 1, 2, 1);
    // The farther of the two from her, which is not the one tried first.
    let door_block = Cell::new(2, 1);
    for seed in 0..300 {
        let city = large_buildings(seed, Some(PinnedStation { blocks, door_block }));
        let map = city.laid();
        assert_eq!(map.power_station_blocks(), blocks, "{seed}");
        let door = crate::power_station::door_rect(door_block, map.lattice());
        assert_eq!(map.power_station_door_tiles(), door, "{seed}");
        assert!(map.diagnostics().is_empty(), "{seed}");
    }
}

/// Near her home, and with a door asked for on a block that is none of its own.
#[test]
fn a_pinned_station_that_cannot_stand_is_told() {
    for (blocks, door_block) in [
        (CellRect::new(5, 6, 2, 1), Cell::new(5, 6)),
        (CellRect::new(2, 1, 2, 1), Cell::new(3, 4)),
    ] {
        let city = large_buildings(1, Some(PinnedStation { blocks, door_block }));
        assert!(!city.laid().has_power_station());
        assert_eq!(city.laid().diagnostics(), ["power_station.ineligible"]);
    }
}

/// Every free pair of the inner blocks, each block with the one to its east and then the one to its south, shuffled.
#[test]
fn the_pairs_for_a_large_building_are_listed_by_block_and_then_drawn_into_order() {
    let (mut city, mut purposes, mut pieces, kept) = bare(&[], &[]);
    let blockers = Blockers {
        city: &mut city,
        purposes: &mut purposes,
        pieces: &mut pieces,
        kept,
    };
    let mut listed = Vec::new();
    for y in 1..10 {
        for x in 1..10 {
            for (across, down) in [(2, 1), (1, 2)] {
                let pair = CellRect::new(x, y, across, down);
                if blockers.street_of_a_free_pair(pair).is_some() {
                    listed.push(pair);
                }
            }
        }
    }
    shuffle(&mut listed, &mut Random::new(4));
    assert_eq!(
        blockers.big_building_candidates(&mut Random::new(4)),
        listed
    );
}

#[test]
fn a_precinct_keeps_a_large_building_off() {
    let (mut city, mut purposes, mut pieces, kept) = bare(&[], &[]);
    city.add_precinct(facts::PrecinctSpan {
        runs_up: true,
        corridor: 3,
        from_block: 1,
        to_block: 3,
    });
    let blockers = Blockers {
        city: &mut city,
        purposes: &mut purposes,
        pieces: &mut pieces,
        kept,
    };
    let paved = CellRect::new(2, 1, 2, 1);
    assert!(blockers.street_of_a_free_pair(paved).is_none());
    assert!(
        blockers
            .street_of_a_free_pair(CellRect::new(6, 1, 2, 1))
            .is_some()
    );
}

/// A court or an alley in either block is gone with the block, so that no later day paints into the mass.
#[test]
fn a_large_building_has_nothing_carved_into_it() {
    let (mut city, mut purposes, mut pieces, kept) = bare(&[], &[]);
    let pair = CellRect::new(2, 1, 2, 1);
    for block in pair.cells() {
        let mut layout = BlockLayout::new();
        layout.carve_alley(city.laid().lattice().block_rect(block));
        city.carve_block(block, layout);
        pieces.insert(block, vec![city.laid().lattice().block_rect(block)]);
    }
    let mut blockers = Blockers {
        city: &mut city,
        purposes: &mut purposes,
        pieces: &mut pieces,
        kept,
    };
    let between = blockers.street_of_a_free_pair(pair).unwrap();
    blockers.make_solid(pair, &between);
    let mass = city.laid().lattice().blocks_rect(pair);
    assert_eq!(pieces[&pair.position], [mass]);
    assert!(pieces[&Cell::new(3, 1)].is_empty());
    for block in pair.cells() {
        assert!(!city.laid().layout_of(block).unwrap().has_alley());
        assert_eq!(purposes[&block], BlockPurpose::BigBuilding);
    }
}

/// The number of dead ends is the first thing drawn, before anything of the large buildings.
#[test]
fn the_dead_ends_are_placed_before_the_large_buildings() {
    for seed in 0..8 {
        let (mut city, mut purposes, mut pieces, _) = bare(&[], &[]);
        crate::home::place(&mut city, &mut pieces);
        let park = Cell::new(8, 8);
        let lot = city.laid().lattice().block_rect(park);
        let mut layout = BlockLayout::new();
        layout.carve_open_ground(lot);
        city.plan_block(park, BlockPlan::of(BlockPurpose::Park));
        city.carve_block(park, layout);
        city.fill_rect(lot, TileType::Park);
        city.repaint();
        assert!(!city.so_far().calm_areas().is_empty());
        let mut draws = Random::new(seed);
        let pins = CityPins::default();
        place(
            &mut city,
            &mut purposes,
            &mut pieces,
            &mut draws,
            &pins,
            &NothingRefused,
        );
        let map = city.laid();
        let whole = |key: StreetId| map.street_network().by_key(key).unwrap().tile_rect();
        let dead_ends = map
            .streets_built_over()
            .iter()
            .filter(|(key, ground)| whole(**key) != **ground)
            .count() as i64;
        let wanted = Random::new(seed).randi_range(4, 8);
        assert_eq!(dead_ends, wanted, "{seed}");
    }
}

/// One pinned street is the first of them, once, and the drawn number is still what is made.
#[test]
fn drawn_dead_ends_fill_up_what_is_pinned() {
    for seed in 0..8 {
        let (mut city, mut purposes, mut pieces, kept) = bare(&[], &[]);
        let mut blockers = Blockers {
            city: &mut city,
            purposes: &mut purposes,
            pieces: &mut pieces,
            kept,
        };
        let pin = PinnedDeadEnd {
            street: street(2, 2, false),
            at_a: true,
        };
        blockers.place_dead_ends(&mut Random::new(seed), Some(&[pin]));
        let built = city.laid().streets_built_over();
        assert!(built.has(&pin.street));
        assert_eq!(
            built.len() as i64,
            Random::new(seed).randi_range(4, 8),
            "{seed}"
        );
    }
}

/// The end is drawn for a pinned wall too, so that what is drawn after it is what it would be without the pin.
#[test]
fn a_pinned_wall_draws_its_end_all_the_same() {
    let (mut city, mut purposes, mut pieces, kept) = bare(&[], &[]);
    let segment = *city
        .laid()
        .street_network()
        .by_key(street(2, 2, false))
        .unwrap();
    let mut blockers = Blockers {
        city: &mut city,
        purposes: &mut purposes,
        pieces: &mut pieces,
        kept,
    };
    let (mut draws, mut beside) = (Random::new(3), Random::new(3));
    blockers.wall_off_one_end(&segment, &mut draws, Some(true));
    beside.randf();
    assert_eq!(draws.state(), beside.state());
}

#[test]
fn a_pinned_dead_end_that_would_cut_off_the_calm_is_told() {
    let (mut city, mut purposes, mut pieces, mut kept) = bare(&[], &[]);
    let network = city.laid().street_network().clone();
    let area = Cell::new(8, 8);
    let access = *network.beside_block(area, BlockSide::South).unwrap();
    let last = street(7, 9, false);
    for other in [access.a(), access.b()]
        .map(|end| network.at_junction(end))
        .concat()
    {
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
    let pin = PinnedDeadEnd {
        street: last,
        at_a: true,
    };
    blockers.place_dead_ends(&mut Random::new(3), Some(&[pin]));
    let told = "dead_end.calm_unreachable:(7, 9, 0)";
    assert_eq!(city.laid().diagnostics(), [told]);
}

/// The tutorial's streets stay whole.
#[test]
fn no_street_the_tutorial_walks_is_a_candidate() {
    let (mut city, mut purposes, mut pieces, kept) = bare(&[], &[]);
    let ground = facts::TutorialGround::for_city(8, 1, home_block(), city.laid().lattice());
    let marked = ground.marked_streets();
    city.lay_tutorial(ground);
    let blockers = Blockers {
        city: &mut city,
        purposes: &mut purposes,
        pieces: &mut pieces,
        kept,
    };
    let found = blockers.dead_end_candidates(&mut Random::new(1));
    assert!(!found.iter().any(|street| marked.contains(&street.key())));
}

/// Each pinned street once, in the order pinned, and then the others as they were.
#[test]
fn a_pinned_street_is_listed_once() {
    let (city, ..) = bare(&[], &[]);
    let of = |key: StreetId| *city.laid().street_network().by_key(key).unwrap();
    let keys = [
        street(1, 1, false),
        street(2, 2, false),
        street(3, 3, false),
    ];
    let pin = PinnedDeadEnd {
        street: keys[2],
        at_a: true,
    };
    let listed = the_pinned_first(&keys.map(of), &[pin]);
    let listed: Vec<StreetId> = listed.iter().map(Segment::key).collect();
    assert_eq!(listed, [keys[2], keys[0], keys[1]]);
}
