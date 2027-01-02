//! What an event hands on: to the others ([`EventNow`]), to its look ([`EventSeen`]) and to its plan.
//!
//! Each value is asked in a state that differs from what an event is made with, since a line that is left out or takes
//! another's value shows nowhere else: nothing in the core reads what it hands on.

use super::*;
use base::Rect;
use facts::BodyStance;
use ports::{AbilityAsk, EventIs, EventSeen, FrontNow, FrontParts};
use rows::event_def::Look;
use rows::{HoldSpec, HuntSpec, LethalSpec, NoticeSpec, PursuitSpec, RouteSpec, VehicleSpec};

fn says(ask: AbilityAsk) -> Box<dyn Ability> {
    Box::new(Answers {
        says: vec![ask],
        leaves_at: Some(60.0),
        ..Answers::default()
    })
}
/// It goes `by` in each step and looks that way.
fn goes(by: Vec2) -> Box<dyn Ability> {
    does(move |core, around| {
        core.turn_to(by.normalized());
        core.step_by(by, around);
    })
}
/// It notices her in its first step, and its charge begins in its second.
fn notices_and_charges() -> Box<dyn Ability> {
    does(|core, around| {
        if core.is_waiting() {
            core.notice_her();
        } else {
            core.charge_began(&mut around.on);
        }
    })
}
/// One who waits for her within 100 px and comes at 90 px a second.
fn chaser(set: impl FnOnce(&mut rows::EventDraft)) -> Rc<EventDef> {
    row_of(|d| {
        d.notice = Some(NoticeSpec::at(100.0));
        d.pursuit = Some(PursuitSpec::at(90.0).warning_for(1.0));
        set(d);
    })
}

