//! The director on a drawn street of fakes: what it asks for, when it lays what is owed, and what it does with a warning
//! that comes to nothing. The files beside it hold their own rules in tests of their own.

use super::Director;
use super::down_her_line;
use super::testing::{Street, Watched, at, open_ground};
use base::{Cell, OrderedMap, Rect, Vec2, tuning};
use facts::{EventPlan, WorldMap as _};
use ports::{
    Comes, ComesBy, DaysPlans, EventNow, EventWord, FakeUnit, GoesOnBy, LocationId, MayGoOn,
    OwnsWarnings, SendAsk, SendsToHer, Sent, Sight, Start, StartAsk, StartRule, VehicleNow, Warned,
    WarnedBy, WarningId, WhatStands, WhereToStart,
};
use rows::event_def::Look;
use rows::picture_sizes::FigureBoxes;
use rows::{DaySpec, EventDef, PictureSizes};
use std::rc::Rc;

const STEP: f64 = 1.0 / 60.0;

fn begun(street: &mut Street, day: i64) -> Director {
    let mut director = Director::default();
    let spec = DaySpec::for_day(day, 300.0);
    director.begin_day(&spec, &mut street.around());
    director
}

fn run_the_warnings(street: &mut Street, director: &mut Director, seconds: f64) {
    for _ in 0..(seconds / STEP).ceil() as u32 {
        let mut around = street.around();
        ports::run_the_warnings(STEP, &mut around, &mut |by, asks| {
            assert_eq!(by, WarnedBy::Sender);
            asks(&mut *director);
        });
    }
}

fn start(tile: i32) -> Start {
    Start {
        at: at(Cell::new(tile, 2)),
        clear: true,
        beside: false,
        across: false,
    }
}

// What stands on her way.

#[test]
fn a_plan_handed_on_is_laid_once_she_has_walked_for_a_while_away_from_home() {
    let mut street = Street::new();
    let row = street.row("dog_walker");
    street.her.place = at(Cell::new(20, 2));
    let mut director = begun(&mut street, 5);
    street.a_place_for(&row, 60, false);
    let id = street.plans.add(EventPlan::new(&row, Vec2::INF, &[]));
    let answer = director.ask(SendAsk::OnHerWay(id), &mut street.around());
    assert_eq!(answer, Sent::Owed);
    street.she_walks();
    let mut waited = 0.0;
    while !street.plans.plan(id).is_placed() && waited < 60.0 {
        director.site_what_is_on_her_way(STEP, &mut street.around());
        waited += STEP;
    }
    assert!((17.9..20.0).contains(&waited), "after {waited} s");
    assert!(street.log().iter().any(|line| line.contains("is sited")));
}

#[test]
fn nobody_who_stands_still_is_laid_anything() {
    let mut street = Street::new();
    let row = street.row("dog_walker");
    street.her.place = at(Cell::new(20, 2));
    let mut director = begun(&mut street, 5);
    street.a_place_for(&row, 60, false);
    let id = street.plans.add(EventPlan::new(&row, Vec2::INF, &[]));
    director.ask(SendAsk::OnHerWay(id), &mut street.around());
    for _ in 0..60 * 60 {
        director.site_what_is_on_her_way(STEP, &mut street.around());
    }
    assert!(!street.plans.plan(id).is_placed());
}

// Who comes for a torn poster.

#[test]
fn one_pursuer_at_a_time_comes_for_a_torn_poster_after_his_badge() {
    let mut street = Street::new();
    let mut director = begun(&mut street, 9);
    street.ways.start = Some(start(20));
    assert_eq!(
        director.ask(SendAsk::APursuer, &mut street.around()),
        Sent::Owed
    );
    assert_eq!(
        director.ask(SendAsk::APursuer, &mut street.around()),
        Sent::Nothing
    );
    assert!(street.events.spawned.is_empty(), "his badge is up first");
    run_the_warnings(&mut street, &mut director, 3.0);
    let [(_, spawned)] = &street.events.spawned[..] else {
        panic!("one comes: {:?}", street.events.spawned.len());
    };
    assert_eq!(spawned.at, start(20).at);
    assert!(spawned.was_warned && spawned.row.pursues());
    assert_eq!(
        director.ask(SendAsk::APursuer, &mut street.around()),
        Sent::Nothing,
        "he is after her"
    );
    let told = street
        .told
        .iter()
        .filter(|it| it.signal() == "poster_pursuit_sent");
    assert_eq!(told.count(), 1);
}

#[test]
fn a_pursuer_with_no_open_way_is_owed_and_comes_as_she_walks_on() {
    let mut street = Street::new();
    let mut director = begun(&mut street, 9);
    director.ask(SendAsk::APursuer, &mut street.around());
    assert!(street.warnings.badges().is_empty());
    street.ways.start = Some(start(20));
    run_the_warnings(&mut street, &mut director, 2.0);
    assert!(street.warnings.badges().is_empty(), "she has not moved");
    street.her.place = at(Cell::new(4, 2));
    run_the_warnings(&mut street, &mut director, 5.0);
    assert_eq!(street.events.spawned.len(), 1);
}

// What waits at a place.

#[test]
fn what_a_place_sets_off_shows_its_badge_before_it_does() {
    let mut street = Street::new();
    let mut rows = street.rows.all().iter();
    let row = rows
        .find(|row| row.is_set_off_by_a_place() && row.comes_all_at_once())
        .expect("a row of the catalogue")
        .clone();
    let id = street
        .plans
        .add(EventPlan::new(&row, at(Cell::new(25, 2)), &[]));
    street.events.may_set_off.push(id);
    let mut director = begun(&mut street, 9);
    director.watch_what_sets_off(&mut street.around());
    director.watch_what_sets_off(&mut street.around());
    assert_eq!(street.warnings.badges().len(), 1);
    street.ways.refused.push(at(Cell::new(25, 2)));
    let badge = street.warnings.badges()[0].id;
    let warning = street.warnings.get(badge).expect("it is up").clone();
    let comes = director.comes(&warning, badge, &mut street.around());
    assert_eq!(comes, Comes::NotYet, "never in front of her eyes");
}

