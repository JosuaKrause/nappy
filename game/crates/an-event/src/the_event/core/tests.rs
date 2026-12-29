//! What an event is by itself: when its warning ends, whom it takes notice of, what of it is solid, where it is going.

use crate::the_event::event::Event;
use crate::the_event::testing::*;
use base::{Vec2, tuning};
use facts::GateState;
use ports::{Ability, AbilityKind, EventWord, Gives, LiveEvent};
use rows::body_spec::SolidWhen;
use rows::pursuit_spec::Start;
use rows::route_spec::Kind;
use rows::{EventDef, LookSpec, NoticeSpec, PursuitSpec, RouteSpec, WarningSpec};
use std::cell::{Cell, RefCell};
use std::rc::Rc;

/// An ability that only ends the warning, once the test says so.
fn ends_the_warning(now: &Rc<Cell<bool>>) -> Box<dyn Ability> {
    struct Ends(Rc<Cell<bool>>);
    impl Ability for Ends {
        fn kind(&self) -> AbilityKind {
            AbilityKind::SeenWarning
        }
        fn step(
            &mut self,
            _core: &mut dyn ports::EventCore,
            _around: &mut ports::AroundAnEvent<'_>,
            _delta: f64,
        ) {
        }
        fn is_its_warning_over(&self) -> Option<bool> {
            Some(self.0.get())
        }
    }
    Box::new(Ends(Rc::clone(now)))
}

fn steps(street: &mut Street, event: &mut Event, count: u32) {
    for _ in 0..count {
        street.step(event, STEP * 0.5);
    }
}

#[test]
fn a_warning_that_is_ended_early_has_run_and_stays_run() {
    let mut street = Street::new();
    let row = row_of(|_| {});
    let over = Rc::new(Cell::new(false));
    let mut event = street.with(&row, vec![ends_the_warning(&over)]);
    steps(&mut street, &mut event, 6);
    assert!(event.now().is.telegraphing);
    over.set(true);
    steps(&mut street, &mut event, 1);
    assert!(event.now().is.past_its_warning);
    street.tell(&mut event, &EventWord::TakeAway);
    assert!(
        !event.now().is.telegraphing,
        "it does not warn a second time"
    );
}

#[test]
fn a_warning_that_is_ended_starts_the_noise_at_the_top_of_a_beat_and_one_that_runs_out_does_not() {
    let pulsing = row_of(|d| d.field = d.field.pulsing_every(1.0));
    let mut street = Street::new();
    let over = Rc::new(Cell::new(false));
    let mut event = street.with(&pulsing, vec![ends_the_warning(&over)]);
    steps(&mut street, &mut event, 100);
    over.set(true);
    steps(&mut street, &mut event, 1);
    // Aged 101 steps, 1.68 s: the next top of its beat is at 2.5 s.
    assert_eq!(event.now().age, 2.5);
    let at = event.now().place;
    assert_eq!(event.gives_at(&street.ground, at, 0.0), 10.0);

    let mut street = Street::new();
    let mut event = street.with(&pulsing, Vec::new());
    steps(&mut street, &mut event, 130);
    assert!(event.now().is.past_its_warning);
    let aged = (0..130).fold(0.0, |age, _| age + STEP);
    assert_eq!(
        event.now().age,
        aged,
        "a warning of its own leaves its beat alone"
    );
}

/// A thing that waits and goes for her: it warns for 3 s by its row and for 1.5 s by its radius.
fn waits_and_chases(start: Start, by_radius: f64) -> Rc<EventDef> {
    row_of(|d| {
        d.warning = WarningSpec::lasting(3.0);
        d.notice = Some(NoticeSpec::at(100.0));
        d.pursuit = Some(
            PursuitSpec::at(90.0)
                .starting_by(start)
                .warning_for(by_radius),
        );
    })
}

