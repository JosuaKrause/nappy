//! The doors of a day. A door's line is crossed eastward unless a test says otherwise. Which row an event is of says what
//! stands there: a hut, a quiet hut that takes nobody in, a boom, or somebody who stops her to talk.

use super::{EAST, Street};
use base::{Rect, Vec2, tuning};
use facts::EventId;
use ports::{EventWord, FakeLiveEvent, GuardNow, HerNow, HerOrder, LiveEvents, Told};

const HUT: &str = "dog_walker";
const QUIET: &str = "burnt_shell";
const BOOM: &str = "alley_mouse";
const TALKER: &str = "market_stall";

fn doors(event: &mut FakeLiveEvent) {
    let kind = event.now.row.id();
    if ![HUT, QUIET, BOOM, TALKER].contains(&kind) {
        return;
    }
    let is_a_hut = kind == HUT || kind == QUIET;
    event.now.guard = Some(GuardNow {
        is_a_boom: kind == BOOM,
        is_raised: kind == BOOM,
        moved_at: 0.0,
        detains_her: kind == HUT || kind == TALKER,
        detains_again: is_a_hut,
        inspects_her: is_a_hut,
        is_chatting: false,
        has_chatted: false,
        is_warning: false,
        is_gone: false,
        detain_distance: 60.0,
        detains_for: 2.0,
        feet: event.now.place,
    });
    event.now.reach.solid = 20.0;
}

/// A street with no picture taken, so the farthest hut of a door warns her.
fn a_street() -> Street {
    let mut street = Street::new(doors);
    street.view.picture = Rect::default();
    street.her_at(Vec2::new(0.0, 48.0));
    street
}

/// She walks from where she stands to `to` in one step.
fn walk(street: &mut Street, to: Vec2) {
    street.her_at(to);
    street.step(0.1);
}

/// She stands at `from`, then walks to `to`.
fn walk_from(street: &mut Street, from: Vec2, to: Vec2) {
    walk(street, from);
    walk(street, to);
}

/// The warning's whole time goes by with her standing.
fn wait_out_the_warning(street: &mut Street) {
    street.step(street.rows.charger_timing().warning() + 0.05);
}

fn crossed(street: &Street) -> Vec<(f64, bool)> {
    let of = |one: &Told| match one {
        Told::DoorCrossed { at, inspected, .. } => Some((at.x(), *inspected)),
        _ => None,
    };
    street.told.iter().filter_map(of).collect()
}

/// Who came out of a hut to go after her.
fn guards(street: &Street) -> Vec<EventId> {
    let living = street.manager.living();
    let is_the_guard = |id: &&EventId| {
        let row = &living.now(**id).expect("it lives").row;
        row.id() == street.rows.door_guard().id()
    };
    LiveEvents::ids(living)
        .iter()
        .filter(is_the_guard)
        .copied()
        .collect()
}

fn hand_is_up(street: &Street, id: EventId) -> bool {
    let now = street.manager.living().now(id).expect("it lives");
    now.guard.expect("a door").is_warning
}

fn notes(street: &mut Street) -> Vec<String> {
    street
        .trace
        .take()
        .into_iter()
        .map(|note| note.text)
        .collect()
}

fn detained(street: &Street) -> usize {
    let is = |one: &&HerOrder| matches!(one, HerOrder::Detain(_));
    street.orders.iter().filter(is).count()
}

#[test]
fn the_nearest_who_would_take_her_in_does_and_nobody_leaving_or_keeping_no_one() {
    let taken_by = |first: (&str, f64), second: (&str, f64)| {
        let mut street = a_street();
        let ids = [first, second].map(|(row, x)| street.spawn(row, Vec2::new(x, 48.0)));
        walk(&mut street, Vec2::new(300.0, 48.0));
        let living = street.manager.living();
        let holds = |id: &EventId| {
            living
                .now(*id)
                .and_then(|now| now.guard)
                .is_some_and(|g| g.is_chatting)
        };
        ids.map(|id| holds(&id))
    };
    assert_eq!(taken_by((HUT, 340.0), (HUT, 270.0)), [false, true]);
    assert_eq!(taken_by((HUT, 270.0), (HUT, 340.0)), [true, false]);
    assert_eq!(taken_by((BOOM, 300.0), (QUIET, 301.0)), [false, false]);
    assert_eq!(
        taken_by((HUT, 360.0), (HUT, 361.0)),
        [true, false],
        "60 px reaches her"
    );

    let mut street = a_street();
    let hut = street.spawn(HUT, Vec2::new(300.0, 48.0));
    street.tell(hut, EventWord::Retire);
    walk(&mut street, Vec2::new(290.0, 49.0));
    assert_eq!(detained(&street), 0);
}

