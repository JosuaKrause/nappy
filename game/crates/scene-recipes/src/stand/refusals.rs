//! What an event of a scene cannot be asked to do, in words for the file's writer. Replaces the static functions of the
//! same names of `src/dev/scene_recipe_runtime.gd`.

use rows::EventDef;
use rows::pursuit_spec::Start;

/// Why a row cannot be held where it stands until she comes; nothing where it can.
pub fn hold_refusal(row: &EventDef) -> Option<&'static str> {
    if !row.pursues() {
        Some("does not pursue her, so it has no straight walk away to hold")
    } else if row.drives() {
        Some("drives, and a car leaves by its own rules")
    } else if row.investigates() {
        Some("lets men out, who walk back to it")
    } else if row.parks_where_it_arrives() {
        Some("parks where it arrives")
    } else if !row.leaves_behind().is_empty() {
        Some("hands on to another event when it finishes")
    } else if row.leaves_its_body() {
        Some("leaves a barrier standing as a guard walks off")
    } else {
        None
    }
}

/// Why a row cannot come for her from the first step.
pub fn charging_refusal(row: &EventDef) -> Option<&'static str> {
    if !row.pursues() || row.notice_within() <= 0.0 {
        Some("does not wait for her, so it has no radius to skip")
    } else if row.starts_by(Start::SetsOffBesideHer) {
        Some("sets off beside her, on its own clock")
    } else {
        None
    }
}

/// Why a row cannot go on after her for the whole scene.
pub fn relentless_refusal(row: &EventDef) -> Option<&'static str> {
    (!row.pursues()).then_some("does not pursue her, so it has no chase to keep going")
}

#[cfg(test)]
mod tests;
