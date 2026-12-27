//! Which of her words and the teaching line stands, one line of text at a time. Replaces `src/ui/hud_lines.gd`.
//!
//! The run lesson, an instruction about danger, takes the line from everything; then her words; then the teaching
//! line. A covered line's clock runs on, and it shows again if time is left.

use crate::words::line_for;
use base::floats::{clampf, maxf};
use ports::Thought;

/// What a teaching line is, for where it stands in the order.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum Teach {
    #[default]
    Plain,
    Run,
}

#[derive(Clone, Debug, Default)]
pub struct HudLines {
    teach_text: String,
    teach_left: f64,
    teach_kind: Teach,
    thought: Option<Thought>,
    /// The seconds left of her words' fade and how long it is, `None` while they stand whole.
    fade: Option<(f64, f64)>,
}

impl HudLines {
    /// Says `line` for `seconds`, in place of what the teaching line said.
    pub fn say(&mut self, line: String, seconds: f64, kind: Teach) {
        self.teach_text = line;
        self.teach_left = seconds;
        self.teach_kind = kind;
    }

    /// Whether nothing stands to be read.
    pub fn is_free(&self) -> bool {
        self.teach_left <= 0.0 && self.words_text().is_empty()
    }

    /// What the teaching label shows, empty for none.
    pub fn teaching_line(&self) -> &str {
        if self.run_stands() || (self.teach_left > 0.0 && self.words_text().is_empty()) {
            &self.teach_text
        } else {
            ""
        }
    }

    /// A line fades out over its last second.
    pub fn teaching_alpha(&self) -> f64 {
        clampf(self.teach_left, 0.0, 1.0)
    }

    /// What her words' label shows, empty for none.
    pub fn words_line(&self) -> String {
        if self.run_stands() {
            String::new()
        } else {
            self.words_text()
        }
    }

    pub fn words_alpha(&self) -> f64 {
        self.fade.map_or(1.0, |(left, total)| left / total)
    }

    /// The cloud stands with this thought. The same one said again while it fades goes on fading.
    pub fn the_thought_stands(&mut self, thought: &Thought) {
        let fading_on = self.thought.as_ref().is_some_and(|now| {
            (now.hint, now.about, now.thing, now.called)
                == (thought.hint, thought.about, thought.thing, thought.called)
        });
        self.thought = Some(thought.clone());
        if !fading_on {
            self.fade = None;
        }
    }

    pub fn the_thought_is_down(&mut self) {
        self.thought = None;
        self.fade = None;
    }

    /// The cloud begins its last `seconds`.
    pub fn the_cloud_is_leaving(&mut self, seconds: f64) {
        self.fade = Some((seconds, maxf(seconds, 0.001)));
    }

    /// A new day: nothing stands.
    pub fn begin_day(&mut self) {
        self.teach_text.clear();
        self.teach_left = 0.0;
        self.the_thought_is_down();
    }

    /// So many seconds of play pass; none are handed in while the game is stopped.
    pub fn step(&mut self, seconds: f64) {
        self.teach_left = maxf(0.0, self.teach_left - seconds);
        if let Some((left, _)) = &mut self.fade {
            *left = maxf(0.0, *left - seconds);
        }
    }

    fn run_stands(&self) -> bool {
        self.teach_kind == Teach::Run && self.teach_left > 0.0
    }

    fn words_text(&self) -> String {
        self.thought.as_ref().map_or_else(String::new, |thought| {
            line_for(thought.hint, thought.arrow, thought.about, thought.called)
        })
    }
}

#[cfg(test)]
mod tests;
