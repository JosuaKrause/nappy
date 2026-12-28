use super::*;
use crate::city::tests::{json, recipe_of, with};
use base::city_sizes::CitySizes;

fn lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

/// Each fact of a saved city, by a value no other fact has.
#[test]
fn every_fact_of_a_saved_city_is_read_into_its_own_place() {
    let recipe = recipe_of("task-07-package.json");
    let saved = recipe.get("context").expect("a saved city");
    let (city, trees) = restore(saved, &lattice());
    let map = city.laid();
    let count = |field: &str| list(saved, field).len();
    assert_eq!(trees.len(), count("trees"));
    assert_eq!(map.building_lots().len(), count("building_rects"));
    assert_eq!(map.front_yard_lots().len(), count("front_yard_rects"));
    assert_eq!(map.plans_by_block().len(), count("blocks"));
    assert_eq!(map.streets_built_over().len(), count("built_over"));
    assert_eq!(map.zone_anchors().len(), count("zones"));
    let anchor = map.zone_anchors()[0];
    let last = map.zone_footprint(anchor).end() - Cell::new(1, 1);
    assert_eq!(
        map.anchor_of(last),
        anchor,
        "every block of a zone knows its lot"
    );
    assert!(map.has_power_station());

    let changed = [
        ("alley_rects", "[[1, 2, 3, 4]]"),
        ("square_rects", "[[2, 2, 3, 4]]"),
        ("courtyard_rects", "[[3, 2, 3, 4]]"),
        ("big_buildings", "[[4, 2, 3, 4]]"),
        ("precincts", "[[1, 4, 2, 4294967301]]"),
        ("absent_segments", "[[3, 4, 1]]"),
        (
            "boundary_wall_at_a",
            r#"[{"segment": [1, 2, 0], "at_a": true}]"#,
        ),
        ("region_has_calm", "[0, 1, 0]"),
        ("main_road", "4"),
        ("power_station", "[0, 0, 0, 0]"),
    ];
    let edited = changed.iter().fold(saved.clone(), |saved, (field, value)| {
        with(&saved, field, value)
    });
    let (city, _) = restore(&edited, &lattice());
    let map = city.laid();
    let rect = |x: i32| [CellRect::new(x, 2, 3, 4)];
    assert_eq!(map.alley_lots(), rect(1));
    assert_eq!(map.square_lots(), rect(2));
    assert_eq!(map.courtyard_lots(), rect(3));
    assert_eq!(map.big_building_pairs(), rect(4));
    let span = map.precinct_stretches()[0];
    assert!(span.runs_up && (span.corridor, span.from_block, span.to_block) == (4, 2, 5));
    let key = |x, y, runs_up| StreetId {
        junction: Cell::new(x, y),
        runs_up,
    };
    assert!(!map.has_street(key(3, 4, true)) && map.has_street(key(3, 4, false)));
    assert!(map.wall_stands_at_a(key(1, 2, false), false));
    assert_eq!(map.region_has_calm(), [false, true, false]);
    assert_eq!(map.main_road_corridor(), 4);
    assert!(!map.has_power_station());
}

#[test]
fn a_saved_block_keeps_its_arc_and_its_holes() {
    let block = json(
        r#"{"at": [2, 3], "forced_open_on": 12, "steps": [["park", 1, "scheduled"], ["Requisitioned", 5, "TAKEN"]],
        "layout": {"open_rect": [1, 1, 2, 2], "playground": [2, 1, 2, 2], "square": [3, 1, 2, 2], "alley": [4, 1, 2, 2],
        "passage": [5, 1, 2, 2], "more_passages": [[6, 1, 2, 2]], "monument": [7, 1, 2, 2], "monument_kind": "Fountain"}}"#,
    );
    let arc = plan(&block);
    assert_eq!(arc.forced_open_day(), 12);
    assert_eq!(arc.starting_purpose(), base::BlockPurpose::Park);
    let step = arc.step_at(1);
    assert_eq!(
        (step.becomes(), step.earliest_day()),
        (base::BlockPurpose::Requisitioned, 5)
    );
    assert_eq!(step.needs(), base::BlockCause::Taken);
    let holes = layout(block.get("layout"));
    let rect = |x: i32| CellRect::new(x, 1, 2, 2);
    let found = [
        holes.open_ground(),
        holes.playground_rect(),
        holes.square_rect(),
        holes.alley_rect(),
    ];
    assert_eq!(found, [1, 2, 3, 4].map(rect));
    assert_eq!(holes.passage_rects(), [5, 6].map(rect));
    assert_eq!(
        (holes.monument_rect(), holes.monument()),
        (rect(7), facts::Monument::Fountain)
    );
}