#[test]
fn what_it_is_said_to_be_is_what_it_is_and_nothing_else() {
    let mut street = Street::new();
    let is = EventIs::default();
    let mut look_at = |row: &Rc<EventDef>, abilities, seconds, words: &[EventWord]| {
        let mut event = street.with(row, abilities);
        street.step(&mut event, seconds);
        for word in words {
            street.tell(&mut event, word);
        }
        let (now, seen) = (event.now(), event.seen());
        assert_eq!(seen.phase, now.phase);
        assert_eq!(seen.is, now.is);
        assert_eq!(
            [
                seen.is_waiting,
                seen.is_telegraphing,
                seen.is_standing_for_its_notice
            ],
            [
                now.is.waiting,
                now.is.telegraphing,
                now.is.standing_for_its_notice
            ]
        );
        now.is
    };
    let plain = row_of(|_| {});
    assert_eq!(
        look_at(&plain, vec![], STEP, &[]),
        EventIs {
            telegraphing: true,
            ..is
        }
    );
    let walks = row_of(|d| d.route = RouteSpec::at(20.0, Kind::AlongStreet));
    assert_eq!(
        look_at(&walks, vec![], 2.1, &[EventWord::Silence]),
        EventIs {
            past_its_warning: true,
            moving: true,
            silenced: true,
            ..is
        }
    );
    let lamp = row_of(|d| {
        d.kind = base::EventKind::Ambient;
        d.field = d.field.as_one_barrier();
        d.lethal = LethalSpec::at_its_core();
    });
    assert_eq!(
        look_at(&lamp, vec![], 2.1, &[]),
        EventIs {
            past_its_warning: true,
            ambient: true,
            counted_as_one_barrier: true,
            ending_the_day: true,
            ..is
        }
    );
    let waits = EventIs {
        pursuing: true,
        sent_at_her: true,
        warning_by_radius: true,
        ..is
    };
    let robber = chaser(|_| {});
    assert_eq!(
        look_at(&robber, vec![], 1.0, &[]),
        EventIs {
            waiting: true,
            ..waits
        }
    );
    let by_hand = chaser(|d| {
        d.pursuit = Some(PursuitSpec::at(90.0).warning_for(1.0).standing());
        d.warning = rows::WarningSpec::lasting(2.0).by_the_raised_hand_alone();
    });
    assert_eq!(
        look_at(&by_hand, vec![notices_and_charges()], STEP, &[]),
        EventIs {
            telegraphing: true,
            standing_for_its_notice: true,
            warning_by_his_hand_alone: true,
            ..waits
        }
    );
    let taker = chaser(|d| {
        d.pursuit = Some(
            PursuitSpec::at(90.0)
                .warning_for(1.0)
                .after_a_passer_by(&rows::TakeSpec::a_passer_by()),
        );
    });
    let charges = EventIs {
        past_its_warning: true,
        chasing: true,
        ..waits
    };
    assert_eq!(
        look_at(&taker, vec![notices_and_charges()], 1.2, &[]),
        EventIs {
            after_a_passer_by: true,
            ..charges
        }
    );
    assert_eq!(
        look_at(
            &robber,
            vec![notices_and_charges(), says(AbilityAsk::HasStoppedHer)],
            1.2,
            &[]
        ),
        EventIs {
            stopping_her: true,
            ..charges
        }
    );
    assert_eq!(
        look_at(
            &robber,
            vec![notices_and_charges(), says(AbilityAsk::IsFacingHer)],
            1.2,
            &[EventWord::GiveUpTheChase]
        ),
        EventIs {
            facing_her_shut_off: true,
            given_up: true,
            past_its_warning: false,
            chasing: false,
            ..charges
        }
    );
    let car = row_of(|d| {
        d.body = rows::BodySpec::footprint(base::GroundShape::point(10.0));
        d.vehicle = Some(VehicleSpec::driving().called_to_a_scene());
    });
    let on_a_call = EventIs {
        past_its_warning: true,
        driving: true,
        on_a_call: true,
        ..is
    };
    assert_eq!(look_at(&car, vec![], 2.1, &[]), on_a_call);
    let leaves = says(AbilityAsk::MenAreOut);
    assert_eq!(
        look_at(&car, vec![leaves], 2.1, &[EventWord::Retire]),
        EventIs {
            past_its_warning: false,
            on_a_call: false,
            ..on_a_call
        }
    );
    let goes_in = does(|core, _| core.go_inside(here()));
    assert!(look_at(&plain, vec![goes_in], STEP, &[]).inside);
}

#[test]
fn a_car_her_men_wait_in_is_on_a_call_while_it_stands_for_her() {
    let row = row_of(|d| {
        d.body = rows::BodySpec::footprint(base::GroundShape::point(10.0));
        d.vehicle = Some(VehicleSpec::driving().called_by_her());
        d.hunting = Some(HuntSpec::letting_out(1));
    });
    for (ask, on_a_call) in [
        (AbilityAsk::StandsForHer, true),
        (AbilityAsk::RunsItsRoute, false),
    ] {
        let mut street = Street::new();
        let mut event = street.with(&row, vec![says(ask)]);
        street.step(&mut event, STEP);
        assert_eq!(event.now().is.on_a_call, on_a_call);
        assert_eq!(event.seen().is_on_a_call, on_a_call);
        let man = row_of(|_| {});
        street.tell(&mut event, &EventWord::LetsOutAs(Rc::clone(&man)));
        let vehicle = event.now().vehicle.as_ref().expect("a vehicle");
        assert!(!vehicle.has_parked);
        assert!(
            vehicle
                .lets_out
                .as_ref()
                .is_some_and(|row| Rc::ptr_eq(row, &man))
        );
    }
    let mut street = Street::new();
    let mut event = street.with(&row, vec![does(|core, _| core.go_to(EventPhase::Parked))]);
    street.step(&mut event, STEP);
    assert!(event.now().vehicle.as_ref().expect("a vehicle").has_parked);
}

