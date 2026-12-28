//! `regions.json` is written as Godot writes it, to the letter.

use std::collections::BTreeMap;
use std::fs;
use std::path::{Path, PathBuf};

use bake_without_godot::bake::{bake, regions_json};
use serde_json::Value;

/// Records cut out of Godot's own table, its bytes as Godot wrote them.
const GODOTS: &str = include_str!("fixtures/godot_regions_sample.json");

#[test]
fn godots_records_are_written_back_to_the_letter() {
    let table: Value = serde_json::from_str(GODOTS).unwrap();
    let pages: BTreeMap<_, _> = table["pages"]
        .as_object()
        .unwrap()
        .iter()
        .map(|(k, v)| (k.clone(), v.clone()))
        .collect();
    let regions = table["regions"].as_object().unwrap().clone();
    assert_eq!(regions_json(false, pages, regions), GODOTS);
}

/// A folder of its own for one test, emptied first.
fn scratch(name: &str) -> PathBuf {
    let folder = Path::new(env!("CARGO_TARGET_TMPDIR")).join(name);
    let _ = fs::remove_dir_all(&folder);
    fs::create_dir_all(folder.join("assets/atlases")).unwrap();
    fs::create_dir_all(folder.join("art/ui")).unwrap();
    folder
}

/// A 6x5 drawing with a 2x2 square at (3, 2), of one color.
fn drawing(color: &str) -> String {
    format!(
        "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"6\" height=\"5\">\
         <rect x=\"3\" y=\"2\" width=\"2\" height=\"2\" fill=\"{color}\"/></svg>"
    )
}

#[test]
fn a_small_tree_bakes_to_the_table_godot_would_write() {
    let root = scratch("small-tree");
    fs::write(root.join("art/ui/red.svg"), drawing("#ff0000")).unwrap();
    fs::write(root.join("art/ui/blue.svg"), drawing("#0000ff")).unwrap();
    fs::write(
        root.join("assets/atlases/membership.json"),
        r#"{"version":1,"groups":{
            "ui":{"members":["art/ui/red.svg","art/ui/blue.svg"],"whole":["art/ui/red.svg"]},
            "gray":{"members":["art/ui/red.svg"],"by_number":true}
        }}"#,
    )
    .unwrap();
    // A name may be on one page only, so the second page is refused and names it.
    let into = root.join("out");
    let refused = bake(&root, &into, false).err().unwrap();
    assert!(
        refused.contains("share the region name 'ui/red'"),
        "{refused}"
    );
    assert!(!into.join("regions.json").exists());

    fs::write(
        root.join("assets/atlases/membership.json"),
        r#"{"version":1,"groups":{
            "ui":{"members":["art/ui/red.svg","art/ui/blue.svg"],"whole":["art/ui/red.svg"]}
        }}"#,
    )
    .unwrap();
    bake(&root, &into, false).unwrap();
    // blue is cut to its square and one empty pixel round it, red is laid whole; the keys are in
    // name order and "at" is left out where a picture begins at its canvas's corner.
    assert_eq!(
        fs::read_to_string(into.join("regions.json")).unwrap(),
        concat!(
            r#"{"mode":"png","pages":{"ui":{"members":2,"padding":"transparent","size":[16,9]}},"#,
            r#""regions":{"ui/blue":{"at":[2,1],"group":"ui","rect":[10,2,4,4],"size":[6,5]},"#,
            r#""ui/red":{"group":"ui","rect":[2,2,6,5],"size":[6,5]}},"version":1}"#,
            "\n"
        )
    );
}

#[test]
fn a_page_by_number_holds_numbers_and_their_colors() {
    let root = scratch("by-number");
    fs::write(root.join("art/ui/red.svg"), drawing("#ff0000")).unwrap();
    fs::write(
        root.join("assets/atlases/membership.json"),
        r#"{"version":1,"groups":{"ui":{"members":["art/ui/red.svg"],"by_number":true}}}"#,
    )
    .unwrap();
    let into = root.join("out");
    bake(&root, &into, false).unwrap();
    let table: Value =
        serde_json::from_str(&fs::read_to_string(into.join("regions.json")).unwrap()).unwrap();
    assert_eq!(table["pages"]["ui"]["size"], serde_json::json!([256, 12]));
    assert_eq!(
        table["regions"]["ui_colors"]["rect"],
        serde_json::json!([0, 8, 256, 4])
    );
}

