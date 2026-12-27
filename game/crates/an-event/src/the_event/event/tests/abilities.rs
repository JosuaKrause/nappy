//! The rules of what a composed event does by the core's own abilities, carried over from the old suites
//! `test_event_trail.gd`, `test_event_seen_warning.gd`, `test_event_bump.gd`, `test_events_chat.gd`,
//! `test_event_moves.gd` and `test_event_phase.gd`, and the ones on noise, walls and the caret.

use super::*;
use base::Cell;

fn trailing(row: &EventDef) -> bool {
    row.look().trails_behind() > 0.0
        && rows::event_pictures::lies_where_it_ran(row.look().picture())
}

#[test]
fn a_trail_runs_back_behind_it_covers_the_ground_it_goes_and_starts_again_elsewhere() {
    let mut street = Street::new();
    let row = street.row(trailing);
    let keeps = row.look().trails_behind() * 2.0;
    let mut event = street.make(&asked(&row));
    street.step(&mut event, STEP);
    let at = event.now().place;
    let back = at - event.now().facing * keeps;
    assert_eq!(event.seen().trail, [back, at]);
    assert_eq!(event.seen().trail_covered, 0.0);
    street.step(&mut event, 0.5);
    assert_eq!(event.seen().trail.len(), 2, "standing covers nothing");
    // Less than a px is no ground.
    street.tell(&mut event, &EventWord::WalkOnByHand(0.5 / 60.0));
    street.step(&mut event, STEP);
    assert_eq!(event.seen().trail.len(), 2);
    for _ in 0..200 {
        street.tell(&mut event, &EventWord::WalkOnByHand(0.05));
        street.step(&mut event, STEP);
    }
    let places = event.seen().trail.clone();
    let length: f64 = places
        .windows(2)
        .map(|pair| pair[0].distance_to(pair[1]))
        .sum();
    assert!(
        length >= keeps && length - places[0].distance_to(places[1]) < keeps,
        "as much as it keeps and no leg more: {length}"
    );
    let covered = event.seen().trail_covered;
    assert!(
        (covered - (event.seen().travelled + 0.5)).abs() < 1.0,
        "{covered}"
    );

    let saved = event.save();
    let mut again = street.make(&asked(&row));
    street.around(|around| again.restore(&saved, &mut around.on));
    street.step(&mut again, STEP);
    assert_eq!(again.seen().trail_covered, covered);

    let far = Vec2::new(1200.0, 1200.0);
    street.tell(&mut event, &EventWord::MoveTo(far));
    street.step(&mut event, STEP);
    let here = event.now().place;
    assert_eq!(
        event.seen().trail,
        [here - event.now().facing * keeps, here]
    );
}

/// The dog walker with her whole picture of him, or none of it.
fn walker_of_a_loud_dog(street: &mut Street) -> (Rc<EventDef>, Event) {
    let row = street
        .row(|row| row.id() == "dog_walker")
        .as_coming_quietly(3.0, 90.0, "dog_walker");
    street.put_her(here() + Vec2::new(row.warning().over_within() + 40.0, 0.0));
    let event = street.make(&asked(&row));
    (row, event)
}

#[test]
fn a_warning_that_waits_to_be_seen_stands_unseen_and_is_over_after_its_time_in_her_sight() {
    let mut street = Street::new();
    let (row, mut event) = walker_of_a_loud_dog(&mut street);
    let at = event.now().place;
    let lasts = row.warning().telegraphs_for();
    street.step(&mut event, lasts + 1.0);
    assert!(event.now().is.telegraphing, "nobody has seen him");
    assert_eq!(event.gives_at(&street.ground, at, 0.0), 0.0);
    street.view = SeenGround::around(at);
    street.step(&mut event, lasts - 2.0 * STEP);
    assert!(event.now().is.telegraphing);
    street.step(&mut event, 3.0 * STEP);
    assert_eq!(event.now().phase, EventPhase::Running);
    assert!(event.gives_at(&street.ground, at, 0.0) > 0.0);
    // Whoever walks across his line, within his noise, is not barked at.
    street.put_her(at + Vec2::new(30.0, 0.0));
    street.her.velocity = event.now().facing.orthogonal() * tuning::WALK_SPEED;
    event.mind_her(&street.her.clone());
    assert_eq!(event.gives_at(&street.ground, at, 0.0), 0.0);
}

#[test]
fn a_warning_is_over_at_once_for_her_beside_it_and_goes_on_where_it_was_when_it_comes_back() {
    let mut street = Street::new();
    let (row, mut event) = walker_of_a_loud_dog(&mut street);
    let at = event.now().place;
    street.view = SeenGround::around(at);
    street.step(&mut event, row.warning().telegraphs_for() * 0.75);
    let saved = event.save();
    let mut again = street.make(&asked(&row));
    street.around(|around| again.restore(&saved, &mut around.on));
    street.step(&mut again, row.warning().telegraphs_for() * 0.3);
    assert_eq!(again.now().phase, EventPhase::Running);

    let mut near = Street::new();
    let (row, mut event) = walker_of_a_loud_dog(&mut near);
    near.put_her(event.now().place + Vec2::new(row.warning().over_within() - 1.0, 0.0));
    near.step(&mut event, STEP);
    assert_eq!(event.now().phase, EventPhase::Running);
}

