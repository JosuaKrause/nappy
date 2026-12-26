//! The old game's own answers, asked by `game/recordings/controls/ask.sh`: the same fingers, clicks and keys give her step
//! the same way, to the bit.

use base::{GroundRule, Vec2};
use controls::{Asked, Controls, Glass, Now, Side};
use paint::{DrawList, FakePictures, Shape};
use ports::{Key, Pointer, ScreenFit, ScreenInput};
use rows::controls_mode::Mode;

struct Words<'a>(std::str::SplitWhitespace<'a>);

impl Words<'_> {
    fn word(&mut self) -> &str {
        self.0.next().expect("the line is whole")
    }
    fn whole(&mut self) -> i64 {
        self.word().parse().expect("a whole number")
    }
    fn is(&mut self) -> bool {
        self.whole() == 1
    }
    fn part(&mut self) -> f32 {
        f32::from_bits(u32::from_str_radix(self.word(), 16).expect("bits"))
    }
    fn place(&mut self) -> Vec2 {
        let x = self.part();
        Vec2 { x, y: self.part() }
    }
    fn who(&mut self) -> Pointer {
        match self.whole() {
            -2 => Pointer::Mouse,
            finger => Pointer::Finger(finger as i32),
        }
    }
    /// The engine's number of a key.
    fn key(&mut self) -> Key {
        match self.whole() {
            4_194_319 => Key::Left,
            4_194_320 => Key::Up,
            4_194_321 => Key::Right,
            4_194_322 => Key::Down,
            4_194_325 => Key::Shift,
            letter => Key::Sign(char::from(u8::try_from(letter).expect("a letter"))),
        }
    }
}

/// `place` as a test shows it, -0.0 told from 0.0.
fn bits(place: Vec2) -> String {
    format!("{:08x} {:08x}", place.x.to_bits(), place.y.to_bits())
}

struct Session {
    controls: Controls,
    now: Now,
    is_detained: bool,
    pauses: u32,
}

impl Session {
    fn new(has_touch: bool, is_turned: bool) -> Self {
        let mut controls = Controls::new(has_touch, &FakePictures::default());
        controls.turn(is_turned);
        controls.match_the_pause(false);
        let now = Now {
            is_stopped: false,
            milliseconds: 0.0,
            picture: 0,
            her: None,
            glass: Glass::of_a_camera(Vec2::ZERO, 2.0, is_turned),
        };
        Self {
            controls,
            now,
            is_detained: false,
            pauses: 0,
        }
    }

    fn take(&mut self, input: ScreenInput, ground: &GroundRule) {
        let asked = self.controls.take(input, true, &self.now, ground);
        self.pauses += u32::from(asked == Some(Asked::Pause));
    }

    fn happen(&mut self, what: &str, words: &mut Words, ground: &GroundRule) {
        match what {
            "c" => {
                let mode = [Mode::Joystick, Mode::Tap][words.whole() as usize];
                let side = [Side::Left, Side::Right][words.whole() as usize];
                self.controls.set_mode(mode, side);
            }
            "g" => {
                self.now.her = Some(words.place());
                self.now.glass = Glass {
                    right: words.place(),
                    down: words.place(),
                    origin: words.place(),
                };
            }
            "t" => self.now.milliseconds = words.whole() as f64,
            "d" => self.take(ScreenInput::Down(words.who(), words.place()), ground),
            "m" => self.take(ScreenInput::Moved(words.who(), words.place()), ground),
            "u" => self.take(ScreenInput::Up(words.who(), words.place()), ground),
            "k" => {
                let key = ScreenInput::Key {
                    key: words.key(),
                    is_down: words.is(),
                    is_repeat: words.is(),
                    has_modifier: words.is(),
                };
                self.take(key, ground);
            }
            "l" => self.take(ScreenInput::KeysLost, ground),
            "r" => self.controls.remember_before_the_pause(),
            "p" => {
                self.now.is_stopped = words.is();
                self.controls.match_the_pause(self.now.is_stopped);
            }
            "b" => self.controls.go_on_after_the_pause(ground),
            "w" => self.controls.wait_at_her_door(),
            "h" => self.controls.walk_with_the_held_finger(&self.now, ground),
            "e" => self.controls.stand_still_after_the_hold(),
            "i" => self.is_detained = words.is(),
            "n" => self.now.picture += 1,
            _ => panic!("no such thing: {what}"),
        }
    }

