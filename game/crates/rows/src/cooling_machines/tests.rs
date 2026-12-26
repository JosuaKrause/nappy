//! The shares a house deals its cooling machines by, carried over from `tests/test_cooling_machines.gd`: a roll
//! always has an answer, every cage and kind is dealt, and the two cages the player likes most stand on more
//! houses than any other (inbox #2631 in grassy-walrus).

use std::collections::BTreeMap;

use super::*;
use crate::city_kit::Cage;

const ROLLS: u32 = 1000;

#[test]
fn the_two_liked_cages_are_the_common_ones() {
    let mut houses: BTreeMap<Cage, u32> = BTreeMap::new();
    for number in 0..=ROLLS {
        *houses
            .entry(cage(f64::from(number) / f64::from(ROLLS)))
            .or_default() += 1;
    }
    assert_eq!(houses.len(), 3, "every cage is some house's");
    for liked in [Cage::Box, Cage::Mesh] {
        assert!(
            houses[&liked] > houses[&Cage::Belly],
            "{liked:?} stands on more houses than the bellied bars"
        );
    }
}

#[test]
fn most_columns_are_cooled_through_their_windows() {
    let mut columns: BTreeMap<Kind, u32> = BTreeMap::new();
    for number in 0..=ROLLS {
        *columns
            .entry(kind(f64::from(number) / f64::from(ROLLS)))
            .or_default() += 1;
    }
    assert_eq!(columns.len(), 2, "both kinds of machine are dealt");
    assert!(
        columns[&Kind::InTheWindow] > columns[&Kind::ThroughTheWall],
        "a machine through the wall is the rarer one"
    );
}
