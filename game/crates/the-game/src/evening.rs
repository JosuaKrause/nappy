//! What the evening's screen, an ending's and the pause say, in words made of the run and of how the day went. Replaces
//! `src/run/summary_model.gd`.

use base::DayResult;
use base::tuning::{RESISTANCE_GOAL, RUN_LENGTH_DAYS};
use facts::{DayEnd, RunState};
use ports::Summary;
use rows::texts;
use saves_and_counts::TakenUp;

/// The text a table has under `key`.
fn under<K: PartialEq>(table: &[(K, &str)], key: K) -> Option<String> {
    let line = table.iter().find(|(here, _)| *here == key);
    line.map(|(_, text)| (*text).to_owned())
}

/// `line` with each of `words` in the place of its next mark.
fn filled(line: &str, words: &[&str]) -> String {
    let mut words = words.iter();
    let mut said = String::new();
    let mut rest = line;
    while let Some(at) = rest.find('%') {
        said.push_str(&rest[..at]);
        said.push_str(words.next().copied().unwrap_or_default());
        rest = rest.get(at + 2..).unwrap_or_default();
    }
    said + rest
}

fn day_line(day: i64) -> String {
    let (day, of) = (day.to_string(), RUN_LENGTH_DAYS.to_string());
    filled(texts::SUMMARY_DAY, &[&day, &of])
}

fn nerves_line(nerves: i64) -> String {
    filled(texts::SUMMARY_NERVES, &[&texts::nerve_stars(nerves)])
}

/// Where the run stands, for the pause.
pub(crate) fn standing_line(run: &RunState) -> String {
    let (day, nerves) = (run.header().day(), run.header().nerves());
    filled(
        texts::PAUSE_STANDING,
        &[&day_line(day), &nerves_line(nerves)],
    )
}

/// How it ended and after how long, one sentence for each end.
fn title_of(end: &DayEnd) -> String {
    let clock = RunState::format_clock_seconds(end.lasted_seconds());
    let reason = end.loss_reason();
    match end.outcome() {
        DayResult::Won => filled(texts::SUMMARY_FELL_ASLEEP, &[&clock]),
        DayResult::LostTimeout => reason.to_owned(),
        DayResult::LostCrying => match reason.split_once(". ") {
            None => filled(texts::SUMMARY_REASON_AFTER, &[reason, &clock]),
            Some((how, rest)) => filled(
                texts::SUMMARY_REASON_AFTER_REST,
                &[how, &clock, &format!(" {rest}")],
            ),
        },
        DayResult::LostHardFail => filled(texts::SUMMARY_REASON_THEN_CLOCK, &[reason, &clock]),
    }
}

/// The only place the errands are ever counted out.
fn errands(run: &RunState) -> String {
    if run.sabotage_available() {
        return texts::SUMMARY_TALLY_DONE.to_owned();
    }
    let done = run.resistance().progress().to_string();
    let lost = run.resistance().failed_steps().len();
    let line = filled(texts::SUMMARY_TALLY, &[&done, &RESISTANCE_GOAL.to_string()]);
    match lost {
        0 => line,
        1 => line + texts::SUMMARY_TALLY_LOST_ONE,
        _ => line + &filled(texts::SUMMARY_TALLY_LOST, &[&lost.to_string()]),
    }
}

/// The screen between two days, the calendar moved already: it names the day that comes.
pub(crate) fn day_over(run: &RunState, end: &DayEnd) -> Summary {
    let (day, nerves) = (run.header().day(), run.header().nerves());
    let is_lost = end.outcome() != DayResult::Won;
    let mut lines = vec![day_line(day), String::new(), nerves_line(nerves)];
    let day_named = day.to_string();
    if end.sends_the_run_back() {
        lines.push(filled(texts::SUMMARY_BACK_TO_CHECKPOINT, &[&day_named]));
    } else if is_lost && nerves > 0 {
        lines.push(filled(texts::SUMMARY_TRY_AGAIN, &[&day_named]));
    }
    if run.has_joined_resistance() {
        lines.extend([String::new(), errands(run)]);
    }
    Summary {
        title: title_of(end),
        is_the_title_a_sentence: true,
        body: lines.join("\n"),
        brief: under(texts::DAY_BRIEF, day).unwrap_or_default(),
        offers_to_continue: true,
        tells_of_a_loss: is_lost,
        ..Summary::default()
    }
}

/// The screen a run that was saved goes on from: where it stands, and what the load cost. It names no day that is over.
pub(crate) fn brief(run: &RunState, taken_up: TakenUp) -> Summary {
    let day = run.header().day();
    let note = if taken_up.went_back_to_the_checkpoint {
        filled(texts::RESUMED_LAST_NERVE, &[&day.to_string()])
    } else if taken_up.cost_a_nerve {
        texts::RESUMED_DAY_LOST.to_owned()
    } else {
        String::new()
    };
    Summary {
        title: day_line(day),
        note,
        body: nerves_line(run.header().nerves()),
        brief: under(texts::DAY_BRIEF, day).unwrap_or_default(),
        offers_to_continue: true,
        ..Summary::default()
    }
}

/// The run's last screen: it has no way on.
pub(crate) fn ending(run: &RunState) -> Summary {
    let which = run.header().ending();
    let is_bad = which == base::Ending::Bad;
    let short = if run.facts().total_time_is_short() {
        texts::TIME_PLAYED_INACCURATE
    } else {
        ""
    };
    let last = run.facts().last_day_seconds();
    let last_day = if last >= 0.0 {
        filled(texts::ENDING_LAST_DAY, &[&RunState::format_clock(last)])
    } else {
        String::new()
    };
    let reached = if is_bad {
        let day = run.header().day().to_string();
        filled(texts::ENDING_DAY_REACHED, &[&day])
    } else {
        String::new()
    };
    let played = RunState::format_clock(run.header().play_seconds());
    Summary {
        heading: under(texts::ENDING_HEADING, which)
            .unwrap_or_else(|| texts::ENDING_HEADING_DEFAULT.to_owned()),
        title: under(texts::ENDING_TITLE, which)
            .unwrap_or_else(|| texts::ENDING_TITLE_DEFAULT.to_owned()),
        body_prose: under(texts::ENDING_BODY, which).unwrap_or_default(),
        body: filled(
            texts::ENDING_PLAYED,
            &["", &played, short, &last_day, &reached],
        ),
        tells_of_a_loss: is_bad,
        ..Summary::default()
    }
}

#[cfg(test)]
mod tests;
