//! **What lies or stands across a whole street, rendered from a model, one row a thing** (`of()`): the picture
//! it is drawn from on a street running across the screen and on one running up, its long shadow, and where the
//! middle of the street lies on both. The pictures are at 25 px to a metre and reach from house wall to house
//! wall of the game's streets, 240 px on a street running across and 288 on one running up
//! (`art/illustrated/street-fillings/`; `docs/GRAPHICS.md`, "What shuts a whole street").
//!
//! On a street running across, a thing goes on under the roof of the house below, which hides its last 16 px.
//!
//! Data, with no scene: the pictures are named and never loaded.
//!
//! Replaces `src/events/data/street_filling.gd`.

use base::{Rect, Vec2};

/// The atlas group of the barriers of a closed street and its roadworks: the street's own kit, held for the
/// whole run, since any day may close a street.
const STREET_KIT: &str = "street_kit";

const FOLDER: &str = "illustrated/street-fillings/";

/// The row of barriers on a street running across, seen from its end: the lines of its canvas under the feet of
/// each of the sixteen trestles, two to a barrier, from the upper wall down. A trestle's piece reaches from the
/// feet of the one behind it to its own.
const UNDER_THE_TRESTLES: &[f64] = &[
    34.0, 54.0, 64.0, 84.0, 94.0, 114.0, 123.0, 144.0, 153.0, 174.0, 183.0, 203.0, 212.0, 233.0,
    242.0, 265.0,
];

/// The line of the same canvas on the middle of the street, and how far below it the nearer post of the sign
/// stands.
const MIDDLE_OF_THE_ROW: f64 = 148.0;

const FOOT_OF_THE_SIGN: f64 = 16.0;

/// The lines the sign takes, from over its plate to under its feet.
const LINES_OF_THE_SIGN: Vec2 = Vec2::new(98.0, 172.0);

/// Where the edge of its plate and the tip of its foot reach in among the trestles: on the row at the right end
/// and at the left one.
const THE_SIGN_AMONG_THE_TRESTLES_NEAR: &[Rect] = &[
    Rect::new(27.0, 99.0, 4.0, 18.0),
    Rect::new(27.0, 117.0, 3.0, 1.0),
    Rect::new(27.0, 159.0, 3.0, 7.0),
];

const THE_SIGN_AMONG_THE_TRESTLES_FAR: &[Rect] = &[
    Rect::new(17.0, 99.0, 4.0, 18.0),
    Rect::new(18.0, 117.0, 3.0, 1.0),
    Rect::new(18.0, 159.0, 3.0, 7.0),
];

/// The barriers of a closed street at one of its ends, with the sign behind them on the shut side: `at_a` the
/// upper or left end.
pub fn barrier(runs_up: bool, at_a: bool) -> Picture {
    every(match (runs_up, at_a) {
        (true, true) => "barrier_up_far",
        (true, false) => "barrier_up_near",
        (false, true) => "barrier_across_far",
        (false, false) => "barrier_across_near",
    })
}

/// The road dug up from wall to wall.
pub fn roadworks(runs_up: bool) -> Picture {
    every(if runs_up {
        "roadworks_up"
    } else {
        "roadworks_across"
    })
}

/// The truck crane that lifts a water tank onto the house above, with what lies ready on either sidewalk. It
/// stands on a street running across alone. The tank that hangs from it is a loop of its own (`CraneLoad`).
pub fn crane() -> Picture {
    every("crane_across")
}

/// Things that stand one nearer than the other in the same `columns` of a canvas, each with its feet on a line
/// of `lines_under`: a piece reaches from the feet of the one behind it to its own. `middle` is the line of the
/// canvas on the middle of the street.
///
/// **The one way a row that goes away from the camera is cut**, the barriers of a closed street and the
/// barricades beside a burst water main (`StreetLoop`) alike, each by the feet of its own trestles.
pub fn one_under_the_other(columns: Vec2, lines_under: &[f64], middle: f64) -> Vec<Piece> {
    let mut pieces = Vec::new();
    let mut top = 0.0;
    for &under in lines_under {
        pieces.push(Piece::new(
            &[part(columns, Vec2::new(top, under))],
            under - middle,
        ));
        top = under;
    }
    pieces
}

