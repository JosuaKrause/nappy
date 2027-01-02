//! The screen the game opens on, and a finished run goes back to. Replaces `src/ui/title_screen.gd` and
//! `scenes/ui/title_screen.tscn`.
//!
//! The city runs behind two scrims. Only the three buttons and, by a keyboard, a walking key or space begin a
//! run; a press on the bare screen does nothing. The one option is Hard Mode, shown for a new game, and
//! pressing it never begins the run. The build's version stands small in the lower right corner, where the root
//! hands one in ([`Title::shows_the_version()`]).

use crate::Pressed;
use crate::button::{ModeButton, Symbol};
use crate::text::{Paper, Style, block_height, centered, lay, line, line_height, wrap_words};
use base::{Color, Rect, Vec2, palette, screen};
use paint::{DrawList, Shape};
use ports::{Key, Pointer, ScreenFit, ScreenInput};
use rows::controls_mode::Mode;
use rows::texts;

/// A press this soon after a restart is swallowed: it is the one that ended the last run.
const RESTART_GUARD_SECONDS: f64 = screen::DOUBLE_TAP_SECONDS;
/// How many pictures the pressed button is shown before the run begins.
const PICTURES_PRESSED: u8 = 2;

const SCRIM: Color = Color::with_alpha(0.04, 0.04, 0.06, 0.62);
const PREMISE: Color = Color::new(0.72, 0.69, 0.64);
const BODY: Color = Color::new(0.8, 0.78, 0.74);
const HINT: Color = Color::new(0.62, 0.6, 0.58);
const TOP_GAP: f64 = 18.0;
const CAPTION_WIDTH: f64 = 220.0;
const CAPTION_GAP: f64 = 10.0;
const HINT_TOP: f64 = 596.0;
const HINT_SIZE: f64 = 13.0;
const MODE_TOP: f64 = 643.0;
/// The checkbox: its top, its letters, the engine's theme's box, the margin round it and the room to its words,
/// how much larger it is drawn, and how far past it a press still lands.
const CHECK_TOP: f64 = 640.0;
const CHECK_SIZE: f64 = 15.0;
const CHECK_BOX: f64 = 16.0;
const CHECK_MARGIN: f64 = 4.0;
const CHECK_GAP: f64 = 4.0;
const CHECK_SCALE: f64 = 1.5;
const CHECK_REACH: f64 = 28.0;
/// How round the box's corners are, and what the engine's picture of an empty box lays over it.
const CHECK_CORNER: f64 = 3.0;
const CHECK_EMPTY: Color = Color::with_alpha(0.0, 0.0, 0.0, 0.29);
/// A chosen box is filled light and holds a dark check mark, which a phone shows apart from an empty one at a glance.
const CHECK_PICTURE: &str = "ui/check";
const CHECK_MARK: Color = Color::new(0.12, 0.1, 0.09);
/// The version: its letters, its color, and how far its line's right end and top lie in from the screen's lower right
/// corner.
const VERSION_SIZE: f64 = 11.0;
const VERSION: Color = Color::with_alpha(0.5, 0.48, 0.45, 0.55);
const VERSION_FROM_THE_RIGHT: f64 = 8.0;
const VERSION_FROM_THE_FOOT: f64 = 22.0;
/// The straight pieces a corner is made of.
const CORNER_PIECES: u32 = 4;

const BUTTONS: [Vec2; 3] = [
    screen::FOCUS_LEFT,
    Vec2::new(640.0, 480.0),
    screen::FOCUS_RIGHT,
];
const LEFT: usize = 0;
const TAP: usize = 1;
const RIGHT: usize = 2;

/// What the title is opened for.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct TitleOpens {
    /// A run has just ended.
    pub again: bool,
    /// A press begins a new run, not one a save brought back.
    pub new_game: bool,
    /// The run's mode is fixed, and is named where the checkbox would stand.
    pub mode_decided: bool,
    /// The run is in hard mode already.
    pub in_hard_mode: bool,
    /// The seconds since the last restart, `None` for none this sitting.
    pub since_restart: Option<f64>,
}

