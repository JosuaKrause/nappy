//! Where the house on her way is lit, on a drawn street whose judge takes the fronts it is given.

use super::*;
use crate::sent_to_her::testing::{Street, crossroads, crossroads_with, sidewalk};
use base::{BlockPurpose, CellRect};
use facts::{BlockLayout, BlockPlan, CityState, Standing};
use ports::{EventNow, FakeCity, FrontNow, FrontParts};

const FIRE: &str = "burning_building";
const STEP: f64 = 1.0 / 60.0;
/// How far down her sidewalk she stands, in px, and how far before her the fronts are: in her picture, two she is about
/// to see, and one far down the street.
const HER: f64 = 800.0;
const SEEN: f64 = 200.0;
const NEXT: f64 = 450.0;
const AFTER_IT: f64 = 540.0;
const FAR: f64 = 1500.0;
/// How high and how wide the wall of a house is, over the sidewalk's tile its door is on.
const WALL: Vec2 = Vec2::new(64.0, 160.0);

/// The tile of her sidewalk `x` px down the street, and its middle.
fn tile(street: &Street, x: f64) -> Cell {
    let grid = street.ground.map.grid();
    grid.tile_at(Vec2::new(x, street.her.place.y()))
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
    let front = FrontNow {
        house: street.fronts.fronts.len() as u32,
        side: Cell::DOWN,
        wall: Rect::at(stands - Vec2::new(16.0, WALL.y()), WALL),
        door: stands,
        inward: Vec2::UP,
        floors: 3,
    };
    street.fronts.fronts.push((front, FrontParts::default()));
}

