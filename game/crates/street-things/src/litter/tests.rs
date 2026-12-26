//! What lies and stands of the garbage.

use crate::StreetThings;
use crate::tests::{city, names, pictures};
use base::{Rect, Vec2};
use facts::TrafficSignals;
use paint::{DrawList, Layer, Look, Shape};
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
    list.clear();
    things.draw(&signals, 1.0, &table, &mut list);
    assert!(!list.drawn().iter().any(|one| one.layer == Layer::Ground
        && matches!(one.what, Shape::Picture { picture, .. }
                if paint::Pictures::name(&table, picture).contains("litter"))));
}
