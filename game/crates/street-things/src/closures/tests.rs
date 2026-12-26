//! What shuts a street: its bodies, the ground it shuts, its pictures and the signal heads taken down.

use crate::tests::{city, drawn, names, pictures};
use crate::{StreetThings, roads_dug_up};
use base::{Rect, Vec2};
use facts::{ClosureKind, RoadClosure, TrafficSignals};
use paint::PictureNow;
use ports::{SolidShape, SolidThings};
use rows::PictureSizes;

#[test]
fn a_shut_street_has_a_line_of_barrier_at_each_mouth() {
    for runs_across in [false, true] {
        shut_and_open(runs_across);
    }
}

fn shut_and_open(across_the_screen: bool) {
    let draft = city(&[]);
    let map = draft.laid();
    let street = map
        .street_segments()
        .into_iter()
        .find(|street| street.is_horizontal() != across_the_screen)
        .expect("streets run both ways");
    let closure = RoadClosure::of_a_street(ClosureKind::Crash, street);
    let signals = TrafficSignals::new(map);
    let table = pictures(&names());
    let mut things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    things.close_streets(map, std::slice::from_ref(&closure), &[], &[], &table);
    let width = closure.barrier_width(map);
    let size = if closure.barrier_runs_across() {
        Vec2::new(width, 24.0)
    } else {
        Vec2::new(24.0, width)
    };
    let mouths = closure.mouth_centers(map);
    assert_eq!(things.ground_shut_off().len(), mouths.len());
    for (shut, &at) in things.ground_shut_off().iter().zip(&mouths) {
        assert_eq!(*shut, Rect::at(at - size * 0.5, size));
    }
    let mut solid = Vec::new();
    things.solid_within(Rect::new(-1e5, -1e5, 2e5, 2e5), &mut solid);
    assert_eq!(solid.len(), mouths.len());
    assert!(
        solid
            .iter()
            .all(|one| one.shape == SolidShape::Rectangle(size * 0.5))
    );
    let seen = drawn(&things, &signals, &table, PictureNow::default());
    assert!(
        seen.iter()
            .any(|name| name.starts_with("closures/crashed_car"))
    );
    // A day with nothing shut takes all of it down again.
    things.close_streets(map, &[], &[], &[], &table);
    assert!(things.ground_shut_off().is_empty());
    solid.clear();
    things.solid_within(Rect::new(-1e5, -1e5, 2e5, 2e5), &mut solid);
    assert!(solid.is_empty());
}

#[test]
fn the_region_walls_heads_are_taken_down_for_the_day_and_no_longer() {
    let draft = city(&[]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let table = pictures(&names());
    let mut things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    let heads = |things: &StreetThings| {
        drawn(things, &signals, &table, PictureNow::default())
            .iter()
            .filter(|name| name.contains("street-fixtures/signal_"))
            .count()
    };
    let all = heads(&things);
    let down = signals.heads()[0].place();
    things.close_streets(map, &[], &[], &[down], &table);
    assert_eq!(heads(&things), all - 1);
    things.close_streets(map, &[], &[], &[], &table);
    assert_eq!(heads(&things), all);
}

#[test]
fn only_roadworks_are_dug_up() {
    let draft = city(&[]);
    let map = draft.laid();
    let street = map.street_segments()[0];
    let fronts = ports::FakeFronts::default();
    let crash = RoadClosure::of_a_street(ClosureKind::Crash, street);
    assert!(roads_dug_up(map, &[crash], &fronts).is_empty());
}

#[test]
fn a_fence_shorter_than_one_panel_still_carries_the_sign() {
    let draft = city(&[]);
    let map = draft.laid();
    // A way into a park that runs down the screen, 30 px of it: one panel.
    let closure = RoadClosure::of_a_park(facts::ParkFence {
        anchor: base::Cell::ZERO,
        area: base::CellRect::new(0, 0, 4, 4),
        strip: base::CellRect::new(0, 0, 1, 1),
        outward: base::Cell::LEFT,
        from_along: 100.0,
        to_along: 130.0,
        joined_start: true,
        joined_end: true,
    });
    let mut all = names();
    for name in [
        "closures/park_post",
        "closures/park_rail_along",
        "closures/park_sign",
        "closures/barrier_across",
    ] {
        all.push(name.to_string());
    }
    let signals = TrafficSignals::new(map);
    let table = pictures(&all);
    let mut things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    things.close_streets(map, std::slice::from_ref(&closure), &[], &[], &table);
    let seen = drawn(&things, &signals, &table, PictureNow::default());
    assert_eq!(
        seen.iter()
            .filter(|name| *name == "closures/park_sign")
            .count(),
        1
    );
}

#[test]
fn a_cranes_load_begins_where_its_street_lies_and_turns_with_the_scenerys_clock() {
    use rows::crane_load;
    let draft = city(&[]);
    let map = draft.laid();
    let street = map
        .street_segments()
        .into_iter()
        .find(|street| street.is_horizontal())
        .expect("streets run across");
    let closure = RoadClosure::of_a_street(ClosureKind::Crane, street);
    let tank = crane_load::tank();
    let count = (crane_load::lasts() / rows::street_loop::SECONDS_A_PICTURE).round() as i64;
    let mut all = names();
    for loops in [crane_load::tank(), crane_load::shadow()] {
        all.extend((0..count).map(|number| loops.picture(number)));
    }
    let signals = TrafficSignals::new(map);
    let table = pictures(&all);
    let mut things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    things.close_streets(map, std::slice::from_ref(&closure), &[], &[], &table);
    let middle = closure.cause_center(map);
    for seconds in [0.0, 1.3, crane_load::lasts()] {
        let now = PictureNow {
            seconds,
            ..PictureNow::default()
        };
        // The sum of the middle's two parts, in px, is the second of the loop it starts at.
        let begins = base::floats::fposmod(middle.x() + middle.y(), crane_load::lasts());
        let now_in_the_loop = base::floats::fposmod(begins + seconds, crane_load::lasts());
        let shown = tank.picture(tank.number_at(now_in_the_loop));
        let seen = drawn(&things, &signals, &table, now);
        assert!(seen.contains(&shown), "{shown} at second {seconds}");
    }
}