#[test]
fn one_sent_after_its_warning_says_so_and_a_pelican_is_drawn_as_one() {
    let mut street = Street::new();
    let mut spawn = asked(&row_of(|_| {}));
    (spawn.was_warned, spawn.is_the_pelican) = (true, true);
    let event = street.spawned(&spawn, Vec::new());
    assert!(event.now().is.warned_of && event.now().is.drawn_as_the_pelican);
}

#[test]
fn its_reaches_are_those_of_its_noise_its_catch_its_body_and_what_it_trails() {
    let mut street = Street::new();
    let reach = |street: &mut Street, row: &Rc<EventDef>| {
        let event = street.with(row, Vec::new());
        let reach = event.now().reach;
        [reach.heard, reach.core, reach.solid, reach.out_of_sight]
    };
    let trails = tuning::OUT_OF_SIGHT + 70.0;
    let quiet = row_of(|d| {
        d.body = disc();
        d.look = d.look.trailing(70.0);
    });
    assert_eq!(reach(&mut street, &quiet), [150.0, 40.0, 12.0, trails]);
    let deadly = row_of(|d| d.lethal = LethalSpec::within(20.0));
    let plain = tuning::OUT_OF_SIGHT;
    assert_eq!(reach(&mut street, &deadly), [150.0, 20.0, 0.0, plain]);
}

#[test]
fn a_step_is_seen_from_where_it_was_to_where_it_is() {
    let mut street = Street::new();
    let row = row_of(|d| d.route = RouteSpec::at(120.0, Kind::AlongStreet));
    let mut spawn = asked(&row);
    spawn.route = vec![here(), here() + Vec2::new(500.0, 0.0)];
    spawn.aged = 7.0;
    let mut event = street.spawned(&spawn, vec![goes(Vec2::new(2.0, 0.0))]);
    assert_eq!(event.seen().place_before, here());
    street.step(&mut event, 3.0 * STEP);
    let (now, seen) = (event.now(), event.seen());
    let steps = |count: f64| here() + Vec2::new(2.0 * count, 0.0);
    assert_eq!((seen.place_before, seen.place), (steps(2.0), steps(3.0)));
    assert_eq!((now.place, now.body_place), (steps(3.0), steps(3.0)));
    assert_eq!(
        (now.facing, seen.facing, seen.axis),
        (Vec2::RIGHT, Vec2::RIGHT, Vec2::DOWN)
    );
    assert_eq!(now.velocity, Vec2::new(120.0, 0.0));
    assert_eq!(
        (now.ways.as_slice(), seen.has_a_way),
        (&spawn.route[..], true)
    );
    assert_eq!((seen.travelled, seen.covered_last_step), (6.0, 2.0));
    assert!(seen.is_walking && (seen.clock - 3.0 * STEP).abs() < 1e-9);
    assert!((seen.age - 7.0 - 3.0 * STEP).abs() < 1e-9 && now.age == seen.age);
    let mut stands = street.with(&row, Vec::new());
    street.step(&mut stands, STEP);
    assert!(!stands.seen().is_walking && !stands.seen().has_a_way);
}