#[derive(Clone, Debug)]
pub struct Title {
    opens: Option<TitleOpens>,
    buttons: [ModeButton; 3],
    is_checked: bool,
    since_opened: f64,
    /// A pressed button on its way to begin the run: which, and the pictures left.
    starting: Option<(usize, u8)>,
    can_quit: bool,
    /// The build's version, empty for none.
    version: &'static str,
}

impl Title {
    pub fn new(can_quit: bool) -> Self {
        let button =
            |number: usize, symbol, letter| ModeButton::new(symbol, letter, BUTTONS[number]);
        Self {
            opens: None,
            buttons: [
                button(LEFT, Symbol::Joystick, texts::TITLE_LETTER_LEFT),
                button(TAP, Symbol::Tap, ""),
                button(RIGHT, Symbol::Joystick, texts::TITLE_LETTER_RIGHT),
            ],
            is_checked: false,
            since_opened: 0.0,
            starting: None,
            can_quit,
            version: "",
        }
    }

    /// The build's version alone, without its commit, which is a developer's number.
    pub fn shows_the_version(&mut self, version: &'static str) {
        self.version = version;
    }

    pub fn open(&mut self, opens: TitleOpens) {
        self.opens = Some(opens);
        self.is_checked = opens.new_game && opens.in_hard_mode;
        self.since_opened = 0.0;
        self.starting = None;
        self.buttons.iter_mut().for_each(ModeButton::rest);
    }

    pub fn close(&mut self) {
        self.opens = None;
        self.starting = None;
    }

    pub fn is_open(&self) -> bool {
        self.opens.is_some()
    }

    /// Whether the run that begins is asked for in hard mode, as the box stands now.
    pub fn is_checked(&self) -> bool {
        self.has_a_checkbox() && self.is_checked
    }

    fn has_a_checkbox(&self) -> bool {
        self.opens.is_some_and(|opens| opens.new_game)
    }

    /// One picture. Answers the press of a button once it has been shown pressed.
    pub fn step(&mut self, delta: f64) -> Option<Pressed> {
        self.since_opened += delta;
        let (number, left) = self.starting?;
        if left > 1 {
            self.starting = Some((number, left - 1));
            return None;
        }
        self.starting = None;
        self.buttons[number].release_the_look();
        let mode = if number == TAP {
            Mode::Tap
        } else {
            Mode::Joystick
        };
        self.begin(mode, number == RIGHT, false)
    }

    fn begin(&self, mode: Mode, is_right: bool, by_key: bool) -> Option<Pressed> {
        let since = self
            .opens?
            .since_restart
            .map(|before| before + self.since_opened);
        if since.is_some_and(|since| since < RESTART_GUARD_SECONDS) {
            return None;
        }
        Some(Pressed::Begin {
            mode,
            is_right,
            by_key,
            is_hard: self.is_checked(),
        })
    }

    pub fn input(&mut self, input: &ScreenInput, fit: ScreenFit, paper: &Paper) -> Option<Pressed> {
        self.opens?;
        match *input {
            ScreenInput::Key {
                key,
                is_down: true,
                is_repeat: false,
                ..
            } => match key {
                Key::Space
                | Key::Enter
                | Key::Up
                | Key::Down
                | Key::Left
                | Key::Right
                | Key::Sign('W' | 'A' | 'S' | 'D') => self.begin(Mode::Tap, false, true),
                Key::Sign('H') => {
                    self.is_checked ^= self.has_a_checkbox();
                    None
                }
                Key::Sign('Q') => self.can_quit.then_some(Pressed::Quit),
                _ => None,
            },
            ScreenInput::Down(pointer, at) => {
                // A touch device's own mouse is the same finger twice.
                if fit.has_touch && pointer == Pointer::Mouse {
                    return None;
                }
                let at = screen::to_design_space(at, fit.is_turned);
                if self.has_a_checkbox() && self.check_catch(paper).has_point(at) {
                    self.is_checked = !self.is_checked;
                } else if self.starting.is_none()
                    && let Some(number) = self.buttons.iter().position(|one| one.contains(at))
                {
                    self.buttons[number].force_pressed_look();
                    self.starting = Some((number, PICTURES_PRESSED));
                }
                None
            }
            ScreenInput::Moved(Pointer::Mouse, at) | ScreenInput::Hovered(at) if !fit.has_touch => {
                let at = screen::to_design_space(at, fit.is_turned);
                for button in &mut self.buttons {
                    let over = button.contains(at);
                    button.set_hovered(over);
                }
                None
            }
            _ => None,
        }
    }

