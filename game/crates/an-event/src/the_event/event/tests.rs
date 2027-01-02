//! The rules of a live event, on open ground, with a stand-in for whatever chases, drives or leaves.

use super::*;
use crate::the_event::testing::*;
use ports::SeenGround;
use rows::EventDef;
use std::rc::Rc;

mod abilities;
mod handed_on;
mod old_game;
mod those_to_come;
mod whole_lives;

/// A row with a warning of its own that waits for nobody, moves nowhere and holds nobody.
fn is_plain(row: &EventDef) -> bool {
    row.telegraphs_for() > 0.0
        && !row.waits_for_her()
        && !row.moves()
        && !row.pursues()
        && !row.is_a_flock()
        && !row.warning().begins_when_she_sees_it()
        && row.peak() > 0.0
        && row.leaves_behind().is_empty()
}

#[test]
fn a_warning_runs_its_time_and_the_start_is_told_once() {
    let mut street = Street::new();
    let row = street.row(is_plain);
    let mut event = street.make(&asked(&row));
    assert_eq!(event.now().phase, EventPhase::Telegraphing);
    assert_eq!(
        street.told,
        [Told::EventTelegraphed(event.now().id, row.id())]
    );
    street.step(&mut event, row.telegraphs_for() - 2.0 * STEP);
    assert!(event.now().is.telegraphing && street.told.len() == 1);
    street.step(&mut event, 4.0 * STEP);
    assert_eq!(event.now().phase, EventPhase::Running);
    assert_eq!(
        street.told[1..],
        [Told::EventActivated(event.now().id, row.id())]
    );
}

#[test]
fn what_is_over_is_silent_and_leaves_once() {
    let mut street = Street::new();
    let row = street.row(|row| is_plain(row) && !row.is_ambient());
    let mut event = street.make(&asked(&row));
    street.step(&mut event, row.telegraphs_for() + 1.0);
    let at = event.now().place;
    assert!(event.gives_at(&street.ground, at, 0.0) > 0.0);
    street.tell(&mut event, &EventWord::Retire);
    assert_eq!(event.now().phase, EventPhase::Leaving);
    assert_eq!(event.gives_at(&street.ground, at, 0.0), 0.0);
    assert_eq!(event.gives_at(&street.ground, at, 1.0), 0.0);
    assert!(event.seen().caret.is_none() && !event.is_reckoned_ahead());
    street.tell(&mut event, &EventWord::TakeAway);
    assert_eq!(event.now().phase, EventPhase::Gone);
}

/// The strongest of the barriers is found by what each gives, so one that is outranked says it all the same, or it would stay
/// silent when she comes to it; it has no caret meanwhile.
#[test]
fn an_outranked_barrier_says_what_it_gives_and_is_not_reckoned_ahead() {
    let mut street = Street::new();
    let row = street.row(is_plain);
    let mut event = street.make(&asked(&row));
    let at = event.now().place;
    let gives = event.gives_at(&street.ground, at, 0.0);
    assert!(gives > 0.0 && event.is_reckoned_ahead());
    event.be_outranked(true);
    assert_eq!(event.gives_at(&street.ground, at, 0.0), gives);
    assert!(!event.is_reckoned_ahead());
}

#[test]
fn a_silenced_mast_stands_and_gives_nothing() {
    let mut street = Street::new();
    let row = street.row(is_plain);
    let mut event = street.make(&asked(&row));
    let at = event.now().place;
    assert!(event.gives_at(&street.ground, at, 0.0) > 0.0);
    street.tell(&mut event, &EventWord::Silence);
    assert!(event.now().phase < EventPhase::Leaving && event.now().is.silenced);
    assert_eq!(event.gives_at(&street.ground, at, 0.0), 0.0);
}

