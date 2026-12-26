use super::*;

/// One draw for every place but the first, and all that was there is still there.
#[test]
fn a_shuffle_draws_once_a_place_from_the_last_down() {
    let (mut draws, mut beside) = (Random::new(7), Random::new(7));
    let mut items = [0, 1, 2, 3, 4];
    shuffle(&mut items, &mut draws);
    let mut expected = vec![0, 1, 2, 3, 4];
    for last in [4, 3, 2, 1] {
        expected.swap(last, beside.randi_range(0, last as i64) as usize);
    }
    assert_eq!(items.to_vec(), expected);
    assert_eq!(draws.state(), beside.state());
    shuffle::<i32>(&mut [], &mut draws);
    shuffle(&mut [1], &mut draws);
    assert_eq!(draws.state(), beside.state(), "nothing to draw for");
}