// The men of a vehicle.

#[test]
fn a_man_gets_out_at_the_first_of_his_doors_that_is_open() {
    let mut street = Street::new();
    let car = street.row("police_patrol");
    let doors = [10, 12, 14].map(|x| at(Cell::new(x, 2))).to_vec();
    street.ways.refused.push(doors[0]);
    let mut event = EventNow::standing(&car, doors[2]);
    event.vehicle = Some(VehicleNow {
        has_parked: false,
        officers_owed: 1,
        lets_out: None,
        officers: Vec::new(),
        doors: vec![doors.clone()],
    });
    let id = street.events.stand(event);
    let mut director = begun(&mut street, 9);
    director.let_the_officers_out(&mut street.around());
    let [(man, spawned)] = &street.events.spawned[..] else {
        panic!("one gets out");
    };
    assert_eq!(spawned.at, doors[1]);
    let told: Vec<&EventWord> = street.events.told.iter().map(|(_, word)| word).collect();
    assert!(matches!(told[0], EventWord::LetsOutAs(_)));
    assert!(matches!(told[1], EventWord::LetOut(out) if out == man));
    assert!(street.events.told.iter().all(|(to, _)| *to == id));
    // The word that he is out is lent the crowd and her picture, so that a man after a passer-by looks at one as he is put
    // down.
    let [(to, EventWord::LetOut(out), picture)] = &street.events.told_in_the_crowd[..] else {
        panic!("one word with the crowd");
    };
    assert_eq!((*to, out, *picture), (id, man, street.view.picture));
}

// What a day begins and ends with.

#[test]
fn the_day_owes_what_the_dawn_left_her() {
    let mut street = Street::new();
    for _ in 0..3 {
        street.plan("cyclist", Vec2::INF);
    }
    let director = begun(&mut street, 6);
    assert!(director.owed() >= 3);
}

#[test]
fn what_is_owed_comes_only_while_she_walks() {
    let mut street = Street::new();
    street.plan("charging_dog", Vec2::INF);
    let mut director = begun(&mut street, 3);
    for _ in 0..60 * 60 {
        director.place_what_is_owed(STEP, &mut street.around());
    }
    assert!(street.warnings.badges().is_empty());
    street.she_walks();
    for _ in 0..60 * 8 {
        director.place_what_is_owed(STEP, &mut street.around());
    }
    let badges = street.warnings.badges();
    assert_eq!(badges.len(), 1, "the lesson comes early in her walk");
    assert!(badges[0].row.id().starts_with("charging_dog"));
}

#[test]
fn a_dog_whose_badge_came_down_with_nothing_is_owed_again() {
    let mut street = Street::new();
    street.plan("charging_dog", Vec2::INF);
    let mut director = begun(&mut street, 3);
    street.she_walks();
    while street.warnings.badges().is_empty() {
        director.place_what_is_owed(STEP, &mut street.around());
    }
    let badge = street.warnings.badges()[0].id;
    let warning = street.warnings.get(badge).expect("it is up").clone();
    street.warnings.clear();
    director.was_withdrawn(&warning, badge, &mut street.around());
    for _ in 0..30 {
        director.place_what_is_owed(STEP, &mut street.around());
    }
    assert!(street.warnings.badges().is_empty(), "not at once");
    for _ in 0..60 {
        director.place_what_is_owed(STEP, &mut street.around());
    }
    assert_eq!(street.warnings.badges().len(), 1);
}

#[test]
fn a_section_taken_over_loses_what_stood_there() {
    let mut street = Street::new();
    let row = street.row("dog_walker");
    let section = street.a_place_for(&row, 30, true);
    let inside = street.ground.tile_to_world(Cell::new(31, 2));
    let old = street.plan("dog_walker", inside);
    let beside = street.plan("dog_walker", at(Cell::new(50, 2)));
    let over = street.plan("dog_walker", inside);
    street.plans.today_mut(over).spend();
    let mut director = begun(&mut street, 9);
    let new = EventPlan::new(&row, at(Cell::new(32, 2)), &[]);
    let ask = SendAsk::InASection(LocationId(section.0), Box::new(new));
    let Sent::Placed(laid) = director.ask(ask, &mut street.around()) else {
        panic!("it is laid");
    };
    assert_eq!(street.events.swapped, [(vec![old], laid[0])]);
    assert_eq!(street.book.places[section.0 as usize].1, Some(laid[0]));
    assert!(!street.plans.today(beside).is_spent());
}

#[test]
fn a_walk_keeps_to_the_speed_that_counts_as_one() {
    let mut street = Street::new();
    street.she_walks();
    assert!(super::is_under_way(&street.around()));
    street.her.velocity = Vec2::RIGHT * (tuning::AHEAD_MIN_SPEED * 0.9);
    assert!(!super::is_under_way(&street.around()));
}

/// Up a ground drawn at a slant a walk covers less of the screen than it goes, and it is a walk all the same.
#[test]
fn a_walk_up_a_slanted_ground_counts_though_she_is_seen_to_go_slower() {
    let mut street = Street::new();
    let rule = base::GroundRule::new(base::ground_rule::LEAST, 1.0);
    let lattice = Rc::new(base::StreetLattice::new(
        &base::CitySizes::of_the_game(),
        Some(&rule),
    ));
    let row = ".".repeat(20);
    let rows = [row.as_str(); 20];
    let map = facts::CityDraft::drawn(&lattice, &rows).expect("letters it knows");
    street.ground = ports::FakeCity::new(map.finish());
    // A stick held part of the way: enough ground covered, and less of the screen.
    street.her.velocity = rule.travel().step(Vec2::UP, tuning::AHEAD_MIN_SPEED * 1.2);
    assert!(street.her.velocity.length() < tuning::AHEAD_MIN_SPEED);
    assert!(super::is_under_way(&street.around()));
}