/// Carried from `tests/test_events_chat.gd`: a talk starts within her reach and nowhere outside it, however near.
#[test]
fn a_talk_starts_only_within_her_reach() {
    for (off, starts) in [(59.5, 1), (60.5, 0)] {
        let mut street = a_street();
        street.spawn(TALKER, Vec2::new(300.0, 48.0));
        walk(&mut street, Vec2::new(300.0 - off, 48.0));
        assert_eq!(detained(&street), starts, "{off}");
    }
}

#[test]
fn one_who_stops_her_to_talk_has_it_once_and_hides_nothing() {
    let mut street = a_street();
    street.spawn(TALKER, Vec2::new(300.0, 48.0));
    walk(&mut street, Vec2::new(290.0, 48.0));
    assert_eq!(street.orders, [HerOrder::Detain(2.0)]);
    street.step(2.0);
    street.step(0.1);
    assert_eq!(detained(&street), 1);
    assert!(street.carried.is_empty(), "nobody is put down anywhere");
}

#[test]
fn a_hold_is_written_down_with_what_it_does_to_the_baby() {
    for (is_awake, ends) in [
        (
            true,
            format!("baby awake, meter +{:.0}", tuning::CHAT_EXCITEMENT),
        ),
        (false, "baby asleep, meter +0 (asleep)".to_owned()),
    ] {
        let mut street = a_street();
        street.spawn(HUT, Vec2::new(300.0, 48.0));
        street.her_at(Vec2::new(290.0, 48.0));
        street.her.baby_is_awake = is_awake;
        street.step(0.1);
        let notes = notes(&mut street);
        assert!(notes.iter().any(|one| one.ends_with(&ends)), "{notes:?}");
        assert!(street.told.contains(&Told::PlayerDetained(HUT)));
    }
}

#[test]
fn she_is_let_out_as_far_past_the_hut_as_she_stood_before_it_and_as_far_across() {
    let mut street = a_street();
    let hut = street.spawn(HUT, Vec2::new(300.0, 48.0));
    let talker = street.spawn(TALKER, Vec2::new(250.0, 90.0));
    walk(&mut street, Vec2::new(350.0, 53.0));
    street.orders.clear();
    street.step(0.1);
    assert!(street.carried.is_empty(), "the hold goes on");
    street.step(2.0);
    assert_eq!(
        street.carried,
        [
            HerOrder::TeleportTo(Vec2::new(250.0, 53.0)),
            HerOrder::ShowAfterInspection,
            HerOrder::ReleaseCameraFocus
        ]
    );
    assert!(
        street.her.is_held_at_a_door,
        "she was held as this step began"
    );
    assert!(street.told.contains(&Told::LetOutOfTheHold));
    assert!(street.told.contains(&Told::DoorCrossed {
        at: Vec2::new(300.0, 48.0),
        way: EAST,
        inspected: true
    }));
    let lines = notes(&mut street);
    let said = "2.0s, released on the west side";
    assert!(lines.iter().any(|one| one.ends_with(said)), "{lines:?}");
    // The jump is no walk through the door.
    assert_eq!(crossed(&street), [(300.0, true)]);
    // Who talks and stands in reach where she is let out stops her at once: only a hut waits for her to leave.
    let now = street.manager.living().now(talker).expect("it lives");
    assert!(now.guard.is_some_and(|guard| guard.is_chatting));
    street.step(2.0);
    street.step(0.1);
    assert_eq!(crossed(&street).len(), 1);
    assert!(
        notes(&mut street)
            .iter()
            .all(|one| !one.contains("walked through"))
    );
    assert_eq!(street.orders, [HerOrder::Detain(2.0)], "{hut:?}");
}

#[test]
fn let_out_in_the_reach_of_two_huts_she_is_taken_in_by_neither_until_she_has_left_it() {
    let mut street = a_street();
    street.spawn(HUT, Vec2::new(300.0, 48.0));
    street.spawn(HUT, Vec2::new(200.0, 48.0));
    walk(&mut street, Vec2::new(350.0, 48.0));
    assert_eq!(detained(&street), 1);
    street.step(2.0);
    // Let out 50 px from each.
    assert_eq!(street.her.place, Vec2::new(250.0, 48.0));
    street.step(0.1);
    assert_eq!(detained(&street), 1, "the one hold she came out of");
}

