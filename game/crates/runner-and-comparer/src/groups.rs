//! The groups of a step with their quantities: the twelve of `ports`, and three that only a whole walk has.

use crate::step::Kept;
use ports::fingerprint::Width::{F32, F64, U8, U32, Word};
use ports::fingerprint::{SECTIONS, Section, Width};

/// What the walk is played from: the keys of this step, and she and the camera right after her own step
/// ([`ports::StepPart::CameraPlace`]), before a door can have put her elsewhere.
const GIVEN: Section = Section {
    name: GIVEN_NAME,
    quantities: &[
        ("keys.x", F32),
        ("keys.y", F32),
        ("runs", U8),
        ("place.x", F32),
        ("place.y", F32),
        ("facing.x", F32),
        ("facing.y", F32),
        ("velocity.x", F32),
        ("velocity.y", F32),
        ("run excess", F64),
        ("stride", F64),
        ("camera.x", F32),
        ("camera.y", F32),
        ("camera margin", F64),
    ],
};

pub(crate) const GIVEN_NAME: &str = "given";

/// One for each name a generator that is kept between steps goes by, in the order of `GENERATORS` in
/// `game/recordings/steps/state.gd`, 0 where none of the name is alive.
const DRAWS: Section = Section {
    name: "draws",
    quantities: &[("generator", Word), ("drawn", U32)],
};

/// Each number of each answer at the seven seams. All but the last say which number of which answer it is.
const ANSWERS: Section = Section {
    name: ANSWERS_NAME,
    quantities: &[
        ("seam", U8),
        ("asked in", Word),
        ("asker", Word),
        ("which asker", U32),
        ("asked", Word),
        ("first", F64),
        ("second", F64),
        ("third", F64),
        ("fourth", F64),
        ("fifth", F64),
        ("sixth", F64),
        ("turn", U8),
        ("line", U32),
        ("answer", F64),
    ],
};
pub(crate) const ANSWERS_NAME: &str = "answers";
/// How many numbers of a question an answer has room for.
pub(crate) const NUMBERS_OF_A_QUESTION: usize = 6;

/// The bytes of a question, its seam first, and those of a whole answer, which has its turn, line and number behind
/// them.
pub(crate) const A_QUESTION: usize = 1 + 4 + 4 + 4 + 4 + 8 * NUMBERS_OF_A_QUESTION;
pub(crate) const AN_ANSWER: usize = A_QUESTION + 1 + 4 + 8;

const COUNT: usize = SECTIONS.len() + 3;

/// Every group, in the order a step has them.
pub static GROUPS: [Section; COUNT] = {
    let mut all = [GIVEN; COUNT];
    let mut at = 0;
    while at < SECTIONS.len() {
        all[at + 1] = SECTIONS[at];
        at += 1;
    }
    all[COUNT - 2] = DRAWS;
    all[COUNT - 1] = ANSWERS;
    all
};

/// The groups whose things are so many that a day of them whole would be hundreds of megabytes. Every other group is
/// written whole in every step, but the answers ([`Kept::ByQuestion`]).
const AS_FINGERPRINTS: [&str; 4] = ["walkers", "cars", "events", "drawn"];

/// Where a group stands in [`GROUPS`].
pub fn group_named(name: &str) -> Option<usize> {
    GROUPS.iter().position(|group| group.name == name)
}

/// The same for a name that stands in the code and never comes from outside.
///
/// # Panics
/// Where no group has it.
pub(crate) fn place_of(name: &str) -> usize {
    group_named(name).unwrap_or_else(|| panic!("a step has no group {name:?}"))
}

/// How a group is written in a step nobody asked to have whole.
pub(crate) fn kept_unasked(group: usize) -> Kept {
    match GROUPS[group].name {
        ANSWERS_NAME => Kept::ByQuestion,
        name if AS_FINGERPRINTS.contains(&name) => Kept::Fingerprint,
        _ => Kept::Whole,
    }
}

/// How many of a group's first quantities say which thing it is, so that two that differ there are two things and not
/// one that has changed: an event of another row, a generator of another name, another question.
pub(crate) fn says_which(group: usize) -> usize {
    match GROUPS[group].name {
        "events" | "warnings" | "draws" => 1,
        ANSWERS_NAME => ANSWERS.quantities.len() - 1,
        _ => 0,
    }
}

/// How many bytes stand before a quantity in its thing.
pub(crate) fn bytes_before(group: usize, quantity: usize) -> usize {
    GROUPS[group].quantities[..quantity]
        .iter()
        .map(|(_, width)| width.bytes())
        .sum()
}

fn width_word(width: Width) -> &'static str {
    match width {
        Width::F32 => "f32",
        Width::F64 => "f64",
        Width::I32 => "i32",
        Width::U32 => "u32",
        Width::U8 => "u8",
        Width::Word => "word",
    }
}

/// The groups as a head and `game/recordings/steps/groups.tsv` have them, a line each.
pub fn head_lines() -> impl Iterator<Item = String> {
    GROUPS.iter().map(|group| {
        let mut line = format!("group\t{}", group.name);
        for (name, width) in group.quantities {
            line += &format!("\t{name}:{}", width_word(*width));
        }
        line
    })
}

#[cfg(test)]
mod tests;