#[test]
fn a_mast_asked_for_stands_on_one_of_the_tiles_and_is_named_by_its_foot() {
    let mut street = Street::new();
    let mast = street.rows.mast().expect("a row of the catalogue");
    let mut director = begun(&mut street, 9);
    street.a_place_for(&mast, 30, true);
    let elsewhere = SendAsk::AMast(vec![Cell::new(60, 2)]);
    assert_eq!(director.ask(elsewhere, &mut street.around()), Sent::Nothing);
    let here = SendAsk::AMast(vec![Cell::new(30, 2)]);
    let Sent::Placed(laid) = director.ask(here, &mut street.around()) else {
        panic!("there is room");
    };
    let plan = street.plans.plan(laid[0]);
    assert_eq!(plan.placed_at(), at(Cell::new(30, 2)));
    assert!(plan.mast_id().starts_with("added-"));
    let place = plan.placed_at();
    assert!(
        street.ground.made_way.contains(&place),
        "its ground is taken"
    );
}

#[test]
fn what_is_told_of_the_day_goes_out_as_it_ends() {
    let mut street = Street::new();
    let mut director = begun(&mut street, 4);
    let walker = EventNow::standing(&street.row("dog_walker"), at(Cell::new(50, 2)));
    let id = street.events.stand(walker);
    let points = tuning::METER_MAX;
    street.events.landed = vec![(
        id,
        ports::Landed {
            lately: points,
            ever: points,
        },
    )];
    director.watch_the_encounters(STEP, &mut street.around());
    let told: Vec<&str> = director.end_day().iter().map(ports::Told::signal).collect();
    assert_eq!(told, ["encounter_influenced"]);
}

// Where the men of a vehicle get out, by what each rule says of each door.

/// Refuses a place by the one rule it is asked with.
struct ShutBy(Vec<(StartRule, Vec2)>);

impl WhereToStart for ShutBy {
    fn allows(&self, _: Sight<'_>, rules: &[StartRule], _: &StartAsk, at: Vec2) -> bool {
        !rules.iter().any(|rule| self.0.contains(&(*rule, at)))
    }
    fn is_open_where_legal(&self, _: Sight<'_>, _: &StartAsk, _: Cell) -> bool {
        true
    }
    fn comes_to_her(&self, _: Sight<'_>, _: &StartAsk, _: Vec2, _: Vec2) -> bool {
        true
    }
    fn start_out_of_sight(&self, _: Sight<'_>, _: &StartAsk, _: &[Vec2], _: bool) -> Option<Start> {
        None
    }
    fn across_the_street(&self, _: Sight<'_>, _: &StartAsk) -> Vec2 {
        Vec2::INF
    }
    fn just_out_of_sight(&self, _: Sight<'_>, _: Rect, _: Vec2, _: Vec2) -> Vec2 {
        Vec2::INF
    }
}

#[test]
fn a_man_takes_the_first_open_door_with_a_clear_run_else_one_he_reaches_her_from_else_the_first() {
    use StartRule::{ClearRun, OpenToIt, ReachesHer};
    let doors: Vec<Vec2> = [10, 12, 14].map(|x| at(Cell::new(x, 2))).to_vec();
    let [a, b, c] = [doors[0], doors[1], doors[2]];
    let out_at = |shut: Vec<(StartRule, Vec2)>| {
        let mut street = Street::new();
        let car = street.row("police_patrol");
        let mut event = EventNow::standing(&car, c);
        event.vehicle = Some(VehicleNow {
            has_parked: false,
            officers_owed: 1,
            lets_out: None,
            officers: Vec::new(),
            doors: vec![doors.clone()],
        });
        street.events.stand(event);
        let mut director = begun(&mut street, 9);
        let shut = ShutBy(shut);
        let mut around = street.around();
        around.starts = &shut;
        director.let_the_officers_out(&mut around);
        street.events.spawned[0].1.at
    };
    // A shut door is no door, however clear the run from it is.
    assert_eq!(out_at(vec![(OpenToIt, a)]), b);
    assert_eq!(out_at(vec![(ClearRun, a), (ClearRun, b)]), c);
    let no_run = [a, b, c].map(|door| (ClearRun, door)).to_vec();
    let mut reaches_from_c = no_run.clone();
    reaches_from_c.extend([(ReachesHer, a), (ReachesHer, b)]);
    assert_eq!(out_at(reaches_from_c), c);
    let mut none_reaches = no_run;
    none_reaches.extend([(OpenToIt, a), (ReachesHer, b), (ReachesHer, c)]);
    assert_eq!(out_at(none_reaches), b);
    assert_eq!(out_at([a, b, c].map(|door| (OpenToIt, door)).to_vec()), c);
}

// The masts the resistance asks for.

#[test]
fn a_second_mast_is_judged_with_the_first_standing() {
    let mut street = Street::new();
    let mast = street.rows.mast().expect("a mast row");
    street.a_place_for(&mast, 20, false);
    street.a_place_for(&mast, 50, false);
    let mut director = begun(&mut street, 9);
    let mut watched = Watched {
        judge: street.judge.clone(),
        ..Watched::default()
    };
    for x in [20, 50] {
        let mut around = street.around();
        around.judge = &mut watched;
        let put = director.ask(SendAsk::AMast(vec![Cell::new(x, 2)]), &mut around);
        assert!(matches!(put, Sent::Placed(_)), "{x}");
    }
    let among: Vec<Vec<Vec2>> = watched.asked.into_iter().map(|asked| asked.2).collect();
    assert_eq!(among, [vec![], vec![at(Cell::new(20, 2))]]);
}

