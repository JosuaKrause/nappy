//! Where the house on her way is lit, on a drawn street whose judge takes the fronts it is given.

use super::*;
use crate::sent_to_her::testing::{Street, sidewalk};
use base::CellRect;
use facts::Standing;

const FIRE: &str = "burning_building";
const STEP: f64 = 1.0 / 60.0;
/// How far down her sidewalk she stands, in px, and how far before her the fronts are: in her picture, two she is about
/// to see, and one far down the street.
const HER: f64 = 800.0;
const SEEN: f64 = 200.0;
const NEXT: f64 = 450.0;
const AFTER_IT: f64 = 540.0;
const FAR: f64 = 1500.0;

/// The tile of her sidewalk `x` px down the street, and its middle.
fn tile(street: &Street, x: f64) -> Cell {
    let grid = street.ground.map.grid();
    let y = grid.middle_of(Cell::new(0, 2)).y();
    grid.tile_at(Vec2::new(x, y))
}

fn front(street: &Street, x: f64) -> Vec2 {
    let tile = tile(street, x);
    street.ground.map.grid().middle_of(tile)
}

/// A house on her side of the street that may burn, `x` px down it, on a place of its own that the judge gives the fire.
fn a_house(street: &mut Street, x: f64) {
    let (tile, stands) = (tile(street, x), front(street, x));
    let ground = CellRect::new(tile.x, tile.y, 1, 1);
    let (view, kind) = (rows::PlacementView::OnTheRoute, sidewalk(0).kind());
    let place = Location::new(None, 0, ground, stands, view, true, kind, ground);
    let plan = EventPlan::new(&street.row(FIRE), stands, &[]);
    street.judge.offers.say((FIRE, ground), Some(plan));
    street.book.places.push((place, None));
    street.dawn.to_burn.push(tile);
}

fn stand_her(street: &mut Street, x: f64, way: Vec2) {
    let at = front(street, x);
    street.stand_her_at(at);
    street.her.velocity = way * tuning::WALK_SPEED;
}

/// Her walking right on her sidewalk, houses `ahead` px before her that may burn, and the day's fire.
fn walking(ahead: &[f64]) -> (Street, BurningFront, PlanId) {
    let mut street = Street::new();
    stand_her(&mut street, HER, Vec2::RIGHT);
    street.dawn.stops.push(ports::FrontStop(Vec::new()));
    for far in ahead {
        a_house(&mut street, HER + far);
    }
    let id = street.plan(FIRE, Vec2::INF);
    let burning = BurningFront::of_the_day(&street.plans);
    (street, burning, id)
}

fn walk(street: &mut Street, burning: &mut BurningFront, seconds: f64) {
    for _ in 0..(seconds / STEP).round() as u32 {
        burning.step(STEP, &mut street.around());
    }
}

/// Where it burns.
fn lit(street: &Street, id: PlanId) -> Option<Vec2> {
    let plan = street.plans.plan(id);
    plan.is_placed().then(|| plan.placed_at())
}

/// Whether it burns `x` px down the street.
fn burns(street: &Street, id: PlanId, x: f64) -> bool {
    lit(street, id) == Some(front(street, x))
}

#[test]
fn it_is_lit_at_the_front_she_is_about_to_come_to_once_she_has_walked_for_a_while() {
    let (mut street, mut burning, id) = walking(&[FAR, AFTER_IT, NEXT, SEEN]);
    walk(&mut street, &mut burning, ON_HER_WAY_AFTER - 1.0);
    assert_eq!(lit(&street, id), None);
    walk(&mut street, &mut burning, 2.0);
    // Not in her picture, nor where a turn of hers could still leave it behind.
    assert!(burns(&street, id, HER + NEXT), "{:?}", burning.waits());
    assert_eq!(street.events.swapped, [(Vec::new(), id)]);
    assert!(street.log().iter().any(|line| line.contains("is lit")));
}

#[test]
fn a_front_too_far_to_be_seen_soon_waits_until_she_is_near_it() {
    let (mut street, mut burning, id) = walking(&[FAR]);
    walk(&mut street, &mut burning, 25.0);
    assert_eq!(lit(&street, id), None);
    let why: Vec<&str> = burning.waits().keys().copied().collect();
    assert_eq!(why, [NO_FRONT_AHEAD]);
    stand_her(&mut street, HER + FAR - NEXT, Vec2::RIGHT);
    walk(&mut street, &mut burning, 1.0);
    assert!(burns(&street, id, HER + FAR));
}

#[test]
fn nothing_burns_near_home_or_while_she_turns() {
    for (away, burns_there) in [(BEYOND_HOME + 60.0, true), (BEYOND_HOME - 60.0, false)] {
        let mut street = Street::new();
        let home = street.ground.map.home_world_position();
        stand_her(&mut street, home.x() + away, Vec2::RIGHT);
        let her = street.her.place;
        assert_eq!(her.distance_to(home) >= BEYOND_HOME, burns_there);
        street.dawn.stops.push(ports::FrontStop(Vec::new()));
        a_house(&mut street, her.x() + NEXT);
        let id = street.plan(FIRE, Vec2::INF);
        let mut burning = BurningFront::of_the_day(&street.plans);
        walk(&mut street, &mut burning, 25.0);
        assert_eq!(lit(&street, id).is_some(), burns_there, "{away} px");
    }

    let (mut street, mut burning, id) = walking(&[NEXT]);
    for turn in 0..100 {
        let way = if turn % 2 == 0 { Vec2::UP } else { Vec2::RIGHT };
        street.her.velocity = way * tuning::WALK_SPEED;
        walk(&mut street, &mut burning, HER_WAY_IS_CLEAR_AFTER - 0.1);
    }
    assert_eq!(lit(&street, id), None);
}

