use super::*;
use crate::tests::stand_ins::roads_of;

/// On streets 11 up and 6 across, blocks of eight.
#[test]
fn a_precinct_owns_the_width_of_its_street_along_its_blocks() {
    let lattice = roads_of(7, 2);
    let span = |runs_up: bool| PrecinctSpan {
        runs_up,
        corridor: 2,
        from_block: 1,
        to_block: 2,
    };
    assert_eq!(
        precinct_rect(span(true), &lattice),
        CellRect::new(38, 20, 11, 22)
    );
    assert_eq!(
        precinct_rect(span(false), &lattice),
        CellRect::new(30, 28, 27, 6)
    );
    let mut city = CityDraft::new(&lattice, lattice.ground_rule());
    city.add_precinct(span(true));
    assert!(touches_a_precinct(city.laid(), CellRect::new(48, 41, 5, 5)));
    assert!(!touches_a_precinct(
        city.laid(),
        CellRect::new(49, 41, 5, 5)
    ));
}

/// The inland one keeps off the main road's own corridor and both beside it, off the edges and off the tutorial's ground, and
/// the shore's is moved to the nearer side of the main road.
#[test]
fn the_precincts_keep_off_what_they_would_break() {
    let lattice = roads_of(2, 2);
    let mut moved = 0;
    for seed in 0..300 {
        let mut city = CityDraft::new(&lattice, lattice.ground_rule());
        city.generated_from(seed);
        assign(&mut city, true, &CityPins::default(), &mut RunTrace::new());
        let map = city.laid();
        let main_road = map.main_road_corridor();
        let [shore, inland] = map.precinct_stretches()[..] else {
            panic!("two precincts");
        };
        assert!(!shore.runs_up && shore.corridor == 11);
        assert!((1..=10).contains(&inland.corridor));
        assert!(!inland.runs_up || (inland.corridor - main_road).abs() > 1);
        assert!(!paves_the_tutorial(map, inland));
        let mut draws = Random::new(hash_text(&format!("street:{seed}")));
        draws.randi_range(3, 8);
        let drawn = draws.randi_range(0, 8);
        let is_across = drawn < main_road && main_road <= drawn + 2;
        let expected = match (is_across, main_road - drawn) {
            (false, _) => drawn,
            (true, 2) => main_road - 3,
            (true, _) => main_road,
        };
        assert_eq!(shore.from_block, expected, "seed {seed}");
        moved += i32::from(is_across);
    }
    assert!(moved > 0);
}