/// How long it warns from the step it takes notice of her, and whether it says she can leave its radius.
fn warns_for(row: &Rc<EventDef>) -> (f64, bool) {
    let mut street = Street::new();
    let mut seen = false;
    let mut event = street.with(
        row,
        vec![does(move |core, _| {
            if core.is_waiting() && !seen {
                seen = true;
                core.notice_her();
            }
        })],
    );
    street.step(&mut event, STEP * 0.5);
    let (began, by_radius) = (event.now().age, event.now().is.warning_by_radius);
    for _ in 0..600 {
        if !event.now().is.telegraphing {
            break;
        }
        street.step(&mut event, STEP * 0.5);
    }
    (event.now().age - began, by_radius)
}

#[test]
fn what_saw_her_warns_by_its_radius_for_the_chases_time_and_any_other_for_the_rows() {
    let about = |found: f64, wanted: f64| (found - wanted).abs() < 1.5 * STEP;
    let (lasted, by_radius) = warns_for(&waits_and_chases(Start::Notices, 1.5));
    assert!(about(lasted, 1.5) && by_radius, "{lasted}");
    let (lasted, by_radius) = warns_for(&waits_and_chases(Start::SetsOffBesideHer, 1.5));
    assert!(about(lasted, 3.0) && !by_radius, "{lasted}");
    let (lasted, by_radius) = warns_for(&waits_and_chases(Start::Notices, 0.0));
    assert!(about(lasted, 3.0) && by_radius, "{lasted}");
}

#[test]
fn what_is_set_on_her_warns_for_the_time_it_is_given_and_stands_where_it_is_told_to() {
    let row = waits_and_chases(Start::Notices, 1.5);
    for (notice, stand, lasts) in [(None, false, 3.0), (Some(0.5), true, 0.5)] {
        let mut street = Street::new();
        let chase = Answers {
            kind: Some(AbilityKind::Pursuit),
            ..Answers::default()
        };
        let mut event = street.with(&row, vec![Box::new(chase)]);
        let her = event.now().place + Vec2::new(300.0, 0.0);
        street.tell(&mut event, &EventWord::NoticeHer { her, notice, stand });
        assert!(event.now().is.telegraphing && !event.now().is.warning_by_radius);
        assert_eq!(event.now().is.standing_for_its_notice, stand);
        assert_eq!(event.now().facing, Vec2::new(1.0, 0.0), "it turns to her");
        street.step(&mut event, lasts - 2.0 * STEP);
        assert!(event.now().is.telegraphing);
        street.step(&mut event, 4.0 * STEP);
        assert!(event.now().is.past_its_warning);
    }
}

#[test]
fn only_one_that_stands_for_its_notice_says_so_and_by_the_hand_alone_where_its_row_does() {
    for (stands, by_hand) in [(false, false), (true, false), (true, true)] {
        let row = row_of(|d| {
            d.notice = Some(NoticeSpec::at(100.0));
            let chase = PursuitSpec::at(90.0);
            d.pursuit = Some(if stands { chase.standing() } else { chase });
            if by_hand {
                d.warning = d.warning.clone().by_the_raised_hand_alone();
            }
        });
        let mut street = Street::new();
        let mut event = street.with(
            &row,
            vec![does(|core, _| {
                if core.is_waiting() {
                    core.notice_her();
                }
            })],
        );
        assert!(!event.now().is.standing_for_its_notice, "while it waits");
        street.step(&mut event, STEP);
        assert_eq!(event.now().is.standing_for_its_notice, stands);
        assert_eq!(event.now().is.warning_by_his_hand_alone, by_hand);
        street.step(&mut event, 3.0);
        assert!(!event.now().is.standing_for_its_notice, "once it comes");
        assert!(!event.now().is.warning_by_his_hand_alone);
    }
}

#[test]
fn a_solid_thing_stops_people_in_a_square_round_it_and_a_raised_boom_nobody() {
    let row = row_of(|d| d.body = disc());
    let mut street = Street::new();
    let event = street.with(&row, Vec::new());
    let at = event.now().place;
    assert!(event.now().solid.is_some());
    let half = Vec2::new(row.solid_reach(), row.solid_reach());
    let solid = event.now().solid_box.expect("solid");
    assert_eq!((solid.position, solid.size), (at - half, half * 2.0));

    let boom = row_of(|d| d.body = disc().while_lowered());
    let mut street = Street::new();
    let gate = street.gates.add(GateState::new(here(), false));
    let mut spawn = asked(&boom);
    spawn.gate = Some(gate);
    let mut event = street.spawned(&spawn, Vec::new());
    assert!(event.now().solid.is_none() && event.now().solid_box.is_none());
    street.gates.gate_to_move(gate).set_boom_up(false);
    street.step(&mut event, 2.0 * STEP);
    assert!(event.now().solid.is_some(), "its arm is down");
}

