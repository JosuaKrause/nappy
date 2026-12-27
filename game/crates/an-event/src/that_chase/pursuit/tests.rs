use super::*;
use crate::Event;
use crate::that_chase::testing::*;
use ports::{EventWord, LiveEvent, SeenGround, Told};
use rows::{LethalSpec, NoticeSpec, PursuitSpec, WarningSpec};

const SPEED: f64 = 90.0;
const CATCH: f64 = 20.0;

fn standoff() -> f64 {
    base::pursuit::standoff(SPEED, CATCH)
}
/// It comes at 90 px a second and ends her day within 20 px, with a second of notice, as `how` says.
fn chaser(how: impl Fn(PursuitSpec) -> PursuitSpec, waits: bool) -> Rc<EventDef> {
    row_of(|d| {
        d.warning = WarningSpec::lasting(1.0);
        if waits {
            d.notice = Some(NoticeSpec::at(200.0));
        }
        d.pursuit = Some(how(PursuitSpec::at(SPEED)));
        d.lethal = LethalSpec::within(CATCH);
    })
}
/// It stands and waits, warns for a second within 200 px and then comes.
fn dog() -> Rc<EventDef> {
    chaser(|chase| chase.warning_for(1.0).standing(), true)
}
/// It comes on from its first step and lunges from its stand-off.
fn comer() -> Rc<EventDef> {
    chaser(|chase| chase, false)
}
fn gap(street: &Street, event: &Event) -> f64 {
    event.now().place.distance_to(street.her.place)
}
fn began(street: &Street) -> usize {
    told(street, |line| matches!(line, Told::PursuitBegan(_)))
}
fn catches(street: &Street, event: &Event) -> bool {
    event.ends_her_day_at(&street.ground, &street.ways, &street.her)
}

#[test]
fn it_notices_her_within_its_radius_along_a_clear_line_with_its_warning_whole_in_her_view() {
    let mut street = Street::new();
    let row = dog();
    for (away, notices) in [(200.5, false), (199.5, true)] {
        street.put_her(down(away));
        let mut event = made(&mut street, &row);
        street.step(&mut event, STEP);
        assert_eq!(event.now().is.telegraphing, notices, "{away}");
        if notices {
            assert_eq!(event.now().facing, Vec2::DOWN);
        }
    }
    street.put_her(down(100.0));
    wall_across(&mut street, 26..27);
    let mut event = made(&mut street, &row);
    street.step(&mut event, 0.5);
    assert!(event.now().is.waiting, "a wall stands between them");
    street.ways.shut.clear();
    // Its head is out of the top of her picture.
    let mut out = SeenGround::around(street.her.place);
    out.picture.position.y = (here().y() - 4.0) as f32;
    street.view = out;
    street.step(&mut event, 0.5);
    assert!(
        event.now().is.waiting,
        "she does not see all of its warning"
    );
    street.view = SeenGround::around(street.her.place);
    street.step(&mut event, STEP);
    assert!(event.now().is.telegraphing);
}

#[test]
fn walking_out_of_the_radius_is_safe_and_the_next_warning_begins_anew() {
    let mut street = Street::new();
    street.put_her(down(190.0));
    let mut event = made(&mut street, &dog());
    street.step(&mut event, 0.9);
    street.put_her(down(201.0));
    street.step(&mut event, 0.5);
    assert!(event.now().is.waiting);
    assert_eq!((event.now().place, began(&street)), (here(), 0));
    street.put_her(down(190.0));
    street.step(&mut event, 0.9);
    assert!(event.now().is.telegraphing, "a whole second again");
    street.step(&mut event, 0.2);
    assert!(event.now().is.chasing);
    assert_eq!(began(&street), 1);
    let warned = told(&street, |line| matches!(line, Told::PursuitWarned(_)));
    assert_eq!(warned, 1, "told once in its life");
}

