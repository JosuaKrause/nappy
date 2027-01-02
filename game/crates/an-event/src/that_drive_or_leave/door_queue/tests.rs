use super::*;
use crate::that_drive_or_leave::testing::{STEP, Town, walker};
use facts::EventId;
use ports::{DoorIn, EventWord, LiveEvent};

/// He walks to the right at 60 px a second toward a door past the hut, which stands 200 px ahead.
fn on_his_way(town: &mut Town) -> (crate::Event, Vec2, GateId) {
    let (from, hut) = (town.past(1, 0.0), GateId(3));
    let stands_at = from + Vec2::new(200.0, 0.0);
    town.put_her(from + Vec2::new(0.0, 60.0));
    town.street.huts.open_for_the_day(&[(hut, stands_at)]);
    town.street.huts.huts_seen_from = 150.0;
    let mut event = town.event(&walker(|_| {}), &[from, from + Vec2::new(900.0, 0.0)]);
    let door = DoorIn {
        door: from + Vec2::new(900.0, 0.0),
        inward: Vec2::UP,
        through: Some(hut),
    };
    town.street.tell(&mut event, &EventWord::GoInAt(door));
    (event, stands_at, hut)
}

#[test]
fn he_waits_his_turn_stands_inside_and_comes_out_on_the_far_side() {
    let mut town = Town::new();
    let (mut event, hut_at, hut) = on_his_way(&mut town);
    let other = InLine::Event(EventId {
        seat: 9,
        filling: 1,
    });
    town.street.huts.join(hut, other);
    town.steps(&mut event, 240);
    let short = WALKER_DOOR_STOP_DISTANCE + WALKER_DOOR_QUEUE_SPACING;
    let gap = hut_at.x() - event.now().place.x();
    assert!(
        gap <= short && gap > short - 1.1,
        "second in the line: {gap}"
    );
    town.street.huts.leave(hut, other);
    town.steps(&mut event, 1);
    assert_eq!(event.now().place, hut_at, "he is inside");
    let travelled = event.seen().travelled;
    town.steps(&mut event, (WALKER_DOOR_HOLD_SECONDS / STEP) as u32 - 1);
    assert_eq!(event.now().place, hut_at);
    town.steps(&mut event, 2);
    let out = event.now().place.x() - hut_at.x();
    assert!(
        (WALKER_DOOR_STOP_DISTANCE..WALKER_DOOR_STOP_DISTANCE + 2.1).contains(&out),
        "{out}"
    );
    assert!((event.seen().travelled - travelled - gap - out).abs() < 0.01);
    assert!(town.street.huts.inside.is_empty() && town.street.huts.lines.is_empty());
    // He is on his way and joins the line behind him no second time.
    town.steps(&mut event, 120);
    assert!(event.now().place.x() > hut_at.x() + 150.0 && town.street.huts.lines.is_empty());
}

fn leaves(town: &mut Town, event: &mut crate::Event) -> Option<GateId> {
    town.street
        .around(|around| event.leave_the_world(&mut around.on))
}

#[test]
fn whoever_takes_him_out_of_the_world_is_told_which_line_he_stands_in() {
    let mut town = Town::new();
    let (mut event, _, hut) = on_his_way(&mut town);
    town.steps(&mut event, 1);
    assert_eq!(
        leaves(&mut town, &mut event),
        None,
        "he does not see it yet"
    );
    town.steps(&mut event, 120);
    assert_eq!(leaves(&mut town, &mut event), Some(hut));
}

#[test]
fn out_of_the_hut_he_is_still_its_until_he_is_well_clear() {
    let mut town = Town::new();
    let (mut event, hut_at, hut) = on_his_way(&mut town);
    while event.now().place.x() <= hut_at.x() {
        town.steps(&mut event, 1);
    }
    let mut clear_at = None;
    let mut event2 = event;
    while event2.now().place.x() < hut_at.x() + 200.0 {
        let held = leaves(&mut town, &mut event2);
        let off = event2.now().place.x() - hut_at.x();
        if off > 0.0 && held.is_none() {
            clear_at = Some(off);
            break;
        }
        assert!(off <= 0.0 || held == Some(hut));
        town.steps(&mut event2, 1);
    }
    let off = clear_at.expect("he is clear of it");
    assert!((96.0..99.0).contains(&off), "{off}");
}

