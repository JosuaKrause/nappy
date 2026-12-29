//! Replaces `src/events/data/street_loop.gd`.

use crate::wall_fall::{self, Wall};
use crate::{event_def, street_filling};
use base::{Color, Rect, Vec2, palette};
use std::sync::{Arc, LazyLock};

/// How long one picture stands: 20 a second, the pace of everything that moves by itself in a model's pictures.
pub const SECONDS_A_PICTURE: f64 = 0.05;

const FOLDER: &str = "illustrated/burst-water-main/";

const FENCE_FOLDER: &str = "illustrated/works-fence/";

/// How long the ground of the burst water main is, along a street running across and along one running up.
const MAIN_ACROSS: f64 = 226.0;

const MAIN_UP: f64 = 146.0;

const WATER_PICTURES: i64 = 48;

/// A row of barricades on a street running across, seen from its end: how wide its canvas is, the line of it on
/// the middle of the street, and the lines under the feet of each of its sixteen trestles, two to a barricade,
/// from the upper house down (`StreetFilling::one_under_the_other()`).
const ROW_WIDTH: f64 = 23.0;

const MIDDLE_OF_THE_ROW: f64 = 148.0;

const UNDER_THE_TRESTLES: &[f64] = &[
    34.0, 61.0, 70.0, 96.0, 106.0, 121.0, 130.0, 145.0, 153.0, 168.0, 177.0, 192.0, 202.0, 228.0,
    237.0, 264.0,
];

/// How long the ground of the fence round street works is, along a street running across and along one running
/// up.
const FENCE_ACROSS: f64 = 144.0;

const FENCE_UP: f64 = 93.0;

/// The fence on a street running across, seen from its end: how wide its canvas is, the line of it on the
/// middle of the street and the lines under its feet, where two panels meet, from the upper wall down.
const FENCE_CANVAS: Vec2 = Vec2::new(150.0, 281.0);

const MIDDLE_OF_THE_FENCE: f64 = 160.0;

const UNDER_THE_FEET: &[f64] = &[48.0, 104.0, 163.0, 222.0, 279.0];

/// The columns a row of its mesh and its feet take at either edge of the canvas, and what each of its two signs
/// takes of it.
const A_ROW_OF_MESH: f64 = 24.0;

const THE_SIGNS: &[Rect] = &[
    Rect::new(19.0, 67.0, 28.0, 72.0),
    Rect::new(103.0, 67.0, 28.0, 72.0),
];

/// The line of the same canvas on the far end of the works, against the upper wall.
const FAR_END_OF_THE_WORKS: f64 = 41.0;

/// The page all pictures of a fallen house front are on, a house's gap among them.
pub const FALLS_PAGE: &str = "house_falls";

const FALLS_FOLDER: &str = "illustrated/house-falls/";

/// How long the heap of a fallen house front is along a street running across and along one running up, less the
/// bricks that lie loose round it, which she steps over.
const HEAP_ACROSS: f64 = 128.0;

const HEAP_UP: f64 = 84.0;

/// How far below the middle of the street each heap is sorted.
const HEAP_FOOT_ACROSS: f64 = 118.0;

const HEAP_FOOT_UP: f64 = 24.0;

/// **What shuts a street from house to house, rendered from a model**, one row a thing (`of()`): the burst
/// water main, whose water never stands still, and what has nothing that moves: the fence round street works and
/// the heap of a fallen house front (`WallFall`), a row for each wall in each color of brick. A row says how long the ground it shuts is along its street, and for each of the four streets it may stand
/// on, one running across the screen or up it, with a road or without one, the parts it is drawn in
/// (`Loop::parts()`): what stands still, a picture each or a piece of one, and what moves, a loop of pictures
/// no larger than it needs; and its long shadow where it has one. The pictures are at 25 px to a metre, beside
/// her (`art/illustrated/burst-water-main/`, `art/illustrated/works-fence/`, `art/illustrated/house-falls/`;
/// `docs/GRAPHICS.md`, "The burst water main" and "The fence round street works", `docs/VISUALS.md`, "A fallen
/// house front").
///
/// **Its place is the middle of the ground it shuts**: a rectangle as wide as its street, from the outer foot
/// of one row of barricades to the outer foot of the other (`half_extents()`), so that nobody walks through a
/// barricade.
///
/// The pictures that move hold numbers in place of colors (`AtlasLibrary::material_of()`); those that stand
/// still hold their colors.
///
/// Data, with no scene: the pictures are named and never loaded.
#[derive(Clone, Debug)]
pub struct StreetLoop {
    look: event_def::Look,
    icon: String,
    /// How long its ground is along a street running across and along one running up, in px as seen.
    long_across: f64,
    long_up: f64,
    /// Its loops by the street: across, up, across with no road, up with no road.
    loops: Vec<Loop>,
}

