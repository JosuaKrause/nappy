use super::*;
use base::{Cell, CellRect};
use rows::picture_sizes::PictureSize;

fn sizes(pictures: &[(&str, Cell, CellRect)]) -> PictureSizes {
    let pictures = pictures
        .iter()
        .map(|&(name, native, drawn)| (name.to_owned(), PictureSize { native, drawn }))
        .collect();
    PictureSizes::new(pictures, Default::default())
}

fn layer(name: &str, moves: bool, rect: Rect) -> SceneryLayer {
    SceneryLayer {
        picture: format!("events/{name}"),
        picture_b: moves.then(|| format!("events/{name}_b")),
        rect,
    }
}

#[test]
fn the_layers_of_a_figure_stand_on_its_feet_in_the_order_they_are_painted() {
    let table = sizes(&[(
        "events/busker_back",
        Cell::new(30, 44),
        CellRect::new(0, 0, 30, 44),
    )]);
    let layers = scenery_layers(&table, "events/busker_back");
    // The canvas's upper left corner lies half its width left of the feet and its height above them.
    assert_eq!(
        layers,
        [
            layer(
                "busker_back_static_0",
                false,
                Rect::new(-15.0, -42.0, 29.0, 42.0)
            ),
            layer(
                "busker_back_motion_1",
                true,
                Rect::new(-9.0, -32.0, 12.0, 19.0)
            ),
            layer(
                "busker_back_static_2",
                false,
                Rect::new(-7.0, -44.0, 16.0, 16.0)
            ),
        ]
    );
}

#[test]
fn a_picture_that_is_not_cut_into_layers_has_none() {
    assert!(scenery_layers(&PictureSizes::default(), "events/mast").is_empty());
}

#[test]
fn a_picture_is_painted_faded_only_where_its_sheet_holds_it_whole() {
    let table = sizes(&[
        ("whole", Cell::new(16, 8), CellRect::new(0, 0, 16, 8)),
        ("cut", Cell::new(16, 8), CellRect::new(5, 2, 6, 4)),
        ("narrowed", Cell::new(16, 8), CellRect::new(0, 0, 15, 8)),
        ("lowered", Cell::new(16, 8), CellRect::new(0, 0, 16, 7)),
    ]);
    assert!(can_paint_faded(&table, "whole"));
    assert!(!can_paint_faded(&table, "cut"));
    assert!(!can_paint_faded(&table, "narrowed"));
    assert!(!can_paint_faded(&table, "lowered"));
    assert!(!can_paint_faded(&table, "none such"));
}
