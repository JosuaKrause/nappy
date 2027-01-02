//! What the bake writes and what the new game reads of it: the compact table read by the painter's own
//! reader says of each picture what `regions.json` says, every number the ground asks for has a picture,
//! and a second bake writes the same bytes.
//!
//! This suite names the painter beside the bake: that the writer and the reader of one form agree is what
//! it is for.

use std::collections::{BTreeMap, BTreeSet};
use std::fs;
use std::path::{Path, PathBuf};

use bake_without_godot::bake::bake;
use bake_without_godot::{membership, page_cuts, shadow};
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
    // Read off the same bake, since one of the whole tree is too dear to make twice.
    the_pages_hold_every_member_and_nothing_else(regions);
    every_picture_and_its_border_lie_on_its_page_and_its_part_on_its_canvas(&folder, regions);
    no_two_pictures_of_a_page_lie_over_each_other(regions);
    every_page_is_full_and_near_square_enough(&folder, regions);
}

/// Carried over from `tests/test_atlas_library.gd`: every member of a page is on it and nothing else is, past what the
/// bake itself puts together or draws.
fn the_pages_hold_every_member_and_nothing_else(regions: &serde_json::Map<String, Value>) {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../..");
    let text = fs::read_to_string(root.join("assets/atlases/membership.json")).unwrap();
    let groups = page_cuts::apply(&root, membership::read(&text, false).unwrap()).unwrap();
    let mut listed = BTreeSet::new();
    for (group, record) in &groups {
        for member in &record.members {
            let name = membership::region_name(member);
            // A page over the limit lies on several, `<page>-2` after `<page>`.
            let on = regions
                .get(&name)
                .and_then(|region| region["group"].as_str());
            let on = on.and_then(|on| on.split('-').next());
            assert_eq!(on, Some(group.as_str()), "{member} is not on its page");
            listed.insert(name);
        }
    }
    assert!(listed.len() > 1000, "only {} members", listed.len());
    // The one picture that is drawn and not read, at the size its shape lays it.
    let oval = &regions[shadow::NAME];
    assert_eq!(
        (oval["size"][0].as_i64(), oval["size"][1].as_i64()),
        (Some(96), Some(96))
    );
    let strangers: Vec<&String> = regions
        .keys()
        .filter(|name| {
            !listed.contains(*name)
                && name.as_str() != shadow::NAME
                && !name.ends_with("_colors")
                && !name.ends_with("_on_the_route")
                && !name.starts_with("tiles/grass_")
                && !name.starts_with("tiles/forest_")
                && name.as_str() != "illustrated/city-edge/mountain_upper"
        })
        .collect();
    assert!(strangers.is_empty(), "no page lists {strangers:?}");
}

/// Carried over from `tests/test_atlas_library.gd`: the pages the tree bakes to are well packed. A page's pictures and
/// the px round each cover at least 52 percent of it and 5 more for each e-fold of their number, at most 90, and its
/// longer side is at most 1.8 times the shorter, or more where one picture fills most of a side.
fn every_page_is_full_and_near_square_enough(
    folder: &Path,
    regions: &serde_json::Map<String, Value>,
) {
    let mut pages: BTreeMap<&str, Vec<(u64, u64)>> = BTreeMap::new();
    for record in regions.values() {
        let side = |i: usize| record["rect"][i].as_u64().unwrap();
        let group = record["group"].as_str().unwrap();
        pages.entry(group).or_default().push((side(2), side(3)));
    }
    for (group, sizes) in pages {
        let (wide, high) = page_size(folder, group);
        let (wide, high) = (f64::from(wide), f64::from(high));
        let bordered: u64 = sizes.iter().map(|&(w, h)| (w + 2) * (h + 2)).sum();
        let bordered = f64::from(u32::try_from(bordered).unwrap());
        let longest = sizes.iter().map(|&(w, h)| w.max(h)).max().unwrap();
        let longest = f64::from(u32::try_from(longest).unwrap());

        let count = f64::from(u32::try_from(sizes.len()).unwrap());
        let floor = (52.0 + 5.0 * count.ln()).clamp(35.0, 90.0);
        let fill = 100.0 * bordered / (wide * high);
        assert!(
            fill >= floor,
            "{group}: {fill:.1} percent filled, under {floor:.1}"
        );
        let aspect = wide.max(high) / wide.min(high);
        let ceiling = (1.0 + longest / bordered.sqrt()).max(1.8);
        assert!(aspect <= ceiling, "{group}: {wide} by {high} px");
    }
}

