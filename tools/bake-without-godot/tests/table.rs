//! What the bake writes and what the new game reads of it: the compact table read by the painter's own
//! reader says of each picture what `regions.json` says, every number the ground asks for has a picture,
//! and a second bake writes the same bytes.
//!
//! This suite names the painter beside the bake: that the writer and the reader of one form agree is what
//! it is for.

use std::collections::BTreeSet;
use std::fs;
use std::path::{Path, PathBuf};

use bake_without_godot::bake::bake;
use base::{Rect, Vec2};
use paint::Pictures;
use painter::Table;
use rows::{ground_kit, ground_tiles};
use serde_json::Value;

/// The numbers of ground the authored set of tiles draws as they are (`atlas-and-ground` lists them).
const WHOLE_SOURCES: [i64; 15] = [
    ground_tiles::ROAD,
    ground_tiles::SIDEWALK,
    ground_tiles::PLAY_POURED,
    ground_tiles::ALLEY,
    ground_tiles::PLAZA,
    ground_tiles::QUIET_SQUARE,
    ground_tiles::COURTYARD,
    ground_tiles::SPOILED,
    ground_tiles::PRECINCT,
    ground_tiles::BULKHEAD,
    ground_tiles::FENCE,
    ground_tiles::MOUNTAIN,
    ground_tiles::MOUNTAIN_FOOT,
    ground_tiles::PLAY_TILES,
    ground_tiles::FENCE_EAST,
];

/// The tree's sheets, baked into a folder of the test's own.
fn baked(name: &str) -> PathBuf {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../..");
    let into = Path::new(env!("CARGO_TARGET_TMPDIR")).join(name);
    let _ = fs::remove_dir_all(&into);
    bake(&root, &into, false).unwrap();
    into
}

fn read(folder: &Path, file: &str) -> String {
    fs::read_to_string(folder.join(file)).unwrap()
}

#[test]
fn the_painter_reads_of_the_compact_table_what_the_whole_one_says() {
    let folder = baked("compact");
    let table = Table::read(&read(&folder, "pictures.txt")).unwrap_or_else(|why| panic!("{why:?}"));
    let whole: Value = serde_json::from_str(&read(&folder, "regions.json")).unwrap();
    let regions = whole["regions"].as_object().unwrap();
    let number = |record: &Value, key: &str, i: usize| record[key][i].as_f64().unwrap_or(0.0);
    let mut left_out = Vec::new();
    for (name, record) in regions {
        let Some(picture) = table.find(name) else {
            left_out.push(name.as_str());
            continue;
        };
        let region = table.region(picture);
        let group = record["group"].as_str().unwrap();
        assert_eq!(table.sheet(region.sheet), Some(group), "{name}");
        let n = |key, i| number(record, key, i);
        let rect = Rect::new(n("rect", 0), n("rect", 1), n("rect", 2), n("rect", 3));
        assert_eq!(region.rect, rect, "{name}");
        assert_eq!(region.at, Vec2::new(n("at", 0), n("at", 1)), "{name}");
        assert_eq!(region.size, Vec2::new(n("size", 0), n("size", 1)), "{name}");
        let by_number = regions.contains_key(&format!("{group}_colors"));
        assert_eq!(region.is_by_number, by_number, "{name}");
    }
    assert_eq!(
        left_out,
        [
            "tiles/layers/grass_base",
            "tiles/layers/grass_feature_a",
            "tiles/layers/grass_feature_b",
            "tiles/layers/grass_feature_c",
        ]
    );
}

/// **The check that says which picture is missing**: every number of ground the new game lays, the grass in
/// each of its eight and each curb with the route's yellow, has a picture in the table the bake writes.
#[test]
fn every_number_of_ground_has_its_picture() {
    let folder = baked("ground-numbers");
    let table = Table::read(&read(&folder, "pictures.txt")).unwrap_or_else(|why| panic!("{why:?}"));
    let mut asked: BTreeSet<(i64, u32)> = WHOLE_SOURCES.iter().map(|&source| (source, 0)).collect();
    for grass in [ground_tiles::GRASS, ground_tiles::FOREST] {
        asked.extend((0..8).map(|which| (grass, which)));
    }
    for picture in ground_kit::names() {
        asked.insert((ground_kit::source_of(picture), 0));
        asked.insert((ground_kit::tinted_source_of(picture), 0));
    }
    let missing: Vec<_> = asked
        .into_iter()
        .filter(|&(source, which)| table.of_the_ground(source, which).is_none())
        .collect();
    assert!(
        missing.is_empty(),
        "no picture for (number, which): {missing:?}"
    );

    let name = |source, which| table.name(table.of_the_ground(source, which).unwrap());
    assert_eq!(name(ground_tiles::GRASS, 3), "tiles/grass_3");
    assert_eq!(name(ground_tiles::FOREST, 7), "tiles/forest_7");
    assert_eq!(
        name(ground_tiles::FENCE, 0),
        "illustrated/city-edge/fence_west"
    );
    assert_eq!(
        name(ground_tiles::MOUNTAIN, 0),
        "illustrated/city-edge/mountain_upper"
    );
    assert_eq!(
        name(ground_tiles::MOUNTAIN_FOOT, 0),
        "illustrated/city-edge/mountain"
    );
    assert_eq!(
        name(ground_kit::tinted_source_of("curb_n"), 0),
        "illustrated/ground/curb_n_on_the_route"
    );
}

#[test]
fn a_second_bake_of_the_tree_writes_the_same_bytes() {
    let (first, second) = (baked("first"), baked("second"));
    let files = |folder: &Path| -> BTreeSet<_> {
        fs::read_dir(folder)
            .unwrap()
            .map(|entry| entry.unwrap().file_name())
            .collect()
    };
    assert_eq!(files(&first), files(&second));
    for file in files(&first) {
        let same = fs::read(first.join(&file)).unwrap() == fs::read(second.join(&file)).unwrap();
        assert!(same, "{} differs", file.display());
    }
}
