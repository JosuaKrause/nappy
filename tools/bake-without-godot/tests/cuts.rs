//! The pages the new game's bake cuts out of the list's groups, on small made-up lists, and on the
//! shipped list for what a cut may never do to it: drop a picture or lay one twice.

use std::collections::BTreeMap;
use std::fs;
use std::path::{Path, PathBuf};

use bake_without_godot::bake::bake;
use bake_without_godot::membership::{self, Group};
use bake_without_godot::page_cuts::{apply, limit};
use serde_json::Value;

/// A tree of its own for one test with `cuts` as its file of cuts.
fn tree(name: &str, cuts: &str) -> PathBuf {
    let root = Path::new(env!("CARGO_TARGET_TMPDIR")).join(format!("cuts-{name}"));
    let _ = fs::remove_dir_all(&root);
    fs::create_dir_all(root.join("tools/bake-without-godot")).unwrap();
    fs::write(root.join("tools/bake-without-godot/cuts.json"), cuts).unwrap();
    root
}

const LIST: &str = r#"{"version":1,"groups":{
    "people":{"members":["art/men/old/a.png","art/men/police/a.png","art/men/police/b.png"],
        "whole":["art/men/police/b.png","art/men/old/a.png"]},
    "shades":{"members":["art/shade/old.png","art/shade/police.png"]},
    "ground":{"members":["art/ground/a.png","art/ground/b.png"],"padding":"extrude"},
    "water":{"members":["art/water/a.png"],"by_number":true}
}}"#;

fn groups() -> BTreeMap<String, Group> {
    membership::read(LIST, false).unwrap()
}

fn members(groups: &BTreeMap<String, Group>, page: &str) -> Vec<String> {
    groups[page].members.clone()
}

#[test]
fn a_page_takes_what_begins_so_from_every_group_and_the_rest_stays() {
    let root = tree(
        "takes",
        r#"{"version":1,"pages":{"police":["art/men/police/","art/shade/police"]}}"#,
    );
    let cut = apply(&root, groups()).unwrap();
    assert_eq!(
        members(&cut, "police"),
        [
            "art/men/police/a.png",
            "art/men/police/b.png",
            "art/shade/police.png"
        ]
    );
    assert_eq!(members(&cut, "people"), ["art/men/old/a.png"]);
    assert_eq!(members(&cut, "shades"), ["art/shade/old.png"]);
    // What is laid with its whole canvas stays so, where it goes and where it stays.
    let whole = |page: &str| cut[page].whole.iter().cloned().collect::<Vec<_>>();
    assert_eq!(whole("police"), ["art/men/police/b.png"]);
    assert_eq!(whole("people"), ["art/men/old/a.png"]);
    let police = &cut["police"];
    assert!(!police.extrude && !police.drawn && !police.by_number);
}

#[test]
fn a_page_cut_off_pictures_that_repeat_their_edge_repeats_it_too() {
    let root = tree(
        "extrude",
        r#"{"version":1,"pages":{"second":["art/ground/b"]}}"#,
    );
    let cut = apply(&root, groups()).unwrap();
    assert!(cut["second"].extrude);
}

#[test]
fn a_tree_without_the_file_is_baked_as_the_list_says() {
    let root = tree("without", "");
    fs::remove_file(root.join("tools/bake-without-godot/cuts.json")).unwrap();
    let cut = apply(&root, groups()).unwrap();
    assert_eq!(
        cut.keys().collect::<Vec<_>>(),
        groups().keys().collect::<Vec<_>>()
    );
}