#[test]
fn what_waits_notices_her_within_its_radius_alone_and_its_clock_starts_there() {
    let mut street = Street::new();
    let row = street.row(|row| {
        row.waits_for_her() && !row.pursues() && !row.investigates() && !row.is_a_flock()
    });
    let within = row.notice_within();
    let mut event = street.make(&asked(&row));
    let at = event.now().place;
    street.put_her(at + Vec2::new(within + 2.0, 0.0));
    street.step(&mut event, 3.0);
    assert!(event.now().is.waiting && !event.now().is.telegraphing);
    street.put_her(at + Vec2::new(within - 2.0, 0.0));
    street.step(&mut event, STEP);
    assert!(!event.now().is.waiting && event.now().facing == Vec2::new(1.0, 0.0));
    let saved = event.save();
    assert_eq!(saved.noticed_at(), event.now().age);
}

#[test]
fn it_comes_back_as_old_as_it_was_and_begins_nothing_again() {
    let mut street = Street::new();
    let row = street.row(is_plain);
    let mut event = street.make(&asked(&row));
    street.step(&mut event, row.telegraphs_for() + 0.5);
    let saved = event.save();
    let mut again = street.make(&asked(&row));
    street.around(|around| again.restore(&saved, &mut around.on));
    assert_eq!(again.now().phase, EventPhase::Running);
    assert_eq!(again.now().age, event.now().age);
}

#[test]
fn a_talk_holds_everything_else_costs_only_a_waking_baby_and_is_had_once() {
    let mut street = Street::new();
    let row = street.row(|row| row.detains_her() && !row.detains_again());
    let mut event = street.make(&asked(&row));
    let at = event.now().place;
    street.put_her(at + Vec2::new(200.0, 0.0));
    street.step(&mut event, 1.0);
    street.tell(&mut event, &EventWord::StartTheChat);
    assert!(event.now().guard.expect("it holds her").is_chatting);
    assert_eq!(
        event.gives_at(&street.ground, at, 0.0),
        tuning::CHAT_EXCITEMENT / row.detains_for()
    );
    street.her.baby_is_awake = false;
    event.mind_her(&street.her.clone());
    assert_eq!(event.gives_at(&street.ground, at, 0.0), 0.0);
    street.step(&mut event, row.detains_for() + STEP);
    let guard = event.now().guard.expect("it holds her");
    assert!(!guard.is_chatting && guard.has_chatted);
    assert!(event.now().phase >= EventPhase::Leaving);
}

#[test]
fn whom_she_walks_into_is_moved_off_startled_once_and_pushes_her_the_other_way() {
    let mut street = Street::new();
    let row = street
        .row(|row| row.is_bumped_into() && !row.detains_her() && row.look().trails_behind() == 0.0);
    let mut event = street.make(&asked(&row));
    let at = event.now().place;
    street.put_her(at + Vec2::new(-6.0, 0.0));
    street.step(&mut event, STEP);
    let before = event.now().place;
    let push = street.around(|around| event.meet_her(around));
    assert!(push.x() < 0.0 && event.now().place.x() > before.x());
    assert!(event.now().place.distance_to(at) <= tuning::BUMP_STEP_ASIDE);
    let bumps = |told: &[Told]| {
        told.iter()
            .filter(|line| matches!(line, Told::CrowdBumped(..)))
            .count()
    };
    assert_eq!(bumps(&street.told), 1);
    street.around(|around| event.meet_her(around));
    assert_eq!(bumps(&street.told), 1);
    street.put_her(at + Vec2::new(-200.0, 0.0));
    assert_eq!(street.around(|around| event.meet_her(around)), Vec2::ZERO);
}

#[test]
fn the_body_of_what_turns_on_waits_for_the_end_of_its_notice_and_for_her_to_be_out_of_it() {
    let mut street = Street::new();
    let row = street.row(|row| row.body().solid_from() == rows::body_spec::SolidWhen::OnceItStarts);
    let mut event = street.make(&asked(&row));
    street.put_her(event.now().place);
    street.step(&mut event, 0.5);
    let runs_after = row.telegraphs_for() + 1.0;
    street.step(&mut event, runs_after);
    assert!(event.now().is.past_its_warning && event.now().solid.is_none());
    street.put_her(
        event.now().place + Vec2::new(row.solid_reach() + tuning::PLAYER_BODY_RADIUS + 1.0, 0.0),
    );
    street.step(&mut event, STEP);
    assert!(event.now().solid.is_some());
}

