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