#[test]
fn of_two_huts_ahead_he_waits_at_the_nearer() {
    let mut town = Town::new();
    let from = town.past(1, 0.0);
    town.put_her(from + Vec2::new(0.0, 60.0));
    let (near, far) = (GateId(1), GateId(2));
    town.street.huts.open_for_the_day(&[
        (near, from + Vec2::new(60.0, 0.0)),
        (far, from + Vec2::new(120.0, 0.0)),
    ]);
    town.street.huts.huts_seen_from = 150.0;
    let mut event = town.event(&walker(|_| {}), &[from, from + Vec2::new(900.0, 0.0)]);
    let door = DoorIn {
        door: from + Vec2::new(900.0, 0.0),
        inward: Vec2::UP,
        through: None,
    };
    town.street.tell(&mut event, &EventWord::GoInAt(door));
    town.steps(&mut event, 2);
    assert_eq!(leaves(&mut town, &mut event), Some(near));
}

#[test]
fn a_corner_that_takes_him_past_a_hut_gives_back_his_place_in_its_line() {
    let mut town = Town::new();
    let from = town.past(1, 0.0);
    town.put_her(from + Vec2::new(0.0, 60.0));
    let hut = GateId(3);
    (town.street.huts).open_for_the_day(&[(hut, from + Vec2::new(200.0, 0.0))]);
    town.street.huts.huts_seen_from = 150.0;
    town.street.huts.huts_within = Some(20.0);
    let corner = from + Vec2::new(90.0, 0.0);
    let route = [from, corner, corner + Vec2::new(0.0, 300.0)];
    let mut event = town.event(&walker(|_| {}), &route);
    let door = DoorIn {
        door: corner,
        inward: Vec2::UP,
        through: None,
    };
    town.street.tell(&mut event, &EventWord::GoInAt(door));
    town.steps(&mut event, 70);
    assert_eq!(town.street.huts.lines.len(), 1, "he joins as he sees it");
    town.steps(&mut event, 60);
    assert!(event.now().place.y() > from.y());
    assert!(town.street.huts.lines.is_empty());
    assert_eq!(leaves(&mut town, &mut event), None);
}

#[test]
fn out_of_the_hut_he_is_drawn_again_on_its_far_side() {
    let mut town = Town::new();
    let hut = GateId(3);
    let from = town.past(1, 0.0);
    (town.street.huts).open_for_the_day(&[(hut, from + Vec2::new(10.0, 0.0))]);
    town.street.huts.huts_seen_from = 150.0;
    let row = walker(|_| {});
    let mut core = ports::FakeCore::of(&row, from);
    core.heading = Vec2::RIGHT;
    let mut queue = DoorQueue::default();
    town.street.around(|around| {
        // He joins and is at the door at once, goes in, and waits inside.
        queue.holds_still(&mut core, around, STEP);
        queue.holds_still(&mut core, around, STEP);
        assert!(core.is_inside);
        queue.holds_still(&mut core, around, WALKER_DOOR_HOLD_SECONDS);
    });
    assert!(!core.is_inside);
    let out = from + Vec2::new(10.0 + WALKER_DOOR_STOP_DISTANCE, 0.0);
    assert_eq!(core.place, out);
}

/// A hut's middle lies beside the line of whoever comes to it.
#[test]
fn he_comes_out_on_the_line_he_walks_on_and_does_not_step_aside_to_it() {
    let mut town = Town::new();
    let (mut event, hut_at, hut) = on_his_way(&mut town);
    let line = hut_at.y();
    let beside = hut_at + Vec2::new(0.0, 20.0);
    town.street.huts.open_for_the_day(&[(hut, beside)]);
    while event.now().place != beside {
        town.steps(&mut event, 1);
    }
    while event.now().is.inside {
        town.steps(&mut event, 1);
    }
    while event.now().place.x() < hut_at.x() + 150.0 {
        assert_eq!(event.now().place.y(), line);
        town.steps(&mut event, 1);
    }
}