#[test]
fn what_turns_solid_once_it_starts_waits_until_she_is_a_hair_clear_of_it() {
    let row = row_of(|d| d.body = disc().once_it_starts());
    assert_eq!(row.body().solid_from(), SolidWhen::OnceItStarts);
    let keeps_off = row.solid_reach() + tuning::PLAYER_BODY_RADIUS;
    let mut street = Street::new();
    let mut event = street.with(&row, Vec::new());
    street.put_her(event.now().place + Vec2::new(keeps_off - 0.5, 0.0));
    street.step(&mut event, 1.0);
    street.put_her(event.now().place + Vec2::new(keeps_off + 0.5, 0.0));
    street.step(&mut event, 0.2);
    assert!(event.now().solid.is_none(), "not while it warns");
    street.step(&mut event, 1.5);
    assert!(event.now().solid.is_some());

    let mut street = Street::new();
    let mut event = street.with(&row, Vec::new());
    street.put_her(event.now().place + Vec2::new(keeps_off - 0.5, 0.0));
    street.step(&mut event, 2.5);
    assert!(event.now().is.past_its_warning && event.now().solid.is_none());
}

/// Whether a car behind it takes it for parked.
fn is_parked(row: &Rc<EventDef>, word: Option<&EventWord>) -> bool {
    let mut street = Street::new();
    let its = Rc::new(Cell::new(None));
    let told = Rc::clone(&its);
    let goes = Answers {
        kind: Some(AbilityKind::Departure),
        leaves_at: Some(60.0),
        ..Answers::default()
    };
    let mut event = street.with(
        row,
        vec![
            does(move |core, _| told.set(Some(core.its_move()))),
            Box::new(goes),
        ],
    );
    street.step(&mut event, STEP);
    if let Some(word) = word {
        street.tell(&mut event, word);
    }
    let id = its.get().expect("it stepped");
    street
        .moves
        .proposed
        .the_move_mut(id)
        .expect("its move")
        .has_parked()
}

#[test]
fn a_car_behind_takes_it_for_parked_only_where_it_stays_for_good() {
    let stands = row_of(|d| d.body = disc().parked());
    assert!(is_parked(&stands, None));
    assert!(!is_parked(&stands, Some(&EventWord::Retire)));
    assert!(!is_parked(&row_of(|d| d.body = disc()), None));
    let drives_up = row_of(|d| {
        d.body = disc().parked();
        d.route = RouteSpec::at(60.0, Kind::AlongStreet).parking_where_it_arrives();
    });
    assert!(!is_parked(&drives_up, None), "on its way there");
    assert!(is_parked(&drives_up, Some(&EventWord::Retire)));
}

/// It and where it is on its way to: how fast it goes now, and as it is reckoned ahead.
fn going(row: &Rc<EventDef>, way: usize, seconds: f64, word: Option<&EventWord>) -> [Vec2; 2] {
    let mut street = Street::new();
    let mut spawn = asked(row);
    spawn.route = (0..way)
        .map(|at| here() + Vec2::new(0.0, 200.0 * at as f64))
        .collect();
    let goes = Answers {
        kind: Some(AbilityKind::Departure),
        leaves_at: Some(60.0),
        ..Answers::default()
    };
    let abilities: Vec<Box<dyn Ability>> = vec![
        Box::new(goes),
        does(|core, _| {
            if core.is_waiting() && core.row().pursues() && core.age() > 0.5 {
                core.notice_her();
            }
        }),
    ];
    let mut event = street.spawned(&spawn, abilities);
    street.step(&mut event, seconds);
    if let Some(word) = word {
        street.tell(&mut event, word);
    }
    [event.now().velocity, event.goes_at()]
}

