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

/// What leads him out is named by the test; the walk is the open ground's, or stops him where it is told to.
struct Leads {
    way: [(f64, f64); 2],
    stops: bool,
}

impl ports::WayFinder for Leads {
    fn way_out(
        &self,
        _world: &dyn WorldMap,
        from: Vec2,
        _her: Vec2,
        _beyond: f64,
        _mover: facts::Mover,
        _avoid: CellRect,
    ) -> Vec<Vec2> {
        self.way
            .iter()
            .map(|by| from + Vec2::new(by.0, by.1))
            .collect()
    }
    fn walk(
        &self,
        world: &dyn WorldMap,
        from: Vec2,
        points: &[Vec2],
        distance: f64,
        mover: facts::Mover,
    ) -> ports::Walked {
        let mut walked = ports::FakeWays::default().walk(world, from, points, distance, mover);
        if self.stops {
            walked.stopped = true;
        }
        walked
    }
    fn step(&self, _: &dyn WorldMap, from: Vec2, by: Vec2, _: facts::Mover) -> Vec2 {
        from + by
    }
    fn passable_at(&self, _: &dyn WorldMap, _: Vec2, _: facts::Mover) -> bool {
        unimplemented!("he asks for the way out, the walk and a step alone")
    }
    fn move_to(&self, _: &dyn WorldMap, _: Vec2, _: Vec2, _: facts::Mover) -> Vec2 {
        unimplemented!()
    }
    fn clear_line(
        &self,
        _: &dyn WorldMap,
        _: Vec2,
        _: Vec2,
        _: facts::Mover,
        _: &[base::Cell],
    ) -> bool {
        unimplemented!()
    }
    fn is_open_way(&self, _: &dyn WorldMap, _: Vec2, _: Vec2, _: facts::Mover) -> bool {
        unimplemented!()
    }
    fn path(&self, _: &dyn WorldMap, _: &ports::PathAsk) -> Vec<Vec2> {
        unimplemented!()
    }
    fn reaches(
        &self,
        _: &dyn WorldMap,
        _: Vec2,
        _: Vec2,
        _: facts::Mover,
        _: f64,
        _: &[base::Cell],
    ) -> bool {
        unimplemented!()
    }
    fn trim(&self, _: &dyn WorldMap, _: &[Vec2], _: facts::Mover) -> Vec<Vec2> {
        unimplemented!()
    }
}

/// A guard sent off at `here()`'s left post with her 200 px down, after `seconds` of walking as `leads` leads him.
fn led(
    street: &mut Street,
    guard: &mut FarGuard,
    leads: &'static Leads,
    seconds: f64,
) -> FarGuardSeen {
    for _ in 0..(seconds / STEP).round() as u32 {
        street.around(|around| {
            around.ways = leads;
            guard.walk_off(&row(), around, CellRect::default(), STEP);
        });
    }
    guard.seen().expect("she sees him")
}
fn sent(street: &mut Street) -> FarGuard {
    street.put_her(down(200.0));
    let mut guard = FarGuard::default();
    guard.send_off(Some(-1), here(), false, Some(street.her.place));
    guard
}

/// Sixty px to his left and then two hundred up the screen.
static BENT: Leads = Leads {
    way: [(-60.0, 0.0), (-60.0, -200.0)],
    stops: false,
};
/// The same, but something stops him in every step.
static STOPPED: Leads = Leads {
    way: [(-60.0, 0.0), (-60.0, -200.0)],
    stops: true,
};
/// A way that leads nowhere.
static NOWHERE: Leads = Leads {
    way: [(0.0, 0.0), (0.0, 0.0)],
    stops: false,
};

#[test]
fn he_follows_the_way_out_place_by_place_facing_along_it() {
    let mut street = Street::new();
    let mut guard = sent(&mut street);
    let post = guard.seen().expect("he walks").place;
    let off = led(&mut street, &mut guard, &BENT, 0.25);
    // Left is the fifth way of eight and up the screen the seventh: he is drawn the way he has turned.
    assert_eq!((off.heading, off.way), (Vec2::LEFT, 4));
    let on = led(&mut street, &mut guard, &BENT, 0.75);
    assert_eq!((on.heading, on.way), (Vec2::UP, 6));
    assert!(
        on.place.distance_to(post + Vec2::new(-60.0, -60.0)) < 3.0,
        "{:?}",
        on.place
    );
}

#[test]
fn where_something_stops_him_he_asks_the_way_anew_from_where_he_stands() {
    let mut street = Street::new();
    let mut guard = sent(&mut street);
    let post = guard.seen().expect("he walks").place;
    // Sixty to his left from wherever he is, over and over: he never comes to the way's bend.
    let on = led(&mut street, &mut guard, &STOPPED, 1.0);
    assert!(
        on.place.distance_to(post + Vec2::new(-120.0, 0.0)) < 3.0,
        "{:?}",
        on.place
    );
}

#[test]
fn with_no_way_to_walk_he_goes_on_straight_away_from_her() {
    let mut street = Street::new();
    let mut guard = sent(&mut street);
    let post = guard.seen().expect("he walks").place;
    let on = led(&mut street, &mut guard, &NOWHERE, 0.5);
    let away = (post - street.her.place).normalized();
    assert!(on.heading.dot(away) > 0.999);
    assert!(
        on.place.distance_to(post + away * 60.0) < 3.0,
        "{:?}",
        on.place
    );
    // She comes round beside him: he turns as he goes on.
    street.put_her(on.place + Vec2::new(200.0, 0.0));
    let turned = led(&mut street, &mut guard, &NOWHERE, 0.2);
    assert!(
        turned.heading.dot(Vec2::LEFT) > 0.99,
        "{:?}",
        turned.heading
    );
}

/// So that no picture of him turns to her for a frame before he walks off.
#[test]
fn he_faces_away_from_her_in_the_frame_he_is_sent_off() {
    let her = here() + Vec2::new(300.0, 150.0);
    let mut guard = FarGuard::default();
    guard.send_off(Some(-1), here(), false, Some(her));
    let seen = guard.seen().expect("he walks");
    assert!(seen.heading.dot(her.direction_to(seen.place)) > 0.999);
}

#[test]
fn he_is_drawn_from_where_he_was_a_step_ago_in_the_way_he_goes() {
    let mut street = Street::new();
    street.put_her(down(200.0));
    let mut guard = FarGuard::default();
    guard.send_off(Some(-1), here(), false, Some(street.her.place));
    let first = guard.seen().expect("he walks");
    assert_eq!(first.place_before, first.place);
    walks(&mut street, &mut guard, CellRect::default(), 0.5);
    let was = guard.seen().expect("he walks").place;
    walks(&mut street, &mut guard, CellRect::default(), 1.5 * STEP);
    let seen = guard.seen().expect("he walks");
    assert!(seen.place_before == was && seen.place != was);
    // Up the screen is the seventh way of eight.
    assert_eq!((first.way, seen.way), (6, 6));
}