/// What the day put there makes room (inbox #3114).
#[test]
fn what_stands_where_it_burns_is_gone_and_the_rest_stays() {
    let (mut street, mut burning, id) = walking(&[NEXT]);
    let there = front(&street, HER + NEXT);
    let there = street.plan("moving_van", there);
    let elsewhere = front(&street, HER + FAR);
    street.plan("dog_walker", elsewhere);
    walk(&mut street, &mut burning, 20.0);
    assert!(burns(&street, id, HER + NEXT));
    assert_eq!(street.events.swapped, [(vec![there], id)]);
    let log = street.log();
    assert!(
        log.iter()
            .any(|line| line.ends_with("in the place of moving_van"))
    );
}

#[test]
fn a_door_or_a_one_shot_keeps_its_place_and_the_next_front_burns() {
    for is_a_door in [true, false] {
        let (mut street, mut burning, id) = walking(&[NEXT, AFTER_IT]);
        let row = if is_a_door { "dog_walker" } else { FIRE };
        let mut stays = EventPlan::new(&street.row(row), front(&street, HER + NEXT), &[]);
        if is_a_door {
            stays.stand_as_a_door();
        }
        street.plans.add(stays);
        walk(&mut street, &mut burning, 20.0);
        assert!(burns(&street, id, HER + AFTER_IT), "a door: {is_a_door}");
        assert_eq!(street.events.swapped, [(Vec::new(), id)]);
    }
}

#[test]
fn a_front_the_judge_refuses_or_no_engine_comes_near_does_not_burn() {
    let refused = |street: &mut Street| {
        let tiles = street.book.places[0].0.tiles();
        street.judge.offers.say((FIRE, tiles), None);
    };
    let no_engine = |street: &mut Street| street.dawn.stops.clear();
    type Change<'a> = &'a dyn Fn(&mut Street);
    for change in [&refused as Change<'_>, &no_engine] {
        let (mut street, mut burning, id) = walking(&[NEXT]);
        change(&mut street);
        walk(&mut street, &mut burning, 20.0);
        assert_eq!(lit(&street, id), None);
        assert!(burning.waits().has(&NO_FRONT_FREE));
    }
}

/// A front at her picture's edge as she goes by burns only where there is none better for a while.
#[test]
fn a_front_whose_foot_alone_she_sees_is_the_second_choice() {
    let her = Vec2::new(1000.0, 1000.0);
    let edge = her + Vec2::new(500.0, -tuning::VIEW_HALF_EXTENT.y());
    let down = |by: f64| edge + Vec2::new(0.0, by);
    for (feet, inside, comes) in [
        (down(WELL_INSIDE), WELL_INSIDE, true),
        (down(JUST_INSIDE), WELL_INSIDE, false),
        (down(JUST_INSIDE), JUST_INSIDE, true),
        (down(0.0), JUST_INSIDE, false),
        (her - Vec2::new(500.0, 0.0), JUST_INSIDE, false),
    ] {
        assert_eq!(comes_by(her, Vec2::RIGHT, feet, inside), comes, "{feet:?}");
    }
}

/// She turned round before she saw it: it burns where she goes now, and it has come to pass where she sees it and nowhere
/// else.
#[test]
fn one_she_turned_away_from_burns_elsewhere_until_she_has_seen_it() {
    let (mut street, mut burning, id) = walking(&[NEXT, FAR]);
    walk(&mut street, &mut burning, 20.0);
    assert!(burns(&street, id, HER + NEXT));
    assert!(street.told.is_empty() && street.plans.today(id).is_waiting_to_be_seen());
    stand_her(&mut street, HER + FAR - NEXT, Vec2::RIGHT);
    walk(&mut street, &mut burning, 1.0);
    assert!(burns(&street, id, HER + FAR));
    let streamed = [(id, true), (id, false), (id, true)];
    assert_eq!(street.events.streamed, streamed);
    let held: Vec<Option<PlanId>> = street.book.places.iter().map(|it| it.1).collect();
    assert_eq!(held, [None, Some(id)]);

    stand_her(&mut street, HER + FAR - SEEN, Vec2::RIGHT);
    walk(&mut street, &mut burning, 1.0);
    let place = front(&street, HER + FAR);
    let scar = street.row(FIRE).scar_id();
    let told = [Told::ScarLeft(scar, place), Told::OneShotSpent(FIRE)];
    assert_eq!(street.told, told);
    // From here on it is where it is, wherever she walks.
    stand_her(&mut street, HER, Vec2::RIGHT);
    walk(&mut street, &mut burning, 5.0);
    assert!(burns(&street, id, HER + FAR));
    assert_eq!(street.told.len(), 2);
}

#[test]
fn a_day_owes_only_a_fire_with_no_place() {
    let mut street = Street::new();
    street.plan("poster_crew", Vec2::INF);
    let at = front(&street, HER);
    let stands = street.plan(FIRE, at);
    let standing = Standing {
        at,
        facing: Vec2::UP,
    };
    street.plans.today_mut(stands).enter_the_world(standing);
    let burning = BurningFront::of_the_day(&street.plans);
    assert!(burning.prepare(&street.around()).is_none());
    street.plan(FIRE, Vec2::INF);
    let burning = BurningFront::of_the_day(&street.plans);
    let row = burning.prepare(&street.around());
    assert_eq!(row.map(|row| row.id()), Some(FIRE));
}
