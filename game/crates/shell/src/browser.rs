//! What only a browser can do. Every callback writes into [`Heard`] and returns; the picture alone works on it, so nothing
//! is borrowed twice.

mod card;
mod listen;
mod old_database;
mod promise;
mod storage;

use crate::away::{AWAY_SENTENCE, Away};
use crate::names::Names;
use crate::sent_home::{CountField, count_fields};
use crate::sheets::SheetOrder;
use crate::start_times::{StartLine, StartTimes};
use crate::trouble::{Stop, counted_as, fault_name};
use crate::{
    Asks, DaySheets, FAULT_SENTENCE, Fault, Figures, Kept, KeptStore, Lent, Loading,
    NO_START_SENTENCE, OldFiles, Pace, SentHome, Setup, SheetFile, Sheets, Start, Surface,
};
use base::{BuildInfo, Vec2};
pub use card::Card;
use js_sys::Reflect;
use listen::{Heard, Raw};
use paint::SheetId;
use paint::card::CardSetup;
use ports::{Chance, ScreenFit, ScreenInput};
use std::cell::{Cell, RefCell};
use std::rc::Rc;
use storage::Storage;
use wasm_bindgen::prelude::*;
use web_sys::{
    Document, HtmlAnchorElement, HtmlCanvasElement, HtmlElement, WebGl2RenderingContext, Window,
};

/// The browser's own chance. `try.mjs` and `kept.mjs` of `the-game` put a fixed `Math.random` in its place.
struct BrowsersChance;

impl Chance for BrowsersChance {
    fn draw(&mut self) -> u32 {
        // Below 1 always, so the product fits.
        (js_sys::Math::random() * 4_294_967_296.0) as u32
    }
}

/// What the browser calls for the next picture; it holds itself, as long as the page lives.
type NextPicture = Rc<RefCell<Option<Closure<dyn FnMut(f64)>>>>;

/// How many px of the sheets go to the card with one picture while the game is played: 2 MB, which a desktop computer hands
/// over in about 2 ms, and a phone is four to eight times slower.
const HANDED_A_PICTURE: u32 = 512 * 1024;

/// What the page says while a sheet of the day did not come.
const MISSING_SENTENCE: &str = rows::texts::PICTURE_MISSING;

struct Page {
    window: Window,
    canvas: HtmlCanvasElement,
    says: HtmlElement,
    said: Option<String>,
    /// Whether that is what is still on its way, which `index.html` shows a developer alone.
    says_what_comes: bool,
    query: String,
    setup: Setup,
    card: Card,
    /// The canvas's context, to ask it whether the browser has it.
    gl: WebGl2RenderingContext,
    /// The number under which the card's noise is fetched and held, one past the sheets'.
    noise: Option<SheetId>,
    heard: Rc<RefCell<Heard>>,
    pace: Pace,
    away: Away,
    picture: u64,
    store: KeptStore<Storage>,
    fault: Option<Fault>,
    sheets: Sheets,
    names: Names,
    old_files: OldFiles,
    sent_home: SentHome,
    loading: Loading,
    /// What the game has to say itself.
    says_itself: Option<String>,
    figures: Figures,
    /// The file of the start's seconds, its name and what is in it, while the page shows their line.
    start_file: Option<(String, String)>,
    /// Whether the line under the picture is there: from the first picture on in which nothing is still on its way.
    has_its_line: bool,
    /// Whether the two links are to be had, as the game said last. `index.html` begins with them put away.
    offers_the_links: bool,
    /// Filled anew for each picture.
    input: Vec<ScreenInput>,
}

