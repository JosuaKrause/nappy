//! SVG drawings rendered by the bake's own painter at chosen scales: `tools/svg-preview.sh` is the
//! way in, and puts rulers round each render.
//!
//! What one looks at is what is baked: the same reader and painter (`svg.rs`), and the same filling
//! in of the colors of clear edges, so that at scale 1 the picture is the one on its page.
//!
//! Replaces `tools/svg_preview_render.gd`.

use std::path::{Path, PathBuf};
use std::process::ExitCode;

use bake_without_godot::picture::{Picture, write_png};
use bake_without_godot::svg::rasterize_at;

mod godot;

const USAGE: &str = "\
usage: svg-preview [--help|-h] --out DIR --scale N [--scale N]... FILE.svg...

Writes DIR/<name>@<N>x.png for each FILE and each scale, painted as the bake without Godot paints
it. tools/svg-preview.sh is the way in, and builds this program first.

  --out DIR   the folder the pictures go to, which has to be there
  --scale N   pixels per asset unit, named in the file as it is written here";

#[derive(Debug, PartialEq)]
struct Arguments {
    out: PathBuf,
    /// Each scale as written and as a number.
    scales: Vec<(String, f32)>,
    files: Vec<PathBuf>,
}

/// `None` where help was asked for.
fn parse(words: &[String]) -> Result<Option<Arguments>, String> {
    if words.iter().any(|word| word == "--help" || word == "-h") {
        return Ok(None);
    }
    let (mut out, mut scales, mut files) = (None, Vec::new(), Vec::new());
    let mut words = words.iter();
    while let Some(word) = words.next() {
        match word.as_str() {
            "--out" => {
                let value = words.next().filter(|v| !v.is_empty());
                out = Some(PathBuf::from(value.ok_or("--out needs a folder")?));
            }
            "--scale" => {
                let value = words.next().ok_or("--scale needs a number")?;
                let number = value
                    .parse::<f32>()
                    .ok()
                    .filter(|n| n.is_finite() && *n > 0.0)
                    .ok_or_else(|| format!("--scale must be a positive number, got: {value}"))?;
                scales.push((value.clone(), number));
            }
            _ if word.starts_with('-') => return Err(format!("unknown argument '{word}'")),
            _ => files.push(PathBuf::from(word)),
        }
    }
    let out = out.ok_or("--out is needed")?;
    if scales.is_empty() || files.is_empty() {
        return Err("a scale and a file are needed".to_owned());
    }
    Ok(Some(Arguments { out, scales, files }))
}

/// Renders one file at one scale into the folder, and answers where and how large.
fn render(out: &Path, file: &Path, label: &str, scale: f32) -> Result<(PathBuf, Picture), String> {
    let source = std::fs::read_to_string(file).map_err(|e| e.to_string())?;
    let mut picture = rasterize_at(&source, scale)?;
    picture.fix_alpha_edges();
    let name = file.file_stem().ok_or("it has no name")?.to_string_lossy();
    let to = out.join(format!("{name}@{label}x.png"));
    write_png(
        &to,
        picture.width,
        picture.height,
        png::ColorType::Rgba,
        &picture.data,
    )?;
    Ok((to, picture))
}

fn main() -> ExitCode {
    let words: Vec<String> = std::env::args().skip(1).collect();
    let arguments = match parse(&words) {
        Ok(Some(arguments)) => arguments,
        Ok(None) => {
            println!("{USAGE}");
            return ExitCode::SUCCESS;
        }
        Err(problem) => {
            eprintln!("svg-preview: {problem}\n\n{USAGE}");
            return ExitCode::from(2);
        }
    };
    let mut failed = false;
    for file in &arguments.files {
        // A file that cannot be read is told by the render below.
        let source = std::fs::read_to_string(file).unwrap_or_default();
        for written in godot::not_read_by_godot(&source) {
            println!(
                "note: {}: Godot's reader does not read `{written}` and paints black there, or \
                 nothing, so the old game shows it otherwise than this picture",
                file.display()
            );
        }
        for (label, scale) in &arguments.scales {
            match render(&arguments.out, file, label, *scale) {
                Ok((to, picture)) => println!(
                    "rendered {} {}x{}",
                    to.display(),
                    picture.width,
                    picture.height
                ),
                Err(problem) => {
                    eprintln!(
                        "SVG render failed: {}: {problem}\n  The bake without Godot stops at this \
                         drawing. Godot's reader is more forgiving and may draw it all the same, \
                         without what is named above.",
                        file.display()
                    );
                    failed = true;
                    break;
                }
            }
        }
    }
    if failed {
        ExitCode::FAILURE
    } else {
        ExitCode::SUCCESS
    }
}

#[cfg(test)]
mod tests;
