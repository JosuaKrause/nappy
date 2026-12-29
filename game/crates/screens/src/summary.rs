//! The screen between days, at the end of a run, and the escape's last. It only lays out what it is given.
//! Replaces `src/ui/day_summary.gd`, `scenes/ui/day_summary.tscn` and `src/ui/loss_reason.gd`.
//!
//! A press anywhere, space or enter goes on with the number the screen was raised with; the restart is held. An
//! ending has no way on. A loss's screen lets more of the grey world through and outlines its red heading.

use crate::Pressed;
use crate::pause::{ButtonRow, Row};
use crate::text::{
    Paper, Style, block_height, break_at_sentences, centered, lay, line_height, wrap_words,
};
use base::{Color, Rect, Vec2, palette, screen};
use paint::{DrawList, Shape};
use ports::{Key, ScreenFit, ScreenInput, Summary};

const DIM: f64 = 0.86;
const LOSS_DIM: f64 = 0.72;
const LOSS_HEADING_OUTLINE: f64 = 10.0;
/// The outline round the loss's sentence while the world is still to be seen.
const REASON_OUTLINE: f64 = 8.0;
const COLUMN: f64 = 900.0;
const GAP: f64 = 22.0;
const BASE: Color = Color::new(0.04, 0.04, 0.06);
const TITLE: Color = Color::new(0.94, 0.9, 0.83);
const NOTE: Color = Color::new(0.78, 0.88, 0.72);
const BODY: Color = Color::new(0.8, 0.78, 0.74);
const HEADING_SIZE: f64 = 88.0;
const TITLE_SIZE: f64 = 40.0;
const PICTURES_PRESSED: u8 = 2;

/// One label of the column, broken as it will be shown.
struct Label {
    words: String,
    style: Style,
}

impl Label {
    fn height(&self) -> f64 {
        block_height(self.words.split('\n').count(), self.style.size)
    }
}

/// The labels of this summary from the top: a hidden one is left out, the empty hint line keeps its height.
fn labels(model: &Summary, paper: &Paper) -> Vec<Label> {
    let sentences = |words: &str, size| break_at_sentences(paper, words, size, COLUMN);
    let wrapped = |words: String, size| wrap_words(paper, &words, size, COLUMN);
    let mut labels = Vec::new();
    let mut add = |words, style| labels.push(Label { words, style });
    if !model.heading.is_empty() {
        let (color, outline) = if model.tells_of_a_loss {
            (palette::GAME_OVER_ON_GREY, LOSS_HEADING_OUTLINE)
        } else {
            (palette::GAME_OVER, 0.0)
        };
        let mut style = Style::plain(HEADING_SIZE, color);
        if outline > 0.0 {
            style = style.outlined(outline, 1.0);
        }
        add(model.heading.clone(), style);
    }
    let title = if model.is_the_title_a_sentence {
        sentences(&model.title, TITLE_SIZE)
    } else {
        model.title.clone()
    };
    add(wrapped(title, TITLE_SIZE), Style::plain(TITLE_SIZE, TITLE));
    if !model.note.is_empty() {
        add(
            wrapped(sentences(&model.note, 22.0), 22.0),
            Style::plain(22.0, NOTE),
        );
    }
    let body = format!("{}{}", sentences(&model.body_prose, 17.0), model.body);
    add(wrapped(body, 17.0), Style::plain(17.0, BODY));
    if !model.brief.is_empty() {
        let style = Style::plain(26.0, palette::CHALK_DONE);
        add(wrapped(sentences(&model.brief, 26.0), 26.0), style);
    }
    add(String::new(), Style::plain(13.0, BODY));
    labels
}

/// The title of the screen, which is the loss's sentence, and where it begins.
fn reason_and_its_top(model: &Summary, paper: &Paper) -> Option<(Label, f64)> {
    let mut labels = labels(model, paper);
    let mut top = column_top(&labels);
    let has_a_heading = !model.heading.is_empty();
    if has_a_heading {
        top += line_height(HEADING_SIZE) + GAP;
    }
    let number = usize::from(has_a_heading);
    (number < labels.len()).then(|| (labels.swap_remove(number), top))
}

