//! When a stretch is taped, how fast a taper goes round and where he stops, on the drawn park once the cordon has set
//! out: the officers are put where each case wants them.

use super::*;
use crate::officer::Officer;
use crate::rig::Closing;
use base::Cell;
use facts::WorldMap;

/// The first stretch of the line, which is on the park's north side.
const S: usize = 0;

/// The cordon set out, both tapers with nothing left to walk, well off the park.
fn set_out() -> Closing {
    let mut park = Closing::new();
    park.step();
    let off = park.area().position - Vec2::new(200.0, 200.0);
    for officer in &mut park.cordon.officers {
        officer.at = off;
        officer.path.clear();
        officer.legs.clear();
        officer.leg_tiles.clear();
    }
    park
}

fn stepped_on(park: &mut Closing) -> bool {
    park.lend(|cordon, around, _| cordon.still_stepped_on(S, around))
}

/// A tile of stretch `S` and its middle.
fn tile_of_s(park: &Closing) -> (Cell, Vec2) {
    let tile = park.cordon.line.stretches[S].tiles[0];
    (tile, park.city.tile_to_world(tile))
}

#[test]
fn a_stretch_an_officer_has_still_to_step_on_is_owed_until_he_has() {
    let mut park = set_out();
    assert!(!stepped_on(&mut park), "nobody goes there");
    let (_, middle) = tile_of_s(&park);
    // Walking to it from off the park.
    park.cordon.officers[1].path = vec![middle];
    assert!(stepped_on(&mut park));
    park.cordon.officers[1].path.clear();
    // Standing on it, inside the park.
    park.cordon.officers[1].at = middle;
    assert!(stepped_on(&mut park));
    park.cordon.officers[1].phase = Phase::Gone;
    assert!(!stepped_on(&mut park), "one gone holds nothing open");
}

#[test]
fn a_taper_counts_the_legs_he_has_still_to_walk_and_an_escort_none() {
    let mut park = set_out();
    let (tile, _) = tile_of_s(&park);
    let other = tile + Cell::new(40, 40);
    let mut legs = |job: Job, phase: Phase, next: usize, on: usize| {
        let officer = &mut park.cordon.officers[1];
        officer.job = job;
        officer.phase = phase;
        officer.next = next;
        officer.legs = vec![Vec::new(), Vec::new()];
        officer.leg_tiles = vec![vec![other], vec![other]];
        officer.leg_tiles[on] = vec![tile];
        stepped_on(&mut park)
    };
    // Walking in, every leg is ahead of him.
    assert!(legs(Job::Tape, Phase::Approach, 0, 0));
    // Taping leg 0, his walk holds it: only the legs after count.
    assert!(!legs(Job::Tape, Phase::Taping, 0, 0));
    assert!(legs(Job::Tape, Phase::Taping, 0, 1));
    assert!(!legs(Job::Escort, Phase::Approach, 0, 0));
}

#[test]
fn a_taper_walks_on_owing_a_stretch_somebody_will_step_on_and_tapes_it_once_nobody_will() {
    let mut park = set_out();
    let (_, middle) = tile_of_s(&park);
    park.cordon.officers[0].phase = Phase::Taping;
    park.cordon.officers[0].stretches = vec![S, 1];
    park.cordon.officers[0].next = 1;
    park.cordon.officers[0].taped_upto = 0;
    park.cordon.officers[1].path = vec![middle];
    let went_on = park.lend(|cordon, around, _| cordon.tape_what_he_can(0, around));
    assert!(went_on);
    assert!(!park.cordon.line.stretches[S].taped);
    assert_eq!(park.cordon.officers[0].taped_upto, 0, "he owes it");
    park.cordon.officers[1].path.clear();
    park.cordon.officers[0].taped_upto = 0;
    let went_on = park.lend(|cordon, around, _| cordon.tape_what_he_can(0, around));
    assert!(went_on && park.cordon.line.stretches[S].taped);
}

