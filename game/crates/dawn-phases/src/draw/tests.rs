use super::prepare_the_draw;
use crate::hand::{Day, ids, location};
use crate::{Given, Made};
use base::{Cell, CellRect, EventKind, Vec2};
use facts::LocationKind;
use ports::{FakeUnit, LocationId};
use rows::{DaySpec, PlacementView};

const PHASE: [fn(&Given<'_>, &mut Made); 1] = [prepare_the_draw];

fn escape() -> DaySpec {
    DaySpec::for_section(2, 200.0, "", rows::day_spec::DEFAULT_ESCAPE_BAG)
}

#[test]
fn the_units_draw_the_days_rows_that_come_again_and_again_but_not_the_roadblocks() {
    let mut day = Day::new(13);
    day.roadblock = Some("roadblock");
    day.after(&PHASE);
    let heard = day.makes.heard.borrow();
    let (rows, _) = heard.drawn.clone().expect("a draw was made");
    let recurring = day.rows.of_kind(EventKind::Recurring, 13, 0);
    assert!(!rows.is_empty() && !rows.contains(&"roadblock"));
    for row in recurring {
        let is_drawn = row.is_drawn_by_units(13, "roadblock");
        assert_eq!(rows.contains(&row.id()), is_drawn, "{}", row.id());
    }
}

#[test]
fn a_walk_with_a_bag_of_its_own_draws_what_its_bag_names() {
    let mut day = Day::new(14);
    day.spec = escape();
    day.after(&PHASE);
    let heard = day.makes.heard.borrow();
    let (mut rows, _) = heard.drawn.clone().expect("a draw was made");
    let mut named: Vec<&str> = day
        .spec
        .walk_bag_rows(&day.rows)
        .iter()
        .map(|(_, r)| r.id())
        .collect();
    rows.sort_unstable();
    named.sort_unstable();
    assert_eq!(rows, named);
}

#[test]
fn a_day_draws_while_she_walks_its_routes_held_to_their_street() {
    let day = Day::new(5);
    let made = day.after(&PHASE);
    assert!(made.events().placements().is_empty());
    let heard = day.makes.heard.borrow();
    let judge = &heard.judges[0];
    assert!(judge.keeps_routes_on_the_run && judge.passes_todays_bodies);
    assert!(!judge.takes_the_roomiest);
    assert_eq!(judge.she_starts_at, Some(day.map.stepping_out_position()));
}

#[test]
fn the_units_are_judged_among_everything_placed_before_them() {
    let day = Day::new(5);
    let made = day.lend(|given| {
        let mut made = Made::new(given);
        for tile in [Cell::new(40, 16), Cell::new(80, 16)] {
            made.add(day.plan("busker", day.middle_of(tile)));
        }
        prepare_the_draw(given, &mut made);
        made
    });
    assert_eq!(made.events().placements().len(), 2);
    assert_eq!(day.makes.heard.borrow().drawn.as_ref().expect("drawn").1, 2);
}

#[test]
fn a_walk_drawn_before_she_sets_off_is_drawn_whole_and_its_routes_uncut() {
    let mut day = Day::new(14);
    day.spec = escape();
    assert!(day.spec.draws_before_she_sets_off());
    let plan = day.plan("busker", day.middle_of(Cell::new(40, 16)));
    day.makes.fakes.dawn.units = vec![FakeUnit {
        ground: base::Rect::new(0.0, 0.0, 32.0, 32.0),
        work: 0,
        done: 0,
        plans: vec![(LocationId(0), plan)],
        is_drawn: false,
    }];
    day.book([location(
        None,
        LocationKind::Junction,
        PlacementView::OnTheRoute,
        CellRect::at(Cell::new(40, 16), Cell::new(1, 1)),
    )]);
    let made = day.after(&PHASE);
    assert_eq!(ids(&made), ["busker"]);
    assert_eq!(made.book().all().len(), 1);
    assert_eq!(
        made.notes()[0].text,
        "every unit drawn before she sets off: 1 units, 1 rows"
    );
    assert!(!day.makes.heard.borrow().judges[0].keeps_routes_on_the_run);
    let (_, _, _, draw) = made.into_parts();
    assert!(draw.undrawn_within(Vec2::ZERO, f64::INFINITY).is_empty());
}

#[test]
fn the_judge_and_the_draw_are_told_the_day_its_seed_its_routes_and_what_stands() {
    let mut day = Day::new(5);
    day.seed = 77;
    day.sacks = vec![Cell::new(3, 4)];
    day.standing = vec![day.plan("busker", day.middle_of(Cell::new(40, 16)))];
    day.after(&PHASE);
    let heard = day.makes.heard.borrow();
    let judge = &heard.judges[0];
    assert_eq!((judge.day, judge.seed, judge.standing), (5, 77, 1));
    assert!(judge.has_a_corridor);
    assert_eq!(judge.sack_piles, day.sacks);
    assert_eq!(heard.draw_ask, Some((5, 77, true)));
}

#[test]
fn the_rows_drawn_are_as_they_are_on_the_day() {
    let day = Day::new(14);
    let made = day.lend(super::rows_of);
    for row in &made {
        let whole = day.row(row.id()).for_day(14);
        assert_eq!(
            format!("{:?}", row.redraft()),
            format!("{:?}", whole.redraft()),
            "{}",
            row.id()
        );
    }
}
