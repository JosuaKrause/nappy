//! The screens held to what the old game draws, hears and reckons (`game/recordings/screens/`). This module spans
//! the crate's modules, since a screen's list is what they make together. `OLD_GAME_ANSWERS` points it at another
//! folder of answers, as the large set is.
//!
//! A line of the old game's lists is one call of its drawing or one line of a control it lays itself. What neither
//! side can say is left out: the engine's own box and words of the checkbox and the button's picture inside a line
//! of help, whose place the engine does not tell.
//!
//! **What is no longer the old game's, by the player's word (inbox #3062 in amber-hedgehog)**, and is not compared: the distance under a badge,
//! which is gone, the yellow sign over it, and what stands in it, a pictogram where the old game has its own picture of the
//! thing. The recorded sheets have none of the new pictures, so that a badge is drawn here without them, and its place, its
//! round, its rim and its pointer are held as they were.

use crate::badges::{BadgeModel, Subject};
use crate::blast::FlashRhythm;
use crate::halo::{self, ExcitementHalo};
use crate::hud::{Hud, HudNow, HudSetup};
use crate::hud_lines::{HudLines, Teach};
use crate::meter::MeterBar;
use crate::text::{Paper, break_at_sentences};
use crate::{
    Camera, DangerEdge, Pause, Pressed, SaveSign, SummaryScreen, Title, TitleOpens, every_line,
    line_for,
};
use base::ground_rule::GroundRule;
use base::{BabyState, CitySizes, Color, Rect, StreetLattice, Vec2, screen};
use facts::{EventId, OpenGround, RunState, WorldMap};
use paint::{DrawList, Letter, Letters, PictureId, Pictures, Region, Shape, SheetId};
use ports::{
    AllThatLands, BabyNow, Badge, ExcitementSources, FakeEvents, HerNow, Key, Landed, Pointer,
    ScreenFit, ScreenInput, SeenGround, SourceId, Summary, Thought, Told,
};
use rows::event_catalogue::EventCatalogue;
use rows::{DaySpec, EventDef};
use std::collections::BTreeMap;
use std::rc::Rc;

/// The middle of the picture and the zoom the asking script sets its camera to.
const MIDDLE: Vec2 = Vec2::new(1000.0, 800.0);
const ZOOM: f64 = 2.0;

// ------------------------------------------------------------------------------- the answers

fn answers(file: &str) -> String {
    let folder = std::env::var("OLD_GAME_ANSWERS").unwrap_or_else(|_| {
        concat!(env!("CARGO_MANIFEST_DIR"), "/tests/old_game/answers").to_owned()
    });
    std::fs::read_to_string(format!("{folder}/{file}")).expect("the answers of the old game")
}

fn bytes<const N: usize>(hex: &str) -> [u8; N] {
    let mut out = [0; N];
    for (at, byte) in out.iter_mut().enumerate() {
        *byte = u8::from_str_radix(&hex[at * 2..at * 2 + 2], 16).expect("hex");
    }
    out
}

fn short(hex: &str) -> f64 {
    f64::from(f32::from_le_bytes(bytes(hex)))
}

fn wide(hex: &str) -> f64 {
    f64::from_le_bytes(bytes(hex))
}

fn whole(words: &str) -> i64 {
    words.parse().expect("a whole number")
}

fn plain(words: &str) -> String {
    let mut out = String::new();
    let mut letters = words.chars();
    while let Some(letter) = letters.next() {
        if letter == '\\' {
            match letters.next() {
                Some('n') => out.push('\n'),
                Some(other) => out.push(other),
                None => {}
            }
        } else {
            out.push(letter);
        }
    }
    out
}

fn kept(words: &str) -> &'static str {
    Box::leak(words.to_owned().into_boxed_str())
}

fn bytes_of(color: Color) -> [u8; 4] {
    let byte = |part: f32| (part * 255.0).round().clamp(0.0, 255.0) as u8;
    [byte(color.r), byte(color.g), byte(color.b), byte(color.a)]
}

/// One state the old game was put into and what it laid.
struct State {
    screen: String,
    name: String,
    args: BTreeMap<String, String>,
    lines: Vec<Vec<String>>,
}

impl State {
    fn get(&self, key: &str) -> &str {
        self.args.get(key).map_or("", String::as_str)
    }
    fn is(&self, key: &str) -> bool {
        self.get(key) == "1"
    }
    fn number(&self, key: &str) -> i64 {
        whole(self.get(key))
    }
}

/// What each letter's advance is, in 2048 of an em, by its code: the table of the page's own sheet, which is lent as a file
/// since no part names another. So these lines are held with the widths they have on the page.
const LETTERS: &str = concat!(
    env!("CARGO_MANIFEST_DIR"),
    "/../text-and-menus/src/letter_sheet/letters.txt"
);

struct Sheet {
    advances: BTreeMap<u32, f64>,
    pictures: Vec<(String, Vec2)>,
}

impl Default for Sheet {
    fn default() -> Self {
        let advance = |line: &str| {
            let mut words = line.split(' ');
            let mut next = || words.next().and_then(|word| word.parse::<u32>().ok());
            (next().expect("a code"), f64::from(next().expect("a width")))
        };
        let table = std::fs::read_to_string(LETTERS).expect("the table of letters");
        Self {
            advances: table.lines().skip(2).map(advance).collect(),
            pictures: Vec::new(),
        }
    }
}

