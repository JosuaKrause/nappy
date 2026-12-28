//! The crowd as a set of sources: every body in the list's order, and what landed goes to the body it came of.

use super::*;
use crate::keeper::tests::bare_streets;
use crate::walkers::Kit;
use crate::{Arcs, Curbs, Keeper};
use base::{Cell, CitySizes, HerGround, StreetLattice, TileType};
use facts::{CityDraft, CityMap, CityNow, CrowdLanes, Gates, Moves, Today, TrafficSignals};
use ports::{
    AroundTheCrowd, Burst, CarId, CrowdId, CrowdView, FakeCrowd, FakeLaneBody, FakePastHer,
    FakeWays, WalkerId,
};
use rows::EventCatalogue;

#[test]
fn every_body_is_a_source_and_keeps_what_landed_of_it() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let map = CityDraft::new(&lattice, lattice.ground_rule()).finish();
    let rows = EventCatalogue::new(
        &EventCatalogue::shipped_charger_timing(),
        &Rc::new(lattice.clone()),
    );
    let boom = rows.by_id("checkpoint_gate").expect("the gate's row");
    let kit = Kit::new(&map, &rows::PictureSizes::default());
    let mut keeper = Keeper::new(
        &map,
        boom,
        Curbs::new(&map, kit.curb_grounds()),
        Box::new(kit.places_of_cars()),
    );
    let mut moves = Moves::default();
    for number in [4, 2] {
        let id = CrowdId::Walker(WalkerId(number));
        let body = FakeLaneBody::standing(id, Vec2::new(100.0, 100.0), Vec2::DOWN, &mut moves);
        keeper.bodies.push(Box::new(body));
    }
    let of = |number| SourceId::Crowd(CrowdId::Walker(WalkerId(number)));
    assert_eq!(keeper.sources(), [of(4), of(2)]);
    keeper.take_what_landed(of(2), 3.0, &mut Vec::new());
    assert_eq!(keeper.landed(of(2)).ever, 3.0);
    assert_eq!(keeper.landed(of(4)).ever, 0.0);
    // Asked in the list's order, out of it and from its end back to its start: always the body with that number.
    keeper.take_what_landed(of(4), 1.0, &mut Vec::new());
    for number in [4, 2, 2, 4, 2, 4] {
        let ever = if number == 4 { 1.0 } else { 3.0 };
        assert_eq!(keeper.landed(of(number)).ever, ever, "{number}");
    }
    assert_eq!(
        keeper.landed(of(9)),
        Landed::default(),
        "nobody has that number"
    );
}

/// Bare streets with one walker of the crowd and one car that drives east, both as the keeper has them made.
fn walker_and_car() -> (Keeper, CityMap, Vec2, Vec2) {
    let (lattice, map) = bare_streets();
    let rows = EventCatalogue::new(
        &EventCatalogue::shipped_charger_timing(),
        &Rc::new(lattice.clone()),
    );
    let boom = rows.by_id("checkpoint_gate").expect("the gate's row");
    let kit = Kit::new(&map, &rows::PictureSizes::default());
    let mut keeper = Keeper::new(
        &map,
        boom,
        Curbs::new(&map, kit.curb_grounds()),
        Box::new(kit.places_of_cars()),
    );
    let across = lattice.streets(false);
    let lanes = across.sidewalk_lanes();
    let x = lattice.streets(true).middle_px(3) + 320.0;
    let him = Vec2::new(
        x,
        CrowdLanes::walker_lane_center(across, 4, lanes[0], lanes),
    );
    let it = Vec2::new(
        x - 150.0,
        CrowdLanes::lane_center(across, 4, CrowdLanes::road_lane(across, 1.0)),
    );
    let mut moves = Moves::default();
    let today = Today::new(&map);
    let mut lights = TrafficSignals::new(&map);
    let (mut gates, mut huts) = (Gates::default(), FakeCrowd::default());
    let (ways, turns, view) = (
        FakeWays::default(),
        Arcs::new(&lattice),
        CrowdView::default(),
    );
    let past_her = FakePastHer::default();
    for (is_a_car, at, speed) in [(false, him, 60.0), (true, it, 150.0)] {
        let around = &mut AroundTheCrowd {
            city: CityNow {
                map: &map,
                today: &today,
            },
            lights: &mut lights,
            gates: &mut gates,
            moves: &mut moves,
            huts: &mut huts,
            ways: &ways,
            turns: &turns,
            past_her: &past_her,
            view: &view,
            focus: None,
            shot: None,
            lands: None,
            makes: &kit,
        };
        keeper
            .add_an_actor(around, is_a_car, at, Vec2::RIGHT, Some(speed), 1)
            .expect("a lane takes it");
    }
    (keeper, map, him, it)
}

