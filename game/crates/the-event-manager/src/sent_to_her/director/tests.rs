//! How a thing goes out once its way is found.

use super::*;
use crate::sent_to_her::testing::{Street, at};
use base::Cell;

#[test]
fn a_run_that_was_cut_short_is_told_to_hold_still_the_longer() {
    let mut street = Street::new();
    let row = street.row("cat_dash");
    let way = vec![at(Cell::new(10, 1)), at(Cell::new(10, 4))];
    let sited = Sited {
        path: way.clone(),
        holds_longer: 0.5,
        crosses_at: Some(at(Cell::new(10, 2))),
    };
    let mut director = Director::default();
    director.send(&row, sited, &mut street.around());
    let [(id, spawned)] = &street.events.spawned[..] else {
        panic!("it came");
    };
    assert_eq!(spawned.route, way);
    let [(to, EventWord::HoldStill(longer))] = &street.events.told[..] else {
        panic!("one word: {:?}", street.events.told);
    };
    assert_eq!((to, *longer), (id, 0.5));
    let log = street.log();
    assert!(log.iter().any(|line| line.contains("crosses")), "{log:?}");
}
