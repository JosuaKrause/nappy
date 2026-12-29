//! The page as the browser drives it, from its first picture on, with the city and every part in it: what it hands from one
//! to the other is what is held here. At its edges stand fakes: sheets that come when a test says so, and a card that
//! keeps what it was told.

use super::*;
use crate::tried::{laid_on_two, sheets, table, without};
use base::Vec2;
use paint::card::{CardTarget, CardTexture, QUAD_BYTES};
use ports::{FakeChance, FakePage, Key, Pointer};
use shell::{
    Asks, DaySheets, Fault, Figures, Game, Kept, KeptStore, Loading, OldFiles, Surface, Turn,
};
use std::cell::{Cell, RefCell};
use std::collections::{BTreeMap, BTreeSet};

mod day_change;
mod days_sheets;
mod debug_view;
mod escape;
mod from_the_old_page;
mod kept;
mod log;
mod meters;
mod own_city;
mod screens;
mod signs;
mod sittings;
mod stamp;
mod stands_still;
mod taken_over;

/// What is asked for before there is a city is what the title is drawn from: one that is named wrongly is never asked for,
/// and one no title shows is waited behind, and nothing says so.
#[test]
fn all_that_is_asked_for_ahead_is_drawn_behind_the_title() {
    let (mut page, mut desk) = at_the_title("");
    let mut read = BTreeSet::new();
    let mut drawn = BTreeSet::new();
    for _ in 0..600 {
        desk.show(&mut page, 1, 0.0, &[]);
        read.extend(sheets_read(&page, desk.last()));
        let pictures = page.made.pictures();
        for line in play_of(&page).last_drawn().drawn() {
            if let paint::Shape::Picture { picture, .. } | paint::Shape::Part { picture, .. } =
                line.what
            {
                drawn.insert(pictures.name(picture).to_owned());
            }
        }
    }
    for name in FIRST_SHEETS {
        assert!(read.contains(name), "{name}: {read:?}");
    }
    // Not each of them is in every city's picture, and one of its kind is: a lamp of another side of the street.
    for name in FIRST_PICTURES {
        let (folder, file) = name.rsplit_once('/').expect("in a folder");
        let kind = file.split('_').next().expect("a word");
        let kind = format!("{folder}/{kind}_");
        let is_there = |drawn: &String| drawn == name || drawn.starts_with(&kind);
        assert!(drawn.iter().any(is_there), "{name}");
    }
}

/// What of a page over the limit lies on a further sheet comes with the head start too, where every title has it.
#[test]
fn a_further_sheet_that_every_title_shows_is_asked_for_before_there_is_a_city() {
    for (goes, is_first) in [("/window_", true), ("/shop_", false)] {
        let two = laid_on_two("house_fronts", |name| name.contains(goes));
        let (mut page, mut desk) = Desk::open_at(two, "", WIDE, false);
        desk.show(&mut page, 0, 0.0, &[]);
        assert!(matches!(page.stage, Some(Stage::Told)));
        let first = desk.sheets_needed(&page);
        let further = "house_fronts-2".to_owned();
        assert_eq!(first.contains(&further), is_first, "{goes}");
        let ahead = Page::ahead();
        assert!(ahead.contains(&address_of("house_fronts")), "{ahead:?}");
    }
}

// --------------------------------------------------------------------------------------------------- the page's edges

/// Sheets of which a test says how many are there.
#[derive(Default)]
struct FakeSheets {
    ready: (usize, usize),
    /// What `ready` is from the next call of `need` on.
    then: Option<(usize, usize)>,
    /// After which of the calls of `need` everything else was let go of.
    let_go_at: Vec<usize>,
    missing: usize,
    pieces: u32,
    problems: Vec<String>,
    needed: Vec<(Vec<SheetId>, f64)>,
    named: Vec<(Vec<SheetId>, f64)>,
}

impl DaySheets for FakeSheets {
    fn need(&mut self, sheets: &[SheetId], now: f64) {
        self.needed.push((sheets.to_vec(), now));
        self.ready = self.then.take().unwrap_or(self.ready);
    }
    fn let_go_of_the_rest(&mut self) {
        self.let_go_at.push(self.needed.len());
    }
    fn name(&mut self, sheets: &[SheetId], now: f64) {
        self.named.push((sheets.to_vec(), now));
    }
    fn ready(&self) -> (usize, usize) {
        self.ready
    }
    fn missing(&self) -> usize {
        self.missing
    }
    fn pieces(&self) -> u32 {
        self.pieces
    }
    fn take_problems(&mut self) -> Vec<String> {
        std::mem::take(&mut self.problems)
    }
}

/// A card that keeps the pictures it was told.
#[derive(Default)]
struct FakeCard {
    is_ready: bool,
    told: Vec<CardWork>,
}

impl Surface for FakeCard {
    fn is_ready(&mut self) -> bool {
        self.is_ready
    }
    fn carry_out(&mut self, work: &CardWork) {
        self.told.push(work.clone());
    }
}

/// A name in the browser's store and what it was given, `None` for a deletion.
type Change = (String, Option<String>);

/// What the browser keeps from visit to visit, the same for every window of it.
#[derive(Clone, Default)]
struct Browser {
    kept: Rc<RefCell<BTreeMap<String, String>>>,
    /// Why it takes nothing.
    refuses: Rc<RefCell<Option<String>>>,
    /// Every change it was asked for, by its name, `None` for a deletion.
    changes: Rc<RefCell<Vec<Change>>>,
    /// The files of the old game's database, by their names.
    old_game: Rc<RefCell<BTreeMap<String, String>>>,
    /// How that database answers.
    old_database: OldDatabase,
}

#[derive(Clone, Copy, Default)]
enum OldDatabase {
    #[default]
    Answers,
    Refuses,
    NeverAnswers,
}

impl Browser {
    fn change(&self, name: &str, to: Option<&str>) -> Result<(), String> {
        let change = (name.to_owned(), to.map(str::to_owned));
        self.changes.borrow_mut().push(change);
        if let Some(why) = self.refuses.borrow().clone() {
            return Err(why);
        }
        let mut kept = self.kept.borrow_mut();
        match to {
            Some(text) => kept.insert(name.to_owned(), text.to_owned()),
            None => kept.remove(name),
        };
        Ok(())
    }
}

impl Browser {
    /// The changes since this was asked last, without those of the log's own pieces.
    fn changes_of_the_save(&self) -> Vec<Change> {
        let mut changes = std::mem::take(&mut *self.changes.borrow_mut());
        changes.retain(|(name, _)| !name.contains("nappy-log-"));
        changes
    }
}

impl Kept for Browser {
    fn get(&self, name: &str) -> Result<Option<String>, String> {
        Ok(self.kept.borrow().get(name).cloned())
    }
    fn set(&mut self, name: &str, text: &str) -> Result<(), String> {
        self.change(name, Some(text))
    }
    fn remove(&mut self, name: &str) -> Result<(), String> {
        self.change(name, None)
    }
}

/// A browser with nobody before it.
struct Desk {
    query: String,
    browser: Browser,
    store: KeptStore<Browser>,
    chance: FakeChance,
    old_files: OldFiles,
    /// The old game's files the page has asked for, and those of them it has not been handed yet.
    asked_for: Vec<String>,
    coming: Vec<String>,
    fit: ScreenFit,
    now: f64,
    picture: u64,
    fault: Option<Fault>,
    sheets: FakeSheets,
    page: FakePage,
    loading: Loading,
    figures: Figures,
    says: Option<String>,
    /// The clock goes on by a millisecond at each asking.
    asked: Cell<f64>,
    card: FakeCard,
}

/// The city of a run whose address names none, where a test does not say another.
const CITY: u32 = 4242;

/// What the page knows before there is a game.
fn start(table: String, query: &str, has_touch: bool) -> Start {
    Start {
        query: query.to_owned(),
        has_touch,
        texts: vec![table],
        clock: || 0.0,
    }
}

