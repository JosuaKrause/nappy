//! What an ability is lent: how an event is over, how its charge is told, and where the men of its vehicle get out.

use crate::the_event::event::Event;
use crate::the_event::testing::*;
use base::{Vec2, tuning};
use ports::{
    Ability, AbilityKind, AroundAnEvent, Begin, EventCore, EventNow, EventPhase, EventSeen,
    EventState, EventWord, LiveEvent, SeenGround, Told, VehicleDoor,
};
use rows::pursuit_spec::Start;
use rows::route_spec::Kind;
use rows::{Aftermath, EventDef, HuntSpec, PursuitSpec, RouteSpec};
use std::cell::RefCell;
use std::rc::Rc;

/// A departure that goes at 60 px a second and keeps what it was asked to begin.
struct Goes(Rc<RefCell<Vec<Begin>>>);

impl Ability for Goes {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Departure
    }
    fn step(&mut self, _core: &mut dyn EventCore, _around: &mut AroundAnEvent<'_>, _delta: f64) {}
    fn begin(
        &mut self,
        what: &Begin,
        _core: &mut dyn EventCore,
        _her: Option<&ports::HerNow>,
        _on: &mut ports::GroundAndPlans<'_>,
    ) -> bool {
        self.0.borrow_mut().push(what.clone());
        true
    }
    fn leaves_at(&self, _core: &dyn EventState) -> Option<f64> {
        Some(60.0)
    }
}