#[test]
fn one_moved_or_come_back_is_not_slid_there() {
    let mut street = Street::new();
    let mut event = street.with(&row_of(|_| {}), vec![goes(Vec2::new(2.0, 0.0))]);
    street.step(&mut event, 1.0);
    let there = Vec2::new(1200.0, 1000.0);
    street.tell(&mut event, &EventWord::MoveTo(there));
    assert_eq!(
        (event.seen().place, event.seen().place_before),
        (there, there)
    );
    let saved = event.save();
    let sets_it = move |core: &mut dyn EventCore| core.arrive_at(there);
    struct OnItsRoute<F>(F);
    impl<F: Fn(&mut dyn EventCore)> Ability for OnItsRoute<F> {
        fn kind(&self) -> AbilityKind {
            AbilityKind::RouteWalk
        }
        fn step(&mut self, _: &mut dyn EventCore, _: &mut AroundAnEvent<'_>, _: f64) {}
        fn stand_on_its_route(&mut self, core: &mut dyn EventCore, _: &mut GroundAndPlans<'_>) {
            (self.0)(core);
        }
    }
    let mut spawn = asked(&row_of(|d| {
        d.route = RouteSpec::at(20.0, Kind::AlongStreet)
    }));
    spawn.route = vec![here(), there];
    let mut again = street.spawned(&spawn, vec![Box::new(OnItsRoute(sets_it))]);
    street.around(|around| again.restore(&saved, &mut around.on));
    assert_eq!(
        (again.seen().place, again.seen().place_before),
        (there, there)
    );
    assert_eq!(again.seen().travelled, event.seen().travelled);
}

#[test]
fn a_look_is_told_of_the_power_the_arrow_and_how_loud_it_is() {
    let mut street = Street::new();
    let mut event = street.with(&row_of(|_| {}), Vec::new());
    for (has_power, arrow) in [(true, None), (false, Some(Vec2::new(0.0, -1.0)))] {
        (street.lamps.has_power, street.placards_point_at) = (has_power, arrow);
        street.step(&mut event, STEP);
        assert_eq!(event.seen().has_power, has_power);
        assert_eq!(event.seen().placards_point_at, arrow);
    }
    street.step(&mut event, 2.0);
    assert_eq!(event.seen().intensity, 1.0);
    street.tell(&mut event, &EventWord::Silence);
    assert!(event.seen().intensity == 0.0 && event.seen().is_silenced);
}

/// The front of a house whose door is `tiles` north of where an event is asked for, its wall `head` px high.
fn front_to_the_north(tiles: f64, head: f64) -> (FrontNow, FrontParts) {
    let front = FrontNow {
        house: 1,
        side: base::Cell::new(0, 1),
        wall: Rect::default(),
        door: here() + Vec2::new(0.0, -32.0 * tiles),
        inward: Vec2::new(0.0, -1.0),
        floors: 3,
    };
    let parts = FrontParts {
        head,
        ..FrontParts::default()
    };
    (front, parts)
}

#[test]
fn a_street_fire_burns_on_the_front_a_tile_north_of_it_looked_for_once() {
    let head = |event: &Event| event.seen().front.as_ref().map(|front| front.head);
    let mut street = Street::new();
    let fire = street.rows.by_id("burning_building").expect("a row");
    for (tiles, found) in [(1.0, Some(-96.0)), (1.5, None)] {
        street.fronts.fronts = vec![front_to_the_north(tiles, -96.0)];
        let mut event = street.with(&fire, Vec::new());
        street.step(&mut event, STEP);
        assert_eq!(head(&event), found, "{tiles} tiles off");
        // Whatever stands there later, it is not asked again.
        street.fronts.fronts = vec![front_to_the_north(0.5, -64.0)];
        street.step(&mut event, STEP);
        assert_eq!(head(&event), found, "{tiles} tiles off, asked again");
    }
}

#[test]
fn neither_the_fire_on_the_stairs_nor_a_thing_that_is_no_fire_asks_for_a_front() {
    let mut street = Street::new();
    street.fronts.fronts = vec![front_to_the_north(1.0, -96.0)];
    let stairs = Rc::clone(street.rows.building_fire());
    for row in [stairs, row_of(|_| {})] {
        let mut event = street.with(&row, Vec::new());
        street.step(&mut event, STEP);
        assert!(event.seen().front.is_none(), "{}", row.id());
    }
}

#[test]
fn a_look_is_told_how_a_body_stands_and_where_a_huts_door_is_wherever_it_is_put() {
    let mut street = Street::new();
    let row = row_of(|d| d.body = disc());
    // Two tiles of sidewalks beside streets that run up, the houses west of the one and east of the other.
    let beside = |street: &Street, inward: base::Cell| {
        let world: &dyn facts::WorldMap = &street.ground;
        let tiles = (0..60).flat_map(|x| (0..60).map(move |y| base::Cell::new(x, y)));
        let mut found = tiles.filter(|&tile| world.sidewalk_inward(tile) == inward);
        world.tile_to_world(found.next().expect("such a sidewalk"))
    };
    let (west, east) = (
        beside(&street, base::Cell::new(-1, 0)),
        beside(&street, base::Cell::new(1, 0)),
    );
    let mut event = street.spawned(&Spawn::at(&row, west, Vec2::new(0.0, 1.0)), Vec::new());
    for (at, doorway) in [
        (west, base::Cell::new(1, 0)),
        (east, base::Cell::new(-1, 0)),
    ] {
        street.tell(&mut event, &EventWord::MoveTo(at));
        let seen = event.seen();
        assert_eq!(seen.doorway, doorway);
        let stance = seen.stance.as_deref().expect("how it stands");
        let world: &dyn facts::WorldMap = &street.ground;
        let stands = BodyStance::of(world, &row, at, Vec2::new(0.0, 1.0));
        assert_eq!(stance.row().id(), row.id());
        assert_eq!(stance.center(), stands.center());
        assert_eq!(stance.lies_vertically(), stands.lies_vertically());
        assert_eq!(seen.footprint, stance.footprint());
    }
}

#[test]
fn only_a_chaser_who_waits_and_sees_her_looks_at_her() {
    let to_her = Vec2::new(130.0, 0.0);
    let looks = |row: &Rc<EventDef>, wall: bool, noticed: bool| {
        let mut street = Street::new();
        street.put_her(here() + to_her);
        if wall {
            street.ways.shut.push(base::Cell::new(27, 25));
        }
        let abilities = if noticed {
            vec![notices_and_charges()]
        } else {
            Vec::new()
        };
        let mut event = street.with(row, abilities);
        street.step(&mut event, STEP);
        event.seen().looks_at_her
    };
    let robber = chaser(|_| {});
    assert_eq!(looks(&robber, false, false), Some(to_her));
    assert_eq!(looks(&robber, true, false), None, "a wall between");
    assert_eq!(looks(&robber, false, true), None, "he comes for her");
    let waits = row_of(|d| d.notice = Some(NoticeSpec::at(100.0)));
    assert_eq!(looks(&waits, false, false), None, "a thing looks at nobody");
}

#[test]
fn a_guard_says_whom_he_holds_and_for_how_long_and_when_his_hand_is_up() {
    let row = row_of(|d| {
        d.body = disc();
        d.hold = HoldSpec::for_seconds(3.0).again();
    });
    let mut street = Street::new();
    let mut event = street.with(&row, Vec::new());
    let guard = event.now().guard.expect("he holds her");
    let wanted = GuardNow {
        is_a_boom: false,
        is_raised: false,
        moved_at: f64::NEG_INFINITY,
        detains_her: true,
        detains_again: true,
        inspects_her: true,
        is_chatting: false,
        has_chatted: false,
        is_warning: false,
        is_gone: false,
        detain_distance: row.detain_distance(),
        detains_for: 3.0,
        feet: event.now().place + event.core.guard_from_here,
    };
    assert_eq!(guard, wanted);
    assert!(guard.detain_distance > 0.0 && guard.feet != event.now().place);
    assert_eq!(event.seen().guard, Some(guard));
    for is_up in [true, false] {
        street.tell(&mut event, &EventWord::RaiseTheGuardsHand(is_up));
        assert_eq!(event.now().guard.expect("he").is_warning, is_up);
    }
    let once = row_of(|d| d.hold = HoldSpec::for_seconds(3.0));
    let event = street.with(&once, Vec::new());
    let guard = event.now().guard.expect("he holds her");
    assert!(guard.detains_her && !guard.detains_again && !guard.inspects_her);
    assert!(
        street
            .with(&row_of(|_| {}), Vec::new())
            .now()
            .guard
            .is_none()
    );
}

#[test]
fn a_boom_says_that_it_is_up_and_since_when() {
    let boom = row_of(|d| d.body = disc().while_lowered());
    let mut street = Street::new();
    let gate = street.gates.add(facts::GateState::new(here(), false));
    street.gates.gate_to_move(gate).set_boom_up(false);
    let mut spawn = asked(&boom);
    (spawn.gate, spawn.aged) = (Some(gate), 9.0);
    let mut event = street.spawned(&spawn, Vec::new());
    street.step(&mut event, 1.0);
    let guard = event.now().guard.expect("a boom");
    assert!(guard.is_a_boom && !guard.is_raised && !guard.detains_her);
    assert_eq!(guard.moved_at, f64::NEG_INFINITY);
    street.gates.gate_to_move(gate).set_boom_up(true);
    street.step(&mut event, STEP);
    let since = event.seen().clock;
    street.step(&mut event, 0.5);
    let guard = event.now().guard.expect("a boom");
    assert!(guard.is_raised && since > 1.0);
    assert_eq!(guard.moved_at, since, "by its own clock");
}

#[test]
fn one_saved_while_it_warns_has_left_nothing_yet_and_warns_as_long_as_before() {
    let left = row_of(|_| {});
    let row = row_of(|d| d.aftermath = rows::Aftermath::none().then(&left));
    for (seconds, has_left) in [(1.5, false), (2.5, true)] {
        let mut street = Street::new();
        let mut event = street.with(&row, Vec::new());
        street.step(&mut event, seconds);
        let mut again = street.with(&row, Vec::new());
        street.around(|around| again.restore(&event.save(), &mut around.on));
        assert_eq!(again.now().is.telegraphing, !has_left);
        street.step(&mut again, 0.45);
        assert_eq!(again.now().is.telegraphing, !has_left, "{seconds}");
        street.step(&mut again, 0.1);
        assert!(again.now().is.past_its_warning);
        assert_eq!(again.leaves_behind().is_none(), has_left, "{seconds}");
    }
}

#[test]
fn a_task_that_is_done_sends_away_what_would_have_parked() {
    let row = row_of(|d| {
        d.route = RouteSpec::at(60.0, Kind::AlongStreet).parking_where_it_arrives();
    });
    let mut street = Street::new();
    let mut event = street.with(&row, vec![says(AbilityAsk::MenAreOut)]);
    street.tell(&mut event, &EventWord::LeaveForACompletedTask);
    assert_eq!(event.now().phase, EventPhase::Leaving);
}

#[test]
fn a_caret_goes_with_the_event_and_with_its_noise() {
    let deadly = row_of(|d| d.lethal = LethalSpec::at_its_core());
    let loud = row_of(|d| d.field = rows::FieldSpec::of(200.0, 40.0, 300.0));
    let marked = |row: &Rc<EventDef>, px: f64| {
        let mut street = Street::new();
        street.put_her(here() + Vec2::new(px, 0.0));
        let mut event = street.with(row, vec![says(AbilityAsk::MenAreOut)]);
        street.lands = Some(ports::AllThatLands {
            her: street.her.ground,
            her_velocity: Vec2::new(-30.0, 0.0),
            decay_rate: 0.0,
            sensitivity: 1.0,
            total: 1.0,
            decay_taken: 0.0,
        });
        street.step(&mut event, STEP);
        assert!(event.seen().caret.is_some());
        (street, event)
    };
    for word in [EventWord::Retire, EventWord::TakeAway] {
        let (mut street, mut event) = marked(&deadly, 0.0);
        street.tell(&mut event, &word);
        assert!(event.now().phase >= EventPhase::Leaving);
        assert_eq!(event.seen().caret, None, "{word:?}");
    }
    let (mut street, mut event) = marked(&loud, 150.0);
    street.tell(&mut event, &EventWord::RaiseTheGuardsHand(false));
    assert!(
        event.seen().caret.is_some(),
        "a word that changes nothing of it"
    );
    street.tell(&mut event, &EventWord::Silence);
    assert_eq!(event.seen().caret, None, "silent now");
}

#[test]
fn a_mark_on_a_thing_that_comes_past_a_wall_goes_by_where_it_will_be() {
    // A house of three tiles across from two tiles beside him on, which ends five tiles below him.
    let open = ".".repeat(60);
    let plain = Street::drawn(&[open.as_str(); 60]);
    let grid = plain.ground.map.grid();
    let (its, ends) = (grid.tile_at(here()), grid.tile_at(here()).y + 5);
    let house = usize::try_from(its.x + 2).expect("on the map");
    let house = format!("{}###{}", ".".repeat(house), ".".repeat(57 - house));
    let lines: Vec<&str> = (0..60)
        .map(|row| if row < ends { &*house } else { &*open })
        .collect();
    let mut street = Street::drawn(&lines);
    let row = row_of(|d| {
        d.route = RouteSpec::at(100.0, Kind::AlongStreet);
        d.field = rows::FieldSpec::of(10.0, 40.0, 400.0);
    });
    let mut spawn = asked(&row);
    spawn.route = vec![here(), here() + Vec2::new(0.0, 900.0)];
    let mut event = street.spawned(&spawn, Vec::new());
    street.step(&mut event, 2.1);
    let beyond = here() + Vec2::new(250.0, 0.0);
    assert_eq!(event.gives_at(&street.ground, beyond, 0.0), 0.0);
    assert_eq!(event.gives_at(&street.ground, beyond, 0.1), 0.0);
    let below = grid.start_of(base::Cell::new(0, ends)).y() + 40.0;
    let under = Vec2::new(beyond.x(), below);
    assert!(
        event.gives_at(&street.ground, under, 2.0) > 0.0,
        "past it by then"
    );
    // And one that is on the open now and will be behind it.
    let mut spawn = asked(&row);
    spawn.at = Vec2::new(here().x(), under.y());
    spawn.facing = Vec2::new(0.0, -1.0);
    spawn.route = vec![spawn.at, here()];
    let mut event = street.spawned(&spawn, Vec::new());
    street.step(&mut event, 2.1);
    assert!(event.gives_at(&street.ground, under, 0.0) > 0.0);
    assert_eq!(event.gives_at(&street.ground, under, 3.0), 0.0);
}

/// Shows a bird and somebody held, as a flock's and a grab's own abilities do.
struct ShowsOthers;
impl Ability for ShowsOthers {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Grab
    }
    fn step(&mut self, _: &mut dyn EventCore, _: &mut AroundAnEvent<'_>, _: f64) {}
    fn shows(&self, _: &mut EventNow, seen: &mut EventSeen) {
        seen.holds = Some((seen.place + Vec2::new(12.0, -3.0), base::Color::WHITE));
        seen.flock = vec![ports::BirdSeen {
            heading: Vec2::DOWN,
            ..ports::BirdSeen::default()
        }];
    }
}

/// An event of the first row drawn with `look`, walked `by` in each step for `seconds`, and what its look is handed
/// after the last step and after it was asked again in that step, as the manager asks: it is the same.
fn carried_after(
    street: &mut Street,
    look: Look,
    mut spawn_at: Vec2,
    abilities: Vec<Box<dyn Ability>>,
    seconds: f64,
) -> (Event, ports::Carried) {
    let row = street.row(|row| row.look().picture() == look);
    let mut spawn = asked(&row);
    std::mem::swap(&mut spawn.at, &mut spawn_at);
    let mut event = street.spawned(&spawn, abilities);
    street.step(&mut event, seconds);
    let carried = event.seen().carried.clone();
    event.mind_her(&street.her);
    let _ = street.around(|around| event.meet_her(around));
    street.tell(&mut event, &EventWord::RaiseTheGuardsHand(false));
    assert_eq!(event.seen().carried, carried, "{look:?}: asked again");
    (event, carried)
}

#[test]
fn what_its_looks_go_on_by_is_handed_on_and_asking_again_in_a_step_takes_it_no_further() {
    let mut street = Street::new();
    let slanting = || vec![goes(Vec2::new(0.4, 0.3))];

    let (event, walker) = carried_after(&mut street, Look::DogWalker, here(), slanting(), 1.0);
    // The stride goes on once for the ground of each step, however often the step is told of.
    let travelled = event.seen().travelled;
    assert!(travelled > 29.0);
    let turns = (travelled * 0.09).rem_euclid(std::f64::consts::TAU);
    assert!(
        (walker.gait_phase - turns).abs() < 1e-9,
        "{} {turns}",
        walker.gait_phase
    );
    assert!(walker.ground > 0.0 && walker.dog_ground > 0.0);
    assert!(walker.dog_at != Vec2::ZERO && walker.dog_way != 0);
    assert!(walker.dog_at_before != Vec2::ZERO && walker.dog_covered_last_step > 0.0);
    // By the place one is put down one shifts about unlike the next.
    let other = carried_after(
        &mut street,
        Look::DogWalker,
        here() + Vec2::new(64.0, 0.0),
        slanting(),
        STEP,
    )
    .1;
    assert!(walker.idle_offset != other.idle_offset);
    assert!((0.0..1.0).contains(&walker.idle_offset));

    let row = street.row(|row| row.look().picture() == Look::Yeller);
    let mut event = street.with(&row, slanting());
    let mut ranted = false;
    for _ in 0..1800 {
        street.step(&mut event, STEP);
        let carried = &event.seen().carried;
        ranted |= carried.is_ranting && carried.rant_ground > 0.0;
    }
    assert!(ranted);

    let (event, dog) = carried_after(&mut street, Look::ChargingDog, here(), slanting(), 1.0);
    assert!(dog.charge_pose.is_some() && dog.charge_into > 0.0);
    assert_eq!(dog.charge_way, event.seen().way);
    assert!(dog.charge_way != 0);

    let shows: Vec<Box<dyn Ability>> = vec![Box::new(ShowsOthers)];
    let held = carried_after(&mut street, Look::Robber, here(), shows, STEP).1;
    assert_eq!(held.held_at, Vec2::new(12.0, -3.0));
    assert_eq!(held.bird_ways, [2]);
}

/// It runs on as it leaves, as what leaves does.
struct RunsOff;
impl Ability for RunsOff {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Departure
    }
    fn step(&mut self, _: &mut dyn EventCore, _: &mut AroundAnEvent<'_>, _: f64) {}
    fn step_leaving(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, _: f64) {
        core.step_by(Vec2::new(3.0, 0.0), around);
    }
    fn leaves_at(&self, _: &dyn EventState) -> Option<f64> {
        Some(180.0)
    }
}

#[test]
fn a_dog_that_leaves_and_stares_at_her_is_handed_on_as_standing_to() {
    let pose = |stares: bool| {
        let mut street = Street::new();
        let row = street.row(|row| row.look().picture() == Look::ChargingDog);
        let mut abilities: Vec<Box<dyn Ability>> = vec![Box::new(RunsOff)];
        let asked = stares.then_some(AbilityAsk::IsFacingHer);
        abilities.push(Box::new(Answers {
            says: asked.into_iter().collect(),
            ..Answers::default()
        }));
        let mut event = street.with(&row, abilities);
        street.step(&mut event, 0.5);
        street.tell(&mut event, &EventWord::Retire);
        street.step(&mut event, 0.5);
        assert_eq!(event.seen().phase, EventPhase::Leaving);
        event.seen().carried.charge_pose.expect("a pose")
    };
    assert!(matches!(
        pose(true),
        ports::FigurePose::Alert | ports::FigurePose::AlertBarking
    ));
    assert!(!matches!(
        pose(false),
        ports::FigurePose::Alert | ports::FigurePose::AlertBarking
    ));
}
