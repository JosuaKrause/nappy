//! The rules of the walker's own numbers: his answer at a hut, and how his measures fit the lanes of every sidewalk.

use super::*;
use crate::walkers::{CurbGrounds, Huts};
use base::{CitySizes, StreetLattice};
use ports::HutLines;

/// How far apart the two lines lie that walkers go down one sidewalk by.
fn between_the_lanes(street: &StreetSection) -> f64 {
    let lanes = street.sidewalk_lanes();
    CrowdLanes::walker_lane_center(street, 0, lanes[1], lanes)
        - CrowdLanes::walker_lane_center(street, 0, lanes[0], lanes)
}

#[test]
fn one_in_eight_passes_a_hut_and_one_in_four_turns_back_before_it() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let map = crate::walkers::tests::bare_streets();
    let mut walker = Walker::new(WalkerId(1), &Rc::new(CurbGrounds::new(&map)), 1);
    assert_eq!(lattice.map_tiles(), map.lattice().map_tiles());
    let mut met = [0_u32; 3];
    for seed in 1..400 {
        let roll = Random::new(seed).randf();
        let (answer, which) = match roll {
            roll if roll < 0.125 => (DoorAnswer::Passes, 0),
            roll if roll < 0.375 => (DoorAnswer::TurnsBack, 1),
            _ => (DoorAnswer::Held, 2),
        };
        walker.draw_its_answer_to_a_hut(&mut Random::new(seed));
        assert_eq!(walker.answer, answer, "a roll of {roll}");
        met[which] += 1;
    }
    assert!(met.iter().all(|times| *times > 20), "{met:?}");
}

#[test]
fn his_measures_fit_the_lanes_of_every_sidewalk_and_a_hut_holds_those_of_its_own() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    for street in [lattice.up(), lattice.across()] {
        let gap = between_the_lanes(street);
        assert!(CROWD_YIELD_LATERAL > gap * 0.5 && CROWD_YIELD_LATERAL < gap);
        let across = gap / STEER_SPEED * tuning::PEDESTRIAN_SPEED.y();
        let ahead = (BODY_SIDESTEP_TILES * tuning::TILE_SIZE) as f64;
        assert!(ahead >= across, "he is over before he is there");
        let lanes = street.sidewalk_lanes();
        let line = |lane: i64| CrowdLanes::walker_lane_center(street, 0, lane, lanes);
        for hut_lane in lanes {
            let hut = street.sidewalk_middle_px(*hut_lane);
            for lane in lanes {
                let is_its_own = (*lane < street.road_start()) == (*hut_lane < street.road_start());
                let is_held = (line(*lane) - hut).abs() <= Huts::LANE_TOLERANCE;
                assert_eq!(is_held, is_its_own, "lane {lane}, the hut by {hut_lane}");
            }
        }
        for lane in lanes {
            let off_the_boom = (line(*lane) - street.middle_px(0)).abs();
            assert!(off_the_boom > Huts::LANE_TOLERANCE, "a boom is no hut");
        }
    }
    let mut huts = Huts::new(&lattice);
    let hut = GateId(0);
    huts.open_for_the_day(&[(hut, Vec2::new(64.0, 500.0))]);
    let beside = |off: f64| huts.in_front_of(hut, Vec2::new(64.0 + off, 450.0), Vec2::DOWN, 100.0);
    assert!(beside(32.0).is_some() && beside(33.0).is_none());
}

/// He is dressed as he is put down, and his first stand is the one his dress gives: begun once more, his breath would come at
/// another moment than in the old game.
#[test]
fn a_walker_put_down_in_a_new_coat_stands_as_that_coat_has_him() {
    let map = crate::walkers::tests::bare_streets();
    let mut walker = Walker::new(WalkerId(1), &Rc::new(CurbGrounds::new(&map)), 1);
    let mut seen = CrowdSeen {
        id: ports::CrowdId::Walker(WalkerId(1)),
        place: Vec2::ZERO,
        place_before: Vec2::ZERO,
        heading: Vec2::RIGHT,
        velocity: Vec2::ZERO,
        way: 2,
        is_shown: true,
        dress: 0,
        coat: Color::WHITE,
        travelled: 0.0,
        covered_last_step: 0.0,
        is_standing: true,
        stands: ports::StandsNow::default(),
        burst: ports::BurstLeft::default(),
        caret: None,
    };
    walker.dress(&mut seen, 77);
    walker.begin_its_picture_anew(&mut seen);
    let mut his = StandingMotion::of(77);
    for step in 0..600 {
        assert_eq!(walker.look.motion.now(), his.now(), "step {step}");
        walker.look.motion.run_on(1.0 / 30.0);
        his.run_on(1.0 / 30.0);
    }
}
