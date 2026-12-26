//! A page to try the shell with until the root is there: one colored box that the arrow keys and a held finger move, thirty
//! steps a second and drawn between the last two. `tools/game.sh page one_box` builds it.
//!
//! Words of its address, for `shell/page/check.mjs`: `sheet=<address>` fetches a sheet, `old=<name>` reads a file of the old game's, `save=<text>`
//! writes one text, and `break=<step>` breaks the game at that step. What came of each stands in the log.

use base::{Color, Rect, Vec2};
use paint::SheetId;
use ports::{Key, ScreenInput};
use shell::{Game, Lent, Setup, SheetFile, Start};

const SHEET: SheetId = SheetId(0);
/// Px of the presented layout in one step.
const PACE: f64 = 8.0;
const LARGE: f64 = 60.0;
const GROUND: Color = Color::new(0.09, 0.09, 0.11);
const BOX: Color = Color::new(0.95, 0.75, 0.3);

struct OneBox {
    at: Vec2,
    before: Vec2,
    held: [bool; 4],
    finger: Option<Vec2>,
    steps: u32,
}

/// What stands behind `name=` in the address.
fn word<'a>(query: &'a str, name: &str) -> Option<&'a str> {
    let pairs = query.trim_start_matches('?').split('&');
    let mut pairs = pairs.filter_map(|pair| pair.split_once('='));
    pairs.find_map(|(here, said)| (here == name).then_some(said))
}

impl OneBox {
    fn hear(&mut self, input: ScreenInput) {
        match input {
            ScreenInput::Down(_, at) | ScreenInput::Moved(_, at) => self.finger = Some(at),
            ScreenInput::Up(..) => self.finger = None,
            ScreenInput::Key { key, is_down, .. } => {
                let ways = [Key::Left, Key::Right, Key::Up, Key::Down];
                if let Some(way) = ways.iter().position(|way| *way == key) {
                    self.held[way] = is_down;
                }
            }
            ScreenInput::KeysLost => self.held = [false; 4],
            ScreenInput::Hidden | ScreenInput::CameBack => {}
        }
    }

    fn step(&mut self, breaks_at: Option<u32>) {
        self.before = self.at;
        let one = |way: usize| f64::from(u8::from(self.held[way]));
        self.at += Vec2::new(one(1) - one(0), one(3) - one(2)) * PACE;
        if let Some(finger) = self.finger {
            self.at = self.at.move_toward(finger, PACE);
        }
        self.steps += 1;
        assert!(breaks_at != Some(self.steps), "broken on purpose");
    }
}

impl Game for OneBox {
    fn picture(&mut self, lent: &mut Lent<'_>) {
        let query = lent.query;
        if *lent.picture == 0 {
            if let Some(fault) = lent.fault {
                lent.page.log(&fault.line());
            }
            if let Some(kept) = lent.store.read("box") {
                lent.page.log(&format!("kept {kept}"));
            }
            if let Some(text) = word(query, "save") {
                lent.store.write("box", text);
            }
            if let Some(name) = word(query, "old") {
                lent.old_files.ask(name);
            }
            if word(query, "sheet").is_some() {
                lent.sheets.need(&[SHEET], *lent.now);
            }
        }
        for (name, text) in lent.old_files.take() {
            lent.page.log(&format!("old {name}: {text:?}"));
        }
        for settled in lent.settled {
            lent.page.log(&format!("settled {settled:?}"));
        }
        for problem in lent.sheets.take_problems() {
            lent.page.log(&problem);
        }
        lent.sheets.name(
            if word(query, "sheet").is_some() {
                &[SHEET]
            } else {
                &[]
            },
            *lent.now,
        );
        let (here, of) = lent.sheets.ready();
        lent.loading.say("the pictures", here, of);
        for input in lent.input {
            self.hear(*input);
        }
        let breaks_at = word(query, "break").and_then(|step| step.parse().ok());
        for _ in 0..lent.turn.steps {
            self.step(breaks_at);
        }
        let seen = self.before.lerp(self.at, lent.turn.into);
        let lies = lent.fit.on_the_window();
        let by = lies.size.x() / lent.fit.presented().x();
        let size = Vec2::ONE * LARGE * by;
        lent.surface.clear(Color::BLACK);
        lent.surface.fill(lies, GROUND);
        let on = Rect::at(lies.position + seen * by - size / 2.0, size);
        lent.surface.fill(on, BOX);
        lent.figures.reach("she_can_walk", *lent.now);
    }

    fn surface_is_new(&mut self) {}
}

fn main() {
    shell::run(&[], |start: &Start| {
        let middle = Vec2::new(360.0, 360.0);
        let game = OneBox {
            at: middle,
            before: middle,
            held: [false; 4],
            finger: None,
            steps: 0,
        };
        let address = word(&start.query, "sheet").unwrap_or("none").to_owned();
        let files = vec![SheetFile { address }];
        Setup::new(Box::new(game), files, "one box".to_owned(), start.has_touch).with_figures(true)
    });
}