/// What is left of `parts` with `taken` cut out of them: beside each rectangle taken out of one, and over and
/// under it.
pub fn without(parts: &[Rect], taken: &[Rect]) -> Vec<Rect> {
    let mut left = parts.to_vec();
    for &hole in taken {
        let mut kept = Vec::new();
        for &whole in &left {
            let cut = whole.intersection(hole);
            if !cut.has_area() {
                kept.push(whole);
                continue;
            }
            let across = |from: f64, to: f64| Vec2::new(from, to);
            let (position, end) = (whole.position, whole.end());
            let (cut_from, cut_to) = (cut.position, cut.end());
            for rest in [
                part(
                    across(position.x(), end.x()),
                    across(position.y(), cut_from.y()),
                ),
                part(
                    across(position.x(), cut_from.x()),
                    across(cut_from.y(), cut_to.y()),
                ),
                part(
                    across(cut_to.x(), end.x()),
                    across(cut_from.y(), cut_to.y()),
                ),
                part(across(position.x(), end.x()), across(cut_to.y(), end.y())),
            ] {
                if rest.has_area() {
                    kept.push(rest);
                }
            }
        }
        left = kept;
    }
    left
}

/// The picture of one row, by the name its row has: the names are the module's own, so another cannot be.
fn every(named: &str) -> Picture {
    match named {
        "barrier_up_near" => Picture::new(
            "barrier_up_near",
            STREET_KIT,
            Vec2::new(145.0, 73.0),
            Vec2::new(160.0, 21.0),
            &whole(8.0),
            Rect::default(),
        ),
        "barrier_up_far" => Picture::new(
            "barrier_up_far",
            STREET_KIT,
            Vec2::new(145.0, 50.0),
            Vec2::new(160.0, 8.0),
            &whole(8.0),
            Rect::default(),
        ),
        "barrier_across_near" => Picture::new(
            "barrier_across_near",
            STREET_KIT,
            Vec2::new(37.0, 148.0),
            Vec2::new(75.0, 118.0),
            &a_row(
                Vec2::new(27.0, 48.0),
                Vec2::new(0.0, 27.0),
                THE_SIGN_AMONG_THE_TRESTLES_NEAR,
            ),
            Rect::default(),
        ),
        "barrier_across_far" => Picture::new(
            "barrier_across_far",
            STREET_KIT,
            Vec2::new(11.0, 148.0),
            Vec2::new(34.0, 118.0),
            &a_row(
                Vec2::new(0.0, 21.0),
                Vec2::new(21.0, 48.0),
                THE_SIGN_AMONG_THE_TRESTLES_FAR,
            ),
            Rect::default(),
        ),
        "roadworks_up" => Picture::new(
            "roadworks_up",
            STREET_KIT,
            Vec2::new(145.0, 103.0),
            Vec2::new(145.0, 81.0),
            &whole(24.0),
            Rect::new(-142.0, -78.0, 284.0, 124.0),
        ),
        "roadworks_across" => Picture::new(
            "roadworks_across",
            STREET_KIT,
            Vec2::new(59.0, 124.0),
            Vec2::new(64.0, 122.0),
            &beside_the_trench(),
            Rect::new(-56.0, -119.0, 182.0, 238.0),
        ),
        "crane_across" => Picture::new(
            "crane_across",
            "crane",
            Vec2::new(125.0, 252.0),
            Vec2::new(154.0, 117.0),
            &the_crane_and_its_cones(),
            Rect::new(-123.0, -115.0, 242.0, 230.0),
        ),
        _ => unreachable!("no other row is asked for"),
    }
}

