use super::*;
use crate::{Cell, Random};
use indexmap::IndexMap;

/// Both walked from the first to the last, each key asked for, and how long each says it is.
fn hold_together(ours: &Lines<Cell, i64>, model: &IndexMap<Cell, i64>, among: i32) {
    assert_eq!(ours.len(), model.len());
    assert_eq!(ours.iter().len(), model.len());
    assert!(ours.iter().eq(model.iter()));
    for x in 0..among {
        let key = Cell::new(x, x % 3 - 1);
        assert_eq!(ours.get(&key), model.get(&key), "{key:?}");
    }
}

/// Keys come, change, go and come again, in lists that stay short, grow past where the table begins, and shrink: always
/// the same entries in the same order as in a map that moves every later line up when one goes.
#[test]
fn it_answers_as_a_list_that_closes_up_after_each_key_taken_out() {
    let mut draws = Random::new(7);
    for among in [3, 9, 20, 300] {
        let (mut ours, mut model) = (Lines::new(), IndexMap::new());
        for turn in 0..3000 {
            let x = draws.randi_range(0, i64::from(among) - 1) as i32;
            let key = Cell::new(x, x % 3 - 1);
            // More come than go for a while, then the other way round.
            let comes = draws.randi_range(0, 9) < if turn / 500 % 2 == 0 { 7 } else { 3 };
            if comes {
                assert_eq!(ours.insert(key, turn), model.insert(key, turn));
            } else {
                assert_eq!(ours.erase(&key), model.shift_remove(&key));
            }
            if turn % 50 == 0 {
                hold_together(&ours, &model, among);
                assert!(ours.iter_mut().eq(model.iter_mut()));
            }
        }
        ours.clear();
        model.clear();
        hold_together(&ours, &model, among);
        ours.insert(Cell::ZERO, 1);
        model.insert(Cell::ZERO, 1);
        hold_together(&ours, &model, among);
    }
}

#[test]
fn a_walk_says_how_many_are_still_to_come() {
    let mut lines: Lines<i64, ()> = Lines::new();
    (0..5).for_each(|key| {
        lines.insert(key, ());
    });
    lines.erase(&1);
    let mut walk = lines.iter();
    for left in [4, 3, 2, 1, 0] {
        assert_eq!(walk.len(), left);
        walk.next();
    }
}

/// One that is taken out and put in again without end, among many that stay, does not make the list longer and longer.
#[test]
fn the_empty_lines_go() {
    let mut lines: Lines<i64, ()> = Lines::new();
    for key in 0..100 {
        lines.insert(key, ());
    }
    for _ in 0..10_000 {
        lines.erase(&3);
        lines.insert(3, ());
    }
    assert!(lines.entries.len() <= 400, "{}", lines.entries.len());
    assert_eq!(lines.iter().last(), Some((&3, &())));
}

/// Texts that begin alike, and numbers and cells that lie in rows, are told apart by their place in the table: a search
/// that has to pass many others is as slow as a list.
#[test]
fn keys_that_are_alike_begin_at_places_of_their_own() {
    let begins = |places: Vec<usize>| {
        let mut taken = vec![0; 1024];
        places.into_iter().for_each(|place| taken[place] += 1);
        taken.into_iter().max().expect("there are places")
    };
    let cells = (0..256).map(|n| place_in(1024, &Cell::new(n % 16, n / 16)));
    assert!(begins(cells.collect()) <= 4);
    let steps = (0..256).map(|n: i64| place_in(1024, &(n * 4096)));
    assert!(begins(steps.collect()) <= 4);
    let names = (0..256).map(|n| place_in(1024, &format!("a_row_of_the_day_{n}")));
    assert!(begins(names.collect()) <= 6);
}