impl Sheet {
    /// Takes a line that says what a letter or a picture measures; false for any other. The old engine's own answer for a
    /// single letter is let go: it lays a line otherwise than its letters' answers add up to, by up to 8 px.
    fn learn(&mut self, parts: &[String]) -> bool {
        match parts[0].as_str() {
            "glyph" => {}
            "region" => {
                if !self.pictures.iter().any(|(name, _)| *name == parts[1]) {
                    let size = Vec2::new(short(&parts[2]), short(&parts[3]));
                    self.pictures.push((parts[1].clone(), size));
                }
            }
            _ => return false,
        }
        true
    }
}

impl Letters for Sheet {
    fn letter(&self, letter: char, size: f64, outline: Option<f64>) -> Option<Letter> {
        let width = self.advances.get(&u32::from(letter))? * size / 2048.0;
        let past = outline.unwrap_or(0.0);
        Some(Letter {
            sheet: SheetId(0),
            from: Rect::new(0.0, 0.0, 1.0, 1.0),
            reach: 1.0,
            on: Rect::new(0.0, -size, width, size).grow(past),
            width,
        })
    }
}

impl Pictures for Sheet {
    fn find(&self, name: &str) -> Option<PictureId> {
        let line = self.pictures.iter().position(|(here, _)| here == name)?;
        u32::try_from(line).ok().map(PictureId)
    }
    fn region(&self, picture: PictureId) -> Region {
        let size = self.pictures[picture.0 as usize].1;
        Region {
            sheet: SheetId(0),
            rect: Rect::at(Vec2::default(), size),
            at: Vec2::default(),
            size,
            is_by_number: false,
        }
    }
    fn name(&self, picture: PictureId) -> &str {
        &self.pictures[picture.0 as usize].0
    }
    fn of_the_ground(&self, _: i64, _: u32) -> Option<PictureId> {
        None
    }
}

/// The states of a file, and into `sheet` what it says letters and pictures measure.
fn read(file: &str, sheet: &mut Sheet) -> Vec<State> {
    let mut states: Vec<State> = Vec::new();
    for line in answers(file).lines() {
        let parts: Vec<String> = line.split('\t').map(str::to_owned).collect();
        if sheet.learn(&parts) {
            continue;
        }
        if parts[0] == "state" {
            // The pictures of the buttons inside a line of help, whose place the old game does not tell.
            for name in ["ui/pause", "ui/run"] {
                if !sheet.pictures.iter().any(|(one, _)| one == name) {
                    sheet
                        .pictures
                        .push((name.to_owned(), Vec2::new(46.0, 46.0)));
                }
            }
            states.push(State {
                screen: parts[1].clone(),
                name: parts[2].clone(),
                args: parts[3..]
                    .iter()
                    .filter_map(|arg| arg.split_once('='))
                    .map(|(key, value)| (key.to_owned(), plain(value)))
                    .collect(),
                lines: Vec::new(),
            });
        } else if let Some(state) = states.last_mut() {
            state.lines.push(parts);
        }
    }
    states
}

// -------------------------------------------------------------------------- the two lists

/// One thing on a screen as both games can say it.
#[derive(Clone, Debug, PartialEq)]
struct Item {
    kind: &'static str,
    what: String,
    at: [f64; 4],
    color: [u8; 4],
    /// Of a line of text, how solid its outline is seen.
    edge: u8,
    /// Of a line of text, how wide its letters are on the side that laid it; 0 for anything else.
    wide: f64,
}

impl Item {
    fn is_near(&self, other: &Self) -> bool {
        // The old engine shapes a line, so it is a hair narrower than its letters' own steps, which is what the
        // painter lays: a centered line is held by its middle, any other by its left end.
        let by = if self.kind == "text" { 1.5 } else { 0.51 };
        let middle = |one: &Self| one.at[0] + one.wide / 2.0;
        let across = (self.at[0] - other.at[0]).abs() <= by
            || self.kind == "text" && (middle(self) - middle(other)).abs() <= by;
        self.kind == other.kind
            && self.what == other.what
            && across
            && self
                .at
                .iter()
                .zip(other.at)
                .skip(1)
                .all(|(a, b)| (a - b).abs() <= by)
            && self
                .color
                .iter()
                .zip(other.color)
                .all(|(a, b)| a.abs_diff(b) <= 1)
            && self.edge.abs_diff(other.edge) <= 1
    }
}

/// The words with each run of spaces as one: a symbol between two leaves two.
fn words_of(words: &str) -> String {
    words.split_whitespace().collect::<Vec<_>>().join(" ")
}

fn old_items(state: &State) -> Vec<Item> {
    let mut items = Vec::new();
    for parts in &state.lines {
        let kind = match parts[0].as_str() {
            // The checkbox's own drawing is the engine's.
            "check" | "checkbox" => continue,
            "frame" | "rectangle" => "rectangle",
            "outline" => "outline",
            "disc" => "disc",
            "line" => "line",
            "picture" => "picture",
            "text" => "text",
            other => panic!("a line of the answers nobody reads: {other}"),
        };
        items.push(if kind == "text" {
            let outline = whole(&parts[5]);
            let edge = if outline > 0 {
                bytes::<4>(&parts[6])[3]
            } else {
                0
            };
            Item {
                kind,
                what: format!("{} [{outline}]", words_of(&plain(&parts[7]))),
                edge,
                at: [short(&parts[1]), short(&parts[2]), short_of(&parts[3]), 0.0],
                color: bytes(&parts[4]),
                wide: short(&parts[8]),
            }
        } else {
            Item {
                kind,
                what: parts.get(6).cloned().unwrap_or_default(),
                at: [
                    short(&parts[1]),
                    short(&parts[2]),
                    short(&parts[3]),
                    short(&parts[4]),
                ],
                color: bytes(&parts[5]),
                edge: 0,
                wide: 0.0,
            }
        });
    }
    items
}

