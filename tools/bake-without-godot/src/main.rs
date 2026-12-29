//! The command line: `tools/bake-atlases.sh --without-godot` is the way in.

use std::path::PathBuf;
use std::process::ExitCode;
use std::time::Instant;

const USAGE: &str = "\
usage: bake-without-godot [--help|-h] [--svg] [--root DIR] --into DIR

Bakes every page of DIR/assets/atlases/membership.json without Godot: one PNG a group,
regions.json, pictures.txt (the compact table the new game reads), roof_outlines.json and
bake_manifest.json (what it read, which the check of the sheets holds the tree to), into the folder
named by --into. tools/bake-atlases.sh --without-godot is the way in, and builds this program first.

  --into DIR  the folder the pages go to; it is made when it is missing
  --root DIR  the repository to read (default: the current folder)
  --svg       bake paired pictures from their SVGs, not their illustrated PNGs

  bake-without-godot --root . --into build/bake-without-godot";

struct Arguments {
    root: PathBuf,
    into: PathBuf,
    svg_mode: bool,
}

/// `None` where help was asked for.
fn parse(mut words: impl Iterator<Item = String>) -> Result<Option<Arguments>, String> {
    let (mut root, mut into, mut svg_mode) = (PathBuf::from("."), None, false);
    while let Some(word) = words.next() {
        match word.as_str() {
            "--help" | "-h" => return Ok(None),
            "--svg" => svg_mode = true,
            "--root" | "--into" => {
                let value = words
                    .next()
                    .filter(|v| !v.is_empty() && !v.starts_with("--"))
                    .ok_or_else(|| format!("{word} needs a folder"))?;
                if word == "--root" {
                    root = PathBuf::from(value);
                } else {
                    into = Some(PathBuf::from(value));
                }
            }
            _ => return Err(format!("unknown argument '{word}'")),
        }
    }
    let into = into.ok_or_else(|| "--into is needed".to_owned())?;
    Ok(Some(Arguments {
        root,
        into,
        svg_mode,
    }))
}

fn main() -> ExitCode {
    let words: Vec<String> = std::env::args().skip(1).collect();
    // Help wins over anything else on the line, and does nothing but print.
    if words.iter().any(|w| w == "--help" || w == "-h") {
        println!("{USAGE}");
        return ExitCode::SUCCESS;
    }
    let arguments = match parse(words.into_iter()) {
        Ok(Some(arguments)) => arguments,
        Ok(None) => {
            println!("{USAGE}");
            return ExitCode::SUCCESS;
        }
        Err(problem) => {
            eprintln!("bake-without-godot: {problem}\n\n{USAGE}");
            return ExitCode::from(2);
        }
    };
    let started = Instant::now();
    match bake_without_godot::bake::bake(&arguments.root, &arguments.into, arguments.svg_mode) {
        Ok(done) => {
            println!(
                "bake-without-godot: {} regions over {} pages in {} mode into {}, {} ms",
                done.regions,
                done.pages,
                if arguments.svg_mode { "svg" } else { "png" },
                arguments.into.display(),
                started.elapsed().as_millis()
            );
            ExitCode::SUCCESS
        }
        Err(problem) => {
            eprintln!("bake-without-godot: {problem}");
            ExitCode::FAILURE
        }
    }
}

#[cfg(test)]
mod tests;
