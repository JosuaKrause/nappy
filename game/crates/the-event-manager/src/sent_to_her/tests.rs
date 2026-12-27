//! The director on a drawn street of fakes: what it asks for, when it lays what is owed, and what it does with a warning
//! that comes to nothing. The files beside it hold their own rules in tests of their own.

use super::Director;
use super::testing::{Street, at};
use base::{Cell, Rect, Vec2, tuning};
use facts::{CityNow, EventPlan, Location, WorldMap as _};
use ports::{
    Comes, DaysPlans, EventNow, EventWord, FakePlaces, GroundForRows, LocationId, OwnsWarnings,
    PlaceJudge, SendAsk, SendsToHer, Sent, Sight, Start, StartAsk, StartRule, VehicleNow, WarnedBy,
    WhereToStart,
};
use rows::{DaySpec, EventDef};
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
    for _ in 0..90 {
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

/// A judge that writes down where the plans stand that each place is judged among.
struct Watched {
    judge: FakePlaces,
    among: Vec<Vec<Vec2>>,
}

impl PlaceJudge for Watched {
    fn prepare(&mut self) {}
    fn read_ahead(&mut self, _: &[&EventPlan]) {}
    fn offer_on(
        &mut self,
        city: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
        tiles: &[Cell],
        among: &[&EventPlan],
    ) -> Option<EventPlan> {
        self.among
            .push(among.iter().map(|plan| plan.placed_at()).collect());
        self.judge.offer_on(city, row, location, tiles, among)
    }
    fn offer(
        &mut self,
        city: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
        among: &[&EventPlan],
    ) -> Option<EventPlan> {
        self.judge.offer(city, row, location, among)
    }
    fn go_on_with_offer(
        &mut self,
        city: CityNow<'_>,
        row: &Rc<EventDef>,
        location: &Location,
        among: &[&EventPlan],
    ) -> Option<Option<EventPlan>> {
        self.judge.go_on_with_offer(city, row, location, among)
    }
    fn ground(&self) -> Rc<dyn GroundForRows> {
        self.judge.ground()
    }
    fn scale(&mut self, city: CityNow<'_>, row: &Rc<EventDef>, location: &Location) -> f64 {
        self.judge.scale(city, row, location)
    }
}

#[test]
fn a_second_mast_is_judged_with_the_first_standing() {
    let mut street = Street::new();
    let mast = street.rows.mast().expect("a mast row");
    street.a_place_for(&mast, 20, false);
    street.a_place_for(&mast, 50, false);
    let mut director = begun(&mut street, 9);
    let mut watched = Watched {
        judge: street.judge.clone(),
        among: Vec::new(),
    };
    for x in [20, 50] {
        let mut around = street.around();
        around.judge = &mut watched;
        let put = director.ask(SendAsk::AMast(vec![Cell::new(x, 2)]), &mut around);
        assert!(matches!(put, Sent::Placed(_)), "{x}");
    }
    assert_eq!(watched.among, [vec![], vec![at(Cell::new(20, 2))]]);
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