#[test]
fn what_was_sent_down_her_line_and_cannot_reach_her_is_gone_out_of_her_sight_alone() {
    let mut street = Street::new();
    let row = street.row(|row| row.comes_down_her_line() && !row.telegraphs_its_coming());
    let out = row.out_of_sight_beyond();
    let mut event = street.make(&asked(&row));
    let at = event.now().place;
    street.put_her(at + Vec2::new(out - 1.0, 0.0));
    street.step(&mut event, 6.0);
    assert!(event.now().phase < EventPhase::Leaving, "she can see it");
    // Closing on her by 12 px a second is still closing.
    let mut gap = out + 100.0;
    for _ in 0..360 {
        gap -= 12.0 * STEP;
        street.put_her(at + Vec2::new(gap, 0.0));
        street.step(&mut event, STEP);
    }
    assert!(event.now().phase < EventPhase::Gone);
    street.put_her(at + Vec2::new(out + 100.0, 0.0));
    street.step(&mut event, 1.4);
    assert!(
        event.now().phase < EventPhase::Gone,
        "not for two seconds yet"
    );
    street.step(&mut event, 1.2);
    assert_eq!(event.now().phase, EventPhase::Gone);
}

/// One figure alone, with nobody and nothing ahead of or behind him.
fn walking_figure(row: &EventDef) -> bool {
    let followers = rows::look_boxes::followers(row.look().picture(), row.look().trails_behind());
    row.is_bumped_into()
        && !row.detains_her()
        && row.look().trails_behind() == 0.0
        && followers.iter().all(|slot| *slot == Vec2::ZERO)
}

#[test]
fn leaned_on_he_goes_one_step_aside_and_with_no_ground_there_only_she_is_moved() {
    let mut street = Street::new();
    let row = street.row(walking_figure);
    let mut event = street.make(&asked(&row));
    let at = event.now().place;
    for _ in 0..300 {
        street.put_her(event.now().place + Vec2::new(0.0, 6.0));
        street.step(&mut event, STEP);
        street.around(|around| event.meet_her(around));
    }
    let aside = event.now().place.distance_to(at);
    assert!(
        (aside - tuning::BUMP_STEP_ASIDE).abs() < 0.5,
        "a step aside and no further: {aside}"
    );

    let mut walled = Street::new();
    let mut event = walled.make(&asked(&row));
    let at = event.now().place;
    for x in 0..60 {
        for y in 0..60 {
            walled.ways.shut.push(Cell::new(x, y));
        }
    }
    walled.put_her(at + Vec2::new(0.0, 6.0));
    walled.step(&mut event, STEP);
    let push = walled.around(|around| event.meet_her(around));
    assert!(push.length() > 0.0, "he still pushes her off");
    assert_eq!(event.now().place, at);
}

#[test]
fn he_is_never_pushed_from_the_sidewalk_onto_the_road() {
    let sidewalk = ".".repeat(60);
    let road = "=".repeat(60);
    let lines: Vec<&str> = (0..60)
        .map(|row| {
            if row < 25 {
                road.as_str()
            } else {
                sidewalk.as_str()
            }
        })
        .collect();
    let mut street = Street::drawn(&lines);
    let row = street.row(walking_figure);
    let edge = street
        .ground
        .map
        .grid()
        .start_of(base::Cell::new(0, 25))
        .y();
    let mut spawn = asked(&row);
    spawn.at = Vec2::new(800.0, edge + 2.0);
    let mut event = street.make(&spawn);
    let at = event.now().place;
    for _ in 0..120 {
        street.put_her(event.now().place + Vec2::new(0.0, 6.0));
        street.step(&mut event, STEP);
        street.around(|around| event.meet_her(around));
    }
    assert!(
        at.y() >= edge && event.now().place.y() >= edge,
        "{at:?} {edge}"
    );
}

#[test]
fn her_bump_startles_once_and_the_jolt_wears_off() {
    let mut street = Street::new();
    let row = street.row(walking_figure);
    let mut event = street.make(&asked(&row));
    street.step(&mut event, row.telegraphs_for() + 1.0);
    let at = event.now().place;
    let before = event.gives_at(&street.ground, at, 0.0);
    street.put_her(at + Vec2::new(0.0, 6.0));
    street.step(&mut event, STEP);
    let quiet = event.gives_at(&street.ground, at, 0.0);
    street.around(|around| event.meet_her(around));
    let startled = event.gives_at(&street.ground, at, 0.0);
    assert!(startled > quiet, "{before} {quiet} {startled}");
    assert!(
        event.gives_at(&street.ground, at, 1.0) < startled,
        "what lies ahead leaves out whom she startled"
    );
    street.step(&mut event, base::crowd_numbers::BUMP_DURATION + STEP);
    assert!(event.gives_at(&street.ground, at, 0.0) < startled);
}