#[test]
fn a_boom_keeps_the_huts_of_its_line_from_taking_her_in_off_its_road() {
    let taken_at = |y: f64, hut_x: f64| {
        let mut street = a_street();
        street.spawn(BOOM, Vec2::new(300.0, 48.0));
        street.spawn(HUT, Vec2::new(hut_x, 90.0));
        walk(&mut street, Vec2::new(299.0, y));
        detained(&street) == 1
    };
    assert!(!taken_at(68.0, 300.0), "20 px across is the boom's road");
    assert!(taken_at(68.5, 300.0));
    assert!(!taken_at(68.0, 301.0), "1 px off its line is its own hut");
    assert!(taken_at(68.0, 301.5));
}

#[test]
fn walking_over_a_doors_line_is_told_with_the_boom_and_the_way_she_went() {
    let through = |row: &str, from: Vec2, to: Vec2| {
        let mut street = a_street();
        street.spawn(row, Vec2::new(300.0, 48.0));
        walk_from(&mut street, from, to);
        (crossed(&street), notes(&mut street))
    };
    let at = |x: f64, y: f64| Vec2::new(x, y);
    let (told, lines) = through(BOOM, at(290.0, 48.0), at(310.0, 48.0));
    assert_eq!(told, [(300.0, false)]);
    let said = "heading east — not inspected, the boom up";
    assert!(lines.iter().any(|one| one.ends_with(said)), "{lines:?}");
    let (_, lines) = through(BOOM, at(310.0, 48.0), at(290.0, 48.0));
    let said = "heading west — not inspected, the boom up";
    assert!(lines.iter().any(|one| one.ends_with(said)), "{lines:?}");
    assert_eq!(through(BOOM, at(290.0, 68.0), at(310.0, 68.0)).0.len(), 1);
    assert!(through(BOOM, at(290.0, 68.5), at(310.0, 68.5)).0.is_empty());
    assert!(through(BOOM, at(270.0, 48.0), at(290.0, 48.0)).0.is_empty());
    assert!(
        through(TALKER, at(290.0, 110.0), at(310.0, 110.0))
            .0
            .is_empty()
    );
    assert!(
        through(TALKER, at(290.0, 48.0), at(310.0, 48.0))
            .0
            .is_empty()
    );
    let (_, lines) = through(QUIET, at(290.0, 48.0), at(310.0, 48.0));
    let said = "heading east — not inspected";
    assert!(lines.iter().any(|one| one.ends_with(said)), "{lines:?}");
}

#[test]
fn a_door_whose_line_runs_across_names_its_ways_north_and_south() {
    let mut street = a_street();
    let row = street.row(BOOM);
    let south = Vec2::new(0.0, 1.0);
    street.spawn_row(&ports::Spawn::at(&row, Vec2::new(300.0, 100.0), south));
    walk_from(&mut street, Vec2::new(300.0, 90.0), Vec2::new(300.0, 110.0));
    walk(&mut street, Vec2::new(300.0, 90.0));
    let lines = notes(&mut street);
    let ways: Vec<&str> = lines
        .iter()
        .filter_map(|one| one.split_once("heading ").map(|(_, rest)| rest))
        .map(|rest| rest.split_once(' ').expect("a sentence").0)
        .collect();
    assert_eq!(ways, ["south", "north"]);

    let mut street = a_street();
    let row = street.row(HUT);
    street.spawn_row(&ports::Spawn::at(&row, Vec2::new(300.0, 100.0), south));
    walk(&mut street, Vec2::new(300.0, 90.0));
    street.step(2.0);
    let lines = notes(&mut street);
    assert!(
        lines
            .iter()
            .any(|one| one.ends_with("released on the south side")),
        "{lines:?}"
    );
}

/// She walks through the boom at x 300 with a quiet hut beside it on each side of her street.
fn warned_at_a_boom(street: &mut Street) -> (EventId, EventId) {
    street.spawn(BOOM, Vec2::new(300.0, 48.0));
    let near = street.spawn(QUIET, Vec2::new(300.0, 108.0));
    let far = street.spawn(QUIET, Vec2::new(300.0, -60.0));
    walk_from(street, Vec2::new(290.0, 48.0), Vec2::new(310.0, 48.0));
    street.step(0.1);
    (near, far)
}

