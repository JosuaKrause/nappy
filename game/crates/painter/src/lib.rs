//! The list of what is drawn, turned into few calls to WebGL 2, and the shaders.
//!
//! [`Painter::paint`] goes through a sorted [`DrawList`] once and fills a [`CardWork`], which the shell carries out. **It
//! decides nothing but how few calls that takes**: what is told apart by a program in the old game (a coat by number, a
//! halo, light that is added, a glass that shines by itself) is a number of each quad here, so a call ends only where a
//! seventeenth picture has to be read, or the colors under it are drained. Nothing is made for a picture that is drawn: every
//! buffer is filled anew and keeps its room.

mod glass;
mod lines;
mod pen;
mod table;
mod water;

use base::{Color, Rect, Vec2, angles, floats, polygons};
use glass::Onto;
use paint::card::{CardCall, CardProgram, CardSetup, CardTarget, CardTexture, CardWork, READS};
use paint::{
    DrawList, Drawn, Harbor, HarborPicture, Layer, Letters, PictureId, Pictures, Region, Shape,
    Shine, Turn,
};
use pen::{CUT, LIGHT, Pen, Quad, TRIANGLE, Way, part_of, sharp};
use water::Water;

pub use glass::Glass;
pub use table::{Table, TableFault};

/// The programs, by their lines in [`setup`]. Of the pictures' there are four: for up to four sheets and for more, and each
/// once more for what is read smooth (`Pen::program`).
const PICTURES: usize = 0;
const DRAIN: usize = 4;
const FIELD: usize = 5;
const WALL: usize = 6;
const FOAM: usize = 7;
const PICTURE: usize = 8;
const STONE: usize = 9;
const MARK: usize = 10;
/// A picture that fades from corner to corner, its own program since the colors of its quads are read otherwise.
const FADED: usize = 11;

/// What the shell makes before the first picture, and again after the drawing surface was lost
/// ([`Painter::lost_the_surface`]).
pub fn setup() -> CardSetup {
    let common = include_str!("shaders/water_common.glsl");
    let program = |name, fragment: String| CardProgram {
        name,
        vertex: include_str!("shaders/quad.vert").to_owned(),
        fragment,
    };
    let pictures = |words: &str| {
        format!(
            "#version 300 es\n{words}{}",
            include_str!("shaders/pictures.frag")
        )
    };
    CardSetup {
        programs: vec![
            program("pictures of few sheets", pictures("")),
            program("pictures", pictures("#define MANY\n")),
            program("few sheets, some smooth", pictures("#define MIXED\n")),
            program("some smooth", pictures("#define MANY\n#define MIXED\n")),
            program("drain", include_str!("shaders/drain.frag").to_owned()),
            program(
                "field",
                common.to_owned() + include_str!("shaders/water_field.frag"),
            ),
            program(
                "wall",
                common.to_owned() + include_str!("shaders/water_wall.frag"),
            ),
            program(
                "foam",
                common.to_owned() + include_str!("shaders/water_foam.frag"),
            ),
            program(
                "picture",
                common.to_owned() + include_str!("shaders/water_picture.frag"),
            ),
            program(
                "stone",
                common.to_owned() + include_str!("shaders/water_stone.frag"),
            ),
            program(
                "mark",
                common.to_owned() + include_str!("shaders/water_mark.frag"),
            ),
            CardProgram {
                name: "faded",
                vertex: include_str!("shaders/faded.vert").to_owned(),
                fragment: include_str!("shaders/faded.frag").to_owned(),
            },
        ],
        kept: water::KEPT.to_vec(),
        noise: "assets/shaders/harbor_noise.png",
    }
}

/// Turns lists into what the card is told, and remembers what of the harbor lies on its pictures.
#[derive(Clone, Debug, Default)]
pub struct Painter {
    /// Where the city's harbor is, `None` in the escape's building.
    harbor: Option<Harbor>,
    water: Water,
    cut: lines::Cut,
}