#[test]
fn a_pursuer_whose_badge_goes_up_again_is_told_once() {
    let mut street = Street::new();
    let mut director = begun(&mut street, 9);
    street.ways.start = Some(start(20));
    director.ask(SendAsk::APursuer, &mut street.around());
    // His place is gone by the time the badge is over, and no other is found: it comes down.
    street.ways.start = None;
    street.ways.refused.push(start(20).at);
    run_the_warnings(&mut street, &mut director, 8.0);
    assert!(street.warnings.badges().is_empty() && street.events.spawned.is_empty());
    street.ways.start = Some(start(30));
    street.ways.refused.clear();
    street.her.place = at(Cell::new(4, 2));
    run_the_warnings(&mut street, &mut director, 0.1);
    assert_eq!(street.warnings.badges().len(), 1, "up again");
    let told = street
        .told
        .iter()
        .filter(|it| it.signal() == "poster_pursuit_sent");
    assert_eq!(told.count(), 1);
}

// What the director is asked for, one ask at a time.

/// A unit of the draws right round her, which lays `plan` on the first place of the book.
fn a_unit_round_her(street: &mut Street, plan: EventPlan) {
    let place = super::testing::sidewalk(70);
    street.book.places.push((place, None));
    let id = LocationId(u32::try_from(street.book.places.len() - 1).expect("few"));
    let round = Vec2::new(200.0, 200.0);
    street.draw.units.push(FakeUnit {
        ground: Rect::at(street.her.place - round * 0.5, round),
        work: 0,
        done: 0,
        plans: vec![(id, plan)],
        is_drawn: false,
    });
}

#[test]
fn the_ground_round_a_place_is_drawn_at_once_and_its_plans_told() {
    let mut street = Street::new();
    let mut director = begun(&mut street, 5);
    let row = street.row("dog_walker");
    a_unit_round_her(&mut street, EventPlan::new(&row, at(Cell::new(60, 2)), &[]));
    let ask = SendAsk::TheGroundRound(street.her.place, 300.0);
    let answer = director.ask(ask.clone(), &mut street.around());
    let id = street.plans.ids()[0];
    assert_eq!(answer, Sent::Placed(vec![id]));
    assert_eq!(director.ask(ask, &mut street.around()), Sent::Nothing);
}

/// A dawn asks for a few at a time and has the same street in the end: the same plans in the same order.
#[test]
fn a_few_at_a_time_are_what_one_ask_for_all_of_the_ground_draws() {
    let drawn = |few: Option<u32>| {
        let mut street = Street::new();
        let mut director = begun(&mut street, 5);
        let row = street.row("dog_walker");
        for along in [70, 60, 64, 62, 66] {
            let plan = EventPlan::new(&row, at(Cell::new(along, 2)), &[]);
            a_unit_round_her(&mut street, plan);
            let unit = street.draw.units.last_mut().expect("one was put there");
            unit.ground.position = at(Cell::new(along, 2));
        }
        let (her, reach) = (street.her.place, 6000.0);
        let (mut asks, mut placed) = (0, Vec::new());
        loop {
            let ask = few.map_or(SendAsk::TheGroundRound(her, reach), |few| {
                SendAsk::AFewOfTheGroundRound(her, reach, few)
            });
            match director.ask(ask, &mut street.around()) {
                Sent::Placed(plans) => placed.extend(plans),
                _ => break,
            }
            asks += 1;
        }
        let at = |id: &facts::PlanId| street.plans.plan(*id).placed_at();
        (asks, placed.iter().map(at).collect::<Vec<_>>())
    };
    let (_, whole) = drawn(None);
    assert_eq!(whole.len(), 5);
    assert_eq!(drawn(Some(2)), (3, whole));
}

/// Of two units that touch, the farther one drawn first: a few at a time draws that one alone, and then the nearer.
#[test]
fn one_at_a_time_draws_the_unit_waited_for_first_and_by_itself() {
    let mut street = Street::new();
    let mut director = begun(&mut street, 5);
    let row = street.row("dog_walker");
    for along in [60, 62] {
        let plan = EventPlan::new(&row, at(Cell::new(along, 2)), &[]);
        a_unit_round_her(&mut street, plan);
        let unit = street.draw.units.last_mut().expect("one was put there");
        unit.ground.position = at(Cell::new(along, 2));
    }
    street.her.place = at(Cell::new(60, 2));
    street
        .draw
        .behind
        .push((ports::UnitId(0), ports::UnitId(1)));
    let ask = SendAsk::AFewOfTheGroundRound(street.her.place, 6000.0, 1);
    let mut drawn = Vec::new();
    while let Sent::Placed(plans) = director.ask(ask.clone(), &mut street.around()) {
        let at = |id: &facts::PlanId| street.plans.plan(*id).placed_at();
        drawn.push(plans.iter().map(at).collect::<Vec<_>>());
    }
    assert_eq!(drawn, [[at(Cell::new(62, 2))], [at(Cell::new(60, 2))]]);
}

/// Her walk is owed what a dawn draws a few units at a time as much as what is drawn as she comes near.
#[test]
fn a_crew_a_dawn_draws_a_few_at_a_time_is_laid_on_her_way() {
    let mut street = Street::new();
    let row = street.row("poster_crew");
    street.her.place = at(Cell::new(20, 2));
    street.a_place_for(&row, 60, false);
    street.dawn.posters.push(Cell::new(60, 2));
    let mut director = begun(&mut street, 5);
    a_unit_round_her(&mut street, EventPlan::new(&row, Vec2::INF, &[]));
    let ask = SendAsk::AFewOfTheGroundRound(street.her.place, 300.0, 1);
    director.ask(ask, &mut street.around());
    let id = street.plans.ids()[0];
    street.she_walks();
    for _ in 0..30 * 60 {
        director.site_what_is_on_her_way(STEP, &mut street.around());
    }
    assert!(street.plans.plan(id).is_placed());
}