/// Where the column begins: it stands in the middle of the screen with the buttons under it.
fn column_top(labels: &[Label]) -> f64 {
    let whole = labels.iter().map(Label::height).sum::<f64>()
        + GAP * labels.len() as f64
        + ButtonRow::HEIGHT;
    ((screen::DESIGN_SIZE.y() - whole) / 2.0).floor()
}

#[derive(Clone, Debug, Default)]
pub struct SummaryScreen {
    /// What it shows and the mode it was raised in, `None` while down.
    shows: Option<(Summary, u32)>,
    buttons: ButtonRow,
    going_on: Option<u8>,
}

impl SummaryScreen {
    pub fn show(&mut self, model: Summary, raised_in: u32) {
        self.shows = Some((model, raised_in));
        self.going_on = None;
        self.buttons.rest();
    }

    pub fn dismiss(&mut self) {
        self.shows = None;
        self.going_on = None;
        self.buttons.rest();
    }

    pub fn is_showing(&self) -> bool {
        self.shows.is_some()
    }

    /// Whether the screen up is a loss's.
    pub fn shows_a_loss(&self) -> bool {
        self.shows
            .as_ref()
            .is_some_and(|(model, _)| model.tells_of_a_loss)
    }

    /// One picture: the hold fills, and a press that was shown goes on.
    pub fn step(&mut self, delta: f64) -> Option<Pressed> {
        let raised_in = self.shows.as_ref()?.1;
        if self.buttons.restart.step(delta) {
            return Some(Pressed::Restart);
        }
        let left = self.going_on?;
        if left > 1 {
            self.going_on = Some(left - 1);
            return None;
        }
        self.going_on = None;
        self.buttons.go_on.release_the_look();
        Some(Pressed::GoOn { raised_in })
    }

    pub fn input(&mut self, input: &ScreenInput, fit: ScreenFit) -> Option<Pressed> {
        let (model, raised_in) = self.shows.as_ref()?;
        let (offers, raised_in) = (model.offers_to_continue, *raised_in);
        match self.buttons.input(input, fit, offers) {
            Row::Held => return None,
            Row::Pressed => {
                self.buttons.go_on.force_pressed_look();
                self.going_on.get_or_insert(PICTURES_PRESSED);
                return None;
            }
            Row::Nothing => {}
        }
        match *input {
            ScreenInput::Key {
                key: Key::Space | Key::Enter,
                is_down: true,
                is_repeat: false,
                ..
            } => {
                self.going_on = None;
                Some(Pressed::GoOn { raised_in })
            }
            _ => None,
        }
    }

    pub fn draw(&mut self, paper: &Paper, list: &mut DrawList) {
        let Some((model, _)) = &self.shows else {
            return;
        };
        let alpha = if model.tells_of_a_loss { LOSS_DIM } else { DIM };
        let all = Rect::at(Vec2::ZERO, screen::DESIGN_SIZE);
        lay(list, BASE.faded_to(alpha), Shape::Filled(all));
        let labels = labels(model, paper);
        let mut top = column_top(&labels);
        for label in &labels {
            let middle = screen::DESIGN_SIZE.x() / 2.0;
            centered(list, paper, &label.words, middle, top, label.style);
            top += label.height() + GAP;
        }
        let offers = model.offers_to_continue;
        self.buttons.lay_out(top, offers, paper);
        self.buttons.draw(offers, paper, list);
    }

    /// The row of the layout the loss's sentence ends at, which who is framed alone is kept below.
    pub fn reason_ends_at(model: &Summary, paper: &Paper) -> f64 {
        reason_and_its_top(model, paper).map_or(0.0, |(title, top)| top + title.height())
    }

    /// The loss's sentence while the beat before the screen runs, where the screen will show it, so that the
    /// words do not move when it comes up.
    pub fn draw_the_reason(model: &Summary, paper: &Paper, list: &mut DrawList) {
        if let Some((title, top)) = reason_and_its_top(model, paper) {
            let style = Style::plain(TITLE_SIZE, TITLE).outlined(REASON_OUTLINE, 1.0);
            let middle = screen::DESIGN_SIZE.x() / 2.0;
            centered(list, paper, &title.words, middle, top, style);
        }
    }
}

#[cfg(test)]
mod tests;
