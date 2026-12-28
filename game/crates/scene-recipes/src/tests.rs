use super::*;
use base::StreetLattice;
use base::city_sizes::CitySizes;
use std::rc::Rc;

/// A fake of the part `rigs`: it reads every script but the one a test calls no walk.
pub(crate) struct AnyWalk;

impl WalkWords for AnyWalk {
    fn reads(&self, script: &str) -> bool {
        script != "no walk"
    }
}

pub(crate) fn catalogue() -> EventCatalogue {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice)
}

/// Every recipe in the repository, by its file's name.
pub(crate) fn shipped() -> Vec<(String, String)> {
    let folder = concat!(env!("CARGO_MANIFEST_DIR"), "/../../../scene-recipes");
    let mut files: Vec<(String, String)> = std::fs::read_dir(folder)
        .expect("the recipes' folder is in the repository")
        .map(|entry| entry.expect("a file of it").path())
        .filter(|path| path.extension().is_some_and(|end| end == "json"))
        .map(|path| {
            let name = path.display().to_string();
            (
                name,
                std::fs::read_to_string(&path).expect("a recipe's text"),
            )
        })
        .collect();
    files.sort();
    files
}

fn read(text: &str, args: &[&str]) -> Result<Recipe, Vec<String>> {
    let args: Vec<String> = args.iter().map(|&arg| arg.to_owned()).collect();
    Recipe::read(&catalogue(), &AnyWalk, "a.json", Some(text), &args)
}

const SMALL: &str = r#"{"version": 1, "name": "small", "seed": 1, "extent": {"scope": "full"},
    "city": {"context_seed": 2}, "setup": {}, "playback": {}}"#;

#[test]
fn every_recipe_of_the_repository_is_read() {
    let recipes = shipped();
    assert!(!recipes.is_empty(), "there are recipes to read");
    for (path, text) in recipes {
        for args in [&[][..], &["--recipe-mode", "scripted"]] {
            if let Err(errors) = read(&text, args) {
                panic!("{path}: {errors:?}");
            }
        }
    }
}

#[test]
fn a_file_that_is_no_recipe_is_refused_at_the_door() {
    let rows = catalogue();
    let unread = Recipe::read(&rows, &AnyWalk, "gone.json", None, &[]);
    assert_eq!(unread.unwrap_err(), ["recipe.file: cannot read gone.json"]);
    let broken = read("{\n\"name\": }", &[]).unwrap_err();
    assert!(broken[0].starts_with("recipe.json: line 1: "), "{broken:?}");
    let list = read("[1]", &[]).unwrap_err();
    assert_eq!(list, ["recipe.schema: root must be an object"]);
}

#[test]
fn the_mode_and_the_flags_of_the_command_line_are_held_to_the_recipe() {
    let free = read(SMALL, &[]).expect("free play");
    assert!(!free.is_scripted() && !free.drafts());
    let scripted = read(SMALL, &["--recipe-mode", "scripted"]).expect("scripted");
    assert!(scripted.is_scripted());
    let cases: [(&[&str], &str); 7] = [
        (
            &["--day"],
            "arguments: --day conflicts with recipe-owned setup/playback",
        ),
        (
            &["--recipe-mode"],
            "--recipe-mode requires free or scripted",
        ),
        (
            &["--recipe-mode", "slow"],
            "--recipe-mode must be free or scripted",
        ),
        (
            &["--after"],
            "free play cannot have scripted input or a capture deadline",
        ),
        (
            &["--screenshot"],
            "free play cannot have scripted input or a capture deadline",
        ),
        (
            &["--recipe-draft"],
            "--recipe-draft walks the recipe's own route, so it needs --recipe-mode scripted",
        ),
        (
            &["--recipe-mode", "--x"],
            "--recipe-mode requires free or scripted",
        ),
    ];
    for (args, said) in cases {
        let errors = read(SMALL, args).expect_err(said);
        assert!(
            errors.iter().any(|error| error == said),
            "{said}: {errors:?}"
        );
    }
    assert_eq!(OWNED_FLAGS.len(), {
        let all: Vec<String> = OWNED_FLAGS
            .iter()
            .flat_map(|flag| read(SMALL, &[flag]).expect_err("an owned flag"))
            .filter(|error| error.starts_with("arguments: "))
            .collect();
        all.len()
    });
}

#[test]
fn a_draft_run_plays_without_the_stretch_it_writes() {
    let text = shipped()
        .into_iter()
        .find(|(path, _)| path.ends_with("task-06-note.json"))
        .expect("day 6's scene")
        .1;
    let drafted =
        read(&text, &["--recipe-draft", "--recipe-mode", "scripted"]).expect("a draft run");
    assert!(drafted.drafts());
    assert!(drafted.played().get("stretch").is_none());
    assert!(drafted.written().get("stretch").is_some());
}