#[test]
fn what_landed_counts_for_the_window_and_for_good() {
    let mut street = Street::new();
    let row = street.row(|row| is_plain(row) && row.lasts_for() == 0.0);
    let mut event = street.make(&asked(&row));
    street.step(&mut event, 1.0);
    event.take_what_landed(3.0);
    street.step(&mut event, 1.0);
    event.take_what_landed(4.0);
    assert_eq!(
        event.landed(),
        Landed {
            lately: 7.0,
            ever: 7.0
        }
    );
    street.step(&mut event, ports::LANDED_WINDOW - 0.5);
    assert_eq!(
        event.landed(),
        Landed {
            lately: 4.0,
            ever: 7.0
        }
    );
}

#[test]
fn what_ends_the_day_does_so_within_its_reach_and_never_while_it_warns() {
    let mut street = Street::new();
    let row = street.row(|row| {
        row.ends_the_day()
            && !row.pursues()
            && !row.drives()
            && !row.waits_for_her()
            && row.telegraphs_for() > 0.0
    });
    let mut event = street.make(&asked(&row));
    let at = event.now().place;
    let ends = |street: &Street, event: &Event, px: f64| {
        let her = HerNow::standing(event.now().place + Vec2::new(px, 0.0), Vec2::new(1.0, 0.0));
        event.ends_her_day_at(&street.ground, &street.ways, &her)
    };
    assert!(!ends(&street, &event, 0.0));
    street.step(&mut event, row.telegraphs_for() + STEP);
    assert_eq!(event.now().place, at, "nothing here walks it");
    assert!(
        ends(&street, &event, row.lethal_reach() - 0.5)
            && !ends(&street, &event, row.lethal_reach() + 0.5)
    );
}

#[test]
fn a_caret_is_worked_out_for_what_her_picture_may_show_alone() {
    let mut street = Street::new();
    let row = street.row(|row| is_plain(row) && row.ends_the_day() && !row.moves());
    street.put_her(here());
    let mut event = street.make(&asked(&row));
    street.view = SeenGround::around(here());
    street.step(&mut event, STEP);
    assert!(event.seen().caret.is_some(), "she stands in it");
    street.view = SeenGround::around(here() + Vec2::new(2000.0, 0.0));
    street.step(&mut event, STEP);
    assert!(event.seen().caret.is_none(), "her camera is elsewhere");
}

#[test]
fn a_huts_door_stands_open_for_the_time_a_guard_needs() {
    let mut street = Street::new();
    let row = street.row(|row| row.detains_again() && !row.is_a_boom());
    let mut event = street.make(&asked(&row));
    assert!(!event.seen().is_its_door_open);
    street.tell(&mut event, &EventWord::OpenTheDoor);
    assert!(event.seen().is_its_door_open);
    street.step(&mut event, rows::barrier_kit::DOOR_OPEN_SECONDS - 0.1);
    assert!(event.seen().is_its_door_open);
    street.step(&mut event, 0.2);
    assert!(!event.seen().is_its_door_open);
}

#[test]
fn what_comes_back_old_has_left_what_it_leaves_and_charged_only_where_it_had_been() {
    let left = row_of(|_| {});
    let row = row_of(|d| {
        d.aftermath = rows::Aftermath::none().then(&left);
        d.pursuit = Some(rows::PursuitSpec::at(90.0));
    });
    for was_warned in [false, true] {
        let mut street = Street::new();
        let mut spawn = asked(&row);
        (spawn.aged, spawn.was_warned) = (5.0, was_warned);
        let mut event = street.spawned(&spawn, Vec::new());
        assert_eq!(
            (event.now().age, event.now().phase),
            (5.0, EventPhase::Running)
        );
        assert_eq!(event.leaves_behind().is_some(), was_warned);
        assert!(event.leaves_behind().is_none(), "once");
        let mut told = Vec::new();
        event.charge_ends(ports::ChargeEnd::CutShort, &mut told);
        assert_eq!(told.len(), usize::from(!was_warned), "{was_warned}");
    }
}

