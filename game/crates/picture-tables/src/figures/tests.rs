use super::*;
use base::{Cell, CellRect, CitySizes, Json, Rect, StreetLattice};
use rows::EventCatalogue;
use rows::picture_sizes::PictureSize;
use std::rc::Rc;

/// The table of sizes as the bake writes it, with the boxes the old game recorded.
fn baked() -> PictureSizes {
    let file = format!(
        "{}/../rows/data/picture_sizes.json",
        env!("CARGO_MANIFEST_DIR")
    );
    let text = std::fs::read_to_string(file).expect("the baked sizes");
    PictureSizes::read(&Json::parse(&text).expect("JSON")).expect("a whole table")
}

fn canvases(pictures: &[(&str, i32, i32)]) -> PictureSizes {
    let pictures = pictures
        .iter()
        .map(|&(name, wide, high)| {
            let size = PictureSize {
                native: Cell::new(wide, high),
                drawn: CellRect::new(0, 0, wide, high),
            };
            (name.to_owned(), size)
        })
        .collect();
    PictureSizes::new(pictures, Default::default())
}

fn catalogue() -> EventCatalogue {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice)
}

#[test]
fn every_looks_figures_cover_what_the_old_game_worked_out_for_them() {
    let recorded = baked();
    let worked_out = figure_boxes(&recorded);
    for row in catalogue().all() {
        let look = row.look().picture();
        let ours = worked_out.get(&look).map_or(&[][..], Vec::as_slice);
        assert_eq!(ours, recorded.figures(look), "{}", look.name());
    }
    // And no look is in the one and not in the other, the roadblocks' and the chase's included.
    for (look, boxes) in worked_out.iter() {
        assert_eq!(boxes.as_slice(), recorded.figures(*look), "{}", look.name());
        assert_eq!(boxes.len(), modelled(*look).len(), "{}", look.name());
    }
    assert!(worked_out.iter().count() > 10);
}

#[test]
fn a_figure_covers_its_canvas_and_as_far_as_a_picture_is_moved_on() {
    let figure = ModelledFigure::Policeman;
    let body = figure.picture(ports::FigurePose::Walking, 0, 0.0, None);
    let shadow = figure.shadow(ports::FigurePose::Walking, 0, 0.0).0;
    let sizes = canvases(&[(&body, 40, 50), (&shadow, 60, 20)]);
    // He walks a cycle of 38 px in 32 pictures and 16 shadows, his feet 7 px under the ground he stands on and that
    // ground at (35, 6) on his shadow.
    assert_eq!(
        figure.box_about(&sizes),
        Rect::new(-20.0, -43.0, 40.0, 50.0).grow(0.5 * 38.0 / 32.0)
    );
    assert_eq!(
        figure.shadow_box_about(&sizes),
        Rect::new(-35.0, -6.0, 60.0, 20.0).grow(0.5 * 38.0 / 16.0)
    );
}

#[test]
fn a_figure_that_keeps_no_foot_down_covers_its_canvas_alone() {
    let figure = ModelledFigure::LooseDog;
    let body = figure.picture(ports::FigurePose::Running, 0, 0.0, None);
    let sizes = canvases(&[(&body, 30, 20)]);
    assert_eq!(
        figure.box_about(&sizes),
        Rect::new(-15.0, -10.0, 30.0, 20.0)
    );
}

#[test]
fn a_guardsman_takes_the_roadblocks_once_the_guards_walk() {
    assert_eq!(roadblock_man(true), ModelledFigure::Guard);
    assert_eq!(roadblock_man(false), ModelledFigure::Policeman);
    for man in [roadblock_man(true), roadblock_man(false)] {
        assert!(modelled(Look::Roadblock).contains(&man));
        assert!(modelled(Look::ClosingRoadblock).contains(&man));
    }
}

#[test]
fn a_look_drawn_by_hand_has_no_figure() {
    assert!(modelled(Look::Cat).is_empty());
    assert!(modelled(Look::Cafe).is_empty());
}