#[test]
fn a_cut_the_list_cannot_give_is_refused_and_named() {
    let refused = |cuts: &str, says: &str| {
        let why = apply(&tree("refused", cuts), groups()).err();
        let why = why.unwrap_or_else(|| panic!("{cuts} was taken"));
        assert!(why.contains(says), "{cuts}: {why}");
    };
    let one = |pages: &str| format!(r#"{{"version":1,"pages":{{{pages}}}}}"#);
    refused("{", "not valid JSON");
    refused(r#"{"version":2,"pages":{}}"#, "version 1");
    refused(r#"{"version":1}"#, "names no pages");
    refused(&one(r#""x":[]"#), "x is no list");
    refused(&one(r#""x":"art/""#), "x is no list");
    refused(&one(r#""x":[1]"#), "x is no list");
    refused(
        &one(r#""shades":["art/men/police/"]"#),
        "shades is the name of a page already",
    );
    refused(&one(r#""x":["art/men/robber/"]"#), "art/men/robber/");
    // What one page took is no longer there for another.
    refused(
        &one(r#""x":["art/men/police/"],"y":["art/men/police/a"]"#),
        "y names art/men/police/a",
    );
    refused(&one(r#""x":["art/water/"]"#), "by number");
    refused(
        &one(r#""x":["art/men/police/","art/ground/a"]"#),
        "two kinds of padding",
    );
}

/// The men of one page can each have a page of their own.
#[test]
fn a_page_of_which_nothing_is_left_is_gone() {
    let root = tree("emptied", r#"{"version":1,"pages":{"x":["art/shade/"]}}"#);
    let cut = apply(&root, groups()).unwrap();
    assert_eq!(
        members(&cut, "x"),
        ["art/shade/old.png", "art/shade/police.png"]
    );
    assert!(!cut.contains_key("shades"));
}

/// The root of a small tree with a red and a blue picture of the screens, and `cuts` as its file of cuts.
fn two_colors(name: &str, cuts: &str) -> PathBuf {
    let root = tree(name, cuts);
    fs::create_dir_all(root.join("assets/atlases")).unwrap();
    fs::create_dir_all(root.join("art/ui")).unwrap();
    for color in ["red", "blue"] {
        let drawing = format!(
            "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"6\" height=\"5\">\
             <rect x=\"3\" y=\"2\" width=\"2\" height=\"2\" fill=\"{color}\"/></svg>"
        );
        fs::write(root.join(format!("art/ui/{color}.svg")), drawing).unwrap();
    }
    fs::write(
        root.join("assets/atlases/membership.json"),
        r#"{"version":1,"groups":{"ui":{"members":["art/ui/red.svg","art/ui/blue.svg"]}}}"#,
    )
    .unwrap();
    root
}

#[test]
fn the_bake_writes_each_picture_of_a_cut_on_its_page() {
    let root = two_colors("baked", r#"{"version":1,"pages":{"reds":["art/ui/red"]}}"#);
    let into = root.join("out");
    bake(&root, &into, false).unwrap();
    let table = fs::read_to_string(into.join("regions.json")).unwrap();
    let table: Value = serde_json::from_str(&table).unwrap();
    assert_eq!(table["regions"]["ui/red"]["group"], "reds");
    assert_eq!(table["regions"]["ui/blue"]["group"], "ui");
    assert!(into.join("reds.png").is_file());
}

/// The rule itself is `page_limit.rs`'s, whose tests weigh made-up pages: here the bake weighs the file it would write.
#[test]
fn a_page_whose_file_is_over_the_limit_is_baked_as_several() {
    let pages = |name: &str, bytes: usize, kits: &str| {
        let limit = format!(r#""limit":{{"bytes":{bytes},"kits":{{{kits}}}}}"#);
        let root = two_colors(name, &format!(r#"{{"version":1,"pages":{{}},{limit}}}"#));
        let into = root.join("out");
        bake(&root, &into, false).unwrap();
        let table = fs::read_to_string(into.join("regions.json")).unwrap();
        let table: Value = serde_json::from_str(&table).unwrap();
        let of = |picture: &str| {
            table["regions"][picture]["group"]
                .as_str()
                .unwrap()
                .to_owned()
        };
        let file = fs::metadata(into.join("ui.png")).unwrap().len();
        assert_eq!(into.join("ui-2.png").is_file(), of("ui/red") == "ui-2");
        (of("ui/blue"), of("ui/red"), usize::try_from(file).unwrap())
    };
    let kit = r#""art/ui/":1"#;
    let (blue, red, file) = pages("roomy", 1_000_000, kit);
    assert_eq!((blue.as_str(), red.as_str()), ("ui", "ui"));
    let (blue, red, _) = pages("just", file, kit);
    assert_eq!((blue.as_str(), red.as_str()), ("ui", "ui"));
    let (blue, red, _) = pages("tight", file - 1, kit);
    assert_eq!((blue.as_str(), red.as_str()), ("ui", "ui-2"));
    let (blue, red, _) = pages("one-thing", file - 1, "");
    assert_eq!((blue.as_str(), red.as_str()), ("ui", "ui"));
}

#[test]
fn a_limit_that_cannot_be_read_is_refused() {
    for (said, why) in [
        (r#"{"kits":{}}"#, "bytes"),
        (r#"{"bytes":-1,"kits":{}}"#, "bytes"),
        (r#"{"bytes":9}"#, "kits"),
        (r#"{"bytes":9,"kits":{"art/ui/":0}}"#, "kits"),
        (r#"{"bytes":9,"kits":["art/ui/"]}"#, "kits"),
    ] {
        let root = tree(
            "limit",
            &format!(r#"{{"version":1,"pages":{{}},"limit":{said}}}"#),
        );
        let refused = limit(&root).unwrap_err();
        assert!(refused.contains(why), "{said}: {refused}");
    }
    assert!(
        limit(&tree("no-limit", r#"{"version":1,"pages":{}}"#))
            .unwrap()
            .is_none()
    );
}

/// A kit no picture lies in is a folder that was moved, whose things would be one from then on.
#[test]
fn every_kit_of_the_shipped_limit_is_there() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../..");
    let list = fs::read_to_string(root.join("assets/atlases/membership.json")).unwrap();
    for kit in limit(&root).unwrap().expect("there is one").kits.keys() {
        assert!(list.contains(&format!("\"{kit}")), "{kit}");
    }
}

/// The list and the cuts the page is made of, in both bakes.
#[test]
fn the_shipped_cuts_move_pictures_and_neither_drop_nor_double_one() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../..");
    let list = fs::read_to_string(root.join("assets/atlases/membership.json")).unwrap();
    assert!(root.join("tools/bake-without-godot/cuts.json").is_file());
    let all = |groups: &BTreeMap<String, Group>| {
        let mut all: Vec<String> = groups
            .values()
            .flat_map(|group| group.members.clone())
            .collect();
        all.sort();
        all
    };
    for svg_mode in [false, true] {
        let as_listed = membership::read(&list, svg_mode).unwrap();
        let cut = apply(&root, membership::read(&list, svg_mode).unwrap()).unwrap();
        assert!(cut.len() > as_listed.len());
        assert_eq!(all(&cut), all(&as_listed));
    }
}
