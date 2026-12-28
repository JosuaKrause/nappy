//! How a thing goes out once its way is found.

use super::*;
use crate::sent_to_her::testing::{
    Starts, StraightOn, Street, Watched, at, crossroads, lesson_street, lesson_walk_with,
    open_ground,
};
use base::{Cell, CellRect, tuning};
use facts::{CityDraft, WorldMap as _};
use ports::{DaysPlans, EventNow, FakeCity, StartRule};
use rows::day_spec::DEFAULT_ESCAPE_BAG;

const STEP: f64 = 1.0 / 60.0;

fn begun(street: &mut Street, day: i64) -> Director {
    let mut director = Director::default();
    director.begin_day(&DaySpec::for_day(day, 300.0), &mut street.around());
    director
}

/// A day on which `row` alone is sent, every five seconds, and her walking.
fn owing(street: &mut Street, row: &str) -> Director {
    let mut director = Director::default();
    let force = SendAsk::Force(street.row(row), 5.0);
    director.ask(force, &mut street.around());
    director.begin_day(&DaySpec::for_day(5, 300.0), &mut street.around());
    street.she_walks();
    director
}

/// The same day with doors of it all along her, so that nothing sent from here has a way, and where she stands clear of it.
fn owing_by_a_door(street: &mut Street, row: &str) -> Director {
    for step in -5..15 {
        let beside = street.her.place + Vec2::new(f64::from(step) * 32.0, 0.0);
        let door = street.plan("checkpoint_hut", beside);
        street.plans.plan_mut(door).stand_as_a_door();
    }
    owing(street, row)
}

/// Sets her and her picture well past the last of the doors.
fn walk_clear_of_them(street: &mut Street) {
    street.her.place += Vec2::new(1200.0, 0.0);
    street.view.picture.position += Vec2::new(1200.0, 0.0);
}

#[test]
fn a_run_that_was_cut_short_is_told_to_hold_still_the_longer() {
    let mut street = Street::new();
    let row = street.row("cat_dash");
    let way = vec![at(Cell::new(10, 1)), at(Cell::new(10, 4))];
    let sited = Sited {
        path: way.clone(),
        holds_longer: 0.5,
        crosses_at: Some(at(Cell::new(10, 2))),
    };
    let mut director = Director::default();
    director.send(&row, sited, &mut street.around());
    let [(id, spawned)] = &street.events.spawned[..] else {
        panic!("it came");
    };
    assert_eq!(spawned.route, way);
    let [(to, EventWord::HoldStill(longer))] = &street.events.told[..] else {
        panic!("one word: {:?}", street.events.told);
    };
    assert_eq!((to, *longer), (id, 0.5));
    let log = street.log();
    assert!(log.iter().any(|line| line.contains("crosses")), "{log:?}");
}

#[test]
fn the_opening_shot_is_told_of_the_man_the_first_days_walk_will_send() {
    let mut street = open_ground();
    street.draw_the_walker_as_a_figure();
    let route = lesson_street(&street);
    let row = street.row("dog_walker");
    street.plans.add(EventPlan::new(&row, Vec2::INF, &[]));
    let mut director = Director::default();
    let mut around = street.around();
    around.first_days_route = Some(&route);
    director.begin_day(&DaySpec::for_day(1, 300.0), &mut around);
    let will = director.what_the_route_will_send(&around);
    let [plan] = &will[..] else {
        panic!("one: {}", will.len());
    };
    assert_eq!(plan.row().id(), "dog_walker");
    assert!(plan.is_placed());
}

