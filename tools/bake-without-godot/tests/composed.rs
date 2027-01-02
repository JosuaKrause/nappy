//! The pictures put together: to the pixel what the old game makes of the same art, under the names the
//! new game asks for, and a bake that lacks one of their sources says which.

use std::collections::BTreeMap;
use std::fs;
use std::path::{Path, PathBuf};

use bake_without_godot::bake::bake;
use bake_without_godot::composed::{self, Composed};
use bake_without_godot::picture::Picture;
use base::CellRect;

/// The old game's pictures, as `game/recordings/bake/ask.sh` writes them.
const ASKED: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/tests/fixtures/composed");

fn root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR")).join("../..")
}

fn png(path: &Path) -> Picture {
    let bytes = fs::read(path).unwrap_or_else(|e| panic!("{}: {e}", path.display()));
    Picture::from_png(&bytes).unwrap()
}

/// The members of the ground that are composed from, by the names they are baked under, read from the art
/// as the bake reads them.
fn members() -> BTreeMap<String, Picture> {
    let art = root().join("art/illustrated");
    let mut members = BTreeMap::new();
    let mut read = |name: String, path: PathBuf| {
        let mut picture = png(&path);
        picture.fix_alpha_edges();
        members.insert(name, picture);
    };
    for layer in [
        "grass_base",
        "grass_feature_a",
        "grass_feature_b",
        "grass_feature_c",
    ] {
        let name = format!("tiles/layers/{layer}");
        let path = art.join(format!("svg-transfer/{name}.png"));
        read(name, path);
    }
    for curb in [
        "curb_n",
        "curb_s",
        "curb_w",
        "curb_e",
        "curb_main_w",
        "curb_main_e",
    ] {
        let path = art.join(format!("ground/{curb}.png"));
        read(format!("illustrated/ground/{curb}"), path);
    }
    read(
        "illustrated/city-edge/mountain".to_owned(),
        art.join("city-edge/mountain.png"),
    );
    members
}

fn made(members: &BTreeMap<String, Picture>) -> Result<Composed, String> {
    composed::make(&root(), |name| members.get(name), false)
}

#[test]
fn the_grass_and_the_yellow_curbs_are_the_old_games_to_the_pixel() {
    let made = made(&members()).unwrap();
    let by_name: BTreeMap<&str, &Picture> = made
        .pictures
        .iter()
        .flat_map(|(names, picture)| names.iter().map(move |name| (name.as_str(), picture)))
        .collect();
    let mut asked = 0;
    for entry in fs::read_dir(ASKED).unwrap() {
        let path = entry.unwrap().path();
        let stem = path.file_stem().unwrap().to_str().unwrap().to_owned();
        let names = if stem.starts_with("grass_") {
            vec![
                format!("tiles/{stem}"),
                format!("tiles/{}", stem.replace("grass", "forest")),
            ]
        } else {
            vec![format!("illustrated/ground/{stem}")]
        };
        for name in names {
            let ours = by_name
                .get(name.as_str())
                .unwrap_or_else(|| panic!("no picture is made under {name}"));
            assert!(**ours == png(&path), "{name} is not the old game's");
        }
        asked += 1;
    }
    // Eight tiles of grass and the six curbs a route may run along: nothing made goes unasked.
    assert_eq!(asked, made.pictures.len());
}

#[test]
fn the_mountain_above_its_foot_is_a_name_for_its_upper_rows() {
    let mut members = members();
    let on_the_page = |members: &BTreeMap<String, Picture>| {
        composed::mountain_above_its_foot(|name| members.get(name))
    };
    assert_eq!(
        on_the_page(&members),
        Ok(Some(composed::Alias {
            name: "illustrated/city-edge/mountain_upper".to_owned(),
            of: "illustrated/city-edge/mountain".to_owned(),
            high: Some(352),
        }))
    );
    let mountain = "illustrated/city-edge/mountain";
    members.insert(mountain.to_owned(), Picture::new(640, 351));
    assert!(on_the_page(&members).unwrap_err().contains(mountain));
    members.remove(mountain);
    assert_eq!(on_the_page(&members), Ok(None), "another page");
}

