//! What a bake read and what it wrote, `bake_manifest.json`, which `tools/bake-atlases.sh --check`
//! holds the tree to without building or starting this program.
//!
//! It has the form of the one `tools/bake_atlases.gd` writes, so that one check reads both, but for
//! its `digest`: the sums are SHA-1, which are enough to see that a file has changed.
//!
//! **Every input is summed before the bake reads it**, so that a file changed while the bake runs
//! has another sum on disk than in the manifest and the next check bakes again.

use std::collections::BTreeMap;
use std::fs;
use std::io::ErrorKind;
use std::path::Path;

use serde_json::json;

use crate::composed;
use crate::membership::{self, Group};

/// The manifest's file, in the folder of the pages.
pub const FILE: &str = "bake_manifest.json";

/// What decides the pictures beside the pages' own: this program, the two contracts of the game it
/// composes pictures with, the font of the letters and the recipe of the grass. A folder stands for
/// every file in it.
const DECIDES: [&str; 11] = [
    "tools/bake-without-godot/Cargo.toml",
    "tools/bake-without-godot/Cargo.lock",
    "tools/bake-without-godot/cuts.json",
    "tools/bake-without-godot/src",
    "game/crates/base/Cargo.toml",
    "game/crates/base/src",
    "game/crates/rows/Cargo.toml",
    "game/crates/rows/src",
    "game/crates/rows/data",
    "game/fonts/open-sans/OpenSans-SemiBold.ttf",
    composed::RECIPE,
];

/// The sum of each file read, by its path below the repository.
#[derive(Debug, Default)]
pub struct Inputs(BTreeMap<String, String>);

impl Inputs {
    /// Sums the file at `path` below `root`, if there is one: a tree that lacks a file the bake
    /// needs fails as it is read, and one that may lack it, the cuts, is baked without.
    ///
    /// # Errors
    /// Says why a file or folder that is there cannot be read.
    pub fn add(&mut self, root: &Path, path: &str) -> Result<(), String> {
        let fail = |e: std::io::Error| format!("cannot read {path}: {e}");
        let full = root.join(path);
        if full.is_dir() {
            for entry in fs::read_dir(&full).map_err(fail)? {
                let name = entry.map_err(fail)?.file_name();
                self.add(root, &format!("{path}/{}", name.to_string_lossy()))?;
            }
            return Ok(());
        }
        match fs::read(&full) {
            Ok(bytes) => {
                let sum = sha1_smol::Sha1::from(bytes).digest().to_string();
                self.0.insert(path.to_owned(), sum);
                Ok(())
            }
            Err(e) if e.kind() == ErrorKind::NotFound => Ok(()),
            Err(e) => Err(fail(e)),
        }
    }

    /// Sums what decides every bake, but for the list of the pages, which `add` takes first.
    ///
    /// # Errors
    /// As `add`.
    pub fn add_what_decides(&mut self, root: &Path) -> Result<(), String> {
        DECIDES.iter().try_for_each(|path| self.add(root, path))
    }

    /// Sums every member's picture, and the illustrated PNG that stands in for it where the mode
    /// takes one and there is one.
    ///
    /// # Errors
    /// As `add`.
    pub fn add_members(
        &mut self,
        root: &Path,
        groups: &BTreeMap<String, Group>,
        svg_mode: bool,
    ) -> Result<(), String> {
        for member in groups.values().flat_map(|group| &group.members) {
            self.add(root, member)?;
            if let Some(illustrated) = membership::illustrated_path(member).filter(|_| !svg_mode) {
                self.add(root, &illustrated)?;
            }
        }
        Ok(())
    }

    /// The manifest's text: `files` are what the bake wrote beside it, by name, so that the same
    /// tree bakes the same manifest into any folder.
    #[must_use]
    pub fn manifest(&self, files: &[String], svg_mode: bool) -> String {
        let manifest = json!({
            "version": 1,
            "mode": if svg_mode { "svg" } else { "png" },
            "digest": "sha1",
            "files": files,
            "inputs": self.0,
        });
        format!("{manifest}\n")
    }
}

#[cfg(test)]
mod tests;
