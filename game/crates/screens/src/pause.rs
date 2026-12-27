//! The pause, the only one a player can ask for. Replaces `src/ui/pause_screen.gd` and
//! `scenes/ui/pause_screen.tscn`.
//!
//! A press anywhere, space or escape carries on; the restart is held until its disc is full, and a second finger
//! meanwhile does nothing. `R` starts the run again and `Q` quits where the game can. No key is named on screen.

use crate::Pressed;
use crate::button::{ModeButton, Symbol};
use crate::hud::run_phrase;
use crate::text::{
    Paper, Style, break_at_sentences, centered, help, lay, line_height, measurable, wrap_words,
};
use base::{Color, Rect, Vec2, screen};
use paint::{DrawList, Shape};
use ports::{Key, Pointer, ScreenFit, ScreenInput};
use rows::texts;

/// The dim over the stopped city; over another screen it covers it.
const DIM_OVER_THE_CITY: f64 = 0.78;
const DIM: Color = Color::new(0.04, 0.04, 0.06);
const STANDING: Color = Color::new(0.85, 0.79, 0.6);
const TITLE: Color = Color::new(0.94, 0.9, 0.83);
const BODY: Color = Color::new(0.8, 0.78, 0.74);
const BODY_SIZE: f64 = 32.0;
const BODY_WIDTH: f64 = 1120.0;
const GAP: f64 = 20.0;
const PICTURES_PRESSED: u8 = 2;

#[derive(Clone, Debug)]
pub struct Pause {
    /// The line that says where the run stands, and whether another screen is under this one; `None` while shut.
    open: Option<(String, bool)>,
    is_joystick: bool,
    buttons: ButtonRow,
    resuming: Option<u8>,
    can_quit: bool,
}

impl Pause {
    pub fn new(can_quit: bool) -> Self {
        Self {
            open: None,
            is_joystick: false,
            buttons: ButtonRow::default(),
            resuming: None,
            can_quit,
        }
    }

    pub fn open(&mut self, standing: String, is_over_a_screen: bool, is_joystick: bool) {
        self.open = Some((standing, is_over_a_screen));
        self.is_joystick = is_joystick;
        self.resuming = None;
        self.buttons.rest();
    }

    pub fn close(&mut self) {
        self.open = None;
        self.resuming = None;
        self.buttons.rest();
    }

    pub fn is_open(&self) -> bool {
        self.open.is_some()
    }

    /// One picture: the hold fills, and a press that was shown closes the pause.
    pub fn step(&mut self, delta: f64) -> Option<Pressed> {
        self.open.as_ref()?;
        if self.buttons.restart.step(delta) {
            return Some(Pressed::Restart);
        }
        let left = self.resuming?;
        if left > 1 {
            self.resuming = Some(left - 1);
            return None;
        }
        self.close();
        Some(Pressed::Resume)
    }

    pub fn input(&mut self, input: &ScreenInput, fit: ScreenFit) -> Option<Pressed> {
        self.open.as_ref()?;
        match self.buttons.input(input, fit, true) {
            Row::Held => return None,
            Row::Pressed => {
                self.buttons.go_on.force_pressed_look();
                self.resuming.get_or_insert(PICTURES_PRESSED);
                return None;
            }
            Row::Nothing => {}
        }
        let ScreenInput::Key {
            key,
            is_down: true,
            is_repeat,
            ..
        } = *input
        else {
            return None;
        };
        match key {
            Key::Escape | Key::Space | Key::Enter if !is_repeat => {
                self.close();
                Some(Pressed::Resume)
            }
            Key::Sign('R') => Some(Pressed::Restart),
            Key::Sign('Q') => self.can_quit.then_some(Pressed::Quit),
            _ => None,
        }
    }

    pub fn draw(&mut self, paper: &Paper, list: &mut DrawList) {
        let Some((standing, is_over_a_screen)) = &self.open else {
            return;
        };
        let alpha = if *is_over_a_screen {
            1.0
        } else {
            DIM_OVER_THE_CITY
        };
        let all = Rect::at(Vec2::ZERO, screen::DESIGN_SIZE);
        lay(list, DIM.faded_to(alpha), Shape::Filled(all));
        let lesson = texts::WALKING_LESSON_PAUSE.replacen("%s", run_phrase(self.is_joystick), 1);
        let body = break_at_sentences(paper, &lesson, BODY_SIZE, BODY_WIDTH);
        let body = if paper.width(&measurable(&body), BODY_SIZE) > BODY_WIDTH {
            wrap_words(paper, &body, BODY_SIZE, BODY_WIDTH)
        } else {
            body
        };
        let body_height = line_height(BODY_SIZE) * body.split('\n').count() as f64;
        // The empty hint line keeps its height.
        let heights = [
            line_height(26.0),
            line_height(36.0),
            body_height,
            line_height(13.0),
            ButtonRow::HEIGHT,
        ];
        let whole = heights.iter().sum::<f64>() + GAP * 4.0;
        let mut top = ((screen::DESIGN_SIZE.y() - whole) / 2.0).floor();
        let middle = screen::DESIGN_SIZE.x() / 2.0;
        centered(
            list,
            paper,
            standing,
            middle,
            top,
            Style::plain(26.0, STANDING),
        );
        top += heights[0] + GAP;
        centered(
            list,
            paper,
            texts::PAUSE_TITLE,
            middle,
            top,
            Style::plain(36.0, TITLE),
        );
        top += heights[1] + GAP;
        help(
            list,
            paper,
            &body,
            middle,
            top,
            Style::plain(BODY_SIZE, BODY),
        );
        top += heights[2] + GAP + heights[3] + GAP;
        self.buttons.lay_out(top, true, paper);
        self.buttons.draw(true, paper, list);
    }
}