/// What one list is drawn with.
struct Page<'a> {
    pictures: &'a dyn Pictures,
    letters: &'a dyn Letters,
    pen: Pen,
    onto: Onto,
    light: Color,
    work: &'a mut CardWork,
}

impl Painter {
    /// A city begins, or the escape's building, which has no harbor.
    pub fn enter(&mut self, harbor: Option<Harbor>) {
        self.harbor = harbor;
        self.water = Water::default();
    }

    /// The browser took the drawing surface away and the shell made everything again: the kept pictures are empty.
    pub fn lost_the_surface(&mut self) {
        self.water = Water::default();
    }

    /// Fills `work` with what is on `list`, which is sorted.
    pub fn paint(
        &mut self,
        list: &DrawList,
        glass: &Glass,
        pictures: &dyn Pictures,
        letters: &dyn Letters,
        work: &mut CardWork,
    ) {
        work.clear();
        let (at, size) = (glass.area.position, glass.area.size);
        work.area = [at.x, at.y, size.x, size.y].map(|px| px.round() as i32);
        let now = list.now();
        self.show_the_water(list, work);
        let world = Onto::of(glass, now.view);
        let screen = Onto::screen(glass);
        let mut page = Page {
            pictures,
            letters,
            pen: Pen::after(work),
            onto: world,
            light: Color::WHITE,
            work,
        };
        page.floor(glass);
        for drawn in list.drawn() {
            let is_screen = drawn.layer == Layer::Screen;
            page.onto = if is_screen { screen } else { world };
            let shines = matches!(drawn.shine, Shine::InItsOwnColor | Shine::Light);
            page.light = if is_screen || shines {
                Color::WHITE
            } else {
                now.light
            };
            self.draw(drawn, glass, &mut page);
        }
        page.pen.end(page.work);
    }

    /// The water is worked out while a piece of it is on the list, and at no other time.
    fn show_the_water(&mut self, list: &DrawList, work: &mut CardWork) {
        let is_on_it = |drawn: &Drawn| matches!(drawn.what, Shape::Harbor { .. });
        match self.harbor {
            Some(harbor) if list.drawn().iter().any(is_on_it) => {
                self.water
                    .show(harbor, list.now().view, list.now().seconds, work);
            }
            Some(_) | None => self.water.leave(),
        }
    }

    fn draw(&mut self, drawn: &Drawn, glass: &Glass, page: &mut Page) {
        let tint = drawn.tint * page.light;
        if let Shine::LossDrain {
            drained,
            rim,
            clear,
        } = drawn.shine
        {
            page.drain(glass, [drained, rim, clear, 0.0]);
            return;
        }
        let flat = |page: &mut Page, corners: [Vec2; 3]| page.triangle(corners, tint);
        match &drawn.what {
            Shape::Picture { picture, on, turn } => {
                let whole = Rect::at(Vec2::ZERO, page.pictures.region(*picture).size);
                let ink = ink(drawn, *picture, tint, page.pictures);
                page.piece(ink, whole, *on, *turn, drawn.shine);
            }
            Shape::Part { picture, part, on } => {
                let ink = ink(drawn, *picture, tint, page.pictures);
                page.piece(ink, *part, *on, Turn::default(), drawn.shine);
            }
            Shape::Tiled {
                picture,
                on,
                anchor,
            } => {
                let ink = ink(drawn, *picture, tint, page.pictures);
                page.tiles(ink, *on, *anchor, drawn.shine);
            }
            Shape::Slanted {
                picture,
                part,
                at,
                right,
                down,
            } => {
                let ink = ink(drawn, *picture, tint, page.pictures);
                page.slanted(ink, *part, [*at, *right, *down]);
            }
            Shape::Faded {
                picture,
                whole,
                corners,
            } => page.faded(*picture, *whole, corners, tint, drawn.shine),
            Shape::Filled(on) => {
                page.pen.lay(
                    &Quad {
                        corners: page.corners(on.position, on.size),
                        tint,
                        ..FLAT
                    },
                    None,
                    page.work,
                );
            }
            Shape::Outline(outline) => self.cut.triangles(outline, |corners| flat(page, corners)),
            Shape::Line(points, width) => {
                lines::line(points, *width, |corners| flat(page, corners));
            }
            Shape::Harbor {
                picture,
                part,
                on,
                is_upside_down,
            } => page.harbor(*picture, *part, *on, *is_upside_down, tint),
            Shape::Text {
                words,
                at,
                size,
                outline,
            } => page.text(words, *at, *size, *outline, drawn.tint),
        }
    }
}