/// A picture that lies across the screen, in one piece with its nearest foot `foot` below the middle of the
/// street.
fn whole(foot: f64) -> Vec<Piece> {
    vec![Piece::new(&[Rect::default()], foot)]
}

/// The pieces of a row of barriers on a street running across: each trestle's, in the `columns` of the canvas
/// (from, to), and the sign's, in the columns beside them and where it reaches in `among` them, so that the sign
/// is in one piece whole.
fn a_row(columns: Vec2, columns_of_the_sign: Vec2, among: &[Rect]) -> Vec<Piece> {
    let mut pieces = Vec::new();
    for trestle in one_under_the_other(columns, UNDER_THE_TRESTLES, MIDDLE_OF_THE_ROW) {
        pieces.push(Piece::new(&without(trestle.parts(), among), trestle.foot()));
    }
    let mut of_the_sign = vec![part(columns_of_the_sign, LINES_OF_THE_SIGN)];
    of_the_sign.extend_from_slice(among);
    pieces.push(Piece::new(&of_the_sign, FOOT_OF_THE_SIGN));
    furthest_first(pieces)
}

/// The pieces of the road dug up on a street running across. **The trench and what lies flat over it stand at
/// its far end**, so nobody who leans over its edge is under it. What stands up does so at its own feet: the
/// cones before the trench, the ladder that looks out of it, and behind it the bag, the heap, the pieces of the
/// road and the pipes. The pieces of the road lean on the heap and the sheets reach over the trench's edge, and
/// there a cut goes through them: further in on the closed ground than anybody comes.
fn beside_the_trench() -> Vec<Piece> {
    const MIDDLE: f64 = 124.0;
    const FAR_END: f64 = -119.0;
    let mut pieces = one_under_the_other(
        Vec2::new(0.0, 16.0),
        &[20.0, 47.0, 75.0, 106.0, 169.0, 199.0, 229.0],
        MIDDLE,
    );
    pieces.extend(one_under_the_other(
        Vec2::new(100.0, 193.0),
        &[43.0, 115.0, 168.0],
        MIDDLE,
    ));
    pieces.push(Piece::new(
        &[part(Vec2::new(110.0, 193.0), Vec2::new(168.0, 230.0))],
        106.0,
    ));
    pieces.push(Piece::new(
        &[part(Vec2::new(23.0, 43.0), Vec2::new(121.0, 165.0))],
        20.0,
    ));
    pieces.push(Piece::new(
        &[
            part(Vec2::new(16.0, 100.0), Vec2::new(0.0, 121.0)),
            part(Vec2::new(16.0, 23.0), Vec2::new(121.0, 165.0)),
            part(Vec2::new(43.0, 100.0), Vec2::new(121.0, 165.0)),
            part(Vec2::new(16.0, 100.0), Vec2::new(165.0, 168.0)),
            part(Vec2::new(16.0, 110.0), Vec2::new(168.0, 246.0)),
        ],
        FAR_END,
    ));
    furthest_first(pieces)
}

/// The pieces of the crane. Nobody comes nearer to it than its street's barriers, so the truck and all that
/// lies ready are one, sorted at the end nearest the camera. The cones at its two ends stand beside the
/// barriers' signs, each at its own feet.
fn the_crane_and_its_cones() -> Vec<Piece> {
    const MIDDLE: f64 = 252.0;
    const NEAR_END: f64 = 118.0;
    const BESIDE_THE_LEFT_CONES: f64 = 12.0;
    const BESIDE_THE_RIGHT_CONES: f64 = 233.0;
    let mut pieces = one_under_the_other(
        Vec2::new(0.0, BESIDE_THE_LEFT_CONES),
        &[215.0, 294.0, 364.0],
        MIDDLE,
    );
    pieces.extend(one_under_the_other(
        Vec2::new(BESIDE_THE_RIGHT_CONES, 246.0),
        &[214.0, 292.0, 340.0],
        MIDDLE,
    ));
    pieces.push(Piece::new(
        &[part(
            Vec2::new(BESIDE_THE_LEFT_CONES, BESIDE_THE_RIGHT_CONES),
            Vec2::new(0.0, 367.0),
        )],
        NEAR_END,
    ));
    furthest_first(pieces)
}

