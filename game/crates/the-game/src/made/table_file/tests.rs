use super::*;
use base::{Cell, CellRect};
use paint::{Pictures, SheetId};

const TABLE: &str = "pictures 1
2 3
crowd 1
ground 0
crowd_colors 0 5 6 4 1
tiles/grass 1 2 3 32 30
tree/plane 1 40 2 20 25 3 4 32 48
rest
{\"pictures\":{},\"figures\":{}}
";

fn of(text: &str) -> Result<(Table, PictureSizes, Json), String> {
    read(text)
}

#[test]
fn a_picture_that_lost_its_empty_edges_knows_where_it_lay() {
    let (table, sizes, _) = of(TABLE).expect("a table");
    let tree = table.region(table.find("tree/plane").expect("it is there"));
    assert_eq!(tree.rect, Rect::new(40.0, 2.0, 20.0, 25.0));
    assert_eq!(
        (tree.at, tree.size),
        (Vec2::new(3.0, 4.0), Vec2::new(32.0, 48.0))
    );
    let size = sizes.picture("tree/plane").expect("it is there");
    assert_eq!(size.native, Cell::new(32, 48));
    assert_eq!(size.drawn, CellRect::new(3, 4, 20, 25));
}

#[test]
fn one_that_is_whole_on_its_sheet_is_as_large_as_that() {
    let (table, sizes, _) = of(TABLE).expect("a table");
    let grass = table.region(table.find("tiles/grass").expect("it is there"));
    assert_eq!((grass.sheet, grass.at), (SheetId(1), Vec2::ZERO));
    assert_eq!(grass.size, Vec2::new(32.0, 30.0));
    let size = sizes.picture("tiles/grass").expect("it is there");
    assert_eq!(size.drawn, CellRect::new(0, 0, 32, 30));
}

#[test]
fn a_file_of_which_a_part_is_missing_or_wrong_is_refused() {
    for (what, by) in [
        ("pictures 1", "pictures 2"),
        ("tiles/grass 1 2 3 32 30\n", ""),
        ("rest\n", ""),
        ("\"figures\":{}", "\"figures\":1"),
    ] {
        assert!(of(&TABLE.replace(what, by)).is_err(), "{by}");
    }
}
