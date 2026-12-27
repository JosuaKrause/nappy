//! What lies across a street: how long a barricade's run is and how it is cut into piles, the fallen tree cut into
//! strips of one scene, and the slices' shadow and caret.

use super::SpreadLook;
use crate::people_and_animals::testing::{Every, Shot, list, near, place, seen, size};
use base::{Rect, Vec2, palette};
use paint::{Drawn, Look, Pictures, Shape};
use ports::{Caret, EventSeen};
use rows::{event_def::Look as Picture, event_pictures};

fn across(id: &str) -> EventSeen {
    let mut one = seen(id);
    one.body_place = place() + Vec2::new(0.0, 7.0);
    one
}

/// Where each pile stands and how large it is, and the feet it sorts at.
fn piles(one: &EventSeen) -> Vec<(Rect, f64)> {
    let shot = Shot::of(&SpreadLook, one);
    assert!(
        shot.names()
            .iter()
            .all(|n| n == event_pictures::BARRICADE_PILE)
    );
    shot.lines
        .iter()
        .filter_map(|line| match line.what {
            Shape::Picture { on, .. } => Some((on, line.feet)),
            _ => None,
        })
        .collect()
}

#[test]
fn a_barricade_is_as_long_as_its_row_is_drawn_or_its_solid_ground_is_cut_into_piles() {
    let mut wall = across("barricade");
    let width = wall.row.body().drawn_width();
    let count = (width / size().x()).ceil();
    let each = width / count;
    let got = piles(&wall);
    assert_eq!(got.len(), count as usize);
    for (k, (on, feet)) in got.iter().enumerate() {
        let foot = wall.body_place + Vec2::new(-width * 0.5 + each * (k as f64 + 0.5), 0.0);
        let expected = Vec2::new(foot.x() - each * 0.5, foot.y() - size().y());
        assert!(near(on.position, expected), "{k}: {on:?}");
        assert!(near(on.size, Vec2::new(each, size().y())));
        assert_eq!(*feet, wall.body_place.y());
    }
    // Its solid ground, where it has one, is along its longer side, whichever that is.
    wall.axis = Vec2::DOWN;
    let middle = wall.body_place + Vec2::new(3.0, 0.0);
    wall.footprint = Rect::new(middle.x() - 5.0, middle.y() - 40.0, 10.0, 80.0);
    let got = piles(&wall);
    let each = 80.0 / 3.0;
    assert_eq!(got.len(), 3, "80 px of piles 30 high");
    for (k, (on, feet)) in got.iter().enumerate() {
        let foot = middle.y() - 40.0 + each * (k as f64 + 1.0);
        assert!(near(on.size, Vec2::new(size().x(), each)), "{on:?}");
        assert!((feet - foot).abs() < 0.001, "{k}: {feet}");
        assert!((on.position.x() - (middle.x() - 10.0)).abs() < 0.001);
    }
    wall.axis = Vec2::RIGHT;
    wall.footprint = Rect::new(middle.x() - 25.0, middle.y() - 5.0, 50.0, 10.0);
    let got = piles(&wall);
    assert_eq!(got.len(), 3);
    assert!((got[0].0.position.x() - (middle.x() - 25.0)).abs() < 0.001);
}

/// The strips of the scene: the part of the picture, where it is laid and the feet.
fn strips(one: &EventSeen, vertical: bool) -> Vec<(Rect, Rect, f64)> {
    let shot = Shot::of(&SpreadLook, one);
    let name = event_pictures::wide_scene_texture(Picture::FallenTree, vertical);
    shot.lines
        .iter()
        .filter_map(|line| match line.what {
            Shape::Part { picture, part, on } => {
                assert_eq!(shot.table.name(picture), name);
                Some((part, on, line.feet))
            }
            _ => None,
        })
        .collect()
}

#[test]
fn a_fallen_tree_is_one_scene_cut_into_strips_of_a_tile_each_at_its_own_feet() {
    let mut tree = across("fallen_tree");
    let half = tree.row.body().drawn_width() * 0.5;
    let reach = tree.row.ground_shape().expect("a ground").reach();
    let count = (2.0 * reach / 32.0).ceil();
    let each = 2.0 * reach / count;
    // Along the screen it spans its drawn width and stands as high as it is.
    let got = strips(&tree, false);
    assert_eq!(got.len(), count as usize);
    let across_px = size().x() / (half * 2.0);
    for (k, (part, on, feet)) in got.iter().enumerate() {
        let from = k as f64 * each;
        let laid = tree.body_place + Vec2::new(-half + from, -size().y());
        assert!(near(on.position, laid), "{k}: {on:?}");
        assert!(near(on.size, Vec2::new(each, size().y())));
        assert!(
            near(part.position, Vec2::new(from * across_px, 0.0)),
            "{part:?}"
        );
        assert!(near(part.size, Vec2::new(each * across_px, size().y())));
        assert_eq!(*feet, tree.body_place.y());
    }
    // Down the screen it stands on its near end and each strip sorts where it ends.
    tree.axis = Vec2::DOWN;
    let got = strips(&tree, true);
    assert_eq!(got.len(), count as usize);
    let down_px = size().y() / (half * 2.0);
    for (k, (part, on, feet)) in got.iter().enumerate() {
        let from = k as f64 * each;
        let laid = tree.body_place + Vec2::new(-size().x() * 0.5, -half + from);
        assert!(near(on.position, laid), "{k}: {on:?}");
        assert!(near(on.size, Vec2::new(size().x(), each)));
        assert!(
            near(part.position, Vec2::new(0.0, from * down_px)),
            "{part:?}"
        );
        assert!((feet - (tree.body_place.y() - half + from + each)).abs() < 0.001);
    }
}

#[test]
fn a_spread_lays_its_caret_over_the_slices_level_with_it_and_its_shadow_with_its_first_slice() {
    for id in ["barricade", "fallen_tree"] {
        let mut one = across(id);
        // Across the screen, where every slice stands level with the event.
        one.body_place = place();
        one.caret = Some(Caret {
            is_lethal: false,
            is_hollow: false,
            strength: 1.0,
        });
        let (table, mut all) = (Every::default(), list());
        SpreadLook.draw(&one, 1.0, &table, &mut all);
        all.sort();
        let lines = all.drawn();
        let is_mark =
            |line: &Drawn| matches!(line.what, Shape::Outline(_)) && line.tint != palette::SHADOW;
        let is_slice =
            |line: &Drawn| matches!(line.what, Shape::Picture { .. } | Shape::Part { .. });
        let first_mark = lines.iter().position(is_mark).expect("a caret");
        let last_slice = lines.iter().rposition(is_slice).expect("a slice");
        assert!(last_slice < first_mark, "{id}: {last_slice} {first_mark}");

        // Down the screen: the shadow of the whole body lies with the slice farthest from the camera.
        one.axis = Vec2::DOWN;
        let shot = Shot::of(&SpreadLook, &one);
        let first = shot
            .lines
            .iter()
            .find(|line| is_slice(line))
            .expect("a slice")
            .feet;
        let shadows: Vec<&Drawn> = shot
            .lines
            .iter()
            .filter(|line| line.tint == palette::SHADOW)
            .collect();
        assert!(!shadows.is_empty(), "{id}");
        // Summed in 64 bits where the slice's own foot is summed in 32: the list's sort takes the two for level.
        assert!(
            shadows.iter().all(|line| (line.feet - first).abs() < 0.001),
            "{id}"
        );
    }
}