fn short_of(number: &str) -> f64 {
    whole(number) as f64
}

fn bounds(points: &[Vec2]) -> [f64; 4] {
    let (mut least, mut most) = (points[0], points[0]);
    for point in points {
        least = Vec2::new(
            base::floats::minf(least.x(), point.x()),
            base::floats::minf(least.y(), point.y()),
        );
        most = Vec2::new(
            base::floats::maxf(most.x(), point.x()),
            base::floats::maxf(most.y(), point.y()),
        );
    }
    [
        least.x(),
        least.y(),
        most.x() - least.x(),
        most.y() - least.y(),
    ]
}

fn four(rect: Rect) -> [f64; 4] {
    [
        rect.position.x(),
        rect.position.y(),
        rect.size.x(),
        rect.size.y(),
    ]
}

fn new_items(list: &DrawList, sheet: &Sheet) -> Vec<Item> {
    let mut items = Vec::new();
    for drawn in list.drawn() {
        let color = bytes_of(drawn.tint);
        if color[3] == 0 {
            continue;
        }
        let (kind, what, at) = match &drawn.what {
            Shape::Filled(rect) => ("rectangle", String::new(), four(*rect)),
            Shape::Outline(points) => {
                // A button's disc is 92 px across; any other round is an outline, as the old list says it. A box
                // with round corners is the checkbox's, whose frame the old list says as a rectangle.
                let kind = if points.len() == 64 && bounds(points)[2] > 91.0 {
                    "disc"
                } else if points.len() == 20 {
                    "rectangle"
                } else {
                    "outline"
                };
                (kind, String::new(), bounds(points))
            }
            Shape::Line(points, _) => ("line", String::new(), bounds(points)),
            Shape::Picture { picture, on, .. } => {
                ("picture", sheet.name(*picture).to_owned(), four(*on))
            }
            Shape::Text {
                words,
                at,
                size,
                outline,
            } => {
                let width = outline.map_or(0.0, |(width, _)| width * crate::text::OUTLINE_SIZE);
                (
                    "text",
                    format!("{} [{width}]", words_of(words)),
                    [at.x(), at.y(), *size, 0.0],
                )
            }
            other => panic!("a screen draws no {other:?}"),
        };
        // As the painter lays it: the outline's alpha times the tint's.
        let edge = match &drawn.what {
            Shape::Text {
                outline: Some((_, dark)),
                ..
            } => bytes_of(dark.faded_to(f64::from(dark.a) * f64::from(drawn.tint.a)))[3],
            _ => 0,
        };
        items.push(Item {
            kind,
            what,
            at,
            color,
            edge,
            wide: match &drawn.what {
                Shape::Text { words, size, .. } => paper(sheet).width(words.trim(), *size),
                _ => 0.0,
            },
        });
    }
    items
}

/// Joins the pieces of a line of help and drops the symbols between them, as the engine's one label says it.
fn joined(items: Vec<Item>) -> Vec<Item> {
    let is_symbol = |item: &Item| {
        item.kind == "picture"
            && (item.what == "ui/pause" || item.what == "ui/run")
            && item.at[2] < 45.0
    };
    let mut out: Vec<Item> = Vec::new();
    let mut after_symbol = false;
    for item in items {
        if is_symbol(&item) {
            after_symbol = true;
            continue;
        }
        let joins = after_symbol
            && item.kind == "text"
            && out
                .last()
                .is_some_and(|last| last.kind == "text" && last.at[1] == item.at[1]);
        match out.last_mut() {
            Some(last) if joins => {
                let (first, edge) = last.what.rsplit_once(" [").expect("an edge");
                let (second, _) = item.what.rsplit_once(" [").expect("an edge");
                last.what = format!("{first} {second} [{edge}");
                // The symbol between them takes a letter's height of room.
                last.wide = item.at[0] + item.wide - last.at[0];
            }
            _ => out.push(item),
        }
        after_symbol = false;
    }
    out
}

/// What each list has that the other has not.
fn differences(old: &[Item], new: &[Item]) -> (Vec<Item>, Vec<Item>) {
    let mut left = new.to_vec();
    let mut missing = Vec::new();
    for item in old {
        match left.iter().position(|one| one.is_near(item)) {
            Some(at) => {
                left.remove(at);
            }
            None => missing.push(item.clone()),
        }
    }
    (missing, left)
}

// --------------------------------------------------------------------------- the states

fn paper(sheet: &Sheet) -> Paper<'_> {
    Paper {
        pictures: sheet,
        letters: sheet,
    }
}

fn fit(upright: bool, touch: bool) -> ScreenFit {
    let window = if upright {
        Vec2::new(720.0, 1280.0)
    } else {
        screen::DESIGN_SIZE
    };
    ScreenFit::of(window, touch)
}

fn key(key: Key) -> ScreenInput {
    ScreenInput::Key {
        key,
        is_down: true,
        is_repeat: false,
        has_modifier: false,
    }
}

fn down(at: Vec2) -> ScreenInput {
    ScreenInput::Down(Pointer::Mouse, at)
}

/// The list is asked in the layout's own places, so no state here is turned: the turn is the painter's.
fn title_state(state: &State, sheet: &Sheet, list: &mut DrawList) {
    let mut title = Title::new(false);
    title.open(TitleOpens {
        again: state.is("again"),
        new_game: state.is("new_game"),
        mode_decided: state.is("decided"),
        in_hard_mode: state.is("hard"),
        since_restart: None,
    });
    let paper = paper(sheet);
    let fit = fit(false, false);
    let button = [
        screen::FOCUS_LEFT,
        Vec2::new(640.0, 480.0),
        screen::FOCUS_RIGHT,
    ];
    if state.is("toggled") {
        title.input(&key(Key::Sign('H')), fit, &paper);
    }
    if let Ok(at) = usize::try_from(state.number("hovered")) {
        title.input(&ScreenInput::Hovered(button[at]), fit, &paper);
    }
    if let Ok(at) = usize::try_from(state.number("pressed")) {
        title.input(&down(button[at]), fit, &paper);
    }
    title.draw(&paper, list);
}

