//! What her walk is owed, and when a place it was given is left alone or given up.

use super::*;
use crate::sent_to_her::siting::Siting;
use crate::sent_to_her::testing::{Street, at};
use base::{Cell, tuning};
use facts::Standing;

const STEP: f64 = 1.0 / 60.0;

/// Her far from home and walking right.
fn walking() -> Street {
    let mut street = Street::new();
    street.her.place = at(Cell::new(20, 2));
    street.she_walks();
    street
}

/// A place the judge gives `row`, on a tile posters go up at, so that a crew finds it too.
fn a_front_for(street: &mut Street, row: &Rc<EventDef>, tile: i32) {
    street.a_place_for(row, tile, false);
    street.dawn.posters.push(Cell::new(tile, 2));
}

fn owed_one(street: &mut Street, id: &str) -> (OnHerWay, PlanId) {
    let row = street.row(id);
    let plan = street.plans.add(EventPlan::new(&row, Vec2::INF, &[]));
    let mut on_her_way = OnHerWay::default();
    on_her_way.owe(plan);
    (on_her_way, plan)
}

fn walk_on(on_her_way: &mut OnHerWay, siting: &mut Siting, street: &mut Street, seconds: f64) {
    for _ in 0..(seconds / STEP).round() as u32 {
        on_her_way.step(STEP, Some(siting), &mut street.around());
    }
}

fn a_look(on_her_way: &mut OnHerWay, siting: &mut Siting, street: &mut Street, delta: f64) {
    on_her_way.step(delta, Some(siting), &mut street.around());
}

#[test]
fn a_day_owes_her_walk_only_what_it_left_without_a_place() {
    let mut street = walking();
    let row = street.row("poster_crew");
    assert!(row.is_sited_from_her_walk());
    street
        .plans
        .add(EventPlan::new(&row, at(Cell::new(60, 2)), &[]));
    street.plan("dog_walker", Vec2::INF);
    assert!(
        OnHerWay::of_the_day(&street.plans)
            .rows(&street.plans)
            .is_empty()
    );
    street.plans.add(EventPlan::new(&row, Vec2::INF, &[]));
    let owed = OnHerWay::of_the_day(&street.plans).rows(&street.plans);
    assert_eq!(owed.len(), 1);
}

#[test]
fn what_has_been_in_the_world_or_is_spent_is_never_moved() {
    let mut street = walking();
    let row = street.row("poster_crew");
    a_front_for(&mut street, &row, 60);
    let met = EventPlan::new(&row, at(Cell::new(4, 2)), &[]);
    let (met, spent) = (street.plans.add(met.clone()), street.plans.add(met));
    let (at_, facing) = (at(Cell::new(4, 2)), Vec2::RIGHT);
    let stands = Standing { at: at_, facing };
    street.plans.today_mut(met).enter_the_world(stands);
    street.plans.today_mut(spent).spend();
    let mut on_her_way = OnHerWay::default();
    on_her_way.owe(met);
    on_her_way.owe(spent);
    let mut siting = Siting::default();
    // Both are far behind her, long enough to be given up if they were still waited for.
    walk_on(&mut on_her_way, &mut siting, &mut street, 30.0);
    assert!(on_her_way.rows(&street.plans).is_empty());
    for id in [met, spent] {
        assert_eq!(street.plans.plan(id).placed_at(), at(Cell::new(4, 2)));
    }
    assert!(street.log().is_empty());
}

#[test]
fn she_is_looked_at_once_a_second() {
    let mut street = walking();
    let row = street.row("poster_crew");
    a_front_for(&mut street, &row, 60);
    let mut on_her_way = OnHerWay::default();
    let mut siting = Siting::default();
    a_look(&mut on_her_way, &mut siting, &mut street, 18.0);
    let id = street.plans.add(EventPlan::new(&row, Vec2::INF, &[]));
    on_her_way.owe(id);
    a_look(&mut on_her_way, &mut siting, &mut street, 0.6);
    assert!(!street.plans.plan(id).is_placed(), "no second is up");
    a_look(&mut on_her_way, &mut siting, &mut street, 0.6);
    assert!(street.plans.plan(id).is_placed());
}

#[test]
fn nothing_is_laid_near_home() {
    for (away, is_laid) in [(700.0, true), (300.0, false)] {
        let mut street = walking();
        let row = street.row("poster_crew");
        a_front_for(&mut street, &row, 60);
        let home = street.ground.map.home_world_position();
        street.her.place = Vec2::new(home.x() + away, street.her.place.y());
        assert!(street.her.place.distance_to(home) < 800.0, "{home:?}");
        let (mut on_her_way, id) = owed_one(&mut street, "poster_crew");
        a_look(&mut on_her_way, &mut Siting::default(), &mut street, 30.0);
        assert_eq!(
            street.plans.plan(id).is_placed(),
            is_laid,
            "{away} px from home"
        );
    }
}