#[test]
fn standing_in_the_warning_is_not_safe_and_it_comes_at_its_own_speed() {
    let mut street = Street::new();
    street.put_her(down(150.0));
    let mut event = made(&mut street, &dog());
    street.step(&mut event, 1.0 + STEP);
    let from = gap(&street, &event);
    street.step(&mut event, 0.5);
    assert!((from - gap(&street, &event) - SPEED * 0.5).abs() < 0.1);
    assert!(!event.now().is.at_her && !catches(&street, &event));
    street.step(&mut event, 1.3);
    assert!(event.now().is.at_her && catches(&street, &event));
    assert!(
        gap(&street, &event) < 1.5,
        "it stands on her and not past her"
    );
}

#[test]
fn only_her_running_shakes_it_off_and_not_while_it_warns() {
    let mut street = Street::new();
    street.put_her(down(190.0));
    let mut event = made(&mut street, &dog());
    street.her.run_excess = 1.0;
    street.step(&mut event, 0.99);
    assert!(event.now().is.telegraphing);
    street.step(&mut event, 0.2);
    street.her.run_excess = 0.0;
    street.step(&mut event, STEP);
    street.her.run_excess = 1.0;
    street.step(&mut event, tuning::PURSUIT_SHAKEN_OFF - 0.05);
    assert!(
        event.now().is.chasing,
        "a step at a walk began the count anew"
    );
    street.step(&mut event, 0.1);
    assert!(event.now().is.given_up);
    assert_eq!(event.now().phase, EventPhase::Leaving);
}

#[test]
fn a_recipe_that_forgets_her_run_begins_its_count_anew() {
    let mut street = Street::new();
    street.put_her(down(190.0));
    let mut event = made(&mut street, &dog());
    street.step(&mut event, 1.1);
    street.her.run_excess = 1.0;
    street.step(&mut event, 0.3);
    street.tell(&mut event, &EventWord::ForgetHerRun);
    street.step(&mut event, 0.3);
    assert!(event.now().is.chasing);
}

#[test]
fn how_long_it_holds_on_goes_by_how_it_came() {
    let row = |start| {
        chaser(
            move |chase: PursuitSpec| {
                let chase = chase.starting_by(start);
                if start == Start::SetsOffBesideHer {
                    chase.standing()
                } else {
                    chase
                }
            },
            false,
        )
    };
    for (start, holds_on) in [
        (Start::Notices, HOLDS_ON_FOR),
        (Start::ArrivesChasing, tuning::PURSUIT_SHAKEN_OFF),
        (Start::ChargesAtOnce, tuning::PURSUIT_SHAKEN_OFF),
        (Start::SetsOffBesideHer, tuning::PURSUIT_MIN_NOTICE),
    ] {
        let mut street = Street::new();
        street.put_her(down(600.0));
        street.her.run_excess = 1.0;
        let mut event = made(&mut street, &row(start));
        street.step(&mut event, holds_on - 0.05);
        assert!(!event.now().is.given_up, "{start:?}");
        street.step(&mut event, 0.1);
        assert!(event.now().is.given_up, "{start:?}");
    }
}

#[test]
fn one_that_comes_through_its_warning_lunges_from_its_stand_off_or_by_its_clock() {
    let mut street = Street::new();
    street.put_her(down(standoff() + 30.0));
    let mut event = made(&mut street, &comer());
    street.step(&mut event, 30.0 / SPEED - 2.0 * STEP);
    assert!(event.now().is.telegraphing && gap(&street, &event) > standoff());
    street.step(&mut event, 4.0 * STEP);
    assert!(event.now().is.chasing, "at its stand-off");
    street.put_her(down(standoff() + 500.0));
    let mut event = made(&mut street, &comer());
    street.step(&mut event, 0.95);
    assert!(event.now().is.telegraphing);
    street.step(&mut event, 0.1);
    assert!(!event.now().is.telegraphing, "its second is over");
}