/// The part of a canvas in `columns` and `lines`, each from and to.
fn part(columns: Vec2, lines: Vec2) -> Rect {
    Rect::new(
        columns.x(),
        lines.x(),
        columns.y() - columns.x(),
        lines.y() - lines.x(),
    )
}

fn furthest_first(mut pieces: Vec<Piece>) -> Vec<Piece> {
    base::sort::sort_custom(&mut pieces, |one, other| one.foot() < other.foot());
    pieces
}

/// One part of a picture that sorts among whoever walks by itself: what of the canvas it shows, and where on
/// the ground it stands.
#[derive(Clone, Debug)]
pub struct Piece {
    parts: Vec<Rect>,
    foot: f64,
}

impl Piece {
    pub fn new(parts_of_the_canvas: &[Rect], foot_of_it: f64) -> Self {
        Self {
            parts: parts_of_the_canvas.to_vec(),
            foot: foot_of_it,
        }
    }

    /// The parts of the canvas it shows, in its pixels, none over another; an empty rectangle for the whole of
    /// it.
    pub fn parts(&self) -> &[Rect] {
        &self.parts
    }

    /// How far below the middle of the street it stands, in px (`DrawLayer`, "Within a layer, depth is the
    /// feet").
    pub fn foot(&self) -> f64 {
        self.foot
    }
}

/// Its picture on one kind of street, with the point of each canvas that lies on the middle of the street.
#[derive(Clone, Debug)]
pub struct Picture {
    named: String,
    page: &'static str,
    middle: Vec2,
    middle_of_the_shadow: Vec2,
    pieces: Vec<Piece>,
    ground: Rect,
}

impl Picture {
    /// Where a caller has none of its own: `ground_of_it` is `Rect::new()`.
    pub fn new(
        named: &'static str,
        page_of_it: &'static str,
        on_the_picture: Vec2,
        on_the_shadow: Vec2,
        cut_into: &[Piece],
        ground_of_it: Rect,
    ) -> Self {
        Self {
            named: format!("{FOLDER}{named}"),
            page: page_of_it,
            middle: on_the_picture,
            middle_of_the_shadow: on_the_shadow,
            pieces: cut_into.to_vec(),
            ground: ground_of_it,
        }
    }

    pub fn picture(&self) -> String {
        self.named.clone()
    }

    pub fn shadow(&self) -> String {
        format!("{}_shadow", self.named)
    }

    /// The atlas group that holds both.
    pub fn page(&self) -> &'static str {
        self.page
    }

    /// The point of its canvas, from the top left, that lies on the middle of the street.
    pub fn middle(&self) -> Vec2 {
        self.middle
    }

    /// The same point of its shadow's canvas.
    pub fn middle_of_the_shadow(&self) -> Vec2 {
        self.middle_of_the_shadow
    }

    /// The pieces it is stood in, the furthest first, each at its own foot. On a street running up it lies
    /// across the screen and is one piece. On a street running across it goes away from the camera, wall to
    /// wall, and she comes up to it from the side: every barrier's post, the sign and everything beside the
    /// trench is before or behind her by where it stands.
    pub fn pieces(&self) -> &[Piece] {
        &self.pieces
    }

    /// The ground it covers, in px from the middle of the street; empty for the barriers, whose body is the
    /// closure's own.
    pub fn ground(&self) -> Rect {
        self.ground
    }

    /// The ground it covers with the middle of its street at `middle`.
    pub fn ground_at(&self, middle_of_the_street: Vec2) -> Rect {
        Rect::at(
            self.ground.position + middle_of_the_street,
            self.ground.size,
        )
    }
}

#[cfg(test)]
mod tests;