#[test]
fn a_talk_is_had_once_and_one_who_was_had_does_not_come_back() {
    let mut street = Street::new();
    let row = street.row(|row| row.detains_her() && !row.detains_again());
    let mut event = street.make(&asked(&row));
    street.put_her(event.now().place + Vec2::new(200.0, 0.0));
    street.tell(&mut event, &EventWord::StartTheChat);
    street.step(&mut event, row.detains_for() * 0.5);
    let saved = event.save();
    let mut again = street.make(&asked(&row));
    street.around(|around| again.restore(&saved, &mut around.on));
    let guard = again.now().guard.expect("it holds her");
    assert!(guard.is_chatting && guard.has_chatted);
    street.step(&mut again, row.detains_for() * 0.5 - 2.0 * STEP);
    assert!(again.now().guard.expect("still").is_chatting);
    street.step(&mut again, 4.0 * STEP);
    assert!(again.now().phase >= EventPhase::Leaving);
}

#[test]
fn what_stops_at_every_visit_stays_after_its_talk() {
    let mut street = Street::new();
    let row = street.row(|row| row.detains_again() && !row.is_a_boom());
    let mut event = street.make(&asked(&row));
    street.tell(&mut event, &EventWord::StartTheChat);
    street.step(&mut event, row.detains_for() + 1.0);
    let guard = event.now().guard.expect("it holds her");
    assert!(!guard.is_chatting && event.now().phase < EventPhase::Leaving);
}

#[test]
fn a_wall_between_takes_all_it_gives_now_and_ahead() {
    let open = ".".repeat(60);
    let plain = Street::drawn(&[open.as_str(); 60]);
    // Three columns of house, the first of them a tile past the one it stands in.
    let first = plain.ground.map.grid().tile_at(here()).x as usize + 2;
    let walled = format!("{}###{}", ".".repeat(first), ".".repeat(60 - first - 3));
    let mut street = Street::drawn(&[walled.as_str(); 60]);
    let row = street.row(|row| is_plain(row) && !row.passes_walls() && row.heard_within() > 200.0);
    let mut event = street.make(&asked(&row));
    street.step(&mut event, row.telegraphs_for() + 1.0);
    let at = event.now().place;
    let beyond = at + Vec2::new(180.0, 0.0);
    let this_side = at - Vec2::new(180.0, 0.0);
    assert_eq!(event.gives_at(&street.ground, beyond, 0.0), 0.0);
    assert_eq!(event.gives_at(&street.ground, beyond, 1.0), 0.0);
    assert!(event.gives_at(&street.ground, this_side, 0.0) > 0.0);
    assert!(event.gives_at(&plain.ground, beyond, 0.0) > 0.0);
}

#[test]
fn a_deadly_things_caret_is_red_hollow_while_it_warns_and_filled_once_it_starts() {
    let mut street = Street::new();
    let row = street.row(|row| {
        row.ends_the_day()
            && !row.moves()
            && !row.drives()
            && !row.pursues()
            && !row.waits_for_her()
            && !row.is_ambient()
            && row.telegraphs_for() > 0.0
    });
    street.put_her(here());
    street.view = SeenGround::around(here());
    let mut event = street.make(&asked(&row));
    street.step(&mut event, STEP);
    let caret = event.seen().caret.expect("she stands in its reach");
    assert!(caret.is_lethal && caret.is_hollow);
    street.step(&mut event, row.telegraphs_for());
    let caret = event.seen().caret.expect("still");
    assert!(caret.is_lethal && !caret.is_hollow);
    street.tell(&mut event, &EventWord::Retire);
    street.step(&mut event, STEP);
    assert!(event.seen().caret.is_none());
}

#[test]
fn its_move_stands_where_it_is_put_and_leaves_the_list_with_it() {
    let mut street = Street::new();
    let row = street.row(walking_figure);
    let mut event = street.make(&asked(&row));
    let id = event.core.its_move;
    let far = Vec2::new(1200.0, 1200.0);
    street.tell(&mut event, &EventWord::MoveTo(far));
    let stands = event.now().place;
    assert!(stands.distance_to(far) < 40.0);
    assert_eq!(
        street
            .moves
            .proposed
            .the_move_mut(id)
            .map(|one| one.stands_at()),
        Some(stands)
    );
    street.around(|around| event.leave_the_world(&mut around.on));
    assert!(street.moves.proposed.the_move_mut(id).is_none());
}

#[test]
fn what_is_over_before_its_warning_is_still_warning_until_its_time_has_run() {
    let mut street = Street::new();
    let row = street.row(|row| is_plain(row) && !row.is_ambient());
    let mut event = street.make(&asked(&row));
    street.tell(&mut event, &EventWord::Retire);
    assert_eq!(event.now().phase, EventPhase::Leaving);
    assert!(event.now().is.telegraphing);
    street.step(&mut event, row.telegraphs_for() + STEP);
    assert!(!event.now().is.telegraphing);
    assert_eq!(event.now().phase, EventPhase::Leaving);
}
