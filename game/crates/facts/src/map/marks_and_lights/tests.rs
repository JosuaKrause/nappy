//! The chalk marks, the lights and the through roads (the old `test_chalk_marks.gd`, `test_traffic_signals.gd`,
//! `test_through_roads.gd`).

use super::*;
use crate::map::city_draft::CityDraft;
use base::CitySizes;

fn lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

// ---------------------------------------------------------------------------------------------------- chalk marks ---

/// A through alley between two streets and a courtyard with its passage.
const ALLEY: CellRect = CellRect {
    position: Cell { x: 4, y: 11 },
    size: Cell { x: 2, y: 6 },
};
const PASSAGE: Cell = Cell { x: 12, y: 11 };

fn alleys() -> CityDraft {
    let rows = vec!["#".repeat(30); 30];
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    let mut draft = CityDraft::drawn(&lattice(), &rows).expect("it is well drawn");
    draft.fill_rect(CellRect::new(0, 10, 30, 1), TileType::Sidewalk);
    draft.fill_rect(CellRect::new(0, ALLEY.end().y, 30, 1), TileType::Sidewalk);
    draft.fill_rect(ALLEY, TileType::Alley);
    draft.add_alley(ALLEY);
    draft.set_tile(PASSAGE, TileType::Alley);
    draft.fill_rect(CellRect::new(11, 12, 3, 3), TileType::Courtyard);
    draft
}

#[test]
fn a_mark_stands_one_tile_in_from_each_mouth() {
    let draft = alleys();
    let marks = ChalkMarks::new(draft.laid());
    let by_hand: Vec<Cell> = [(4, 12), (5, 12), (12, 12), (4, 15), (5, 15)]
        .map(|(x, y)| Cell::new(x, y))
        .to_vec();
    assert_eq!(marks.tiles(), by_hand);
    assert!(marks.may_stand_on(Cell::new(4, 12)));
    assert!(!marks.may_stand_on(ALLEY.position), "not in its mouth");
    assert!(!marks.may_stand_on(Cell::new(4, 13)));
    assert!(marks.belongs_to(Cell::new(12, 12), PASSAGE));
    assert!(!marks.belongs_to(Cell::new(12, 12), Cell::new(12, 13)));
    assert!(!marks.belongs_to(Cell::new(4, 12), PASSAGE));
}

/// An alley that lies across the screen is entered from its sides.
#[test]
fn a_mouth_of_an_alley_lying_across_is_at_its_ends() {
    let rows = vec!["#".repeat(20); 6];
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    let mut draft = CityDraft::drawn(&lattice(), &rows).expect("it is well drawn");
    let alley = CellRect::new(4, 2, 6, 2);
    draft.fill_rect(alley, TileType::Alley);
    draft.add_alley(alley);
    let marks = ChalkMarks::new(draft.laid());
    let by_hand: Vec<Cell> = [(5, 2), (8, 2), (5, 3), (8, 3)]
        .map(|(x, y)| Cell::new(x, y))
        .to_vec();
    assert_eq!(marks.tiles(), by_hand);
}

#[test]
fn a_picture_over_any_part_of_a_mark_hides_it() {
    let draft = alleys();
    let map = draft.laid();
    let marks = ChalkMarks::new(map);
    assert_eq!(ChalkMarks::HALF_EXTENT, Vec2::new(16.0, 16.0));
    let mark = map.grid().middle_of(Cell::new(4, 12));
    let picture = |x: f64, y: f64| Rect {
        position: mark + Vec2::new(x, y),
        size: Vec2::new(30.0, 30.0),
    };
    assert!(marks.is_hidden_by(picture(15.0, 15.0)));
    assert!(
        !marks.is_hidden_by(picture(-16.0, 16.0)),
        "it ends at the edge"
    );
    assert!(!marks.is_hidden_by(picture(0.0, 500.0)));
}

/// The old game makes its marks again after a tile changes: a passage that is built over has none, and the marks of a
/// day are those of its ground, not of the ground as laid.
#[test]
fn the_marks_of_a_day_are_those_of_its_ground() {
    let laid = alleys();
    let mut built_over = alleys();
    built_over.set_tile(PASSAGE, TileType::Building);
    assert_eq!(ChalkMarks::new(built_over.laid()).tiles().len(), 4);
    let day = Today::new(built_over.laid());
    let now = CityNow {
        map: laid.laid(),
        today: &day,
    };
    assert_eq!(ChalkMarks::of(now).tiles().len(), 4);
    assert_eq!(ChalkMarks::new(laid.laid()).tiles().len(), 5);
}