#[test]
fn a_crew_a_unit_draws_as_she_comes_near_is_laid_on_her_way() {
    let mut street = Street::new();
    let row = street.row("poster_crew");
    assert!(row.is_handed_to_her_walk());
    street.her.place = at(Cell::new(20, 2));
    // The ground of a row a unit may hand her walk is read as the day begins.
    street.a_place_for(&row, 60, false);
    street.dawn.posters.push(Cell::new(60, 2));
    let mut director = begun(&mut street, 5);
    a_unit_round_her(&mut street, EventPlan::new(&row, Vec2::INF, &[]));
    director.draw_what_comes_near(&mut street.around());
    let id = street.plans.ids()[0];
    street.she_walks();
    for _ in 0..30 * 60 {
        director.site_what_is_on_her_way(STEP, &mut street.around());
    }
    assert!(street.plans.plan(id).is_placed());
}

#[test]
fn the_way_home_of_a_late_day_is_owed_once_and_an_early_day_owes_none() {
    let mut street = Street::new();
    let mut director = begun(&mut street, 13);
    let before = director.owed();
    let answer = director.ask(SendAsk::OweTheReturn, &mut street.around());
    assert_eq!(answer, Sent::Owed);
    assert!(
        director.owed() >= before + 3,
        "{} from {before}",
        director.owed()
    );
    let owed = director.owed();
    let again = director.ask(SendAsk::OweTheReturn, &mut street.around());
    assert_eq!((again, director.owed()), (Sent::Nothing, owed));
    let mut early = begun(&mut street, 2);
    let answer = early.ask(SendAsk::OweTheReturn, &mut street.around());
    assert_eq!(answer, Sent::Nothing);
}

#[test]
fn a_row_rigged_to_her_route_is_owed_and_one_that_finds_no_room_is_still_owed() {
    let mut street = Street::new();
    let mut director = begun(&mut street, 13);
    let before = director.owed();
    let rig = SendAsk::OnHerRoute {
        rows: vec![street.row("military_convoy")],
        size: 1,
        just_ahead: false,
    };
    let next = Sent::NextOnHerRoute(vec!["military_convoy".to_owned()]);
    assert_eq!(director.ask(rig, &mut street.around()), next);
    let owed = director.owed();
    assert!(owed > before, "{owed} from {before}");
    // Its lane leads nowhere on: its marble is spent and it waits.
    street.legs.0.otherwise(Vec::new());
    street.she_walks();
    director.place_what_is_owed(1000.0, &mut street.around());
    assert!(street.events.spawned.is_empty());
    assert_eq!(director.owed(), owed);
}

#[test]
fn a_forced_row_is_all_the_next_day_owes() {
    let mut street = Street::new();
    let mut director = Director::default();
    let force = SendAsk::Force(street.row("dog_walker"), 5.0);
    assert_eq!(director.ask(force, &mut street.around()), Sent::Owed);
    director.begin_day(&DaySpec::for_day(5, 300.0), &mut street.around());
    assert_eq!(director.owed(), 1);
}

#[test]
fn a_set_piece_she_never_met_is_lit_once_as_she_comes_home() {
    let mut street = Street::new();
    let row = street.row("burning_building");
    let front = Cell::new(60, 2);
    let place = street.a_place_for(&row, front.x, false);
    street.dawn.posters.push(front);
    let tiles = street.book.places[place.0 as usize].0.tiles();
    street.judge.offers.say(("poster_crew", tiles), None);
    // Neither what is no set piece nor one she has met is lit.
    street.plan("poster_crew", Vec2::INF);
    let met = street
        .plans
        .add(EventPlan::new(&row, at(Cell::new(30, 2)), &[]));
    let stands = facts::Standing {
        at: at(Cell::new(30, 2)),
        facing: Vec2::RIGHT,
    };
    street.plans.today_mut(met).enter_the_world(stands);
    let id = street.plans.add(EventPlan::new(&row, Vec2::INF, &[]));
    let mut director = begun(&mut street, 3);
    let home = street.her.place;
    // The ground its event shuts while it stands, as the manager's streaming writes it.
    let body = Cell::new(60, 1);
    let owner = facts::BodyOwner::Plan(id);
    street.ground.today.obstruct_tiles(owner, &[body], false);
    assert!(street.ground.is_obstructed(body));
    let answer = director.ask(SendAsk::WhatSheNeverMet(home), &mut street.around());
    assert_eq!(answer, Sent::Placed(vec![id]));
    assert!(
        street.plans.today(id).is_spent(),
        "burnt out for the days to come"
    );
    assert!(
        !street.ground.is_obstructed(body),
        "its ground is given back"
    );
    assert!(
        street
            .told
            .iter()
            .any(|told| told.signal() == "event_lit_unmet")
    );
    let streamed = street.events.streamed.clone();
    assert_eq!(
        streamed,
        [(id, true), (id, false)],
        "over the moment it stands"
    );
    let again = director.ask(SendAsk::WhatSheNeverMet(home), &mut street.around());
    assert_eq!(again, Sent::Nothing);
}

/// One that burns round the corner she did not take: it has burnt for the days to come, where it stands.
#[test]
fn a_set_piece_lit_for_her_and_never_seen_comes_to_pass_where_it_burns() {
    let mut street = Street::new();
    let place = at(Cell::new(60, 2));
    let id = street.plan("burning_building", place);
    street.plans.today_mut(id).wait_to_be_seen();
    // The day lays places as she walks, for one more that is owed.
    street.plan("burning_building", Vec2::INF);
    let mut director = begun(&mut street, 3);
    let home = street.her.place;
    let answer = director.ask(SendAsk::WhatSheNeverMet(home), &mut street.around());
    assert_eq!(answer, Sent::Placed(vec![id]));
    let fire = street.row("burning_building");
    let told = [
        ports::Told::ScarLeft(fire.scar_id(), place),
        ports::Told::OneShotSpent(fire.id()),
        ports::Told::EventLitUnmet(fire.id()),
    ];
    assert_eq!(street.told, told);
    assert_eq!(street.plans.plan(id).placed_at(), place);
    assert!(street.plans.today(id).is_spent());
    assert!(!street.plans.today(id).is_waiting_to_be_seen());
}

