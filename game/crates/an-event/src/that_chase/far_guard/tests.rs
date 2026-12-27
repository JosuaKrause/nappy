use super::*;
use crate::that_chase::testing::*;
use rows::{LethalSpec, PursuitSpec};
use std::rc::Rc;

fn row() -> Rc<EventDef> {
    row_of(|d| {
        d.pursuit = Some(PursuitSpec::at(120.0));
        d.lethal = LethalSpec::within(20.0);
    })
}
fn walks(street: &mut Street, guard: &mut FarGuard, keeps_off: CellRect, seconds: f64) {
    for _ in 0..(seconds / STEP) as u32 {
        street.around(|around| guard.walk_off(&row(), around, keeps_off, STEP));
    }
}

#[test]
fn he_stands_until_he_is_sent_off_and_goes_only_once() {
    let mut street = Street::new();
    let mut guard = FarGuard::default();
    walks(&mut street, &mut guard, CellRect::default(), 0.5);
    assert!(!guard.has_left() && guard.seen().is_none());
    guard.send_off(Some(-1), here(), true, None);
    let post = here() + event_boxes::guard_post_offset(true, -1);
    let seen = guard.seen().expect("he walks");
    assert_eq!(
        (seen.place, seen.heading),
        (post, Vec2::LEFT),
        "from his post"
    );
    guard.send_off(Some(1), here(), true, None);
    assert_eq!(guard.seen(), Some(seen));
    let mut nobody = FarGuard::default();
    nobody.send_off(None, here(), true, None);
    assert!(nobody.has_left() && nobody.seen().is_none());
}

#[test]
fn he_goes_at_his_partners_pace_and_is_gone_once_she_cannot_see_him() {
    let mut street = Street::new();
    street.put_her(down(200.0));
    let mut guard = FarGuard::default();
    guard.send_off(Some(-1), here(), false, Some(street.her.place));
    let from = guard.seen().expect("he walks").place;
    walks(&mut street, &mut guard, CellRect::default(), 1.0);
    let seen = guard.seen().expect("she could see him");
    assert!((seen.place.distance_to(from) - 120.0).abs() < 2.5);
    assert!((seen.travelled - 120.0).abs() < 2.5 && seen.heading.y() < -0.99);
    let left = tuning::OUT_OF_SIGHT - seen.place.distance_to(street.her.place);
    walks(
        &mut street,
        &mut guard,
        CellRect::default(),
        left / 120.0 - 0.1,
    );
    assert!(guard.seen().is_some());
    walks(&mut street, &mut guard, CellRect::default(), 0.2);
    assert!(guard.has_left() && guard.seen().is_none());
}

#[test]
fn where_no_way_leads_out_he_goes_straight_from_her_and_never_onto_the_barrier() {
    let mut street = Street::new();
    let mut guard = FarGuard::default();
    // Nobody is there: he goes on the way he faces, for as long as whoever leaves does.
    guard.send_off(Some(1), here(), false, None);
    street.around(|around| {
        around.her = None;
        for _ in 0..(5.9 / STEP) as u32 {
            guard.walk_off(&row(), around, CellRect::default(), STEP);
        }
        assert!(guard.seen().is_some_and(|seen| seen.place.y() > 1400.0));
        for _ in 0..12 {
            guard.walk_off(&row(), around, CellRect::default(), STEP);
        }
        assert!(guard.seen().is_none());
    });
    let mut guard = FarGuard::default();
    guard.send_off(Some(1), here(), false, None);
    let stands = guard.seen().expect("he walks");
    street.around(|around| {
        around.her = None;
        guard.walk_off(&row(), around, CellRect::new(0, 0, 60, 60), STEP);
    });
    let seen = guard.seen().expect("he walks");
    assert_eq!((seen.place, seen.heading), (stands.place, stands.heading));
}
