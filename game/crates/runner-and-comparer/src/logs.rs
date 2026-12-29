//! Two logs of one walk laid beside each other, line by line.
//!
//! **What one game alone says is no difference**: the kinds of line the new log leaves out, the line that says the run's
//! mode, and what the old game's route rig, its scenery drawn late and the new game's page say of themselves. Neither are
//! the heads, which the recorder lays out otherwise.

use base::run_trace::is_left_out_of_the_log;
use std::fmt;

/// The lines only one of two logs has, in the order they stand there, and how many both have.
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct LogReport {
    pub both: usize,
    pub old_alone: Vec<String>,
    pub new_alone: Vec<String>,
}

impl LogReport {
    pub fn is_the_same(&self) -> bool {
        self.old_alone.is_empty() && self.new_alone.is_empty()
    }
}

impl fmt::Display for LogReport {
    fn fmt(&self, to: &mut fmt::Formatter<'_>) -> fmt::Result {
        let (old, new) = (self.old_alone.len(), self.new_alone.len());
        writeln!(
            to,
            "log: {} lines in both, {old} in the old one alone, {new} in the new one alone",
            self.both
        )?;
        for (who, lines) in [("old", &self.old_alone), ("new", &self.new_alone)] {
            for line in lines {
                writeln!(to, "  the {who} one alone: {line}")?;
            }
        }
        Ok(())
    }
}

/// The lines of a log that both games are to have. A line is its time in six letters, two spaces, its kind and its text.
pub fn lines_of_both(log: &str) -> Vec<&str> {
    let is_of_both = |line: &&str| {
        let Some((kind, text)) = line.get(8..).and_then(|said| said.split_once(' ')) else {
            return false;
        };
        let has_a_time = line[..6].trim().parse::<f64>().is_ok() && line.get(6..8) == Some("  ");
        let is_the_mode = kind == "nerve" && text.contains("normal mode: ");
        has_a_time
            && !is_the_mode
            && !matches!(kind, "route" | "ahead" | "page")
            && !is_left_out_of_the_log(kind, text.trim_start())
    };
    log.lines().filter(is_of_both).collect()
}

/// Lays two logs beside each other. A line that stands elsewhere is one the one has alone and the other too.
pub fn compare_logs(old: &str, new: &str) -> LogReport {
    let (old, new) = (lines_of_both(old), lines_of_both(new));
    // How many lines the rests from here on have in common at most, in their order.
    let width = new.len() + 1;
    let mut common = vec![0_usize; (old.len() + 1) * width];
    for at in (0..old.len()).rev() {
        for beside in (0..new.len()).rev() {
            let here = at * width + beside;
            common[here] = if old[at] == new[beside] {
                1 + common[here + width + 1]
            } else {
                common[here + width].max(common[here + 1])
            };
        }
    }
    let mut report = LogReport::default();
    let (mut at, mut beside) = (0, 0);
    while at < old.len() || beside < new.len() {
        let here = at * width + beside;
        if at < old.len() && beside < new.len() && old[at] == new[beside] {
            report.both += 1;
            (at, beside) = (at + 1, beside + 1);
        } else if beside == new.len()
            || (at < old.len() && common[here + width] >= common[here + 1])
        {
            report.old_alone.push(old[at].to_owned());
            at += 1;
        } else {
            report.new_alone.push(new[beside].to_owned());
            beside += 1;
        }
    }
    report
}

#[cfg(test)]
mod tests;