/// What the px of a picture on this line are made of.
fn ink(drawn: &Drawn, picture: PictureId, tint: Color, pictures: &dyn Pictures) -> Ink {
    let plain = if drawn.is_smooth {
        Way::Smooth
    } else {
        Way::ByThePx
    };
    let (way, also, row) = match drawn.shine {
        Shine::ByNumber(row) => (Way::ByNumber, 0, row),
        Shine::Halo(_) if drawn.is_smooth => (Way::SmoothOutline, 0, 0),
        Shine::Halo(_) => (Way::Outline, 0, 0),
        Shine::Light => (plain, LIGHT, 0),
        Shine::Plain | Shine::InItsOwnColor | Shine::Doorway(_) | Shine::LossDrain { .. } => {
            (plain, 0, 0)
        }
    };
    Ink {
        region: pictures.region(picture),
        tint,
        way,
        also,
        row,
    }
}

/// A picture as it is about to be laid.
#[derive(Clone, Copy)]
struct Ink {
    region: Region,
    tint: Color,
    way: Way,
    also: u8,
    row: u16,
}

impl Ink {
    /// A coat of numbers has no rim: its outline is not in the numbers, and the old game draws none.
    fn draws_nothing(&self) -> bool {
        matches!(self.way, Way::Outline | Way::SmoothOutline) && self.region.is_by_number
    }

    fn quad(&self, corners: [[f32; 2]; 3], part: [f32; 4]) -> Quad {
        Quad {
            corners,
            part,
            tint: self.tint,
            way: self.way,
            also: self.also,
            row: self.row,
        }
    }
}

/// The color of where nothing is drawn: `default_clear_color` of `project.godot`.
const NOTHING: Color = Color::new(0.09, 0.09, 0.11);

const FLAT: Quad = Quad {
    corners: [[0.0; 2]; 3],
    part: [0.0; 4],
    tint: Color::WHITE,
    way: Way::Flat,
    also: 0,
    row: 0,
};

