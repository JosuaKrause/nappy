//! What dawn has placed so far, over two calm areas written down by hand.

use super::*;

const NEAR: Cell = Cell::new(1, 1);
const FAR: Cell = Cell::new(4, 4);

fn calm(used: &[Cell]) -> CalmAreas {
    let grounds = [
        (NEAR, Rect::new(1000.0, 1000.0, 300.0, 300.0)),
        (FAR, Rect::new(4000.0, 4000.0, 300.0, 300.0)),
    ];
    CalmAreas {
        blocks: vec![NEAR, FAR],
        rects: OrderedMap::new(),
        grounds: grounds.into_iter().collect(),
        used: used.to_vec(),
        besides: CalmAreas::NONE,
    }
}

fn a_plan(id: &str, at: Vec2) -> EventPlan {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    EventPlan::new(&rows.by_id(id).expect("a row"), at, &[])
}

#[test]
fn a_row_spoils_the_calm_its_field_reaches_and_no_other() {
    let mut events = DayEvents::over(calm(&[]), Vec::new());
    events.add(a_plan("busker", Vec2::new(2500.0, 2500.0)));
    let beside = events.add(a_plan("busker", Vec2::new(1310.0, 1100.0)));
    assert_eq!(events.spoilers_of(NEAR), [beside]);
    assert!(events.is_spoiled(NEAR) && !events.is_spoiled(FAR));
    assert_eq!(events.size(), 2);
}

#[test]
fn what_stood_before_the_rows_and_what_the_run_left_spoil_nothing() {
    let inside = Vec2::new(1100.0, 1100.0);
    let mut events = DayEvents::over(calm(&[]), vec![a_plan("busker", inside)]);
    let mut scar = a_plan("busker", inside);
    scar.make_permanent();
    events.add(scar);
    events.add(a_plan("busker", Vec2::INF));
    assert!(!events.is_spoiled(NEAR));
    assert_eq!((events.standing().len(), events.size()), (1, 2));
}

#[test]
fn a_calm_area_she_settled_in_is_no_unused_ground() {
    let calm = calm(&[NEAR, Cell::new(9, 9)]);
    assert_eq!(calm.unused_ground(), [calm.ground_of(FAR)]);
    assert_eq!(calm.ground_of(Cell::new(9, 9)), Rect::default());
}

#[test]
fn a_block_that_is_not_calm_has_no_spoilers() {
    let events = DayEvents::over(calm(&[]), Vec::new());
    assert!(events.spoilers_of(Cell::new(7, 7)).is_empty());
}