#[test]
fn it_is_going_somewhere_only_on_a_way_and_past_what_holds_it_still() {
    let (still, down) = (Vec2::ZERO, Vec2::new(0.0, 60.0));
    let walks = row_of(|d| d.route = RouteSpec::at(60.0, Kind::AlongStreet));
    assert_eq!(going(&walks, 2, 0.1, None), [down, down]);
    assert_eq!(going(&walks, 1, 0.1, None), [still, still], "no way to go");
    assert_eq!(
        going(&walks, 2, 0.1, Some(&EventWord::TakeAway)),
        [still, still]
    );
    let parks = row_of(|d| {
        d.route = RouteSpec::at(60.0, Kind::AlongStreet).parking_where_it_arrives();
    });
    assert_eq!(
        going(&parks, 2, 2.5, Some(&EventWord::Retire)),
        [still, still]
    );
    let waits_to = row_of(|d| {
        d.route = RouteSpec::at(60.0, Kind::AlongStreet);
        d.warning = d.warning.holding_still();
    });
    assert_eq!(going(&waits_to, 2, 1.0, None), [still, still]);
    assert_eq!(going(&waits_to, 2, 2.5, None), [down, down]);
}

#[test]
fn a_chaser_that_noticed_her_is_on_its_way_though_it_holds_its_distance() {
    let row = waits_and_chases(Start::Notices, 1.5);
    let (still, chases) = (Vec2::ZERO, Vec2::new(0.0, 90.0));
    assert_eq!(going(&row, 0, 0.2, None), [still, still], "it waits");
    assert_eq!(going(&row, 0, 1.0, None), [still, chases], "it warns");
    assert_eq!(going(&row, 0, 4.0, None), [chases, chases]);
    assert_eq!(
        going(&row, 0, 4.0, Some(&EventWord::TakeAway)),
        [still, still]
    );
    assert_eq!(
        going(&row, 0, 4.0, Some(&EventWord::Retire)),
        [still, still],
        "leaving"
    );
}

#[test]
fn it_stops_at_the_standoff_of_its_chase() {
    let row = row_of(|d| d.pursuit = Some(PursuitSpec::at(90.0).lunging_from(30.0)));
    let found = Rc::new(Cell::new(0.0));
    let told = Rc::clone(&found);
    let mut street = Street::new();
    let mut event = street.with(
        &row,
        vec![does(move |core, _| told.set(core.charge_radius()))],
    );
    street.step(&mut event, STEP);
    assert_eq!(
        found.get(),
        base::pursuit::standoff(90.0, row.standoff_reach())
    );
}

#[test]
fn its_legs_go_round_once_for_every_seventy_px_it_covers() {
    let row = row_of(|_| {});
    let stride = Rc::new(Cell::new(0.0));
    let told = Rc::clone(&stride);
    let goes = Answers {
        kind: Some(AbilityKind::Departure),
        leaves_at: Some(100.0),
        ..Answers::default()
    };
    let mut street = Street::new();
    let mut event = street.with(
        &row,
        vec![does(move |core, _| told.set(core.stride())), Box::new(goes)],
    );
    for (px, wanted) in [(10.0, 0.9), (60.0, 6.3 - std::f64::consts::TAU)] {
        street.tell(&mut event, &EventWord::WalkOnByHand(px / 100.0));
        assert!(event.seen().is_walking && (event.seen().covered_last_step - px).abs() < 1e-3);
        street.step(&mut event, STEP);
        assert!(
            (stride.get() - wanted).abs() < 1e-6,
            "{} {wanted}",
            stride.get()
        );
        assert!(!event.seen().is_walking, "it stands");
    }
}

