//! What shuts a street: its bodies, the ground it shuts, its pictures and the signal heads taken down.

use crate::tests::{city, drawn, laid_on, names, pictures, sized, written};
use crate::{StreetThings, roads_dug_up};
use base::{Color, Rect, Vec2, palette};
use facts::{CityMap, ClosureKind, RoadClosure, TrafficSignals};
use paint::{FakePictures, Layer, PictureNow, Shape};
use ports::{SolidShape, SolidThings};
use rows::{PictureSizes, street_filling};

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
    let shadows = |things: &StreetThings| {
        written(things, &signals, &table, PictureNow::default())
            .iter()
            .filter(|(_, one)| one.layer == Layer::Shadows)
            .count()
    };
    let without = shadows(&things);
    things.close_streets(map, std::slice::from_ref(&closure), &[], &[], &table);
    let seen = drawn(&things, &signals, &table, PictureNow::default());
    assert_eq!(
        seen.iter()
            .filter(|name| *name == "closures/park_sign")
            .count(),
        1
    );
    // Its posts and panels cast none.
    assert_eq!(shadows(&things), without);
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
    // Picture after picture, round the loop and on into the next, each in its place and in its loop's own tint.
    for (loops, tint) in [
        (crane_load::tank(), Color::WHITE),
        (crane_load::shadow(), palette::SHADOW),
    ] {
        let mut last = None;
        for step in 0..=count {
            let now = PictureNow {
                seconds: (step as f64 + 0.5) * rows::street_loop::SECONDS_A_PICTURE,
                ..PictureNow::default()
            };
            let shown: Vec<(i64, paint::Drawn)> = written(&things, &signals, &table, now)
                .into_iter()
                .filter_map(|(name, one)| {
                    let number = (0..count).find(|&number| loops.picture(number) == name)?;
                    Some((number, one))
                })
                .collect();
            assert_eq!(shown.len(), 1, "one picture of {} at a time", loops.page());
            let (number, one) = &shown[0];
            if let Some(last) = last {
                assert_eq!(*number, (last + 1) % count, "{}", loops.page());
            }
            last = Some(*number);
            assert!(laid_on(one).position.distance_to(middle - loops.middle()) < 0.01);
            assert_eq!(one.tint, tint);
        }
    }
}

/// A table that has the pictures of everything that fills a whole street, and these.
fn with_the_fillings(more: &[(&str, Vec2)]) -> FakePictures {
    let mut all = names();
    let mut fillings = vec![street_filling::crane()];
    for runs_up in [false, true] {
        fillings.push(street_filling::roadworks(runs_up));
        fillings.push(street_filling::barrier(runs_up, false));
        fillings.push(street_filling::barrier(runs_up, true));
    }
    for filling in fillings {
        all.push(filling.picture());
        all.push(filling.shadow());
    }
    sized(pictures(&all), more)
}

/// A street that runs up the screen, or one that runs across it.
fn a_street(map: &CityMap, runs_up: bool) -> facts::Segment {
    *map.street_segments()
        .iter()
        .find(|street| street.is_horizontal() != runs_up)
        .expect("streets run both ways")
}

/// The day with this one closure, its roadworks dug up.
fn a_day_shut(map: &CityMap, closure: &RoadClosure, table: &FakePictures) -> StreetThings {
    let signals = TrafficSignals::new(map);
    let mut things = StreetThings::new(map, &signals, &PictureSizes::default(), table);
    let closures = std::slice::from_ref(closure);
    let dug_up = roads_dug_up(map, closures, &ports::FakeFronts::default());
    things.close_streets(map, closures, &dug_up, &[], table);
    things
}

const CAUSES: [(ClosureKind, &str, &str); 3] = [
    (
        ClosureKind::FallenTree,
        "closures/fallen_tree",
        "closures/fallen_tree_vertical",
    ),
    (
        ClosureKind::Crash,
        "closures/crashed_car",
        "closures/crashed_car_vertical",
    ),
    (
        ClosureKind::Rubble,
        "closures/rubble",
        "closures/rubble_vertical",
    ),
];