    fn answer(&mut self, ground: &GroundRule) -> String {
        let keys = self.controls.her_keys(ground);
        let knob = if self.is_detained {
            Vec2::ZERO
        } else {
            keys.way.normalized()
        };
        let pauses = std::mem::take(&mut self.pauses);
        format!(
            "{} {} {} {pauses}",
            bits(keys.way),
            u8::from(keys.runs),
            bits(knob)
        )
    }
}

/// The controls draw with the numbers the old ones have, measured on what they draw.
fn the_buttons_are_drawn_by(words: &mut Words, ground: &GroundRule) {
    let name = |name: &str| (name.to_owned(), Vec2::new(128.0, 128.0));
    let pictures = FakePictures(vec![name("ui/pause"), name("ui/run")]);
    let mut controls = Controls::new(true, &pictures);
    controls.set_mode(Mode::Joystick, Side::Left);
    controls.match_the_pause(false);
    let now = Session::new(true, false).now;
    let mut press = |key| {
        let key = ScreenInput::Key {
            key,
            is_down: true,
            is_repeat: false,
            has_modifier: false,
        };
        controls.take(key, true, &now, ground);
        let mut list = DrawList::default();
        controls.draw(None, ground, 1.0, &mut list);
        list.drawn()
            .iter()
            .map(|thing| thing.what.clone())
            .collect::<Vec<_>>()
    };
    let (walking, running) = (press(Key::Up), press(Key::Shift));
    let painted = |what: &Shape| match what {
        Shape::Picture { on, .. } => (on.center(), on.size.x() / 2.0 * 62.5 / 64.0),
        Shape::Outline(points) | Shape::Line(points, _) => {
            let around = if points.first() == points.last() {
                &points[1..]
            } else {
                points
            };
            let sum = around.iter().fold(Vec2::ZERO, |sum, at| sum + *at);
            let middle = sum / around.len() as f64;
            (middle, middle.distance_to(points[0]))
        }
        _ => panic!("no button: {what:?}"),
    };
    let (pause, pause_radius) = painted(&walking[0]);
    let (ring, ring_radius) = painted(&walking[2]);
    let (knob, knob_radius) = painted(&walking[3]);
    let near = |here: f64, old: f64| assert!((here - old).abs() < 0.01, "{here} for {old}");
    near(pause.distance_to(words.place()), 0.0);
    let measured = [
        pause_radius,
        ring_radius,
        painted(&walking[1]).1,
        knob_radius,
        knob.distance_to(ring),
        painted(&running[3]).1 / knob_radius,
    ];
    for here in measured {
        near(here, f64::from(words.part()));
    }
}

#[test]
fn the_same_touches_give_the_same_way() {
    let folder = std::env::var("OLD_GAME_ANSWERS")
        .unwrap_or_else(|_| concat!(env!("CARGO_MANIFEST_DIR"), "/tests/old_game").to_owned());
    let answers = std::fs::read_to_string(format!("{folder}/controls.answers"))
        .expect("the old game's answers stand beside the tests");
    let ground = GroundRule::shipped();
    let mut session = Session::new(false, false);
    let (mut asked, mut windows, mut numbers, mut wrong) = (0, 0, 0, Vec::new());
    for (number, line) in answers.lines().enumerate() {
        let (what, rest) = line.split_once(' ').unwrap_or((line, ""));
        let mut words = Words(rest.split_whitespace());
        match what {
            "s" => session = Session::new(words.is(), words.is()),
            "o" => {
                windows += 1;
                let window = Vec2::new(words.whole() as f64, words.whole() as f64);
                let fit = ScreenFit {
                    window,
                    is_turned: words.is(),
                    has_touch: true,
                };
                let (at, old) = (words.place(), words.place());
                let here = fit.to_presented(at);
                if bits(here) != bits(old) {
                    wrong.push(format!("line {}: {line}: {here:?} for {old:?}", number + 1));
                }
            }
            "v" => {
                numbers += 1;
                the_buttons_are_drawn_by(&mut words, &ground);
            }
            "=" => {
                asked += 1;
                let here = session.answer(&ground);
                if here != rest {
                    wrong.push(format!("line {}: {rest} here {here}", number + 1));
                }
            }
            _ => session.happen(what, &mut words, &ground),
        }
    }
    assert!(
        asked >= 6000 && windows == 72 && numbers == 1,
        "{asked} and {windows} asked"
    );
    let first = &wrong[..wrong.len().min(8)];
    assert!(wrong.is_empty(), "{} differ, first {first:#?}", wrong.len());
}
