use super::{DrawList, Drawn, Shape};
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

/// Godot 4.7.2 was asked, with two squares that lie on each other in a y-sorted node and the first added the farther
/// down: by 0.02 px at 4,000 and by 0.0002 px at 40 the second lay on top, by 0.06 px and by 0.02 px the first.
#[test]
fn feet_a_hair_apart_are_level_as_the_old_games_engine_takes_them() {
    let (table, [tree, man, _]) = street();
    let on_top = |feet: f64, farther: f64| {
        let mut list = DrawList::default();
        list.stand(tree, Vec2::default(), &table);
        list.stand(man, Vec2::default(), &table);
        list.drawn[0].feet = feet + farther;
        list.drawn[1].feet = feet;
        list.sort();
        *order(&list).last().expect("two on the list")
    };
    assert_eq!(on_top(4000.0, 0.02), man);
    assert_eq!(on_top(4000.0, 0.06), tree);
    assert_eq!(on_top(40.0, 0.02), tree);
    assert_eq!(on_top(40.0, 0.0002), man);
    assert_eq!(on_top(0.0, 0.000_005), man, "and near the map's edge");
    assert_eq!(on_top(0.0, 0.000_02), tree);
}

/// Long enough that the engine's sort cuts the list in pieces, which leaves ties in an order of its own.
#[test]
fn a_long_list_comes_out_by_layer_then_feet_then_as_it_was_added() {
    let (table, [tree, ..]) = street();
    let mut list = DrawList::default();
    let layers = [
        Layer::Entities,
        Layer::Ground,
        Layer::Buildings,
        Layer::Screen,
    ];
    for line in 0..200_u32 {
        list.stand(tree, Vec2::default(), &table);
        let thing = &mut list.drawn[line as usize];
        thing.layer = layers[line as usize % 4];
        thing.feet = f64::from(line * 7 % 5) * 100.0;
        thing.tint.r = line as f32;
    }
    let lines = |list: &DrawList| -> Vec<u32> {
        list.drawn()
            .iter()
            .map(|thing| thing.tint.r as u32)
            .collect()
    };
    let mut expected: Vec<(Layer, i64, u32)> = list
        .drawn()
        .iter()
        .map(|thing| {
            let feet = if thing.layer.is_sorted_by_feet() {
                thing.feet as i64
            } else {
                0
            };
            (thing.layer, feet, thing.tint.r as u32)
        })
        .collect();
    expected.sort_unstable();
    let expected: Vec<u32> = expected.iter().map(|(.., line)| *line).collect();
    list.sort();
    assert_eq!(lines(&list), expected);
    list.sort();
    assert_eq!(lines(&list), expected, "a list in order stays in it");
}

/// Each of the outer two is level with the middle one alone: there is no order that holds for all three, and the sort
/// comes to an end all the same.
#[test]
fn a_chain_of_level_neighbors_is_sorted_without_a_stop() {
    let (table, [tree, ..]) = street();
    let mut list = DrawList::default();
    for line in 0..300_u32 {
        list.stand(tree, Vec2::default(), &table);
        let thing = &mut list.drawn[line as usize];
        thing.feet = 4000.0 + f64::from(line * 7919 % 2000) * 0.0005;
        thing.tint.r = line as f32;
    }
    list.sort();
    let mut lines: Vec<u32> = list.drawn().iter().map(|t| t.tint.r as u32).collect();
    lines.sort_unstable();
    assert_eq!(lines, (0..300).collect::<Vec<_>>());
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

#[test]
fn what_stands_in_the_street_from_a_line_on_is_raised_and_sorts_there_by_its_feet() {
    let (pictures, [near, far, mark]) = street();
    let mut list = DrawList::default();
    let lies = |picture, layer, feet| Drawn {
        layer,
        feet,
        ..Drawn::standing(picture, Vec2::new(0.0, 0.0), None, false, &pictures)
    };
    list.add(lies(near, Layer::Entities, 30.0));
    let from = list.drawn().len();
    list.add(lies(far, Layer::Entities, 10.0));
    list.add(lies(far, Layer::Shadows, 10.0));
    list.raise_to_the_warning_layer(from);
    let layers: Vec<Layer> = list.drawn().iter().map(|drawn| drawn.layer).collect();
    assert_eq!(layers, [Layer::Entities, Layer::Warning, Layer::Shadows]);
    // Added before him and standing nearer, the mark is still over him, and he is over who walks nearer than he does.
    list.clear();
    list.add(lies(mark, Layer::Warning, 30.0));
    list.add(lies(far, Layer::Warning, 10.0));
    list.add(lies(near, Layer::Entities, 30.0));
    list.sort();
    assert_eq!(order(&list), [near, far, mark]);
}