#[test]
fn that_she_has_been_in_the_park_is_noted_though_nothing_is_owed() {
    let mut street = open_ground();
    let lattice = Rc::new(base::StreetLattice::new(
        &base::CitySizes::of_the_game(),
        None,
    ));
    let mut rows = vec![".".repeat(80); 60];
    rows[2].replace_range(60..64, ",,,,");
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    let map = CityDraft::drawn(&lattice, &rows).expect("letters it knows");
    street.ground = FakeCity::new(map.finish());
    // Ground of the walk that leads to no lesson: held there until she has been in the park.
    let her = street.ground.world_to_tile(street.her.place);
    let before_it = CellRect::new(her.x - 2, her.y - 1, 8, 3);
    let route = lesson_walk_with(&street, CellRect::new(60, 2, 4, 1), &[before_it]);
    let there = street.her.place;
    let mut director = owing(&mut street, "cat_dash");
    let step = |director: &mut Director, street: &mut Street, delta: f64| {
        let mut around = street.around();
        around.first_days_route = Some(&route);
        director.place_what_is_owed(delta, &mut around);
    };
    step(&mut director, &mut street, 1000.0);
    assert!(street.events.spawned.is_empty(), "the lessons hold her");
    street.her.place = street.ground.tile_to_world(Cell::new(61, 2));
    step(&mut director, &mut street, STEP);
    street.her.place = there;
    step(&mut director, &mut street, 1000.0);
    assert_eq!(street.events.spawned.len(), 1);
}

#[test]
fn what_she_sees_of_a_day_is_counted_under_that_day() {
    let mut street = Street::new();
    let mut director = begun(&mut street, 4);
    let walker = EventNow::standing(&street.row("dog_walker"), at(Cell::new(50, 2)));
    let id = street.events.stand(walker);
    let points = tuning::METER_MAX;
    let landed = ports::Landed {
        lately: points,
        ever: points,
    };
    street.events.landed = vec![(id, landed)];
    director.watch_the_encounters(STEP, &mut street.around());
    let told = director.end_day();
    let [Told::EncounterInfluenced { day, .. }] = &told[..] else {
        panic!("{told:?}");
    };
    assert_eq!(*day, 4);
}

#[test]
fn a_day_and_the_escape_each_draw_their_queue_from_a_stream_of_their_own() {
    let day = DaySpec::for_day(9, 300.0);
    let escape = DaySpec::for_section(2, 60.0, "", DEFAULT_ESCAPE_BAG);
    for (spec, number, stream) in [(day, 9, "ahead"), (escape, 14, "finale-ahead")] {
        let mut street = Street::new();
        street.run.header_mut().set_day(14);
        let mut director = Director::default();
        director.begin_day(&spec, &mut street.around());
        let mut expected = Queue::default();
        let start = DayStart {
            day: number,
            heat: 0,
            sends: spec.director_sends(),
            wait_share: spec.handout_wait_share(),
            has_a_way_with_lessons: false,
            plans: &street.plans,
        };
        expected.start_day(start, street.run.day_rng(number, stream), &street.rows);
        assert_eq!(format!("{:?}", director.queue), format!("{expected:?}"));
    }
}

/// The day's first question about a place is the dear one, so it is asked before she sets off, and nothing comes of it.
#[test]
fn what_a_unit_may_hand_her_walk_is_read_and_judged_once_as_the_day_begins() {
    let mut street = Street::new();
    let crew = street.row("poster_crew");
    let place = street.a_place_for(&crew, 50, false);
    street.a_place_for(&crew, 60, false);
    street.dawn.posters = vec![Cell::new(50, 2), Cell::new(60, 2)];
    let mut judge = Watched {
        judge: street.judge.clone(),
        ..Watched::default()
    };
    let mut around = street.around();
    around.judge = &mut judge;
    // Nor is anything judged once more as a row of the day's is handed on in the middle of her walk.
    let mut director = Director::default();
    director.begin_day(&DaySpec::for_day(5, 300.0), &mut around);
    let id = around.on.lay(EventPlan::new(&crew, Vec2::INF, &[]));
    director.ask(SendAsk::OnHerWay(id), &mut around);
    let crews: Vec<_> = judge
        .asked
        .iter()
        .filter(|ask| ask.0 == crew.id())
        .collect();
    assert_eq!(crews, [&(crew.id(), vec![Cell::new(50, 2)], vec![])]);
    assert!(judge.prepared > 0, "it holds nothing of another day");
    assert_eq!(street.book.places[place.0 as usize].1, None);
}