#[test]
fn how_a_charge_ends_is_told_as_it_ended_and_not_cut_short_once_it_is_gone() {
    let row = row_of(|d| d.pursuit = Some(rows::PursuitSpec::at(90.0)));
    let ends = |how, gone: bool| {
        let mut street = Street::new();
        let mut event = street.with(
            &row,
            vec![does(|core, around| core.charge_began(&mut around.on))],
        );
        street.step(&mut event, STEP);
        if gone {
            street.tell(&mut event, &EventWord::TakeAway);
        }
        let mut told = Vec::new();
        event.charge_ends(how, &mut told);
        told
    };
    use ports::ChargeEnd;
    assert_eq!(
        ends(ChargeEnd::Caught, true),
        [Told::PursuitCaught("a_row")]
    );
    assert_eq!(ends(ChargeEnd::CutShort, true), []);
    assert_eq!(
        ends(ChargeEnd::CutShort, false),
        [Told::PursuitCutShort("a_row")]
    );
    let outlasted = Told::PursuitEnded {
        row: "a_row",
        shaken_off: false,
    };
    assert_eq!(ends(ChargeEnd::Outlasted, false), [outlasted]);
}

#[test]
fn a_wall_holds_the_last_moment_of_a_warning_until_he_sees_her() {
    let row = row_of(|d| {
        d.notice = Some(rows::NoticeSpec::at(100.0));
        d.pursuit = Some(rows::PursuitSpec::at(90.0).warning_for(1.0));
    });
    let mut street = Street::new();
    street.ways.shut.push(base::Cell::new(27, 25));
    street.put_her(here() + Vec2::new(130.0, 0.0));
    let mut event = street.with(
        &row,
        vec![does(|core, _| {
            if core.is_waiting() {
                core.notice_her();
            }
        })],
    );
    street.step(&mut event, 0.9);
    assert!(event.now().is.telegraphing);
    street.step(&mut event, 2.0);
    assert!(event.now().is.telegraphing, "a wall between");
    street.ways.shut.clear();
    street.step(&mut event, 0.2);
    assert!(event.now().is.past_its_warning);
}

#[test]
fn what_lasts_a_while_is_over_that_long_after_its_warning_unless_its_men_are_out() {
    let row = row_of(|d| d.duration = 3.0);
    for men_out in [false, true] {
        let mut street = Street::new();
        let answers = Answers {
            says: if men_out {
                vec![ports::AbilityAsk::MenAreOut]
            } else {
                Vec::new()
            },
            ..Answers::default()
        };
        let mut event = street.with(&row, vec![Box::new(answers)]);
        street.step(&mut event, 4.9);
        assert_eq!(event.now().phase, EventPhase::Running);
        street.step(&mut event, 0.2);
        assert_eq!(event.now().phase < EventPhase::Leaving, men_out);
    }
}

#[test]
fn a_chaser_catches_her_only_where_nothing_stands_between() {
    let row = row_of(|d| {
        d.lethal = rows::LethalSpec::at_its_core();
        d.pursuit = Some(rows::PursuitSpec::at(90.0));
    });
    let mut street = Street::new();
    let mut event = street.with(&row, Vec::new());
    street.step(&mut event, 2.1);
    let her = |px: f64| HerNow::standing(event.now().place + Vec2::new(px, 0.0), Vec2::RIGHT);
    assert!(event.ends_her_day_at(&street.ground, &street.ways, &her(40.0)));
    assert!(!event.ends_her_day_at(&street.ground, &street.ways, &her(40.5)));
    street.ways.shut.push(base::Cell::new(25, 25));
    street.ways.shut.push(base::Cell::new(26, 25));
    assert!(!event.ends_her_day_at(&street.ground, &street.ways, &her(39.0)));
    let strikes = Answers {
        strikes: Some(true),
        ..Answers::default()
    };
    let event = street.with(&row_of(|_| {}), vec![Box::new(strikes)]);
    assert!(event.ends_her_day_at(&street.ground, &street.ways, &her(900.0)));
}