const WIDE: Vec2 = Vec2::new(1280.0, 720.0);
/// A phone's window, held upright.
const UPRIGHT: Vec2 = Vec2::new(1008.0, 1951.0);

impl Desk {
    fn open(query: &str, window: Vec2, has_touch: bool) -> (Page, Self) {
        Self::open_with(table(), query, window, has_touch)
    }

    /// The same with another table of the pictures.
    fn open_with(table: String, query: &str, window: Vec2, has_touch: bool) -> (Page, Self) {
        Self::open_at(table, &format!("{query}&no-title"), window, has_touch)
    }

    /// The page as a player opens it, its title before the game.
    fn open_at(table: String, query: &str, window: Vec2, has_touch: bool) -> (Page, Self) {
        Self::open_in(Browser::default(), table, query, window, has_touch)
    }

    /// The same in a browser that may have kept something.
    fn open_in(
        browser: Browser,
        table: String,
        query: &str,
        window: Vec2,
        has_touch: bool,
    ) -> (Page, Self) {
        let start = start(table, query, has_touch);
        let (page, asks) = Page::of(&start);
        (
            page,
            Self::around(browser, &start, &asks, window, Page::IS_A_TRIAL),
        )
    }

    /// The released page, in a browser that may have kept something.
    fn open_switched(browser: Browser, query: &str) -> (Page, Self) {
        Self::open_published(browser, query, BuildInfo::RELEASE, true)
    }

    /// The page as the site publishes it on `channel`, with the switch as `has_taken_over` has it.
    fn open_published(
        browser: Browser,
        query: &str,
        channel: &'static str,
        has_taken_over: bool,
    ) -> (Page, Self) {
        let start = start(table(), query, false);
        let build = BuildInfo { channel, ..BUILD };
        let (page, asks) = Page::standing(&start, has_taken_over, build);
        let desk = Self::around(browser, &start, &asks, WIDE, !has_taken_over);
        (page, desk)
    }

    fn around(
        browser: Browser,
        start: &Start,
        asks: &Asks,
        window: Vec2,
        is_a_trial: bool,
    ) -> Self {
        Self {
            query: start.query.clone(),
            store: KeptStore::new(browser.clone(), is_a_trial),
            browser,
            chance: FakeChance { comes_to: CITY },
            old_files: OldFiles::default(),
            asked_for: Vec::new(),
            coming: Vec::new(),
            fit: ScreenFit::of(window, asks.has_touch),
            now: 1000.0,
            picture: 0,
            fault: None,
            sheets: FakeSheets::default(),
            page: FakePage::default(),
            loading: Loading::default(),
            figures: Figures::default(),
            says: None,
            asked: Cell::new(0.0),
            card: FakeCard {
                is_ready: true,
                told: Vec::new(),
            },
        }
    }

    /// The same once she walks: every sheet came at once.
    fn walked(query: &str, window: Vec2, has_touch: bool) -> (Page, Self) {
        let (mut page, mut desk) = Self::open(query, window, has_touch);
        while !matches!(page.stage, Some(Stage::Walked(_))) {
            assert!(desk.picture < 1000, "it never comes to a start");
            desk.show(&mut page, 0, 0.0, &[]);
        }
        (page, desk)
    }

    /// One picture, 20 ms after the last, with what came in before it.
    fn show(&mut self, page: &mut Page, steps: u32, into: f64, input: &[ScreenInput]) {
        self.show_after(page, 0.02, (steps, into), input);
    }

    /// One picture, `seconds` after the last.
    fn show_after(
        &mut self,
        page: &mut Page,
        seconds: f64,
        (steps, into): (u32, f64),
        input: &[ScreenInput],
    ) {
        let turn = Turn {
            steps,
            into,
            seconds,
            lost: 0.0,
        };
        self.show_a_turn(page, &turn, input);
    }

    /// One picture, `seconds` after the last on a device that fell behind: the shell gives the world a tenth of one at
    /// most and says what it left out.
    fn show_late(&mut self, page: &mut Page, seconds: f64) {
        let turn = Turn {
            seconds: 0.1,
            lost: seconds - 0.1,
            ..Turn::default()
        };
        self.show_a_turn(page, &turn, &[]);
    }

    fn show_a_turn(&mut self, page: &mut Page, turn: &Turn, input: &[ScreenInput]) {
        self.now += (turn.seconds + turn.lost) * 1000.0;
        let settled = self.store.take_settled();
        // As the browser does: what was asked for in one picture is there in a later one.
        for name in std::mem::take(&mut self.coming) {
            let old = self.browser.old_game.borrow().get(&name).cloned();
            match self.browser.old_database {
                OldDatabase::Answers => {
                    let bytes = old.map(String::into_bytes);
                    self.old_files.came(name, Ok(bytes));
                }
                OldDatabase::Refuses => {
                    self.old_files.came(name, Err("refused".to_owned()));
                }
                OldDatabase::NeverAnswers => {}
            }
        }
        page.picture(&mut Lent {
            turn,
            now: &self.now,
            picture: &self.picture,
            input,
            fit: &self.fit,
            query: &self.query,
            store: &mut self.store,
            chance: &mut self.chance,
            settled: &settled,
            fault: &self.fault,
            sheets: &mut self.sheets,
            old_files: &mut self.old_files,
            page: &mut self.page,
            loading: &mut self.loading,
            says: &mut self.says,
            clock: &|| {
                self.asked.set(self.asked.get() + 1.0);
                self.asked.get()
            },
            time_of_day: &|| "2026-01-31T17-05-09".to_owned(),
            figures: &mut self.figures,
            surface: &mut self.card,
        });
        self.coming = self.old_files.take_asked();
        self.asked_for.extend(self.coming.iter().cloned());
        self.fault = None;
        self.picture += 1;
    }

    /// How fast she goes over `steps` steps, in px a second, each with a picture of its own.
    fn pace(&mut self, page: &mut Page, steps: u32) -> Vec2 {
        let from = her(page);
        for _ in 0..steps {
            self.show(page, 1, 0.0, &[]);
        }
        (her(page) - from) * (30.0 / f64::from(steps))
    }

    /// The picture the card was told last.
    fn last(&self) -> &CardWork {
        self.card.told.last().expect("a picture")
    }

    /// When the page came to it, in milliseconds.
    fn reached(&self, what: &str) -> Option<f64> {
        let file = base::Json::parse(&self.figures.text("a test")).expect("a record");
        let reached = file.get("reached").expect("reached");
        reached.get(&format!("{what}_ms"))?.as_f64()
    }

    fn sheets_needed(&self, page: &Page) -> Vec<String> {
        names(page, &self.sheets.needed.last().expect("asked for").0)
    }
}

fn play_of(page: &Page) -> &Play {
    match page.stage.as_ref().expect("between two pictures") {
        Stage::Asking(..) | Stage::Told => panic!("there is no city yet"),
        Stage::Laying(play) | Stage::Waiting(play) | Stage::Walked(play) => play,
    }
}

fn her(page: &Page) -> Vec2 {
    play_of(page).day().her().now().place
}

fn names(page: &Page, sheets: &[SheetId]) -> Vec<String> {
    let name = |sheet: &SheetId| page.made.sheet(*sheet).expect("a sheet").to_owned();
    sheets.iter().map(name).collect()
}

fn key(key: Key, is_down: bool) -> ScreenInput {
    ScreenInput::Key {
        key,
        is_down,
        is_repeat: false,
        has_modifier: false,
    }
}

impl Desk {
    /// Pictures of one step each until `is_so`, at most `most`.
    fn until(&mut self, page: &mut Page, most: u32, is_so: impl Fn(&Page) -> bool) -> u32 {
        let mut pictures = 0;
        while !is_so(page) {
            assert!(pictures < most, "it never comes to that");
            self.show(page, 1, 0.0, &[]);
            pictures += 1;
        }
        pictures
    }

