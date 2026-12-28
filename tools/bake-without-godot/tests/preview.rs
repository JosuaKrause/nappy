//! The preview's program as it is run: what it prints about a drawing Godot reads otherwise.

use std::fs;
use std::process::Command;

#[test]
fn a_drawing_godot_reads_otherwise_is_rendered_and_said() {
    let folder = std::env::temp_dir().join(format!("svg-preview-run-{}", std::process::id()));
    fs::create_dir_all(&folder).unwrap();
    let drawing = |name: &str, paint: &str| {
        let file = folder.join(name);
        let source = format!(
            "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"4\" height=\"4\">\
             <rect width=\"4\" height=\"4\" fill=\"{paint}\"/></svg>"
        );
        fs::write(&file, source).unwrap();
        file
    };
    let run = Command::new(env!("CARGO_BIN_EXE_svg-preview"))
        .arg("--out")
        .arg(&folder)
        .args(["--scale", "1"])
        .arg(drawing("plain.svg", "#c04030"))
        .arg(drawing("spaced.svg", "rgb(200 60 40)"))
        .output()
        .unwrap();
    let said = String::from_utf8(run.stdout).unwrap();
    assert!(run.status.success(), "{said}");
    let notes: Vec<&str> = said.lines().filter(|l| l.starts_with("note: ")).collect();
    assert_eq!(notes.len(), 1, "{said}");
    assert!(
        notes[0].contains("spaced.svg") && notes[0].contains("`fill: rgb(200 60 40)`"),
        "{said}"
    );
    assert!(folder.join("spaced@1x.png").is_file());
    fs::remove_dir_all(&folder).unwrap();
}