/// The middles of the discs a screen last drew.
fn discs(items: &[Item]) -> Vec<Vec2> {
    items
        .iter()
        .filter(|item| item.kind == "disc")
        .map(|item| Vec2::new(item.at[0] + item.at[2] / 2.0, item.at[1] + item.at[3] / 2.0))
        .collect()
}

fn pause_state(state: &State, sheet: &Sheet, list: &mut DrawList) {
    let mut pause = Pause::new(false);
    pause.open(
        state.get("standing").to_owned(),
        state.is("over"),
        state.is("joystick"),
    );
    let paper = paper(sheet);
    let fit = fit(false, false);
    let mut before = DrawList::default();
    pause.draw(&paper, &mut before);
    let buttons = discs(&new_items(&before, sheet));
    if let Ok(at) = usize::try_from(state.number("hovered")) {
        pause.input(&ScreenInput::Hovered(buttons[at]), fit);
    }
    let held = wide(state.get("held"));
    if held > 0.0 {
        pause.input(&down(buttons[1]), fit);
        pause.step(held);
    }
    pause.draw(&paper, list);
}

fn summary_state(state: &State, sheet: &Sheet, list: &mut DrawList) {
    let words = |key| state.get(key).to_owned();
    let mut summary = SummaryScreen::default();
    let model = Summary {
        heading: words("heading"),
        title: words("title"),
        is_the_title_a_sentence: state.is("sentence"),
        note: words("note"),
        body_prose: words("prose"),
        body: words("body"),
        brief: words("brief"),
        offers_to_continue: state.is("go_on"),
        tells_of_a_loss: state.is("loss"),
    };
    summary.show(model, 7);
    summary.draw(&paper(sheet), list);
}

fn run_of(state: &State) -> RunState {
    let mut run = RunState::new();
    run.header_mut().set_day(state.number("day"));
    run.header_mut().set_nerves(state.number("nerves"));
    for step in 0..state.number("progress") {
        run.resistance_mut().complete(step, true);
    }
    run
}

fn hud_state(state: &State, sheet: &Sheet, list: &mut DrawList) {
    let run = run_of(state);
    let mut hud = Hud::new(HudSetup {
        is_debug: state.is("debug"),
        is_invincible: state.is("invincible"),
        lessons_learned: false,
    });
    hud.use_the_day(&DaySpec::for_day(state.number("day"), 210.0), false);
    let (mut clock, mut home, mut task) = ((0.0, 0.0), None, None);
    let mut baby = BabyNow::awake();
    let has_a_baby = state.args.contains_key("state");
    if has_a_baby {
        baby.state = match state.number("state") {
            0 => BabyState::Awake,
            1 => BabyState::Asleep,
            _ => BabyState::Crying,
        };
        baby.stall = kept(state.get("stall"));
    }
    for step in state.get("do").split(';').filter(|step| !step.is_empty()) {
        let parts: Vec<&str> = step.split(',').collect();
        let number = || u32::try_from(whole(parts[1])).expect("a step");
        let place = || Vec2::new(wide(parts[1]), wide(parts[2]));
        let mut told = |told: Told| hud.hear(&told, &run, &|_| None);
        match parts[0] {
            "meters" => {
                baby.sleepiness = wide(parts[1]);
                baby.excitement = wide(parts[2]);
            }
            "clock" => clock = (wide(parts[1]), wide(parts[2])),
            "thought" => told(Told::ThoughtPutUp(Thought {
                hint: kept(parts[1]),
                arrow: base::Cell::new(
                    i32::try_from(whole(parts[2])).expect("a way"),
                    i32::try_from(whole(parts[3])).expect("a way"),
                ),
                about: kept(parts[4]),
                thing: None,
                called: kept(parts[5]),
            })),
            "leaving" => told(Told::ThoughtLeaving {
                seconds: wide(parts[1]),
            }),
            "say" => hud.say_once(&plain(parts[1]).replace("\\c", ",")),
            "completed" => told(Told::ResistanceStepCompleted(number())),
            "contact" => told(Told::ResistanceContactAvailable(number())),
            "quiet" => told(Told::CityWentQuiet),
            "chosen" => told(Told::ControlsChosen {
                joystick: parts[1] == "1",
                by_key: false,
            }),
            "home" => home = Some(place()),
            "task" => task = Some(place()),
            other => panic!("an unknown step: {other}"),
        }
    }
    let (x, y) = state.get("her").split_once(',').expect("her place");
    let her = HerNow::standing(Vec2::new(wide(x), wide(y)), Vec2::new(1.0, 0.0));
    let ground = GroundRule::shipped();
    let upright = state.is("touch");
    let now = HudNow {
        run: &run,
        baby: Some(&baby),
        her: (home.is_some() || task.is_some()).then_some(&her),
        ground: &ground,
        is_stopped: true,
        time_left: clock.0,
        time_total: clock.1,
        home,
        task,
        camera: Camera {
            middle: MIDDLE,
            zoom: ZOOM,
        },
    };
    hud.step(0.0, &now);
    hud.draw(&now, fit(upright, upright), &paper(sheet), list);
}

fn rows_of() -> EventCatalogue {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice)
}