#[test]
fn a_marble_that_waited_for_room_is_sent_once() {
    let mut street = open_ground();
    let mut director = begun(&mut street, 5);
    director.waits_for_room.push(street.row("cat_dash"));
    street.she_walks();
    assert_eq!(director.owed(), 1);
    director.place_what_is_owed(1000.0, &mut street.around());
    director.place_what_is_owed(1000.0, &mut street.around());
    assert_eq!(street.events.spawned.len(), 1);
    assert_eq!(director.owed(), 0);
}

#[test]
fn what_finds_no_room_is_asked_again_after_a_second_of_walking() {
    let mut street = open_ground();
    let mut director = owing_by_a_door(&mut street, "cat_dash");
    director.place_what_is_owed(1000.0, &mut street.around());
    assert!(street.events.spawned.is_empty(), "no room");
    walk_clear_of_them(&mut street);
    director.place_what_is_owed(0.6, &mut street.around());
    assert!(street.events.spawned.is_empty(), "no second is up");
    director.place_what_is_owed(0.6, &mut street.around());
    assert_eq!(street.events.spawned.len(), 1);
}

#[test]
fn a_dog_with_nowhere_to_stand_is_owed_and_not_lost() {
    let mut street = open_ground();
    let mut director = begun(&mut street, 5);
    street.she_walks();
    let row = street.row("charging_dog");
    street.ways.broken.push(ports::StartRule::OutOfSight);
    let ahead = street.her.place + Vec2::RIGHT;
    director.warn_down_her_heading(&row, ahead, &mut street.around());
    assert!(street.warnings.badges().is_empty());
    street.ways.broken.clear();
    for _ in 0..90 {
        director.send_the_owed_dog(STEP, &mut street.around());
    }
    assert_eq!(street.warnings.badges().len(), 1);
}

/// A day that rigs a row to her route, her walking with nothing else owed to her walk.
fn rigged(street: &mut Street, row: &str, just_ahead: bool) -> Director {
    let mut director = begun(street, 13);
    let rig = SendAsk::OnHerRoute {
        rows: vec![street.row(row)],
        size: 1,
        just_ahead,
    };
    let next = Sent::NextOnHerRoute(vec![row.to_owned()]);
    assert_eq!(director.ask(rig, &mut street.around()), next);
    street.she_walks();
    director.place_what_is_owed(1000.0, &mut street.around());
    for _ in 0..40 * 60 {
        director.site_what_is_on_her_way(STEP, &mut street.around());
    }
    director
}

#[test]
fn who_rigs_her_route_is_told_every_row_that_comes_next() {
    let mut street = Street::new();
    let mut director = begun(&mut street, 13);
    let rig = SendAsk::OnHerRoute {
        rows: vec![street.row("poster_crew")],
        size: 3,
        just_ahead: false,
    };
    let Sent::NextOnHerRoute(mut names) = director.ask(rig, &mut street.around()) else {
        panic!("a day with a route");
    };
    assert_eq!(names.len(), 3);
    assert!(names.iter().any(|name| name == "poster_crew"), "{names:?}");
    // They are the next of her route itself.
    let mut drawn = Vec::new();
    for _ in 0..3 {
        let next = director.queue.peek().expect("three are owed");
        let row = director.queue.hand_out(&next, &street.rows);
        drawn.push(row.id().to_owned());
    }
    // The bag is drawn from by chance, so which of them comes first is not said.
    drawn.sort();
    names.sort();
    assert_eq!(drawn, names);
    // No row, or a day with no route to rig: nothing comes.
    let nothing = |rows| SendAsk::OnHerRoute {
        rows,
        size: 3,
        just_ahead: false,
    };
    let crew = vec![street.row("poster_crew")];
    let mut unbegun = Director::default();
    assert_eq!(
        unbegun.ask(nothing(crew), &mut street.around()),
        Sent::Nothing
    );
}

#[test]
fn a_marble_of_her_route_that_names_a_place_is_laid_on_her_walk() {
    // Laid just ahead of her it has to be near; else it may be far down her way.
    for (tile, just_ahead, is_laid) in [(75, false, true), (75, true, false), (30, true, true)] {
        let mut street = Street::new();
        street.her.place = at(Cell::new(15, 2));
        let row = street.row("poster_crew");
        street.a_place_for(&row, tile, false);
        street.dawn.posters.push(Cell::new(tile, 2));
        rigged(&mut street, "poster_crew", just_ahead);
        let laid: Vec<&str> = street
            .plans
            .ids()
            .iter()
            .map(|id| street.plans.plan(*id).row().id())
            .collect();
        let expected: &[&str] = if is_laid { &["poster_crew"] } else { &[] };
        assert_eq!(
            laid, expected,
            "a place at tile {tile}, just ahead: {just_ahead}"
        );
    }
}

