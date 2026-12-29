//! The text of a save: the run's own data and the facts about the file and the run's mode, as the old game writes and
//! reads them.
//!
//! **The save is the run, never the moment inside a day.** The run's parts ([`RunState::run_data()`]) say what a run
//! holds and where in the file each part sits; this adds what a run does not know about itself: the format, the build
//! that wrote the file, whether a walk was under way, the mode and the checkpoint. A checkpoint is the run in exactly
//! the shape the file carries it, so a field the run gains is in every checkpoint too.
//!
//! Replaces the format half of `src/autoload/game_save.gd`.

use base::{Json, OrderedMap};
use facts::RunState;

/// Bumped only when the shape of the run's data changes, or when the city a seed generates changes. A build keeps reading
/// an older build's save as long as the number is the same.
pub const FORMAT_VERSION: i64 = 7;

/// What stood under way when a save is written.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Walk {
    /// Between days: at a brief or a summary.
    Nothing,
    /// A day is being walked, so a game closed now loses it when opened again.
    Day,
    /// A section of the escape is being walked, which costs nothing and only marks the run's time as short.
    Section,
}

impl Walk {
    /// What a save written as the walk of `spec` begins says, `None` where no save is written then.
    pub fn of_the_walk_that_begins(spec: &rows::DaySpec) -> Option<Self> {
        if spec.is_saved_as_under_way() {
            return Some(Self::Day);
        }
        match spec.section_kind() {
            rows::day_spec::Section::None => None,
            rows::day_spec::Section::Building | rows::day_spec::Section::City => {
                Some(Self::Section)
            }
        }
    }
}

/// A run that was read back from a save.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Resumed {
    /// Whether the save was written while a day was being walked, which costs that day. A section of the escape costs
    /// nothing and is not told here.
    pub day_under_way: bool,
}

/// The save of `run` as it is written: the keys sorted, on one line. `build_text` is the line that names the build, for
/// a person to read; no reader compares it.
pub fn file_text(run: &RunState, under_way: Walk, build_text: &str) -> String {
    let Json::Record(mut data) = run.run_data() else {
        unreachable!("the run's data is a record");
    };
    data.insert("format_version".to_owned(), Json::Whole(FORMAT_VERSION));
    data.insert("build".to_owned(), Json::Text(build_text.to_owned()));
    data.insert(
        "day_under_way".to_owned(),
        Json::Bool(under_way == Walk::Day),
    );
    data.insert(
        "section_under_way".to_owned(),
        Json::Bool(under_way == Walk::Section),
    );
    data.insert("hard_mode".to_owned(), Json::Bool(run.in_hard_mode()));
    let checkpoint = run.checkpoint().cloned();
    data.insert(
        "checkpoint".to_owned(),
        checkpoint.unwrap_or_else(|| Json::Record(OrderedMap::new())),
    );
    Json::Record(data).write("", true)
}

/// Reads `text` back into `run`. `None` where the old game drops the save for a fresh title screen: text that is no
/// JSON or no record, another format, or a `"state"` missing a field this build writes there; and where a number is none the
/// game writes, such as a day after the last ([`RunState::is_one_the_game_writes()`]), which the old game took as it was.
/// `run` is untouched by all of these. Nothing in the text can stop the game.
///
/// A mode, or a flag of a walk under way, that is neither yes-or-no nor a number ends the reading where it stands, as
/// the old game's error did: what was read before it stays in `run`, and nothing is resumed.
///
/// Two kinds of file that neither game writes are read otherwise than the old game reads them: a value of the wrong type
/// inside a part's own record, which the part's reader in `facts` answers in its own way, and a text that begins with a
/// byte order mark, which the old game reads and this one refuses.
pub fn read(run: &mut RunState, text: &str) -> Option<Resumed> {
    let data = Json::parse(text).ok()?;
    let version = match data.get("format_version") {
        None => -1,
        Some(found) => whole_of(found)?,
    };
    if version != FORMAT_VERSION {
        return None;
    }
    // A `"state"` that is no record holds none of the fields, so it is short of all of them.
    if !run.snapshot_is_complete(data.get("state")?) {
        return None;
    }

    *run = read_back(run, &data)?;
    run.restore_mode(flag(&data, "hard_mode")?);
    let kept = usable_checkpoint(run, data.get("checkpoint"));
    run.restore_checkpoint(kept);
    let day_under_way = flag(&data, "day_under_way")?;
    // A save written while a day or a section was being walked lost that stretch of the run's play time.
    if day_under_way || flag(&data, "section_under_way")? {
        run.facts_mut().note_a_reload_mid_day();
    }
    Some(Resumed { day_under_way })
}

/// Whether `text` is a save with the number of another format in it, one [`read()`] is right to drop: the release before
/// the new game wrote the format 1, whose cities this game does not build.
pub fn is_of_another_format(text: &str) -> bool {
    let data = Json::parse(text).ok();
    let version = data.and_then(|data| whole_of(data.get("format_version")?));
    version.is_some_and(|version| version != FORMAT_VERSION)
}

/// `run` with what `data` holds of it, `None` where that is no run the game writes.
fn read_back(run: &RunState, data: &Json) -> Option<RunState> {
    let mut found = run.clone();
    found.restore_run_data(data);
    found.is_one_the_game_writes().then_some(found)
}

/// A checkpoint read out of a save, kept only when it could be given back: a record whose `"state"` carries every field
/// this build writes, and whose numbers are a run's. Anything else is checkpoint zero, `None`.
fn usable_checkpoint<'a>(run: &RunState, kept: Option<&'a Json>) -> Option<&'a Json> {
    let kept = kept?;
    let is_usable = run.snapshot_is_complete(kept.get("state")?) && read_back(run, kept).is_some();
    is_usable.then_some(kept)
}

/// The old `bool(data.get(key, false))`: no where the key is missing, `None` where the old conversion fails.
fn flag(data: &Json, key: &str) -> Option<bool> {
    match data.get(key) {
        None => Some(false),
        Some(Json::Bool(yes)) => Some(*yes),
        Some(found) => found.as_f64().map(|number| number != 0.0),
    }
}

/// The old `int(value)`, as far as it can make the format's number: `None` where the conversion fails, and for a
/// yes-or-no, whose 0 or 1 is never that number. A text is read by the engine's `String.to_int()`: every
/// digit before the first point, a minus sign before the first digit, and nothing else.
fn whole_of(value: &Json) -> Option<i64> {
    match value {
        Json::Text(text) => {
            let mut whole = 0i64;
            let mut sign = 1;
            for letter in text.chars().take_while(|&letter| letter != '.') {
                if let Some(digit) = letter.to_digit(10) {
                    whole = whole.saturating_mul(10).saturating_add(i64::from(digit));
                } else if letter == '-' && whole == 0 {
                    sign = -sign;
                }
            }
            Some(whole * sign)
        }
        other => other.as_i64(),
    }
}

#[cfg(test)]
mod tests;