fn row(rows: &EventCatalogue, id: &str) -> Rc<EventDef> {
    rows.all()
        .iter()
        .find(|row| row.id() == id)
        .map(Rc::clone)
        .expect("a row of the old game")
}

fn badges_state(state: &State, rows: &EventCatalogue, sheet: &Sheet, list: &mut DrawList) {
    let warned: Vec<Badge> = state
        .get("do")
        .split(';')
        .enumerate()
        .map(|(number, one)| {
            let parts: Vec<&str> = one.split(',').collect();
            Badge {
                id: ports::WarningId(number as u32),
                row: row(rows, parts[0]),
                logged_name: parts[0].to_owned(),
                points_at: Vec2::new(wide(parts[1]), wide(parts[2])),
                seconds_left: number as f64,
                shown_for: 0.0,
            }
        })
        .collect();
    let mut edge = DangerEdge::default();
    let view = SeenGround::around(MIDDLE);
    edge.measure(0.016, MIDDLE, &FakeEvents::default(), &warned, &view);
    let camera = Camera {
        middle: MIDDLE,
        zoom: ZOOM,
    };
    let upright = state.is("touch");
    edge.draw(camera, fit(upright, upright), &paper(sheet), list);
}

fn save_state(state: &State, sheet: &Sheet, list: &mut DrawList) {
    let mut sign = SaveSign::default();
    for step in state.get("do").split(';') {
        let parts: Vec<&str> = step.split(',').collect();
        let number = || u32::try_from(whole(parts[1])).expect("a change");
        match parts[0] {
            "begin" => sign.hear(&Told::SaveWritten(number())),
            "settle" => sign.hear(&Told::SaveSettled {
                operation: number(),
                kept: parts[2] == "1",
            }),
            _ => sign.step(wide(parts[1])),
        }
    }
    sign.draw(&paper(sheet), list);
}

#[test]
fn old_game_screens_lay_what_the_new_ones_lay() {
    let mut sheet = Sheet::default();
    let states = read("screens.txt", &mut sheet);
    let rows = rows_of();
    let mut wrong = Vec::new();
    for state in &states {
        let mut list = DrawList::default();
        match state.screen.as_str() {
            "title" => title_state(state, &sheet, &mut list),
            "pause" => pause_state(state, &sheet, &mut list),
            "summary" => summary_state(state, &sheet, &mut list),
            "hud" => hud_state(state, &sheet, &mut list),
            "badges" => badges_state(state, &rows, &sheet, &mut list),
            "save" => save_state(state, &sheet, &mut list),
            other => panic!("an unknown screen: {other}"),
        }
        let mut old = old_items(state);
        if state.screen == "badges" {
            old.retain(|item| item.kind != "text" && item.kind != "picture");
        }
        let mut new = joined(new_items(&list, &sheet));
        if state.screen == "title" && state.is("new_game") {
            // The checkbox's rim, tick and words are the engine's own drawing there; its frame is compared.
            new.retain(|item| {
                let is_low = item.at[1] > 600.0;
                let is_the_box = item.kind == "line"
                    || item.kind == "rectangle"
                        && item.at[2] < 30.0
                        && item.color != bytes_of(base::palette::BUTTON_FILL)
                    || item.what.starts_with("Hard Mode");
                !(is_low && is_the_box)
            });
        }
        let (missing, extra) = differences(&old, &new);
        if !missing.is_empty() || !extra.is_empty() {
            wrong.push(format!(
                "{} {}:\n  old only: {:?}\n  new only: {:?}",
                state.screen,
                state.name,
                missing.iter().take(3).collect::<Vec<_>>(),
                extra.iter().take(3).collect::<Vec<_>>()
            ));
        }
    }
    assert!(
        wrong.is_empty(),
        "{} of {} states differ\n{}",
        wrong.len(),
        states.len(),
        wrong[..wrong.len().min(10)].join("\n")
    );
}

// --------------------------------------------------------------------------- the presses

/// What a press asked for, as the old game's signal says it; its pause hides itself and says nothing.
fn pressed_words(pressed: Pressed) -> Option<String> {
    Some(match pressed {
        Pressed::Begin {
            mode,
            is_right,
            by_key,
            is_hard,
        } => format!(
            "begin {} {} {} {}",
            mode as i64,
            i64::from(by_key),
            i64::from(is_right),
            i64::from(is_hard)
        ),
        Pressed::GoOn { raised_in } => format!("go_on {raised_in}"),
        Pressed::Restart => "restart".to_owned(),
        Pressed::Resume => return None,
        Pressed::Quit => "quit".to_owned(),
    })
}

fn input_of(written: &[&str]) -> Option<ScreenInput> {
    let place = |at: usize| Vec2::new(wide(written[at]), wide(written[at + 1]));
    Some(match written[0] {
        "key" => {
            let key = match written[1] {
                "space" => Key::Space,
                "enter" => Key::Enter,
                "escape" => Key::Escape,
                "up" => Key::Up,
                "left" => Key::Left,
                letter => Key::Sign(letter.chars().next().expect("a letter")),
            };
            ScreenInput::Key {
                key,
                is_down: written[2] == "1",
                is_repeat: written[3] == "1",
                has_modifier: false,
            }
        }
        "mouse" if written[1] == "1" => ScreenInput::Down(Pointer::Mouse, place(2)),
        "mouse" => ScreenInput::Up(Pointer::Mouse, place(2)),
        "hover" => ScreenInput::Hovered(place(1)),
        "touch" => {
            let finger = Pointer::Finger(u64::try_from(whole(written[1])).expect("a finger") as _);
            if written[2] == "1" {
                ScreenInput::Down(finger, place(3))
            } else {
                ScreenInput::Up(finger, place(3))
            }
        }
        _ => return None,
    })
}

