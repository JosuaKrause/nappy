use super::*;
use crate::tests::stand_ins::sizes_named;

fn a_map() -> CityDraft {
    let lattice = sizes_named("even");
    let mut city = CityDraft::new(&lattice, lattice.ground_rule());
    city.lay_main_road(8);
    crate::street_layout::lay(&mut city);
    city
}

#[test]
fn a_zone_fits_where_each_clause_lets_it() {
    let city = a_map();
    let mut purposes = Purposes::new();
    let square = |x: i32, y: i32| CellRect::new(x, y, 2, 2);
    assert!(fits(&purposes, square(1, 1), city.laid()));
    assert!(
        !fits(&purposes, square(10, 9), city.laid()),
        "over the edge"
    );
    assert!(!fits(&purposes, square(4, 4), city.laid()), "at her home");
    purposes.insert(Cell::new(2, 2), BlockPurpose::Civic);
    assert!(
        !fits(&purposes, square(1, 1), city.laid()),
        "one block is taken"
    );
    purposes.insert(Cell::new(2, 2), BlockPurpose::Park);
    assert!(
        !fits(&purposes, square(1, 3), city.laid()),
        "calm beside it"
    );
    let mut paved = city.clone();
    paved.add_precinct(facts::PrecinctSpan {
        runs_up: false,
        corridor: 9,
        from_block: 1,
        to_block: 3,
    });
    assert!(fits(&purposes, square(1, 8), city.laid()));
    assert!(
        !fits(&purposes, square(1, 8), paved.laid()),
        "a precinct runs through it"
    );
}

/// The first zone is the square and draws no order for it; with the square there, each tries the shapes in a drawn order.
#[test]
fn the_first_zone_is_the_square() {
    let city = a_map();
    let drawn: Vec<Cell> = CellRect::new(0, 0, 11, 11).cells().collect();
    let mut shapes = Vec::new();
    for seed in 0..40 {
        for has_the_square in [false, true] {
            let (mut purposes, mut zones) = (Purposes::new(), Zones::new());
            let mut placing = Placing {
                map: city.laid(),
                drawn: &drawn,
                purposes: &mut purposes,
                zones: &mut zones,
            };
            let made = placing.place_calm_zones(&mut Random::new(seed), 0, has_the_square);
            assert!((1..=2).contains(&made) && zones.len() as i64 == made);
            let first = zones.values().next().unwrap().size;
            assert!(has_the_square || first == Cell::new(2, 2));
            shapes.push(first);
        }
    }
    assert!(shapes.contains(&Cell::new(2, 1)) && shapes.contains(&Cell::new(1, 2)));
    let seconds: Vec<Cell> = (0..40)
        .filter_map(|seed| {
            let (mut purposes, mut zones) = (Purposes::new(), Zones::new());
            let mut placing = Placing {
                map: city.laid(),
                drawn: &drawn,
                purposes: &mut purposes,
                zones: &mut zones,
            };
            placing.place_calm_zones(&mut Random::new(seed), 0, false);
            zones.values().nth(1).map(|zone| zone.size)
        })
        .collect();
    assert!(
        seconds.iter().any(|shape| *shape != Cell::new(2, 2)),
        "only the first"
    );
}

/// Four streets are gone, and those of an apartment complex are built over.
#[test]
fn a_zone_takes_the_streets_between_its_blocks() {
    for (purpose, built) in [(BlockPurpose::Forest, 0), (BlockPurpose::Courtyard, 4)] {
        let mut city = a_map();
        let blocks = CellRect::new(1, 1, 2, 2);
        let mut purposes: Purposes = blocks.cells().map(|at| (at, purpose)).collect();
        let zones: Zones = [(Cell::new(1, 1), blocks)].into_iter().collect();
        record(&mut city, &mut purposes, &zones);
        let map = city.laid();
        let gone = [(1, 2, false), (2, 2, false), (2, 1, true), (2, 2, true)];
        for (x, y, runs_up) in gone {
            let junction = Cell::new(x, y);
            let key = StreetId { junction, runs_up };
            assert!(!map.has_street(key), "{key:?}");
        }
        assert_eq!(
            map.street_segments().len(),
            map.street_network().segments().len() - 4
        );
        assert_eq!(map.streets_built_over().len(), built);
        assert_eq!(purposes.len(), 1);
        assert_eq!(map.anchor_of(Cell::new(2, 2)), Cell::new(1, 1));
        let lot = map.lot_rect(Cell::new(1, 1));
        let beside = lot.grow(2).cells().filter(|tile| !lot.has_cell(*tile));
        assert!(
            beside
                .into_iter()
                .all(|tile| map.laid_tile(tile) != TileType::Crossing)
        );
    }
}
