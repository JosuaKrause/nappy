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
    eprintln!(
        "ZZ {:?} {:?} {:?} {} {:?}",
        event.now().phase,
        event.now().facing,
        event.now().place,
        row.notice_within(),
        event.now().is
    );
    assert!(event.now().is.chasing && event.now().facing.x() < -0.9);
}

/// **The roadblock's guard follows her round the corner**: his hunting row is one that walks round a house, however far
/// round that is, so that turning the next corner is no way past him.
#[test]
fn the_roadblocks_guard_goes_round_the_house_after_her() {
    let mut street = Street::new();
    let row = street.rows.escape_roadblock().clone();
    street.put_her(down(160.0));
    let mut event = made(&mut street, &row);
    for _ in 0..100 {
        if event.now().is.chasing {
            break;
        }
        street.step(&mut event, 0.1);
    }
    wall_across(&mut street, 27..28);
    let corner = event.now().place - Vec2::new(32.0 * 9.0, 0.0);
    street.chase.round = vec![corner, corner + Vec2::new(0.0, 40.0), street.her.place];
    street.step(&mut event, LOOKS_ROUND_AFTER + 0.4);
    assert!(event.now().is.chasing);
    assert!(event.now().facing.x() < -0.9, "{:?}", event.now().facing);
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

/// Asked of the pursuit itself, on a stand-in core at `here()`: whether a way of `tiles` tiles is short where she is
/// `straight` tiles off.
fn is_short(row: &Rc<EventDef>, straight: u32, tiles: u32) -> bool {
    let mut street = Street::new();
    let core = ports::FakeCore::of(row, here());
    // Down, across and up again: each tile past the straight ones is half a tile down and half a tile up.
    let aside = 16.0 * f64::from(tiles - straight);
    let her = here() + Vec2::new(32.0 * f64::from(straight) + 1.0, 0.0);
    street.chase.round = vec![down(aside), her + Vec2::new(0.0, aside), her];
    street.around(|around| Pursuit::is_a_short_way(&core, around))
}

#[test]
fn a_way_round_is_short_up_to_twice_the_straight_one_and_six_tiles_longer_at_the_most() {
    let man = chaser(|chase| chase.starting_by(Start::SetsOffBesideHer), false);
    for (row, straight, most) in [(dog(), 5, 10), (dog(), 10, 16), (man.clone(), 5, 20)] {
        assert!(is_short(&row, straight, most), "{straight}");
        assert!(!is_short(&row, straight, most + 1), "{straight}");
    }
    assert!(is_short(&man, 10, 32) && !is_short(&man, 10, 33));
    // With no way at all none is short.
    let mut street = Street::new();
    let core = ports::FakeCore::of(&dog(), here());
    assert!(!street.around(|around| Pursuit::is_a_short_way(&core, around)));
}

#[test]
fn she_has_to_see_him_and_the_whole_of_his_way() {
    let mut street = Street::new();
    let core = ports::FakeCore::of(&dog(), here());
    street.chase.round = vec![down(64.0), down(128.0)];
    street.view = SeenGround::around(down(64.0));
    assert!(street.around(|around| Pursuit::she_sees_it_whole(&core, around)));
    // His own place just out of the top of her picture, every place of the way in it.
    street.view.picture.position.y = (here().y() + 8.0) as f32;
    assert!(!street.around(|around| Pursuit::she_sees_it_whole(&core, around)));
}

#[test]
fn once_she_is_in_a_clear_line_again_it_comes_straight_and_not_round() {
    let mut street = Street::new();
    let mut event = at_a_wall(&mut street, &dog(), 1.5, LOOKS_ROUND_AFTER + 0.4);
    assert!(event.now().facing.x() < -0.9);
    street.ways.shut.clear();
    // A long way off to the side, which it would not take if it were still going round.
    let aside = event.now().place - Vec2::new(32.0 * 9.0, 0.0);
    street.chase.round = vec![aside, aside + Vec2::new(0.0, 96.0), street.her.place];
    street.step(&mut event, 2.0 * STEP);
    let toward = event.now().place.direction_to(street.her.place);
    assert!(
        event.now().facing.dot(toward) > 0.99,
        "{:?}",
        event.now().facing
    );
    assert!(event.now().is.chasing);
}

#[test]
fn a_held_lunge_with_a_way_it_would_take_goes_on_holding() {
    // Straight to her, which is as short as a way can be, or nine tiles aside and back.
    for (aside, holds) in [(0.0, true), (9.0, false)] {
        let mut street = Street::new();
        street.put_her(down(standoff() - 20.0));
        wall_across(&mut street, 26..27);
        let corner = here() - Vec2::new(32.0 * aside, 0.0);
        street.chase.round = vec![corner, street.her.place];
        let mut event = made(&mut street, &comer());
        street.step(&mut event, 3.0);
        assert_eq!(event.now().phase < EventPhase::Leaving, holds, "{aside}");
    }
}

#[test]
fn a_held_lunge_does_not_come_through_the_wall_from_the_whole_stand_off() {
    let mut street = Street::new();
    street.put_her(down(standoff() - 20.0));
    wall_across(&mut street, 26..27);
    let mut event = made(&mut street, &comer());
    street.step(&mut event, 0.2);
    // Farther than the stand-off and the wall still between them.
    street.put_her(down(standoff() + 20.0));
    street.step(&mut event, 2.0 * STEP);
    assert!(event.now().is.telegraphing);
    // Its notice runs out all the same once she is that far off, and it is after her.
    street.step(&mut event, 1.0);
    assert!(event.now().is.chasing && !event.now().is.telegraphing);
    assert!(!catches(&street, &event));
}

#[test]
fn one_that_first_notices_her_inside_its_stand_off_holds_its_lunge() {
    let row = chaser(
        |chase| chase.starting_by(Start::SetsOffBesideHer).standing(),
        true,
    );
    let mut street = Street::new();
    street.put_her(down(standoff() - 10.0));
    let mut event = made(&mut street, &row);
    street.step(&mut event, 0.3);
    assert!(event.now().is.telegraphing);
    street.put_her(down(standoff() + 1.0));
    street.step(&mut event, 2.0 * STEP);
    assert!(event.now().is.chasing, "as she is back at the whole of it");
}

#[test]
fn one_that_holds_still_through_its_telegraph_neither_turns_nor_comes() {
    let row = row_of(|d| {
        d.warning = WarningSpec::lasting(1.0).holding_still();
        d.pursuit = Some(PursuitSpec::at(SPEED));
        d.lethal = LethalSpec::within(CATCH);
    });
    let mut street = Street::new();
    street.put_her(here() + Vec2::new(300.0, 0.0));
    let mut event = made(&mut street, &row);
    street.step(&mut event, 0.9);
    assert_eq!(
        (event.now().place, event.now().facing),
        (here(), Vec2::DOWN)
    );
    street.step(&mut event, 0.3);
    assert!(event.now().place.x() > here().x());
}

/// Chasing from the step it is made in.
fn sent() -> Rc<EventDef> {
    row_of(|d| {
        d.warning = WarningSpec::lasting(0.0);
        d.pursuit = Some(PursuitSpec::at(SPEED).starting_by(Start::ArrivesChasing));
        d.lethal = LethalSpec::within(CATCH);
    })
}

/// One step of the whole event that lasts `delta` seconds.
fn one_step_of(street: &mut Street, event: &mut Event, delta: f64) {
    event.mind_her(&street.her);
    street.around(|around| event.step(around, delta));
}

#[test]
fn it_comes_to_her_and_not_past_her_and_stands_within_a_pixel_of_her() {
    let mut street = Street::new();
    street.put_her(down(10.0));
    let mut event = made(&mut street, &sent());
    one_step_of(&mut street, &mut event, 0.5);
    assert_eq!(event.now().place, street.her.place);
    street.put_her(down(10.0) + Vec2::new(0.5, 0.0));
    one_step_of(&mut street, &mut event, STEP);
    assert_eq!(event.now().place, down(10.0));
}

#[test]
fn it_turns_to_her_as_it_notices_her_and_keeps_facing_her() {
    for row in [dog(), sent()] {
        let mut street = Street::new();
        street.put_her(here() + Vec2::new(150.0, 0.0));
        let mut event = made(&mut street, &row);
        street.step(&mut event, STEP);
        assert_eq!(event.now().facing, Vec2::RIGHT);
        street.put_her(event.now().place + Vec2::new(0.0, -150.0));
        street.step(&mut event, STEP);
        assert_eq!(event.now().facing, Vec2::UP);
    }
}

#[test]
fn its_warning_is_told_in_the_step_it_notices_her() {
    let warned = |street: &Street| told(street, |line| matches!(line, Told::PursuitWarned(_)));
    let mut street = Street::new();
    street.put_her(down(150.0));
    let mut event = made(&mut street, &dog());
    street.step(&mut event, STEP);
    assert_eq!((warned(&street), began(&street)), (1, 0));
    // A man put down beside her with his hand up is a warning as well.
    let man = chaser(
        |chase| chase.starting_by(Start::SetsOffBesideHer).standing(),
        false,
    );
    let mut street = Street::new();
    street.put_her(down(150.0));
    let mut event = made(&mut street, &man);
    street.step(&mut event, 0.2);
    assert_eq!((warned(&street), began(&street)), (1, 0));
}

#[test]
fn one_beside_her_follows_at_its_chase_speed_and_not_at_its_pace_for_a_warning() {
    let man = chaser(
        |chase| chase.starting_by(Start::SetsOffBesideHer).walking_at(30.0),
        false,
    );
    let mut street = Street::new();
    street.put_her(down(standoff() + 100.0));
    let mut event = made(&mut street, &man);
    street.step(&mut event, 0.5);
    assert!((event.now().place.distance_to(here()) - SPEED * 0.5).abs() < 0.1);
}

#[test]
fn one_set_on_her_is_owed_the_notice_of_a_pursuer_before_her_running_ends_it() {
    let mut street = Street::new();
    street.put_her(down(600.0));
    let mut event = made(&mut street, &dog());
    let word = EventWord::NoticeHer {
        her: street.her.place,
        notice: Some(0.5),
        stand: false,
    };
    street.tell(&mut event, &word);
    street.her.run_excess = 1.0;
    street.step(&mut event, tuning::PURSUIT_MIN_NOTICE - 0.05);
    assert!(!event.now().is.given_up);
    street.step(&mut event, 0.1);
    assert!(event.now().is.given_up);
}

#[test]
fn ground_it_makes_puts_the_clock_of_being_stuck_back() {
    let mut street = Street::new();
    street.put_her(down(180.0));
    let mut event = made(&mut street, &dog());
    street.step(&mut event, 1.1);
    let aside = here() - Vec2::new(32.0 * 20.0, 0.0);
    street.chase.round = vec![aside, aside + Vec2::new(0.0, 96.0), street.her.place];
    let row = base::floats::floori(event.now().place.y() / 32.0) as i32 + 1;
    wall_across(&mut street, row..row + 1);
    for _ in 0..3 {
        // Against the wall for most of the time it would take to let go, then a moment of open ground.
        street.step(&mut event, 0.8);
        street.ways.shut.clear();
        street.step(&mut event, 3.0 * STEP);
        let row = base::floats::floori(event.now().place.y() / 32.0) as i32 + 1;
        wall_across(&mut street, row..row + 1);
    }
    assert!(event.now().is.chasing);
    assert_eq!(event.now().phase, EventPhase::Running);
}

#[test]
fn a_chaser_is_at_her_only_within_its_lunge_and_past_its_warning() {
    let lunge = CATCH + 12.0;
    let lunges = chaser(
        move |chase| chase.starting_by(Start::ArrivesChasing).lunging_from(lunge),
        false,
    );
    for (away, at_her) in [(lunge + 1.0, true), (lunge + 2.0, false)] {
        let mut street = Street::new();
        street.put_her(down(away));
        let mut event = made(&mut street, &lunges);
        // One step of 1.5 px: then she is half a pixel inside its lunge, or half a pixel out of it.
        street.step(&mut event, STEP);
        assert_eq!(event.now().is.at_her, at_her, "{away}");
    }
    // Through its warning it is not, however near she stands.
    let mut street = Street::new();
    street.put_her(down(10.0));
    let man = chaser(
        |chase| chase.starting_by(Start::SetsOffBesideHer).standing(),
        false,
    );
    let mut event = made(&mut street, &man);
    street.step(&mut event, 0.2);
    assert!(event.now().is.telegraphing && !event.now().is.at_her);
}

#[test]
fn neither_a_man_who_stops_her_nor_one_after_a_passer_by_is_at_her() {
    let stops = row_of(|d| {
        d.warning = WarningSpec::lasting(0.0);
        d.pursuit = Some(
            PursuitSpec::at(SPEED)
                .starting_by(Start::ArrivesChasing)
                .stopping_her_for(20.0),
        );
        d.field = rows::FieldSpec::of(10.0, CATCH, 150.0);
    });
    let taker = row_of(|d| {
        d.warning = WarningSpec::lasting(0.0);
        d.pursuit = Some(
            PursuitSpec::at(SPEED)
                .starting_by(Start::ArrivesChasing)
                .after_a_passer_by(&rows::TakeSpec::a_passer_by()),
        );
        d.lethal = LethalSpec::within(CATCH);
    });
    for row in [stops, taker] {
        let mut street = Street::new();
        street.put_her(down(10.0));
        // Somebody for the one who takes a passer-by to run at, or he would be on his way back at once.
        let coat = base::Color {
            r: 0.0,
            g: 0.0,
            b: 0.0,
            a: 1.0,
        };
        street.view = SeenGround::around(here());
        street.crowd.walkers = vec![(ports::WalkerId(1), down(-100.0), coat)];
        let mut event = made(&mut street, &row);
        street.step(&mut event, 2.0 * STEP);
        assert!(event.now().phase < EventPhase::Leaving && !event.now().is.at_her);
    }
}

#[test]
fn a_man_who_takes_a_passer_by_does_not_turn_to_her_as_he_gets_out() {
    let taker = row_of(|d| {
        d.warning = WarningSpec::lasting(1.0);
        d.pursuit = Some(
            PursuitSpec::at(SPEED)
                .starting_by(Start::SetsOffBesideHer)
                .standing()
                .after_a_passer_by(&rows::TakeSpec::a_passer_by()),
        );
    });
    let mut street = Street::new();
    street.put_her(here() + Vec2::new(150.0, 0.0));
    let mut event = made(&mut street, &taker);
    let at = down(-40.0);
    let vehicle = street.others.stand(ports::EventNow::standing(&taker, at));
    street.tell(&mut event, &EventWord::GotOutOf { vehicle, at });
    assert_eq!(event.now().facing, Vec2::DOWN);
}

/// It comes on while the way is still short, though her view has gone on from it, or while she sees the whole of it,
/// however long it is; and lets go once it is long and unseen. That is being shut off and not being outrun.
#[test]
fn on_its_way_round_it_lets_go_only_once_the_way_is_long_and_unseen() {
    for (aside, is_seen, lets_go) in [(1.5, false, false), (9.0, false, true), (9.0, true, false)] {
        let mut street = Street::new();
        street.view = SeenGround::around(down(80.0));
        let mut event = at_a_wall(&mut street, &dog(), 1.5, LOOKS_ROUND_AFTER + 0.4);
        assert_eq!(event.now().phase, EventPhase::Running);
        // Her picture holds the whole of the way, or nothing of it.
        let over = if is_seen {
            event.now().place - Vec2::new(144.0, 0.0)
        } else {
            here() + Vec2::new(900.0, 0.0)
        };
        street.view = SeenGround::around(over);
        let aside = event.now().place - Vec2::new(32.0 * aside, 0.0);
        street.chase.round = vec![aside, aside + Vec2::new(0.0, 40.0), street.her.place];
        street.step(&mut event, 3.0 * STEP);
        assert_eq!(
            event.now().phase == EventPhase::Leaving,
            lets_go,
            "{is_seen}"
        );
        assert!(!event.now().is.given_up);
    }
}

/// Set on her inside its stand-off behind a wall, it trails at its chase's speed once she is farther, not at the pace
/// of its warning, or it would begin its chase from far back.
#[test]
fn a_held_one_follows_her_at_its_chase_speed_and_not_at_its_pace_for_a_warning() {
    let row = chaser(|chase| chase.warning_for(1.0).walking_at(30.0), true);
    let mut street = Street::new();
    street.put_her(down(standoff() - 20.0));
    wall_across(&mut street, 26..27);
    let mut event = made(&mut street, &row);
    let word = EventWord::NoticeHer {
        her: street.her.place,
        notice: Some(1.0),
        stand: false,
    };
    street.tell(&mut event, &word);
    street.step(&mut event, STEP);
    assert_eq!(event.now().place, here());
    street.put_her(down(standoff() + 60.0));
    street.step(&mut event, 0.3);
    let went = event.now().place.distance_to(here());
    assert!((went - SPEED * 0.3).abs() < 2.0, "{went}");
    assert!(event.now().is.telegraphing);
}

#[test]
fn one_set_on_her_forgets_the_way_it_had_looked_for_itself() {
    let row = chaser(|chase| chase.warning_for(3.0).walking_at(60.0), true);
    let mut street = Street::new();
    street.put_her(down(190.0));
    let mut event = made(&mut street, &row);
    street.step(&mut event, STEP);
    // A wall comes between them while it warns, and it looks for a short way round and takes it.
    wall_across(&mut street, 26..27);
    let corner = here() - Vec2::new(48.0, 0.0);
    street.chase.round = vec![corner, corner + Vec2::new(0.0, 80.0), street.her.place];
    street.step(&mut event, 1.5);
    assert!(event.now().facing.x() < -0.5, "{:?}", event.now().facing);
    // She goes out of its radius, and then does what sets it on her. Her picture is nowhere near its way, which is
    // long now: it comes all the same.
    street.put_her(down(600.0));
    street.step(&mut event, STEP);
    assert!(event.now().is.waiting);
    street.view = SeenGround::around(street.her.place + Vec2::new(900.0, 0.0));
    let corner = event.now().place - Vec2::new(32.0 * 9.0, 0.0);
    street.chase.round = vec![corner, corner + Vec2::new(0.0, 80.0), street.her.place];
    let word = EventWord::NoticeHer {
        her: street.her.place,
        notice: Some(0.2),
        stand: false,
    };
    street.tell(&mut event, &word);
    let from = event.now().place;
    street.step(&mut event, 2.0);
    assert!(event.now().phase < EventPhase::Leaving);
    assert!(event.now().place.x() < from.x() - 100.0);
}

/// Every step comes to only this share of what was asked, and no line is clear: a body sliding along a wall that stands
/// between them.
struct Slides(f64);

impl ports::WayFinder for Slides {
    fn step(&self, _: &dyn facts::WorldMap, from: Vec2, by: Vec2, _: facts::Mover) -> Vec2 {
        from + by * self.0
    }
    fn clear_line(
        &self,
        _: &dyn facts::WorldMap,
        _: Vec2,
        _: Vec2,
        _: facts::Mover,
        _: &[base::Cell],
    ) -> bool {
        false
    }
    fn passable_at(&self, _: &dyn facts::WorldMap, _: Vec2, _: facts::Mover) -> bool {
        unimplemented!("a chaser asks for a step and a clear line alone")
    }
    fn move_to(&self, _: &dyn facts::WorldMap, _: Vec2, _: Vec2, _: facts::Mover) -> Vec2 {
        unimplemented!()
    }
    fn walk(
        &self,
        _: &dyn facts::WorldMap,
        _: Vec2,
        _: &[Vec2],
        _: f64,
        _: facts::Mover,
    ) -> ports::Walked {
        unimplemented!()
    }
    fn is_open_way(&self, _: &dyn facts::WorldMap, _: Vec2, _: Vec2, _: facts::Mover) -> bool {
        unimplemented!()
    }
    fn path(&self, _: &dyn facts::WorldMap, _: &ports::PathAsk) -> Vec<Vec2> {
        unimplemented!()
    }
    fn reaches(
        &self,
        _: &dyn facts::WorldMap,
        _: Vec2,
        _: Vec2,
        _: facts::Mover,
        _: f64,
        _: &[base::Cell],
    ) -> bool {
        unimplemented!()
    }
    fn way_out(
        &self,
        _: &dyn facts::WorldMap,
        _: Vec2,
        _: Vec2,
        _: f64,
        _: facts::Mover,
        _: base::CellRect,
    ) -> Vec<Vec2> {
        unimplemented!()
    }
    fn trim(&self, _: &dyn facts::WorldMap, _: &[Vec2], _: facts::Mover) -> Vec<Vec2> {
        unimplemented!()
    }
}

static BY_A_SLIVER: Slides = Slides(0.1);
static BY_HALF: Slides = Slides(0.5);

#[test]
fn one_that_slides_along_a_wall_by_a_sliver_looks_for_a_way_round() {
    for (ground, looks) in [(&BY_A_SLIVER, true), (&BY_HALF, false)] {
        let mut street = Street::new();
        street.put_her(down(160.0));
        let mut event = made(&mut street, &sent());
        let corner = here() - Vec2::new(48.0, 0.0);
        street.chase.round = vec![corner, corner + Vec2::new(0.0, 40.0), street.her.place];
        for _ in 0..((LOOKS_ROUND_AFTER + 0.4) / STEP) as u32 {
            event.mind_her(&street.her);
            street.around(|around| {
                around.ways = ground;
                event.step(around, STEP);
            });
        }
        assert_eq!(event.now().facing.x() < -0.9, looks);
    }
}

/// A stand-off closed to lands a few millionths to either side of it: that counts as at it, not as inside it. With
/// the line clear it lunges from there, and with the wall still between them its notice runs out all the same.
#[test]
fn a_held_lunge_at_rest_a_hair_inside_its_stand_off_runs_out() {
    for is_shut in [false, true] {
        let mut street = Street::new();
        street.put_her(down(standoff() - 20.0));
        wall_across(&mut street, 26..27);
        let mut event = made(&mut street, &comer());
        street.step(&mut event, 0.3);
        if !is_shut {
            street.ways.shut.clear();
        }
        street.put_her(down(standoff() - AT_THE_STAND_OFF * 0.5));
        street.step(&mut event, 1.2);
        assert!(!event.now().is.telegraphing, "{is_shut}");
    }
}

#[test]
fn a_man_who_comes_for_her_turns_to_her_as_he_gets_out() {
    let man = chaser(
        |chase| chase.starting_by(Start::SetsOffBesideHer).standing(),
        false,
    );
    let mut street = Street::new();
    street.put_her(here() + Vec2::new(150.0, 0.0));
    let mut event = made(&mut street, &man);
    let at = down(-40.0);
    let vehicle = street.others.stand(ports::EventNow::standing(&man, at));
    street.tell(&mut event, &EventWord::GotOutOf { vehicle, at });
    assert_eq!(event.now().facing, Vec2::RIGHT);
}