#[test]
fn one_with_a_pace_for_its_warning_walks_and_holds_at_its_stand_off() {
    let mut street = Street::new();
    street.put_her(down(190.0));
    let row = chaser(|chase| chase.warning_for(1.0).walking_at(30.0), true);
    let mut event = made(&mut street, &row);
    street.step(&mut event, 0.5);
    assert!((event.now().place.distance_to(here()) - 15.0).abs() < 1.0);
    street.put_her(event.now().place + Vec2::new(0.0, standoff() + 2.0));
    street.step(&mut event, 0.4);
    assert!(event.now().is.telegraphing);
    assert!((gap(&street, &event) - standoff()).abs() < 0.01);
}

#[test]
fn one_put_down_beside_her_neither_lunges_early_nor_backs_off() {
    let row = chaser(|chase| chase.starting_by(Start::SetsOffBesideHer), false);
    let mut street = Street::new();
    street.put_her(down(standoff() - 15.0));
    let mut event = made(&mut street, &row);
    street.step(&mut event, 0.5);
    assert_eq!(event.now().place, here());
    street.put_her(down(standoff() + 10.0));
    street.step(&mut event, 0.4);
    assert!(
        (gap(&street, &event) - standoff()).abs() < 0.01,
        "follows at it"
    );
    assert!(event.now().is.telegraphing);
    assert_eq!(began(&street), 0, "his raised hand is a warning");
}

#[test]
fn a_lunge_a_wall_holds_back_waits_for_the_whole_stand_off() {
    let mut street = Street::new();
    street.view = SeenGround::around(here());
    street.put_her(down(standoff() - 20.0));
    // Between them, and no wall it could be stopped by: it stands where it is.
    wall_across(&mut street, 26..27);
    let mut event = made(&mut street, &comer());
    street.step(&mut event, 0.3);
    assert_eq!(
        (event.now().place, event.now().is.telegraphing),
        (here(), true)
    );
    let mut again = brought_back(&mut street, &event, &asked(&comer()));
    street.ways.shut.clear();
    for event in [&mut event, &mut again] {
        street.put_her(down(standoff() - 20.0));
        street.step(event, 2.0);
        assert!(
            event.now().is.telegraphing,
            "its clock stands while she is inside"
        );
        assert_eq!(event.now().place, here());
        street.put_her(down(standoff() + 1.0));
        street.step(event, 3.0 * STEP);
        assert!(event.now().is.chasing);
    }
}

#[test]
fn it_never_comes_through_a_wall_and_does_not_stand_running_against_it() {
    let mut street = Street::new();
    street.put_her(down(180.0));
    let mut event = made(&mut street, &dog());
    street.step(&mut event, 1.1);
    wall_across(&mut street, 28..29);
    // No sweep has come to an end, so nobody can say yet that there is no way.
    street.step(&mut event, 3.0);
    assert!(event.now().place.y() < 28.0 * 32.0 && !catches(&street, &event));
    assert!(event.now().is.chasing);
    // There is a way, longer than she can expect it by.
    let aside = event.now().place + Vec2::new(-32.0 * 9.0, 0.0);
    street.chase.round = vec![aside, aside + Vec2::new(0.0, 96.0), street.her.place];
    street.step(&mut event, STEP);
    assert_eq!(event.now().phase, EventPhase::Leaving);
    assert!(!event.now().is.given_up, "she has not outrun it");
}

/// A dog at a wall with a way round of `aside` tiles to the left and back, after it has looked for one.
fn at_a_wall(street: &mut Street, row: &Rc<EventDef>, aside: f64, looks: f64) -> Event {
    street.put_her(down(160.0));
    let mut event = made(street, row);
    street.step(&mut event, 1.7);
    wall_across(street, 27..28);
    let corner = event.now().place - Vec2::new(32.0 * aside, 0.0);
    street.chase.round = vec![corner, corner + Vec2::new(0.0, 40.0), street.her.place];
    street.step(&mut event, looks);
    event
}