    fn press(&mut self, page: &mut Page, pressed: Key) {
        self.show(page, 0, 0.0, &[key(pressed, true)]);
        self.show(page, 0, 0.0, &[key(pressed, false)]);
    }
}

/// A press of the mouse at a place of the window, and its release.
fn click(at: Vec2) -> [ScreenInput; 2] {
    [
        ScreenInput::Down(Pointer::Mouse, at),
        ScreenInput::Up(Pointer::Mouse, at),
    ]
}

/// The page as a player opens it, its city made and its title standing before the game.
fn at_the_title(query: &str) -> (Page, Desk) {
    let (mut page, mut desk) = Desk::open_at(table(), query, WIDE, false);
    while !matches!(page.stage, Some(Stage::Walked(_))) {
        assert!(desk.picture < 1000, "it never comes to a start");
        desk.show(&mut page, 0, 0.0, &[]);
    }
    assert_eq!(page.front.stands(), Stands::Title);
    (page, desk)
}

/// The city she walks in, for what a test stands in her street.
fn play_in(page: &mut Page) -> &mut Play {
    match page.stage.as_mut().expect("between two pictures") {
        Stage::Asking(..) | Stage::Told => panic!("there is no city yet"),
        Stage::Laying(play) | Stage::Waiting(play) | Stage::Walked(play) => play,
    }
}

/// Whether a line over the world begins with `words`.
fn is_said(page: &Page, words: &str) -> bool {
    let mut drawn = page.over.drawn().iter();
    drawn.any(
        |drawn| matches!(&drawn.what, paint::Shape::Text { words: said, .. } if said.starts_with(words)),
    )
}

fn is_walked(page: &Page) -> bool {
    play_of(page).is_she_walked()
}

/// Whether the whole picture is black, whatever is drawn under that. A pause lies over it.
fn is_dark(page: &Page) -> bool {
    let all = Rect::at(Vec2::ZERO, DESIGN_SIZE);
    let mut drawn = page.over.drawn().iter();
    drawn.any(|drawn| {
        matches!(drawn.what, paint::Shape::Filled(rect) if rect == all)
            && drawn.tint == base::Color::BLACK
    })
}

/// A car that strikes her: the beat on it, the evening's screen, the same day's dawn behind it, and her door again.
#[test]
fn a_lost_day_is_said_and_begins_again_from_her_door_once_the_screen_is_left() {
    let (mut page, mut desk) = Desk::walked("day=5", WIDE, false);
    let nerves = play_of(&page).run().header().nerves();
    let Some(Stage::Walked(play)) = &mut page.stage else {
        panic!("she walks");
    };
    crate::people::tests::before_a_car(play, 2.0);
    desk.until(&mut page, 60, |page| play_of(page).end().is_some());
    assert_eq!(play_of(&page).run().header().nerves(), nerves - 1);
    assert_eq!(page.front.stands(), Stands::Nothing, "the beat comes first");
    let drawn = play_of(&page).last_drawn().drawn();
    let over_the_grey = drawn
        .iter()
        .skip_while(|drawn| !matches!(drawn.shine, paint::Shine::LossDrain { .. }))
        .filter(|drawn| drawn.layer == paint::Layer::Overhead);
    assert!(over_the_grey.count() > 1, "the car keeps its colors");
    assert!(is_said(&page, "EXCITEMENT"), "and so do the meters");
    desk.press(&mut page, Key::Space);
    desk.press(&mut page, Key::Escape);
    assert_eq!(page.front.stands(), Stands::Nothing, "nothing skips it");
    let beat = desk.until(&mut page, 300, |page| {
        page.front.stands() == Stands::Summary
    });
    assert!(beat > 30, "{beat} steps");
    let said = play_of(&page).evening().expect("the day is over").clone();
    assert!(said.title.contains("I was in the road") && said.tells_of_a_loss);
    let drawn = play_of(&page).last_drawn().drawn().iter();
    let greys = drawn.filter(|drawn| matches!(drawn.shine, paint::Shine::LossDrain { .. }));
    assert_eq!(greys.count(), 1, "the street stays grey under the screen");
    // The city under it is the next morning's by now, and the picture still the last of the day.
    let before = play_of(&page).last_drawn().drawn().len();
    for _ in 0..10 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert_eq!(play_of(&page).last_drawn().drawn().len(), before);
    desk.press(&mut page, Key::Escape);
    assert_eq!(page.front.stands(), Stands::Summary, "no pause over a loss");
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 60, |page| page.front.stands() == Stands::Nothing);
    assert!(play_of(&page).end().is_none() && !is_walked(&page));
    assert_eq!(play_of(&page).run().day(), 5);
    let morning = desk.until(&mut page, 300, is_walked);
    assert!(
        morning > 20,
        "her door opens and she comes out: {morning} steps"
    );
}

/// `HUD.use_the_day()` hears of each day begun: how she walks is said on the first day, and on that day again after a loss.
#[test]
fn a_first_day_that_begins_again_says_again_how_she_walks() {
    let (mut page, mut desk) = Desk::walked("day=1&at=3500,3870", WIDE, false);
    let is_said = |page: &Page| is_said(page, "Tap to walk");
    desk.until(&mut page, 5, is_said);
    desk.until(&mut page, 1500, |page| !is_said(page));
    let Some(Stage::Walked(play)) = &mut page.stage else {
        panic!("she walks");
    };
    play.put_her(Vec2::new(3300.0, 3762.0));
    desk.until(&mut page, 1500, |page| {
        page.front.stands() == Stands::Summary
    });
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 3000, is_walked);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(is_said(&page));
}

/// The way the address has her steered is the one the lesson tells of, with no title before the day to choose it on.
#[test]
fn the_lesson_says_how_she_is_steered_by_the_address() {
    let (mut page, mut desk) = Desk::walked("controls=joystick", UPRIGHT, true);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(is_said(&page, "Tap to walk, hold"));
}

/// Title, fade, the view from the park to her door, and she is the player's; the city lives meanwhile and no clock runs.
#[test]
fn the_first_day_comes_from_the_title_over_the_park_to_her_door() {
    let (mut page, mut desk) = Desk::open_at(table(), "", WIDE, false);
    while !matches!(page.stage, Some(Stage::Walked(_))) {
        desk.show(&mut page, 0, 0.0, &[]);
    }
    let left = play_of(&page).day().seconds_left();
    let door = her(&page);
    for _ in 0..30 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert_eq!(page.front.stands(), Stands::Title);
    assert_eq!(her(&page), door);
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 90, |page| page.front.stands() == Stands::Nothing);
    let far = play_of(&page).view(0.0).center.distance_to(door);
    assert!(far > 200.0, "the view is on the park, {far} px away");
    assert!(!is_walked(&page));
    desk.press(&mut page, Key::Space);
    let near = play_of(&page).view(0.0).center.distance_to(door);
    assert!(near < 100.0, "the press cut to her door, {near} px away");
    desk.until(&mut page, 300, is_walked);
    let now = play_of(&page).day().seconds_left();
    assert!(
        left - now < 0.1,
        "no second of the day was spent: {}",
        left - now
    );
}

/// Escape is a press like any other while the shot runs: the first cuts to her door, the second has her out of it, and
/// neither opens a pause. The next one does.
#[test]
fn escape_cuts_the_opening_shot_and_opens_no_pause() {
    let (mut page, mut desk) = at_the_title("");
    let door = her(&page);
    let is_far = |page: &Page| play_of(page).view(0.0).center.distance_to(door) > 200.0;
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 90, |page| page.front.stands() == Stands::Nothing);
    assert!(is_far(&page));
    desk.press(&mut page, Key::Escape);
    assert!(!is_far(&page), "the view is on her door");
    assert!(!is_walked(&page));
    desk.press(&mut page, Key::Escape);
    assert!(is_walked(&page), "she is the player's at once");
    desk.show(&mut page, 1, 0.0, &[]);
    assert_eq!(page.front.stands(), Stands::Nothing, "no pause by a skip");
    desk.press(&mut page, Key::Escape);
    assert_eq!(page.front.stands(), Stands::Pause);
}