/// The taper `0`, at `at`, with legs of 100 px east one after another, `seconds` left to the close.
fn with_legs(park: &mut Closing, legs: usize, seconds: f64) {
    let officer = &mut park.cordon.officers[0];
    let at = officer.at;
    officer.legs = (1..=legs)
        .map(|n| vec![at + Vec2::new(100.0 * n as f64, 0.0)])
        .collect();
    officer.path = officer.legs[0].clone();
    officer.stretches = (0..legs).collect();
    officer.phase = Phase::Taping;
    officer.next = 0;
    officer.taped_upto = 0;
    officer.top_speed = 1000.0;
    park.cordon.deadline = park.cordon.elapsed + seconds;
}

#[test]
fn after_waiting_his_pace_is_the_rest_of_the_round_over_the_time_left_up_to_his_top() {
    let mut park = set_out();
    with_legs(&mut park, 3, 10.0);
    park.cordon.officers[0].tape_speed = 1.0;
    let tape = |park: &mut Closing| {
        park.lend(|cordon, around, _| cordon.tape(0, 0.0, around));
        park.cordon.officers[0].tape_speed
    };
    assert_eq!(tape(&mut park), 1.0, "without a wait the pace stands");
    park.cordon.officers[0].holding = true;
    assert_eq!(tape(&mut park), 30.0);
    assert!(!park.cordon.officers[0].holding);
    // With next to no time, and past the deadline, he goes at his top.
    for seconds in [0.01, -1.0] {
        park.cordon.deadline = park.cordon.elapsed + seconds;
        park.cordon.officers[0].holding = true;
        assert_eq!(tape(&mut park), 1000.0);
    }
}

#[test]
fn his_top_pace_tapes_his_round_in_three_tenths_of_a_second_a_stretch() {
    let mut park = set_out();
    with_legs(&mut park, 5, 100.0);
    let edge = park.cordon.officers[0].at;
    park.cordon.officers[0].path = vec![edge];
    park.lend(|cordon, _, _| cordon.reach_the_edge(0));
    let officer = &park.cordon.officers[0];
    assert!((500.0 / officer.top_speed - 0.3 * 5.0).abs() < 1e-9);
    assert!(officer.tape_speed <= officer.top_speed);
}

#[test]
fn a_taper_stops_beside_the_gap_at_the_end_of_his_walk_to_it_and_never_on_the_park() {
    let mut park = set_out();
    let last = *park.cordon.gap.first().expect("a gap");
    let is_there = |park: &mut Closing, next: usize, left: f64, in_park: bool| {
        let off = park.area().position - Vec2::new(200.0, 200.0);
        let middle = park.area().center();
        let officer: &mut Officer = &mut park.cordon.officers[0];
        officer.stretches = vec![S, 1, last];
        officer.next = next;
        officer.at = if in_park { middle } else { off };
        officer.path = vec![officer.at + Vec2::new(left, 0.0)];
        park.lend(|cordon, around, _| cordon.is_at_the_gap(0, around))
    };
    // The stretch before the gap's is the one he walks last.
    assert!(!is_there(&mut park, 0, 0.0, false));
    assert!(!is_there(&mut park, 1, 10.5, false));
    assert!(is_there(&mut park, 1, 10.0, false));
    assert!(is_there(&mut park, 2, 100.0, false));
    assert!(!is_there(&mut park, 2, 100.0, true));
}

