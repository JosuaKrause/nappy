use super::draws_between;
use base::Random;

#[test]
fn it_counts_the_draws_since_the_seed() {
    for seed in [0, 1, 4242, -7] {
        let fresh = Random::new(seed).state();
        let mut row = Random::new(seed);
        for drawn in 0..1000 {
            assert_eq!(draws_between(fresh, row.state()), drawn, "seed {seed}");
            // A generator that was set back stands nearly a whole round further.
            assert_eq!(draws_between(row.state(), fresh), drawn.wrapping_neg());
            row.randi();
        }
    }
}

#[test]
fn a_float_takes_two_and_a_range_of_one_number_none() {
    let mut row = Random::new(4242);
    let before = row.state();
    row.randf();
    row.randi_range(3, 3);
    assert_eq!(draws_between(before, row.state()), 2);
}