    /// The checkbox's own size, words and box together, as laid out.
    fn check_size(paper: &Paper) -> Vec2 {
        let words = paper.width(texts::TITLE_HARD_MODE, CHECK_SIZE);
        Vec2::new(
            CHECK_MARGIN * 2.0 + CHECK_BOX + CHECK_GAP + words,
            CHECK_MARGIN * 2.0 + line_height(CHECK_SIZE),
        )
    }

    /// Where it is drawn: scaled about its own middle, in the middle of the screen.
    fn check_drawn(paper: &Paper) -> Rect {
        let size = Self::check_size(paper);
        let middle = Vec2::new(screen::DESIGN_SIZE.x() / 2.0, CHECK_TOP + size.y() / 2.0);
        Rect::at(middle - size * (CHECK_SCALE / 2.0), size * CHECK_SCALE)
    }

    /// The larger each way of the buttons' margin of 5% and the reach a thumb needs.
    fn check_catch(&self, paper: &Paper) -> Rect {
        let drawn = Self::check_drawn(paper);
        let margin = screen::margin_rect(drawn);
        let reach = drawn.grow(CHECK_REACH);
        let least = Vec2::new(
            base::floats::minf(reach.position.x(), margin.position.x()),
            base::floats::minf(reach.position.y(), margin.position.y()),
        );
        let most = Vec2::new(
            base::floats::maxf(reach.end().x(), margin.end().x()),
            base::floats::maxf(reach.end().y(), margin.end().y()),
        );
        Rect::at(least, most - least)
    }

    pub fn draw(&self, paper: &Paper, list: &mut DrawList) {
        let Some(opens) = self.opens else {
            return;
        };
        let (wide, tall) = (screen::DESIGN_SIZE.x(), screen::DESIGN_SIZE.y());
        let half = Vec2::new(wide, tall / 2.0);
        lay(list, SCRIM, Shape::Filled(Rect::at(Vec2::ZERO, half)));
        lay(
            list,
            SCRIM,
            Shape::Filled(Rect::at(Vec2::new(0.0, tall / 2.0), half)),
        );
        // The name, the premise and the controls, together in the middle of the upper half.
        let premise = Style::plain(18.0, PREMISE);
        let lines = [
            (
                texts::TITLE_NAME,
                Style::plain(64.0, palette::TITLE_TEXT).outlined(8.0, 1.0),
            ),
            (texts::TITLE_PREMISE, premise),
            (texts::TITLE_BODY, Style::plain(32.0, BODY)),
        ];
        let height = |words: &str, size| block_height(words.split('\n').count(), size);
        let whole: f64 = lines
            .iter()
            .map(|(words, style)| height(words, style.size))
            .sum();
        let mut top = ((tall / 2.0 - whole - TOP_GAP * 2.0) / 2.0).floor();
        for (words, style) in lines {
            centered(list, paper, words, wide / 2.0, top, style);
            top += height(words, style.size) + TOP_GAP;
        }
        let captions = [
            texts::TITLE_CAPTION_JOYSTICK,
            texts::TITLE_CAPTION_TAP,
            texts::TITLE_CAPTION_JOYSTICK,
        ];
        for ((button, caption), middle) in self.buttons.iter().zip(captions).zip(BUTTONS) {
            button.draw(paper, list);
            let top = middle.y() + crate::button::RADIUS + CAPTION_GAP;
            let caption = wrap_words(paper, caption, 15.0, CAPTION_WIDTH);
            centered(
                list,
                paper,
                &caption,
                middle.x(),
                top,
                Style::plain(15.0, BODY),
            );
        }
        let hint = if opens.again {
            texts::TITLE_HINT_AGAIN
        } else {
            texts::TITLE_HINT_BEGIN
        };
        centered(
            list,
            paper,
            hint,
            wide / 2.0,
            HINT_TOP,
            Style::plain(HINT_SIZE, HINT),
        );
        if opens.new_game {
            self.draw_the_checkbox(paper, list);
        } else if opens.mode_decided {
            let name = if opens.in_hard_mode {
                texts::TITLE_MODE_HARD
            } else {
                texts::TITLE_MODE_NORMAL
            };
            centered(
                list,
                paper,
                name,
                wide / 2.0,
                MODE_TOP,
                Style::plain(22.0, PREMISE),
            );
        }
        if !self.version.is_empty() {
            let left = wide - VERSION_FROM_THE_RIGHT - paper.width(self.version, VERSION_SIZE);
            line(
                list,
                self.version,
                left,
                tall - VERSION_FROM_THE_FOOT,
                Style::plain(VERSION_SIZE, VERSION),
            );
        }
    }

