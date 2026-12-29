//! Draws the fixed lists of `scenes.json` with the painter, and times it on a long list, and draws the buttons of the
//! touch controls in the states of `controls/buttons.json`. What it draws is carried out by the card of the game's own page
//! (`shell::Card`).

mod screens;

use base::{Color, GroundRule, Json, Rect, Vec2};
use controls::{Controls, Glass as Camera, Now, Side};
use paint::card::CardWork;
use paint::{
    DrawList, Drawn, FakeLetters, HaloNow, Harbor, Layer, PictureId, PictureNow, Pictures, Shadow,
    Shape, SheetId, Shine, Turn, carets, cast, trace_halo,
};
use painter::{Glass, Painter, Table, setup};
use ports::{Pointer, ScreenInput};
use shell::{Card, Surface};
use wasm_bindgen::prelude::*;
use web_sys::{HtmlCanvasElement, ImageBitmap, WebGl2RenderingContext, WebGlContextAttributes};

#[wasm_bindgen]
pub struct Page {
    table: Table,
    card: Card,
    painter: Painter,
    work: CardWork,
    list: DrawList,
    glass: Glass,
    scenes: Json,
    buttons: Json,
}

/// Reads the table and throws it away, to be timed alone.
#[wasm_bindgen]
pub fn read_table(text: &str) -> bool {
    Table::read(text).is_ok()
}

fn fault(what: &str) -> JsValue {
    JsValue::from_str(what)
}
fn numbers(of: &Json, key: &str) -> Vec<f64> {
    let list = of.get(key).and_then(Json::as_list).unwrap_or_default();
    list.iter().filter_map(Json::as_f64).collect()
}
fn number(of: &Json, key: &str) -> f64 {
    of.get(key).and_then(Json::as_f64).unwrap_or(0.0)
}
fn is(of: &Json, key: &str) -> bool {
    of.get(key).and_then(Json::as_bool).unwrap_or(false)
}
fn rect(of: &Json, key: &str) -> Rect {
    let four = numbers(of, key);
    Rect::new(four[0], four[1], four[2], four[3])
}
fn place(of: &Json, key: &str) -> Vec2 {
    let two = numbers(of, key);
    Vec2::new(two[0], two[1])
}
fn places(of: &Json, key: &str) -> Vec<Vec2> {
    let list = of.get(key).and_then(Json::as_list).unwrap_or_default();
    let part = |place: &Json, at: usize| place.as_list().and_then(|two| two[at].as_f64());
    list.iter()
        .filter_map(|place| Some(Vec2::new(part(place, 0)?, part(place, 1)?)))
        .collect()
}
fn color(of: &Json, key: &str) -> Color {
    match numbers(of, key)[..] {
        [r, g, b] => Color::new(r, g, b),
        [r, g, b, a] => Color::with_alpha(r, g, b, a),
        _ => Color::WHITE,
    }
}

#[wasm_bindgen]
impl Page {
    #[wasm_bindgen(constructor)]
    pub fn new(
        canvas: &HtmlCanvasElement,
        table: &str,
        scenes: &str,
        buttons: &str,
    ) -> Result<Page, JsValue> {
        let how = WebGlContextAttributes::new();
        how.set_antialias(false);
        how.set_alpha(false);
        how.set_preserve_drawing_buffer(true);
        let gl = canvas
            .get_context_with_context_options("webgl2", &how)?
            .ok_or_else(|| fault("no WebGL 2"))?
            .dyn_into::<WebGl2RenderingContext>()?;
        let (width, height) = (canvas.width() as i32, canvas.height() as i32);
        let mut card = Card::new(gl, setup()).map_err(|told| fault(&told))?;
        card.wait_for_the_programs().map_err(|told| fault(&told))?;
        Ok(Self {
            table: Table::read(table).map_err(|told| fault(&told.0))?,
            card,
            painter: Painter::default(),
            work: CardWork::default(),
            list: DrawList::default(),
            glass: Glass {
                width,
                height,
                area: Rect::new(0.0, 0.0, f64::from(width), f64::from(height)),
                is_turned: false,
            },
            scenes: Json::parse(scenes).map_err(|_| fault("the scenes are no JSON"))?,
            buttons: Json::parse(buttons).map_err(|_| fault("the states are no JSON"))?,
        })
    }

    /// The name of a sheet by its number, nothing past the last.
    pub fn sheet(&self, number: u16) -> Option<String> {
        self.table.sheet(SheetId(number)).map(str::to_owned)
    }
    pub fn add_sheet(&mut self, number: u16, picture: &ImageBitmap) -> Result<(), JsValue> {
        self.card.take(SheetId(number), picture.clone());
        let taken = self.card.hand_over(None).into_iter();
        taken
            .map(|(_, whole)| whole.map(drop))
            .collect::<Result<(), String>>()
            .map_err(|told| fault(&told))
    }
    pub fn add_noise(&mut self, picture: &ImageBitmap) -> Result<(), JsValue> {
        let taken = self.card.take_noise(picture);
        taken.map(drop).map_err(|told| fault(&told))
    }

