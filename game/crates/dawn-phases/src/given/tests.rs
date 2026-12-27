use crate::hand::Day;
use base::{EventKind, Vec2};
use std::rc::Rc;

fn told(rows: &[Rc<rows::EventDef>]) -> String {
    rows.iter()
        .map(|row| format!("{:?}", row.redraft()))
        .collect()
}

#[test]
fn the_rows_and_a_named_row_come_as_the_heat_makes_them() {
    let cold = Day::new(14);
    let mut hot = Day::new(14);
    hot.heat = 8;
    let of = |day: &Day| day.lend(|given| told(&given.catalogue_rows(EventKind::Recurring)));
    assert_ne!(
        of(&cold),
        of(&hot),
        "a late day's patrols harden as the heat rises"
    );
    assert_eq!(
        of(&hot),
        told(&hot.rows.of_kind(EventKind::Recurring, 14, 8))
    );
    let patrol = |day: &Day| {
        day.lend(|given| {
            let row = given.heated("police_patrol").expect("a row");
            format!("{:?}", row.redraft())
        })
    };
    assert_ne!(patrol(&cold), patrol(&hot));
    assert!(hot.lend(|given| given.heated("no_such_row")).is_none());
}

#[test]
fn she_is_put_down_at_her_door_on_a_day_and_where_the_walk_sets_off_otherwise() {
    let mut day = Day::new(5);
    day.walk = crate::hand::walk_along(&day.map, &day.today, &[], Vec2::new(500.0, 600.0));
    assert_eq!(
        day.lend(|given| given.she_starts_at()),
        day.map.stepping_out_position()
    );
    day.spec = rows::DaySpec::for_section(2, 200.0, "", rows::day_spec::DEFAULT_ESCAPE_BAG);
    assert_eq!(
        day.lend(|given| given.she_starts_at()),
        Vec2::new(500.0, 600.0)
    );
}

#[test]
fn each_phase_draws_from_a_stream_of_its_own_that_the_seed_decides() {
    let mut day = Day::new(5);
    let first = |day: &Day, salt| day.lend(|given| given.stream(salt).randf());
    assert_eq!(first(&day, 1), first(&day, 1));
    assert_ne!(first(&day, 1), first(&day, 3));
    let before = first(&day, 1);
    day.seed += 1;
    assert_ne!(first(&day, 1), before);
}
