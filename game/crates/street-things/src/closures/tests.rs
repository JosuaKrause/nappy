//! What shuts a street: its bodies, the ground it shuts, its pictures and the signal heads taken down.

use crate::tests::{
    city, drawn, kept_to_each_side, laid_on, left_out_just_beyond, names, pictures, reach_of,
    sized, written,
};
use crate::{StreetThings, roads_dug_up};
use base::{Cell, CellRect, Color, GroundShape, Rect, Vec2, palette};
use facts::{CityMap, ClosureKind, RoadClosure, TrafficSignals};
use paint::{FakePictures, Layer, PictureId, PictureNow, Pictures, Region, Shadow, Shape, Shine};
use ports::{SolidOf, SolidShape, SolidThings};
use rows::city_kit::drawn_art;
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
    assert!(solid.iter().all(|one| one.of == SolidOf::StreetThing));
    // A day with nothing shut takes all of it down again.
    things.close_streets(map, &[], &[], &[], &table);
    assert!(things.ground_shut_off().is_empty());
    let seen = drawn(&things, &signals, &table, PictureNow::default());
    assert!(!seen.iter().any(|name| name.starts_with("closures/")));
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

/// Carried over from `tests/test_closure_marker.gd`, which read each cause's size off the baked table: a picture no
/// page holds has none, and is not drawn.
#[test]
fn each_causes_picture_is_on_a_page() {
    let listed = drawn_art::on_the_pages();
    for (_, across, down) in CAUSES {
        assert!(listed.contains_key(across), "{across} is on no page");
        assert!(listed.contains_key(down), "{down} is on no page");
    }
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

/// How many pictures a round of one of the crane's loops has.
fn a_round() -> i64 {
    (rows::crane_load::lasts() / rows::street_loop::SECONDS_A_PICTURE).round() as i64
}

/// Every picture the crane's two loops ask for.
fn crane_frames() -> Vec<String> {
    [rows::crane_load::tank(), rows::crane_load::shadow()]
        .iter()
        .flat_map(|turns| (0..a_round()).map(|number| turns.picture(number)))
        .collect()
}

/// The fillings' pictures with the crane's loops, each frame as wide and high as its number says, so that every picture
/// of a round covers more than the one before.
fn with_the_crane(more: &[(&str, Vec2)]) -> FakePictures {
    let mut table = with_the_fillings(more);
    for (number, name) in crane_frames().into_iter().enumerate() {
        let size = Vec2::new(10.0 + number as f64, 20.0 + number as f64);
        table.0.push((name, size));
    }
    table
}

fn a_crane_day(map: &CityMap, table: &FakePictures) -> (RoadClosure, StreetThings) {
    let closure = RoadClosure::of_a_street(ClosureKind::Crane, a_street(map, false));
    let things = a_day_shut(map, &closure, table);
    (closure, things)
}

#[test]
fn the_tank_sorts_with_the_cranes_near_foot_and_its_shade_lies_on_the_street() {
    let draft = city(&[]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let table = with_the_crane(&[]);
    let (closure, things) = a_crane_day(map, &table);
    let middle = closure.cause_center(map);
    let crane = street_filling::crane();
    let seen = written(&things, &signals, &table, PictureNow::default());
    let of = |name: &str| {
        &seen
            .iter()
            .find(|(of, _)| of == name)
            .expect("it is written")
            .1
    };
    // Whoever stands between the two feet of the crane is before the tank as they are before its far leg alone.
    let near = seen
        .iter()
        .filter(|(name, _)| *name == crane.picture())
        .map(|(_, one)| one.feet)
        .fold(f64::MIN, f64::max);
    assert!(near > middle.y());
    let tank = of(&rows::crane_load::tank().picture(tank_number(middle, 0.0)));
    assert_eq!((tank.layer, tank.feet), (Layer::Entities, near));
    let shade = of(&rows::crane_load::shadow().picture(shade_number(middle, 0.0)));
    assert_eq!((shade.layer, shade.feet), (Layer::Shadows, middle.y()));
}

/// Which picture of a loop is shown `seconds` on the scenery's clock, for a crane on a street with this middle.
fn tank_number(middle: Vec2, seconds: f64) -> i64 {
    let lasts = rows::crane_load::lasts();
    rows::crane_load::tank().number_at((middle.x() + middle.y() + seconds).rem_euclid(lasts))
}

fn shade_number(middle: Vec2, seconds: f64) -> i64 {
    let lasts = rows::crane_load::lasts();
    rows::crane_load::shadow().number_at((middle.x() + middle.y() + seconds).rem_euclid(lasts))
}

#[test]
fn a_crane_leaves_no_room_for_garbage_under_it_and_stops_nobody_there() {
    let draft = city(&[]);
    let map = draft.laid();
    let table = with_the_crane(&[]);
    let (closure, things) = a_crane_day(map, &table);
    let mouths = closure.mouth_centers(map).len();
    let under = street_filling::crane().ground_at(closure.cause_center(map));
    assert!(under.has_area());
    assert_eq!(things.ground_shut_off().len(), mouths + 1);
    assert!(things.ground_shut_off().contains(&under));
    let mut solid = Vec::new();
    things.solid_within(Rect::new(-1e5, -1e5, 2e5, 2e5), &mut solid);
    assert_eq!(solid.len(), mouths);
}

#[test]
fn a_road_dug_up_stops_her_on_its_ground_and_takes_no_garbage() {
    let draft = city(&[]);
    let map = draft.laid();
    let table = with_the_fillings(&[]);
    for runs_up in [false, true] {
        let closure = RoadClosure::of_a_street(ClosureKind::Roadworks, a_street(map, runs_up));
        let things = a_day_shut(map, &closure, &table);
        let dug = roads_dug_up(
            map,
            std::slice::from_ref(&closure),
            &ports::FakeFronts::default(),
        );
        let under = dug[0].filling().ground_at(dug[0].middle());
        let mouths = closure.mouth_centers(map).len();
        assert_eq!(things.ground_shut_off().len(), mouths + 1);
        assert!(things.ground_shut_off().contains(&under));
        let mut solid = Vec::new();
        things.solid_within(Rect::new(-1e5, -1e5, 2e5, 2e5), &mut solid);
        assert_eq!(solid.len(), mouths + 1);
        let ground = dug[0].filling().ground();
        let body = solid.last().expect("the dug road");
        assert_eq!(body.of, SolidOf::StreetThing);
        assert_eq!(body.at, dug[0].middle() + ground.center());
        assert_eq!(body.shape, SolidShape::Rectangle(ground.size * 0.5));
    }
}

/// A table whose crane pictures are written in numbers, with the row of their colors on the sheet of colors.
struct InNumbers(FakePictures);

const COLOR_ROW: u16 = 7;

impl Pictures for InNumbers {
    fn find(&self, name: &str) -> Option<PictureId> {
        self.0.find(name)
    }

    fn region(&self, picture: PictureId) -> Region {
        let mut region = self.0.region(picture);
        let name = self.0.name(picture);
        if name.ends_with("_colors") {
            region.rect.position = Vec2::new(0.0, f64::from(COLOR_ROW));
        }
        region.is_by_number = name.contains("crane");
        region
    }

    fn name(&self, picture: PictureId) -> &str {
        self.0.name(picture)
    }

    fn of_the_ground(&self, source: i64, which: u32) -> Option<PictureId> {
        self.0.of_the_ground(source, which)
    }
}

#[test]
fn a_load_drawn_in_numbers_is_worn_in_the_colors_of_its_page() {
    let draft = city(&[]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let mut table = with_the_crane(&[]);
    for loops in [rows::crane_load::tank(), rows::crane_load::shadow()] {
        let row = format!("{}_colors", loops.page());
        table.0.push((row, Vec2::new(4.0, 4.0)));
    }
    let table = InNumbers(table);
    let closure = RoadClosure::of_a_street(ClosureKind::Crane, a_street(map, false));
    let mut things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    things.close_streets(map, std::slice::from_ref(&closure), &[], &[], &table);
    let mut list = paint::DrawList::default();
    paint::Look::draw(&things, &signals, 1.0, &table, &mut list);
    let frames = crane_frames();
    let loads: Vec<_> = list
        .drawn()
        .iter()
        .filter(|one| {
            matches!(one.what, Shape::Picture { picture, .. }
                if frames.iter().any(|name| table.name(picture) == name))
        })
        .collect();
    assert_eq!(loads.len(), 2, "the tank and its shade");
    assert!(
        loads
            .iter()
            .all(|one| one.shine == Shine::ByNumber(COLOR_ROW))
    );
}

/// A loop with a picture missing is not shown at all, and the table is told of the picture.
#[test]
fn a_load_with_a_picture_missing_is_not_shown() {
    let draft = city(&[]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let mut table = with_the_crane(&[]);
    let gone = rows::crane_load::tank().picture(3);
    table.0.retain(|(name, _)| *name != gone);
    let (_, things) = a_crane_day(map, &table);
    assert_eq!(things.missing_pictures(), [gone]);
    let names = drawn(&things, &signals, &table, PictureNow::default());
    let page = |turns: rows::crane_load::Loop, names: &[String]| {
        let all: Vec<String> = (0..a_round()).map(|number| turns.picture(number)).collect();
        names.iter().filter(|name| all.contains(name)).count()
    };
    assert_eq!(page(rows::crane_load::tank(), &names), 0);
    assert_eq!(page(rows::crane_load::shadow(), &names), 1);
}

/// Every picture of a round is written while any side of it is in view, the largest too, though none but the one that is
/// shown is on the list.
#[test]
fn a_closed_streets_things_are_written_to_the_last_px_of_their_pictures() {
    let draft = city(&[]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let table = with_the_crane(&[]);
    let (_, things) = a_crane_day(map, &table);
    for step in 0..a_round() {
        let now = PictureNow {
            seconds: (step as f64 + 0.5) * rows::street_loop::SECONDS_A_PICTURE,
            ..PictureNow::default()
        };
        assert!(kept_to_each_side(&things, &signals, &table, now) > 0);
    }
    // A cause down the screen, whose band of shadow reaches beyond its picture.
    let small = [
        ("closures/fallen_tree", Vec2::new(200.0, 20.0)),
        ("closures/fallen_tree_vertical", Vec2::new(20.0, 20.0)),
    ];
    let table = with_the_fillings(&small);
    for runs_up in [false, true] {
        let closure = RoadClosure::of_a_street(ClosureKind::FallenTree, a_street(map, runs_up));
        let things = a_day_shut(map, &closure, &table);
        let now = PictureNow::default();
        assert!(kept_to_each_side(&things, &signals, &table, now) > 0);
        left_out_just_beyond(&things, &signals, &table, now);
    }
}

/// The shadow under what closed a street follows the size of its picture: a point's oval of 0.32 of its width across the
/// screen; down the screen a band as long as 0.64 of the road it lies along and as wide as 0.64 of its picture, never
/// shorter than round.
#[test]
fn the_shadow_under_a_cause_is_as_large_as_its_picture_says() {
    let draft = city(&[]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    for (across_size, down_size, radius, half_length) in [
        (Vec2::new(60.0, 20.0), Vec2::new(20.0, 60.0), 6.4, 12.8),
        (Vec2::new(200.0, 20.0), Vec2::new(50.0, 60.0), 16.0, 48.0),
        (Vec2::new(10.0, 20.0), Vec2::new(40.0, 60.0), 12.8, 0.0),
    ] {
        let table = with_the_fillings(&[
            ("closures/crashed_car", across_size),
            ("closures/crashed_car_vertical", down_size),
        ]);
        for runs_up in [false, true] {
            let closure = RoadClosure::of_a_street(ClosureKind::Crash, a_street(map, runs_up));
            let things = a_day_shut(map, &closure, &table);
            let at = closure.cause_center(map);
            let seen = written(&things, &signals, &table, PictureNow::default());
            if closure.barrier_runs_across() {
                let ovals: Vec<Rect> = seen
                    .iter()
                    .filter(|(name, _)| name == "shadows/oval")
                    .map(|(_, one)| laid_on(one))
                    .collect();
                assert_eq!(
                    ovals,
                    GroundShape::point(across_size.x() * 0.32).shadow_ovals(at)
                );
            } else {
                let band = seen
                    .iter()
                    .map(|(_, one)| one)
                    .find(|one| matches!(one.what, Shape::Outline(_)))
                    .expect("a band");
                let wanted: Vec<Vec2> = GroundShape::segment(half_length, radius)
                    .shadow_outline(Vec2::ZERO, Vec2::DOWN)
                    .into_iter()
                    .map(|corner| at + corner)
                    .collect();
                let Shape::Outline(corners) = &band.what else {
                    unreachable!("found as one");
                };
                assert_eq!(corners.len(), wanted.len());
                for (one, other) in corners.iter().zip(&wanted) {
                    assert!(one.distance_to(*other) < 0.01, "{one:?} {other:?}");
                }
                assert_eq!(band.tint, palette::SHADOW);
                assert!(reach_of(band).has_area());
            }
        }
    }
}

/// A fence of a shut park: along its south edge (`outward` up or down) or its side, from `from` to `to` px.
fn a_fence(outward: Cell, from: f64, to: f64, joined: (bool, bool)) -> RoadClosure {
    RoadClosure::of_a_park(facts::ParkFence {
        anchor: Cell::ZERO,
        area: CellRect::new(2, 2, 6, 6),
        strip: CellRect::new(2, 2, 1, 1),
        outward,
        from_along: from,
        to_along: to,
        joined_start: joined.0,
        joined_end: joined.1,
    })
}

const POST: &str = "closures/park_post";
const RAIL: &str = "closures/park_rail_along";
const SIGN: &str = "closures/park_sign";
const PANEL: &str = "closures/barrier_across";

/// The pictures of a fence: a panel of `20 x 12`, a post of `4 x 30`, a rail of `6 x 40`.
fn fence_table() -> FakePictures {
    let mut all = names();
    all.extend([POST, RAIL, SIGN, PANEL].map(String::from));
    sized(
        pictures(&all),
        &[
            (PANEL, Vec2::new(20.0, 12.0)),
            (POST, Vec2::new(4.0, 30.0)),
            (RAIL, Vec2::new(6.0, 40.0)),
        ],
    )
}

fn fence_day(map: &CityMap, closure: &RoadClosure) -> Vec<(String, paint::Drawn)> {
    let signals = TrafficSignals::new(map);
    let table = fence_table();
    let mut things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    things.close_streets(map, std::slice::from_ref(closure), &[], &[], &table);
    let seen = written(&things, &signals, &table, PictureNow::default());
    seen.into_iter()
        .filter(|(name, _)| [POST, RAIL, SIGN, PANEL].contains(&name.as_str()))
        .collect()
}

fn entries(seen: &[(String, paint::Drawn)], name: &str) -> Vec<(Rect, f64)> {
    seen.iter()
        .filter(|(of, _)| of == name)
        .map(|(_, one)| (laid_on(one), one.feet))
        .collect()
}

#[test]
fn a_fence_across_the_screen_is_panels_from_rail_end_to_rail_end_with_the_sign_over_the_middle() {
    let draft = city(&[]);
    let map = draft.laid();
    // Six panels of 20 px and a part: round to the nearest whole number of them, up from a half.
    for (to, joined, panels) in [
        (232.0, (false, true), 6),
        (235.0, (false, true), 7),
        (235.0, (true, false), 7),
        (230.0, (true, true), 7),
    ] {
        let closure = a_fence(Cell::DOWN, 100.0, to, joined);
        let facts::Closed::Park(fence) = closure.closed() else {
            unreachable!("a park's");
        };
        let ends = fence.rail_ends(map);
        let at = closure.mouth_centers(map)[0];
        let seen = fence_day(map, &closure);
        let laid = entries(&seen, PANEL);
        assert_eq!(laid.len(), panels, "{to} {joined:?}");
        let inset = |is_joined: bool| if is_joined { 0.0 } else { 4.6 };
        let span = (to - 100.0 - inset(joined.0) - inset(joined.1)) / panels as f64;
        for (place, (on, feet)) in laid.iter().enumerate() {
            let middle =
                ends[0].x() + (ends[1].x() - ends[0].x()) / panels as f64 * (place as f64 + 0.5);
            assert!((on.center().x() - middle).abs() < 0.01, "{on:?}");
            assert!((on.size.x() - span).abs() < 0.01, "{on:?}");
            assert_eq!((on.size.y(), *feet), (12.0, ends[0].y()));
            assert!((on.end().y() - feet).abs() < 0.01);
        }
        // A post on each end, written before the panels, standing on its end.
        let posts = entries(&seen, POST);
        assert_eq!(posts.len(), 2);
        for (&end, (on, feet)) in ends.iter().zip(&posts) {
            assert_eq!(*feet, end.y());
            assert!((on.center().x() - end.x()).abs() < 0.01);
            assert!((on.end().y() - end.y()).abs() < 0.01);
        }
        assert_eq!(seen[0].0, POST);
        assert_eq!(seen[1].0, POST);
        // The sign hangs at the middle of the way in, over the middle panel: written after it and before the next.
        let sign = entries(&seen, SIGN);
        assert_eq!(sign.len(), 1);
        assert!((sign[0].0.center().x() - at.x()).abs() < 0.01);
        assert!((sign[0].0.end().y() - at.y()).abs() < 0.01);
        let order: Vec<&str> = seen.iter().map(|(name, _)| name.as_str()).collect();
        let sign_at = order.iter().position(|&name| name == SIGN).expect("there");
        let panels_before = order[..sign_at]
            .iter()
            .filter(|&&name| name == PANEL)
            .count();
        assert_eq!(panels_before, panels / 2 + 1, "{to}");
        assert_eq!(things_shut(map, &closure), 1);
    }
}

/// How many bodies a day with this one closure stands.
fn things_shut(map: &CityMap, closure: &RoadClosure) -> usize {
    let signals = TrafficSignals::new(map);
    let table = fence_table();
    let mut things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    things.close_streets(map, std::slice::from_ref(closure), &[], &[], &table);
    let mut solid = Vec::new();
    things.solid_within(Rect::new(-1e5, -1e5, 2e5, 2e5), &mut solid);
    solid.len()
}

#[test]
fn a_fence_down_the_screen_is_two_rails_a_panel_with_a_joint_between_and_no_post_at_a_corner() {
    let draft = city(&[]);
    let map = draft.laid();
    for (outward, toward_the_park) in [(Cell::LEFT, 4.0), (Cell::RIGHT, -4.0)] {
        for (to, joined, panels, posts) in [
            (232.0, (false, true), 3, 1),
            (254.0, (true, false), 3, 1),
            (210.0, (false, false), 2, 2),
            (120.0, (false, false), 1, 2),
            (230.0, (true, true), 3, 0),
        ] {
            let closure = a_fence(outward, 100.0, to, joined);
            let facts::Closed::Park(fence) = closure.closed() else {
                unreachable!("a park's");
            };
            let ends = fence.rail_ends(map);
            let seen = fence_day(map, &closure);
            let inset = |is_joined: bool| if is_joined { 0.0 } else { 4.6 };
            let span = (to - 100.0 - inset(joined.0) - inset(joined.1)) / f64::from(panels);
            // Where each panel stands, the farthest first: at the near end of its slice of the run.
            let feet: Vec<f64> = (1..=panels)
                .map(|number| {
                    ends[0].y()
                        + (ends[1].y() - ends[0].y()) * f64::from(number) / f64::from(panels)
                })
                .collect();
            let x = ends[0].x() + toward_the_park;
            let rails = entries(&seen, RAIL);
            assert_eq!(rails.len(), 4 * panels as usize, "{outward:?} {to}");
            for (panel, four) in feet.iter().zip(rails.chunks(4)) {
                // Each rail: its top stretched along the run, its near face keeping its height.
                let wanted = [
                    Rect::new(x - 3.0, panel - span - 12.6, 6.0, span),
                    Rect::new(x - 3.0, panel - 12.6, 6.0, 5.2),
                    Rect::new(x - 3.0, panel - span - 21.0, 6.0, span),
                    Rect::new(x - 3.0, panel - 21.0, 6.0, 5.6),
                ];
                for ((on, stand), wanted) in four.iter().zip(wanted) {
                    assert!((stand - panel).abs() < 0.01);
                    assert!(on.position.distance_to(wanted.position) < 0.01, "{on:?}");
                    assert!(on.size.distance_to(wanted.size) < 0.01, "{on:?}");
                }
            }
            // The top of a rail is all of its picture but the face under it, and the face is that last strip.
            let parts: Vec<Rect> = seen
                .iter()
                .filter_map(|(name, one)| match one.what {
                    Shape::Part { part, .. } if name == RAIL => Some(part),
                    _ => None,
                })
                .take(2)
                .collect();
            assert!((parts[0].position.y()).abs() < 0.01);
            assert!((parts[0].size.y() - 34.4).abs() < 0.01);
            assert!((parts[1].position.y() - 34.4).abs() < 0.01);
            assert!((parts[1].size.y() - 5.6).abs() < 0.01);
            // Posts at the open ends, and a joint between two panels at the farther one's feet.
            let found = entries(&seen, POST);
            assert_eq!(found.len(), posts + panels as usize - 1);
            for (joint, stand) in found[posts..].iter().zip(&feet) {
                assert!((joint.1 - stand).abs() < 0.01);
                assert!((joint.0.end().y() - stand).abs() < 0.01);
                assert!((joint.0.center().x() - ends[0].x()).abs() < 0.01);
            }
            // The sign stands at the middle of the way in, written over the first panel whose raised rail can cross
            // it, so that no rail written later covers it.
            let at = closure.mouth_centers(map)[0];
            let sign = entries(&seen, SIGN);
            assert_eq!(sign.len(), 1);
            assert!((sign[0].0.center().x() - at.x()).abs() < 0.01);
            assert!((sign[0].0.end().y() - at.y()).abs() < 0.01);
            let inset_shift = (inset(joined.0) - inset(joined.1)) * 0.5;
            assert!(inset_shift.abs() < 2.4);
            let over = feet
                .iter()
                .position(|&stand| stand - 21.0 >= at.y())
                .unwrap_or(feet.len() - 1);
            assert!(
                (sign[0].1 - feet[over]).abs() < 0.01,
                "{to}: {} {feet:?}",
                at.y()
            );
        }
    }
}

/// Whatever the length of the run and whichever of its ends is open, the sign waits for the first panel whose raised
/// rail can cross it, 21 px above its feet.
#[test]
fn the_sign_of_a_fence_down_the_screen_is_over_the_first_rail_that_can_cross_it() {
    let draft = city(&[]);
    let map = draft.laid();
    for joined in [(false, false), (false, true), (true, false), (true, true)] {
        for to in 150..420 {
            let closure = a_fence(Cell::LEFT, 100.0, f64::from(to), joined);
            let facts::Closed::Park(fence) = closure.closed() else {
                unreachable!("a park's");
            };
            let ends = fence.rail_ends(map);
            let at = closure.mouth_centers(map)[0];
            let seen = fence_day(map, &closure);
            let rails = entries(&seen, RAIL);
            let panels = rails.len() / 4;
            let stands = (1..=panels).map(|number| {
                ends[0].y() + (ends[1].y() - ends[0].y()) * number as f64 / panels as f64
            });
            let over = stands
                .clone()
                .find(|&stand| stand - 21.0 >= at.y() - 1e-4)
                .or_else(|| stands.clone().next_back())
                .expect("a panel");
            let sign = entries(&seen, SIGN);
            assert!((sign[0].1 - over).abs() < 0.01, "{joined:?} {to}: {at:?}");
        }
    }
}

/// A shadow is laid by the picture it was rendered as.
#[test]
fn a_fillings_shadow_lies_with_its_corner_where_the_row_says() {
    let draft = city(&[]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let table = with_the_fillings(&[]);
    let closure = RoadClosure::of_a_street(ClosureKind::Crash, a_street(map, false));
    let things = a_day_shut(map, &closure, &table);
    let shadows: Vec<Shadow> = things
        .closures
        .iter()
        .flat_map(|thing| thing.shadows.clone())
        .filter(|shadow| matches!(shadow, Shadow::Rendered(..)))
        .collect();
    assert_eq!(shadows.len(), 2, "one for the barrier at each mouth");
    let seen = written(&things, &signals, &table, PictureNow::default());
    assert!(seen.iter().any(|(_, one)| one.layer == Layer::Shadows));
}

/// Works in a street running across keep clear of the doors of the houses above it, whose sills lie on the street's
/// upper wall; a street running up has no house above it.
#[test]
fn a_road_dug_up_keeps_clear_of_the_doors_above_its_street() {
    let draft = city(&[]);
    let map = draft.laid();
    let dug = |closure: &RoadClosure, fronts: &ports::FakeFronts| {
        roads_dug_up(map, std::slice::from_ref(closure), fronts)[0].middle()
    };
    let a_door = |at: Vec2| {
        let front = ports::FrontNow {
            house: 0,
            side: Cell::DOWN,
            wall: Rect::default(),
            door: at,
            inward: Vec2::UP,
            floors: 1,
        };
        let parts = ports::FrontParts {
            roof_rows: 1,
            ..ports::FrontParts::default()
        };
        ports::FakeFronts {
            fronts: vec![(front, parts)],
            ..ports::FakeFronts::default()
        }
    };
    for runs_up in [false, true] {
        let closure = RoadClosure::of_a_street(ClosureKind::Roadworks, a_street(map, runs_up));
        let free = dug(&closure, &ports::FakeFronts::default());
        let wall = closure.cause_center(map).y() - closure.barrier_width(map) * 0.5;
        // A door somewhere beside where the works would be moves them along the street.
        let moved = (-5..=5).any(|step| {
            let door = Vec2::new(free.x() + f64::from(step) * 11.0, wall);
            dug(&closure, &a_door(door)) != free
        });
        assert_eq!(moved, !closure.barrier_runs_across(), "{runs_up}");
    }
}

/// Carried from `tests/test_scenery_residency.gd`: a crane is drawn, with what hangs from it, while the view holds only
/// the end of its arm, far over where it stands.
#[test]
fn a_crane_is_drawn_while_only_its_arm_is_in_view() {
    let draft = city(&[]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let table = with_the_crane(&[]);
    let (closure, things) = a_crane_day(map, &table);
    let middle = closure.cause_center(map);
    let top = middle.y() - rows::crane_load::tank().middle().y();
    let half = base::tuning::VIEW_HALF_EXTENT;
    // The view over the arm's end, and the same a street away from it.
    for (aside, is_seen) in [(0.0, true), (2400.0, false)] {
        let corner = Vec2::new(middle.x() + aside - half.x(), top + 24.0 - half.y() * 2.0);
        let view = Rect::at(corner, half * 2.0);
        assert!(
            view.end().y() < middle.y() - 200.0,
            "the street is not in it"
        );
        let now = PictureNow {
            view,
            ..PictureNow::default()
        };
        let seen = drawn(&things, &signals, &table, now);
        let crane = street_filling::crane().picture();
        let tank = rows::crane_load::tank().picture(tank_number(middle, 0.0));
        assert_eq!(seen.contains(&crane), is_seen, "the crane");
        assert_eq!(seen.contains(&tank), is_seen, "its load");
    }
}
