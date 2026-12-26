//! Replaces `tests/test_seeded_order.gd`.

use super::*;

fn names(city: i64) -> Vec<String> {
    (0..40)
        .flat_map(|street| [0, 1].map(|side| format!("a_kind:{city}:(3, {street}, 1):{side}")))
        .collect()
}

/// By the raw hash the two sides of a street follow each other in every city, and a few sides always come first.
#[test]
fn every_side_comes_first_somewhere_and_no_street_stays_together() {
    let mut first = [0; 80];
    let mut together = 0;
    for city in 0..800 {
        let order = of(&names(505_050 + 13 * city));
        first[order[0]] += 1;
        together += order
            .windows(2)
            .filter(|two| two[0] / 2 == two[1] / 2)
            .count();
    }
    assert!(
        first.iter().all(|times| (1..30).contains(times)),
        "{first:?}"
    );
    assert!(together < 3 * 800, "{together}");
}

#[test]
fn a_name_left_out_moves_no_other() {
    let mut names = names(4242);
    let order = of(&names);
    let gone = order[0];
    names.remove(gone);
    let without = of(&names)
        .into_iter()
        .map(|at| if at < gone { at } else { at + 1 });
    assert!(without.eq(order[1..].iter().copied()));
}
