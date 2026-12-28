//! What the new game says under `drawn`: each line of its list over the still ground that touches the picture, in the order
//! it is drawn, as `game/recordings/steps/README.md`, "What is drawn", has the old game's calls.

use crate::writer::StepBook;
use base::{Color, Rect, Vec2};
use paint::{DrawList, Drawn, HALO_PLACES, HarborPicture, Layer, Pictures, Shape, Shine};
use ports::fingerprint::Value;

use Value::{F32, I32, U8, U32};

/// How the names of an accident's pictures begin.
const OF_AN_ACCIDENT: &str = "illustrated/car-crash/";

/// One line as the old game's calls are said.
struct Line {
    picture: String,
    part: Rect,
    at: Vec2,
    size: Vec2,
    turned: f64,
    is_mirrored: bool,
    /// How much of its tint's strength it has at the most.
    strength: f64,
}

impl Line {
    fn new(picture: &str, on: Rect) -> Self {
        Self {
            picture: picture.to_owned(),
            part: Rect::default(),
            at: on.position,
            size: on.size,
            turned: 0.0,
            is_mirrored: false,
            strength: 1.0,
        }
    }
    fn of_the_box(picture: &str, points: &[Vec2]) -> Self {
        Self::new(picture, box_round(points))
    }
}

fn box_round(points: &[Vec2]) -> Rect {
    let first = points.first().copied().unwrap_or_default();
    let (mut least, mut most) = (first, first);
    for point in points {
        least = Vec2::new(least.x().min(point.x()), least.y().min(point.y()));
        most = Vec2::new(most.x().max(point.x()), most.y().max(point.y()));
    }
    Rect::at(least, most - least)
}

fn line_of(drawn: &Drawn, pictures: &dyn Pictures) -> Line {
    match &drawn.what {
        Shape::Picture { picture, on, turn } => Line {
            turned: turn.angle,
            is_mirrored: turn.is_mirrored,
            ..Line::new(pictures.name(*picture), *on)
        },
        Shape::Part { picture, part, on } => Line {
            // Whoever lays all of a picture as a part of it lays the picture.
            part: if *part == Rect::at(Vec2::ZERO, pictures.region(*picture).size) {
                Rect::default()
            } else {
                *part
            },
            ..Line::new(pictures.name(*picture), *on)
        },
        Shape::Tiled { picture, on, .. } => Line::new(pictures.name(*picture), *on),
        Shape::Filled(on) => Line::new("rectangle", *on),
        Shape::Outline(corners) => Line::of_the_box("outline", corners),
        Shape::Line(points, _) => Line::of_the_box("line", points),
        Shape::Slanted {
            picture,
            part,
            at,
            right,
            down,
        } => Line {
            part: *part,
            turned: right.angle(),
            ..Line::new(
                pictures.name(*picture),
                Rect::at(*at, Vec2::new(right.length(), down.length())),
            )
        },
        Shape::Faded {
            picture,
            whole,
            corners,
        } => {
            let places: Vec<Vec2> = corners.iter().map(|(place, _)| *place).collect();
            let on = box_round(&places);
            let most = corners.iter().map(|(_, share)| f64::from(*share));
            Line {
                part: Rect::at(on.position - whole.position, on.size),
                strength: most.fold(0.0, f64::max),
                ..Line::new(pictures.name(*picture), on)
            }
        }
        Shape::Harbor {
            picture,
            part,
            on,
            is_upside_down,
        } => {
            let picture = match picture {
                HarborPicture::Water => "harbor",
                HarborPicture::WetStone => "harbor stone",
            };
            Line {
                part: *part,
                turned: if *is_upside_down {
                    std::f64::consts::PI
                } else {
                    0.0
                },
                is_mirrored: *is_upside_down,
                ..Line::new(picture, *on)
            }
        }
        Shape::Text {
            words, at, size, ..
        } => Line::new(words, Rect::at(*at, Vec2::new(0.0, *size))),
    }
}