#[test]
fn the_wait_does_not_run_down_while_nothing_is_owed() {
    let mut street = Street::new();
    let mut director = begun(&mut street, 9);
    street.she_walks();
    assert_eq!(director.owed(), 0);
    director.place_what_is_owed(1000.0, &mut street.around());
    assert!(!director.queue.is_due(1.5));
}

#[test]
fn a_marble_not_sent_ahead_that_finds_no_room_stays_in_her_bag() {
    let mut street = open_ground();
    for step in -5..15 {
        let beside = street.her.place + Vec2::new(f64::from(step) * 32.0, 0.0);
        let door = street.plan("checkpoint_hut", beside);
        street.plans.plan_mut(door).stand_as_a_door();
    }
    let mut director = begun(&mut street, 13);
    let rig = SendAsk::OnHerRoute {
        rows: vec![street.row("cat_dash")],
        size: 1,
        just_ahead: false,
    };
    director.ask(rig, &mut street.around());
    let owed = director.owed();
    street.she_walks();
    director.place_what_is_owed(1000.0, &mut street.around());
    assert!(director.waits_for_room.is_empty());
    assert_eq!(director.owed(), owed);
}

#[test]
fn after_one_that_waited_the_next_keeps_its_wait() {
    let mut street = open_ground();
    let mut director = owing(&mut street, "cat_dash");
    director.waits_for_room.push(street.row("cat_dash"));
    director.place_what_is_owed(1000.0, &mut street.around());
    director.place_what_is_owed(STEP, &mut street.around());
    assert_eq!(street.events.spawned.len(), 1);
}

#[test]
fn the_dog_owed_waits_while_she_stands() {
    let mut street = open_ground();
    let mut director = begun(&mut street, 5);
    director.owe_the_dog(street.row("charging_dog"));
    for _ in 0..600 {
        director.send_the_owed_dog(STEP, &mut street.around());
    }
    assert!(street.warnings.badges().is_empty());
    street.she_walks();
    for _ in 0..90 {
        director.send_the_owed_dog(STEP, &mut street.around());
    }
    assert_eq!(street.warnings.badges().len(), 1, "it is not lost");
}

/// Carried from `tests/test_event_parts.gd`: the lesson's dog with nowhere to stand is asked again once a second and
/// not at every step, the log says so once, and what else is owed to her goes on meanwhile.
#[test]
fn a_dog_with_nowhere_to_stand_is_asked_once_a_second_and_holds_nothing_else_up() {
    let mut street = open_ground();
    let mut director = owing(&mut street, "cat_dash");
    let her = street.her.place;
    // The first place it is looked for is where the fake calls just out of sight; nothing out there is unseen.
    let first = her + Vec2::RIGHT * 400.0;
    let asks = std::cell::Cell::new(0);
    let starts = Starts::but_where(|rule, place: Vec2| {
        if rule == StartRule::OpenToIt && place == first {
            asks.set(asks.get() + 1);
        }
        rule == StartRule::OutOfSight && place.x() >= first.x()
    });
    let mut around = street.around();
    around.starts = &starts;
    director.warn_down_her_heading(
        &around.rows.by_id("charging_dog").expect("a row"),
        her + Vec2::RIGHT,
        &mut around,
    );
    for _ in 0..(5.5 / STEP).round() as u32 {
        director.place_what_is_owed(STEP, &mut around);
    }
    assert_eq!(asks.get(), 6, "at once, and then once a second");
    assert_eq!(street.events.spawned.len(), 1, "the cat that fell due came");
    let said = street.log();
    let owed = said
        .iter()
        .filter(|line| line.contains("has nowhere off screen to stand"));
    assert_eq!(owed.count(), 1, "{said:?}");
}