/// As in the old game: the summary of a won day is paused by Escape, and not by leaving the window. The baby sleeps as the day
/// begins at her door, which wins it before any step.
#[test]
fn a_window_left_over_a_won_days_summary_opens_no_pause() {
    let (mut page, mut desk) = Desk::walked("day=5&meters=100,0", WIDE, false);
    desk.until(&mut page, 300, |page| {
        page.front.stands() == Stands::Summary
    });
    assert!(
        !play_of(&page)
            .evening()
            .is_some_and(|said| said.tells_of_a_loss)
    );
    desk.show(&mut page, 1, 0.0, &[ScreenInput::Hidden]);
    assert_eq!(page.front.stands(), Stands::Summary);
    desk.show(&mut page, 1, 0.0, &[ScreenInput::CameBack]);
    desk.now += 5000.0;
    desk.press(&mut page, Key::Escape);
    assert_eq!(page.front.stands(), Stands::Pause);
}

/// A window left while her door brings her out: nothing stops there, and the pause opens as she is the player's.
#[test]
fn a_window_left_in_the_morning_pauses_the_day_as_it_begins() {
    let (mut page, mut desk) = Desk::open_at(table(), "day=5", WIDE, false);
    while !matches!(page.stage, Some(Stage::Walked(_))) {
        desk.show(&mut page, 0, 0.0, &[]);
    }
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 90, |page| page.front.stands() == Stands::Nothing);
    desk.show(&mut page, 1, 0.0, &[ScreenInput::Hidden]);
    assert_eq!(page.front.stands(), Stands::Nothing);
    desk.until(&mut page, 300, |page| page.front.stands() == Stands::Pause);
    let ticks = play_of(&page).run().header().play_ticks();
    assert_eq!(ticks, 1, "the step that hands her over is one of play");
}

/// The last nerve sends the run back to its checkpoint, and nothing the city was told after it stands there: the raid of day
/// 11 boards the neighbor's window, and day 1, begun again from her door with no title before it, has him behind it.
#[test]
fn a_run_back_at_its_checkpoint_goes_on_in_a_city_that_knows_nothing_of_what_came_after() {
    let (mut page, mut desk) = Desk::walked("day=11&nerves=1&daylight=0.002", WIDE, false);
    let boarded = |page: &mut Page| {
        let Some(Stage::Walked(play)) = &mut page.stage else {
            panic!("the city stands");
        };
        crate::play::tests::is_the_neighbors_window_boarded(play)
    };
    assert!(boarded(&mut page));
    let is_the_evening = |page: &Page| page.front.stands() == Stands::Summary;
    desk.until(&mut page, 600, is_the_evening);
    for _ in 0..20 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    desk.press(&mut page, Key::Space);
    let (mut pictures, mut waited) = (0, false);
    while !matches!(page.stage, Some(Stage::Walked(_))) || is_the_evening(&page) {
        assert!(pictures < 1000, "it never comes to a start");
        desk.show(&mut page, 0, 0.0, &[]);
        if matches!(page.stage, Some(Stage::Waiting(_))) {
            // There is no screen to wait behind: the first day's crane is asked for before its first picture.
            let needed = desk.sheets_needed(&page);
            assert!(needed.iter().any(|name| name == "crane"), "{needed:?}");
            waited = true;
        }
        pictures += 1;
    }
    assert!(waited);
    let run = play_of(&page).run();
    assert_eq!((run.day(), run.neighbor_was_taken()), (1, false));
    assert!(!boarded(&mut page));
    assert_eq!(page.front.stands(), Stands::Nothing, "no title");
    assert!(!is_walked(&page), "she comes out of her door");
    desk.until(&mut page, 300, is_walked);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(is_said(&page, "Tap to walk"), "the first day's lesson");
}

/// "Pause can keep the last direction": a window that is left is told of twice, in one picture or in two, and Escape may
/// have opened the pause before.
#[test]
fn she_walks_on_after_a_pause_however_the_window_was_left() {
    let escape = key(Key::Escape, true);
    let (lost, hidden) = (ScreenInput::KeysLost, ScreenInput::Hidden);
    for told in [
        vec![vec![lost, hidden]],
        vec![vec![lost], vec![hidden]],
        vec![vec![hidden], vec![lost]],
        vec![vec![escape], vec![hidden]],
    ] {
        let (mut page, mut desk) = Desk::walked("day=6&invincible&tile=60,20", WIDE, false);
        let far_right = seen_at(&page, 0.0) + Vec2::RIGHT * 400.0;
        let tap = [
            ScreenInput::Down(Pointer::Mouse, far_right),
            ScreenInput::Up(Pointer::Mouse, far_right),
        ];
        desk.show(&mut page, 1, 0.0, &tap);
        desk.pace(&mut page, 10);
        for input in &told {
            desk.show(&mut page, 1, 0.0, input);
        }
        assert_eq!(page.front.stands(), Stands::Pause);
        desk.show(&mut page, 1, 0.0, &[ScreenInput::CameBack]);
        desk.now += 5000.0;
        desk.press(&mut page, Key::Space);
        desk.until(&mut page, 60, |page| page.front.stands() == Stands::Nothing);
        desk.pace(&mut page, 10);
        let walks = desk.pace(&mut page, 10).x();
        assert!(
            walks > tuning::WALK_SPEED * 0.9,
            "{told:?}: {walks} px a second"
        );
    }
}

/// A restart comes back to the title it began with, and the press that asked for it, made twice, does not begin the next run.
#[test]
fn a_restart_leads_to_the_first_title_and_no_further() {
    let (mut page, mut desk) = Desk::open_at(table(), "day=5", WIDE, false);
    let come_to_the_title = |page: &mut Page, desk: &mut Desk| {
        while !matches!(page.stage, Some(Stage::Walked(_))) {
            desk.show(page, 0, 0.0, &[]);
            // As a machine that has the city made at once.
            desk.now -= 20.0;
        }
        assert_eq!(page.front.stands(), Stands::Title);
    };
    let is_begun = |page: &Page| page.front.stands() != Stands::Title;
    come_to_the_title(&mut page, &mut desk);
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 90, is_begun);
    desk.until(&mut page, 300, is_walked);
    desk.press(&mut page, Key::Escape);
    desk.show(&mut page, 1, 0.0, &[key(Key::Sign('R'), true)]);
    come_to_the_title(&mut page, &mut desk);
    desk.press(&mut page, Key::Space);
    for _ in 0..60 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert!(!is_begun(&page), "that press was the last run's");
    assert!(is_said(&page, "press a button to begin"));
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 90, is_begun);
}

/// What the log says is what a player sends about a day, whichever it was.
#[test]
fn what_the_next_day_notes_reaches_the_log() {
    let (mut page, mut desk) = Desk::walked("day=5&meters=100,0", WIDE, false);
    desk.until(&mut page, 300, |page| {
        page.front.stands() == Stands::Summary
    });
    let said_of_the_first = desk.page.lines.len();
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 60, |page| page.front.stands() == Stands::Nothing);
    let said_since = &desk.page.lines[said_of_the_first..];
    assert!(
        said_since
            .iter()
            .any(|line| line.contains("the neighbor leaves for work")),
        "{said_since:?}"
    );
}

/// Escape stops everything, the clock too, and a press goes on.
#[test]
fn a_pause_stops_the_day_and_a_press_carries_on() {
    let (mut page, mut desk) = Desk::walked("day=5", WIDE, false);
    desk.show(&mut page, 3, 0.0, &[]);
    desk.press(&mut page, Key::Escape);
    assert_eq!(page.front.stands(), Stands::Pause);
    let left = play_of(&page).day().seconds_left();
    desk.show(&mut page, 9, 0.0, &[]);
    assert_eq!(play_of(&page).day().seconds_left(), left);
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 30, |page| page.front.stands() == Stands::Nothing);
    desk.show(&mut page, 3, 0.0, &[]);
    assert!(play_of(&page).day().seconds_left() < left);
}