#[test]
fn a_thing_with_one_route_takes_no_other() {
    let mut street = Street::new();
    let director = begun(&mut street, 5);
    let row = street.row("dog_walker");
    let leg = [at(Cell::new(2, 2)), at(Cell::new(9, 2))];
    let around = street.around();
    let on = WhatStands {
        world: &*around.on.ground,
        plans: &*around.on.plans,
    };
    assert!(director.may_take(on, GoesOnBy::AnyWay, &row, &leg));
    assert!(!director.may_take(on, GoesOnBy::ItsRouteAlone, &row, &leg));
}

// The warnings it put up.

/// A warning of `row` up, put there as she stood two tiles along.
fn warned(row: &Rc<EventDef>, way: ComesBy, place: Vec2) -> Warned {
    Warned {
        row: row.clone(),
        logged_name: row.id().to_owned(),
        is_the_pelican: true,
        by: WarnedBy::Sender,
        way,
        place,
        her: at(Cell::new(2, 2)),
        along: None,
    }
}

#[test]
fn what_keeps_its_line_comes_from_it_when_its_badge_is_over() {
    let mut street = Street::new();
    let mut director = begun(&mut street, 5);
    let cyclist = street.row("cyclist").as_sent_ahead();
    let place = at(Cell::new(40, 2));
    let direction = Vec2::RIGHT;
    for way in [
        ComesBy::HerLine { direction },
        ComesBy::HerHeading { direction },
    ] {
        let warning = warned(&cyclist, way.clone(), place);
        let came = director.comes(&warning, WarningId(1), &mut street.around());
        assert!(matches!(came, Comes::Came(_)), "{way:?}: {came:?}");
    }
    let [(_, down_her_line), (_, down_her_heading)] = &street.events.spawned[..] else {
        panic!("both came: {}", street.events.spawned.len());
    };
    assert!(down_her_line.was_warned && down_her_line.is_the_pelican);
    assert!(down_her_line.route.len() >= 2, "down her line has a way");
    assert_eq!(down_her_heading.route.len(), 1, "for her: it finds its own");
}

#[test]
fn a_car_warned_in_its_lane_drives_on_by_the_days_rule() {
    let mut street = Street::new();
    let mut director = begun(&mut street, 9);
    let row = street.row("police_patrol").as_sent_ahead();
    assert!(!row.is_warned_in_its_lane(), "straight down the lane");
    let lane = at(Cell::new(30, 3));
    let way = ComesBy::ItsLane {
        lane,
        going: Vec2::LEFT,
        low: 16.0,
        high: 2000.0,
    };
    let warning = warned(&row, way, lane);
    // The way past her has to have a way on where it ends: as far past her as it sets off before her.
    let lane = down_her_line::Lane {
        at: lane,
        going: Vec2::LEFT,
        low: 16.0,
        high: 2000.0,
    };
    let her = street.her.place;
    let place = lane.place_for(&row, her, &street.around());
    let place = place.expect("a place in the lane");
    let far = Vec2::new((2.0 * her.x() - place.x()).max(16.0), place.y());
    street.legs.0.say(far, vec![far, far + Vec2::LEFT * 64.0]);
    let came = director.comes(&warning, WarningId(1), &mut street.around());
    assert!(matches!(came, Comes::Came(_)), "{came:?} at {far:?}");
    let [(_, spawned)] = &street.events.spawned[..] else {
        panic!("one came");
    };
    assert_eq!(spawned.goes_on_by, GoesOnBy::TheDaysRule);
    assert!(spawned.was_warned && !spawned.route.is_empty());
}

// What a place sets off, and whoever was sent for a poster.

#[test]
fn a_badge_withdrawn_is_put_up_again_at_the_next_step() {
    let mut street = Street::new();
    let mut director = begun(&mut street, 5);
    let row = street.row("masked_pursuer");
    assert!(row.is_set_off_by_a_place());
    let id = street
        .plans
        .add(EventPlan::new(&row, street.her.place, &[]));
    street.events.may_set_off.push(id);
    director.watch_what_sets_off(&mut street.around());
    let warning = warned(&row, ComesBy::SetsOff(id), street.her.place);
    director.watch_what_sets_off(&mut street.around());
    assert_eq!(street.warnings.badges().len(), 1, "one badge at a time");
    director.was_withdrawn(&warning, WarningId(0), &mut street.around());
    director.watch_what_sets_off(&mut street.around());
    assert_eq!(street.warnings.badges().len(), 2);
}

#[test]
fn he_is_looked_for_up_and_down_her_street_then_beside_it_and_across() {
    let mut street = Street::new();
    let mut director = begun(&mut street, 9);
    director.ask(SendAsk::APursuer, &mut street.around());
    let looks = street.ways.looked_along.borrow().clone();
    let [bearings] = &looks[..] else {
        panic!("one look: {}", looks.len());
    };
    let up = bearings[0];
    assert!(up == Vec2::UP || up == Vec2::DOWN);
    let cone = std::f64::consts::PI / 6.0;
    let expected = [
        up,
        -up,
        up.rotated(cone),
        up.rotated(-cone),
        (-up).rotated(cone),
        (-up).rotated(-cone),
        Vec2::RIGHT,
        Vec2::LEFT,
    ];
    assert_eq!(bearings, &expected);
}