#[test]
fn only_a_page_an_earlier_bake_listed_is_removed() {
    let root = scratch("orphans");
    fs::write(root.join("art/ui/red.svg"), drawing("#ff0000")).unwrap();
    let list = |group: &str| {
        format!(r#"{{"version":1,"groups":{{"{group}":{{"members":["art/ui/red.svg"]}}}}}}"#)
    };
    let membership = root.join("assets/atlases/membership.json");
    let into = root.join("out");
    fs::write(&membership, list("old")).unwrap();
    bake(&root, &into, false).unwrap();
    fs::write(into.join("kept.png"), b"not the bake's").unwrap();
    fs::write(&membership, list("new")).unwrap();
    bake(&root, &into, false).unwrap();
    assert!(!into.join("old.png").exists());
    assert!(into.join("new.png").exists());
    assert!(into.join("kept.png").exists());
}

#[test]
fn a_failed_bake_leaves_the_last_one_as_it_was() {
    let root = scratch("failed");
    fs::write(root.join("art/ui/red.svg"), drawing("#ff0000")).unwrap();
    fs::write(root.join("art/ui/blue.svg"), drawing("#0000ff")).unwrap();
    fs::write(
        root.join("assets/atlases/membership.json"),
        r#"{"version":1,"groups":{
            "a":{"members":["art/ui/red.svg"]},
            "b":{"members":["art/ui/blue.svg"]}
        }}"#,
    )
    .unwrap();
    let into = root.join("out");
    bake(&root, &into, false).unwrap();
    let folder = || -> BTreeMap<String, Vec<u8>> {
        fs::read_dir(&into)
            .unwrap()
            .map(|entry| {
                let entry = entry.unwrap();
                let name = entry.file_name().into_string().unwrap();
                (name, fs::read(entry.path()).unwrap())
            })
            .collect()
    };
    let before = folder();
    // The first page would change; the second cannot be painted.
    fs::write(root.join("art/ui/red.svg"), drawing("#00ff00")).unwrap();
    fs::write(
        root.join("art/ui/blue.svg"),
        "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"6\" height=\"5\"><text>b</text></svg>",
    )
    .unwrap();
    let refused = bake(&root, &into, false).err().unwrap();
    assert!(
        refused.contains("art/ui/blue.svg") && refused.contains("<text>"),
        "{refused}"
    );
    assert_eq!(folder(), before);
}

/// A page that cannot take its name stops the bake with some pages new and some old. No table is left
/// to read them by, neither the old one nor the new, and nothing written beside them stays.
#[test]
fn a_bake_that_fails_as_the_pages_take_their_names_leaves_no_table() {
    let root = scratch("failed-rename");
    fs::write(root.join("art/ui/red.svg"), drawing("#ff0000")).unwrap();
    fs::write(root.join("art/ui/blue.svg"), drawing("#0000ff")).unwrap();
    fs::write(
        root.join("assets/atlases/membership.json"),
        r#"{"version":1,"groups":{
            "a":{"members":["art/ui/red.svg"]},
            "b":{"members":["art/ui/blue.svg"]}
        }}"#,
    )
    .unwrap();
    let into = root.join("out");
    bake(&root, &into, false).unwrap();
    let tables = [
        "regions.json",
        "pictures.txt",
        "roof_outlines.json",
        "bake_manifest.json",
    ];
    for table in tables {
        assert!(into.join(table).exists(), "{table}");
    }
    let old = fs::read(into.join("a.png")).unwrap();
    // A folder with something in it, where the second page is to go.
    fs::remove_file(into.join("b.png")).unwrap();
    fs::create_dir_all(into.join("b.png/in-the-way")).unwrap();
    fs::write(root.join("art/ui/red.svg"), drawing("#00ff00")).unwrap();

    let refused = bake(&root, &into, false).err().unwrap();
    assert!(refused.contains("b.png"), "{refused}");
    assert_ne!(
        fs::read(into.join("a.png")).unwrap(),
        old,
        "the first page took its name"
    );
    for table in tables {
        assert!(
            !into.join(table).exists(),
            "{table} beside pages of another bake"
        );
    }
    let beside: Vec<_> = fs::read_dir(&into)
        .unwrap()
        .map(|entry| entry.unwrap().file_name().into_string().unwrap())
        .filter(|name| name.starts_with(".new-"))
        .collect();
    assert_eq!(beside, Vec::<String>::new());
}

/// The whole table against Godot's bake of this very tree, where there is one:
/// `NAPPY_GODOT_BAKE=<folder> cargo test -- --ignored`. What the old game puts together as it starts is
/// on no page of Godot's (`composed.rs`): those names are left out, and the page that holds them is
/// taller and holds more.
#[test]
#[ignore = "needs Godot's bake of this tree"]
fn the_tree_bakes_to_godots_table() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../..");
    let godots = std::env::var_os("NAPPY_GODOT_BAKE")
        .map_or_else(|| root.join("assets/atlases/baked"), PathBuf::from);
    let into = Path::new(env!("CARGO_TARGET_TMPDIR")).join("whole-tree");
    bake(&root, &into, false).unwrap();
    let read = |folder: &Path| -> Value {
        serde_json::from_str(&fs::read_to_string(folder.join("regions.json")).unwrap()).unwrap()
    };
    let (mut ours, theirs) = (read(&into), read(&godots));
    ours["regions"].as_object_mut().unwrap().retain(|name, _| {
        !(name.starts_with("tiles/grass_")
            || name.starts_with("tiles/forest_")
            || name.ends_with("_on_the_route")
            || name == "illustrated/city-edge/mountain_upper")
    });
    ours["pages"]["ground"] = theirs["pages"]["ground"].clone();
    assert!(ours == theirs, "regions.json differs");
}
