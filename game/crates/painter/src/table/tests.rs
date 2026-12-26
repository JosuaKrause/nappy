use super::Table;
use base::{Rect, Vec2};
use paint::{Pictures, SheetId};
use rows::{ground_kit, ground_tiles};

const TEXT: &str = "pictures 1
3 7
ground 0
loop 1
men 0
illustrated/ground/asphalt 0 0 32 32 32
illustrated/ground/curb_n 0 32 32 32 8
loop/0 1 0 0 8 8
loop_colors 1 0 8 200 4
men/one 2 2 4 20 30 10 20 40 60
tiles/grass 0 0 0 32 32
tiles/grass_3 0 32 0 32 32
";

fn refused(text: &str) -> String {
    Table::read(text).expect_err("no table").0
}

#[test]
fn a_picture_is_found_by_its_name_with_what_was_cut_away_round_it() {
    let table = Table::read(TEXT).expect("a table");
    let one = table.find("men/one").expect("in the table");
    assert_eq!(table.name(one), "men/one");
    let region = table.region(one);
    assert_eq!(table.sheet(region.sheet), Some("men"));
    assert_eq!(region.rect, Rect::new(2.0, 4.0, 20.0, 30.0));
    assert_eq!(region.at, Vec2::new(10.0, 20.0));
    assert_eq!(region.size, Vec2::new(40.0, 60.0));
    assert!(!region.is_by_number);
    let whole = table.region(table.find("tiles/grass_3").expect("in the table"));
    assert_eq!(whole.at, Vec2::ZERO);
    assert_eq!(whole.size, Vec2::new(32.0, 32.0));
    assert_eq!(table.find("men/two"), None);
    assert_eq!(table.sheet(SheetId(3)), None);
}

#[test]
fn a_sheet_that_has_rows_of_colors_holds_numbers() {
    let table = Table::read(TEXT).expect("a table");
    let is_by_number = |name| table.region(table.find(name).expect("there")).is_by_number;
    assert!(is_by_number("loop/0"));
    assert!(!is_by_number("tiles/grass"));
}

#[test]
fn ground_is_found_by_its_number() {
    let table = Table::read(TEXT).expect("a table");
    let named = |source, which| {
        let picture = table.of_the_ground(source, which)?;
        Some(table.name(picture))
    };
    assert_eq!(
        named(ground_tiles::ROAD, 0),
        Some("illustrated/ground/asphalt")
    );
    assert_eq!(named(ground_tiles::GRASS, 0), Some("tiles/grass"));
    assert_eq!(named(ground_tiles::GRASS, 3), Some("tiles/grass_3"));
    assert_eq!(named(ground_tiles::GRASS, 4), None);
    let curb = ground_kit::source_of("curb_n");
    assert_eq!(named(curb, 0), Some("illustrated/ground/curb_n"));
    assert_eq!(named(ground_kit::tinted_source_of("curb_n"), 0), None);
}

#[test]
fn a_table_that_is_none_is_said_to_be_so() {
    assert!(refused("{}").contains("version"));
    assert!(refused(&TEXT.replace("pictures 1", "pictures 2")).contains("version"));
    assert!(refused("pictures 1\nmany\n").contains("what it holds"));
    assert!(refused(&TEXT.replace("loop 1\n", "loop yes\n")).contains("loop yes"));
    let cut = TEXT.replace("tiles/grass_3 0 32 0 32 32\n", "");
    assert!(refused(&cut).contains("cut short"));
    let twice = TEXT.replace("tiles/grass_3", "tiles/grass");
    assert!(refused(&twice).contains("out of order"));
    for (line, instead) in [
        ("men/one 2 2 4 20 30 10 20 40 60", "men/one 2 2 4 20"),
        (
            "men/one 2 2 4 20 30 10 20 40 60",
            "men/one 2 2 4 20 30 10 20",
        ),
        (
            "men/one 2 2 4 20 30 10 20 40 60",
            "men/one 2 2 4 20 30 10 20 40 60 7",
        ),
        (
            "men/one 2 2 4 20 30 10 20 40 60",
            "men/one 2 -2 4 20 30 10 20 40 60",
        ),
        ("men/one 2 2", "men/one 3 2"),
    ] {
        let told = refused(&TEXT.replace(line, instead));
        assert!(told.contains("men/one"), "{instead}: {told}");
    }
}
