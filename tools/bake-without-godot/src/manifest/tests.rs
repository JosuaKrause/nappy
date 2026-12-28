//! What the manifest sums, on a tree made in the build's own folder.

use std::collections::{BTreeMap, BTreeSet};
use std::fs;
use std::path::PathBuf;

use serde_json::Value;

use super::Inputs;
use crate::membership::Group;

fn tree(name: &str) -> PathBuf {
    let root = std::env::temp_dir().join(format!("bake-manifest-{}-{name}", std::process::id()));
    let _ = fs::remove_dir_all(&root);
    for folder in ["art/ui", "art/illustrated/svg-transfer/ui", "deep/er"] {
        fs::create_dir_all(root.join(folder)).unwrap();
    }
    root
}

fn summed(inputs: &Inputs, files: &[&str], svg_mode: bool) -> Value {
    let files: Vec<String> = files.iter().map(|&f| f.to_owned()).collect();
    serde_json::from_str(&inputs.manifest(&files, svg_mode)).unwrap()
}

fn names(manifest: &Value) -> Vec<&str> {
    manifest["inputs"]
        .as_object()
        .unwrap()
        .keys()
        .map(String::as_str)
        .collect()
}

#[test]
fn a_folder_stands_for_its_files_and_a_file_that_is_not_there_for_none() {
    let root = tree("folder");
    fs::write(root.join("deep/a"), "abc").unwrap();
    fs::write(root.join("deep/er/b"), "").unwrap();
    let mut inputs = Inputs::default();
    inputs.add(&root, "deep").unwrap();
    inputs.add(&root, "no/such/file").unwrap();
    let manifest = summed(&inputs, &["ui.png"], false);
    assert_eq!(names(&manifest), ["deep/a", "deep/er/b"]);
    // SHA-1 of "abc", as the check that reads it computes it.
    assert_eq!(
        manifest["inputs"]["deep/a"],
        "a9993e364706816aba3e25717850c26c9cd0d89d"
    );
    assert_eq!(manifest["digest"], "sha1");
    assert_eq!(manifest["mode"], "png");
    assert_eq!(manifest["files"][0], "ui.png");
    fs::remove_dir_all(&root).unwrap();
}

#[test]
fn an_illustrated_picture_is_an_input_of_the_default_mode_alone() {
    let root = tree("members");
    fs::write(root.join("art/ui/a.svg"), "<svg/>").unwrap();
    fs::write(root.join("art/illustrated/svg-transfer/ui/a.png"), "png").unwrap();
    let group = Group {
        extrude: false,
        drawn: false,
        by_number: false,
        members: vec!["art/ui/a.svg".to_owned()],
        whole: BTreeSet::new(),
    };
    let groups = BTreeMap::from([("ui".to_owned(), group)]);
    let of_mode = |svg_mode| {
        let mut inputs = Inputs::default();
        inputs.add_members(&root, &groups, svg_mode).unwrap();
        names(&summed(&inputs, &[], svg_mode))
            .iter()
            .map(|&name| name.to_owned())
            .collect::<Vec<_>>()
    };
    assert_eq!(
        of_mode(false),
        ["art/illustrated/svg-transfer/ui/a.png", "art/ui/a.svg"]
    );
    assert_eq!(of_mode(true), ["art/ui/a.svg"]);
    fs::remove_dir_all(&root).unwrap();
}