impl StreetLoop {
    pub fn new(
        look_of_it: event_def::Look,
        icon_of_it: String,
        long_across: f64,
        long_up: f64,
        loops: &[Loop],
    ) -> Self {
        Self {
            look: look_of_it,
            icon: icon_of_it,
            long_across,
            long_up,
            loops: loops.to_vec(),
        }
    }

    /// The row named `thing`.
    pub fn of(thing: &str) -> &'static Self {
        EVERY
            .iter()
            .find(|(name, _)| *name == thing)
            .map(|(_, row)| row)
            .expect("a street loop is asked for by a name of the table")
    }

    /// Whether the table has a row named `thing`.
    pub fn has(thing: &str) -> bool {
        EVERY.iter().any(|(name, _)| *name == thing)
    }

    /// Every picture `look_of_it` is drawn from in the street, whichever of its rows stands there, once.
    pub fn pictures_of(look_of_it: event_def::Look) -> Vec<String> {
        let mut found: Vec<String> = Vec::new();
        for (_, row) in EVERY.iter().filter(|(_, row)| row.look == look_of_it) {
            for named in row.loops.iter().flat_map(Loop::pictures) {
                if !found.contains(&named) {
                    found.push(named);
                }
            }
        }
        found
    }

    /// The row the game draws `look_of_it` from, the first of them where it has several, or `None` for a look
    /// that is drawn another way.
    pub fn drawn_as(look_of_it: event_def::Look) -> Option<&'static Self> {
        EVERY
            .iter()
            .map(|(_, row)| row)
            .find(|row| row.look == look_of_it)
    }

    /// Half its ground as seen, along its street by across it, on a street `street_px` wide from house to house
    /// that runs up the screen where `runs_up`.
    pub fn half_extents(&self, runs_up: bool, street_px: f64) -> Vec2 {
        let long = if runs_up {
            self.long_up
        } else {
            self.long_across
        };
        Vec2::new(long, street_px) * 0.5
    }

    /// Its pictures on a street running up the screen where `runs_up`, one with no road where `is_paved`.
    pub fn on_a_street(&self, runs_up: bool, is_paved: bool) -> Loop {
        let which = usize::from(runs_up) + 2 * usize::from(is_paved);
        self.loops
            .get(which)
            .expect("a street loop holds its four streets")
            .clone()
    }

    /// The picture that stands for it at any size, the one it is known by, in its colors on the events' own
    /// page: the hole with its water, one panel of the fence with its banner and its plate, the heap of a fallen
    /// front. Those lay every picture as it is on its page, and no picture of numbers is one that can be laid so.
    pub fn icon(&self) -> &str {
        &self.icon
    }
}

