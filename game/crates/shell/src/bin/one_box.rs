//! A page to try the shell with until the root is there: one colored box that the arrow keys and a held finger move, thirty
//! steps a second and drawn between the last two. `tools/game.sh page one_box` builds it.
//!
//! It draws through the card as the game does, with a few small programs of its own: the box is read from a kept picture,
//! and a patch in the upper left corner shows the canvas as it was copied where the box stands, its red and blue changed
//! over. So a surface that is made again and a window that changes its size are seen on it.
//!
//! Words of its address, for `shell/page/check.mjs`: `sheet=<address>` fetches a sheet and lays it in the upper right
//! corner, `noise=<address>` is the card's noise and lies left of it, `old=<name>` reads a file of the old game's,
//! `save=<text>` writes one text, `cut=yes` cuts the picture to a part of the canvas, and `break=<step>` breaks the game at
//! that step. What came of each stands in the log.

use base::{BuildInfo, Color, Rect, Vec2};
use paint::SheetId;
use paint::card::{
    CardCall, CardProgram, CardSetup, CardTarget, CardTexture, CardWork, KeptPicture, QUAD_BYTES,
    READS,
};
use ports::{Key, ScreenInput};
use shell::{Asks, Game, Lent, Setup, SheetFile, Start};

const SHEET: SheetId = SheetId(0);
/// Px of the presented layout in one step.
const PACE: f64 = 8.0;
const LARGE: f64 = 60.0;
const GROUND: Color = Color::new(0.09, 0.09, 0.11);
const BOX: Color = Color::new(0.95, 0.75, 0.3);
/// Px of the canvas each corner's patch is large.
const PATCH: f64 = 48.0;
/// The side of the kept picture the box's color lies in.
const KEPT: i32 = 4;

/// The programs, by their lines in [`setup`].
const PLAIN: usize = 0;
const FROM_KEPT: usize = 1;
const PICTURE: usize = 2;
const COPY: usize = 3;

const VERTEX: &str = "#version 300 es
precision highp float;
layout(location = 0) in vec4 upper;
layout(location = 1) in vec2 lower_left;
layout(location = 2) in vec4 part;
layout(location = 3) in vec4 dye;
uniform vec2 surface;
out vec2 at;
flat out vec4 tint;
void main() {
    vec2 corner = vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1));
    vec2 place = upper.xy + (upper.zw - upper.xy) * corner.x + (lower_left - upper.xy) * corner.y;
    at = part.xy + part.zw * corner;
    tint = dye;
    gl_Position = vec4(place / surface * 2.0 - vec2(1.0, sign(surface.y)), 0.0, 1.0);
}
";

/// What each program makes of a px, after the lines they share.
const FRAGMENTS: [&str; 4] = [
    "color = tint;",
    "color = texture(read0, vec2(0.5));",
    "vec4 seen = texture(read0, at); color = vec4(seen.rgb * seen.a, seen.a);",
    "color = vec4(texelFetch(read0, ivec2(at), 0).bgr, 1.0);",
];

fn setup(noise: &'static str) -> CardSetup {
    let program = |name, body: &str| CardProgram {
        name,
        vertex: VERTEX.to_owned(),
        fragment: format!(
            "#version 300 es\nprecision highp float;\nuniform sampler2D read0;\nin vec2 at;\nflat in vec4 tint;\n\
             out vec4 color;\nvoid main() {{ {body} }}\n"
        ),
    };
    CardSetup {
        programs: ["plain", "from the kept", "a picture", "the copied canvas"]
            .into_iter()
            .zip(FRAGMENTS)
            .map(|(name, body)| program(name, body))
            .collect(),
        kept: vec![KeptPicture {
            width: KEPT,
            height: KEPT,
        }],
        noise,
    }
}

/// One rectangle as a call of its own.
fn lay(
    work: &mut CardWork,
    program: usize,
    on: CardTarget,
    at: Rect,
    part: [f32; 4],
    tint: Color,
    read: Option<CardTexture>,
) {
    let first = work.count();
    let (from, to) = (at.position, at.end());
    let numbers = [from.x, from.y, to.x, from.y, from.x, to.y]
        .into_iter()
        .chain(part)
        .chain([tint.r, tint.g, tint.b, tint.a]);
    for number in numbers {
        work.quads.extend(number.to_le_bytes());
    }
    // The four bytes of how it is drawn, which these programs do not read.
    work.quads.resize((first + 1) * QUAD_BYTES as usize, 0);
    let mut reads = [None; READS];
    reads[0] = read;
    work.calls.push(CardCall {
        program,
        on,
        is_laid_over: true,
        quads: first..first + 1,
        numbers: 0..0,
        reads,
    });
}