/// Warnings of the three ways a thing keeps its line, each of a thing at `place`.
fn kept_lines(street: &Street, place: Vec2) -> Vec<Warned> {
    let along = Vec2::RIGHT;
    let row = street.row("cyclist").as_sent_ahead();
    let ways = [
        ComesBy::HerLine { direction: along },
        ComesBy::HerHeading { direction: along },
        ComesBy::ItsLane {
            lane: place,
            going: Vec2::LEFT,
            low: 16.0,
            high: 2000.0,
        },
    ];
    ways.into_iter()
        .map(|way| Warned {
            row: row.clone(),
            logged_name: row.id().to_owned(),
            is_the_pelican: false,
            by: WarnedBy::Sender,
            way,
            place,
            her: street.her.place,
            along: None,
        })
        .collect()
}

/// Her camera runs ahead of her as she walks: what comes is made past the edge of that picture, not past one about her.
#[test]
fn what_her_badge_warned_of_is_made_out_of_the_picture_she_sees() {
    let mut street = open_ground();
    let mut director = begun(&mut street, 5);
    street.view.picture.position += Vec2::new(150.0, 0.0);
    let edge = street.view.picture.end().x();
    let warnings = kept_lines(&street, street.her.place + Vec2::RIGHT * 400.0);
    for warning in &warnings[..2] {
        let came = director.comes(warning, WarningId(1), &mut street.around());
        assert!(matches!(came, Comes::Came(_)), "{came:?}");
        let place = street.events.spawned.last().expect("it came").1.at;
        assert!(place.x() > edge, "{:?}: {place:?}", warning.way);
    }
}

#[test]
fn what_has_no_place_yet_as_its_badge_ends_is_waited_for() {
    let mut street = Street::new();
    let mut director = begun(&mut street, 5);
    street.ways.broken.push(ports::StartRule::OutOfSight);
    street.legs.0.otherwise(Vec::new());
    let mut warnings = kept_lines(&street, at(Cell::new(40, 2)));
    // No lane at all is left to it between the two ends.
    if let ComesBy::ItsLane { high, .. } = &mut warnings[2].way {
        *high = 100.0;
    }
    for warning in warnings {
        let came = director.comes(&warning, ports::WarningId(1), &mut street.around());
        assert_eq!(came, Comes::NotYet, "{:?}", warning.way);
    }
}

#[test]
fn what_has_a_door_of_the_day_in_its_way_by_then_never_comes() {
    let mut street = Street::new();
    let door = street.plan("checkpoint_hut", at(Cell::new(20, 2)));
    street.plans.plan_mut(door).stand_as_a_door();
    let mut director = begun(&mut street, 5);
    let warnings = kept_lines(&street, at(Cell::new(40, 2)));
    let lane = &warnings[2];
    street
        .legs
        .0
        .otherwise(vec![at(Cell::new(40, 2)), at(Cell::new(4, 2))]);
    for warning in [&warnings[0], lane] {
        let came = director.comes(warning, ports::WarningId(1), &mut street.around());
        assert_eq!(came, Comes::Never, "{:?}", warning.way);
    }
    assert!(street.events.spawned.is_empty());
}

#[test]
fn the_ground_round_a_section_is_drawn_before_it_is_taken_over() {
    let mut street = Street::new();
    let row = street.row("dog_walker");
    let section = street.a_place_for(&row, 30, true);
    let inside = street.ground.tile_to_world(Cell::new(31, 2));
    let round = Vec2::new(200.0, 200.0);
    let drawn = EventPlan::new(&row, inside, &[]);
    street.draw.units.push(ports::FakeUnit {
        ground: base::Rect::at(inside - round * 0.5, round),
        work: 0,
        done: 0,
        plans: vec![(section, drawn)],
        is_drawn: false,
    });
    let mut director = begun(&mut street, 9);
    let new = EventPlan::new(&row, at(Cell::new(32, 2)), &[]);
    director.ask(
        SendAsk::InASection(section, Box::new(new)),
        &mut street.around(),
    );
    let [(gone, _)] = &street.events.swapped[..] else {
        panic!("one swap");
    };
    assert_eq!(gone.len(), 1, "what the unit drew there goes too");
}