#[test]
fn it_goes_round_by_a_short_way_she_sees_the_whole_of() {
    let mut street = Street::new();
    let event = at_a_wall(&mut street, &dog(), 1.5, LOOKS_ROUND_AFTER + 0.4);
    assert!(event.now().is.chasing);
    assert!(event.now().facing.x() < -0.9, "{:?}", event.now().facing);
    // The same way, out of her picture in its middle.
    let mut street = Street::new();
    street.view = SeenGround::around(down(80.0));
    let mut event = at_a_wall(&mut street, &dog(), 1.5, 0.4);
    let mut narrow = SeenGround::around(down(80.0));
    narrow.picture.position.x = (here().x() - 20.0) as f32;
    street.view = narrow;
    street.step(&mut event, 0.4);
    assert_eq!(
        event.now().phase,
        EventPhase::Running,
        "it looks for a second"
    );
    street.step(&mut event, 0.6);
    assert_eq!(event.now().phase, EventPhase::Leaving);
}

#[test]
fn a_man_out_of_a_vehicle_takes_a_way_twice_as_long() {
    let man = chaser(|chase| chase.starting_by(Start::SetsOffBesideHer), false);
    for (row, goes) in [(dog(), false), (man, true)] {
        let mut street = Street::new();
        let event = at_a_wall(&mut street, &row, 5.0, 1.1);
        assert_eq!(event.now().phase == EventPhase::Running, goes);
    }
}

#[test]
fn a_guard_who_walks_round_buildings_goes_however_far_it_is() {
    let row = chaser(
        |chase| chase.warning_for(1.0).standing().round_buildings(),
        true,
    );
    let mut street = Street::new();
    let event = at_a_wall(&mut street, &row, 9.0, 1.5);
    assert!(event.now().is.chasing && event.now().facing.x() < -0.9);
}

#[test]
fn one_set_on_her_by_what_she_did_comes_from_anywhere_round_what_is_shut() {
    let mut street = Street::new();
    street.put_her(down(700.0));
    let mut event = made(&mut street, &dog());
    let word = |her| EventWord::NoticeHer {
        her,
        notice: Some(0.5),
        stand: true,
    };
    street.chase.round = vec![here() + Vec2::new(300.0, 0.0), street.her.place];
    street.tell(&mut event, &word(street.her.place));
    street.step(&mut event, 0.4);
    assert_eq!(event.now().place, here(), "he stands with his hand up");
    street.step(&mut event, 0.5);
    assert!(event.now().is.chasing && event.now().place.x() > here().x());
    // Set on her inside his stand-off he lunges only from the whole of it.
    street.chase.round.clear();
    street.put_her(down(standoff() - 10.0));
    let mut event = made(&mut street, &dog());
    street.tell(&mut event, &word(street.her.place));
    street.step(&mut event, 1.5);
    assert!(event.now().is.telegraphing);
}

#[test]
fn what_it_was_doing_is_kept_while_it_is_out_of_the_world() {
    let mut street = Street::new();
    let row = dog();
    street.put_her(down(190.0));
    let mut event = made(&mut street, &row);
    street.step(&mut event, 1.1);
    street.her.run_excess = 1.0;
    street.step(&mut event, 0.2);
    let mut again = brought_back(&mut street, &event, &asked(&row));
    assert_eq!(again.save(), event.save());
    street.step(&mut again, 0.2);
    assert!(again.now().is.given_up, "she had run for a while");
    let mut street = Street::new();
    let event = at_a_wall(&mut street, &row, 9.0, 0.8);
    street.chase.round.clear();
    let state = event.save();
    let state = state.state_of("EventPursuit").expect("its state");
    assert!(
        number(state, "held_for").is_some_and(|held| held > 0.5),
        "{state:?}"
    );
    let again = brought_back(&mut street, &event, &asked(&row));
    assert_eq!(again.save(), event.save());
}
