use super::*;

fn sorted(keys: &[i64]) -> Vec<(i64, usize)> {
    let mut items: Vec<_> = keys.iter().copied().zip(0..).collect();
    sort_custom(&mut items, |p, q| p.0 < q.0);
    items
}

#[test]
fn a_list_of_any_length_comes_out_in_order_with_everything_in_it() {
    for len in 0..200 {
        let keys: Vec<i64> = (0..len).map(|at| at * 7919 % 101).collect();
        let items = sorted(&keys);
        assert!(items.is_sorted_by_key(|item| item.0), "{len}");
        let mut places: Vec<_> = items.iter().map(|item| item.1).collect();
        places.sort();
        assert!(places.into_iter().eq(0..len as usize), "{len}");
    }
}

/// Up to 16 entries only the insertion runs, which leaves ties as they were.
#[test]
fn ties_stay_in_a_short_list_and_move_in_a_long_one() {
    let places = |len| -> Vec<usize> {
        sorted(&vec![1; len])
            .into_iter()
            .map(|item| item.1)
            .collect()
    };
    assert!(places(16).into_iter().eq(0..16));
    assert!(!places(17).into_iter().eq(0..17));
}

/// A comparison that is no order gives a wrong order, and no stop.
#[test]
fn a_comparison_that_holds_for_everything_does_not_stop_it() {
    let mut items: Vec<usize> = (0..100).collect();
    sort_custom(&mut items, |_, _| true);
    items.sort();
    assert!(items.into_iter().eq(0..100));
}