/// Starts the page: once `files` are fetched `make` is told what the page knows and gives back the game. The root calls it
/// from its `main`. Every address is a file's plain name, and `index.html` says where it lies ([`Names`]). `card` is what the card is made with ([`paint::card`]), told what stands behind `?` in the address, its
/// noise's address relative to the page; the browser begins with it while the files come. `ahead` are the addresses of
/// sheets the game is sure to ask for, which the browser begins to fetch before all else. `is_a_trial` chooses the names
/// everything is kept under ([`KeptStore`], a fault's too), and a fault's ends by the channel `build` is published on.
pub fn run(
    is_a_trial: bool,
    build: &BuildInfo,
    files: &[&'static str],
    ahead: &[String],
    card: impl FnOnce(&str) -> CardSetup,
    make: impl FnOnce(&Start) -> Setup + 'static,
) {
    let window = web_sys::window().expect("the game runs in a page");
    let fault_at = fault_name(is_a_trial, build);
    // For the page's own script, which keeps a fault that the program cannot.
    let _ = Reflect::set(&window, &"nappyFaultName".into(), &fault_at.as_str().into());
    FAULT_AT.with(|name| name.replace(fault_at));
    say_a_fault_when_one_comes();
    let mut figures = Figures::default();
    figures.reach("the_program_runs", clock(&window));
    let document = window.document().expect("a page has a document");
    let setup = card(&window.location().search().unwrap_or_default());
    let names = document.get_element_by_id("names");
    let names = names.and_then(|record| record.text_content());
    let names = Names::read(&names.unwrap_or_default());
    // The first thing of all: asking for the card can stand still until the browser's part for it is up.
    for address in ahead.iter().map(String::as_str).chain([setup.noise]) {
        promise::fetch_ahead(&document, names.of(address));
    }
    let canvas: HtmlCanvasElement = by_id(&document, "picture");
    let gl = context(&canvas);
    let noise = setup.noise;
    let card = Card::new(gl.clone(), setup)
        .unwrap_or_else(|why| panic!("the card could not be made: {why}"));
    let drawn = Drawn {
        canvas,
        gl,
        card,
        noise,
        names,
    };
    figures.reach("the_card_is_asked_for", clock(&window));
    let on = window.clone();
    let lie = files.iter().map(|file| drawn.names.of(file).to_owned());
    let lie: Vec<String> = lie.collect();
    promise::fetch_texts(&window, files, &lie, move |texts| {
        begin(&on, is_a_trial, texts, drawn, figures, make)
    });
}

/// What a picture is drawn on, there before the game is.
struct Drawn {
    canvas: HtmlCanvasElement,
    gl: WebGl2RenderingContext,
    card: Card,
    /// The address of the card's noise, empty where it has none.
    noise: &'static str,
    names: Names,
}

fn begin(
    window: &Window,
    is_a_trial: bool,
    texts: Vec<String>,
    drawn: Drawn,
    mut figures: Figures,
    make: impl FnOnce(&Start) -> Setup,
) {
    figures.reach("the_files_are_here", clock(window));
    let Drawn {
        canvas,
        gl,
        card,
        noise,
        names,
    } = drawn;
    let document = window.document().expect("a page has a document");
    let start = Start {
        query: window.location().search().unwrap_or_default(),
        has_touch: window.navigator().max_touch_points() > 0,
        texts,
        clock: clock_of_the_page,
    };
    let setup = make(&start);
    BUILD.with(|name| name.replace(setup.asks.build.clone()));
    let heard = listen::listen(window, &document, &canvas);
    let mut storage = Storage::new(window);
    let fault_at = FAULT_AT.with(|name| name.borrow().clone());
    let fault = storage.get(&fault_at).ok().flatten();
    if fault.is_some() {
        // One that cannot be taken away would be told again at the next start; nothing worse.
        let _ = storage.remove(&fault_at);
    }
    let mut files = setup.asks.files.clone();
    let noise = (!noise.is_empty()).then(|| {
        let number = SheetId(u16::try_from(files.len()).expect("a table has few sheets"));
        let address = noise.to_owned();
        files.push(SheetFile { address });
        number
    });
    let sheets = Sheets::new(files).holding(noise);
    fill_the_line(&document, &heard, &setup.asks);
    if let Some(words) = setup.game.file_link() {
        show_the_games_link(&document, &heard, words);
    }
    let mut sent_home = SentHome::default();
    if setup.asks.shows_start_times {
        sent_home.start = StartTimes::on(clock_of_the_page);
        listen::on_click(&by_id(&document, "save-start-times"), &heard, "start times");
    }
    let page = Page {
        card,
        gl,
        noise,
        says: by_id(&document, "says"),
        said: None,
        says_what_comes: true,
        query: start.query,
        setup,
        heard,
        pace: Pace::default(),
        away: Away::default(),
        picture: 0,
        store: KeptStore::new(storage, is_a_trial),
        fault: fault.as_deref().map(Fault::read),
        sheets,
        names,
        old_files: OldFiles::default(),
        sent_home,
        loading: Loading::default(),
        says_itself: None,
        figures,
        start_file: None,
        has_its_line: false,
        offers_the_links: false,
        input: Vec::new(),
        window: window.clone(),
        canvas,
    };
    go_round(window, page);
}

/// The canvas's WebGL 2. A browser without it stops here, and the page says so: the fault's words name it.
fn context(canvas: &HtmlCanvasElement) -> WebGl2RenderingContext {
    let how = js_sys::Object::new();
    for name in ["alpha", "antialias", "depth", "stencil"] {
        Reflect::set(&how, &name.into(), &false.into()).expect("an empty object");
    }
    let gl = canvas.get_context_with_context_options("webgl2", &how);
    let gl = gl.ok().flatten().expect("this browser has no WebGL 2");
    gl.unchecked_into()
}

fn go_round(window: &Window, mut page: Page) {
    let next: NextPicture = Rc::new(RefCell::new(None));
    let again = Rc::clone(&next);
    let on = window.clone();
    let ask = move |window: &Window, next: &NextPicture| {
        if let Some(call) = next.borrow().as_ref() {
            window
                .request_animation_frame(call.as_ref().unchecked_ref())
                .expect("a window gives pictures");
        }
    };
    let mut pictures = 0_u32;
    *next.borrow_mut() = Some(Closure::new(move |now: f64| {
        page.picture(now);
        // A game that broke asks for no further picture.
        if HAS_BROKEN.with(Cell::get) {
            return;
        }
        // The page's own script tells by this whether an error stopped the game or was another script's.
        pictures = pictures.wrapping_add(1);
        let _ = Reflect::set(&on, &"nappyPictures".into(), &pictures.into());
        ask(&on, &again);
    }));
    ask(window, &next);
}

impl Page {
    fn picture(&mut self, now: f64) {
        let from = self.now();
        self.fit_the_canvas();
        self.hear(now);
        let turn = self.pace.turn(now);
        if self.card.is_lost() {
            // Nothing can be drawn and no step may go on unseen.
            self.pace.rest();
            if self.away.wait(now) {
                let gone = Fault {
                    what: "the drawing surface did not come back".to_owned(),
                    place: String::new(),
                    build: self.setup.asks.build.clone(),
                };
                stop_with(&gone, Stop::LostSurface);
            } else {
                self.mark_what_comes(false);
                self.say(Some(AWAY_SENTENCE.to_owned()));
            }
            return;
        }
        self.away.is_back();
        // Asked from the first picture on, so that the programs are finished while the game still makes its city.
        let _ = Surface::is_ready(&mut self.card);
        let fit = self.fit();
        let settled = self.store.take_settled();
        let window = self.window.clone();
        self.sent_home.counter_is_there = counter_of(&window).is_ok();
        let mut lent = Lent {
            turn: &turn,
            now: &now,
            picture: &self.picture,
            input: &self.input,
            fit: &fit,
            query: &self.query,
            store: &mut self.store,
            chance: &mut BrowsersChance,
            settled: &settled,
            fault: &self.fault,
            sheets: &mut self.sheets,
            old_files: &mut self.old_files,
            page: &mut self.sent_home,
            loading: &mut self.loading,
            says: &mut self.says_itself,
            clock: &|| clock(&window),
            time_of_day: &time_of_day,
            figures: &mut self.figures,
            surface: &mut self.card,
        };
        HAS_BEGUN.with(|has| has.set(true));
        self.setup.game.picture(&mut lent);
        self.show_the_start_times();
        self.put_the_links_as_offered();
        self.input.clear();
        self.fault = None;
        self.picture += 1;
        self.send_home();
        self.fetch_and_let_go(now);
        let comes = self.loading.sentence();
        self.mark_what_comes(comes.is_some());
        let is_missing = self.sheets.missing() > 0;
        let missing = || is_missing.then(|| MISSING_SENTENCE.to_owned());
        let itself = || self.says_itself.clone();
        self.say(comes.or_else(itself).or_else(missing));
        self.show_the_line();
        self.figures.reach("first_picture", from);
        let work = self.now() - from;
        self.figures.picture(now, &turn, work, self.sheets.now());
    }

    /// The clock since the page was opened, in milliseconds.
    fn now(&self) -> f64 {
        clock(&self.window)
    }

    /// Px of the picture for each px of the page.
    fn ratio(&self) -> f64 {
        let ratio = self.window.device_pixel_ratio();
        self.setup
            .asks
            .most_px
            .map_or(ratio, |most| ratio.min(most))
    }

    /// The canvas is the whole window in the screen's own px, as the old page's is.
    fn fit_the_canvas(&mut self) {
        let px = |size: Result<JsValue, JsValue>| {
            let size = size.ok().and_then(|size| size.as_f64()).unwrap_or_default();
            (size * self.ratio()).floor().max(1.0) as u32
        };
        let (width, height) = (
            px(self.window.inner_width()),
            px(self.window.inner_height()),
        );
        // Setting either empties the canvas, so it is done only where one differs.
        if (self.canvas.width(), self.canvas.height()) != (width, height) {
            self.canvas.set_width(width);
            self.canvas.set_height(height);
        }
    }

    fn fit(&self) -> ScreenFit {
        let window = Vec2::new(
            f64::from(self.canvas.width()),
            f64::from(self.canvas.height()),
        );
        ScreenFit::of(window, self.setup.asks.has_touch)
    }

    /// Takes what the callbacks wrote down since the last picture.
    fn hear(&mut self, now: f64) {
        let (fit, ratio) = (self.fit(), self.ratio());
        let heard = Rc::clone(&self.heard);
        let mut heard = heard.borrow_mut();
        for raw in heard.input.drain(..) {
            let at = |x: f64, y: f64| fit.to_presented(Vec2::new(x * ratio, y * ratio));
            self.input.push(match raw {
                Raw::Down(who, x, y) => ScreenInput::Down(who, at(x, y)),
                Raw::Moved(who, x, y) => ScreenInput::Moved(who, at(x, y)),
                Raw::Hovered(x, y) => ScreenInput::Hovered(at(x, y)),
                Raw::Up(who, x, y) => ScreenInput::Up(who, at(x, y)),
                Raw::Other(input) => input,
            });
        }
        if std::mem::take(&mut heard.was_hidden) {
            self.pace.rest();
            self.figures.rest();
        }
        if std::mem::take(&mut heard.surface_was_lost) {
            self.card.lose();
            self.figures.lost_the_surface();
        }
        if std::mem::take(&mut heard.surface_is_back) {
            match self.card.make_again() {
                Ok(()) => {
                    self.sheets.all_are_lost();
                    self.setup.game.surface_is_new();
                }
                // Taken away again while it was made: it comes back once more.
                Err(_) if self.gl.is_context_lost() => {}
                Err(why) => panic!("the card could not be made again: {why}"),
            }
        }
        for sheet in heard.pieces.drain(..) {
            self.sheets.a_piece_came(sheet);
        }
        // What came while there is no surface waits for it.
        if !self.card.is_lost() {
            let mut handed = Vec::new();
            for (sheet, answer) in heard.sheets.drain(..) {
                let whole = match answer {
                    Ok(bitmap) if self.noise == Some(sheet) => self.card.take_noise(&bitmap),
                    Ok(bitmap) => {
                        self.card.take(sheet, bitmap);
                        continue;
                    }
                    Err(why) => Err(why),
                };
                handed.push((sheet, whole));
            }
            // While the page says that something is still made or fetched, or a screen stands, nobody walks.
            let is_walked = self.loading.may_not_jerk();
            handed.extend(self.card.hand_over(is_walked.then_some(HANDED_A_PICTURE)));
            for (sheet, whole) in handed {
                match whole {
                    Ok((width, height)) => self.sheets.came(sheet, width, height),
                    Err(why) if self.sheets.did_not_come(sheet, &why, now) => {
                        look_for_a_newer_page(&self.window);
                    }
                    Err(_) => {}
                }
            }
        }
        for (name, bytes) in heard.old_files.drain(..) {
            self.old_files.came(name, bytes);
        }
        for link in heard.links.drain(..) {
            match link {
                "figures" => self.save(
                    "nappy-figures.json",
                    &self.figures.text(&self.setup.asks.build),
                ),
                "game file" => {
                    if let Some((name, text)) = self.setup.game.file(&time_of_day()) {
                        self.save(&name, &text);
                    }
                }
                "start times" => {
                    if let Some((name, text)) = &self.start_file {
                        self.save(name, text);
                    }
                }
                _ => {
                    let of_the_game = self.setup.game.log_file(&self.store);
                    let log = of_the_game.unwrap_or_else(|| self.sent_home.log_text());
                    self.save("nappy-log.txt", &log);
                }
            }
        }
    }

    /// The line of the start's seconds comes with the first picture she could walk from and goes with her first step.
    fn show_the_start_times(&mut self) {
        let sheets = &self.sheets;
        let line = self
            .sent_home
            .start
            .a_picture_is_drawn(|| sheets.still_to_come());
        let (Some(line), Some(document)) = (line, self.window.document()) else {
            return;
        };
        let shown: HtmlElement = by_id(&document, "nappy-start-times");
        match line {
            StartLine::Comes(figures) => {
                let says: HtmlElement = by_id(&document, "start-times");
                says.set_text_content(Some(&figures.line()));
                let text = figures.text(&self.setup.asks.build, &start_facts(&self.window));
                self.start_file = Some((format!("nappy-start-times-{}.json", time_of_day()), text));
                shown.set_hidden(false);
            }
            StartLine::Goes => {
                self.start_file = None;
                shown.set_hidden(true);
            }
        }
    }

    /// The page is told only where it changes. Which of the line's links it has at all is [`fill_the_line`]'s.
    fn put_the_links_as_offered(&mut self) {
        let offers = self.setup.game.offers_the_links();
        if std::mem::replace(&mut self.offers_the_links, offers) == offers {
            return;
        }
        if let Some(document) = self.window.document() {
            let line: HtmlElement = by_id(&document, "files");
            // The line has the attribute or it is not there; neither write can fail.
            let _ = line.toggle_attribute_with_force("data-put-away", !offers);
        }
    }

    fn fetch_and_let_go(&mut self, now: f64) {
        self.sheets.tidy(now);
        for order in self.sheets.take_orders() {
            match order {
                SheetOrder::Fetch(sheet, address) => {
                    let lies = self.names.of(&address);
                    promise::fetch_a_picture(&self.window, lies, sheet, &self.heard);
                }
                SheetOrder::LetGo(sheet) => self.card.let_go(sheet),
            }
        }
        for name in self.old_files.take_asked() {
            old_database::read(&self.window, name, &self.heard);
        }
    }

    fn send_home(&mut self) {
        for name in self.sent_home.take_counts() {
            count(&self.window, &name);
        }
        for name in self.sent_home.take_pictures() {
            // The canvas still holds the picture: a browser empties it only once this call has ended.
            let address = self.canvas.to_data_url();
            if let (Ok(address), Some(document)) = (address, self.window.document()) {
                let _ = download(&document, &format!("{name}.png"), &address);
            }
        }
        for (name, text) in self.sent_home.take_files() {
            self.save(&name, &text);
        }
    }

    fn save(&self, name: &str, text: &str) {
        let address = js_sys::encode_uri_component(text);
        if let Some(document) = self.window.document() {
            let address = format!("data:text/plain;charset=utf-8,{address}");
            let _ = download(&document, name, &address);
        }
    }

    /// Whether what the page says next is what is still on its way.
    fn mark_what_comes(&mut self, comes: bool) {
        if std::mem::replace(&mut self.says_what_comes, comes) != comes {
            // The sentence has the attribute or it is not there; neither write can fail.
            let _ = self.says.toggle_attribute_with_force("data-loading", comes);
        }
    }

    /// The line under the picture is no sooner there than the game's own screens.
    fn show_the_line(&mut self) {
        if self.has_its_line || !self.loading.is_done() {
            return;
        }
        self.has_its_line = true;
        if let Some(document) = self.window.document() {
            let line: HtmlElement = by_id(&document, "files");
            line.set_hidden(false);
        }
    }

    fn say(&mut self, sentence: Option<String>) {
        if self.said != sentence || self.picture == 1 {
            self.says.set_text_content(sentence.as_deref());
            self.said = sentence;
        }
    }
}

/// Hands the browser a file to save.
fn download(document: &Document, name: &str, address: &str) -> Result<(), JsValue> {
    let link: HtmlAnchorElement = document.create_element("a")?.unchecked_into();
    link.set_href(address);
    link.set_download(name);
    link.click();
    Ok(())
}

/// The page's counter and its function, `Err` while its script has not loaded or where the browser blocks it.
/// `index.html` loads it only on a page that may count, the release's, and never under `?debug=1`
/// (`tools/page-files.py` puts the script in), so what finds none sends nothing.
fn counter_of(window: &Window) -> Result<(JsValue, js_sys::Function), JsValue> {
    let counter = Reflect::get(window, &"goatcounter".into())?;
    let call = Reflect::get(&counter, &"count".into())?.dyn_into()?;
    Ok((counter, call))
}

/// One count for GoatCounter, with the fields of [`count_fields()`].
fn count(window: &Window, name: &str) {
    let counted = || -> Result<(), JsValue> {
        let (counter, call) = counter_of(window)?;
        let what = js_sys::Object::new();
        for (key, field) in count_fields(name) {
            let value: JsValue = match field {
                CountField::Text(text) => text.into(),
                CountField::Yes => true.into(),
            };
            Reflect::set(&what, &key.into(), &value)?;
        }
        call.call1(&counter, &what)?;
        Ok(())
    };
    let _ = counted();
}

/// A file that is gone from the server may be gone because a newer page took this one's place. The page's own script asks and
/// says so, since it does the same before there is a game.
fn look_for_a_newer_page(window: &Window) {
    let look = Reflect::get(window, &"nappyLooksForANewerPage".into());
    let look: Result<js_sys::Function, _> = look.and_then(JsCast::dyn_into);
    if let Ok(look) = look {
        // It answers by what it writes on the page.
        let _ = look.call0(window);
    }
}

/// What the browser says of the download, the screen and itself, as the page's own script writes it; empty where it cannot.
fn start_facts(window: &Window) -> String {
    let facts = Reflect::get(window, &"nappyStartFacts".into());
    let facts: Result<js_sys::Function, _> = facts.and_then(JsCast::dyn_into);
    let said = facts.and_then(|facts| facts.call0(window));
    said.ok()
        .and_then(|said| said.as_string())
        .unwrap_or_default()
}

/// The date and the time where the player is, as a file's name can hold them.
fn time_of_day() -> String {
    let now = js_sys::Date::new_0();
    format!(
        "{:04}-{:02}-{:02}T{:02}-{:02}-{:02}",
        now.get_full_year(),
        now.get_month() + 1,
        now.get_date(),
        now.get_hours(),
        now.get_minutes(),
        now.get_seconds()
    )
}

fn clock_of_the_page() -> f64 {
    web_sys::window().map_or(0.0, |window| clock(&window))
}

/// The clock since the page was opened, in milliseconds.
fn clock(window: &Window) -> f64 {
    window.performance().map_or(0.0, |clock| clock.now())
}

fn by_id<Kind: JsCast>(document: &Document, id: &str) -> Kind {
    let element = document.get_element_by_id(id);
    element.expect("the page has it").unchecked_into()
}

/// What `asks` wants to be read on the line under the picture, which is there later ([`Page::show_the_line`]).
fn fill_the_line(document: &Document, heard: &Rc<RefCell<Heard>>, asks: &Asks) {
    let words: HtmlElement = by_id(document, "first-look");
    words.set_hidden(!asks.is_a_first_look);
    for name in ["figures", "log"] {
        let link: HtmlElement = by_id(document, name);
        link.set_hidden(!asks.shows_figures);
        listen::on_click(&link, heard, name);
    }
}

fn show_the_games_link(document: &Document, heard: &Rc<RefCell<Heard>>, words: &str) {
    let link: HtmlElement = by_id(document, "game-file");
    link.set_text_content(Some(words));
    link.set_hidden(false);
    listen::on_click(&link, heard, "game file");
}

thread_local! {
    /// The build, for a fault that comes when nobody can be asked any more.
    static BUILD: RefCell<String> = const { RefCell::new(String::new()) };
    /// The name a fault is kept under, for one that comes when nobody can be asked any more.
    static FAULT_AT: RefCell<String> = const { RefCell::new(String::new()) };
    static HAS_BROKEN: Cell<bool> = const { Cell::new(false) };
    /// A picture was made: from then on there is a day to begin again.
    static HAS_BEGUN: Cell<bool> = const { Cell::new(false) };
}

/// A panic is kept and said before the page's code stops for good. What stops it without a panic, `index.html` says.
fn say_a_fault_when_one_comes() {
    std::panic::set_hook(Box::new(|broke| {
        let payload = broke.payload();
        let what = payload
            .downcast_ref::<&str>()
            .map(|text| (*text).to_owned());
        let what = what.or_else(|| payload.downcast_ref::<String>().cloned());
        let fault = Fault {
            what: what.unwrap_or_default(),
            place: broke
                .location()
                .map(ToString::to_string)
                .unwrap_or_default(),
            build: BUILD.with(|name| name.borrow().clone()),
        };
        stop_with(&fault, Stop::Panic(&fault.place));
    }));
}

/// The game is over for this visit: the first fault is kept for the next start, counted where `stop` is one that is,
/// and said.
fn stop_with(fault: &Fault, stop: Stop<'_>) {
    if HAS_BROKEN.with(|has| has.replace(true)) {
        return;
    }
    let Some(window) = web_sys::window() else {
        return;
    };
    let fault_at = FAULT_AT.with(|name| name.borrow().clone());
    let _ = Storage::new(&window).set(&fault_at, &fault.text());
    let has_begun = HAS_BEGUN.with(Cell::get);
    if let Some(name) = counted_as(stop, has_begun) {
        count(&window, &name);
    }
    let says = window
        .document()
        .and_then(|page| page.get_element_by_id("says"));
    if let Some(says) = says {
        says.set_text_content(Some(if has_begun {
            FAULT_SENTENCE
        } else {
            NO_START_SENTENCE
        }));
        // The page's own script begins anew at the next press where it reads this.
        let _ = says.set_attribute("data-over", "yes");
    }
}