#[test]
fn one_hut_warns_her_with_its_hand_up_and_its_guard_steps_out_on_her_side() {
    let mut street = a_street();
    let (near, far) = warned_at_a_boom(&mut street);
    street.step(0.1);
    assert!(hand_is_up(&street, far) && !hand_is_up(&street, near));
    let is_warned = |one: &&Told| matches!(one, Told::PursuitWarned("door_guard"));
    assert_eq!(street.told.iter().filter(is_warned).count(), 1, "told once");
    assert!(crossed(&street).is_empty(), "told as the warning is over");
    let said = format!(
        "warns her: back across within {:.1}s or a guard comes",
        street.rows.charger_timing().warning()
    );
    assert!(notes(&mut street).iter().any(|one| one.ends_with(&said)));
    wait_out_the_warning(&mut street);
    let [guard] = guards(&street)[..] else {
        panic!("one guard")
    };
    let living = street.manager.living();
    assert_eq!(
        living.now(guard).expect("he lives").place,
        Vec2::new(320.0, -60.0)
    );
    assert!(
        living
            .now(far)
            .and_then(|now| now.guard)
            .expect("a hut")
            .is_gone
    );
    assert_eq!(crossed(&street), [(300.0, false)]);
    // At the door she walked through, which a task goes by, and not at the hut that warned her.
    assert!(street.told.contains(&Told::DoorCrossed {
        at: Vec2::new(300.0, 48.0),
        way: EAST,
        inspected: false
    }));
    street.step(0.1);
    assert!(!hand_is_up(&street, far), "down again");
}

#[test]
fn the_guard_comes_as_long_after_as_a_charger_warns_and_from_the_side_she_is_on() {
    let mut street = a_street();
    street.spawn(HUT, Vec2::new(300.0, 120.0));
    street.spawn(BOOM, Vec2::new(300.0, 48.0));
    walk_from(&mut street, Vec2::new(310.0, 48.0), Vec2::new(290.0, 48.0));
    let warns_for = street.rows.charger_timing().warning();
    street.step(warns_for - 0.05);
    assert!(guards(&street).is_empty());
    street.step(0.1);
    let [guard] = guards(&street)[..] else {
        panic!("one guard")
    };
    let living = street.manager.living();
    assert_eq!(
        living.now(guard).expect("he lives").place,
        Vec2::new(280.0, 120.0)
    );
}

#[test]
fn the_warning_is_called_off_by_going_back_or_by_being_held_and_says_after_how_long() {
    let mut street = a_street();
    warned_at_a_boom(&mut street);
    street.told.clear();
    walk(&mut street, Vec2::new(290.0, 48.0));
    wait_out_the_warning(&mut street);
    assert!(guards(&street).is_empty() && crossed(&street).is_empty());
    assert!(
        !street
            .told
            .iter()
            .any(|one| matches!(one, Told::PursuitWarned(_)))
    );
    let lines = notes(&mut street);
    let said = "the crossing's warning is called off after 0.1s: she went back";
    assert!(lines.iter().any(|one| one == said), "{lines:?}");

    let mut street = a_street();
    warned_at_a_boom(&mut street);
    street.spawn(HUT, Vec2::new(420.0, 48.0));
    walk(&mut street, Vec2::new(380.0, 48.0));
    walk(&mut street, Vec2::new(381.0, 48.0));
    let lines = notes(&mut street);
    let said = "the crossing's warning is called off after 0.2s: she is held at a door";
    assert!(lines.iter().any(|one| one == said), "{lines:?}");
    wait_out_the_warning(&mut street);
    assert!(guards(&street).is_empty());
}

#[test]
fn every_door_walked_through_under_a_warning_is_told_with_it_unless_she_goes_back_through() {
    // Two booms further on, and the way back through the first of them.
    let told_after = |walks: &[f64]| {
        let mut street = a_street();
        warned_at_a_boom(&mut street);
        street.spawn(BOOM, Vec2::new(400.0, 48.0));
        street.spawn(BOOM, Vec2::new(500.0, 48.0));
        for &x in walks {
            walk(&mut street, Vec2::new(x, 48.0));
        }
        wait_out_the_warning(&mut street);
        crossed(&street)
            .into_iter()
            .map(|(x, _)| x)
            .collect::<Vec<_>>()
    };
    assert_eq!(told_after(&[410.0]), [300.0, 400.0]);
    assert_eq!(told_after(&[410.0, 510.0]), [300.0, 400.0, 500.0]);
    assert_eq!(told_after(&[410.0, 390.0]), [300.0]);
    // Back across the first calls the warning off, and the next one, through the first again, holds nothing of it.
    assert_eq!(told_after(&[410.0, 290.0, 310.0]), [300.0]);
}

