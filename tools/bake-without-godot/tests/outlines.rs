//! The outlines of what stands on a roof, held to what the engine traces: `fixtures/roof_outlines.txt` is
//! the lines `outline` of the recording `game/recordings/houses/outlines.gd` makes of the old game, one a
//! picture: its name, its size, and its outlines, the numbers of one split by commas and two by semicolons.

use std::collections::BTreeMap;
use std::fs;
use std::path::{Path, PathBuf};

use bake_without_godot::bake::bake;
use bake_without_godot::outlines;
use bake_without_godot::picture::Picture;

const ENGINE: &str = include_str!("fixtures/roof_outlines.txt");

fn root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join("../..")
}

fn engines() -> BTreeMap<String, Vec<Vec<i32>>> {
    ENGINE
        .lines()
        .map(|line| {
            let words: Vec<&str> = line.split(' ').collect();
            let outlines = words[3]
                .split(';')
                .map(|outline| outline.split(',').map(|n| n.parse().unwrap()).collect())
                .collect();
            (words[1].to_owned(), outlines)
        })
        .collect()
}

/// **The one difference from the engine.** The station's stack is the only picture of the record drawn from
/// an SVG. Its two slanted sides step one px outward where the covered share of a px passes half, and the
/// bake's painter passes it a row before the engine's does: at the row the left side steps the engine's
/// solidness is 123 to 125 of 255 and the bake's 128 or more. So four steps, three on the left and one on
/// the right, stand one row higher: these corners of its one outline, counted from 0.
const STACK: &str = "buildings/power_station_stack";
const CORNERS_A_PX_HIGHER: [usize; 8] = [6, 7, 8, 9, 10, 11, 28, 29];

#[test]
fn what_the_bake_writes_is_what_the_engine_traces() {
    let into = Path::new(env!("CARGO_TARGET_TMPDIR")).join("outlines-tree");
    let _ = fs::remove_dir_all(&into);
    bake(&root(), &into, false).unwrap();
    let written: serde_json::Value =
        serde_json::from_str(&fs::read_to_string(into.join("roof_outlines.json")).unwrap())
            .unwrap();
    let written: BTreeMap<String, Vec<Vec<i32>>> =
        serde_json::from_value(written["roof_outlines"].clone()).unwrap();
    let mut engines = engines();
    for corner in CORNERS_A_PX_HIGHER {
        engines.get_mut(STACK).unwrap()[0][corner * 2 + 1] -= 1;
    }
    assert_eq!(
        written.keys().collect::<Vec<_>>(),
        engines.keys().collect::<Vec<_>>()
    );
    for (name, outlines) in &engines {
        assert_eq!(&written[name], outlines, "{name}");
    }
}

/// A picture whose solid px are those marked `#`.
fn drawn(rows: &[&str]) -> Picture {
    let mut picture = Picture::new(rows[0].len() as i32, rows.len() as i32);
    for (i, px) in rows.concat().chars().enumerate() {
        picture.data[i * 4 + 3] = if px == '#' { 255 } else { 127 };
    }
    picture
}

#[test]
fn a_patch_is_walked_round_from_its_first_px() {
    let found = outlines::traced(&drawn(&["....", ".##.", ".##.", "...."]));
    assert_eq!(found, [[1, 3, 3, 3, 3, 1, 1, 1]]);
}

#[test]
fn two_patches_have_an_outline_each_and_a_slant_is_straightened() {
    assert_eq!(outlines::traced(&drawn(&["#..#", "#..#"])).len(), 2);
    let stairs = [
        "#.......", "##......", "###.....", "####....", "#####...", "######..", "#######.",
        "########",
    ];
    let found = outlines::traced(&drawn(&stairs));
    assert!(found[0].len() <= 10, "{found:?}");
}

#[test]
fn a_picture_that_is_missing_is_named() {
    let solid = drawn(&["##", "##"]);
    let refused = outlines::record(|name| {
        (name != "illustrated/roof-equipment/water_tank").then_some(&solid)
    })
    .unwrap_err();
    assert!(refused.contains("roof-equipment/water_tank"), "{refused}");
}