/// A page's width and height, which stand in its PNG's first chunk, at bytes 16 to 24.
fn page_size(folder: &Path, group: &str) -> (u32, u32) {
    let png = fs::read(folder.join(format!("{group}.png"))).unwrap();
    let word = |at: usize| u32::from_be_bytes(png[at..at + 4].try_into().unwrap());
    (word(16), word(20))
}

/// Carried over from `tests/test_atlas_library.gd`: a region and the px round it lie on its page, and what the page
/// holds of a picture lies on that picture's own canvas. The colors of a page by number are no picture and stand on
/// the page's last rows.
fn every_picture_and_its_border_lie_on_its_page_and_its_part_on_its_canvas(
    folder: &Path,
    regions: &serde_json::Map<String, Value>,
) {
    let mut pages = BTreeMap::new();
    for (name, record) in regions {
        let group = record["group"].as_str().unwrap();
        let (wide, high) = *pages
            .entry(group)
            .or_insert_with(|| page_size(folder, group));
        let n = |key: &str, i: usize| record[key][i].as_i64().unwrap_or(0);
        let (x, y, w, h) = (n("rect", 0), n("rect", 1), n("rect", 2), n("rect", 3));
        let border = i64::from(*name != format!("{group}_colors"));
        assert!(
            x >= border
                && y >= border
                && w > 0
                && h > 0
                && x + w + border <= i64::from(wide)
                && y + h + border <= i64::from(high),
            "{name}: {w} by {h} at {x}, {y} is not on {group}, {wide} by {high}"
        );
        let (left, top) = (n("at", 0), n("at", 1));
        assert!(
            left >= 0 && top >= 0 && left + w <= n("size", 0) && top + h <= n("size", 1),
            "{name}: its part is not on its own canvas"
        );
    }
}

/// Each picture of a page owns itself and the px round it, so no two overlap; but for the pairs the composed list
/// makes one picture of, told by their names: a tile of grass that is a tile of forest too, and the mountain further
/// up, which is the upper part of the mountain's own picture.
fn no_two_pictures_of_a_page_lie_over_each_other(regions: &serde_json::Map<String, Value>) {
    let mut pages: BTreeMap<&str, Vec<([i64; 4], &str)>> = BTreeMap::new();
    for (name, record) in regions {
        let rect = [0, 1, 2, 3].map(|i| record["rect"][i].as_i64().unwrap());
        let group = record["group"].as_str().unwrap();
        pages.entry(group).or_default().push((rect, name));
    }
    let within = |a: [i64; 4], b: [i64; 4]| {
        a[0] >= b[0] && a[1] >= b[1] && a[0] + a[2] <= b[0] + b[2] && a[1] + a[3] <= b[1] + b[3]
    };
    for (page, mut rects) in pages {
        rects.sort_unstable();
        for (at, &(a, name)) in rects.iter().enumerate() {
            // Sorted by the left edge, so past the first that begins beyond this one none can reach it.
            let near = rects[at + 1..]
                .iter()
                .take_while(|(b, _)| b[0] - 1 < a[0] + a[2] + 1);
            for &(b, other) in near {
                let is_apart = b[1] > a[1] + a[3] + 1 || a[1] > b[1] + b[3] + 1;
                let is_one_picture = a == b && is_the_grass_and_the_forest(name, other);
                let is_the_part = |upper: &str, part, whole_name: &str, whole| {
                    upper == "illustrated/city-edge/mountain_upper"
                        && whole_name == "illustrated/city-edge/mountain"
                        && within(part, whole)
                };
                assert!(
                    is_apart
                        || is_one_picture
                        || is_the_part(name, a, other, b)
                        || is_the_part(other, b, name, a),
                    "{page}: {name} {a:?} and {other} {b:?} lie over each other"
                );
            }
        }
    }
}

/// Whether the two names are those of one tile of grass as the grass and as the forest, which share its pictures.
fn is_the_grass_and_the_forest(one: &str, other: &str) -> bool {
    let which =
        |name: &str, stem: &str| name.strip_prefix(stem).and_then(|n| n.parse::<u32>().ok());
    let pair = |grass: &str, forest: &str| {
        let grass = which(grass, "tiles/grass_");
        grass.is_some() && grass == which(forest, "tiles/forest_")
    };
    pair(one, other) || pair(other, one)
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
