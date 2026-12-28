//! Who is walked out and how, on the drawn park with the events' people a fake.

use super::*;
use crate::rig::Closing;
use base::Vec2;
use facts::{BodyOwner, EventPlan, WorldMap};
use ports::{DaysPlans, EventWord, LiveEvents};
use std::rc::Rc;

fn escorts(park: &Closing) -> usize {
    park.cordon
        .officers
        .iter()
        .filter(|o| o.job == Job::Escort)
        .count()
}

/// The first row of the game that `is`.
fn a_row(park: &mut Closing, is: impl Fn(&rows::EventDef) -> bool) -> String {
    let lattice = Rc::new(park.city.map.lattice().clone());
    let rows = rows::EventCatalogue::new(&rows::EventCatalogue::shipped_charger_timing(), &lattice);
    rows.all()
        .iter()
        .find(|row| is(row))
        .expect("such a row")
        .id()
        .to_string()
}

#[test]
fn the_first_two_people_get_an_escort_each_and_the_rest_are_sent_off_at_once() {
    let mut park = Closing::new();
    let middle = park.area().center();
    let people: Vec<_> = [-60.0, 0.0, 60.0]
        .map(|x| park.events.stand("busker", middle + Vec2::new(x, -30.0)))
        .to_vec();
    park.step();
    assert_eq!(escorts(&park), 2);
    let told: Vec<_> = park.events.told.iter().map(|(id, _)| *id).collect();
    assert_eq!(told, [people[2]]);
    assert!((park.cordon.officers[3].wait - (18.0 / 80.0 - STEP_OF_WAIT)).abs() < 1e-9);
}

/// The second escort has waited one step of his wait already.
const STEP_OF_WAIT: f64 = 1.0 / 60.0;

#[test]
fn whoever_is_not_the_cordons_to_walk_out_is_left_alone() {
    let mut park = Closing::new();
    let middle = park.area().center();
    let ambient = a_row(&mut park, |row| row.is_ambient());
    let drives = a_row(&mut park, |row| row.drives() && !row.is_ambient());
    let sent = a_row(&mut park, |row| {
        row.was_sent_at_her() && !row.drives() && !row.is_ambient()
    });
    park.events.stand(&ambient, middle);
    park.events.stand(&drives, middle);
    park.events.stand(&sent, middle);
    park.events
        .stand("busker", park.area().position - Vec2::new(40.0, 40.0));
    park.step();
    assert!(park.events.told.is_empty(), "{ambient} {drives} {sent}");
    assert_eq!(escorts(&park), 0);
}

#[test]
fn one_already_leaving_is_turned_onto_the_way_out_and_one_who_cannot_leave_is_taken_away() {
    let mut park = Closing::new();
    let middle = park.area().center();
    let going = park.events.stand("busker", middle);
    park.events
        .set_leaving(going, vec![middle + Vec2::new(0.0, -600.0)], 40.0);
    park.step();
    assert_eq!(escorts(&park), 0);
    let Some((_, EventWord::LeaveAlong { way, keep_off, .. })) = park.events.told.first() else {
        panic!("{:?}", park.events.told);
    };
    assert_eq!(way, &park.cordon.exit);
    assert_eq!(*keep_off, park.cordon.park);
    assert_eq!(park.cordon.leaving, [going]);

    let mut park = Closing::new();
    park.events.deaf = true;
    park.events.stand("busker", park.area().center());
    let second = park.events.stand("busker", park.area().center());
    let third = park.events.stand("busker", park.area().center());
    park.step();
    assert!(park.events.now(third).is_none(), "taken away");
    assert!(park.events.now(second).is_some());
    assert!(park.cordon.leaving.is_empty());
}

#[test]
fn an_escort_follows_his_person_out_never_closer_than_a_few_steps_and_goes_back_alone_if_he_goes() {
    let mut park = Closing::new();
    let busker = park.events.stand("busker", park.area().center());
    park.step();
    let mut followed = 0;
    // Where he stood at the end of the last step, while he was already following.
    let mut was = Vec2::INF;
    for _ in 0..1800 {
        park.step();
        let escort = park.cordon.officers.iter().find(|o| o.job == Job::Escort);
        let (Some(now), Some(escort)) = (park.events.now(busker), escort) else {
            continue;
        };
        let moved = was != Vec2::INF && escort.at != was;
        was = if escort.phase == Phase::Escorting {
            escort.at
        } else {
            Vec2::INF
        };
        if escort.phase == Phase::Escorting && moved && escort.left_to_walk() > 0.0 {
            let theirs = length_from(now.place, &now.way_left);
            assert!(escort.left_to_walk() >= theirs + 16.0 - 0.01);
            followed += 1;
        }
    }
    assert!(followed > 100);

    let mut park = Closing::new();
    let busker = park.events.stand("busker", park.area().center());
    park.steps(1.0);
    assert_eq!(escorts(&park), 1);
    park.events.remove(busker);
    park.step();
    let escort = park.cordon.officers.iter().find(|o| o.job == Job::Escort);
    assert_eq!(escort.expect("still out").phase, Phase::Leaving);
    park.steps(30.0);
    assert!(park.cordon.officers.iter().all(|o| o.phase == Phase::Gone));
    assert_eq!(park.moves.proposed.size(), 0, "and off the day's moves");
}