/// The table, made at its first ask and lent from then on.
static EVERY: LazyLock<Vec<(&'static str, StreetLoop)>> = LazyLock::new(every);

/// Every row by its name, in the order the old table holds them, which is the order `drawn_as()` asks them in.
fn every() -> Vec<(&'static str, StreetLoop)> {
    // The fence stands on a street with no road alone, so one picture serves both kinds.
    let across = the_fence_across();
    let up = Loop::new(
        &[Part::new(
            vec![format!("{FENCE_FOLDER}up")],
            Vec2::new(144.0, 81.0),
            whole(24.0),
        )],
        format!("{FENCE_FOLDER}up_shadow"),
        Vec2::new(170.0, 49.0),
    );
    let works_fence = StreetLoop::new(
        event_def::Look::WorksFence,
        format!("{FENCE_FOLDER}icon"),
        FENCE_ACROSS,
        FENCE_UP,
        &[across.clone(), up.clone(), across, up],
    );
    let burst_water_main = StreetLoop::new(
        event_def::Look::BurstMain,
        format!("{FOLDER}icon"),
        MAIN_ACROSS,
        MAIN_UP,
        &[
            main("across", Vec2::new(86.0, 67.0), false),
            main("up", Vec2::new(63.0, 63.0), true),
            main("paved_across", Vec2::new(74.0, 54.0), false),
            main("paved_up", Vec2::new(79.0, 64.0), true),
        ],
    );
    let mut every = vec![
        ("works_fence", works_fence),
        ("burst_water_main", burst_water_main),
    ];
    for wall in Wall::ALL {
        for bricks in 0..palette::colors_of_brick() {
            every.push((wall_fall::heap_of(wall, bricks), a_heap(wall, bricks)));
        }
    }
    every
}

/// The heap of a fallen `wall` in the color `bricks`. It fits only a street that runs before that wall; on the
/// other kind it is the heap of the wall that would face it there, so that a row nobody has a house for still
/// shuts either street.
fn a_heap(wall: Wall, bricks: i64) -> StreetLoop {
    let (facing_across, facing_up) = match wall {
        Wall::North | Wall::South => (wall, Wall::West),
        Wall::West | Wall::East => (Wall::North, wall),
    };
    let across = heap_before(facing_across, bricks, HEAP_FOOT_ACROSS);
    let up = heap_before(facing_up, bricks, HEAP_FOOT_UP);
    StreetLoop::new(
        event_def::Look::CollapsedFrontage,
        format!("{FALLS_FOLDER}icon"),
        HEAP_ACROSS,
        HEAP_UP,
        &[across.clone(), up.clone(), across, up],
    )
}

/// Its bricks in the color of the wall they come off, and over them everything that is no brick.
fn heap_before(wall: Wall, bricks: i64, foot: f64) -> Loop {
    // Where the middle of the street lies on the heap's picture and on its shadow's.
    let (middle, on_the_shadow) = match wall {
        Wall::North => (Vec2::new(89.0, 124.0), Vec2::new(90.0, 122.0)),
        Wall::South => (Vec2::new(88.0, 139.0), Vec2::new(89.0, 122.0)),
        Wall::West => (Vec2::new(146.0, 71.0), Vec2::new(148.0, 55.0)),
        Wall::East => (Vec2::new(146.0, 71.0), Vec2::new(157.0, 55.0)),
    };
    let named = format!("{FALLS_FOLDER}heap_front_{}", wall.word());
    Loop::new(
        &[
            Part::new(vec![format!("{named}_bricks")], middle, whole(foot))
                .in_the_color(palette::building_wall(bricks)),
            Part::new(vec![format!("{named}_rest")], middle, whole(foot)),
        ],
        format!("{named}_shadow"),
        on_the_shadow,
    )
}

/// The burst water main on the street `named`: the hole it washed out, whose picture has the middle of the shut
/// ground at `middle`, the water in it, and the two rows of barricades. The hole and its water lie flat, so they
/// are sorted from where their picture begins. A row across a street that runs up stands on a line; one along
/// the screen's height goes away from the camera and she comes to it from the side, so each of its trestles
/// stands at its own feet, before her or behind her.
fn main(named: &str, middle: Vec2, runs_up: bool) -> Loop {
    let water: Vec<String> = (0..WATER_PICTURES)
        .map(|n| format!("{FOLDER}{named}_{n:02}"))
        .collect();
    let mut parts = vec![
        still(&format!("{named}_hole"), middle, whole(-middle.y())),
        Part::new(water, middle, whole(-middle.y())),
    ];
    if runs_up {
        parts.push(still(
            "barrier_above",
            Vec2::new(144.0, 108.0),
            whole(-67.0),
        ));
        parts.push(still("barrier_below", Vec2::new(144.0, -26.0), whole(68.0)));
    } else {
        parts.extend(a_row("barrier_left", 115.0));
        parts.extend(a_row("barrier_right", -92.0));
    }
    Loop::new(&parts, String::new(), Vec2::ZERO)
}

/// The fence on a street running across, in the order its parts are drawn. **The works and what lies on them
/// are one part, sorted at their far end**, so that her stroller, which reaches over the edge, is never under
/// them. The mesh goes away from the camera at either end, a part a foot, and each sign is a part in one piece,
/// taken out of the mesh's columns.
fn the_fence_across() -> Loop {
    let edges = FENCE_CANVAS.x() - A_ROW_OF_MESH;
    let works = street_filling::without(
        &[Rect::new(
            A_ROW_OF_MESH,
            0.0,
            edges - A_ROW_OF_MESH,
            FENCE_CANVAS.y(),
        )],
        THE_SIGNS,
    );
    let mut pieces = vec![street_filling::Piece::new(
        &works,
        FAR_END_OF_THE_WORKS - MIDDLE_OF_THE_FENCE,
    )];
    for columns in [
        Vec2::new(0.0, A_ROW_OF_MESH),
        Vec2::new(edges, FENCE_CANVAS.x()),
    ] {
        for piece in
            street_filling::one_under_the_other(columns, UNDER_THE_FEET, MIDDLE_OF_THE_FENCE)
        {
            pieces.push(street_filling::Piece::new(
                &street_filling::without(piece.parts(), THE_SIGNS),
                piece.foot(),
            ));
        }
    }
    for &sign_of_it in THE_SIGNS {
        pieces.push(street_filling::Piece::new(
            &[sign_of_it],
            sign_of_it.end().y() - MIDDLE_OF_THE_FENCE,
        ));
    }
    let parts: Vec<Part> = pieces
        .into_iter()
        .map(|piece| {
            Part::new(
                vec![format!("{FENCE_FOLDER}across")],
                Vec2::new(75.0, MIDDLE_OF_THE_FENCE),
                piece,
            )
        })
        .collect();
    Loop::new(
        &parts,
        format!("{FENCE_FOLDER}across_shadow"),
        Vec2::new(96.0, 121.0),
    )
}

fn still(named: &str, middle: Vec2, piece: street_filling::Piece) -> Part {
    Part::new(vec![format!("{FOLDER}{named}")], middle, piece)
}

/// The whole of a picture, sorted `foot` below the middle of the ground.
fn whole(foot: f64) -> street_filling::Piece {
    street_filling::Piece::new(&[Rect::default()], foot)
}

/// The row of barricades `named` on a street running across, a part a trestle; the middle of the ground is
/// `middle` to the right of its canvas's left edge.
fn a_row(named: &str, middle: f64) -> Vec<Part> {
    street_filling::one_under_the_other(
        Vec2::new(0.0, ROW_WIDTH),
        UNDER_THE_TRESTLES,
        MIDDLE_OF_THE_ROW,
    )
    .into_iter()
    .map(|piece| still(named, Vec2::new(middle, MIDDLE_OF_THE_ROW), piece))
    .collect()
}

/// A part of it that is sorted by itself: one picture that stands still or a piece of one, or the pictures of a
/// round, all of one size.
#[derive(Clone, Debug)]
pub struct Part {
    pictures: Vec<String>,
    middle: Vec2,
    piece: street_filling::Piece,
    /// Starts as `Color::WHITE`.
    color: Color,
}

impl Part {
    pub fn new(
        pictures_of_it: Vec<String>,
        on_the_picture: Vec2,
        piece_of_it: street_filling::Piece,
    ) -> Self {
        Self {
            pictures: pictures_of_it,
            middle: on_the_picture,
            piece: piece_of_it,
            color: Color::WHITE,
        }
    }

    /// The same part laid in `color`, which its picture is multiplied by.
    pub fn in_the_color(mut self, color: Color) -> Self {
        self.color = color;
        self
    }

    pub fn color(&self) -> Color {
        self.color
    }

    pub fn pictures(&self) -> &[String] {
        &self.pictures
    }

    pub fn moves(&self) -> bool {
        self.pictures.len() > 1
    }

    /// The picture at `seconds` on the thing's own clock, from 0.
    pub fn picture_at(&self, seconds: f64) -> String {
        let at = base::floats::floori(seconds / SECONDS_A_PICTURE);
        let which = usize::try_from(at.rem_euclid(self.pictures.len() as i64)).unwrap_or(0);
        self.pictures
            .get(which)
            .cloned()
            .expect("a part has at least one picture")
    }

    /// The point that lies on the middle of the thing's ground, from the top left of its canvas; off the canvas
    /// for a part that stands away from there.
    pub fn middle(&self) -> Vec2 {
        self.middle
    }

    /// What of its canvas it shows, and how far below the middle of the thing's ground it is sorted against her
    /// and everything else that stands on the street.
    pub fn piece(&self) -> street_filling::Piece {
        self.piece.clone()
    }
}

/// It on one kind of street. A copy shares the table's parts, so that an ask which hands one out copies no
/// name of a picture.
#[derive(Clone, Debug)]
pub struct Loop {
    parts: Arc<[Part]>,
    /// Starts as `""`.
    shadow: Arc<str>,
    /// Starts as `Vec2::ZERO`.
    middle_of_the_shadow: Vec2,
}

impl Loop {
    /// Where a caller has none of its own: `shadow_of_it` is `""`, `on_the_shadow` is `Vec2::ZERO`.
    pub fn new(parts_of_it: &[Part], shadow_of_it: String, on_the_shadow: Vec2) -> Self {
        Self {
            parts: parts_of_it.into(),
            shadow: shadow_of_it.into(),
            middle_of_the_shadow: on_the_shadow,
        }
    }

    /// Its parts in the order they are drawn where they are sorted alike.
    pub fn parts(&self) -> &[Part] {
        &self.parts
    }

    /// Its long shadow, one picture; empty for ground torn open, which casts none.
    pub fn shadow(&self) -> &str {
        &self.shadow
    }

    /// The point of its shadow's canvas, from the top left, that lies on the middle of the thing's ground.
    pub fn middle_of_the_shadow(&self) -> Vec2 {
        self.middle_of_the_shadow
    }

    /// One round of what moves, in seconds.
    pub fn lasts(&self) -> f64 {
        let most = self
            .parts
            .iter()
            .map(|part| part.pictures.len() as i64)
            .max()
            .unwrap_or(0);
        most as f64 * SECONDS_A_PICTURE
    }

    /// Every picture of it, once.
    pub fn pictures(&self) -> Vec<String> {
        let mut found: Vec<String> = Vec::new();
        for named in self.parts.iter().flat_map(|part| &part.pictures) {
            if !found.contains(named) {
                found.push(named.clone());
            }
        }
        found
    }
}

#[cfg(test)]
mod tests;