/// The part of the canvas the picture is cut to where the address asks for it: nowhere in the middle, so that one counted
/// from the wrong side shows.
const CUT: [i32; 4] = [40, 100, 200, 100];

struct OneBox {
    at: Vec2,
    before: Vec2,
    held: [bool; 4],
    finger: Option<Vec2>,
    steps: u32,
    has_noise: bool,
    is_cut: bool,
    /// It keeps a file of its own for the player.
    has_file: bool,
    /// Filled anew for each picture.
    work: CardWork,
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
            ScreenInput::Hovered(_) => {}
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

    fn draw(&mut self, lent: &Lent<'_>, has_sheet: bool) {
        let seen = self.before.lerp(self.at, lent.turn.into);
        let lies = lent.fit.on_the_window();
        let by = lies.size.x() / lent.fit.presented().x();
        let size = Vec2::ONE * LARGE * by;
        let middle = lies.position + seen * by;
        let work = &mut self.work;
        work.clear();
        work.area = if self.is_cut {
            CUT
        } else {
            let window = lent.fit.window;
            [0, 0, window.x() as i32, window.y() as i32]
        };
        let whole = Rect::new(0.0, 0.0, f64::from(KEPT), f64::from(KEPT));
        let none = [0.0; 4];
        lay(work, PLAIN, CardTarget::Kept(0), whole, none, BOX, None);
        lay(work, PLAIN, CardTarget::Glass, lies, none, GROUND, None);
        let on = Rect::at(middle - size / 2.0, size);
        let kept = Some(CardTexture::Kept(0));
        lay(work, FROM_KEPT, CardTarget::Glass, on, none, BOX, kept);
        let width = lent.fit.window.x();
        let patch = Vec2::ONE * PATCH;
        let corners = [
            (has_sheet, CardTexture::Sheet(SHEET), 1.0),
            (self.has_noise, CardTexture::Noise, 2.0),
        ];
        for (is_wanted, texture, from_the_right) in corners {
            if is_wanted {
                let on = Rect::at(Vec2::new(width - PATCH * from_the_right, 0.0), patch);
                let all = [0.0, 0.0, 1.0, 1.0];
                let read = Some(texture);
                lay(
                    work,
                    PICTURE,
                    CardTarget::Glass,
                    on,
                    all,
                    Color::WHITE,
                    read,
                );
            }
        }
        // The copy counts its rows from the foot.
        let up = lent.fit.window.y() - middle.y();
        let there = [middle.x, up as f32, 0.0, 0.0];
        let on = Rect::at(Vec2::ZERO, patch);
        let read = Some(CardTexture::Copied);
        lay(work, COPY, CardTarget::Glass, on, there, Color::WHITE, read);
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
    fn file_link(&self) -> Option<&'static str> {
        self.has_file.then_some("Save the steps")
    }

    fn file(&mut self, time_of_day: &str) -> Option<(String, String)> {
        let text = format!("{{\"steps\":{}}}", self.steps);
        Some((format!("box-steps-{time_of_day}.json"), text))
    }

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
        self.draw(lent, word(query, "sheet").is_some());
        if !lent.surface.is_ready() {
            return;
        }
        lent.surface.carry_out(&self.work);
        lent.figures.reach("she_can_walk", *lent.now);
    }

    fn surface_is_new(&mut self) {}
}

fn main() {
    // Kept for as long as the page lives, as the setup asks.
    let noise = |query: &str| -> &'static str {
        word(query, "noise").map_or("", |address| Box::leak(address.to_owned().into_boxed_str()))
    };
    let card = move |query: &str| setup(noise(query));
    let build = BuildInfo::handed_in(None, None, None);
    shell::run(true, &build, &[], &[], card, |start: &Start| {
        let middle = Vec2::new(360.0, 360.0);
        let game = OneBox {
            at: middle,
            before: middle,
            held: [false; 4],
            finger: None,
            steps: 0,
            has_noise: word(&start.query, "noise").is_some(),
            is_cut: word(&start.query, "cut").is_some(),
            has_file: word(&start.query, "file").is_some(),
            work: CardWork::default(),
        };
        let address = word(&start.query, "sheet").unwrap_or("none").to_owned();
        let files = vec![SheetFile { address }];
        let asks = Asks {
            files,
            build: "one box".to_owned(),
            has_touch: start.has_touch,
            most_px: None,
            is_a_first_look: true,
            shows_figures: true,
            shows_start_times: false,
        };
        Setup::new(Box::new(game), asks)
    });
}
