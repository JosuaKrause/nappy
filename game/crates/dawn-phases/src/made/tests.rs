use super::Made;
use crate::hand::{Day, OTHER_PARK, PARK, THIRD_PARK};
use base::{Cell, Rect};
use facts::WorldMap;

fn ground(day: &Day, block: Cell) -> Rect {
    day.now().tile_rect_to_world(day.map.calm_area_rect(block))
}

/// The calm ground the day's rules are told to leave alone, `kept` set aside as the day's clean area.
fn left_alone(day: &Day, kept: Option<Cell>) -> Vec<Rect> {
    day.lend(|given| {
        let mut made = Made::new(given);
        if let Some(block) = kept {
            made.keep_clean(block);
        }
        made.rules(given);
    });
    let heard = day.makes.heard.borrow();
    heard.left_alone.last().expect("rules were made").clone()
}

#[test]
fn nothing_may_reach_a_park_she_has_not_used() {
    let mut day = Day::new(5);
    day.used = vec![PARK];
    assert_eq!(
        left_alone(&day, None),
        [ground(&day, OTHER_PARK), ground(&day, THIRD_PARK)]
    );
}

#[test]
fn the_park_kept_clean_is_left_alone_though_she_used_it() {
    let mut day = Day::new(5);
    day.used = vec![PARK, OTHER_PARK, THIRD_PARK];
    assert!(left_alone(&day, None).is_empty());
    assert_eq!(
        left_alone(&day, Some(OTHER_PARK)),
        [ground(&day, OTHER_PARK)]
    );
}

#[test]
fn ground_kept_quiet_is_told_to_every_rule_made_after() {
    let day = Day::new(1);
    let quiet = Rect::new(10.0, 20.0, 30.0, 40.0);
    day.lend(|given| {
        let mut made = Made::new(given);
        made.rules(given);
        assert!(day.makes.heard.borrow().quiet.is_empty());
        made.keep_quiet(vec![quiet]);
        made.rules(given);
        made.rules(given);
    });
    assert_eq!(day.makes.heard.borrow().quiet, [vec![quiet], vec![quiet]]);
}