/// The pair the pause and the summary share: the way on and the held restart, side by side, each over its word.
#[derive(Clone, Debug)]
pub(crate) struct ButtonRow {
    pub go_on: ModeButton,
    pub restart: ModeButton,
}

/// What a row made of an input.
#[derive(Debug, PartialEq, Eq)]
pub(crate) enum Row {
    /// It belongs to the held restart and goes no further.
    Held,
    /// A press anywhere else: carry on.
    Pressed,
    Nothing,
}

const BETWEEN: f64 = 64.0;
const CAPTION_GAP: f64 = 10.0;
const CAPTION_SIZE: f64 = 13.0;

impl Default for ButtonRow {
    fn default() -> Self {
        Self {
            go_on: ModeButton::new(Symbol::Continue, "", Vec2::ZERO),
            restart: ModeButton::new(Symbol::Restart, "", Vec2::ZERO),
        }
    }
}

impl ButtonRow {
    /// A disc, the gap and its word, a line of 13 px.
    pub(crate) const HEIGHT: f64 = 92.0 + CAPTION_GAP + 18.0;

    pub(crate) fn rest(&mut self) {
        self.go_on.rest();
        self.restart.rest();
    }

    fn widths(paper: &Paper) -> [f64; 2] {
        [texts::BUTTON_CONTINUE, texts::BUTTON_HOLD_TO_RESTART]
            .map(|word| base::floats::maxf(92.0, paper.width(word, CAPTION_SIZE)))
    }

    /// Puts the discs where the row stands, `top` its upper edge, the pair in the middle of the screen.
    pub(crate) fn lay_out(&mut self, top: f64, has_go_on: bool, paper: &Paper) {
        let [first, second] = Self::widths(paper);
        let whole = if has_go_on {
            first + BETWEEN + second
        } else {
            second
        };
        let left = ((screen::DESIGN_SIZE.x() - whole) / 2.0).floor();
        let down = top + crate::button::RADIUS;
        self.go_on.stand_at(Vec2::new(left + first / 2.0, down));
        let from = if has_go_on {
            left + first + BETWEEN
        } else {
            left
        };
        self.restart.stand_at(Vec2::new(from + second / 2.0, down));
    }

    /// A press on the restart begins its hold; while it is held every other press is its business, so that a
    /// second finger does not carry on out from under it. The places are those of the last picture.
    pub(crate) fn input(&mut self, input: &ScreenInput, fit: ScreenFit, has_go_on: bool) -> Row {
        let emulated = |pointer| fit.has_touch && pointer == Pointer::Mouse;
        match *input {
            ScreenInput::Down(pointer, at) if !emulated(pointer) => {
                if self.restart.is_held() {
                    return Row::Held;
                }
                let at = screen::to_design_space(at, fit.is_turned);
                if self.restart.contains(at) && self.restart.begin_hold(pointer) {
                    Row::Held
                } else {
                    Row::Pressed
                }
            }
            ScreenInput::Up(pointer, _) if self.restart.is_held_by(pointer) => {
                self.restart.end_hold(pointer);
                Row::Held
            }
            ScreenInput::Moved(Pointer::Mouse, at) | ScreenInput::Hovered(at) if !fit.has_touch => {
                let at = screen::to_design_space(at, fit.is_turned);
                self.go_on.set_hovered(has_go_on && self.go_on.contains(at));
                self.restart.set_hovered(self.restart.contains(at));
                Row::Nothing
            }
            _ => Row::Nothing,
        }
    }

    pub(crate) fn draw(&self, has_go_on: bool, paper: &Paper, list: &mut DrawList) {
        let words = [texts::BUTTON_CONTINUE, texts::BUTTON_HOLD_TO_RESTART];
        for (number, (button, word)) in [&self.go_on, &self.restart]
            .into_iter()
            .zip(words)
            .enumerate()
        {
            if number == 0 && !has_go_on {
                continue;
            }
            button.draw(paper, list);
            let middle = button.middle();
            let top = middle.y() + crate::button::RADIUS + CAPTION_GAP;
            centered(
                list,
                paper,
                word,
                middle.x(),
                top,
                Style::plain(CAPTION_SIZE, BODY),
            );
        }
    }
}

#[cfg(test)]
mod tests;
