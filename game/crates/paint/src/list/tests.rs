use super::{DrawList, Shape};
use crate::{FakePictures, Layer, PictureId, Pictures};
use base::{DrawKind, Vec2};

fn street() -> (FakePictures, [PictureId; 3]) {
    let names = ["tree", "man", "chalk"];
    let table = FakePictures(
        names
            .map(|name| (name.to_owned(), Vec2::new(16.0, 32.0)))
            .into(),
    );
    let ids = names.map(|name| table.find(name).expect("in the table"));
    (table, ids)
}

fn order(list: &DrawList) -> Vec<PictureId> {
    let picture = |shape: &Shape| {
        if let Shape::Picture { picture, .. } = shape {
            Some(*picture)
        } else {
            None
        }
    };
    list.drawn()
        .iter()
        .filter_map(|thing| picture(&thing.what))
        .collect()
}

#[test]
fn who_stands_nearer_is_drawn_later_and_who_stands_level_as_they_were_added() {
    let (table, [tree, man, _]) = street();
    let mut list = DrawList::default();
    list.stand(man, Vec2::new(0.0, 50.0), &table);
    list.stand(tree, Vec2::new(9.0, 40.0), &table);
    list.stand(tree, Vec2::new(3.0, 50.0), &table);
    list.sort();
    assert_eq!(order(&list), [tree, man, tree]);
}

#[test]
fn a_layer_goes_before_the_feet() {
    let (table, [tree, _, chalk]) = street();
    let mut list = DrawList::default();
    list.stand(tree, Vec2::new(0.0, 10.0), &table);
    list.stand(chalk, Vec2::new(0.0, 90.0), &table);
    list.drawn[1].layer = Layer::GroundMarks;
    list.sort();
    assert_eq!(order(&list), [chalk, tree]);
}

#[test]
fn a_kind_is_counted_once_however_often_its_looks_draw() {
    let (table, [tree, man, _]) = street();
    let mut list = DrawList::default();
    for (kind, picture) in [
        (DrawKind::Scenery, tree),
        (DrawKind::Crowd, man),
        (DrawKind::Scenery, tree),
    ] {
        list.count_as(kind);
        list.stand(picture, Vec2::default(), &table);
    }
    assert_eq!(
        list.counts(),
        [(DrawKind::Scenery, 2), (DrawKind::Crowd, 1)]
    );
    list.clear();
    assert!(list.counts().is_empty());
}

#[test]
fn a_sheet_is_asked_for_once_however_often_it_is_drawn_from() {
    let (table, [tree, man, _]) = street();
    let mut list = DrawList::default();
    for picture in [man, tree, man, tree] {
        list.stand(picture, Vec2::default(), &table);
    }
    assert_eq!(
        list.sheets(&table),
        [table.region(man).sheet, table.region(tree).sheet]
    );
}

#[test]
fn a_picture_that_stands_has_the_middle_of_its_lower_edge_at_its_feet() {
    let (table, [tree, ..]) = street();
    let mut list = DrawList::default();
    list.stand(tree, Vec2::new(100.0, 50.0), &table);
    let on = base::Rect::new(92.0, 18.0, 16.0, 32.0);
    assert_eq!(list.drawn()[0].what, Shape::picture(tree, on));
    assert_eq!(list.drawn()[0].feet, 50.0);
}