impl Page<'_> {
    fn corners(&self, at: Vec2, size: Vec2) -> [[f32; 2]; 3] {
        let end = at + size;
        [
            self.onto.place(at),
            self.onto.place(Vec2::new(end.x(), at.y())),
            self.onto.place(Vec2::new(at.x(), end.y())),
        ]
    }

    /// What is seen where nothing is drawn; round the game's part of the canvas it stays black, since every call is cut to
    /// that part ([`CardWork::area`]).
    fn floor(&mut self, glass: &Glass) {
        let (at, size) = (glass.area.position, glass.area.size);
        let quad = Quad {
            corners: pen::straight(at.x(), at.y(), size.x(), size.y()),
            tint: NOTHING,
            ..FLAT
        };
        self.pen.lay(&quad, None, self.work);
    }

    fn triangle(&mut self, corners: [Vec2; 3], tint: Color) {
        let quad = Quad {
            corners: corners.map(|corner| self.onto.place(corner)),
            tint,
            also: TRIANGLE,
            ..FLAT
        };
        self.pen.lay(&quad, None, self.work);
    }

    /// Lays `part` of a picture into `on`. In a doorway only what lies before the opening, and what is out of the house,
    /// south of the wall's foot, where nothing hides it.
    fn piece(&mut self, ink: Ink, part: Rect, on: Rect, turn: Turn, shine: Shine) {
        if ink.draws_nothing() {
            return;
        }
        let Some((from, laid)) = ink.region.cut(part, on) else {
            return;
        };
        let laid = if turn.is_mirrored {
            // About the middle of the whole picture and not of what the sheet has of it.
            let left = on.position.x() + on.end().x() - laid.end().x();
            Rect::at(Vec2::new(left, laid.position.y()), laid.size)
        } else {
            laid
        };
        let sheet = Some(CardTexture::Sheet(ink.region.sheet));
        if let Shine::Doorway(opening) = shine {
            let foot = opening.end().y();
            let below = Rect::new(
                laid.position.x(),
                foot,
                laid.size.x(),
                laid.end().y() - foot,
            );
            for seen in [opening, below] {
                let seen = seen.intersection(laid);
                if seen.has_area() {
                    let quad = Quad {
                        also: ink.also | CUT,
                        ..ink.quad(
                            self.corners(seen.position, seen.size),
                            part_under(seen, laid, from, turn.is_mirrored),
                        )
                    };
                    self.pen.lay(&quad, sheet, self.work);
                }
            }
            return;
        }
        let corners = if turn.angle == 0.0 {
            self.corners(laid.position, laid.size)
        } else {
            let middle = on.center();
            let turned = |corner: Vec2| {
                self.onto
                    .place(middle + turned_by(corner - middle, turn.angle))
            };
            let end = laid.end();
            [
                turned(laid.position),
                turned(Vec2::new(end.x(), laid.position.y())),
                turned(Vec2::new(laid.position.x(), end.y())),
            ]
        };
        let quad = ink.quad(corners, part_under(laid, laid, from, turn.is_mirrored));
        self.pen.lay(&quad, sheet, self.work);
    }

    /// Lays a picture again and again. Cut as `paint::cut::parts` cuts, with no list made of it.
    fn tiles(&mut self, ink: Ink, on: Rect, anchor: Vec2, shine: Shine) {
        let size = ink.region.size;
        let next = |at: f64, anchor: f64, period: f64, end: f64| {
            let line = anchor + (((at - anchor) / period).floor() + 1.0) * period;
            floats::minf(line, end)
        };
        let end = on.end();
        let mut top = on.position.y();
        while top < end.y() {
            let foot = next(top, anchor.y(), size.y(), end.y());
            let mut left = on.position.x();
            while left < end.x() {
                let right = next(left, anchor.x(), size.x(), end.x());
                let piece = Rect::new(left, top, right - left, foot - top);
                let from = paint::cut::offset_of(piece.position, size, anchor);
                self.piece(
                    ink,
                    Rect::at(from, piece.size),
                    piece,
                    Turn::default(),
                    shine,
                );
                if right <= left {
                    break;
                }
                left = right;
            }
            if foot <= top {
                break;
            }
            top = foot;
        }
    }

    fn slanted(&mut self, ink: Ink, part: Rect, [at, right, down]: [Vec2; 3]) {
        if ink.draws_nothing() {
            return;
        }
        // Of the whole laid on a square of one, what the sheet has.
        let square = Rect::at(Vec2::ZERO, Vec2::ONE);
        let Some((from, laid)) = ink.region.cut(part, square) else {
            return;
        };
        let place = |share: Vec2| self.onto.place(at + right * share.x() + down * share.y());
        let end = laid.end();
        let corners = [
            place(laid.position),
            place(Vec2::new(end.x(), laid.position.y())),
            place(Vec2::new(laid.position.x(), end.y())),
        ];
        let sheet = Some(CardTexture::Sheet(ink.region.sheet));
        self.pen
            .lay(&ink.quad(corners, part_of(from)), sheet, self.work);
    }

    /// The triangles of the outline, each corner with the px of the sheet that lies there and its share of the picture's
    /// strength. The px are clamped to half a px inside the picture, so that a cut at its own edge does not read what is
    /// past it, as the old game's drawer does. A run of them off one sheet is one call.
    fn faded(
        &mut self,
        picture: PictureId,
        whole: Rect,
        corners: &[(Vec2, f32)],
        tint: Color,
        shine: Shine,
    ) {
        let region = self.pictures.region(picture);
        let outline: Vec<Vec2> = corners.iter().map(|&(at, _)| at).collect();
        // The px of the picture to the px of the world, and the part of the picture the sheet holds.
        let texels = Vec2::new(
            region.size.x() / whole.size.x(),
            region.size.y() / whole.size.y(),
        );
        let held = Rect::at(region.at, region.rect.size);
        let (least, most) = (
            held.position + Vec2::new(0.5, 0.5),
            held.end() - Vec2::new(0.5, 0.5),
        );
        let on_the_sheet = |place: Vec2| {
            let at = (place - whole.position) * texels;
            let at = Vec2::new(
                floats::clampf(at.x(), least.x(), most.x()),
                floats::clampf(at.y(), least.y(), most.y()),
            );
            region.rect.position + (at - region.at)
        };
        let is_rim = matches!(shine, Shine::Halo(_));
        self.pen.end(self.work);
        let first = self.work.count();
        for triangle in polygons::triangulate(&outline) {
            let place = triangle.map(|corner| self.onto.place(outline[corner]));
            let [one, two, three] = triangle.map(|corner| on_the_sheet(outline[corner]));
            let share = triangle.map(|corner| corners[corner].1 * tint.a);
            let quad = Quad {
                corners: place,
                part: [one.x, one.y, two.x, two.y],
                tint: Color {
                    r: three.x,
                    g: three.y,
                    b: share[0],
                    a: share[1],
                },
                way: if is_rim { Way::Outline } else { Way::ByThePx },
                also: 0,
                // The third share in 65535ths, the two bytes the others do not need.
                row: (floats::clampf(f64::from(share[2]), 0.0, 1.0) * 65535.0).round() as u16,
            };
            pen::write(&quad, 0, self.work);
        }
        self.end_a_faded_run(first, CardTexture::Sheet(region.sheet), tint);
        self.pen = Pen::after(self.work);
    }

    /// Puts the quads written from `first` on into a call of the faded program: the last one, where it is of the same
    /// sheet and light and ends here.
    fn end_a_faded_run(&mut self, first: usize, sheet: CardTexture, tint: Color) {
        let to = self.work.count();
        if to == first {
            return;
        }
        let light = [tint.r, tint.g, tint.b, 1.0];
        let mut reads = [None; READS];
        reads[0] = Some(sheet);
        let goes_on = self.work.calls.last().is_some_and(|call| {
            call.program == FADED
                && call.reads == reads
                && call.quads.end == first
                && self.work.numbers.get(call.numbers.start) == Some(&light)
        });
        if goes_on {
            if let Some(call) = self.work.calls.last_mut() {
                call.quads.end = to;
            }
            return;
        }
        let numbers = self.work.numbers.len();
        self.work.numbers.push(light);
        self.work.calls.push(CardCall {
            program: FADED,
            on: CardTarget::Glass,
            is_laid_over: true,
            quads: first..to,
            numbers: numbers..numbers + 1,
            reads,
        });
    }

    fn harbor(&mut self, picture: HarborPicture, part: Rect, on: Rect, turned: bool, tint: Color) {
        let down = match picture {
            HarborPicture::Water => 0.0,
            HarborPicture::WetStone => water::STONE_ROW,
        };
        let [x, y, wide, high] = part_of(Rect::at(part.position + Vec2::new(0.0, down), part.size));
        // What lies on the wall ends there; the water runs on into the tile beside it.
        let is_on_the_wall = part.end().y() <= Harbor::UP;
        let quad = Quad {
            corners: self.corners(on.position, on.size),
            part: if turned {
                [x, y + high, wide, -high]
            } else {
                [x, y, wide, high]
            },
            tint,
            way: Way::Water,
            also: if is_on_the_wall { 0 } else { CUT },
            row: 0,
        };
        let kept = CardTexture::Kept(water::PICTURE);
        self.pen.lay(&quad, Some(kept), self.work);
    }

    /// Lays the outline of every letter and then the letters, so that none lies under the outline of the next.
    fn text(
        &mut self,
        words: &str,
        at: Vec2,
        size: f64,
        outline: Option<(f64, Color)>,
        tint: Color,
    ) {
        if let Some((width, color)) = outline {
            let color = color.faded_to(f64::from(color.a) * f64::from(tint.a));
            self.letters(words, at, size, Some(width), color * self.light);
        }
        self.letters(words, at, size, None, tint * self.light);
    }

    fn letters(&mut self, words: &str, at: Vec2, size: f64, outline: Option<f64>, tint: Color) {
        let mut pen = at;
        for letter in words.chars() {
            let Some(letter) = self.letters.letter(letter, size, outline) else {
                continue;
            };
            if letter.from.has_area() {
                let corners = self.corners(pen + letter.on.position, letter.on.size);
                let [[x, y], [to_x, to_y], _] = corners;
                let wide = Vec2::new(f64::from(to_x - x), f64::from(to_y - y)).length();
                let quad = Quad {
                    corners,
                    part: part_of(letter.from),
                    tint,
                    way: Way::Letter,
                    row: sharp(
                        letter.reach * wide / letter.from.size.x(),
                        outline.unwrap_or(0.0) * wide / letter.on.size.x(),
                    ),
                    ..FLAT
                };
                let sheet = Some(CardTexture::Sheet(letter.sheet));
                self.pen.lay(&quad, sheet, self.work);
            }
            pen.x = (pen.x() + letter.width) as f32;
        }
    }

    /// Takes the color out of all that is drawn so far.
    fn drain(&mut self, glass: &Glass, how: [f64; 4]) {
        self.pen.end(self.work);
        let area = glass.area;
        let first = self.work.count();
        let (at, size) = (area.position, area.size);
        let quad = Quad {
            corners: pen::straight(at.x(), at.y(), size.x(), size.y()),
            ..FLAT
        };
        pen::write(&quad, 0, self.work);
        let numbers = self.work.numbers.len();
        let foot = f64::from(glass.height) - area.end().y();
        self.work.numbers.extend([
            how.map(|number| number as f32),
            part_of(Rect::at(Vec2::new(at.x(), foot), size)),
        ]);
        let mut reads = [None; READS];
        reads[0] = Some(CardTexture::Copied);
        self.work.calls.push(CardCall {
            program: DRAIN,
            on: CardTarget::Glass,
            is_laid_over: false,
            quads: first..first + 1,
            numbers: numbers..numbers + 2,
            reads,
        });
        self.pen = Pen::after(self.work);
    }
}

fn turned_by(way: Vec2, angle: f64) -> Vec2 {
    let (sine, cosine) = (angles::sin(angle), angles::cos(angle));
    Vec2::new(
        way.x() * cosine - way.y() * sine,
        way.x() * sine + way.y() * cosine,
    )
}

/// The part of the sheet that lies under `seen`, where `from` is laid into `laid`, its width negative where it is mirrored.
fn part_under(seen: Rect, laid: Rect, from: Rect, is_mirrored: bool) -> [f32; 4] {
    let across = from.size.x() / laid.size.x();
    let down = from.size.y() / laid.size.y();
    let into = (seen.position.x() - laid.position.x()) * across;
    let (wide, high) = (seen.size.x() * across, seen.size.y() * down);
    let top = from.position.y() + (seen.position.y() - laid.position.y()) * down;
    if is_mirrored {
        part_of(Rect::new(from.end().x() - into, top, -wide, high))
    } else {
        part_of(Rect::new(from.position.x() + into, top, wide, high))
    }
}

#[cfg(test)]
mod tests;
