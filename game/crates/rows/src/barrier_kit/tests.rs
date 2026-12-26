//! Carried over from `tests/test_barrier_kit.gd`: what its pictures owe as data. What it reads off their pixels (where
//! a man's boots are, which way a sign faces, that a boom that is down leaves no gap) waits for a part that reads
//! pictures.

use super::*;
use crate::test_art;
use base::tuning;

fn every_picture() -> Vec<Picture> {
    [
        event_def::Look::Roadblock,
        event_def::Look::CheckpointHut,
        event_def::Look::CheckpointGate,
    ]
    .into_iter()
    .flat_map(drawn_as)
    .collect()
}

#[test]
fn every_picture_and_its_shadow_is_there_and_holds_its_ground() {
    let every = every_picture();
    assert!(!every.is_empty());
    for its in every {
        assert!(
            test_art::lies_on(its.middle(), &its.picture()),
            "{}",
            its.picture()
        );
        assert!(
            test_art::lies_on(its.middle_of_the_shadow(), &its.shadow()),
            "{}",
            its.shadow()
        );
    }
}

#[test]
fn each_piece_has_a_picture_of_the_polices_and_another_of_the_armys() {
    for of_it in [
        Piece::Sidewalk,
        Piece::SidewalkBeyond,
        Piece::Road,
        Piece::Alley,
        Piece::RoadOpen,
    ] {
        for runs_up in [false, true] {
            assert_ne!(
                piece(Force::Police, of_it, runs_up).picture(),
                piece(Force::Army, of_it, runs_up).picture()
            );
        }
    }
}

/// "only the barrier doesn't actually reach the full width/height is that intentional?"
#[test]
fn a_piece_reaches_over_its_part_of_the_street() {
    for of_it in [
        Piece::Sidewalk,
        Piece::SidewalkBeyond,
        Piece::Road,
        Piece::RoadOpen,
    ] {
        for runs_up in [false, true] {
            let road = matches!(of_it, Piece::Road | Piece::RoadOpen);
            let length = match (road, runs_up) {
                (true, true) => tuning::ROAD_PX_UP,
                (true, false) => tuning::ROAD_PX_ACROSS,
                (false, true) => tuning::SIDEWALK_PX_UP,
                (false, false) => tuning::SIDEWALK_PX_ACROSS,
            } as f64;
            for force in [Force::Police, Force::Army] {
                let its = piece(force, of_it, runs_up);
                let size = test_art::size(&its.picture());
                let (before, whole) = if runs_up {
                    (its.middle().x(), size.x())
                } else {
                    (its.middle().y(), size.y())
                };
                assert!(
                    before >= length * 0.5 && whole - before >= length * 0.5,
                    "{} covers {length} px of the street",
                    its.picture()
                );
            }
        }
    }
}

#[test]
fn the_polices_roadblocks_become_the_armys_once_and_for_good() {
    let changes = (2..=tuning::RUN_LENGTH_DAYS + 1)
        .filter(|&day| force_on(day) != force_on(day - 1))
        .count();
    assert_eq!(force_on(1), Force::Police);
    assert_eq!(force_on(tuning::RUN_LENGTH_DAYS + 1), Force::Army);
    assert_eq!(changes, 1);
}

#[test]
fn a_boom_with_no_power_has_its_lamps_out_and_the_same_shadow() {
    for runs_up in [false, true] {
        for step in 0..boom_steps() {
            let lit = boom(runs_up, step, true);
            let dark = boom(runs_up, step, false);
            assert_ne!(lit.picture(), dark.picture());
            assert_eq!(lit.shadow(), dark.shadow());
            assert!(test_art::exists(&dark.picture()), "{}", dark.picture());
        }
    }
}
