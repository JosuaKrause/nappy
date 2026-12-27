//! What lies and stands of the garbage.

use crate::StreetThings;
use crate::tests::{
    city, kept_to_each_side, left_out_just_beyond, names, pictures, show_only, written,
};
use base::{CellRect, Rect, Vec2};
use facts::{CityDraft, TrafficSignals};
use paint::{DrawList, Layer, Look, PictureNow, Shape};
use rows::{PictureSizes, trash_kit};

#[test]
fn litter_lies_flat_and_a_sack_stands_on_its_point_with_its_shadow() {
    let draft = city(&[]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let table = pictures(&names());
    let mut things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    let litter = Vec2::new(101.4, 90.0);
    let sack = Vec2::new(60.0, 60.0);
    things.lay(
        map,
        &[
            ("illustrated/garbage/litter_cup", litter),
            ("sack_a", sack),
            ("props/something_else", sack),
        ],
        &table,
    );
    let mut list = DrawList::default();
    things.draw(&signals, 1.0, &table, &mut list);
    let on = |name: &str| {
        list.drawn()
            .iter()
            .find_map(|one| match one.what {
                Shape::Picture { picture, on, .. }
                    if paint::Pictures::name(&table, picture) == name =>
                {
                    Some((one.layer, on))
                }
                _ => None,
            })
            .expect("drawn")
    };
    let size = Vec2::new(10.0, 20.0);
    assert_eq!(
        on("illustrated/garbage/litter_cup"),
        (Layer::Ground, Rect::at((litter - size * 0.5).round(), size))
    );
    assert_eq!(
        on("illustrated/garbage/sack_a"),
        (
            Layer::Entities,
            Rect::at(sack - trash_kit::ground_point("sack_a"), size)
        )
    );
    assert_eq!(
        on("illustrated/garbage/sack_a_shadow"),
        (
            Layer::Shadows,
            Rect::at(sack - trash_kit::shadow_ground_point("sack_a"), size)
        )
    );
    // Laid again, only what is laid now stays.
    things.lay(map, &[], &table);
    assert!(
        written(&things, &signals, &table, PictureNow::default())
            .iter()
            .all(|(name, _)| !name.starts_with("illustrated/garbage/"))
    );
    list.clear();
    things.draw(&signals, 1.0, &table, &mut list);
    assert!(!list.drawn().iter().any(|one| one.layer == Layer::Ground
        && matches!(one.what, Shape::Picture { picture, .. }
                if paint::Pictures::name(&table, picture).contains("litter"))));
}

/// Each thing of the kit that stands is stood with its shadow, every other piece of litter lies flat, and anything else
/// is passed over.
#[test]
fn the_sacks_and_heaps_stand_and_the_litter_lies() {
    let standing = [
        "sack_a",
        "sack_b",
        "sack_torn",
        "sacks_two",
        "heap_small_across",
        "heap_small_up",
        "heap_boards_across",
        "heap_boards_up",
        "heap_large_across",
        "heap_large_up",
    ];
    let flat = ["litter_cup", "litter_sack_a"];
    let passed_over = ["bin", "sack_c", "heap_huge", "bollard", "litterbin"];
    let mut all = names();
    for thing in standing.iter().chain(&flat).chain(&passed_over) {
        all.push(trash_kit::picture(thing));
        all.push(trash_kit::shadow(thing));
    }
    let draft = city(&[]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let table = pictures(&all);
    let at = Vec2::new(300.6, 200.4);
    let layers_of = |thing: &str| {
        let mut things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
        things.lay(map, &[(thing, at)], &table);
        written(&things, &signals, &table, PictureNow::default())
            .into_iter()
            .filter(|(name, _)| name.starts_with("illustrated/garbage/"))
            .map(|(_, one)| (one.layer, one.feet))
            .collect::<Vec<_>>()
    };
    for thing in standing {
        assert_eq!(
            layers_of(thing),
            [(Layer::Shadows, at.y()), (Layer::Entities, at.y())],
            "{thing}"
        );
        // By its picture's name too.
        assert_eq!(layers_of(&trash_kit::picture(thing)).len(), 2, "{thing}");
    }
    for thing in flat {
        assert_eq!(layers_of(thing), [(Layer::Ground, at.y())], "{thing}");
    }
    for thing in passed_over {
        assert_eq!(layers_of(thing), [], "{thing}");
    }
}

#[test]
fn garbage_is_written_to_the_last_px_and_none_of_it_is_stood_outside_a_scene() {
    let mut draft = city(&[]);
    let signals = TrafficSignals::new(draft.laid());
    let table = pictures(&names());
    let laid = [
        ("illustrated/garbage/litter_cup", Vec2::new(40.0, 40.0)),
        ("sack_a", Vec2::new(70.0, 70.0)),
        ("illustrated/garbage/litter_cup", Vec2::new(900.0, 900.0)),
        ("sack_a", Vec2::new(940.0, 940.0)),
    ];
    let counted = |draft: &CityDraft| {
        let map = draft.laid();
        let mut things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
        things.lay(map, &laid, &table);
        let seen = written(&things, &signals, &table, PictureNow::default());
        let count = |wanted: &str| seen.iter().filter(|(name, _)| name == wanted).count();
        (
            things,
            count("illustrated/garbage/litter_cup"),
            count("illustrated/garbage/sack_a"),
        )
    };
    let (things, litter, sacks) = counted(&draft);
    assert_eq!((litter, sacks), (2, 2));
    let now = PictureNow::default();
    assert!(kept_to_each_side(&things, &signals, &table, now) >= 6);
    left_out_just_beyond(&things, &signals, &table, now);
    show_only(&mut draft, CellRect::new(0, 0, 10, 10));
    let (_, litter, sacks) = counted(&draft);
    assert_eq!((litter, sacks), (1, 1));
}
