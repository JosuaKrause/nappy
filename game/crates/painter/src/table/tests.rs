use super::Table;
use base::{Rect, Vec2};
use paint::{Pictures, SheetId};
use rows::city_kit::drawn_art;
use rows::{ground_kit, ground_tiles};
use std::collections::BTreeSet;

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
    // A short line is the whole canvas, its width first: the curb is wider than it is high.
    let curb = table
        .find("illustrated/ground/curb_n")
        .expect("in the table");
    let whole = table.region(curb);
    assert_eq!(whole.rect, Rect::new(32.0, 32.0, 32.0, 8.0));
    assert_eq!(whole.at, Vec2::ZERO);
    assert_eq!(whole.size, Vec2::new(32.0, 8.0));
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

/// The bake ends every line with a newline, so a table that stops anywhere before its end is refused,
/// inside its last line too, where the numbers left of a line may still read as a picture's.
#[test]
fn a_table_cut_anywhere_is_refused() {
    Table::read(TEXT).expect("the whole table");
    for length in 0..TEXT.len() {
        let told = refused(&TEXT[..length]);
        assert!(!told.is_empty(), "read {length} bytes of it");
    }
    let lines = TEXT.strip_suffix(" 0 32 32\n").expect("the last line");
    assert!(refused(lines).contains("cut short"));
}

/// Every number of ground the authored set of tiles has, each with a picture of its own, and the grass,
/// the forest and the curb in the route's yellow under the names the bake composes them as.
#[test]
fn each_number_of_ground_has_the_picture_of_its_own_name() {
    let numbers = [
        (ground_tiles::ROAD, "illustrated/ground/asphalt"),
        (ground_tiles::SIDEWALK, "illustrated/ground/sidewalk"),
        (ground_tiles::PLAY_POURED, "illustrated/ground/play_poured"),
        (ground_tiles::ALLEY, "illustrated/ground/alley"),
        (ground_tiles::PLAZA, "illustrated/ground/square"),
        (
            ground_tiles::QUIET_SQUARE,
            "illustrated/ground/quiet_square",
        ),
        (ground_tiles::COURTYARD, "illustrated/ground/courtyard"),
        (ground_tiles::SPOILED, "tiles/spoiled"),
        (ground_tiles::PRECINCT, "illustrated/ground/precinct"),
        (ground_tiles::BULKHEAD, "illustrated/city-edge/sea_wall"),
        (ground_tiles::FENCE, "illustrated/city-edge/fence_west"),
        (
            ground_tiles::MOUNTAIN,
            "illustrated/city-edge/mountain_upper",
        ),
        (
            ground_tiles::MOUNTAIN_FOOT,
            "illustrated/city-edge/mountain",
        ),
        (ground_tiles::PLAY_TILES, "illustrated/ground/play_tiles"),
        (ground_tiles::FENCE_EAST, "illustrated/city-edge/fence_east"),
    ];
    let mut names: Vec<String> = numbers.iter().map(|&(_, name)| name.to_owned()).collect();
    for which in 0..8 {
        names.extend([
            format!("tiles/grass_{which}"),
            format!("tiles/forest_{which}"),
        ]);
    }
    let curb = "illustrated/ground/curb_n";
    names.extend([curb.to_owned(), format!("{curb}_on_the_route")]);
    names.sort();
    let lines: String = names
        .iter()
        .map(|name| format!("{name} 0 0 0 1 1\n"))
        .collect();
    let text = format!("pictures 1\n1 {}\nground 0\n{lines}", names.len());
    let table = Table::read(&text).expect("a table");
    let named = |source, which| {
        let picture = table.of_the_ground(source, which)?;
        Some(table.name(picture))
    };
    for (source, name) in numbers {
        assert_eq!(named(source, 0), Some(name), "number {source}");
    }
    for which in 0..8 {
        let (grass, forest) = (
            format!("tiles/grass_{which}"),
            format!("tiles/forest_{which}"),
        );
        assert_eq!(named(ground_tiles::GRASS, which), Some(grass.as_str()));
        assert_eq!(named(ground_tiles::FOREST, which), Some(forest.as_str()));
    }
    assert_eq!(named(ground_kit::source_of("curb_n"), 0), Some(curb));
    let yellow = format!("{curb}_on_the_route");
    assert_eq!(
        named(ground_kit::tinted_source_of("curb_n"), 0),
        Some(yellow.as_str())
    );
}

#[test]
fn a_table_that_is_none_is_said_to_be_so() {
    assert!(refused("{}").contains("version"));
    assert!(refused(&TEXT.replace("pictures 1", "pictures 2")).contains("version"));
    assert!(refused("pictures 1\nmany\n").contains("what it holds"));
    assert!(refused(&TEXT.replace("loop 1\n", "loop yes\n")).contains("loop yes"));
    let cut = TEXT.replace("tiles/grass_3 0 32 0 32 32\n", "");
    assert!(refused(&cut).contains("cut short"));
    // Cut among the sheets, where the count of pictures says nothing.
    assert!(refused("pictures 1\n3 0\nground 0\n").contains("cut short"));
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

/// Carried over from `tests/test_atlas_ground.gd`: the ground's page holds the pictures the ground is drawn from and
/// no other. What the bake composes from layers is on it by the layers alone.
#[test]
fn the_grounds_page_holds_what_the_ground_is_drawn_from_and_no_other() {
    let composed = [
        ground_tiles::GRASS,
        ground_tiles::FOREST,
        ground_tiles::MOUNTAIN,
    ];
    let wanted: BTreeSet<String> = super::GROUND
        .iter()
        .filter(|(number, _)| !composed.contains(number))
        .map(|&(_, name)| name.to_owned())
        .chain(
            ground_kit::names()
                .iter()
                .map(|name| format!("{}{name}", ground_kit::FOLDER)),
        )
        // The grass's layers, which only the game's own bake puts on the page.
        .chain(
            ["base", "feature_a", "feature_b", "feature_c"]
                .map(|layer| format!("tiles/layers/grass_{layer}")),
        )
        .collect();
    let held: BTreeSet<String> = drawn_art::on_the_pages()
        .into_iter()
        .filter(|(_, on)| on.page == "ground")
        .map(|(picture, _)| picture)
        .collect();
    let absent: Vec<_> = wanted.difference(&held).collect();
    let extra: Vec<_> = held.difference(&wanted).collect();
    assert!(absent.is_empty(), "the ground's page lacks {absent:?}");
    assert!(extra.is_empty(), "nothing is drawn from {extra:?}");
}

/// Carried over from `tests/test_visuals.gd`: a ground picture is the floor of a cell, drawn with nothing under it, so
/// every pixel of it is opaque; a hole shows the void. The fences are no floor: they are lines laid over the grass.
#[test]
fn every_floor_of_the_ground_covers_its_cell() {
    // What the bake composes or paints from an SVG is held where it is read, by the bake's own rules.
    let elsewhere = [
        ground_tiles::GRASS,
        ground_tiles::FOREST,
        ground_tiles::MOUNTAIN,
        ground_tiles::SPOILED,
        ground_tiles::FENCE,
        ground_tiles::FENCE_EAST,
    ];
    let mut holed = Vec::new();
    for (number, named) in super::GROUND {
        if elsewhere.contains(&number) {
            continue;
        }
        let art = drawn_art::picture(named);
        let is_holed =
            (0..art.height()).any(|y| (0..art.width()).any(|x| art.pixel(x, y)[3] < 253));
        if is_holed {
            holed.push(named);
        }
    }
    assert!(holed.is_empty(), "a hole in {holed:?}");
}
