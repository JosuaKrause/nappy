//! How a walker and a car of the crowd take a step: the list of who means to step where and the city, both lent in
//! [`Streets`]. The contract's own proof, no deeper than its calls need.

use base::{Cell, CitySizes, Random, StreetLattice, Vec2};
use facts::{CityDraft, CityNow, MoveProposal, Mover, Moves, Today, WorldMap};
use ports::{
    CrowdId, FakeLaneBody, FakePastHer, FakeTraffic, FakeWays, LaneBody, LaneBodyNow, LaneKey,
    Streets, WalkerId,
};
use std::rc::Rc;

/// `walker_strategy.gd`, `give_way_on_the_step()`: a walker steps aside for whoever keeps their course.
fn a_walker_gives_way(body: &mut dyn LaneBody, streets: &mut Streets<'_>) -> bool {
    let (at, its_move) = (body.now().place, body.its_move());
    let near = streets.moves.keepers.walker_keepers_near(at);
    let moves = &streets.moves.proposed;
    if near.is_empty() || !streets.moves.keepers.touches_one_of(moves, &near, its_move) {
        return false;
    }
    let heading = body.now().heading;
    let side = Vec2::new(-heading.y(), heading.x());
    let cleared = streets
        .moves
        .keepers
        .clear_of_the_keepers(moves, its_move, side);
    if !may_a_walker_stand_on(streets.city, streets.city.world_to_tile(cleared)) {
        return false;
    }
    if let Some(proposal) = streets.moves.proposed.the_move_mut(its_move) {
        proposal.step_to(cleared);
    }
    true
}

/// `walker_strategy.gd`, `may_stand_on()`: asked of the city as it is now.
fn may_a_walker_stand_on(city: CityNow<'_>, tile: Cell) -> bool {
    city.passable(tile, Mover::on_foot(0.0)) && !city.is_carriageway(tile)
}

/// `car_strategy.gd`, `give_way_on_the_step()`: a car stops short of whoever is on the road before it.
fn a_car_gives_way(body: &mut dyn LaneBody, half: Vec2, streets: &mut Streets<'_>) {
    if !streets.moves.keepers.has_keepers_for_cars() {
        return;
    }
    let (heading, its_move) = (body.now().heading, body.its_move());
    let Some(proposal) = streets.moves.proposed.the_move_mut(its_move) else {
        return;
    };
    let from = proposal.stands_at();
    let step = (proposal.steps_to() - from).dot(heading);
    let room = streets.moves.keepers.room_ahead(from, heading, half);
    if step > 0.0 && room < step {
        proposal.step_to(proposal.steps_to() - heading * (step - room));
    }
}

/// `lane_mover.gd`, the end of a step: what was proposed and cleared is where the body stands.
fn end_the_step(body: &mut dyn LaneBody, streets: &mut Streets<'_>) {
    if let Some(proposal) = streets.moves.proposed.the_move_mut(body.its_move()) {
        let stands = proposal.commit();
        body.move_to(stands);
    }
}

fn a_body_at(place: Vec2, moves: &mut Moves) -> FakeLaneBody {
    let its_move = moves.proposed.join(MoveProposal::new(true), place);
    let heading = Vec2::new(1.0, 0.0);
    let now = LaneBodyNow {
        id: CrowdId::Walker(WalkerId(0)),
        place,
        heading,
        velocity: heading * 60.0,
        speed: 60.0,
        lane: LaneKey(0),
        along: place.x(),
        nose: 0.0,
        junction_ahead: None,
        box_held: None,
        turn: None,
        is_held_back: false,
        is_out_of_sight: false,
        is_held_at_a_hut: false,
    };
    FakeLaneBody {
        now,
        its_move,
        nudged: Vec::new(),
        entered_anew: 0,
    }
}

#[test]
#[ignore = "runs once the bodies of base and facts are in"]
fn a_walker_and_a_car_take_the_step_the_list_of_moves_leaves_them() {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = [
        "....................",
        "....................",
        "====================",
        "====================",
    ];
    let map = CityDraft::drawn(&lattice, &rows)
        .expect("letters it knows")
        .finish();
    let today = Today::new(&map);
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let mut moves = Moves::default();
    // Somebody who keeps his course stands on the walker's sidewalk and in the car's lane.
    let on_the_sidewalk = city.tile_to_world(Cell::new(6, 1));
    let on_the_road = city.tile_to_world(Cell::new(12, 2));
    for place in [on_the_sidewalk, on_the_road] {
        moves.proposed.join(MoveProposal::new(false), place);
    }
    let mut walker = a_body_at(on_the_sidewalk - Vec2::new(12.0, 0.0), &mut moves);
    let mut car = a_body_at(on_the_road - Vec2::new(60.0, 0.0), &mut moves);
    for (body, seconds) in [(&walker, 0.1), (&car, 0.5)] {
        let step = body.now.velocity * seconds;
        let proposal = moves
            .proposed
            .the_move_mut(body.its_move)
            .expect("it joined");
        proposal.propose_to(body.now.place, body.now.place + step);
    }
    moves.keepers.gather(&moves.proposed);
    let (mut traffic, mut curbs, mut huts) = (
        FakeTraffic::default(),
        FakeTraffic::default(),
        ports::FakeCrowd::default(),
    );
    let (past_her, ways, mut draws) = (FakePastHer::default(), FakeWays::default(), Random::new(1));
    let mut streets = Streets {
        traffic: &mut traffic,
        curbs: &mut curbs,
        huts: &mut huts,
        past_her: &past_her,
        turns: &past_her,
        ways: &ways,
        city,
        moves: &mut moves,
        draws: &mut draws,
    };
    let walked_from = walker.now.place;
    assert!(a_walker_gives_way(&mut walker, &mut streets));
    a_car_gives_way(&mut car, Vec2::new(30.0, 14.0), &mut streets);
    end_the_step(&mut walker, &mut streets);
    end_the_step(&mut car, &mut streets);
    assert_ne!(walker.now.place.y(), walked_from.y());
    assert!(car.now.place.x() < on_the_road.x() - 30.0);
}