    /// Draws one scene and says how many quads and calls it took; nothing past the last.
    pub fn draw(&mut self, number: usize) -> Option<String> {
        let scenes = self.scenes.clone();
        let scene = scenes.as_list()?.get(number)?;
        let foot = scene
            .get("items")?
            .as_list()?
            .iter()
            .find(|item| item.get("foot").and_then(Json::as_f64).is_some())
            .map(|item| Harbor {
                foot: self::number(item, "foot"),
            });
        self.painter.enter(foot);
        let last = (self::number(scene, "seconds") * 60.0) as u32;
        for tick in 0..=last {
            self.list.begin(PictureNow {
                view: rect(scene, "view"),
                seconds: f64::from(tick) / 60.0,
                light: color(scene, "light"),
                ..PictureNow::default()
            });
            for item in scene.get("items")?.as_list()? {
                add(item, &self.table, &mut self.list);
            }
            self.show();
        }
        let (quads, calls) = (self.work.count(), self.work.calls.len());
        Some(format!("{quads} quads in {calls} calls"))
    }

    /// Draws the buttons in one state and says how many quads and calls it took; nothing past the last.
    pub fn buttons(&mut self, number: usize) -> Option<String> {
        let state = self.buttons.as_list()?.get(number)?.clone();
        let mut controls = Controls::new(true, &self.table);
        let mode = match state.get("mode").and_then(Json::as_i64) {
            Some(0) => rows::controls_mode::Mode::Joystick,
            _ => rows::controls_mode::Mode::Tap,
        };
        let side = match state.get("side").and_then(Json::as_i64) {
            Some(1) => Side::Right,
            _ => Side::Left,
        };
        controls.set_mode(mode, side);
        controls.match_the_pause(false);
        // She stands in the middle of the screen, seen at twice the ground's size, as in `controls/draw.gd`.
        let her = Vec2::ZERO;
        let now = Now {
            is_stopped: false,
            milliseconds: 1000.0,
            picture: 1,
            her: Some(her),
            glass: Camera::of_a_camera(her, 2.0, false),
        };
        let ground = GroundRule::shipped();
        for finger in state.get("fingers").and_then(Json::as_list)? {
            let finger = finger.as_list()?;
            let who = Pointer::Finger(i32::try_from(finger.first()?.as_i64()?).ok()?);
            let at = finger.get(1)?.as_list()?;
            let at = Vec2::new(at.first()?.as_f64()?, at.get(1)?.as_f64()?);
            controls.take(ScreenInput::Down(who, at), true, &now, &ground);
        }
        self.painter.enter(None);
        self.list.begin(PictureNow {
            view: Rect::new(0.0, 0.0, 1280.0, 720.0),
            ..PictureNow::default()
        });
        controls.draw(None, &ground, 1.0, &mut self.list);
        self.list.sort();
        self.show();
        let (quads, calls) = (self.work.count(), self.work.calls.len());
        Some(format!("{quads} quads in {calls} calls"))
    }

    fn show(&mut self) {
        let letters = FakeLetters(SheetId(0));
        self.painter.paint(
            &self.list,
            &self.glass,
            &self.table,
            &letters,
            &mut self.work,
        );
        self.card.carry_out(&self.work);
    }