/// Each source answers as its body does, asked for the place, the moment and what lands that the sum hands on; what a
/// source is that has left the street costs nothing, strikes nobody and adds nothing.
#[test]
fn a_source_of_the_crowd_answers_as_its_body_does() {
    let (keeper, map, him, it) = walker_and_car();
    let today = Today::new(&map);
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let walker = SourceId::Crowd(CrowdId::Walker(WalkerId(0)));
    let car = SourceId::Crowd(CrowdId::Car(CarId(0)));
    let gone = SourceId::Crowd(CrowdId::Walker(WalkerId(7)));
    let at = him + Vec2::new(25.0, 0.0);
    // Only who gives something at this moment is named, with what it gives now.
    let now = keeper.bodies[0].gives_at(&city, at, 0.0);
    assert!(now > 0.0 && now != keeper.bodies[0].gives_at(&city, at, 1.0));
    assert_eq!(keeper.sources_at(&city, at), [(walker, now)]);
    let ahead = him + Vec2::new(150.0, 0.0);
    let lands = AllThatLands {
        her: HerGround::new(at),
        her_velocity: Vec2::LEFT * 90.0,
        decay_rate: 0.0,
        sensitivity: 3.0,
        total: 10.0,
        decay_taken: 1.0,
    };
    let body: &dyn Gives = &*keeper.bodies[0];
    let cost = ports::expected_impact(body, ahead, Some(&lands), &city);
    assert!(cost > 0.0);
    assert_ne!(cost, ports::expected_impact(body, ahead, None, &city));
    assert_eq!(
        keeper.expected_impact(walker, &city, ahead, Some(&lands)),
        cost
    );
    assert_eq!(
        keeper.expected_impact(gone, &city, ahead, Some(&lands)),
        0.0
    );
    let her = HerNow::standing(ahead, Vec2::LEFT * 90.0);
    let (mut added, mut want) = ([0.0; 20], [0.0; 20]);
    keeper.add_what_it_will_give(walker, &city, &her, &mut added);
    ports::add_what_it_will_give(body, &her, &city, &mut want);
    assert!(want.iter().any(|moment| *moment > 0.0));
    assert_eq!(added, want);
    keeper.add_what_it_will_give(gone, &city, &her, &mut added);
    assert_eq!(added, want);
    let before_the_car = HerNow::standing(it + Vec2::new(150.0, 0.0), Vec2::UP);
    assert!(keeper.will_be_lethal(car, &city, &before_the_car));
    assert!(!keeper.will_be_lethal(walker, &city, &before_the_car));
    assert!(!keeper.will_be_lethal(gone, &city, &before_the_car));
    assert!(keeper.row_of(walker).is_none());
}

/// Carried from `tests/test_wall_shield.gd`: the halo picks among what the crowd names, so a body behind a wall is
/// none of it, however near.
#[test]
fn a_body_behind_a_wall_is_no_source_at_her_place() {
    let (mut keeper, map, him, _) = walker_and_car();
    // Startled, he is heard far enough for a wall to lie between.
    keeper.bodies[0].startle(Burst {
        intensity: 18.0,
        seconds: 5.0,
        inner: 45.0,
        outer: 400.0,
    });
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let tile = map.grid().tile_at(him);
    let at = map.grid().middle_of(tile + Cell::new(0, 2));
    let walled = |has_a_wall: bool| {
        let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
        for x in -3..=3 {
            let between = tile + Cell::new(x, 1);
            let kind = if has_a_wall {
                TileType::Building
            } else {
                TileType::Sidewalk
            };
            draft.set_tile(between, kind);
        }
        draft.finish()
    };
    for has_a_wall in [false, true] {
        let ground = walled(has_a_wall);
        let today = Today::new(&ground);
        let city = CityNow {
            map: &ground,
            today: &today,
        };
        let walker = SourceId::Crowd(CrowdId::Walker(WalkerId(0)));
        let named: Vec<SourceId> = keeper.sources_at(&city, at).iter().map(|it| it.0).collect();
        assert_eq!(named.contains(&walker), !has_a_wall, "{has_a_wall}");
    }
}
