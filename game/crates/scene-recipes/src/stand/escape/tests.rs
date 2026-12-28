//! What of the escape's ways is refused. The city a recipe builds has both, so the ways are made up.

use super::*;
use base::CityExit;

#[test]
fn a_way_that_cannot_be_walked_refuses_the_scene() {
    let way = |exit, is_whole| Chain {
        exit,
        stops: 1,
        cells: OrderedSet::new(),
        nodes: Vec::new(),
        is_whole,
    };
    let said = |second| {
        let mut errors = Vec::new();
        refuse_broken(
            &[way(CityExit::Tunnel, true), way(CityExit::Bridge, second)],
            &mut errors,
        );
        errors
    };
    assert!(said(true).is_empty());
    assert_eq!(
        said(false),
        ["escape route construction could not complete its ordinary chains"]
    );
}
