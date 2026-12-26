use super::*;

/// The engine's own first numbers for the seed 4243, from the old game.
#[test]
fn a_seed_gives_the_engines_row() {
    let mut random = Random::new(4243);
    assert_eq!(random.randi(), FIRST);
    assert_eq!(random.seed(), 4243);
}

const FIRST: i64 = 1_671_785_351;

#[test]
fn a_range_of_one_number_takes_nothing_from_the_row() {
    let mut random = Random::new(7);
    let before = random.state();
    assert_eq!(random.randi_range(3, 3), 3);
    assert_eq!(random.state(), before);
}

#[test]
fn both_ends_come_up_and_nothing_past_them() {
    let mut random = Random::new(1);
    let mut met = [0; 3];
    for _ in 0..300 {
        met[(random.randi_range(1, -1) + 1) as usize] += 1;
    }
    assert!(met.iter().all(|times| *times > 60), "{met:?}");
}

#[test]
fn a_float_takes_two_numbers_and_a_copy_goes_on_from_there() {
    let mut random = Random::new(1);
    let mut other = random.clone();
    let drawn = random.randf_range(2.0, 5.0);
    assert!((2.0..=5.0).contains(&drawn));
    other.randi();
    other.randi();
    assert_eq!(random, other);
}