    /// Puts `count` pictures of `sheets` sheets on a list, one after another, for [`Page::paint_only`] and [`Page::again`].
    pub fn long_list(&mut self, count: usize, sheets: u16) -> String {
        self.painter.enter(None);
        let mut by_sheet: Vec<Vec<PictureId>> = vec![Vec::new(); usize::from(sheets)];
        for line in 0.. {
            if by_sheet.iter().all(|of| of.len() >= 40) || line >= 17_000 {
                break;
            }
            let region = self.table.region(PictureId(line));
            if let Some(of) = by_sheet.get_mut(usize::from(region.sheet.0))
                && region.size.y() < 120.0
                && !region.is_by_number
            {
                of.push(PictureId(line));
            }
        }
        by_sheet.retain(|of| !of.is_empty());
        self.list.begin(PictureNow {
            view: Rect::new(0.0, 0.0, 640.0, 360.0),
            ..PictureNow::default()
        });
        for line in 0..count {
            let of = &by_sheet[line % by_sheet.len()];
            let feet = Vec2::new((line * 97 % 640) as f64, (line * 360 / count) as f64);
            self.list.stand(of[line % of.len()], feet, &self.table);
        }
        self.list.sort();
        self.show();
        let (quads, calls) = (self.work.count(), self.work.calls.len());
        format!(
            "{quads} quads of {} sheets in {calls} calls",
            by_sheet.len()
        )
    }
    /// Fills the card's work anew, `times` over.
    pub fn paint_only(&mut self, times: usize) {
        let letters = FakeLetters(SheetId(0));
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
    pub fn again(&mut self, times: usize) {
        for _ in 0..times {
            self.show();
        }
    }
}

fn picture(item: &Json, table: &Table) -> Shape {
    let picture = table
        .find(item.get("p").and_then(Json::as_str).unwrap_or_default())
        .expect("a picture of the table");
    let size = table.region(picture).size;
    let on = if item.get("foot").is_some() {
        Rect::standing_on(place(item, "foot"), size)
    } else {
        rect(item, "on")
    };
    let turn = Turn {
        angle: number(item, "angle"),
        is_mirrored: is(item, "mirror"),
    };
    Shape::Picture { picture, on, turn }
}

fn add(item: &Json, table: &Table, list: &mut DrawList) {
    let named = || {
        let name = item.get("p").and_then(Json::as_str).unwrap_or_default();
        table.find(name).expect("a picture of the table")
    };
    let mut shine = match item.get("shine").and_then(Json::as_str) {
        Some("own") => Shine::InItsOwnColor,
        Some("light") => Shine::Light,
        Some("doorway") => Shine::Doorway(rect(item, "opening")),
        _ => Shine::Plain,
    };
    let what = match item.get("do").and_then(Json::as_str).unwrap_or_default() {
        "picture" => picture(item, table),
        "number" => {
            let colors = item
                .get("colors")
                .and_then(Json::as_str)
                .unwrap_or_default();
            let row = table.region(table.find(colors).expect("the colors")).rect;
            shine = Shine::ByNumber(row.position.y() as u16);
            picture(item, table)
        }
        "part" => Shape::Part {
            picture: named(),
            part: rect(item, "part"),
            on: rect(item, "on"),
        },
        "tiled" => Shape::Tiled {
            picture: named(),
            on: rect(item, "on"),
            anchor: place(item, "anchor"),
        },
        "faded" => Shape::Faded {
            picture: named(),
            whole: rect(item, "whole"),
            corners: places(item, "points")
                .into_iter()
                .zip(item.get("shares").and_then(Json::as_list).unwrap_or_default())
                .map(|(at, share)| (at, share.as_f64().unwrap_or_default() as f32))
                .collect(),
        },
        "oval" => {
            cast(&[Shadow::Oval(rect(item, "on"))], Vec2::ZERO, table, list);
            return;
        }
        "fill" => Shape::Filled(rect(item, "on")),
        "outline" => Shape::Outline(places(item, "points")),
        "line" => Shape::Line(places(item, "points"), number(item, "width")),
        "slant" => Shape::Slanted {
            picture: named(),
            part: rect(item, "part"),
            at: place(item, "at"),
            right: place(item, "right"),
            down: place(item, "down"),
        },
        "caret" => {
            let (at, width) = (place(item, "at"), number(item, "width"));
            let (hollow, double) = (is(item, "hollow"), is(item, "double"));
            carets(at, width, color(item, "color"), hollow, double, 0.0, list);
            return;
        }
        "halo" => {
            // The things themselves come later on the list, so they are taken off again.
            let mut alone = DrawList::default();
            for one in item.get("of").and_then(Json::as_list).unwrap_or_default() {
                add(one, table, &mut alone);
            }
            let to = alone.drawn().len();
            let glow = HaloNow {
                color: color(item, "color"),
                strength: number(item, "strength"),
            };
            // The rim is laid under what it traces, so it is the first of the list afterwards.
            trace_halo(glow, 0, 0, &mut alone);
            for drawn in &alone.drawn()[..alone.drawn().len() - to] {
                list.add(drawn.clone());
            }
            return;
        }
        "water" => {
            let harbor = Harbor {
                foot: number(item, "foot"),
            };
            for column in 0..number(item, "columns") as u32 {
                let left = number(item, "from") + f64::from(column) * 32.0;
                harbor.lay_on_the_wall(Rect::new(left, harbor.foot - 32.0, 32.0, 32.0), list);
                for row in 0..number(item, "rows") as u32 {
                    let tile = Rect::new(left, harbor.foot + f64::from(row) * 32.0, 32.0, 32.0);
                    harbor.lay_water(tile, list);
                }
            }
            return;
        }
        "drain" => {
            shine = Shine::LossDrain {
                drained: number(item, "drained"),
                rim: number(item, "rim"),
                clear: number(item, "clear"),
            };
            Shape::Filled(Rect::default())
        }
        other => panic!("nothing is drawn by the word {other}"),
    };
    let layer = if is(item, "screen") {
        Layer::Screen
    } else {
        Layer::Entities
    };
    let tint = if item.get("tint").is_some() {
        color(item, "tint")
    } else {
        Color::WHITE
    };
    let drawn = Drawn::new(layer, 0.0, what).tinted(tint).shining(shine);
    list.add(if is(item, "smooth") {
        drawn.smooth()
    } else {
        drawn
    });
}
