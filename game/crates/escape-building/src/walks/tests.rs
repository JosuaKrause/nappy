use super::*;
use base::{CitySizes, GroundRule, StreetLattice, tuning};
use rows::EventCatalogue;

fn building() -> Building {
    Building::new(GroundRule::shipped())
}

/// The way out from her own door with `keep_off` shut.
fn from_her_door(here: &Building, keep_off: &[Cell]) -> Vec<Vec<Cell>> {
    let mut shut = OrderedSet::new();
    for tile in keep_off {
        shut.insert(*tile);
    }
    here.way_out(here.plan.start, &shut)
}

fn part_of(leg: &[Cell]) -> &'static str {
    Part::at(leg[0]).expect("in a part").name()
}

#[test]
fn a_way_out_is_legs_that_end_on_doors_and_the_last_on_the_exit() {
    let here = building();
    let legs = from_her_door(&here, &[]);
    assert!(!legs.is_empty());
    assert_eq!(legs[0][0], here.plan.start);
    for (leg, next) in legs.iter().zip(&legs[1..]) {
        let door = here
            .plan
            .door_on(leg[leg.len() - 1])
            .expect("ends on a door");
        let other = here.plan.door(door.leads_to).expect("leads somewhere");
        assert_eq!(next[0], here.world_to_tile(here.comes_out_at(other)));
    }
    let last = legs.last().expect("a leg");
    assert_eq!(last[last.len() - 1], here.plan.exit);
    for leg in &legs {
        for tile in &leg[1..leg.len() - 1] {
            assert!(here.plan.door_on(*tile).is_none(), "{tile:?} mid-leg");
        }
        for (a, b) in leg.iter().zip(&leg[1..]) {
            let step = *b - *a;
            assert!(step.x.abs() <= 1 && step.y.abs() <= 1 && step != Cell::ZERO);
            assert!(here.is_walkable(*b));
        }
    }
}

#[test]
fn off_the_fire_the_way_is_down_the_left_across_the_floor_below_and_down_the_right() {
    let here = building();
    let landing = here
        .plan
        .place("stairwell_left:landing_first")
        .expect("a landing");
    let fire = landing + Cell::DOWN;
    let legs = from_her_door(&here, &[fire]);
    assert!(legs.iter().all(|leg| !leg.contains(&fire)));
    let parts: Vec<&str> = legs.iter().map(|leg| part_of(leg)).collect();
    assert_eq!(
        parts,
        [
            "hallway_second",
            "stairwell_left",
            "hallway_first",
            "stairwell_right",
            "lobby",
            "basement"
        ]
    );
    // With no fire the left stairs go on to the lobby.
    let parts: Vec<&str> = from_her_door(&here, &[])
        .iter()
        .map(|leg| part_of(leg))
        .collect();
    assert_eq!(
        parts,
        ["hallway_second", "stairwell_left", "lobby", "basement"]
    );
}

#[test]
fn a_blocked_tile_is_stepped_round_and_the_goal_of_a_leg_is_never_blocked() {
    let here = building();
    let first = from_her_door(&here, &[])[0].clone();
    assert!(first.len() >= 3);
    let middle = first[first.len() / 2];
    let round = from_her_door(&here, &[middle]);
    assert!(!round.is_empty());
    assert!(round.iter().all(|leg| !leg.contains(&middle)));
    let goal = first[first.len() - 1];
    assert_eq!(from_her_door(&here, &[goal])[0], first);
    // With the whole depth of her hallway shut there is no way at all.
    let shut: Vec<Cell> = (0..2)
        .map(|y| Part::HallwaySecond.origin() + Cell::new(5, y))
        .collect();
    assert!(from_her_door(&here, &shut).is_empty());
}

