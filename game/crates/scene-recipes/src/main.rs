//! The command `tools/game.sh scenes`.

use scene_recipes::cli::{self, SceneFile};
use std::path::Path;
use std::process::ExitCode;
use std::rc::Rc;
use the_game::{Made, run_config, table_of_the_checkout};

/// The files of `scene-recipes/`, by their names.
fn scenes() -> std::io::Result<Vec<SceneFile>> {
    let folder = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../../scene-recipes");
    let mut files = Vec::new();
    for entry in std::fs::read_dir(folder)? {
        let path = entry?.path();
        if path.extension().is_some_and(|end| end == "json")
            && let Some(name) = path.file_stem()
        {
            let name = name.to_string_lossy().into_owned();
            files.push((name, std::fs::read_to_string(&path).ok()));
        }
    }
    files.sort();
    Ok(files)
}

fn main() -> ExitCode {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let config = run_config("");
    let mut made = None;
    let mut play = |scene: &SceneFile| {
        let made = match &made {
            Some(made) => Rc::clone(made),
            None => {
                let new = Rc::new(Made::of(&table_of_the_checkout()).map_err(|why| vec![why])?);
                made.insert(new).clone()
            }
        };
        cli::play_a_scene(scene, &made, &config)
    };
    let answer = scenes().and_then(|known| {
        let says = (
            &mut std::io::stdout().lock() as &mut dyn std::io::Write,
            &mut std::io::stderr().lock() as &mut dyn std::io::Write,
        );
        cli::run(&args, &known, &mut play, says)
    });
    match answer {
        Ok(code) => ExitCode::from(code),
        // The folder cannot be read, or whoever read the answer has gone.
        Err(_) => ExitCode::from(2),
    }
}
