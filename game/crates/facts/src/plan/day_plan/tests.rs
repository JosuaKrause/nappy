//! What a day's plan keeps of what it is made with.

use super::*;

fn no_calm() -> CalmAreas {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let map = CityDraft::new(&lattice, lattice.ground_rule()).finish();
    let today = Today::new(&map);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    CalmAreas::of(now, &[], 0, &[])
}

/// The region's doors are asked of the day's plan by what is sited while she walks, so a day has them as the escape's
/// city has its own.
#[test]
fn a_day_and_the_escape_hand_on_the_doors_they_were_made_with() {
    let doors = vec![Vec2::new(64.0, 96.0), Vec2::new(128.0, 96.0)];
    let day = DayPlan::new(
        Vec::new(),
        Gates::default(),
        doors.clone(),
        no_calm(),
        Vec::new(),
    );
    assert_eq!(day.doors(), doors);
    assert!(day.belongs_to_a_day());
    let escape = DayPlan::of_the_escape(Vec::new(), no_calm(), doors.clone());
    assert_eq!(escape.doors(), doors);
    assert!(!escape.belongs_to_a_day());
}