#[test]
fn the_basement_is_one_walk_from_its_stair_to_the_exit_with_the_vents_on_it() {
    let here = building();
    let walk = here.basement_walk();
    assert!(walk.len() > 8, "{}", walk.len());
    assert_eq!(
        walk[0],
        here.plan.door("basement:entry").expect("the door").tile
    );
    assert_eq!(walk[walk.len() - 1], here.plan.exit);
    for narrow in &here.plan.narrows {
        assert!(walk.contains(narrow));
        // It cannot be gone round: without that tile there is no walk.
        let mut shut = OrderedSet::new();
        shut.insert(*narrow);
        assert!(
            here.walk(walk[0], here.plan.exit, &shut).is_empty(),
            "{narrow:?}"
        );
    }
}

fn rows() -> EventCatalogue {
    let lattice = std::rc::Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice)
}

/// How far `at` is from the nearest point of `line`, in px.
fn off_the_line(line: &[Vec2], at: Vec2) -> f64 {
    line.windows(2)
        .map(|leg| {
            let along = leg[1] - leg[0];
            let share = base::floats::clampf((at - leg[0]).dot(along) / along.dot(along), 0.0, 1.0);
            at.distance_to(leg[0] + along * share)
        })
        .fold(f64::INFINITY, base::floats::minf)
}

#[test]
fn the_man_runs_the_stairs_on_their_floor_from_the_top_to_the_lobbys_landing() {
    let here = building();
    let line = here.run_down_the_right_stairs();
    let top = here.tile_to_world(here.plan.start_of(Part::StairwellRight));
    assert_eq!(line[0], top);
    let end = line[line.len() - 1];
    let lobby = here
        .plan
        .place("stairwell_right:landing_lobby")
        .expect("a landing");
    assert_eq!(here.part_at(end), Some(Part::StairwellRight));
    assert!(end.distance_to(here.tile_to_world(lobby)) < 32.0);
    for leg in line.windows(2) {
        for share in 0..8 {
            let at = leg[0].lerp(leg[1], f64::from(share) / 8.0);
            assert!(here.is_walkable(here.world_to_tile(at)), "{at:?}");
        }
    }
}

/// There is nowhere on the landing she comes out on to let him go by, and the two other doors of his stairs are clear of
/// him.
#[test]
fn wherever_she_stands_on_his_landing_he_passes_within_his_catch() {
    let here = building();
    let line = here.run_down_the_right_stairs();
    let catch = rows()
        .by_id("masked_pursuer")
        .expect("his row")
        .lethal_reach();
    let doorway = here
        .plan
        .door("stairwell_right:landing_first")
        .expect("a door")
        .tile;
    let middle = here.tile_to_world(doorway);
    let lowest = here.foot_tile_of_the_landing(doorway);
    let play = 16.0 - tuning::PLAYER_BODY_RADIUS;
    let (top, bottom) = (middle.y() - play, here.tile_to_world(lowest).y() + play);
    let mut y = top;
    while y <= bottom {
        for side in [-play, play] {
            let at = Vec2::new(middle.x() + side, y);
            let off = off_the_line(&line, at);
            assert!(off < catch, "{at:?}: {off} of {catch}");
        }
        y += 1.0;
    }
    for door in [
        "stairwell_right:landing_second",
        "stairwell_right:landing_lobby",
    ] {
        let tile = here.plan.door(door).expect(door).tile;
        assert!(
            off_the_line(&line, here.tile_to_world(tile)) > catch,
            "{door}"
        );
    }
}

/// Past her door in the middle he runs along the landing's inner side, the one the flights leave from.
#[test]
fn past_the_middle_door_the_man_runs_on_the_flights_side_of_the_landing() {
    let here = building();
    let door = here
        .plan
        .door("stairwell_right:landing_first")
        .expect("a door")
        .tile;
    let middle = here.tile_to_world(door);
    let line = here.run_down_the_right_stairs();
    let on_the_landing: Vec<Vec2> = line
        .windows(2)
        .filter(|leg| leg[0].x() == leg[1].x() && leg[1].y() - leg[0].y() > 64.0)
        .map(|leg| leg[0])
        .collect();
    assert_eq!(on_the_landing.len(), 1, "{line:?}");
    assert_eq!(on_the_landing[0].x(), middle.x() - 8.0);
}
