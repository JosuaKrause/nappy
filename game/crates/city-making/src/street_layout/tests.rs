use super::*;
use crate::tests::stand_ins::roads_of;
use base::StreetLattice;
use facts::PrecinctSpan;

fn streets(lattice: &StreetLattice, precincts: &[PrecinctSpan]) -> CityDraft {
    let mut city = CityDraft::new(lattice, lattice.ground_rule());
    city.lay_main_road(5);
    for span in precincts {
        city.add_precinct(*span);
    }
    lay(&mut city);
    city
}

fn at(city: &CityDraft, x: i32, y: i32) -> TileType {
    city.laid().laid_tile(Cell::new(x, y))
}

/// Counted out by hand: the streets across are six wide from y = 14, their road at 16 and 17, or seven from y = 15, their
/// road at 17 to 19.
#[test]
fn a_road_is_as_wide_as_the_streets_of_its_own_direction() {
    let six_across = streets(&roads_of(3, 2), &[]);
    assert_eq!(at(&six_across, 10, 16), TileType::Road);
    assert_eq!(at(&six_across, 10, 18), TileType::Sidewalk);
    let seven_across = streets(&roads_of(2, 3), &[]);
    assert_eq!(at(&seven_across, 10, 19), TileType::Road);
    assert_eq!(at(&seven_across, 10, 21), TileType::Sidewalk);
}

/// The main road is street 5: from x = 75, its road from 77 to 79.
#[test]
fn the_border_keeps_the_crossings_of_the_main_roads_two_ends_alone() {
    let city = streets(&roads_of(3, 2), &[]);
    let south = city.laid().size_in_tiles().y - 1;
    for y in [0, 1, south - 1, south] {
        assert_eq!(at(&city, 78, y), TileType::Crossing, "{y}");
        assert_eq!(at(&city, 63, y), TileType::Sidewalk, "{y}");
    }
    let east = city.laid().size_in_tiles().x - 1;
    for x in [0, 1, east - 1, east] {
        assert_eq!(at(&city, x, 16), TileType::Sidewalk, "{x}");
    }
    assert_eq!(at(&city, 15, 16), TileType::Crossing, "inside the border");
    assert_eq!(
        at(&city, 17, 16),
        TileType::Road,
        "in the middle of a junction"
    );
    assert_eq!(at(&city, 9, 9), TileType::Building);
}

/// Street 2 across, y = 28 to 33, is a precinct over blocks 1 to 3: paving from side to side, and at its ends the junction
/// keeps its road and loses the arm that led in.
#[test]
fn a_precinct_is_paved_and_the_road_that_meets_it_stops() {
    let span = PrecinctSpan {
        runs_up: false,
        corridor: 2,
        from_block: 1,
        to_block: 3,
    };
    let city = streets(&roads_of(2, 2), &[span]);
    for y in 28..34 {
        assert_eq!(at(&city, 24, y), TileType::Sidewalk, "in a block's columns");
        assert_eq!(
            at(&city, 30, y),
            TileType::Sidewalk,
            "in the junction inside it"
        );
    }
    assert_eq!(at(&city, 16, 30), TileType::Road, "the junction at its end");
    assert_eq!(
        at(&city, 14, 30),
        TileType::Crossing,
        "its arm away from it"
    );
    assert_eq!(at(&city, 18, 30), TileType::Sidewalk, "its arm into it");
}