#[test]
fn a_deadly_thing_that_comes_her_way_is_over_her_within_the_seconds_ahead() {
    let walks = |lethal: bool, by_hand: bool| {
        row_of(|d| {
            d.route = rows::RouteSpec::at(20.0, rows::route_spec::Kind::AlongStreet);
            if lethal {
                d.lethal = rows::LethalSpec::at_its_core();
            }
            if by_hand {
                d.notice = Some(rows::NoticeSpec::at(1.0));
                d.pursuit = Some(rows::PursuitSpec::at(20.0).standing());
                d.warning = rows::WarningSpec::lasting(2.0).by_the_raised_hand_alone();
            }
        })
    };
    let coming = |row: &Rc<EventDef>, down: f64| {
        let mut street = Street::new();
        let mut spawn = asked(row);
        spawn.route = vec![here(), here() + Vec2::new(0.0, 600.0)];
        let event = street.spawned(&spawn, Vec::new());
        let her = HerNow::standing(here() + Vec2::new(0.0, down), Vec2::RIGHT);
        event.will_strike(&street.ground, &her)
    };
    // It reaches 40 px and goes 100 in five seconds.
    assert!(coming(&walks(true, false), 139.0));
    assert!(!coming(&walks(true, false), 141.0));
    assert!(!coming(&walks(false, false), 10.0));
    assert!(!coming(&walks(true, true), 10.0), "it waits");
    let mut street = Street::new();
    let mut event = street.with(
        &walks(true, true),
        vec![does(|core, _| {
            if core.is_waiting() {
                core.notice_her();
            }
        })],
    );
    street.step(&mut event, STEP);
    let her = HerNow::standing(event.now().place, Vec2::RIGHT);
    assert!(!event.will_strike(&street.ground, &her), "a hand, no more");
}

#[test]
fn a_caret_marks_what_will_cost_her_much_or_end_her_day_and_nothing_that_is_part_of_the_city() {
    let caret = |peak: f64, lethal: bool, ambient: bool| {
        let row = row_of(|d| {
            d.field = rows::FieldSpec::of(peak, 40.0, 300.0);
            if lethal {
                d.lethal = rows::LethalSpec::at_its_core();
            }
            if ambient {
                d.kind = base::EventKind::Ambient;
            }
        });
        let mut street = Street::new();
        street.put_her(here());
        let mut event = street.with(&row, Vec::new());
        street.lands = Some(ports::AllThatLands {
            her: street.her.ground,
            her_velocity: Vec2::ZERO,
            decay_rate: 0.0,
            sensitivity: 1.0,
            total: 1.0,
            decay_taken: 0.0,
        });
        street.put_her(here() + Vec2::new(150.0, 0.0));
        if lethal {
            street.put_her(here());
        }
        street.lands.as_mut().expect("set").her_velocity = Vec2::new(-30.0, 0.0);
        street.step(&mut event, STEP);
        event.seen().caret
    };
    assert_eq!(caret(1.0, false, false), None);
    let loud = caret(200.0, false, false).expect("she walks into it");
    assert!(!loud.is_lethal && loud.is_hollow);
    assert!(caret(1.0, true, false).expect("deadly").is_lethal);
    assert_eq!(caret(200.0, true, true), None);
}