#[test]
fn a_source_that_is_missing_is_named() {
    for lacking in [
        "tiles/layers/grass_base",
        "tiles/layers/grass_feature_b",
        "illustrated/ground/curb_main_e",
    ] {
        let mut members = members();
        members.remove(lacking);
        let refused = made(&members).unwrap_err();
        assert!(refused.contains(lacking), "{refused}");
    }
}

/// A curb's soft edge is tinted as its solid px are, however faint it is, and keeps how solid it is;
/// what is quite clear keeps its bytes, and so does what lies outside the tinted part.
#[test]
fn every_px_with_anything_drawn_in_it_takes_the_yellow() {
    let mut curb = Picture::new(4, 1);
    curb.data
        .copy_from_slice(&[9, 9, 9, 0, 80, 80, 80, 1, 80, 80, 80, 255, 80, 80, 80, 255]);
    let part = CellRect::new(0, 0, 3, 1);
    let tinted = composed::tinted(&curb, part).data;
    let solid = &tinted[8..11];
    assert_ne!(solid, [80, 80, 80], "the solid px took no color");
    assert_eq!(tinted[..4], [9, 9, 9, 0]);
    assert_eq!(&tinted[4..7], solid);
    assert_eq!([tinted[7], tinted[11]], [1, 255]);
    assert_eq!(tinted[12..], [80, 80, 80, 255]);
}

/// The whole ground of this tree: each new name stands in the table, and the two numbers of the grass share
/// their pixels.
#[test]
fn the_bake_of_the_tree_puts_each_under_its_name_on_the_grounds_page() {
    let into = Path::new(env!("CARGO_TARGET_TMPDIR")).join("composed-tree");
    let _ = fs::remove_dir_all(&into);
    bake(&root(), &into, false).unwrap();
    let table: serde_json::Value =
        serde_json::from_str(&fs::read_to_string(into.join("regions.json")).unwrap()).unwrap();
    let on = |page: &str, name: &str| {
        let region = &table["regions"][name];
        assert_eq!(region["group"], page, "{name}");
        region.clone()
    };
    let region = |name: &str| on("ground", name);
    assert_eq!(region("tiles/grass_5"), region("tiles/forest_5"));
    assert_eq!(
        region("illustrated/ground/curb_n_on_the_route")["size"],
        serde_json::json!([64, 8])
    );
    // Whichever of its page's sheets the mountain is on, what stands above its foot is there too.
    let foot = &table["regions"]["illustrated/city-edge/mountain"];
    let its_page = foot["group"].as_str().unwrap();
    assert!(its_page.starts_with("ground_at_the_edge"), "{its_page}");
    let upper = on(its_page, "illustrated/city-edge/mountain_upper");
    assert_eq!(upper["size"], serde_json::json!([640, 352]));
    assert_eq!(upper["rect"][0], foot["rect"][0]);
    assert_eq!(upper["rect"][1], foot["rect"][1]);

    // What the page holds under a name is the picture made for it.
    let page = png(&into.join("ground.png"));
    let rect: Vec<i32> = serde_json::from_value(region("tiles/grass_5")["rect"].clone()).unwrap();
    let asked = png(&Path::new(ASKED).join("grass_5.png"));
    for y in 0..32 {
        let (on_page, alone) = (page.at(rect[0], rect[1] + y), asked.at(0, y));
        assert_eq!(
            page.data[on_page..on_page + 128],
            asked.data[alone..alone + 128]
        );
    }
}

/// Carried over from `tests/test_visuals.gd`: the grass and the forest, put together from their layers, are floors
/// and cover their cell, each of the eight.
#[test]
fn every_tile_of_grass_put_together_covers_its_cell() {
    let made = made(&members()).unwrap();
    let grass: Vec<_> = made
        .pictures
        .iter()
        .filter(|(names, _)| names.iter().any(|name| name.starts_with("tiles/grass_")))
        .collect();
    assert_eq!(grass.len(), 8);
    for (names, picture) in grass {
        assert!(
            picture.data.iter().skip(3).step_by(4).all(|&a| a >= 253),
            "{names:?}: a hole in it"
        );
    }
}
