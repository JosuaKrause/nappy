//! The screens in the states a person looks at, with the page's own letters: `draw.mjs --screens`.

use crate::{Page, add};
use base::{CitySizes, Color, GroundRule, Json, Rect, StreetLattice, Vec2};
use facts::RunState;
use paint::{DrawList, Drawn, Layer, PictureNow, Shape, SheetId};
use painter::Glass;
use ports::{BabyNow, Badge, FakeEvents, HerNow, ScreenFit, SeenGround, Summary, WarningId};
use rows::event_catalogue::EventCatalogue;
use rows::texts;
use screens::{
    Camera, DangerEdge, Hud, HudNow, HudSetup, Paper, Pause, SummaryScreen, Title, TitleOpens,
};
use shell::Surface;
use std::rc::Rc;
use text_and_menus::LetterSheet;
use wasm_bindgen::prelude::*;

const NAMES: [&str; 7] = [
    "title",
    "meters",
    "fade-6",
    "fade-3",
    "pause",
    "loss",
    "won",
    "long-text",
    "sizes",
];

/// The street that is behind what lies over play: its gray, and a thing with the rim of what costs her.
const STREET: &str = r#"{"do":"halo","color":[0.812,0.259,0.208],"strength":1,"of":[{"do":"picture","p":"ui/pause","foot":[300.0,130.0]}]}"#;

#[wasm_bindgen]
impl Page {
    /// Draws one screen as this window shows it; answers with its name and what it took, nothing past the last.
    pub fn screen(&mut self, number: usize, has_touch: bool) -> Option<String> {
        let name = *NAMES.get(number)?;
        let window = Vec2::new(f64::from(self.glass.width), f64::from(self.glass.height));
        let fit = ScreenFit::of(window, has_touch);
        self.glass = Glass {
            area: fit.on_the_window(),
            is_turned: fit.is_turned,
            ..self.glass
        };
        let count = (0..)
            .take_while(|line| self.table.sheet(SheetId(*line)).is_some())
            .count();
        let letters = LetterSheet::new(SheetId(count as u16));
        self.painter.enter(None);
        self.list.begin(PictureNow {
            view: Rect::new(0.0, 0.0, 640.0, 360.0),
            ..PictureNow::default()
        });
        let street = Shape::Filled(Rect::new(0.0, 0.0, 640.0, 360.0));
        self.list
            .add(Drawn::new(Layer::Ground, 0.0, street).tinted(Color::new(0.44, 0.45, 0.44)));
        let paper = Paper {
            pictures: &self.table,
            letters: &letters,
        };
        match name {
            "title" => {
                let mut title = Title::new(false);
                title.open(TitleOpens {
                    new_game: true,
                    ..TitleOpens::default()
                });
                title.draw(&paper, &mut self.list);
            }
            "meters" => {
                let halo = Json::parse(STREET).ok()?;
                add(&halo, &self.table, &mut self.list);
                meters(fit, &paper, &mut self.list);
            }
            "fade-6" => fading(0.6, fit, &paper, &mut self.list),
            "fade-3" => fading(0.3, fit, &paper, &mut self.list),
            "pause" => {
                let mut pause = Pause::new(false);
                let standing = texts::PAUSE_STANDING
                    .replacen("%s", "Day 1 of 14", 1)
                    .replacen("%s", "Nerves left: ***", 1);
                pause.open(standing, false, !has_touch);
                pause.draw(&paper, &mut self.list);
            }
            "sizes" => sizes(&mut self.list),
            _ => {
                let mut screen = SummaryScreen::default();
                screen.show(summary(name), 1);
                screen.draw(&paper, &mut self.list);
            }
        }
        self.list.sort();
        for _ in 0..2 {
            self.painter.paint(
                &self.list,
                &self.glass,
                &self.table,
                &letters,
                &mut self.work,
            );
        }
        self.card.carry_out(&self.work);
        let (quads, calls) = (self.work.count(), self.work.calls.len());
        Some(format!("{name}: {quads} quads in {calls} calls"))
    }

    /// Fills the card's work for the screen drawn last, `times` over: what a picture full of text costs the painter.
    pub fn paint_the_screen(&mut self, times: usize) {
        let letters = LetterSheet::new(SheetId(0));
        for _ in 0..times {
            self.painter.paint(
                &self.list,
                &self.glass,
                &self.table,
                &letters,
                &mut self.work,
            );
        }
    }
}