/// Something of the day at `place`, drawn 40 px about it, in the world.
fn stands_there(street: &mut Street, row: &str, place: Vec2) -> PlanId {
    let id = street.plan(row, place);
    let mut event = EventNow::standing(&street.row(row), place);
    event.drawn = Rect::at(place - Vec2::new(20.0, 20.0), Vec2::new(40.0, 40.0));
    let live = street.events.stand(event);
    street.events.of_plans.push((id, live));
    id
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

/// A front burns only where she would see a good part of its wall as she goes by, over her or under her.
#[test]
fn a_front_whose_wall_stays_at_her_pictures_edge_is_no_front_of_hers() {
    let her = Vec2::new(1000.0, 1000.0);
    let edge = tuning::VIEW_HALF_EXTENT.y();
    let part = WALL.y() * A_GOOD_PART;
    let wall = |ahead: f64, top: f64| Rect::at(her + Vec2::new(ahead, top), WALL);
    let foot = |wall: Rect| Vec2::new(wall.position.x() + 16.0, wall.end().y());
    for (wall, comes) in [
        (wall(500.0, part + 4.0 - edge - WALL.y()), true),
        (wall(500.0, part - 4.0 - edge - WALL.y()), false),
        (wall(500.0, edge - WALL.y() - 4.0), true),
        // Its place is under the picture, however much of the wall is in it.
        (wall(500.0, edge - WALL.y() + 4.0), false),
        (wall(-500.0, -WALL.y()), false),
    ] {
        assert_eq!(
            comes_by(foot(wall), wall, her, Vec2::RIGHT),
            comes,
            "{wall:?}"
        );
    }
}

/// A thing in her picture stays, and what it keeps from burning does not burn.
#[test]
fn nothing_goes_before_her_eyes_and_the_next_front_burns() {
    let (mut street, mut burning, id) = walking(&[NEXT, AFTER_IT]);
    let place = front(&street, HER + NEXT);
    let there = stands_there(&mut street, "dog_walker", place);
    let live = street.events.of_plans[0].1;
    let event = street.events.live.get_mut(live).expect("it stands there");
    // The lead reaches into her picture.
    event.drawn = event.drawn.expand(street.her.place);
    walk(&mut street, &mut burning, 20.0);
    assert!(burns(&street, id, HER + AFTER_IT), "{:?}", burning.waits());
    assert_eq!(street.events.swapped, [(Vec::new(), id)]);
    assert!(!street.plans.today(there).is_spent());
}

/// The engine comes by the road of the fire's street, and by no other.
#[test]
fn what_lies_on_the_road_of_its_street_is_gone_and_on_the_next_streets_road_it_stays() {
    let mut street = crossroads(false);
    let her = street.her.place;
    street.her.velocity = Vec2::RIGHT * tuning::WALK_SPEED;
    street.dawn.stops.push(ports::FrontStop(Vec::new()));
    a_house(&mut street, her.x() + NEXT);
    let lattice = street.ground.map.lattice();
    let road = lattice.across().middle_px(1) - her.y();
    let on_the_road = |ahead: f64| her + Vec2::new(ahead, road);
    let its_own = stands_there(&mut street, "car_accident", on_the_road(NEXT + 100.0));
    let of_hers = street.plan("car_accident", on_the_road(0.0));
    let fire = street.plan(FIRE, Vec2::INF);
    let streets = street.ground.map.street_network();
    let street_of = |place: Vec2| {
        let tile = street.ground.map.grid().tile_at(place);
        streets.segment_containing(tile).map(|street| street.key())
    };
    let [burning_at, own, hers] = [
        her + Vec2::new(NEXT, 0.0),
        on_the_road(NEXT + 100.0),
        on_the_road(0.0),
    ]
    .map(street_of);
    assert!(burning_at.is_some() && burning_at == own && hers.is_some() && hers != own);
    let mut burning = BurningFront::of_the_day(&street.plans);
    walk(&mut street, &mut burning, 20.0);
    assert!(
        burns(&street, fire, her.x() + NEXT),
        "{:?}",
        burning.waits()
    );
    assert_eq!(street.events.swapped, [(vec![its_own], fire)]);
    assert!(!street.plans.today(of_hers).is_spent());
}

/// With the baby awake she turns in at the first calm ground she comes to, and never sees what burns behind it.
#[test]
fn no_house_burns_behind_a_calm_area_while_the_baby_is_awake() {
    for is_awake in [true, false] {
        let mut street = crossroads_with(false, |city| {
            let block = Cell::new(2, 1);
            let lot = city.laid().lattice().block_rect(block);
            let mut layout = BlockLayout::new();
            layout.carve_open_ground(lot);
            city.carve_block(block, layout);
            city.plan_block(block, BlockPlan::of(BlockPurpose::Park));
        });
        let her = street.her.place;
        let FakeCity { today, map, .. } = &mut street.ground;
        today.recompute_calm(map, &CityState::new());
        assert_eq!(today.calm_blocks_now().len(), 1);
        street.her.velocity = Vec2::RIGHT * tuning::WALK_SPEED;
        street.her.baby_is_awake = is_awake;
        street.dawn.stops.push(ports::FrontStop(Vec::new()));
        a_house(&mut street, her.x() + NEXT);
        let fire = street.plan(FIRE, Vec2::INF);
        let mut burning = BurningFront::of_the_day(&street.plans);
        walk(&mut street, &mut burning, 20.0);
        assert_eq!(lit(&street, fire).is_some(), !is_awake, "awake: {is_awake}");
    }
}

/// She sees the upper edge of the wall, from the street behind the house. That was not the fire yet: it is once a good part
/// of the wall is in her picture, and where she turns off before that it burns at the next front she comes to.
#[test]
fn one_whose_edge_alone_she_saw_is_not_met_until_she_sees_more_of_it() {
    for goes_on in [true, false] {
        let (mut street, mut burning, id) = walking(&[NEXT, FAR]);
        walk(&mut street, &mut burning, 20.0);
        let (next, far) = (front(&street, HER + NEXT), front(&street, HER + FAR));
        let seeing = |px: f64| next - Vec2::new(0.0, WALL.y() + tuning::VIEW_HALF_EXTENT.y() - px);
        let part = WALL.y() * A_GOOD_PART;
        street.stand_her_at(seeing(part - 4.0));
        walk(&mut street, &mut burning, 5.0);
        assert_eq!(
            lit(&street, id),
            Some(next),
            "it stays while she sees any of it"
        );
        assert!(street.told.is_empty() && street.plans.today(id).is_waiting_to_be_seen());
        if goes_on {
            street.stand_her_at(seeing(part + 4.0));
            walk(&mut street, &mut burning, STEP);
            assert_eq!(street.told.len(), 2, "its scar and that it is spent");
            assert!(street.plans.today(id).has_come_to_pass());
        } else {
            street.stand_her_at(far - Vec2::new(NEXT, 0.0));
            walk(&mut street, &mut burning, 1.0);
            assert_eq!(lit(&street, id), Some(far));
            assert!(street.told.is_empty());
        }
    }
}

/// She stands in the street of a house so high that the third of its wall never comes into her picture: she has met it with
/// its place and the ground floor over it, and not with the place alone, a strip of the floor at the picture's side, or the floor alone.
#[test]
fn one_whose_ground_floor_burns_before_her_is_met_though_most_of_the_wall_is_over_her_picture() {
    let half = tuning::VIEW_HALF_EXTENT;
    let floor = OF_THE_GROUND_FLOOR;
    let to_the_side = half.x() - floor * 0.5;
    for (px, aside, under_a_thumb, is_met) in [
        (floor + 4.0, 0.0, false, true),
        (floor - 4.0, 0.0, false, false),
        (floor + 4.0, to_the_side - 4.0, false, true),
        (floor + 4.0, to_the_side + 4.0, false, false),
        (floor + 4.0, 0.0, true, false),
    ] {
        let (mut street, mut burning, id) = walking(&[NEXT]);
        let next = front(&street, HER + NEXT);
        let high = Vec2::new(WALL.x(), WALL.y() * 2.0);
        let before_it = 16.0;
        let wall = Rect::at(next - Vec2::new(16.0, high.y() + before_it), high);
        street.fronts.fronts[0].0.wall = wall;
        // It is lit for a lane nearer the wall, from which she would see a good part of it.
        street.stand_her_at(next - Vec2::new(NEXT, 60.0));
        walk(&mut street, &mut burning, 20.0);
        assert_eq!(lit(&street, id), Some(next), "{:?}", burning.waits());
        assert!(street.told.is_empty());
        street.stand_her_at(next + Vec2::new(aside, half.y() - before_it - px));
        let thumb = Rect::at(next - Vec2::new(8.0, 8.0), Vec2::new(16.0, 16.0));
        street.view.covered = under_a_thumb.then_some([thumb, thumb]);
        assert!(street.view.share_seen(wall) < A_GOOD_PART);
        walk(&mut street, &mut burning, STEP);
        let case =
            format!("{px} px of the floor, {aside} px aside, under a thumb: {under_a_thumb}");
        assert_eq!(street.plans.today(id).has_come_to_pass(), is_met, "{case}");
        assert_eq!(street.told.len(), if is_met { 2 } else { 0 }, "{case}");
    }
}

/// She goes on from beside it, and a front is before her that could have it: it is not put out while the last of its smoke
/// is in her picture.
#[test]
fn it_is_not_put_elsewhere_while_any_of_it_is_in_her_picture() {
    let (mut street, mut burning, id) = walking(&[NEXT, NEXT + 940.0]);
    walk(&mut street, &mut burning, 20.0);
    let (next, after) = (
        front(&street, HER + NEXT),
        front(&street, HER + NEXT + 940.0),
    );
    for (past_it, burns_at) in [(370.0, next), (500.0, after)] {
        street.stand_her_at(next + Vec2::new(past_it, 0.0));
        walk(&mut street, &mut burning, 1.0);
        assert_eq!(lit(&street, id), Some(burns_at), "{past_it} px past it");
        assert!(street.told.is_empty());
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
