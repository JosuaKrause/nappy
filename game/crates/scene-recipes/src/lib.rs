//! A scene recipe: a file that says a stretch of city, what stands in it, who walks, which keys are held and what must
//! be seen. A recipe is input that may be wrong, so it is read and refused, in the old game's words, before anything is
//! built. Replaces `src/dev/scene_recipe.gd` and the reading half of `src/dev/scene_recipe_runtime.gd`.

mod city;
pub mod cli;
mod context;
mod crowd_watch;
mod draft;
mod play;
mod playrules;
mod saved_city;
mod schema;
mod stand;
mod value;
mod walk;
mod words;

pub use city::{BuiltWith, SceneCity};
pub use play::{Observed, Playing, ScriptedWalks, SeenToJump, Verdict, WaitsInTheVoid};
pub use stand::{
    NamedEvent, SceneDay, SceneSetUp, charging_refusal, hold_refusal, relentless_refusal,
};
pub use walk::WalkWords;

use base::Json;
use rows::EventCatalogue;

/// The flags a recipe's own setup and playback say, which no command line may say beside it.
const OWNED_FLAGS: [&str; 25] = [
    "--seed",
    "--day",
    "--spawn",
    "--parent",
    "--meters",
    "--walk",
    "--flee",
    "--route",
    "--force",
    "--follow",
    "--zoom",
    "--zoom-out",
    "--caption",
    "--title-card",
    "--start-escape",
    "--blackout",
    "--overview",
    "--day-length",
    "--daylight",
    "--press",
    "--tap",
    "--ending",
    "--quit-when-still",
    "--skip",
    "--smooth-walk",
];

/// A recipe that was read and may be built.
#[derive(Clone, Debug)]
pub struct Recipe {
    written: Json,
    played: Json,
    is_scripted: bool,
    drafts: bool,
}

impl Recipe {
    /// The recipe of the file named `path`, which holds `text` (`None` where it cannot be read), asked for with the
    /// command line's `args`; or everything that is wrong with it.
    pub fn read(
        rows: &EventCatalogue,
        walks: &dyn WalkWords,
        path: &str,
        text: Option<&str>,
        args: &[String],
    ) -> Result<Self, Vec<String>> {
        let Some(text) = text else {
            return Err(vec![format!("recipe.file: cannot read {path}")]);
        };
        let written = Json::parse(text)
            .map_err(|fault| vec![format!("recipe.json: line {}: {}", fault.line, fault.what)])?;
        if written.as_record().is_none() {
            return Err(vec!["recipe.schema: root must be an object".to_owned()]);
        }
        let has = |flag: &str| args.iter().any(|arg| arg == flag);
        let drafts = has("--recipe-draft");
        let played = if drafts {
            draft::base_of(&written)
        } else {
            written.clone()
        };
        let errors = schema::validate(&played, rows.lattice());
        if !errors.is_empty() {
            return Err(errors);
        }
        let mut errors = playrules::validate(rows, walks, &played);
        for flag in OWNED_FLAGS {
            if has(flag) {
                errors.push(format!(
                    "arguments: {flag} conflicts with recipe-owned setup/playback"
                ));
            }
        }
        let mut mode = "free";
        if let Some(index) = args.iter().position(|arg| arg == "--recipe-mode") {
            match args.get(index + 1) {
                Some(word) => {
                    if word.starts_with("--") {
                        errors.push("--recipe-mode requires free or scripted".to_owned());
                    }
                    mode = word;
                }
                None => errors.push("--recipe-mode requires free or scripted".to_owned()),
            }
        }
        if !["free", "scripted"].contains(&mode) {
            errors.push("--recipe-mode must be free or scripted".to_owned());
        }
        if mode == "free" && (has("--walk") || has("--after") || has("--screenshot")) {
            errors.push("free play cannot have scripted input or a capture deadline".to_owned());
        }
        if drafts && mode != "scripted" {
            errors.push(
                "--recipe-draft walks the recipe's own route, so it needs --recipe-mode scripted"
                    .to_owned(),
            );
        }
        if !errors.is_empty() {
            return Err(errors);
        }
        Ok(Self {
            is_scripted: mode == "scripted",
            written,
            played,
            drafts,
        })
    }

    /// What the file says, as it says it: what a draft writes its stretch into.
    pub fn written(&self) -> &Json {
        &self.written
    }

    /// What is played: the file, or for a draft run the file without what the draft writes.
    pub fn played(&self) -> &Json {
        &self.played
    }

    /// Whether the recipe's own walk is pressed and its observations are asked, rather than the player's keys.
    pub fn is_scripted(&self) -> bool {
        self.is_scripted
    }

    /// Whether this run writes a stretch from what it walks.
    pub fn drafts(&self) -> bool {
        self.drafts
    }
}

#[cfg(test)]
mod tests;