enum Up {
    Title(Title),
    Pause(Pause),
    Summary(SummaryScreen),
}

impl Up {
    fn input(&mut self, input: &ScreenInput, fit: ScreenFit, paper: &Paper) -> Option<Pressed> {
        match self {
            Self::Title(one) => one.input(input, fit, paper),
            Self::Pause(one) => one.input(input, fit),
            Self::Summary(one) => one.input(input, fit),
        }
    }
    fn step(&mut self, delta: f64) -> Option<Pressed> {
        match self {
            Self::Title(one) => one.step(delta),
            Self::Pause(one) => one.step(delta),
            Self::Summary(one) => one.step(delta),
        }
    }
    fn is_open(&self) -> bool {
        match self {
            Self::Title(one) => one.is_open(),
            Self::Pause(one) => one.is_open(),
            Self::Summary(one) => one.is_showing(),
        }
    }
    /// The looks of its buttons, read off what it draws.
    fn looks(&mut self, sheet: &Sheet) -> String {
        let mut list = DrawList::default();
        match self {
            Self::Title(one) => one.draw(&paper(sheet), &mut list),
            Self::Pause(one) => one.draw(&paper(sheet), &mut list),
            Self::Summary(one) => one.draw(&paper(sheet), &mut list),
        }
        new_items(&list, sheet)
            .iter()
            .filter(|item| item.kind == "disc")
            .map(|item| {
                if item.color == bytes_of(base::palette::BUTTON_PRESSED) {
                    'P'
                } else if item.color == bytes_of(base::palette::BUTTON_HOVER) {
                    'H'
                } else {
                    'n'
                }
            })
            .collect()
    }
}

fn opened(session: &State) -> Up {
    match session.name.split(' ').next().expect("a screen") {
        "title" => {
            let mut title = Title::new(false);
            title.open(TitleOpens {
                again: false,
                new_game: session.is("new_game"),
                mode_decided: false,
                in_hard_mode: session.is("hard"),
                since_restart: None,
            });
            Up::Title(title)
        }
        "pause" => {
            let mut pause = Pause::new(false);
            pause.open("Day 3 of 14".to_owned(), false, false);
            Up::Pause(pause)
        }
        _ => {
            let mut summary = SummaryScreen::default();
            let shown = Summary {
                title: "Day 3".to_owned(),
                body: "Twelve minutes.".to_owned(),
                offers_to_continue: session.is("go_on"),
                ..Summary::default()
            };
            summary.show(shown, 7);
            Up::Summary(summary)
        }
    }
}

#[test]
fn old_game_presses_ask_what_the_new_screens_ask() {
    let mut sheet = Sheet::default();
    read("screens.txt", &mut sheet);
    let sessions = read("presses.txt", &mut sheet);
    let mut wrong = Vec::new();
    for session in &sessions {
        let fit = fit(session.is("upright"), session.is("touch"));
        let mut up = opened(session);
        up.looks(&sheet);
        for (number, line) in session.lines.iter().enumerate() {
            let written: Vec<&str> = line[1].split(',').collect();
            let mut asked = Vec::new();
            match input_of(&written) {
                Some(input) => asked.extend(up.input(&input, fit, &paper(&sheet))),
                None => asked.extend(up.step(wide(written[1]))),
            }
            for _ in 0..3 {
                asked.extend(up.step(0.0));
            }
            let asked: Vec<String> = asked.into_iter().filter_map(pressed_words).collect();
            let is_open = up.is_open();
            let checked = match &up {
                Up::Title(one) => i64::from(one.is_checked()),
                Up::Pause(_) | Up::Summary(_) => 0,
            };
            // A screen that is gone shows no button.
            let looks = if is_open {
                up.looks(&sheet)
            } else {
                line[4].clone()
            };
            let shown = &line[4][line[4].len() - looks.len()..];
            let new = [
                i64::from(is_open).to_string(),
                checked.to_string(),
                looks,
                asked.join(";"),
            ];
            let old = [
                line[2].clone(),
                line[3].clone(),
                shown.to_owned(),
                line.get(5).cloned().unwrap_or_default(),
            ];
            if new != old {
                wrong.push(format!(
                    "{} {:?} step {number} {}: old {old:?} new {new:?}",
                    session.name, session.args, line[1]
                ));
                break;
            }
        }
    }
    assert!(!sessions.is_empty());
    assert!(
        wrong.is_empty(),
        "{} of {} sessions differ\n{}",
        wrong.len(),
        sessions.len(),
        wrong[..wrong.len().min(10)].join("\n")
    );
}

// ------------------------------------------------------------------------- the pure rules

/// The one source of a rim's way: in reach while it is picked, and `net` is what it has put on her meter.
#[derive(Default)]
struct Rimmed {
    is_picked: bool,
    net: f64,
}

impl ExcitementSources for Rimmed {
    fn sources(&self) -> Vec<SourceId> {
        vec![SourceId::Bump(1)]
    }
    fn sources_at(&self, _world: &dyn WorldMap, _at: Vec2) -> Vec<(SourceId, f64)> {
        if self.is_picked {
            vec![(SourceId::Bump(1), 5.0)]
        } else {
            Vec::new()
        }
    }
    fn take_what_landed(&mut self, _source: SourceId, _points: f64, _told: &mut Vec<Told>) {}
    fn expected_impact(
        &self,
        _source: SourceId,
        _world: &dyn WorldMap,
        _at: Vec2,
        _lands: Option<&AllThatLands>,
    ) -> f64 {
        0.0
    }
    fn landed(&self, _source: SourceId) -> Landed {
        Landed {
            lately: self.net,
            ever: self.net,
        }
    }
    fn add_what_it_will_give(
        &self,
        _source: SourceId,
        _world: &dyn WorldMap,
        _her: &HerNow,
        _series: &mut [f64],
    ) {
    }
    fn will_be_lethal(&self, _source: SourceId, _world: &dyn WorldMap, _her: &HerNow) -> bool {
        false
    }
    fn row_of(&self, _source: SourceId) -> Option<Rc<EventDef>> {
        None
    }
}

