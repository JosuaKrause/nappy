//! Which words her thought has on the HUD. Replaces `src/ui/hint_words.gd`.
//!
//! A line is true whenever it is said: no line names a way or a place she could not know. A thought about a thing
//! names the thing, so no two things say a line alike; a thing she has no name for says nothing.

use base::Cell;
use rows::picture_names::{HUT, SHUT_WAY};
use rows::seen_case::{self, Kind};
use rows::texts;

/// The line this hint says while its cloud stands with its arrow pointing `arrow` (zero for none), `about` the
/// case of a thing or the wrong way's shut street, `called` what she calls the thing or the door. Empty for a
/// hint that has none.
pub fn line_for(hint: &str, arrow: Cell, about: &str, called: &str) -> String {
    let plain = match hint {
        "walk_wide" => return about_a_thing(about, called),
        "turn_back" if arrow == Cell::new(0, 0) => texts::THOUGHT_BLOCKED,
        "turn_back" => texts::THOUGHT_BLOCKED_GO_BACK,
        "back_to_route" => off_the_way(arrow, about),
        "walk_through_hut" if called == HUT => texts::THOUGHT_GUARD_HUT,
        "use_zebra" => texts::THOUGHT_USE_CROSSWALK,
        "cross_street" => texts::THOUGHT_CROSS_STREET,
        "turn_here" => texts::THOUGHT_TURN_HERE,
        "way_to_park" => texts::THOUGHT_PARK,
        "chalk_mark" => texts::THOUGHT_CHALK_MARK,
        "head_home" => texts::THOUGHT_HEAD_HOME,
        _ => "",
    };
    plain.to_owned()
}

/// Every line a thought can say, once each.
pub fn every_line() -> Vec<String> {
    let zero = Cell::new(0, 0);
    let arrows = [
        zero,
        Cell::new(-1, 0),
        Cell::new(1, 0),
        Cell::new(0, -1),
        Cell::new(0, 1),
    ];
    let mut lines = vec![line_for("walk_through_hut", zero, "", HUT)];
    let mut add = |line: String| {
        if !line.is_empty() && !lines.contains(&line) {
            lines.push(line);
        }
    };
    for hint in [
        "use_zebra",
        "cross_street",
        "walk_wide",
        "turn_back",
        "turn_here",
        "way_to_park",
        "back_to_route",
        "walk_through_hut",
        "chalk_mark",
        "head_home",
    ] {
        for arrow in arrows {
            add(line_for(hint, arrow, "", ""));
        }
    }
    add(line_for("back_to_route", Cell::new(-1, 0), SHUT_WAY, ""));
    for (called, _) in texts::THING_NAMES {
        for case in [Kind::Cross, Kind::KeepAway] {
            add(line_for("walk_wide", zero, seen_case::id_of(case), called));
        }
    }
    lines
}

/// With no arrow what she is after; with one of the four, that this is not the way she planned, or on a shut
/// street that it does not look right.
fn off_the_way(arrow: Cell, about: &str) -> &'static str {
    let is_an_arrow = arrow.x.abs() + arrow.y.abs() == 1;
    if !is_an_arrow {
        texts::THOUGHT_WRONG_WAY_NO_ARROW
    } else if about == SHUT_WAY {
        texts::THOUGHT_WRONG_WAY
    } else {
        texts::THOUGHT_OFF_THE_PLAN
    }
}

fn about_a_thing(about: &str, called: &str) -> String {
    let sentence = if about == seen_case::id_of(Kind::Cross) {
        texts::THOUGHT_CROSS
    } else if about == seen_case::id_of(Kind::KeepAway) {
        texts::THOUGHT_KEEP_AWAY
    } else {
        return String::new();
    };
    let of = |table: &[(&str, &'static str)]| {
        table
            .iter()
            .find(|(key, _)| *key == called)
            .map(|line| line.1)
    };
    let (Some(name), Some(sound)) = (of(texts::THING_NAMES), of(texts::THING_SOUNDS)) else {
        return String::new();
    };
    let line = sentence.replacen("%s", name, 1).replacen("%s", sound, 1);
    let mut letters = line.chars();
    letters.next().map_or_else(String::new, |first| {
        first.to_uppercase().chain(letters).collect()
    })
}

#[cfg(test)]
mod tests;