/// The key that stops the day lets it go on, too.
#[test]
fn escape_closes_the_pause_it_has_opened() {
    let (mut page, mut desk) = Desk::walked("day=5", WIDE, false);
    desk.press(&mut page, Key::Escape);
    assert_eq!(page.front.stands(), Stands::Pause);
    desk.press(&mut page, Key::Escape);
    desk.until(&mut page, 30, |page| page.front.stands() == Stands::Nothing);
    let left = play_of(&page).day().seconds_left();
    desk.show(&mut page, 3, 0.0, &[]);
    assert!(play_of(&page).day().seconds_left() < left);
}

/// What the second gate asks of a phone: how many are out and seen, and how long a step and a picture take.
#[test]
fn the_figures_say_how_many_there_are_and_what_they_cost() {
    let (mut page, mut desk) = Desk::walked("day=5", WIDE, false);
    for _ in 0..3 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    let file = base::Json::parse(&desk.figures.text("a test")).expect("a record");
    let middle = |what: &str| file.get(&format!("{what}_middle"))?.as_f64();
    let [out, seen] = play_of(&page).counted();
    assert_eq!(middle("people_in_the_streets"), Some(out.walkers as f64));
    assert_eq!(middle("cars_in_the_streets"), Some(out.cars as f64));
    assert_eq!(middle("cars_in_the_picture"), Some(seen.cars as f64));
    let [in_the_parks, seen_there] = play_of(&page).counted_in_the_parks();
    assert!(in_the_parks > seen_there);
    assert_eq!(middle("people_in_the_parks"), Some(in_the_parks as f64));
    assert_eq!(
        middle("park_people_in_the_picture"),
        Some(seen_there as f64)
    );
    let walkers = middle("people_in_the_picture").expect("it is there");
    assert!((walkers - seen.walkers as f64).abs() < 3.0);
    assert_eq!(middle("a_step_ms"), Some(1.0));
    assert_eq!(middle("a_picture_ms"), Some(1.0));
}

/// Nobody walks before those near her can be drawn: their sheet is asked for with the first.
#[test]
fn the_crowds_sheet_is_fetched_before_there_is_a_city() {
    assert!(Page::ahead().contains(&address_of("crowd")));
}

/// The quads that lie on the canvas, each with what it reads and its upper left corner and the one across from it.
fn quads(work: &CardWork) -> Vec<(Option<CardTexture>, Vec2, Vec2)> {
    let mut all = Vec::new();
    for call in &work.calls {
        if call.on != CardTarget::Glass {
            continue;
        }
        for quad in call.quads.clone() {
            let bytes = &work.quads[quad * QUAD_BYTES as usize..][..QUAD_BYTES as usize];
            let number = |at: usize| f32::from_le_bytes(bytes.as_chunks::<4>().0[at]);
            let place = |at: usize| Vec2 {
                x: number(at),
                y: number(at + 1),
            };
            let across = place(2) + place(4) - place(0);
            all.push((call.reads[usize::from(bytes[56])], place(0), across));
        }
    }
    all
}

/// The names of the sheets the quads read, in the order they are drawn.
fn sheets_read(page: &Page, work: &CardWork) -> Vec<String> {
    let sheet = |(read, ..): (Option<CardTexture>, Vec2, Vec2)| match read {
        Some(CardTexture::Sheet(sheet)) => Some(sheet),
        Some(CardTexture::Kept(_) | CardTexture::Noise | CardTexture::Copied) | None => None,
    };
    let sheets: Vec<SheetId> = quads(work).into_iter().filter_map(sheet).collect();
    names(page, &sheets)
}

/// How many calls work the harbor's water out.
fn drawn_of_the_water(work: &CardWork) -> usize {
    let on_a_kept_one = |call: &&paint::card::CardCall| call.on != CardTarget::Glass;
    work.calls.iter().filter(on_a_kept_one).count()
}

/// A place on the layout, 1280 by 720, as a phone held upright shows it.
fn held_upright(on_the_layout: Vec2) -> Vec2 {
    Vec2::new(720.0 - on_the_layout.y(), on_the_layout.x())
}

// ------------------------------------------------------------------------------------------------------------ the start

/// The sheet the table lays this picture on.
fn sheet_of(page: &Page, picture: &str) -> String {
    let id = page.made.pictures().find(picture).expect("in the table");
    let region = page.made.pictures().region(id);
    page.made.sheet(region.sheet).expect("a sheet").to_owned()
}

fn a_picture_of(figure: &str) -> String {
    let file = sheets().into_values().flatten();
    let mut of_him = file.filter(|name| name.starts_with(&format!("illustrated/{figure}/")));
    of_him.next().expect("he has pictures")
}

/// Whom a day can bring comes before he is needed and stays: his sheet is among what the day needs once she walks. Whom
/// it cannot bring is never asked for.
#[test]
fn the_sheets_of_whom_the_day_can_bring_are_needed_while_she_walks() {
    let after_her = ["policeman", "guard", "robber", "policeman-carrying"];
    for (day, brings) in [
        (1, [false, false, false, false]),
        (5, [true, false, false, false]),
        (11, [false, true, true, false]),
        // Day 12's park is cordoned by the police.
        (12, [true, true, true, true]),
    ] {
        let (mut page, mut desk) = Desk::walked(&format!("day={day}"), WIDE, false);
        for _ in 0..3 {
            desk.show(&mut page, 1, 0.0, &[]);
            let needed = desk.sheets_needed(&page);
            for (figure, comes) in after_her.iter().zip(brings) {
                let sheet = sheet_of(&page, &a_picture_of(figure));
                assert_eq!(needed.contains(&sheet), comes, "day {day}, {figure}");
            }
        }
    }
}

/// A day that follows another under the same page needs its own people, and no more those of the day before whom it
/// cannot bring, so that their sheets are let go.
#[test]
fn a_new_day_asks_for_its_own_sheets_and_lets_go_what_it_cannot_bring() {
    let (mut page, mut desk) = Desk::walked("day=1", WIDE, false);
    let (mut twelfth, _) = Desk::walked("day=12", WIDE, false);
    let after_her = ["guard", "robber"].map(|figure| sheet_of(&page, &a_picture_of(figure)));
    desk.show(&mut page, 1, 0.0, &[]);
    // Each time the stage is another city's, which has asked for nothing.
    let first = std::mem::replace(&mut page.stage, twelfth.stage.take());
    page.day_asked = None;
    desk.show(&mut page, 1, 0.0, &[]);
    let named = desk.sheets_needed(&page);
    assert!(
        after_her.iter().all(|sheet| named.contains(sheet)),
        "{named:?}"
    );
    page.stage = first;
    page.day_asked = None;
    desk.show(&mut page, 1, 0.0, &[]);
    let named = desk.sheets_needed(&page);
    assert!(
        !after_her.iter().any(|sheet| named.contains(sheet)),
        "{named:?}"
    );
}

