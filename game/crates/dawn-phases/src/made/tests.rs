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

fn ruled(day: &Day) -> Vec<crate::hand::Ruled> {
    day.lend(|given| {
        Made::new(given).rules(given);
    });
    day.makes.heard.borrow().ruled.clone()
}

/// The judge of her lines alone first, which judges nothing drawn, then the day's own rules.
#[test]
fn a_days_rules_are_asked_with_its_routes_its_doors_and_its_fires() {
    let mut day = Day::new(5);
    day.doors = vec![base::Vec2::new(1.0, 2.0)];
    let lines = crate::hand::Ruled {
        has_a_corridor: true,
        doors: day.doors.clone(),
        notices_one_at_a_time: false,
        keeps_her_walk_open: false,
        keeps_the_main_road_open: true,
        has_the_fires: false,
        judges_what_is_drawn: false,
    };
    let the_days = crate::hand::Ruled {
        has_the_fires: true,
        judges_what_is_drawn: true,
        ..lines.clone()
    };
    assert_eq!(ruled(&day), [lines, the_days]);
    assert_eq!(day.makes.heard.borrow().from_her_door, [true]);
}

#[test]
fn the_escapes_rules_keep_her_walk_open_give_one_notice_at_a_time_and_may_seal_the_main_road() {
    let mut day = Day::new(14);
    day.spec = rows::DaySpec::for_section(2, 200.0, "", rows::day_spec::DEFAULT_ESCAPE_BAG);
    let found = ruled(&day);
    let the_days = found.last().expect("rules");
    assert!(the_days.notices_one_at_a_time && the_days.keeps_her_walk_open);
    assert_eq!(
        the_days.keeps_the_main_road_open,
        !day.spec.seals_off_the_main_road()
    );
    assert!(
        day.spec.seals_off_the_main_road(),
        "the escape's walk has no main road"
    );
    assert_eq!(day.makes.heard.borrow().from_her_door, [false]);
}

/// The ground for rows and the rule off the routes are both made with the day's routes, and the rule is told the
/// street her door opens onto: without either, a row is drawn onto a route or beside her door.
#[test]
fn the_ground_and_the_rule_off_the_routes_are_made_with_the_routes_and_her_street() {
    let day = Day::new(5);
    day.lend(|given| {
        Made::new(given);
    });
    let heard = day.makes.heard.borrow();
    assert_eq!(heard.told.ground_has_a_corridor, [true]);
    let street = crate::hand::her_street().tile_rect();
    assert_eq!(heard.told.off_the_routes, [(true, street)]);
}

/// A scar and a spoiler are asked for her line among the plans placed and what stands for the day besides.
#[test]
fn her_line_is_asked_among_what_is_placed_and_what_stands() {
    let mut day = Day::new(5);
    day.standing = vec![day.plan("roadblock", day.middle_of(Cell::new(80, 16)))];
    day.lend(|given| {
        let mut made = Made::new(given);
        made.add(day.plan("homeless_yeller", day.middle_of(Cell::new(100, 16))));
        let scar = day.plan("busker", day.middle_of(Cell::new(40, 16)));
        assert!(made.keeps_the_routes(given, &scar));
    });
    let heard = day.makes.heard.borrow();
    assert_eq!(heard.told.lines_among, [["homeless_yeller", "roadblock"]]);
}

/// Where the walk is kept open, the rules are told what stands for the day, so that no draw shuts the way past it.
#[test]
fn rules_that_keep_her_walk_open_are_told_what_stands() {
    let mut day = Day::new(2);
    // The escape keeps its walk open.
    day.spec = rows::DaySpec::for_section(2, 200.0, "", rows::day_spec::DEFAULT_ESCAPE_BAG);
    assert!(day.spec.keeps_her_walk_open());
    day.standing = vec![day.plan("roadblock", day.middle_of(Cell::new(80, 16)))];
    day.lend(|given| {
        Made::new(given).rules(given);
    });
    let heard = day.makes.heard.borrow();
    assert_eq!(
        heard.told.walk_stands.last(),
        Some(&vec!["roadblock".to_owned()])
    );
}