/// Only the same door takes a held one off again: one across the other way, one on another line and one farther off than
/// the widest street is wide are each their own.
#[test]
fn a_door_beside_a_held_one_is_its_own() {
    let held_and_then = |place: Vec2, facing: Vec2, from: Vec2, to: Vec2| {
        let mut street = a_street();
        warned_at_a_boom(&mut street);
        street.spawn(BOOM, Vec2::new(400.0, 48.0));
        walk(&mut street, Vec2::new(410.0, 48.0));
        let row = street.row(BOOM);
        street.spawn_row(&ports::Spawn::at(&row, place, facing));
        // She is put down before it, which crosses nothing.
        let times = street.her.times_put_down + 1;
        street.her = HerNow::standing(from, EAST);
        street.her.times_put_down = times;
        street.step(0.1);
        walk(&mut street, to);
        wait_out_the_warning(&mut street);
        crossed(&street).len()
    };
    let south = Vec2::new(0.0, 1.0);
    let at = |x: f64, y: f64| Vec2::new(x, y);
    assert_eq!(
        held_and_then(at(420.0, 48.0), south, at(420.0, 40.0), at(420.0, 56.0)),
        3
    );
    assert_eq!(
        held_and_then(at(405.0, 148.0), EAST, at(400.0, 148.0), at(410.0, 148.0)),
        3
    );
    assert_eq!(
        held_and_then(at(400.0, 848.0), EAST, at(390.0, 848.0), at(410.0, 848.0)),
        3
    );
    assert_eq!(
        held_and_then(at(400.0, 112.0), EAST, at(410.0, 112.0), at(390.0, 112.0)),
        1
    );
}

#[test]
fn while_a_guard_is_after_her_no_door_warns_and_a_hut_that_takes_her_in_shakes_him_off() {
    let mut street = a_street();
    warned_at_a_boom(&mut street);
    wait_out_the_warning(&mut street);
    let [guard] = guards(&street)[..] else {
        panic!("one guard")
    };
    street.told.clear();
    walk(&mut street, Vec2::new(290.0, 48.0));
    assert_eq!(crossed(&street), [(300.0, false)], "told at once");
    assert!(
        !street
            .told
            .iter()
            .any(|one| matches!(one, Told::PursuitWarned(_)))
    );
    street.spawn(HUT, Vec2::new(200.0, 48.0));
    walk(&mut street, Vec2::new(210.0, 48.0));
    let now = street.manager.living().now(guard).expect("he lives");
    assert_eq!(now.phase, ports::EventPhase::Leaving);
    assert_eq!(now.ways, [now.place], "he gave up the chase");
}

/// He is told which hut he came out of and where, which is his way back in.
#[test]
fn the_guard_who_comes_out_of_a_hut_knows_it_for_his_door() {
    let mut street = a_street();
    warned_at_a_boom(&mut street);
    wait_out_the_warning(&mut street);
    let [guard] = guards(&street)[..] else {
        panic!("one guard")
    };
    let now = street.manager.living().now(guard).expect("he lives");
    assert_eq!(now.ways, [now.place], "his way back ends where he came out");
}

#[test]
fn the_hut_that_warns_is_the_farthest_she_sees_the_hand_of_and_else_the_nearest() {
    let hand_up_with = |picture: Rect| {
        let mut street = a_street();
        street.view.picture = picture;
        let (near, far) = warned_at_a_boom(&mut street);
        (hand_is_up(&street, near), hand_is_up(&street, far))
    };
    let all = Rect::at(Vec2::new(0.0, -200.0), Vec2::new(600.0, 400.0));
    let below = Rect::at(Vec2::new(0.0, 50.0), Vec2::new(600.0, 100.0));
    let elsewhere = Rect::at(Vec2::new(900.0, 0.0), Vec2::new(100.0, 100.0));
    assert_eq!(hand_up_with(all), (false, true));
    assert_eq!(hand_up_with(below), (true, false));
    assert_eq!(hand_up_with(elsewhere), (true, false));
    assert_eq!(hand_up_with(Rect::default()), (false, true));
}

/// Each of these stands farther off than the hut of the door's own line, and none of them warns her.
#[test]
fn only_a_standing_hut_of_the_doors_own_line_warns_her() {
    let south = Vec2::new(0.0, 1.0);
    for (row, place, facing, retired) in [
        (QUIET, Vec2::new(300.0, -140.0), south, false),
        (QUIET, Vec2::new(302.0, -140.0), EAST, false),
        (QUIET, Vec2::new(300.0, -948.0), EAST, false),
        (QUIET, Vec2::new(300.0, -140.0), EAST, true),
        (BOOM, Vec2::new(300.0, -140.0), EAST, false),
    ] {
        let mut street = a_street();
        let row = street.row(row);
        let other = street.spawn_row(&ports::Spawn::at(&row, place, facing));
        if retired {
            street.tell(other, EventWord::Retire);
        }
        let (_, far) = warned_at_a_boom(&mut street);
        assert!(hand_is_up(&street, far), "{place:?} {facing:?} {retired}");
    }
}