#[test]
fn a_caret_is_worked_out_a_little_past_her_picture_too() {
    let row = row_of(|d| {
        d.body = rows::BodySpec::vehicle(&["police_car"]);
        d.lethal = rows::LethalSpec::at_its_core();
    });
    for (past, marked) in [(90.0, true), (102.0, false)] {
        let mut street = Street::new();
        street.put_her(here());
        let mut event = street.with(&row, Vec::new());
        let drawn = event.now().drawn;
        street.view = SeenGround {
            picture: Rect::new(drawn.end().x() + past, drawn.position.y(), 100.0, 100.0),
            margin: 0.0,
            covered: None,
        };
        street.step(&mut event, STEP);
        assert_eq!(event.seen().caret.is_some(), marked, "{past}");
    }
}

#[test]
fn whom_she_is_talking_to_or_is_about_to_be_stopped_by_or_who_is_indoors_pushes_nobody() {
    let row = row_of(|d| {
        d.body = rows::BodySpec::solid(base::GroundShape::point(8.0)).walked_into();
        d.hold = rows::HoldSpec::for_seconds(3.0);
    });
    let pushes = |says: Vec<ports::AbilityAsk>, inside: bool| {
        struct Pushes;
        impl Ability for Pushes {
            fn kind(&self) -> AbilityKind {
                AbilityKind::Bump
            }
            fn step(&mut self, _: &mut dyn EventCore, _: &mut AroundAnEvent<'_>, _: f64) {}
            fn meet_her(
                &mut self,
                _: &mut dyn EventCore,
                _: &mut AroundAnEvent<'_>,
            ) -> Option<Vec2> {
                Some(Vec2::RIGHT)
            }
        }
        let mut street = Street::new();
        let answers = Answers {
            says,
            ..Answers::default()
        };
        let mut event = street.with(
            &row,
            vec![
                does(move |core, _| {
                    if inside {
                        core.go_inside(here());
                    }
                }),
                Box::new(answers),
                Box::new(Pushes),
            ],
        );
        street.step(&mut event, STEP);
        street.around(|around| event.meet_her(around)) != Vec2::ZERO
    };
    use ports::AbilityAsk::{HasChatted, IsChatting};
    assert!(!pushes(Vec::new(), false), "it stops her first");
    assert!(pushes(vec![HasChatted], false));
    assert!(!pushes(vec![HasChatted, IsChatting], false));
    assert!(!pushes(vec![HasChatted], true));
}

#[test]
fn a_word_to_hold_still_lengthens_the_warning_of_what_holds_still_alone() {
    for (holds, seconds, lasts) in [(true, 1.0, 3.0), (false, 1.0, 2.0), (true, -1.0, 2.0)] {
        let row = row_of(|d| {
            if holds {
                d.warning = d.warning.holding_still();
            }
        });
        let mut street = Street::new();
        let mut event = street.with(&row, Vec::new());
        street.tell(&mut event, &EventWord::HoldStill(seconds));
        street.step(&mut event, lasts - 0.1);
        assert!(event.now().is.telegraphing, "{holds} {seconds}");
        street.step(&mut event, 0.2);
        assert!(event.now().is.past_its_warning, "{holds} {seconds}");
    }
}

#[test]
fn the_pelican_is_named_as_one_and_an_alley_runner_dashes_across_her_way() {
    let row =
        row_of(|d| d.route = rows::RouteSpec::at(60.0, rows::route_spec::Kind::AcrossItsAlley));
    let mut street = Street::new();
    let mut spawn = asked(&row);
    spawn.is_the_pelican = true;
    let event = street.spawned(&spawn, Vec::new());
    assert_eq!(event.now().logged_name, "pelican");
    assert_eq!(event.now().loss_name, "pelican");
    assert!(event.seen().is_the_pelican);
    let (at, across) = (spawn.at, Vec2::new(32.0, 0.0));
    assert_eq!(event.now().ways, [at - across, at + across]);
    assert_eq!(event.now().place, at - across, "it waits where it sets off");
    let plain = street.spawned(&asked(&row_of(|d| d.catch_named_as = "other")), Vec::new());
    assert_eq!(plain.now().logged_name, "a_row");
    assert_eq!(plain.now().loss_name, "other");
}