fn meters(fit: ScreenFit, paper: &Paper, list: &mut DrawList) {
    let mut run = RunState::new();
    run.header_mut().set_day(9);
    let mut baby = BabyNow::awake();
    baby.excitement = 62.0;
    let her = HerNow::standing(Vec2::new(320.0, 180.0), Vec2::new(1.0, 0.0));
    let ground = GroundRule::shipped();
    let camera = Camera {
        middle: Vec2::new(320.0, 180.0),
        zoom: 2.0,
    };
    let now = HudNow {
        run: &run,
        baby: Some(&baby),
        her: Some(&her),
        ground: &ground,
        is_stopped: false,
        time_left: 95.0,
        time_total: 210.0,
        home: None,
        task: None,
        camera,
    };
    let mut hud = Hud::new(HudSetup::default());
    hud.say_once(texts::THOUGHT_PARK);
    hud.step(0.5, &now);
    hud.draw(&now, fit, paper, list);
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let row = rows.by_id("fire_truck").expect("a row that is warned of");
    let badge = Badge {
        id: WarningId(1),
        row,
        logged_name: String::new(),
        points_at: Vec2::new(900.0, 200.0),
        seconds_left: 3.0,
        shown_for: 0.5,
    };
    let view = SeenGround::around(her.place);
    let mut edge = DangerEdge::default();
    edge.measure(0.1, her.place, &FakeEvents::default(), &[badge], &view);
    edge.draw(camera, fit, paper, list);
}

/// The pause's lesson with this much of its last second left, under the clock.
fn fading(left: f64, fit: ScreenFit, paper: &Paper, list: &mut DrawList) {
    let mut run = RunState::new();
    run.header_mut().set_day(9);
    let baby = BabyNow::awake();
    let her = HerNow::standing(Vec2::new(320.0, 180.0), Vec2::new(1.0, 0.0));
    let ground = GroundRule::shipped();
    let now = HudNow {
        run: &run,
        baby: Some(&baby),
        her: Some(&her),
        ground: &ground,
        is_stopped: false,
        time_left: 95.0,
        time_total: 210.0,
        home: None,
        task: None,
        camera: Camera {
            middle: Vec2::new(320.0, 180.0),
            zoom: 2.0,
        },
    };
    let mut hud = Hud::new(HudSetup::default());
    hud.say_once(&texts::PAUSE_LESSON.replacen("%s", texts::PAUSE_TOKEN, 1));
    // A line said stays seven seconds.
    hud.step(7.0 - left, &now);
    hud.draw(&now, fit, paper, list);
}

/// A summary with the texts of that end; the long one has the longest brief of the game under it.
fn summary(name: &str) -> Summary {
    let brief = |day: i64| {
        texts::DAY_BRIEF
            .iter()
            .find(|(of, _)| *of == day)
            .map_or("", |(_, text)| *text)
            .to_owned()
    };
    let longest = texts::DAY_BRIEF
        .iter()
        .max_by_key(|(_, text)| text.len())
        .map_or("", |(_, text)| *text);
    let is_loss = name == "loss";
    Summary {
        heading: if is_loss { "Day lost" } else { "Day 1" }.to_owned(),
        title: if is_loss {
            "She started crying after 0:10. There is no settling now."
        } else {
            "She slept all the way home."
        }
        .to_owned(),
        is_the_title_a_sentence: true,
        note: "Nerves left: **".to_owned(),
        body_prose: if name == "long-text" {
            longest.to_owned()
        } else {
            String::new()
        },
        body: if name == "long-text" {
            "\nTime left: 1:35"
        } else {
            "Time left: 1:35"
        }
        .to_owned(),
        brief: if name == "long-text" {
            longest.to_owned()
        } else {
            brief(2)
        },
        offers_to_continue: true,
        tells_of_a_loss: is_loss,
    }
}

/// A line at every size a screen writes in, with and without its outline.
fn sizes(list: &mut DrawList) {
    let mut down = 0.0;
    for (size, outline) in [
        (12.0, 0.0),
        (12.0, 1.25),
        (13.0, 0.0),
        (15.0, 0.0),
        (18.0, 0.0),
        (22.0, 1.25),
        (26.0, 2.0),
        (38.0, 3.0),
        (64.0, 2.0),
        (88.0, 2.5),
    ] {
        down += size * 1.3 + 6.0;
        let what = Shape::Text {
            words: "Walk until she sleeps, then bring her home. 0:47 · 100%".to_owned(),
            at: Vec2::new(20.0, down),
            size,
            outline: (outline > 0.0).then_some((outline, Color::BLACK)),
        };
        list.add(Drawn::new(Layer::Screen, 0.0, what).tinted(Color::new(0.96, 0.93, 0.85)));
    }
}