#[test]
fn what_stands_in_the_address_reaches_the_page_and_the_game() {
    let (page, asks) = Page::of(&Start {
        query: "?seed=77&parent=father&touch&controls=joystick-right&debug=1&dpr=2".to_owned(),
        has_touch: false,
        texts: vec![table()],
        clock: || 0.0,
    });
    let there = sheets();
    let lie: Vec<String> = asks.files.iter().map(|file| file.address.clone()).collect();
    // Where `tools/page-files.py` lays them.
    let lies = |name: &String| format!("sheets/{name}.webp");
    let mut all: Vec<String> = there.keys().map(lies).collect();
    all.push(lies(&"letters".to_owned()));
    assert_eq!(lie, all, "in the order of their numbers");
    assert!(Page::ahead().iter().all(|address| lie.contains(address)));
    assert!(asks.has_touch && asks.shows_figures && !asks.build.is_empty());
    assert!(!asks.shows_start_times);
    assert_eq!(asks.most_px, Some(2.0));
    assert!(page.controls.now().is_a_joystick && !page.controls.now().is_left_handed);

    let (_, asks) = Page::of(&Start {
        query: "?starttimes=1".to_owned(),
        has_touch: true,
        texts: vec![table()],
        clock: || 0.0,
    });
    assert_eq!((asks.has_touch, asks.most_px), (true, None));
    assert!(asks.shows_start_times);
    // Whose run it is, is known in the first picture.
    let query = "seed=77&parent=father";
    let (mut page, mut desk) = Desk::open_at(table(), query, WIDE, false);
    desk.show(&mut page, 0, 0.0, &[]);
    let run = page.run.as_ref().expect("no city took it yet");
    assert_eq!((run.header().run_seed(), page.parent), (77, "father"));
    assert!(!page.controls.now().is_a_joystick);
}

/// From the page's first picture until she walks: what is said, what is asked for, what waits for what.
#[test]
fn a_start_says_what_it_waits_for_and_she_stands_until_it_is_there() {
    // Two pictures are on no sheet: the mother does not walk today, and the park's lamps are not there.
    let is_lost =
        |line: &str| line.starts_with("illustrated/mother/walk_") || line.contains("/park_lamp");
    let query = "?seed=77&parent=father";
    let (mut page, mut desk) = Desk::open_with(without(is_lost), query, WIDE, false);
    desk.fault = Some(Fault {
        what: "it broke".to_owned(),
        place: "here".to_owned(),
        build: "before".to_owned(),
    });
    desk.sheets.problems.push("one did not load".to_owned());
    desk.sheets.ready = (0, 9);
    desk.show(&mut page, 0, 0.0, &[]);
    assert!(matches!(page.stage, Some(Stage::Told)), "it is said first");
    assert_eq!(desk.loading.sentence().as_deref(), Some("Loading the city"));
    assert!(desk.page.lines[1].contains("it broke"));
    assert_eq!(desk.page.lines[2], "   0.0  page     one did not load");
    // Before there is a city: what every title's street needs, and nobody who is not in it.
    let first = desk.sheets_needed(&page);
    assert!(!first.contains(&"father".to_owned()) && !first.contains(&"mother".to_owned()));
    let of_the_pictures = FIRST_PICTURES.map(|picture| sheet_of(&page, picture));
    let named = FIRST_SHEETS.map(str::to_owned);
    assert!(
        named
            .iter()
            .chain(&of_the_pictures)
            .all(|name| first.contains(name))
    );
    assert_eq!(desk.sheets.needed[0].1, desk.now);

    let said = desk.loading.sentence();
    while desk.loading.sentence() == said {
        assert!(desk.picture < 1000, "no city comes");
        desk.show(&mut page, 0, 0.0, &[]);
        assert!(desk.card.told.is_empty(), "no picture before its city");
    }
    assert_eq!(desk.reached("the_city_is_made"), Some(desk.now));
    for lost in ["illustrated/mother/walk_", "park_lamp"] {
        let is_told = |line: &String| line.contains("no sheet has") && line.contains(lost);
        assert!(desk.page.lines.iter().any(is_told), "{lost}");
    }
    let Some(Stage::Waiting(play)) = &mut page.stage else {
        panic!("it waits for its pictures");
    };
    assert_eq!(play.work_ahead(), 0, "all round her is worked out");
    assert_eq!(play.city().map.city_seed(), 77);
    assert!(play.day().her().seen().is_the_father);
    let line = desk.page.lines.last().expect("the log goes on");
    assert!(line.contains("  page     the first picture needs ") && line.contains("father"));
    assert_eq!(
        desk.loading.sentence().as_deref(),
        Some("Loading the pictures, 0 of 9")
    );

    // She stands in the dark, though a key is held and steps are due.
    let stood = her(&page);
    let walks = key(Key::Right, true);
    desk.sheets.ready = (3, 9);
    desk.show(&mut page, 2, 0.0, &[walks]);
    assert_eq!(
        desk.loading.sentence().as_deref(),
        Some("Loading the pictures, 3 of 9")
    );
    assert_eq!(desk.card.told.len(), 1);
    assert!(is_dark(&page));
    assert_eq!(desk.reached("the_card_is_ready"), Some(desk.now));
    // It waits for all it shows, and for the whole day with it, since no screen stands before the walk.
    let needed: BTreeSet<String> = desk.sheets_needed(&page).into_iter().collect();
    let read: BTreeSet<String> = sheets_read(&page, desk.last()).into_iter().collect();
    assert!(read.is_subset(&needed), "{:?}", &read - &needed);
    assert_eq!(her(&page), stood);

    // Everything is there but the card, to which nothing is told meanwhile.
    desk.sheets.ready = (9, 9);
    desk.card.is_ready = false;
    desk.show(&mut page, 2, 0.0, &[]);
    assert!(matches!(page.stage, Some(Stage::Waiting(_))));
    assert_eq!(desk.card.told.len(), 1);
    assert_eq!(desk.loading.sentence().as_deref(), Some("Loading the card"));
    // And the other way round: one sheet is still to come, which failed and is asked for again.
    desk.card.is_ready = true;
    desk.sheets.ready = (8, 9);
    desk.sheets.missing = 1;
    desk.show(&mut page, 2, 0.0, &[]);
    assert!(matches!(page.stage, Some(Stage::Waiting(_))));
    assert_eq!(desk.reached("she_can_walk"), None);
    desk.sheets.ready = (9, 9);
    desk.show(&mut page, 2, 0.0, &[]);
    assert_eq!(desk.reached("she_can_walk"), Some(desk.now));
    assert_eq!(desk.loading.sentence(), None);
    assert!(!is_dark(&page));
    assert_eq!(her(&page), stood);
    // The parks' and the edge's are among them, before she is there.
    let needed = desk.sheets_needed(&page);
    let later = ["buildings", "park", "decoration", "garbage", "city_edge"];
    let later = later.iter().chain(&FIRST_SHEETS).chain(&["father"]);
    assert!(
        later
            .clone()
            .all(|name| needed.contains(&(*name).to_owned())),
        "{needed:?}"
    );
    // And what the day's live events are drawn from, though none of them is in the picture yet.
    assert!(
        needed.contains(&"sidewalk_fillings".to_owned()),
        "{needed:?}"
    );
    assert!(needed.len() > later.count());

    desk.sheets.problems.push("another did not".to_owned());
    desk.show(&mut page, 1, 0.0, &[]);
    assert_ne!(her(&page), stood, "and the key that was held walks her");
    assert_eq!(
        desk.page.lines.last().map(String::as_str),
        Some("   0.0  page     another did not")
    );
}

/// The city differs in each run, and what its first picture shows is known once the day stands: none of it waits for what
/// lies round her to be worked out.
#[test]
fn what_the_first_picture_shows_is_asked_for_as_soon_as_the_day_stands() {
    let (mut page, mut desk) = Desk::open_at(table(), "", WIDE, false);
    let until = |page: &mut Page, desk: &mut Desk, is_there: fn(&Stage) -> bool| {
        while !page.stage.as_ref().is_some_and(is_there) {
            assert!(desk.picture < 1000, "it never comes to that");
            desk.show(page, 0, 0.0, &[]);
        }
    };
    until(&mut page, &mut desk, |stage| {
        matches!(stage, Stage::Laying(_))
    });
    let named = desk.sheets.named.iter().flat_map(|(sheets, _)| sheets);
    let first = desk.sheets.needed.iter().flat_map(|(sheets, _)| sheets);
    let asked: Vec<SheetId> = named.chain(first).copied().collect();
    until(&mut page, &mut desk, |stage| {
        matches!(stage, Stage::Waiting(_))
    });
    let needed = desk.sheets_needed(&page);
    assert!(needed.contains(&"men_shouters".to_owned()), "{needed:?}");
    let asked = names(&page, &asked);
    let late: Vec<&String> = needed.iter().filter(|name| !asked.contains(name)).collect();
    assert!(late.is_empty(), "{late:?}");
}