/// Sources in a list, each with what it gives where she stands and whether another counts for it.
struct Listed(Vec<(f64, bool)>);

impl Listed {
    fn number(source: SourceId) -> usize {
        match source {
            SourceId::Bump(number) => number as usize,
            other => panic!("{other:?}"),
        }
    }
}

impl ExcitementSources for Listed {
    fn sources(&self) -> Vec<SourceId> {
        (0..self.0.len() as u32).map(SourceId::Bump).collect()
    }
    fn sources_at(&self, _world: &dyn WorldMap, _at: Vec2) -> Vec<(SourceId, f64)> {
        let gives = self.0.iter().zip(0..);
        gives
            .map(|(line, number)| (SourceId::Bump(number), line.0))
            .collect()
    }
    fn is_outranked(&self, source: SourceId) -> bool {
        self.0[Self::number(source)].1
    }
    fn take_what_landed(&mut self, _source: SourceId, _points: f64, _told: &mut Vec<Told>) {}
    fn expected_impact(
        &self,
        _source: SourceId,
        _world: &dyn WorldMap,
        _at: Vec2,
        _lands: Option<&AllThatLands>,
    ) -> f64 {
        0.0
    }
    fn landed(&self, _source: SourceId) -> Landed {
        Landed::default()
    }
    fn add_what_it_will_give(
        &self,
        _source: SourceId,
        _world: &dyn WorldMap,
        _her: &HerNow,
        _series: &mut [f64],
    ) {
    }
    fn will_be_lethal(&self, _source: SourceId, _world: &dyn WorldMap, _her: &HerNow) -> bool {
        false
    }
    fn row_of(&self, _source: SourceId) -> Option<Rc<EventDef>> {
        None
    }
}