#[test]
fn he_keeps_his_start_while_it_is_one_and_is_looked_for_along_its_bearing_where_it_is_not() {
    let rules = [
        StartRule::OutOfSight,
        StartRule::LegalGround,
        StartRule::OffTheView,
        StartRule::ClearOfTheBoundary,
    ];
    for broken in std::iter::once(None).chain(rules.into_iter().map(Some)) {
        let mut street = Street::new();
        let mut director = begun(&mut street, 9);
        street.ways.start = Some(start(20));
        director.ask(SendAsk::APursuer, &mut street.around());
        street.ways.broken.extend(broken);
        let bearing = Vec2::new(0.6, 0.8);
        let row = street.row("police_patrol");
        let kept = start(20);
        let way = ComesBy::OutOfSight {
            start: kept,
            bearing,
        };
        let warning = warned(&row, way, kept.at);
        director.comes(&warning, WarningId(0), &mut street.around());
        let looks = street.ways.looked_along.borrow().clone();
        match broken {
            None => assert_eq!(looks.len(), 1, "kept, not looked for again"),
            Some(rule) => {
                assert_eq!(looks.len(), 2, "{rule:?} no longer holds there");
                assert_eq!(looks[1][0], bearing, "the same bearing first");
                assert_eq!(looks[1].len(), looks[0].len() + 1);
            }
        }
    }
}

// What it sends, as it goes out.

/// A director that owes `row` alone, and her walking on open ground with everything sent at once.
fn owing(street: &mut Street, id: &str) -> (Director, Rc<EventDef>) {
    let row = street.row(id).as_sent_ahead();
    let mut director = Director::default();
    let force = SendAsk::Force(street.row(id), 5.0);
    director.ask(force, &mut street.around());
    director.begin_day(&DaySpec::for_day(5, 300.0), &mut street.around());
    street.she_walks();
    (director, row)
}

#[test]
fn a_cyclists_badge_names_him_and_his_line_and_he_comes_as_it_said() {
    let mut street = Street::new();
    // Drawn wide, so that the place just out of sight of him is well up her line.
    let wide = FigureBoxes {
        body: Rect::new(-200.0, -30.0, 400.0, 30.0),
        shadow: Rect::new(-8.0, -4.0, 16.0, 8.0),
    };
    let mut figures = OrderedMap::new();
    figures.insert(Look::Cyclist, vec![wide, wide]);
    street.sizes = PictureSizes::new(OrderedMap::new(), figures);
    street.events.rolls_the_pelican = true;
    let (mut director, row) = owing(&mut street, "cyclist");
    director.place_what_is_owed(1000.0, &mut street.around());
    let [badge] = &street.warnings.badges()[..] else {
        panic!("one badge: {}", street.warnings.badges().len());
    };
    let warning = street.warnings.get(badge.id).expect("it is up").clone();
    assert!(warning.is_the_pelican);
    let named = rows::picture_names::named_for_the_log(row.id(), true);
    assert_eq!(warning.logged_name, named);
    assert_eq!(warning.her, street.her.place);
    assert_eq!(warning.along, Some(Vec2::RIGHT));
    assert!(matches!(warning.way, ComesBy::HerLine { direction } if direction == Vec2::RIGHT));
    let came = director.comes(&warning, badge.id, &mut street.around());
    assert!(matches!(came, Comes::Came(_)), "{came:?}");
    let [(_, spawned)] = &street.events.spawned[..] else {
        panic!("he came");
    };
    assert!(spawned.is_the_pelican && spawned.was_warned);
}

#[test]
fn the_charging_dogs_badge_looks_down_her_heading() {
    let mut street = open_ground();
    let (mut director, _) = owing(&mut street, "charging_dog");
    director.place_what_is_owed(1000.0, &mut street.around());
    let [badge] = &street.warnings.badges()[..] else {
        panic!("one badge: {}", street.warnings.badges().len());
    };
    let warning = street.warnings.get(badge.id).expect("it is up");
    assert_eq!(warning.along, Some(Vec2::RIGHT));
    assert!(matches!(warning.way, ComesBy::HerHeading { direction } if direction == Vec2::RIGHT));
}

#[test]
fn a_walker_sent_down_her_line_is_part_way_along_and_goes_on_by_the_days_rule() {
    let mut street = open_ground();
    // The man and his dog, as large as a figure.
    let figure = FigureBoxes {
        body: Rect::new(-8.0, -30.0, 16.0, 30.0),
        shadow: Rect::new(-8.0, -4.0, 16.0, 8.0),
    };
    let mut figures = OrderedMap::new();
    figures.insert(Look::DogWalker, vec![figure, figure]);
    street.sizes = PictureSizes::new(OrderedMap::new(), figures);
    let (mut director, row) = owing(&mut street, "dog_walker");
    director.place_what_is_owed(1000.0, &mut street.around());
    let [(_, spawned)] = &street.events.spawned[..] else {
        panic!("he came: {}", street.events.spawned.len());
    };
    assert!(row.is_sent_ahead());
    assert_eq!(spawned.goes_on_by, GoesOnBy::TheDaysRule);
    assert!(spawned.route.len() >= 2);
    assert!(spawned.aged > 0.0, "{}", spawned.aged);
}

#[test]
fn a_cat_is_sent_across_her_path_on_its_one_run() {
    let mut street = open_ground();
    let (mut director, _) = owing(&mut street, "cat_dash");
    director.place_what_is_owed(1000.0, &mut street.around());
    let [(_, spawned)] = &street.events.spawned[..] else {
        panic!("it came: {}", street.events.spawned.len());
    };
    assert!(street.events.told.is_empty(), "a whole run holds no longer");
    assert_eq!(spawned.goes_on_by, GoesOnBy::ItsRouteAlone);
}

#[test]
fn a_door_of_the_day_is_kept_off_and_a_day_counts_what_it_is_told_under_it() {
    let mut street = Street::new();
    let id = street.plan("checkpoint_hut", at(Cell::new(30, 1)));
    street.plans.plan_mut(id).stand_as_a_door();
    let director = begun(&mut street, 5);
    let row = street.row("police_patrol").as_sent_ahead();
    let around = street.around();
    let on = WhatStands {
        world: &*around.on.ground,
        plans: &*around.on.plans,
    };
    let past = [at(Cell::new(20, 2)), at(Cell::new(40, 2))];
    assert!(!director.may_take(on, GoesOnBy::TheDaysRule, &row, &past));
}