#[test]
fn a_car_whose_place_something_has_come_to_stand_by_never_comes() {
    let mut street = Street::new();
    let mut director = begun(&mut street, 5);
    let place = at(Cell::new(40, 2));
    // Something stands wherever along the lane it would be made.
    for tile in 4..79 {
        street.plan("dog_walker", at(Cell::new(tile, 2)));
    }
    let along_it = vec![place, at(Cell::new(4, 2))];
    street.legs.0.otherwise(along_it);
    let mut warning = kept_lines(&street, place).remove(2);
    warning.row = street.row("police_patrol").as_sent_ahead();
    assert!(warning.row.is_sent_ahead());
    let came = director.comes(&warning, ports::WarningId(1), &mut street.around());
    assert_eq!(came, Comes::Never);
    assert!(street.events.spawned.is_empty());
}

/// A patrol of the way home that finds no room leaves her bag to the next thing and waits for room beside it.
#[test]
fn a_thing_sent_ahead_that_finds_no_room_holds_up_nothing() {
    let mut street = Street::new();
    for step in -5..15 {
        let beside = street.her.place + Vec2::new(f64::from(step) * 32.0, 0.0);
        let door = street.plan("checkpoint_hut", beside);
        street.plans.plan_mut(door).stand_as_a_door();
    }
    let mut director = begun(&mut street, 9);
    director.ask(SendAsk::OweTheReturn, &mut street.around());
    street.she_walks();
    let owed = director.owed();
    for _ in 0..12 {
        director.place_what_is_owed(1000.0, &mut street.around());
    }
    let waits: Vec<&str> = director.waits_for_room.iter().map(|row| row.id()).collect();
    assert!(waits.contains(&"police_patrol"), "{waits:?}");
    assert_eq!(director.owed(), owed, "none is lost");
}

/// One that comes down her line with no badge has its warning behind it already: it is what it is from the first she sees.
#[test]
fn what_comes_down_her_line_unannounced_comes_with_its_warning_spent() {
    let mut street = Street::new();
    let mut spent = 0.0;
    for id in ["loose_dog", "schoolchildren", "street_chase"] {
        let row = street.row(id);
        assert!(row.comes_down_her_line() && !row.warns_before_it_exists());
        let way = vec![at(Cell::new(20, 2)), at(Cell::new(1, 2))];
        Director::default().send(&row, Sited::down(way), &mut street.around());
        let (_, spawned) = street.events.spawned.last().expect("it came");
        assert_eq!(spawned.aged, row.age_when_warned(), "{id}");
        spent += spawned.aged;
    }
    assert!(spent > 0.0, "none of them warns");
}

/// One that comes down the crossing street turns the corner to where she was as its badge went up, though she has walked
/// into the junction since.
#[test]
fn it_turns_the_corner_it_was_warned_of_though_she_is_in_the_junction_by_then() {
    let mut street = crossroads(false);
    let row = street.row("military_convoy").as_sent_ahead();
    let section = street.ground.map.lattice().up().clone();
    let lane = facts::CrowdLanes::road_lane(&section, 1.0);
    let lane = Vec2::new(facts::CrowdLanes::lane_center(&section, 2, lane), 0.0);
    let warned_at = street.her.place;
    street.stand_her_at(Vec2::new(section.start_px(2) + 20.0, warned_at.y()));
    let mut director = Director::default();
    let warning = Warned {
        logged_name: row.id().to_owned(),
        row,
        is_the_pelican: false,
        by: WarnedBy::Sender,
        way: ComesBy::ItsLane {
            lane,
            going: Vec2::DOWN,
            low: -2000.0,
            high: 2000.0,
        },
        place: lane,
        her: warned_at,
        along: None,
    };
    let legs = StraightOn::but_where(|_, _| false);
    let mut around = street.around();
    around.legs = &legs;
    let came = director.comes(&warning, WarningId(1), &mut around);
    assert!(matches!(came, Comes::Came(_)), "{came:?}");
    let route = &street.events.spawned[0].1.route;
    assert!(route[route.len() - 1].x() < route[0].x(), "{route:?}");
}