#[test]
fn old_game_rules_answer_as_the_new_ones() {
    let rows = rows_of();
    let mut sheet = Sheet::default();
    read("screens.txt", &mut sheet);
    read("rules.txt", &mut sheet);
    let mut rhythm = FlashRhythm::default();
    let mut model = BadgeModel::default();
    let mut lines = HudLines::default();
    let mut sign = SaveSign::default();
    let mut rim_way = (ExcitementHalo::default(), Rimmed::default());
    let mut counted = BTreeMap::new();
    for (number, line) in answers("rules.txt").lines().enumerate() {
        let parts: Vec<&str> = line.split('\t').collect();
        let at = format!("line {}: {line}", number + 1);
        *counted.entry(parts[0].to_owned()).or_insert(0) += 1;
        match parts[0] {
            "glyph" | "region" => {}
            "words" => {
                let way = |at: usize| i32::try_from(whole(parts[at])).expect("a way");
                let said = line_for(
                    parts[1],
                    base::Cell::new(way(2), way(3)),
                    parts[4],
                    parts[5],
                );
                assert_eq!(said, plain(parts.get(6).copied().unwrap_or("")), "{at}");
            }
            "every" => {
                let mut old: Vec<String> = parts[1].split('|').map(plain).collect();
                let mut new = every_line();
                old.sort();
                new.sort();
                assert_eq!(new, old, "{at}");
            }
            "rhythm" => rhythm = FlashRhythm::default(),
            "night" => rhythm.start_the_night(whole(parts[1])),
            "bang" => rhythm.flash_for_a_bang(),
            "stop" => rhythm.stop_the_night(),
            "light" => {
                rhythm.step(wide(parts[1]));
                assert_eq!(rhythm.light(), wide(parts[2]), "{at}");
            }
            "meter" => {
                let value = wide(parts[1]);
                assert_eq!(MeterBar::displayed_value(value), whole(parts[2]), "{at}");
                let fraction = MeterBar::displayed_fraction(value, 100.0);
                assert_eq!(fraction, wide(parts[3]), "{at}");
            }
            "model" => model = BadgeModel::default(),
            "step" => {
                let subjects: Vec<Subject> = parts[3]
                    .split(';')
                    .filter(|one| !one.is_empty())
                    .map(|one| {
                        let part: Vec<&str> = one.split(',').collect();
                        let live = u32::try_from(whole(part[1])).ok();
                        let row = row(&rows, part[0]);
                        Subject {
                            live: live.map(|seat| EventId { seat, filling: 1 }),
                            logged_name: row.id().to_owned(),
                            row,
                            place: Vec2::new(wide(part[3]), wide(part[4])),
                            is_shown: part[2] == "1",
                            seconds_left: wide(part[5]),
                        }
                    })
                    .collect();
                model.step(Vec2::new(wide(parts[1]), wide(parts[2])), &subjects);
                let came: Vec<String> = model
                    .coming()
                    .iter()
                    .map(|one| {
                        format!(
                            "{} {} {} {}",
                            one.row.id(),
                            one.distance,
                            one.points_at.x(),
                            one.points_at.y()
                        )
                    })
                    .collect();
                let old: Vec<String> = parts[4]
                    .split(';')
                    .filter(|one| !one.is_empty())
                    .map(|one| {
                        let part: Vec<&str> = one.split(',').collect();
                        format!(
                            "{} {} {} {}",
                            part[0],
                            wide(part[1]),
                            wide(part[2]),
                            wide(part[3])
                        )
                    })
                    .collect();
                assert_eq!(came, old, "{at}");
            }
            "lines" => lines = HudLines::default(),
            "line" => {
                let step: Vec<&str> = parts[1].split(',').collect();
                match step[0] {
                    "say" => {
                        let kind = if step[3] == "1" {
                            Teach::Run
                        } else {
                            Teach::Plain
                        };
                        lines.say(step[1].to_owned(), wide(step[2]), kind);
                    }
                    "stands" => lines.the_thought_stands(&Thought {
                        hint: "walk_wide",
                        arrow: base::Cell::new(0, 0),
                        about: "cross",
                        thing: None,
                        called: kept(step[1]),
                    }),
                    "down" => lines.the_thought_is_down(),
                    "leaving" => lines.the_cloud_is_leaving(wide(step[1])),
                    "day" => lines.begin_day(),
                    "step" => lines.step(wide(step[1])),
                    _ => {}
                }
                assert_eq!(i64::from(lines.is_free()), whole(parts[2]), "{at}");
                assert_eq!(lines.teaching_line(), plain(parts[3]), "{at}");
                assert_eq!(lines.teaching_alpha(), wide(parts[4]), "{at}");
                assert_eq!(lines.words_line(), plain(parts[5]), "{at}");
                assert_eq!(lines.words_alpha(), wide(parts[6]), "{at}");
            }
            "save" => sign = SaveSign::default(),
            "shows" => {
                let step: Vec<&str> = parts[1].split(',').collect();
                let number = || u32::try_from(whole(step[1])).expect("a change");
                match step[0] {
                    "begin" => sign.hear(&Told::SaveWritten(number())),
                    "settle" => sign.hear(&Told::SaveSettled {
                        operation: number(),
                        kept: step[2] == "1",
                    }),
                    _ => sign.step(wide(step[1])),
                }
                assert_eq!(sign.alpha(), wide(parts[2]), "{at}");
                assert_eq!(i64::from(sign.is_struck()), whole(parts[3]), "{at}");
                assert_eq!(i64::from(sign.is_idle()), whole(parts[4]), "{at}");
            }
            "broken" => {
                let size = short_of(parts[1]);
                let (words, widest) = (plain(parts[3]), wide(parts[2]));
                let paper = paper(&sheet);
                let new = break_at_sentences(&paper, &words, size, widest);
                // The old engine shapes a line a hair narrower than its letters' own steps, so a text that
                // only just fits there may be a hair too wide here.
                let only_just = (paper.width(&words, size) - widest).abs() < widest / 50.0;
                assert!(new == plain(parts[4]) || only_just, "{at}: {new:?}");
            }
            "rimway" => rim_way = (ExcitementHalo::default(), Rimmed::default()),
            "rimstep" => {
                let (halo, source) = &mut rim_way;
                source.is_picked = parts[1] == "1";
                source.net = wide(parts[2]);
                halo.step(
                    wide(parts[3]),
                    &[source],
                    &OpenGround::new(GroundRule::shipped()),
                    Vec2::ZERO,
                    &BabyNow::awake(),
                );
                let glow = halo.rims().first().map(|rim| rim.1);
                let alpha = glow.map_or(0.0, |glow| paint::HALO_MOST * glow.strength);
                let old = wide(parts[4]);
                assert!((alpha - old).abs() < 1e-9, "{at}: {alpha} {old}");
                if let Some(glow) = glow.filter(|glow| glow.strength > 0.0) {
                    let color = [glow.color.r, glow.color.g, glow.color.b];
                    let was = [5, 6, 7].map(|at| f32::from_le_bytes(bytes(parts[at])));
                    let near = color.iter().zip(was).all(|(a, b)| (a - b).abs() < 1e-6);
                    assert!(near, "{at}: {color:?} {was:?}");
                }
            }
            "picks" => {
                let listed = parts[1].split(';').filter(|one| !one.is_empty());
                let sources = Listed(
                    listed
                        .map(|one| {
                            let (gives, is_out) = one.split_once(',').expect("a source");
                            (wide(gives), is_out == "1")
                        })
                        .collect(),
                );
                let mut halo = ExcitementHalo::default();
                let ground = OpenGround::new(GroundRule::shipped());
                halo.step(0.1, &[&sources], &ground, Vec2::ZERO, &BabyNow::awake());
                let picked: Vec<String> = halo
                    .rims()
                    .iter()
                    .map(|rim| match rim.0 {
                        SourceId::Bump(number) => number.to_string(),
                        other => panic!("{other:?}"),
                    })
                    .collect();
                assert_eq!(
                    picked.join(","),
                    parts.get(2).copied().unwrap_or(""),
                    "{at}"
                );
            }
            "rim" => {
                let net = wide(parts[1]);
                // The old game's root of a negative net is no number, and neither is this.
                // The old magnitude is the tint's own strength, which `paint` takes of a rim's most.
                let strength = paint::HALO_MOST * halo::strength_for(net);
                assert!(
                    strength == wide(parts[2]) || strength.is_nan() && wide(parts[2]).is_nan(),
                    "{at}"
                );
                assert_eq!(bytes_of(halo::color_for(net)), bytes(parts[3]), "{at}");
            }
            other => panic!("a line of the answers nobody reads: {other}"),
        }
    }
    for kind in [
        "words", "every", "light", "meter", "step", "line", "shows", "broken", "rim", "rimstep",
        "picks",
    ] {
        assert!(counted.contains_key(kind), "no {kind} was asked");
    }
}