/// The three moments of the start, each said once: the city stands only when all of its first picture is there and not when
/// it is made, she could walk once it can be drawn too, and her first step ends it.
#[test]
fn a_start_says_how_far_it_is() {
    use StartMoment::{CityStands, IsOver, SheCanWalkFromTheNextPicture};
    let (mut page, mut desk) = Desk::open("?starttimes=1", WIDE, false);
    desk.card.is_ready = false;
    desk.sheets.ready = (0, 9);
    while !matches!(page.stage, Some(Stage::Waiting(_))) {
        assert!(desk.picture < 1000, "no city comes");
        desk.show(&mut page, 0, 0.0, &[]);
    }
    desk.sheets.ready = (8, 9);
    desk.show(&mut page, 0, 0.0, &[]);
    assert!(desk.page.start.is_empty(), "a sheet is still to come");
    desk.sheets.ready = (9, 9);
    for _ in 0..3 {
        desk.show(&mut page, 1, 0.0, &[key(Key::Right, true)]);
        assert_eq!(desk.page.start, [CityStands]);
    }
    desk.show(&mut page, 0, 0.0, &[key(Key::Right, false)]);
    // The browser took the surface away meanwhile, and the sheets with it.
    desk.sheets.ready = (0, 9);
    desk.card.is_ready = true;
    desk.show(&mut page, 0, 0.0, &[]);
    assert_eq!(desk.page.start, [CityStands]);
    desk.sheets.ready = (9, 9);
    desk.show(&mut page, 0, 0.0, &[]);
    assert_eq!(desk.page.start, [CityStands, SheCanWalkFromTheNextPicture]);
    for _ in 0..3 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert_eq!(desk.page.start.len(), 2, "she stands before her door");
    for _ in 0..3 {
        desk.show(&mut page, 1, 0.0, &[key(Key::Right, true)]);
    }
    assert_eq!(desk.page.start[2..], [IsOver]);
}

// ------------------------------------------------------------------------------------------------------------ the picture

/// What came in is heard before the steps of its picture, each step is a thirtieth of a second, and as many are done as are due.
#[test]
fn she_walks_by_the_keys_as_long_as_the_steps_that_are_due() {
    let (mut page, mut desk) = Desk::walked("?tile=60,20", WIDE, false);
    let stood = her(&page);
    desk.show(&mut page, 1, 0.0, &[key(Key::Right, true)]);
    assert!(her(&page).x() > stood.x());
    desk.pace(&mut page, 30);
    let pace = desk.pace(&mut page, 15);
    assert!(
        (pace.x() / tuning::WALK_SPEED - 1.0).abs() < 0.01,
        "{pace:?}"
    );
    let from = her(&page);
    desk.show(&mut page, 2, 0.0, &[]);
    let two = her(&page).x() - from.x();
    assert!((two / pace.x() * 15.0 - 1.0).abs() < 0.01, "{two}");
    desk.show(&mut page, 0, 0.0, &[]);
    assert_eq!(her(&page).x(), from.x() + two);
    // A page that lost the keyboard lets go of the key.
    desk.show(&mut page, 0, 0.0, &[ScreenInput::KeysLost]);
    desk.pace(&mut page, 30);
    assert!(desk.pace(&mut page, 3).length() < 1.0);
}

/// Each picture names the sheets it is drawn from, at its own time, lies in its place on the window, is drawn between the last
/// two steps, and has over her what stands farther down.
#[test]
fn a_picture_is_told_whole_and_in_its_order() {
    let (mut page, mut desk) = Desk::walked("?tile=60,20", Vec2::new(1000.0, 1000.0), false);
    desk.show(&mut page, 1, 0.0, &[key(Key::Right, true)]);
    desk.pace(&mut page, 20);
    let work = desk.last().clone();
    let fits = desk.fit.on_the_window();
    let (at, size) = (fits.position, fits.size);
    assert_eq!(work.area, [at.x, at.y, size.x, size.y].map(|px| px as i32));
    let (named, when) = desk
        .sheets
        .named
        .last()
        .expect("each picture names its own");
    assert_eq!(*when, desk.now);
    let named: BTreeSet<String> = names(&page, named).into_iter().collect();
    let read = sheets_read(&page, &work);
    assert_eq!(named, read.iter().cloned().collect());

    // The pause button is drawn last, in the upper right corner of the layout, wholly there.
    let (_, from, to) = *quads(&work).last().expect("it is drawn");
    assert_eq!(read.last().map(String::as_str), Some("ui"));
    let by = size.x() / 1280.0;
    let middle = (from + to) * 0.5 - at;
    assert!(
        middle.distance_to(Vec2::new(1218.0, 62.0) * by) < 0.5,
        "{middle:?}"
    );
    let tint = work.quads.len() - QUAD_BYTES as usize + 40;
    let alpha = f32::from_le_bytes(work.quads[tint + 12..].as_chunks::<4>().0[0]);
    assert!(alpha > 0.5, "nothing holds the buttons back: {alpha}");
    let hers = read.iter().rposition(|name| name == "mother").expect("her");
    let over_her = &read[hers + 1..read.len() - 1];
    assert!(
        over_her.iter().any(|name| name == "house_fronts"),
        "{over_her:?}"
    );

    // The same between other steps is another picture, and the same again is the same.
    desk.show(&mut page, 0, 0.0, &[]);
    assert!(desk.last().quads == work.quads);
    desk.show(&mut page, 0, 0.5, &[]);
    assert!(desk.last().quads != work.quads);
}

/// What comes into the picture soon is worked out a piece a picture, so that none has to do it all.
#[test]
fn what_lies_round_the_picture_is_worked_out_before_she_is_there() {
    let (mut page, mut desk) = Desk::walked("?tile=60,20", WIDE, false);
    desk.show(&mut page, 1, 0.0, &[key(Key::Right, true)]);
    for _ in 0..30 {
        desk.show(&mut page, 2, 0.0, &[]);
    }
    desk.show(&mut page, 1, 0.0, &[key(Key::Right, false)]);
    for _ in 0..90 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    let Some(Stage::Walked(play)) = &mut page.stage else {
        panic!("she walks");
    };
    assert_eq!(play.work_ahead(), 0);
}

// ------------------------------------------------------------------------------------------------- fingers and the mouse

/// Where she is seen on the layout, `into` the last step: the camera's zoom is two.
fn seen_at(page: &Page, into: f64) -> Vec2 {
    let she = play_of(page).day().her();
    WIDE * 0.5 + (she.now().place - she.camera().drawn_from(into)) * 2.0
}

/// A click steers from where she is seen in the picture it was made on, one soon after another runs, and one on herself
/// stops her.
#[test]
fn a_click_steers_from_where_she_is_seen() {
    let (mut page, mut desk) = Desk::walked("?tile=60,20", WIDE, false);
    let click = |at: Vec2| {
        [
            ScreenInput::Down(Pointer::Mouse, at),
            ScreenInput::Up(Pointer::Mouse, at),
        ]
    };
    let far_right = seen_at(&page, 0.0) + Vec2::RIGHT * 400.0;
    desk.show(&mut page, 1, 0.0, &click(far_right));
    desk.pace(&mut page, 40);
    let walks = desk.pace(&mut page, 15);
    assert!(
        (walks.x() / tuning::WALK_SPEED - 1.0).abs() < 0.01,
        "{walks:?}"
    );
    assert!(
        walks.y().abs() < 0.5,
        "straight along the street: {walks:?}"
    );
    // One long after the last is no double one, one right after that is.
    desk.show(&mut page, 1, 0.0, &click(far_right));
    assert!(desk.pace(&mut page, 15).x() < tuning::WALK_SPEED * 1.01);
    desk.show(&mut page, 1, 0.0, &click(far_right));
    desk.show(&mut page, 1, 0.0, &click(far_right));
    desk.pace(&mut page, 30);
    let runs = desk.pace(&mut page, 10);
    assert!(
        (runs.x() / tuning::RUN_SPEED - 1.0).abs() < 0.01,
        "{runs:?}"
    );
    // The press that stops her is 8 px large on the ground and lies half her height over her feet. By now the picture leads
    // her far, and in the step it is drawn after she went more px than the press has left on this side.
    let over_her_feet = Vec2::new(0.0, base::her_numbers::FIGURE_HEIGHT * 0.5);
    let on_her = seen_at(&page, 0.0) + (Vec2::RIGHT * 6.0 - over_her_feet) * 2.0;
    let led = on_her.distance_to(WIDE * 0.5);
    assert!(led > 40.0, "the picture leads her {led} px");
    desk.show(&mut page, 1, 0.0, &click(on_her));
    desk.pace(&mut page, 30);
    assert!(
        desk.pace(&mut page, 3).length() < 1.0,
        "a click on her stops her"
    );
}

