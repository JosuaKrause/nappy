use super::*;
use crate::tests::stand_ins::roads_of;
use base::{Cell, OrderedSet};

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
    let (mut main_roads, mut inlands) = (OrderedSet::new(), OrderedSet::new());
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
        // Its own paving and the crossing at either end of it touch nothing the tutorial keeps.
        let length = inland.to_block - inland.from_block + 1;
        let junction = |along: i64| {
            let (one, other) = (inland.corridor as i32, along as i32);
            if inland.runs_up {
                Cell::new(one, other)
            } else {
                Cell::new(other, one)
            }
        };
        let ends = [inland.from_block, inland.from_block + length];
        let reach = ends
            .map(|along| lattice.box_rect(junction(along)))
            .into_iter()
            .fold(precinct_rect(inland, &lattice), CellRect::merge);
        let kept = map.tutorial_ground().unwrap().paving_kept_off();
        assert!(
            kept.iter().all(|ground| !ground.intersects(reach)),
            "seed {seed}"
        );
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
        main_roads.insert(main_road);
        // The inland one is the next that is drawn of the same stream: its axis, its corridor and its first block,
        // until one keeps off what it may not break.
        let drawn = std::iter::from_fn(|| {
            let runs_up = draws.randf() < 0.5;
            let corridor = draws.randi_range(1, 10);
            if runs_up && (corridor - main_road).abs() <= 1 {
                return Some(None);
            }
            let from_block = draws.randi_range(0, 8);
            let span = PrecinctSpan {
                runs_up,
                corridor,
                from_block,
                to_block: from_block + 2,
            };
            let breaks = span.lies_across(main_road) || paves_the_tutorial(map, span);
            Some((!breaks).then_some(span))
        })
        .flatten()
        .next();
        assert_eq!(Some(inland), drawn, "seed {seed}");
        inlands.insert((inland.runs_up, inland.corridor, inland.from_block));
    }
    assert!(moved > 0);
    let is_all_of =
        |low: i64, high: i64| (low..=high).all(|at| main_roads.has(&at)) && main_roads.len() == 6;
    assert!(is_all_of(3, 8));
    assert!(inlands.iter().any(|end| end.1 == 10) && inlands.iter().any(|end| end.2 == 8));
}

/// A precinct paves the crossing at each end of it too, so a span whose own tiles stop short of the tutorial's ground is
/// refused where that reach touches it. On these streets a block and its street are 14 tiles, a crossing 6 of them.
#[test]
fn a_precincts_reach_into_the_crossing_at_either_end_counts() {
    let lattice = roads_of(2, 2);
    let span = |runs_up: bool, corridor: i64, from_block: i64| PrecinctSpan {
        runs_up,
        corridor,
        from_block,
        to_block: from_block + 2,
    };
    // `(main road, span, whether it is refused)`
    let cases = [
        // Across, before the kept ground of row 84..90 by the far crossing, and one block farther off.
        (3, span(false, 6, 3), true),
        (3, span(false, 6, 2), false),
        // Across, after it by the near crossing, and one block farther off.
        (8, span(false, 6, 5), true),
        (8, span(false, 6, 6), false),
        // Up, one crossing of column 70..76 kept: from above, from below, and farther off on both.
        (8, span(true, 5, 3), true),
        (8, span(true, 5, 6), true),
        (8, span(true, 5, 2), false),
        (8, span(true, 5, 7), false),
    ];
    for (main_road, span, is_refused) in cases {
        let mut city = CityDraft::new(&lattice, lattice.ground_rule());
        city.lay_main_road(main_road);
        let ground = TutorialGround::for_city(main_road, 1, home_block(), &lattice);
        let own = precinct_rect(span, &lattice);
        let kept = ground.paving_kept_off();
        assert!(kept.iter().all(|at| !at.intersects(own)), "{span:?}");
        city.lay_tutorial(ground);
        assert_eq!(
            paves_the_tutorial(city.laid(), span),
            is_refused,
            "{main_road}: {span:?}"
        );
    }
}

/// A drawn place for the inland precinct is often refused, so it is drawn for many times over before the city goes
/// without. The first twelve draws of seed 746 are all refused on these streets.
#[test]
fn the_inland_precinct_is_still_found_after_many_refused_draws() {
    let lattice = roads_of(2, 2);
    let mut city = CityDraft::new(&lattice, lattice.ground_rule());
    city.generated_from(746);
    let mut trace = RunTrace::new();
    assign(&mut city, true, &CityPins::default(), &mut trace);
    assert_eq!(city.laid().precinct_stretches().len(), 2);
    assert_eq!(trace.take(), Vec::new());
}

#[test]
fn a_scenes_main_road_and_precincts_take_the_place_of_the_drawn_ones() {
    let lattice = roads_of(2, 2);
    let span = |runs_up: bool, corridor: i64| PrecinctSpan {
        runs_up,
        corridor,
        from_block: 1,
        to_block: 3,
    };
    let pins = CityPins {
        main_road: Some(7),
        precincts: Some(vec![span(false, 11), span(true, 3)]),
        ..CityPins::default()
    };
    let mut city = CityDraft::new(&lattice, lattice.ground_rule());
    city.generated_from(5);
    assign(&mut city, false, &pins, &mut RunTrace::new());
    assert_eq!(city.laid().main_road_corridor(), 7);
    assert_eq!(
        city.laid().precinct_stretches(),
        [span(false, 11), span(true, 3)]
    );
}