#[test]
fn the_box_it_is_drawn_in_goes_with_it_and_a_fixed_body_alone_names_its_tiles() {
    let fixed = row_of(|d| d.body = disc());
    let walks = row_of(|d| {
        d.body = disc().walked_through();
        d.route = RouteSpec::at(60.0, Kind::AlongStreet);
    });
    for (row, has_tiles) in [(fixed, true), (walks, false)] {
        let count = Rc::new(RefCell::new(Vec::new()));
        let told = Rc::clone(&count);
        let mut street = Street::new();
        let mut event = street.with(
            &row,
            vec![does(move |core, _| {
                *told.borrow_mut() = core.own_tiles().to_vec()
            })],
        );
        street.step(&mut event, STEP);
        let (tiles, drawn, at) = (count.borrow().clone(), event.now().drawn, event.now().place);
        assert_eq!(!tiles.is_empty(), has_tiles);
        for (n, tile) in tiles.iter().enumerate() {
            assert!(!tiles[n + 1..].contains(tile), "each once");
        }
        street.tell(&mut event, &EventWord::MoveTo(at + Vec2::new(320.0, 0.0)));
        street.step(&mut event, STEP);
        let moved = event.now().place - at;
        assert_eq!(event.now().drawn.position, drawn.position + moved);
        assert_eq!(
            count.borrow().first().map(|t| t.x),
            tiles.first().map(|t| t.x + 10)
        );
    }
}

#[test]
fn a_hut_guard_stands_beside_its_door_and_each_tile_has_its_picture() {
    let row = row_of(|d| {
        d.body = disc();
        d.hold = rows::HoldSpec::for_seconds(3.0);
        d.look = LookSpec::none().in_variants(3);
    });
    let open = ".".repeat(60);
    let mut street = Street::drawn(&[open.as_str(); 60]);
    let mut event = street.with(&row, Vec::new());
    let mut found = Vec::new();
    for tile in 0..6 {
        let at = here() + Vec2::new(32.0 * f64::from(tile), 0.0);
        street.tell(&mut event, &EventWord::MoveTo(at));
        let feet = event.now().guard.expect("it holds her").feet;
        assert_eq!(feet - event.now().place, Vec2::new(22.0, 0.0));
        let cell = street.ground.map.grid().tile_at(event.now().place);
        let variant = i64::from(event.seen().variant);
        assert_eq!(variant, row.look().variant_at(cell));
        found.push(variant);
    }
    assert!(
        found.iter().any(|variant| *variant != found[0]),
        "{found:?}"
    );
}

#[test]
fn a_hut_guard_stands_before_its_front_on_a_street_running_up() {
    let row = row_of(|d| {
        d.body = disc();
        d.hold = rows::HoldSpec::for_seconds(3.0);
    });
    let up_the_screen = format!("..====..{}", "#".repeat(52));
    let mut street = Street::drawn(&[up_the_screen.as_str(); 60]);
    let mut event = street.with(&row, Vec::new());
    for column in [1, 6] {
        let at = street
            .ground
            .map
            .grid()
            .middle_of(base::Cell::new(column, 16));
        street.tell(&mut event, &EventWord::MoveTo(at));
        let feet = event.now().guard.expect("it holds her").feet;
        assert_eq!(feet - event.now().place, Vec2::new(0.0, 15.0), "{column}");
    }
}

#[test]
fn a_body_held_where_it_was_stops_people_there_and_not_where_its_figure_went() {
    let row = row_of(|d| d.body = disc());
    let pinned = here() + Vec2::new(100.0, 0.0);
    let mut street = Street::new();
    let mut event = street.with(
        &row,
        vec![does(move |core, _| core.pin_its_body(Some(pinned)))],
    );
    street.step(&mut event, 2.0 * STEP);
    assert_eq!(event.now().body_place, pinned);
    assert_eq!(event.now().solid.expect("solid").1, pinned);
    let solid = event.now().solid_box.expect("solid");
    assert_eq!(solid.position + solid.size * 0.5, pinned);
}

#[test]
fn walkers_go_round_its_move_by_the_reach_and_the_sort_of_its_body() {
    for round in [false, true] {
        let row = row_of(|d| {
            d.body = if round {
                disc().walked_round()
            } else {
                disc().walked_through()
            }
        });
        let mut street = Street::new();
        let its = Rc::new(Cell::new(None));
        let told = Rc::clone(&its);
        let mut event = street.with(
            &row,
            vec![does(move |core, _| told.set(Some(core.its_move())))],
        );
        street.step(&mut event, STEP);
        let id = its.get().expect("it stepped");
        let the_move = street.moves.proposed.the_move_mut(id).expect("its move");
        assert_eq!(the_move.is_walked_round(), round);
        assert_eq!(the_move.body_radius(), ports::mover_for(&row).body_reach());
    }
}