/// An event of `row` that does `act` in its first step, what it was asked to begin, and what was told of it since it
/// stood.
fn after_one_step(
    row: &Rc<EventDef>,
    route: Vec<Vec2>,
    act: impl Fn(&mut dyn EventCore, &mut AroundAnEvent<'_>) + 'static,
) -> (Street, Event, Vec<Begin>) {
    let mut street = Street::new();
    let begun = Rc::new(RefCell::new(Vec::new()));
    let mut spawn = asked(row);
    spawn.route = route;
    let mut done = false;
    let mut event = street.spawned(
        &spawn,
        vec![
            does(move |core, around| {
                if !done {
                    done = true;
                    act(core, around);
                }
            }),
            Box::new(Goes(Rc::clone(&begun))),
        ],
    );
    street.told.clear();
    street.step(&mut event, STEP);
    let begun = begun.borrow().clone();
    (street, event, begun)
}

fn leaving() -> Begin {
    Begin::Leaving {
        way: Vec::new(),
        speed: None,
        keep_off: base::CellRect::default(),
    }
}

#[test]
fn what_is_done_walks_away_stops_where_it_drove_to_or_is_simply_gone() {
    let plain = row_of(|_| {});
    let (_, event, begun) = after_one_step(&plain, Vec::new(), |core, around| {
        core.be_done(true, &mut around.on)
    });
    assert_eq!(event.now().phase, EventPhase::Leaving);
    assert!(begun.contains(&leaving()));

    let left = row_of(|_| {});
    let leaves = row_of(|d| d.aftermath = Aftermath::none().then(&left));
    let (_, event, _) = after_one_step(&leaves, Vec::new(), |core, around| {
        core.be_done(true, &mut around.on)
    });
    assert_eq!(
        event.now().phase,
        EventPhase::Gone,
        "its remains take its place"
    );

    let parks = row_of(|d| {
        d.route = RouteSpec::at(60.0, Kind::AlongStreet).parking_where_it_arrives();
    });
    let way = vec![
        here(),
        here() + Vec2::new(0.0, 90.0),
        here() + Vec2::new(40.0, 90.0),
    ];
    let (mut street, mut event, _) = after_one_step(&parks, way.clone(), |core, around| {
        core.be_done(true, &mut around.on)
    });
    assert_eq!(event.now().phase, EventPhase::Parked);
    assert_eq!(event.seen().travelled, 130.0, "the whole of its way");
    street.tell(&mut event, &EventWord::Retire);
    assert_eq!(event.now().phase, EventPhase::Parked, "done once");
    let (_, event, _) = after_one_step(&parks, way, |core, around| {
        core.be_done(false, &mut around.on)
    });
    assert_eq!(event.now().phase, EventPhase::Leaving, "it may not park");
}

#[test]
fn what_has_stopped_where_it_drove_to_is_not_done_a_second_time() {
    let parks = row_of(|d| {
        d.route = RouteSpec::at(60.0, Kind::AlongStreet).parking_where_it_arrives();
    });
    let mut step = 0;
    let goes = Rc::new(RefCell::new(Vec::new()));
    let mut street = Street::new();
    let mut event = street.with(
        &parks,
        vec![
            does(move |core, around| {
                step += 1;
                core.be_done(step == 1, &mut around.on);
            }),
            Box::new(Goes(goes)),
        ],
    );
    street.step(&mut event, 3.0 * STEP);
    assert_eq!(event.now().phase, EventPhase::Parked);
}

#[test]
fn one_shut_off_from_her_faces_her_for_a_moment_before_it_goes() {
    let (_, event, begun) = after_one_step(&row_of(|_| {}), Vec::new(), |core, around| {
        core.is_shut_off(&mut around.on)
    });
    assert_eq!(event.now().phase, EventPhase::Leaving);
    assert_eq!(begun.last(), Some(&Begin::FacingHerFirst(1.2)));
}

/// What is told of a chase that is warned, begins and is then ended by `end`.
fn chase_told(
    start: Start,
    counted_as: &'static str,
    end: fn(&mut dyn EventCore, &mut AroundAnEvent<'_>),
) -> (Vec<Told>, EventPhase) {
    let row = row_of(|d| {
        d.pursuit = Some(PursuitSpec::at(90.0).starting_by(start));
        d.counts_charges_as = counted_as;
    });
    let (mut street, event, _) = after_one_step(&row, Vec::new(), move |core, around| {
        core.warning_went_up(&mut around.on);
        core.charge_began(&mut around.on);
        end(core, around);
    });
    street
        .told
        .retain(|line| !matches!(line, Told::EventActivated(..)));
    (street.told.clone(), event.now().phase)
}

#[test]
fn a_chase_is_told_by_its_name_and_by_how_it_ended() {
    let (warned, began) = (Told::PursuitWarned("men"), Told::PursuitBegan("men"));
    let ended = |shaken_off| Told::PursuitEnded {
        row: "men",
        shaken_off,
    };
    let (told, _) = chase_told(Start::Notices, "men", |core, around| {
        core.be_done(true, &mut around.on)
    });
    assert_eq!(told, [warned.clone(), began.clone(), ended(false)]);
    let (told, _) = chase_told(Start::Notices, "men", |core, around| {
        core.give_up(&mut around.on)
    });
    assert_eq!(told, [warned.clone(), began.clone(), ended(true)]);
    let (told, phase) = chase_told(Start::Notices, "men", |core, around| {
        core.stopped_her(&mut around.on)
    });
    assert_eq!(told, [warned, began.clone(), Told::PursuitCaught("men")]);
    assert_eq!(phase, EventPhase::Stopped);
    let (told, _) = chase_told(Start::ChargesAtOnce, "", |_, _| {});
    assert_eq!(told, [Told::PursuitBegan("a_row")], "no warning to count");
    let (told, _) = chase_told(Start::Notices, "men", |core, around| {
        core.charge_is_over();
        core.be_done(true, &mut around.on)
    });
    assert_eq!(told.len(), 2, "what counted as over is not ended again");
}

#[test]
fn a_chaser_waits_for_her_again_or_leaves_its_barrier_alone() {
    let row = row_of(|d| {
        d.notice = Some(rows::NoticeSpec::at(100.0));
        d.pursuit = Some(PursuitSpec::at(90.0));
    });
    let (_, event, _) = after_one_step(&row, Vec::new(), |core, _| {
        core.notice_her();
        core.wait_for_her_again();
    });
    assert_eq!(event.now().phase, EventPhase::Waiting);
    assert!(event.now().is.waiting);
    let (_, event, _) = after_one_step(&row, Vec::new(), |core, _| {
        core.notice_her();
        core.be_only_its_barrier();
    });
    assert_eq!(event.now().phase, EventPhase::BarrierAlone);
    assert!(event.now().is.waiting && !event.now().is.chasing);
}

#[test]
fn a_held_notice_does_not_run() {
    let row = row_of(|d| {
        d.notice = Some(rows::NoticeSpec::at(100.0));
        d.pursuit = Some(PursuitSpec::at(90.0).warning_for(1.0));
    });
    let mut street = Street::new();
    let held = Rc::new(std::cell::Cell::new(true));
    let holds = Rc::clone(&held);
    let mut event = street.with(
        &row,
        vec![does(move |core, _| {
            if core.is_waiting() {
                core.notice_her();
            } else if holds.get() {
                core.hold_the_notice();
            }
        })],
    );
    street.step(&mut event, 3.0);
    assert!(event.now().is.telegraphing);
    held.set(false);
    street.step(&mut event, 1.1);
    assert!(event.now().is.past_its_warning);
}

#[test]
fn whoever_comes_out_of_a_door_appears_there_and_is_not_slid_there() {
    let there = here() + Vec2::new(64.0, 0.0);
    let (mut street, mut event, _) = after_one_step(&row_of(|_| {}), Vec::new(), move |core, _| {
        core.go_inside(there)
    });
    assert!(event.now().is.inside);
    assert_eq!(event.seen().place_before, here());
    let mut came = false;
    let mut out = street.with(
        &row_of(|_| {}),
        vec![does(move |core, _| {
            if !came {
                came = true;
                core.go_inside(there);
                core.come_out(there);
            }
        })],
    );
    street.step(&mut out, STEP);
    assert!(!out.now().is.inside);
    assert_eq!((out.now().place, out.seen().place_before), (there, there));
    street.step(&mut event, STEP);
}

/// Says that so many men of its vehicle are still to get out.
struct Owes(u8);

impl Ability for Owes {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Investigation
    }
    fn step(&mut self, _core: &mut dyn EventCore, _around: &mut AroundAnEvent<'_>, _delta: f64) {}
    fn shows(&self, now: &mut EventNow, _seen: &mut EventSeen) {
        if let Some(vehicle) = &mut now.vehicle {
            vehicle.officers_owed = self.0.into();
        }
    }
}

/// A man of 12 px reach whom a vehicle lets out no nearer her than 100 px.
fn man() -> Rc<EventDef> {
    row_of(|d| {
        d.body = disc();
        d.pursuit = Some(PursuitSpec::at(90.0).let_out_no_nearer_than(100.0));
    })
}

/// Where the two men of a parked thing that is no vehicle get out, facing down the screen with her `px` to its side.
fn places_of_two(px: f64) -> (Vec2, Vec<Vec<Vec2>>, bool) {
    let row = row_of(|d| {
        d.body = disc();
        d.hunting = Some(HuntSpec::letting_out(2));
    });
    let mut street = Street::new();
    street.put_her(here() + Vec2::new(px, 0.0));
    let clear = Rc::new(std::cell::Cell::new(false));
    let told = Rc::clone(&clear);
    let mut event = street.with(
        &row,
        vec![
            does(move |core, around| told.set(core.would_let_its_men_out_clear_of_her(around))),
            Box::new(Owes(2)),
        ],
    );
    street.tell(&mut event, &EventWord::LetsOutAs(man()));
    street.step(&mut event, STEP);
    let doors = event
        .now()
        .vehicle
        .as_ref()
        .expect("a vehicle")
        .doors
        .clone();
    (event.now().place, doors, clear.get())
}

#[test]
fn the_men_get_out_on_her_side_one_before_the_other_and_no_nearer_her_than_their_least_gap() {
    for (px, side, clear) in [(300.0, 1.0, true), (-300.0, -1.0, true), (60.0, 1.0, false)] {
        let (at, doors, may) = places_of_two(px);
        let out = side * (12.0 + 12.0 + 1.0);
        for (man, aside) in [(0, -14.0), (1, 14.0)] {
            let places: Vec<Vec2> = doors[man].iter().map(|place| *place - at).collect();
            let wanted = [(out, aside), (-out, aside), (0.0, 0.0)];
            assert_eq!(places, wanted.map(|(x, y)| Vec2::new(x, y)), "{px}");
        }
        assert_eq!(may, clear, "{px}");
    }
}

#[test]
fn men_get_out_of_a_parked_car_by_its_door_and_then_round_it_clear_of_its_ground() {
    for heading in [Vec2::new(0.0, 1.0), Vec2::new(1.0, 0.0)] {
        let mut street = Street::new();
        let row = row_of(|d| {
            d.look = rows::LookSpec::of(rows::event_def::Look::PoliceCar);
            d.body = rows::BodySpec::vehicle(&["police_car"]);
            d.hunting = Some(HuntSpec::letting_out(1));
        });
        assert!(row.body().stands_on_its_ground());
        let door = VehicleDoor::of(row.look().picture(), heading).expect("a door");
        let across = heading.orthogonal();
        street.put_her(here() + across * 300.0);
        let mut spawn = asked(&row);
        spawn.facing = heading;
        let mut event = street.spawned(&spawn, vec![Box::new(Owes(1))]);
        street.tell(&mut event, &EventWord::LetsOutAs(man()));
        let doors = event.now().vehicle.as_ref().expect("a vehicle").doors[0].clone();
        let ground = event.now().solid_box.expect("solid");
        let clear = 12.0 + 1.0 + door.stands_proud();
        for place in &doors {
            let out = (*place - event.now().place).abs();
            let beyond = |along: f64, half: f64| along - half;
            let far =
                beyond(out.x(), ground.size.x() * 0.5).max(beyond(out.y(), ground.size.y() * 0.5));
            assert!(far > clear - 1.0, "{heading:?} {place:?} {far}");
        }
        assert_eq!(doors.len(), 4);
        let toward_her = |place: Vec2| (place - event.now().place).dot(across);
        let upright = heading.y() != 0.0;
        let (her_side, other) = if upright {
            (doors[1], doors[2])
        } else {
            (doors[0], doors[1])
        };
        assert!(
            toward_her(her_side) > 0.0 && toward_her(other) < 0.0,
            "{doors:?}"
        );
    }
}

#[test]
fn a_van_after_a_passer_by_has_somebody_to_take_only_with_one_near_its_door() {
    let row = row_of(|d| {
        d.body = disc();
        d.hunting = Some(HuntSpec::letting_out(1));
    });
    let takes = row_of(|d| {
        d.body = disc();
        d.pursuit = Some(PursuitSpec::at(90.0).after_a_passer_by(&rows::TakeSpec::a_passer_by()));
    });
    for (walker_at, somebody) in [(200.0, true), (320.0, false)] {
        let mut street = Street::new();
        street.view = SeenGround::around(here());
        street.view.picture =
            base::Rect::at(here() - Vec2::new(900.0, 900.0), Vec2::new(1800.0, 1800.0));
        let walker = here() + Vec2::new(walker_at, 0.0);
        let coat = base::Color::BLACK;
        street
            .crowd
            .walkers
            .push((ports::WalkerId(1), walker, coat));
        let found = Rc::new(std::cell::Cell::new(!somebody));
        let told = Rc::clone(&found);
        let mut event = street.with(
            &row,
            vec![does(move |core, around| {
                told.set(core.has_someone_to_take(around))
            })],
        );
        street.tell(&mut event, &EventWord::LetsOutAs(Rc::clone(&takes)));
        street.step(&mut event, STEP);
        assert_eq!(found.get(), somebody, "{walker_at}");
    }
}

#[test]
fn a_warning_stands_in_her_view_only_where_she_sees_all_of_it() {
    let row = row_of(|d| {
        d.notice = Some(rows::NoticeSpec::at(100.0));
        d.pursuit = Some(PursuitSpec::at(90.0));
    });
    let set_on = row_of(|d| d.body = rows::BodySpec::vehicle(&["police_car"]));
    for (row, away, seen) in [
        (&row, 0.0, true),
        (&row, 2000.0, false),
        (&set_on, 2000.0, true),
        (&set_on, 0.0, true),
    ] {
        let found = Rc::new(std::cell::Cell::new((false, 0.0)));
        let told = Rc::clone(&found);
        let mut street = Street::new();
        street.view = SeenGround::around(here() + Vec2::new(away, 0.0));
        let mut event = street.with(
            row,
            vec![does(move |core, around| {
                told.set((
                    core.would_stand_in_her_view(around),
                    core.share_in_her_view(around),
                ))
            })],
        );
        street.step(&mut event, STEP);
        assert_eq!(found.get().0, seen, "{away}");
        if row.body().stands_on_its_ground() {
            let all = if away == 0.0 { 1.0 } else { 0.0 };
            assert!((found.get().1 - all).abs() < 1e-5, "{}", found.get().1);
        }
    }
}

#[test]
fn a_step_is_as_long_as_the_ground_lets_it_be() {
    let found = Rc::new(std::cell::Cell::new(0.0));
    let told = Rc::clone(&found);
    let mut street = Street::new();
    let mut event = street.with(
        &row_of(|_| {}),
        vec![does(move |core, around| {
            told.set(core.step_by(Vec2::new(tuning::WALK_SPEED * 0.1, 0.0), around))
        })],
    );
    street.step(&mut event, STEP);
    assert!((found.get() - 12.42).abs() < 1e-3);
    assert!((event.seen().travelled - 12.42).abs() < 1e-3);
}