    fn draw_the_checkbox(&self, paper: &Paper, list: &mut DrawList) {
        let drawn = Self::check_drawn(paper);
        let edge = Vec2::new(
            CHECK_MARGIN,
            (drawn.size.y() / CHECK_SCALE - CHECK_BOX) / 2.0,
        );
        let frame = Rect::at(
            drawn.position + edge * CHECK_SCALE,
            Vec2::new(CHECK_BOX, CHECK_BOX) * CHECK_SCALE,
        );
        // The box the engine lays there: a plate of the buttons' colors with round corners, darkened while it is empty.
        let corner = CHECK_CORNER * CHECK_SCALE;
        lay(
            list,
            palette::BUTTON_FILL,
            Shape::Outline(rounded(frame, corner)),
        );
        let inside = frame.grow(-CHECK_SCALE);
        let (fill, color) = if self.is_checked {
            (palette::BUTTON_PRESSED, BODY)
        } else {
            (CHECK_EMPTY, PREMISE)
        };
        lay(list, fill, Shape::Outline(rounded(inside, corner)));
        let mut rim = rounded(frame.grow(-CHECK_SCALE / 2.0), corner);
        rim.push(rim[0]);
        lay(list, palette::BUTTON_HOVER, Shape::Line(rim, CHECK_SCALE));
        if self.is_checked
            && let Some(mark) = paper.pictures.find(CHECK_PICTURE)
        {
            lay(list, CHECK_MARK, Shape::picture(mark, frame));
        }
        let size = CHECK_SIZE * CHECK_SCALE;
        let left = frame.end().x() + CHECK_GAP * CHECK_SCALE;
        let top = drawn.position.y() + CHECK_MARGIN * CHECK_SCALE;
        line(
            list,
            texts::TITLE_HARD_MODE,
            left,
            top,
            Style::plain(size, color),
        );
    }
}

/// The outline of a box whose corners are quarter rounds of `radius`, clockwise from the left of the upper left one.
fn rounded(on: Rect, radius: f64) -> Vec<Vec2> {
    let (from, to) = (on.position, on.end());
    let middles = [
        Vec2::new(from.x() + radius, from.y() + radius),
        Vec2::new(to.x() - radius, from.y() + radius),
        Vec2::new(to.x() - radius, to.y() - radius),
        Vec2::new(from.x() + radius, to.y() - radius),
    ];
    let quarter = std::f64::consts::FRAC_PI_2;
    let mut points = Vec::new();
    for (number, middle) in (0..).zip(middles) {
        let begins = std::f64::consts::PI + quarter * f64::from(number);
        for piece in 0..=CORNER_PIECES {
            let angle = begins + quarter * f64::from(piece) / f64::from(CORNER_PIECES);
            let way = Vec2::new(base::angles::cos(angle), base::angles::sin(angle));
            points.push(middle + way * radius);
        }
    }
    points
}

#[cfg(test)]
mod tests;