// What waits at a place.

/// The explosion that comes all at once, waiting at `tile`, and the director of a day that watches for it.
fn waiting(street: &mut Street, tile: i32) -> (Director, facts::PlanId, Rc<EventDef>) {
    let mut rows = street.rows.all().iter();
    let row = rows
        .find(|row| row.is_set_off_by_a_place() && row.comes_all_at_once())
        .expect("a row of the catalogue")
        .clone();
    let plan = EventPlan::new(&row, at(Cell::new(tile, 2)), &[]);
    let id = street.plans.add(plan);
    let director = begun(street, 9);
    (director, id, row)
}

#[test]
fn what_waits_far_off_or_is_spent_shows_no_badge() {
    let mut street = Street::new();
    let (mut director, id, _) = waiting(&mut street, 75);
    street.events.may_set_off.push(id);
    director.watch_what_sets_off(&mut street.around());
    assert!(street.warnings.badges().is_empty(), "she is far from it");
    let mut street = Street::new();
    let (mut director, _, _) = waiting(&mut street, 3);
    director.watch_what_sets_off(&mut street.around());
    assert!(street.warnings.badges().is_empty(), "it may not set off");
    let mut street = Street::new();
    let (mut director, id, _) = waiting(&mut street, 3);
    street.events.may_set_off.push(id);
    street.ways.broken.push(StartRule::OutOfSight);
    director.watch_what_sets_off(&mut street.around());
    assert!(street.warnings.badges().is_empty(), "she can see the place");
}

#[test]
fn what_cannot_set_off_after_all_is_over_with() {
    let mut street = Street::new();
    let (mut director, id, row) = waiting(&mut street, 3);
    let warning = warned(&row, ComesBy::SetsOff(id), at(Cell::new(3, 2)));
    let came = director.comes(&warning, WarningId(0), &mut street.around());
    assert_eq!(came, Comes::Never);
}

// What stands on her way, over time.

#[test]
fn a_place_behind_her_is_given_up_and_one_crew_at_a_time_waits() {
    let mut street = Street::new();
    let row = street.row("poster_crew");
    street.her.place = at(Cell::new(20, 2));
    street.a_place_for(&row, 60, false);
    street.dawn.posters.push(Cell::new(60, 2));
    // Another place far to the left, for when she has turned away.
    street.a_place_for(&row, 2, false);
    street.dawn.posters.push(Cell::new(2, 2));
    let mut director = begun(&mut street, 5);
    let ids = [0, 1].map(|_| street.plans.add(EventPlan::new(&row, Vec2::INF, &[])));
    for id in ids {
        director.ask(SendAsk::OnHerWay(id), &mut street.around());
    }
    street.she_walks();
    let steps = |director: &mut Director, street: &mut Street, seconds: u32| {
        for _ in 0..seconds * 60 {
            director.site_what_is_on_her_way(STEP, &mut street.around());
        }
    };
    steps(&mut director, &mut street, 25);
    let placed = |street: &Street| ids.map(|id| street.plans.plan(id).is_placed());
    assert_eq!(placed(&street), [true, false], "the second waits");
    let first = street.plans.plan(ids[0]).placed_at();
    // She walks on past it and away: its place is behind her, and after a few seconds it is laid ahead again.
    street.her.place = at(Cell::new(45, 2));
    street.her.velocity = Vec2::LEFT * tuning::WALK_SPEED;

    steps(&mut director, &mut street, 2);
    assert_eq!(street.plans.plan(ids[0]).placed_at(), first, "not at once");
    steps(&mut director, &mut street, 4);
    assert_ne!(
        street.plans.plan(ids[0]).placed_at(),
        first,
        "laid ahead again"
    );
}

// Whoever is sent for a poster.

#[test]
fn a_day_that_sends_nobody_for_a_torn_poster_sends_nobody() {
    let mut street = Street::new();
    let mut director = begun(&mut street, 1);
    street.ways.start = Some(start(20));
    let answer = director.ask(SendAsk::APursuer, &mut street.around());
    let sends = DaySpec::for_day(1, 300.0).sends_a_pursuer_for_a_torn_poster();
    assert_eq!(answer == Sent::Owed, sends);
}

#[test]
fn nothing_is_laid_before_her_door() {
    let mut street = Street::new();
    let row = street.row("dog_walker");
    let home = street.ground.map.home_world_position();
    street.a_place_for(&row, 60, false);
    let mut director = begun(&mut street, 5);
    let id = street.plans.add(EventPlan::new(&row, Vec2::INF, &[]));
    director.ask(SendAsk::OnHerWay(id), &mut street.around());
    street.she_walks();
    street.her.place = home + Vec2::new(300.0, 0.0);
    for _ in 0..30 * 60 {
        director.site_what_is_on_her_way(STEP, &mut street.around());
    }
    assert!(!street.plans.plan(id).is_placed());
}

#[test]
fn how_far_along_its_beat_a_walker_sent_at_her_is_differs_from_one_run_to_the_next() {
    let aged = |seed: i64| {
        let mut street = open_ground();
        street.draw_the_walker_as_a_figure();
        street.run.header_mut().use_seed(seed);
        let (mut director, _) = owing(&mut street, "dog_walker");
        director.place_what_is_owed(1000.0, &mut street.around());
        let [(_, spawned)] = &street.events.spawned[..] else {
            panic!("he came: {}", street.events.spawned.len());
        };
        spawned.aged
    };
    let ages: Vec<f64> = (0..4).map(aged).collect();
    assert!(ages.iter().any(|age| *age != ages[0]), "{ages:?}");
}