#[test]
fn what_the_day_planned_in_the_park_and_never_stood_is_spent_and_the_playground_once_it_closes() {
    let mut park = Closing::new();
    let lattice = Rc::new(park.city.map.lattice().clone());
    let rows = rows::EventCatalogue::new(&rows::EventCatalogue::shipped_charger_timing(), &lattice);
    let middle = park.area().center();
    let outside = park.area().position - Vec2::new(40.0, 40.0);
    let plan = |park: &mut Closing, row: &str, at| {
        let row = rows.by_id(row).expect("a row");
        park.plans.add(EventPlan::new(&row, at, &[]))
    };
    let inside = plan(&mut park, "busker", middle);
    let beside = plan(&mut park, "busker", outside);
    let playground = plan(&mut park, "playground", middle);
    let tile = park.city.world_to_tile(middle);
    let lanes = base::ShutLanes::under(park.city.map.lattice(), &[tile]);
    park.city
        .today
        .obstruct_body(BodyOwner::Plan(inside), &[tile], &lanes);
    let another = a_row(&mut park, |row| {
        row.is_ambient() && row.id() != "playground"
    });
    let ambient = plan(&mut park, &another, middle);
    park.step();
    assert!(park.plans.today(inside).is_spent() && !park.city.is_obstructed(tile));
    assert!(!park.plans.today(beside).is_spent());
    assert!(
        !park.plans.today(playground).is_spent(),
        "an ambient row stays until the cordon closes"
    );
    assert!(park.until_closed(60.0));
    assert!(park.plans.today(playground).is_spent());
    assert!(
        !park.plans.today(ambient).is_spent(),
        "{another} is no thing of the park"
    );

    // A live one stays until the cordon closes.
    let mut park = Closing::new();
    let live = plan(&mut park, "playground", middle);
    let event = park.events.stand("playground", middle);
    park.events.of_plans.push((live, event));
    park.step();
    assert!(park.events.now(event).is_some());
    assert!(park.until_closed(60.0));
    assert!(park.events.now(event).is_none(), "taken away as it closes");
}

#[test]
fn one_with_no_pace_of_his_own_leaves_at_a_walk_and_one_with_his_own_keeps_it() {
    let mut park = Closing::new();
    let paced = a_row(&mut park, |row| {
        row.departure_speed() > 0.0 && !row.is_ambient() && !row.was_sent_at_her() && !row.drives()
    });
    let middle = park.area().center();
    for row in ["busker", "busker", "busker", &paced] {
        park.events.stand(row, middle);
    }
    park.step();
    let speeds: Vec<Option<f64>> = park
        .events
        .told
        .iter()
        .filter_map(|(_, word)| match word {
            EventWord::LeaveAlong { speed, .. } => Some(*speed),
            _ => None,
        })
        .collect();
    assert_eq!(speeds, [Some(50.0), None], "{paced}");
}

#[test]
fn one_of_the_parks_people_is_seen_walking_the_way_he_goes_and_standing_where_his_way_ends() {
    let mut park = Closing::new();
    let at = park.area().center() + Vec2::new(30.0, 0.0);
    park.person(at);
    park.steps(0.5);
    let before = park.cordon.people[0].seen().expect("up").who;
    park.step();
    let now = park.cordon.people[0].seen().expect("up").who;
    assert_eq!(now.place_before, before.place);
    let way = (now.place - now.place_before).normalized();
    assert!(now.facing.dot(way) > 0.9, "{:?} {way:?}", now.facing);
    let step = now.place_before.distance_to(now.place);
    assert!(step > 0.5 && (now.clock - before.clock - step).abs() < 1e-3);
    assert_eq!(now.doing, "walks");
    park.cordon.people[0].path.clear();
    park.step();
    let stood = park.cordon.people[0].seen().expect("still seen").who;
    assert_eq!(stood.doing, "stands");
    assert_eq!((stood.place, stood.clock), (now.place, now.clock));
    assert_eq!(stood.facing, now.facing);
}

#[test]
fn a_taper_is_not_gone_while_he_is_seen_where_he_stands_nor_while_his_round_is() {
    use crate::trail::Trail;
    let gone = |walk_is_seen: bool, he_is_seen: bool| {
        let mut park = Closing::new();
        park.step();
        let (seen, unseen) = (park.her.place, park.her.place + Vec2::new(900.0, 0.0));
        let officer = &mut park.cordon.officers[0];
        officer.phase = Phase::Leaving;
        officer.at = if walk_is_seen { seen } else { unseen };
        officer.trail = Trail::new(if he_is_seen { seen } else { unseen });
        park.lend(|cordon, around, _| cordon.maybe_gone(0, around));
        park.cordon.officers[0].phase == Phase::Gone
    };
    assert!(!gone(true, true) && !gone(false, true) && !gone(true, false));
    assert!(gone(false, false));
}