/// The old game's `Color.to_abgr32()`.
fn number_of(tint: Color, strength: f64) -> u32 {
    // In 32 bits throughout, as Godot has it: nine tenths of 255 is a half there, which goes up, and just under one in 64.
    // What is brighter than white, a fire that flares up, begins again from the dark there.
    let share = |part: f32, by: f32| ((part * by).max(0.0) * 255.0).round() as u32 & 0xff;
    share(tint.a, strength as f32) << 24
        | share(tint.b, 1.0) << 16
        | share(tint.g, 1.0) << 8
        | share(tint.r, 1.0)
}

fn lit(tint: Color, light: Color) -> Color {
    Color {
        r: tint.r * light.r,
        g: tint.g * light.g,
        b: tint.b * light.b,
        a: tint.a,
    }
}

/// The still ground is left out, with all that lies on it but the harbor's water and what an accident leaves on the road,
/// which comes and goes with the accident.
fn is_said(drawn: &Drawn, pictures: &dyn Pictures) -> bool {
    let is_of_an_accident = || {
        let (Shape::Picture { picture, .. } | Shape::Part { picture, .. }) = drawn.what else {
            return false;
        };
        pictures.name(picture).starts_with(OF_AN_ACCIDENT)
    };
    drawn.layer != Layer::Ground
        || matches!(drawn.what, Shape::Harbor { .. })
        || is_of_an_accident()
}

/// Of a halo's rounds of its thing the first is said, as of the old game's: which of its lines have come so far, by the
/// halo's number.
struct Rounds(Vec<(u32, usize, usize)>);

impl Rounds {
    fn of(list: &DrawList) -> Self {
        let mut lines: Vec<(u32, usize, usize)> = Vec::new();
        for drawn in list.drawn() {
            let Shine::Halo(number) = drawn.shine else {
                continue;
            };
            match lines.iter_mut().find(|(of, ..)| *of == number) {
                Some((_, all, _)) => *all += 1,
                None => lines.push((number, 1, 0)),
            }
        }
        Self(lines)
    }
    /// Asked of each line of the list, in its order.
    fn is_in_the_first(&mut self, drawn: &Drawn) -> bool {
        let Shine::Halo(number) = drawn.shine else {
            return true;
        };
        let lines = self.0.iter_mut().find(|(of, ..)| *of == number);
        let Some((_, all, passed)) = lines else {
            return true;
        };
        *passed += 1;
        *passed <= *all / HALO_PLACES
    }
}

/// Says every line of `list`, which is in order, that touches `view`. `light` is on every thing in the world: the building's,
/// which the old game has in the color of each and the new painter lays over the whole. The city's is over the picture in both.
pub(crate) fn tell_what_is_drawn(
    (list, light): (&DrawList, Color),
    pictures: &dyn Pictures,
    view: Rect,
    book: &mut StepBook,
) {
    book.begin("drawn");
    let mut rounds = Rounds::of(list);
    let said = list.drawn().iter().filter(|drawn| is_said(drawn, pictures));
    for drawn in said.filter(|drawn| rounds.is_in_the_first(drawn)) {
        let line = line_of(drawn, pictures);
        let touches = Rect::at(line.at, line.size).grow(0.001).intersects(view);
        let is_in_the_world = drawn.layer != Layer::Screen;
        let has_its_own_light = matches!(drawn.shine, Shine::Light | Shine::InItsOwnColor);
        let tint = if is_in_the_world && !has_its_own_light {
            lit(drawn.tint, light)
        } else {
            drawn.tint
        };
        let tint = number_of(tint, line.strength);
        if (is_in_the_world && !touches) || tint >> 24 == 0 {
            continue;
        }
        let picture = book.word(&line.picture);
        let coat = matches!(drawn.shine, Shine::ByNumber(_));
        book.thing(&[
            picture,
            F32(line.part.position.x),
            F32(line.part.position.y),
            F32(line.part.size.x),
            F32(line.part.size.y),
            U8(drawn.layer as u8),
            F32(line.at.x),
            F32(line.at.y),
            F32(line.size.x),
            F32(line.size.y),
            F32(line.turned as f32),
            U8(u8::from(line.is_mirrored)),
            I32(if coat { 0 } else { -1 }),
            U32(tint),
        ]);
    }
}

#[cfg(test)]
mod tests;
