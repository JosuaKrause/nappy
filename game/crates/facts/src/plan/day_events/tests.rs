//! What dawn has placed so far, over two calm areas written down by hand.

use super::*;
use rows::resistance_steps::swing_day;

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
fn rows_added_together_stand_in_their_order_and_spoil_as_each_would_alone() {
    let mut events = DayEvents::over(calm(&[]), Vec::new());
    events.add_all(vec![
        a_plan("busker", Vec2::new(1310.0, 1100.0)),
        a_plan("busker", Vec2::new(2500.0, 2500.0)),
        a_plan("busker", Vec2::new(1100.0, 1100.0)),
    ]);
    let places: Vec<Vec2> = events
        .placements()
        .iter()
        .map(EventPlan::placed_at)
        .collect();
    assert_eq!(places[1], Vec2::new(2500.0, 2500.0));
    assert_eq!(events.spoilers_of(NEAR), [PlanId(0), PlanId(2)]);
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

// The old `tests/test_calm_areas.gd`, on the game's blocks with a park, a court and a block that is neither.

const PARK: Cell = Cell::new(0, 0);
const COURT: Cell = Cell::new(1, 0);
const TAKEN: Cell = Cell::new(2, 0);

struct Calm {
    map: CityMap,
    today: Today,
    park: CellRect,
    court: CellRect,
}

/// The park is calm and the one the swing day sends her to where `swing` says so; the court is calm.
fn a_city(park: BlockPurpose) -> Calm {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    let mut plan = BlockPlan::of(park);
    plan.force_open_on(swing_day());
    draft.plan_block(PARK, plan);
    draft.plan_block(COURT, BlockPlan::of(BlockPurpose::Courtyard));
    let court = lattice.block_rect(COURT);
    let court = CellRect::new(court.position.x + 2, court.position.y + 2, 4, 4);
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(court);
    draft.carve_block(COURT, layout);
    let map = draft.finish();
    let mut today = Today::new(&map);
    today.recompute_calm(&map, &CityState::new());
    Calm {
        park: lattice.block_rect(PARK),
        court,
        map,
        today,
    }
}

impl Calm {
    fn now(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }
}

#[test]
fn a_park_is_calm_on_its_lot_and_a_court_on_its_court_alone() {
    let city = a_city(BlockPurpose::Park);
    let calm = CalmAreas::of(city.now(), &[], 0, &[]);
    assert_eq!(calm.blocks(), [PARK, COURT]);
    assert_eq!(calm.rect_of(PARK), city.park);
    assert_eq!(calm.rect_of(COURT), city.court);
    assert_eq!(
        calm.ground_of(COURT),
        city.now().tile_rect_to_world(city.court)
    );
    assert_eq!(calm.rect_of(TAKEN), CellRect::default());
    assert_eq!(calm.ground_of(TAKEN), Rect::default());
}

#[test]
fn what_she_has_not_used_this_act_is_the_ground_nothing_is_put_near() {
    let city = a_city(BlockPurpose::Park);
    let calm = CalmAreas::of(city.now(), &[TAKEN, COURT], 0, &[]);
    assert_eq!(calm.used(), [TAKEN, COURT]);
    assert_eq!(calm.unused_ground(), [calm.ground_of(PARK)]);
    let fresh = CalmAreas::of(city.now(), &[], 0, &[]);
    assert_eq!(fresh.unused_ground().len(), 2);
}

#[test]
fn the_swings_park_does_not_count_on_its_day_while_the_swing_may_be_reached() {
    let city = a_city(BlockPurpose::Park);
    let day = swing_day();
    let swing = [city.park.position + city.park.size / 2];
    let besides = |day, target: &[Cell]| CalmAreas::of(city.now(), &[], day, target).besides();
    assert_eq!(besides(day, &swing), PARK);
    assert_eq!(besides(day - 1, &swing), CalmAreas::NONE);
    let another_narrow_day = (1..=14)
        .find(|&day| {
            narrow_target_on(day).is_some_and(|step| step.target_kind() != TargetKind::ParkSwing)
        })
        .expect("a narrow target that is not the swing");
    assert_eq!(besides(another_narrow_day, &swing), CalmAreas::NONE);
    assert_eq!(besides(day, &[]), CalmAreas::NONE);
    let built = a_city(BlockPurpose::Residential);
    let calm = CalmAreas::of(built.now(), &[], day, &swing);
    assert_eq!(calm.besides(), CalmAreas::NONE);
}

// The old `tests/test_day_events.gd`, on the two calm areas above.

/// A row of the catalogue above the middle of `NEAR`'s top edge by `gap` px.
fn above_near(id: &str, gap: f64) -> EventPlan {
    a_plan(id, Vec2::new(1150.0, 1000.0 - gap))
}

#[test]
fn a_row_just_past_its_reach_spoils_nothing() {
    let reach = a_plan("dog_walker", Vec2::ZERO).field_reach();
    let mut events = DayEvents::over(calm(&[]), Vec::new());
    let near = events.add(above_near("dog_walker", reach - 10.0));
    events.add(above_near("dog_walker", reach + 10.0));
    assert_eq!(events.spoilers_of(NEAR), [near]);
    assert_eq!(events.placements().len(), 2);
}

#[test]
fn a_playground_spoils_nothing_and_a_shell_of_today_does() {
    let inside = Vec2::new(1100.0, 1100.0);
    let mut events = DayEvents::over(calm(&[]), Vec::new());
    events.add(a_plan("playground", inside));
    assert!(!events.is_spoiled(NEAR));
    let today = events.add(a_plan("burnt_shell", inside));
    assert_eq!(events.spoilers_of(NEAR), [today]);
}

#[test]
fn a_chase_owed_to_her_walk_is_counted() {
    let mut events = DayEvents::over(calm(&[]), Vec::new());
    events.add(a_plan("dog_walker", Vec2::new(100.0, 100.0)));
    assert!(!events.has_a_pursuit());
    events.add(a_plan("charging_dog", Vec2::INF));
    assert!(events.has_a_pursuit());
}