#[test]
fn what_closed_a_street_lies_across_it_and_is_centered_on_it_whichever_way_it_runs() {
    let draft = city(&[]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let mut lies = Vec::new();
    for (kind, across, down) in CAUSES {
        let table = with_the_fillings(&[
            (across, Vec2::new(60.0, 20.0)),
            (down, Vec2::new(20.0, 60.0)),
        ]);
        for runs_up in [false, true] {
            let closure = RoadClosure::of_a_street(kind, a_street(map, runs_up));
            let things = a_day_shut(map, &closure, &table);
            let seen = written(&things, &signals, &table, PictureNow::default());
            let at = closure.cause_center(map);
            let of = |name: &str| {
                seen.iter()
                    .filter(|(of, _)| of == name)
                    .map(|(_, one)| laid_on(one))
                    .collect::<Vec<_>>()
            };
            let ovals = of("shadows/oval").len();
            let bands = seen
                .iter()
                .filter(|(_, one)| matches!(one.what, Shape::Outline(_)))
                .count();
            if closure.barrier_runs_across() {
                // Across the screen it stands on the street's middle, with one oval under it.
                assert_eq!(of(down), []);
                assert_eq!(
                    of(across),
                    [Rect::at(at - Vec2::new(30.0, 20.0), Vec2::new(60.0, 20.0))]
                );
                assert_eq!((ovals, bands), (1, 0), "{across}");
            } else {
                // Down the screen it lies along as much road as it spans across, half above the middle and half
                // below, on a band of shadow.
                assert_eq!(of(across), []);
                assert_eq!(
                    of(down),
                    [Rect::at(
                        at + Vec2::new(-10.0, -30.0),
                        Vec2::new(20.0, 60.0)
                    )]
                );
                assert_eq!((ovals, bands), (0, 1), "{down}");
            }
            lies.push(closure.barrier_runs_across());
        }
    }
    assert!(lies.contains(&true) && lies.contains(&false));
}

#[test]
fn a_cordon_leaves_nothing_in_the_road() {
    let draft = city(&[]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let mut all = Vec::new();
    for (_, across, down) in CAUSES {
        all.extend([
            (across, Vec2::new(60.0, 20.0)),
            (down, Vec2::new(20.0, 60.0)),
        ]);
    }
    let table = with_the_fillings(&all);
    for street in map.street_segments() {
        let closure = RoadClosure::of_a_street(ClosureKind::Cordon, street);
        let things = a_day_shut(map, &closure, &table);
        let seen = written(&things, &signals, &table, PictureNow::default());
        assert!(
            seen.iter()
                .any(|(name, _)| name.contains("street-fillings/barrier")),
            "it has its barriers"
        );
        assert!(seen.iter().all(|(name, one)| {
            !CAUSES
                .iter()
                .any(|(_, across, down)| name == across || name == down)
                && name != "shadows/oval"
                && !matches!(one.what, Shape::Outline(_))
        }));
    }
}

#[test]
fn what_fills_a_whole_street_is_one_picture_in_pieces_at_their_feet_with_one_shadow() {
    let draft = city(&[]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let table = with_the_fillings(&[]);
    for (kind, runs_up) in [
        (ClosureKind::Crash, false),
        (ClosureKind::Crash, true),
        (ClosureKind::Roadworks, false),
        (ClosureKind::Roadworks, true),
        // The crane stands on a street running across alone.
        (ClosureKind::Crane, false),
    ] {
        let closure = RoadClosure::of_a_street(kind, a_street(map, runs_up));
        let things = a_day_shut(map, &closure, &table);
        let mouths = closure.mouth_centers(map);
        let across = closure.barrier_runs_across();
        let mut fillings = vec![
            (street_filling::barrier(across, true), mouths[0]),
            (street_filling::barrier(across, false), mouths[1]),
        ];
        match kind {
            ClosureKind::Crane => {
                fillings.push((street_filling::crane(), closure.cause_center(map)));
            }
            ClosureKind::Roadworks => {
                let dug = roads_dug_up(
                    map,
                    std::slice::from_ref(&closure),
                    &ports::FakeFronts::default(),
                );
                fillings.push((dug[0].filling(), dug[0].middle()));
            }
            _ => {}
        }
        let seen = written(&things, &signals, &table, PictureNow::default());
        for (filling, middle) in fillings {
            let corner = middle - filling.middle();
            let mut feet = Vec::new();
            let mut parts = 0;
            for (_, one) in seen.iter().filter(|(name, _)| *name == filling.picture()) {
                let from = match one.what {
                    Shape::Part { part, on, .. } => {
                        assert_eq!(on.size, part.size);
                        on.position - part.position
                    }
                    _ => laid_on(one).position,
                };
                assert!(from.distance_to(corner) < 0.01, "{}", filling.picture());
                assert_eq!(one.layer, Layer::Entities);
                feet.push(one.feet);
                parts += 1;
            }
            let pieces = filling.pieces();
            assert_eq!(
                parts,
                pieces
                    .iter()
                    .map(|piece| piece.parts().len())
                    .sum::<usize>(),
                "{}",
                filling.picture()
            );
            // Each piece stands at its own feet, so that she is before some and behind the others.
            for piece in pieces {
                let at = Vec2::new(middle.x(), middle.y() + piece.foot()).y();
                assert!(
                    feet.iter().any(|&one| (one - at).abs() < 0.01),
                    "{} has no piece at {at}",
                    filling.picture()
                );
            }
            let shadows: Vec<Rect> = seen
                .iter()
                .filter(|(name, _)| *name == filling.shadow())
                .map(|(_, one)| laid_on(one))
                .collect();
            assert_eq!(shadows.len(), 1, "{}", filling.shadow());
            let shadow_corner = middle - filling.middle_of_the_shadow();
            assert!(shadows[0].position.distance_to(shadow_corner) < 0.01);
        }
    }
}