#[test]
fn a_stretch_waits_for_her_and_the_pram_and_for_everybody_on_their_way_out_as_far_as_each_reaches()
{
    let mut park = set_out();
    let stretch = park.cordon.line.stretches[S].clone();
    let middle = (stretch.a + stretch.b) * 0.5;
    let inward = Vec2::new(0.0, 1.0);
    let far = park.her.place;
    let waits = |park: &mut Closing| park.lend(|cordon, around, _| cordon.in_the_way(S, around));
    assert!(!waits(&mut park));
    // Her body and the pram before it reach 14 and 8 px, the tape 4 and a margin 2.
    for (off, is_there) in [(27.0, true), (29.0, false)] {
        park.her.place = middle + inward * off;
        assert_eq!(waits(&mut park), is_there, "she at {off}");
    }
    park.her.place = far;
    // Anybody else is a body of 14.
    for (off, is_there) in [(19.0, true), (21.0, false)] {
        let at = middle + inward * off;
        let person = park.events.stand("busker", at);
        assert!(
            !waits(&mut park),
            "a person nobody walks out is none of its business"
        );
        // Before the escort has reached him, sent off, and gone.
        let mut escort = Officer::new(Job::Escort, middle + inward * 200.0, true);
        escort.person = Some(person);
        park.cordon.officers.push(escort);
        assert_eq!(waits(&mut park), is_there, "his person at {off}");
        park.cordon.leaving.push(person);
        assert_eq!(waits(&mut park), is_there, "one leaving at {off}");
        park.cordon.officers.pop();
        assert_eq!(waits(&mut park), is_there, "one leaving alone at {off}");
        park.events.remove(person);
        assert!(!waits(&mut park));
        park.cordon.leaving.clear();
        // The escort himself, while he is out.
        for phase in [
            Phase::Approach,
            Phase::Escorting,
            Phase::Leaving,
            Phase::Gone,
        ] {
            let mut escort = Officer::new(Job::Escort, at, true);
            escort.phase = phase;
            park.cordon.officers.push(escort);
            assert_eq!(
                waits(&mut park),
                is_there && phase != Phase::Gone,
                "{phase:?} at {off}"
            );
            park.cordon.officers.pop();
        }
    }
}

#[test]
fn a_stretch_beside_the_gap_whose_ground_the_way_out_crosses_waits_with_it() {
    let park = set_out();
    let gap = park.cordon.gap.clone();
    let crossed: Vec<Cell> = park.cordon.exit_crossing.clone();
    let outward = park.cordon.line.stretches[gap[0]].outward.to_vec2();
    let there = park
        .city
        .world_to_tile(park.cordon.last_gap - outward * 4.0);
    assert!(crossed.contains(&there), "{there:?} {crossed:?}");
    let elsewhere =
        (gap[0] + park.cordon.line.stretches.len() / 2) % park.cordon.line.stretches.len();
    assert!(gap.iter().all(|&s| park.cordon.on_the_way_out(s)));
    assert!(!park.cordon.on_the_way_out(elsewhere));
}

#[test]
fn with_the_last_pole_of_his_round_planted_his_hand_stays_empty_and_before_it_he_takes_the_next() {
    for (k, takes_another) in [(0, true), (1, true), (2, false)] {
        let mut park = set_out();
        with_legs(&mut park, 3, 10.0);
        let (_, end) = park.cordon.ends_of(true, k);
        let end = outside(end, park.cordon.line.stretches[k].outward);
        let officer = &mut park.cordon.officers[0];
        officer.path.clear();
        (officer.taped_upto, officer.next) = (k, k + 1);
        (officer.at, officer.figure.stands_at) = (end, end);
        assert!(park.lend(|cordon, around, _| cordon.tape_what_he_can(0, around)));
        assert!(park.cordon.line.stretches[k].taped);
        let arm = park.cordon.officers[0].figure.arm.as_mut();
        let arm = arm.expect("he carries the poles");
        assert!(!arm.is_ready(), "he has just let one go");
        arm.follow(500.0, 0.0);
        assert_eq!(arm.is_ready(), takes_another, "{k}");
    }
}

#[test]
fn walking_in_the_first_pole_falls_for_as_long_as_he_still_has_to_walk() {
    let mut park = set_out();
    let officer = &mut park.cordon.officers[0];
    officer.phase = Phase::Approach;
    officer.path = vec![officer.at + Vec2::new(8.0, 0.0)];
    assert!(park.cordon.poles.0.is_empty());
    park.lend(|cordon, around, _| cordon.string(0, around));
    // 8 px at his 80 px a second.
    let [pole] = &park.cordon.poles.0[..] else {
        panic!("one pole leaves his hand: {:?}", park.cordon.poles.0);
    };
    assert!((pole.falls_for - 0.1).abs() < 1e-9, "{}", pole.falls_for);
}