/// A tap has her walk on by herself. A gatehouse on her way lets her out standing, until the player says where she goes.
#[test]
fn she_stands_as_a_gatehouse_lets_her_out() {
    let (mut page, mut desk) = Desk::walked("day=6&invincible&tile=60,20", WIDE, false);
    let Some(Stage::Walked(play)) = &mut page.stage else {
        panic!("she walks");
    };
    crate::play::tests::whole_days::stand_a_gatehouse_before_her(play);
    let far_right = seen_at(&page, 0.0) + Vec2::RIGHT * 400.0;
    let tap = [
        ScreenInput::Down(Pointer::Mouse, far_right),
        ScreenInput::Up(Pointer::Mouse, far_right),
    ];
    desk.show(&mut page, 1, 0.0, &tap);
    assert!(desk.pace(&mut page, 5).x() > 10.0, "she walks to it");
    let is_let_out = |page: &Page| play_of(page).told().contains(&ports::Told::LetOutOfTheHold);
    desk.until(&mut page, 900, is_let_out);
    let let_out_at = her(&page);
    desk.pace(&mut page, 30);
    assert_eq!(her(&page), let_out_at);
    desk.show(&mut page, 1, 0.0, &tap);
    assert!(
        desk.pace(&mut page, 10).x() > 10.0,
        "a new tap has her go on"
    );
}

/// She goes on the screen where the finger points.
#[test]
fn a_click_aslant_is_followed_aslant() {
    let (mut page, mut desk) = Desk::walked("?tile=60,20", WIDE, false);
    let aslant = seen_at(&page, 0.0) + Vec2::new(300.0, 300.0);
    desk.show(
        &mut page,
        1,
        0.0,
        &[ScreenInput::Down(Pointer::Mouse, aslant)],
    );
    desk.pace(&mut page, 8);
    let goes = desk.pace(&mut page, 8);
    assert!(
        goes.x() > 40.0 && (goes.y() / goes.x() - 1.0).abs() < 0.03,
        "{goes:?}"
    );
}

/// The way fingers go on a phone held upright, where the layout lies turned on the glass: with the joystick, whose ring and run
/// have their places on the layout.
#[test]
fn on_a_phone_held_upright_a_finger_steers_as_the_picture_lies() {
    let (mut page, mut desk) = Desk::walked("?tile=60,20&controls=joystick", UPRIGHT, true);
    assert!(desk.fit.is_turned);
    // A mouse is what a browser makes of the same touch.
    let ring = base::screen::FOCUS_LEFT;
    let right = held_upright(ring + Vec2::RIGHT * 90.0);
    let left = held_upright(ring + Vec2::LEFT * 90.0);
    desk.show(
        &mut page,
        1,
        0.0,
        &[ScreenInput::Down(Pointer::Mouse, left)],
    );
    assert_eq!(desk.pace(&mut page, 5), Vec2::ZERO);
    desk.show(
        &mut page,
        1,
        0.0,
        &[ScreenInput::Down(Pointer::Finger(1), right)],
    );
    desk.pace(&mut page, 30);
    let walks = desk.pace(&mut page, 15);
    assert!(
        (walks.x() / tuning::WALK_SPEED - 1.0).abs() < 0.01,
        "{walks:?}"
    );
    let runs = held_upright(base::screen::FOCUS_RIGHT);
    desk.show(
        &mut page,
        1,
        0.0,
        &[ScreenInput::Down(Pointer::Finger(2), runs)],
    );
    desk.pace(&mut page, 30);
    let runs = desk.pace(&mut page, 5);
    assert!(
        (runs.x() / tuning::RUN_SPEED - 1.0).abs() < 0.01,
        "{runs:?}"
    );
    // The knob of the ring is where she goes, and the last thing drawn; on the glass the layout's right is down.
    let fits = desk.fit.on_the_window();
    let by = fits.size.x() / 720.0;
    let (_, from, to) = *quads(desk.last()).last().expect("the knob");
    let knob = ((from + to) * 0.5 - fits.position) / by;
    assert!(
        knob.distance_to(held_upright(ring + Vec2::RIGHT * 36.0)) < 20.0,
        "{knob:?}"
    );
    assert_eq!(
        desk.last().area[2..],
        [fits.size.x as i32, fits.size.y as i32]
    );
}

/// The tap that brings the page back is not one that steers, and the first tap of a visit is.
#[test]
fn a_press_is_not_heard_right_after_the_page_came_back() {
    let (mut page, mut desk) = Desk::walked("?tile=60,20", WIDE, true);
    let goes = |page: &mut Page, desk: &mut Desk, before: &[ScreenInput]| {
        let right = seen_at(page, 0.0) + Vec2::RIGHT * 400.0;
        let tap = ScreenInput::Down(Pointer::Finger(1), right);
        desk.show(page, 1, 0.0, &[before, &[tap]].concat());
        let went = desk.pace(page, 5).x() > 1.0;
        // A press on herself, once the page hears again, and she stands.
        desk.now += 1000.0;
        let over_her_feet = Vec2::new(0.0, base::her_numbers::FIGURE_HEIGHT);
        let on_her = seen_at(page, 0.0) - over_her_feet;
        desk.show(
            page,
            1,
            0.0,
            &[ScreenInput::Down(Pointer::Finger(1), on_her)],
        );
        desk.pace(page, 60);
        went
    };
    assert!(goes(&mut page, &mut desk, &[ScreenInput::CameBack]));
    for left in [ScreenInput::Hidden, ScreenInput::KeysLost] {
        assert!(!goes(&mut page, &mut desk, &[left, ScreenInput::CameBack]));
        assert!(goes(&mut page, &mut desk, &[]), "half a second later it is");
    }
}

// ------------------------------------------------------------------------------------------------------------- the harbor

/// The painter knows where the city's harbor is, and that what it had drawn of it went with a surface that was taken away.
#[test]
fn the_harbor_has_water_also_on_a_new_surface() {
    // On the quay, a tile or two from the wall.
    let (mut page, mut desk) = Desk::walked("?tile=60,201", WIDE, false);
    let whole = desk.card.told.iter().map(drawn_of_the_water).max();
    let whole = whole.expect("pictures were drawn");
    assert!(whole > 0, "the water is worked out");
    let lies = |desk: &Desk| {
        let of_water = |(read, ..): &(Option<CardTexture>, Vec2, Vec2)| {
            matches!(read, Some(CardTexture::Kept(_)))
        };
        quads(desk.last())
            .iter()
            .filter(|quad| of_water(quad))
            .count()
    };
    assert!(lies(&desk) > 0, "and lies before the wall");
    desk.show(&mut page, 0, 0.0, &[]);
    assert_eq!(drawn_of_the_water(desk.last()), 0, "it is kept");
    page.surface_is_new();
    desk.show(&mut page, 0, 0.0, &[]);
    assert_eq!(drawn_of_the_water(desk.last()), whole);
}