#[test]
fn what_a_marble_names_comes_onto_the_days_list_once_and_holds_its_ground() {
    let mut street = walking();
    let row = street.row("poster_crew");
    a_front_for(&mut street, &row, 60);
    let mut on_her_way = OnHerWay::default();
    on_her_way.owe_from_her_route(&row, false);
    let mut siting = Siting::default();
    walk_on(&mut on_her_way, &mut siting, &mut street, 25.0);
    let [id] = street.plans.ids()[..] else {
        panic!("one plan: {}", street.plans.ids().len());
    };
    let place = street.plans.plan(id).placed_at();
    assert!(place.x() > street.her.place.x());
    assert!(
        street.ground.made_way.contains(&place),
        "its ground is taken"
    );
    assert!(
        street
            .log()
            .iter()
            .any(|line| line.contains("put on her route"))
    );
}

#[test]
fn a_plan_laid_anew_takes_its_body_along() {
    let mut street = walking();
    let row = street.row("poster_crew");
    a_front_for(&mut street, &row, 60);
    a_front_for(&mut street, &row, 2);
    let (mut on_her_way, id) = owed_one(&mut street, "poster_crew");
    let mut siting = Siting::default();
    walk_on(&mut on_her_way, &mut siting, &mut street, 25.0);
    let first = street.plans.plan(id).placed_at();
    street.her.place = at(Cell::new(45, 2));
    street.her.velocity = Vec2::LEFT * tuning::WALK_SPEED;
    street.ground.made_way.clear();
    walk_on(&mut on_her_way, &mut siting, &mut street, 6.0);
    let now = street.plans.plan(id).placed_at();
    assert_ne!(now, first);
    assert!(
        street.ground.made_way.contains(&now),
        "its ground is taken anew"
    );
    assert_eq!(street.plans.ids(), [id]);
}

#[test]
fn two_set_pieces_wait_for_nobody() {
    let mut street = walking();
    let row = street.row("burning_building");
    a_front_for(&mut street, &row, 60);
    a_front_for(&mut street, &row, 70);
    let (mut on_her_way, one) = owed_one(&mut street, "burning_building");
    let other = street.plans.add(EventPlan::new(&row, Vec2::INF, &[]));
    on_her_way.owe(other);
    walk_on(&mut on_her_way, &mut Siting::default(), &mut street, 25.0);
    let placed = [one, other].map(|id| street.plans.plan(id).is_placed());
    assert_eq!(placed, [true, true]);
}

#[test]
fn a_place_that_is_ahead_again_counts_its_time_behind_her_anew() {
    let mut street = walking();
    let row = street.row("poster_crew");
    a_front_for(&mut street, &row, 60);
    a_front_for(&mut street, &row, 2);
    let (mut on_her_way, id) = owed_one(&mut street, "poster_crew");
    let mut siting = Siting::default();
    walk_on(&mut on_her_way, &mut siting, &mut street, 25.0);
    let first = street.plans.plan(id).placed_at();
    let turned = |street: &mut Street, way: Vec2, x: i32| {
        street.her.place = at(Cell::new(x, 2));
        street.her.velocity = way * tuning::WALK_SPEED;
    };
    // Two looks with it behind her, one with it ahead, two more behind her.
    for (way, x, looks) in [
        (Vec2::LEFT, 45, 2),
        (Vec2::RIGHT, 45, 1),
        (Vec2::LEFT, 45, 2),
    ] {
        turned(&mut street, way, x);
        for _ in 0..looks {
            a_look(&mut on_her_way, &mut siting, &mut street, 1.0);
        }
    }
    assert_eq!(street.plans.plan(id).placed_at(), first, "not yet given up");
    a_look(&mut on_her_way, &mut siting, &mut street, 1.0);
    assert_ne!(street.plans.plan(id).placed_at(), first);
}

#[test]
fn a_place_off_her_routes_is_given_up_though_it_is_in_front_of_her() {
    let mut street = walking();
    let row = street.row("poster_crew");
    a_front_for(&mut street, &row, 60);
    let aside = Vec2::new(at(Cell::new(40, 2)).x(), 900.0);
    let off = street.plans.add(EventPlan::new(&row, aside, &[]));
    let mut on_her_way = OnHerWay::default();
    on_her_way.owe(off);
    walk_on(&mut on_her_way, &mut Siting::default(), &mut street, 30.0);
    assert_ne!(street.plans.plan(off).placed_at(), aside);
}
