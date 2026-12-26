//! **What the police and the army put across a street, rendered from models**: the pieces of a roadblock
//! (`piece()`), the booth of a checkpoint (`booth()`) and its boom (`boom()`), each picture with the point of
//! its canvas that lies on the middle of its ground, and the same point of its long shadow. At 25 px to a
//! metre, beside her (`art/illustrated/barrier-kit/`; `docs/GRAPHICS.md`, "What the police and the army put
//! across a street").
//!
//! Data, with no scene: the pictures are named and never loaded.
//!
//! Replaces `src/events/data/barrier_kit.gd`.

use crate::{event_def, sidewalk_filling};
use base::Vec2;

/// Whose roadblock it is (`force_on()`).
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Force {
    Police,
    Army,
}

/// The parts a roadblock is laid out of (`RoadblockPieces`): the upper or left sidewalk's, the far one's, the
/// road's with its sign, an alley mouth's, and the road's with no sign, for the one that leaves a sidewalk
/// free. *("there are two kinds of roadblocks. one that is open and one that is closing the street", inbox
/// #1491 in silky-lemur.)*
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Piece {
    Sidewalk,
    SidewalkBeyond,
    Road,
    Alley,
    RoadOpen,
}

/// The atlas group that holds every picture here and its shadow.
pub const PAGE: &str = "barrier_kit";

const FOLDER: &str = "illustrated/barrier-kit/";

/// The first day the roadblocks are the army's: the morning it arrives (`docs/NARRATIVE.md`). The escape comes
/// after it.
pub const ARMY_FROM_DAY: i64 = 13;

/// Seconds each picture of a boom stands while its arm goes up or comes down.
pub const BOOM_STEP_SECONDS: f64 = 0.05;

/// Where a boom's picture on a street running across is cut in three, in px below the middle of the road: above
/// the first cut stand the cabinet at the upper curb, the signal beside it and the arm that turns on it, once
/// it is up; between the two hangs the lowered arm over the upper lane; below the second lie the arm's end and
/// the fork it rests in at the lower curb.
pub const BOOM_CUTS: &[f64] = &[-45.0, 3.0];

/// The upper left corner, from the middle of the road, of what stands before the booth in a boom's picture on a
/// street running up: the cabinet, the short arm and the counterweight it carries, with whatever else of the
/// picture lies right of it and below.
pub const BOOM_FOOT: Vec2 = Vec2::new(63.0, -26.0);

/// How far below the middle of the road that part stands, in px, where the weight's ground ends toward the
/// viewer; and the arm itself, over the road and before the railings beside either booth. **The booth's guard
/// is drawn with his booth, so this part goes over him wherever the two meet**, though he stands nearer: the
/// weight ends short of him in every picture (`tests/test_barrier_kit.gd`).
pub const BOOM_FOOT_STANDS: f64 = 14.0;

pub const BOOM_ARM_STANDS: f64 = 1.0;

/// Seconds a booth's door stands open for the guard who comes out of it.
pub const DOOR_OPEN_SECONDS: f64 = 0.7;

/// One picture as the table holds it: its name, the middle on the picture and on its shadow, and the picture
/// whose shadow it takes, empty for its own.
type Row = (&'static str, Vec2, Vec2, &'static str);

fn of_row(row: &Row) -> Picture {
    Picture::new(row.0, row.1, row.2, row.3)
}

/// Every piece, in the order the old table holds them.
const PIECES: &[Row] = &[
    (
        "police_sidewalk_up",
        Vec2::new(42.0, 25.0),
        Vec2::new(55.0, 10.0),
        "",
    ),
    (
        "police_sidewalk_beyond_up",
        Vec2::new(42.0, 25.0),
        Vec2::new(55.0, 10.0),
        "",
    ),
    (
        "police_road_up",
        Vec2::new(66.0, 62.0),
        Vec2::new(79.0, 19.0),
        "",
    ),
    (
        "police_road_open_up",
        Vec2::new(66.0, 25.0),
        Vec2::new(79.0, 10.0),
        "",
    ),
    (
        "police_alley_up",
        Vec2::new(34.0, 25.0),
        Vec2::new(47.0, 10.0),
        "",
    ),
    (
        "police_sidewalk_across",
        Vec2::new(14.0, 59.0),
        Vec2::new(20.0, 38.0),
        "",
    ),
    (
        "police_sidewalk_beyond_across",
        Vec2::new(14.0, 59.0),
        Vec2::new(20.0, 38.0),
        "",
    ),
    (
        "police_road_across",
        Vec2::new(42.0, 85.0),
        Vec2::new(75.0, 50.0),
        "",
    ),
    (
        "police_road_open_across",
        Vec2::new(14.0, 71.0),
        Vec2::new(21.0, 50.0),
        "",
    ),
    (
        "police_alley_across",
        Vec2::new(14.0, 55.0),
        Vec2::new(20.0, 34.0),
        "",
    ),
    (
        "army_sidewalk_up",
        Vec2::new(42.0, 63.0),
        Vec2::new(78.0, 8.0),
        "",
    ),
    (
        "army_road_up",
        Vec2::new(66.0, 63.0),
        Vec2::new(102.0, 8.0),
        "",
    ),
    (
        "army_road_open_up",
        Vec2::new(66.0, 63.0),
        Vec2::new(102.0, 8.0),
        "",
    ),
    (
        "army_alley_up",
        Vec2::new(34.0, 63.0),
        Vec2::new(70.0, 8.0),
        "",
    ),
    (
        "army_sidewalk_across",
        Vec2::new(12.0, 92.0),
        Vec2::new(47.0, 38.0),
        "",
    ),
    (
        "army_road_across",
        Vec2::new(45.0, 104.0),
        Vec2::new(81.0, 50.0),
        "",
    ),
    (
        "army_road_open_across",
        Vec2::new(12.0, 104.0),
        Vec2::new(47.0, 50.0),
        "",
    ),
    (
        "army_alley_across",
        Vec2::new(12.0, 88.0),
        Vec2::new(47.0, 34.0),
        "",
    ),
];

/// The booth on each of the four sidewalks, shut. The upper one and the two of a street running up show their
/// front, and the lower one its back.
const BOOTHS: &[(sidewalk_filling::Place, Row)] = &[
    (
        sidewalk_filling::Place::Upper,
        (
            "hut_upper",
            Vec2::new(37.0, 97.0),
            Vec2::new(74.0, 35.0),
            "",
        ),
    ),
    (
        sidewalk_filling::Place::Lower,
        (
            "hut_lower",
            Vec2::new(37.0, 70.0),
            Vec2::new(73.0, 35.0),
            "",
        ),
    ),
    (
        sidewalk_filling::Place::Left,
        ("hut_left", Vec2::new(42.0, 92.0), Vec2::new(70.0, 29.0), ""),
    ),
    (
        sidewalk_filling::Place::Right,
        (
            "hut_right",
            Vec2::new(42.0, 92.0),
            Vec2::new(67.0, 29.0),
            "",
        ),
    ),
];

/// The same booths with the door open. The lower one's door is on the road's side, out of sight behind it.
const BOOTHS_OPEN: &[(sidewalk_filling::Place, Row)] = &[
    (
        sidewalk_filling::Place::Upper,
        (
            "hut_upper_open",
            Vec2::new(39.0, 97.0),
            Vec2::new(74.0, 35.0),
            "hut_upper",
        ),
    ),
    (
        sidewalk_filling::Place::Left,
        (
            "hut_left_open",
            Vec2::new(42.0, 92.0),
            Vec2::new(70.0, 29.0),
            "hut_left",
        ),
    ),
    (
        sidewalk_filling::Place::Right,
        (
            "hut_right_open",
            Vec2::new(42.0, 92.0),
            Vec2::new(67.0, 29.0),
            "hut_right",
        ),
    ),
];

/// The boom from lowered to raised, over the road of a street running up the screen.
const BOOMS_UP: &[Row] = &[
    (
        "boom_up_0",
        Vec2::new(75.0, 57.0),
        Vec2::new(90.0, 17.0),
        "",
    ),
    (
        "boom_up_1",
        Vec2::new(75.0, 57.0),
        Vec2::new(101.0, 17.0),
        "",
    ),
    (
        "boom_up_2",
        Vec2::new(75.0, 91.0),
        Vec2::new(102.0, 17.0),
        "",
    ),
    (
        "boom_up_3",
        Vec2::new(75.0, 118.0),
        Vec2::new(89.0, 17.0),
        "",
    ),
    (
        "boom_up_4",
        Vec2::new(75.0, 130.0),
        Vec2::new(89.0, 17.0),
        "",
    ),
    (
        "boom_up_5",
        Vec2::new(75.0, 132.0),
        Vec2::new(89.0, 17.0),
        "",
    ),
];

/// The same over the road of a street running across.
const BOOMS_ACROSS: &[Row] = &[
    (
        "boom_across_0",
        Vec2::new(20.0, 99.0),
        Vec2::new(45.0, 66.0),
        "",
    ),
    (
        "boom_across_1",
        Vec2::new(20.0, 99.0),
        Vec2::new(45.0, 66.0),
        "",
    ),
    (
        "boom_across_2",
        Vec2::new(20.0, 99.0),
        Vec2::new(67.0, 66.0),
        "",
    ),
    (
        "boom_across_3",
        Vec2::new(20.0, 128.0),
        Vec2::new(87.0, 66.0),
        "",
    ),
    (
        "boom_across_4",
        Vec2::new(20.0, 172.0),
        Vec2::new(96.0, 66.0),
        "",
    ),
    (
        "boom_across_5",
        Vec2::new(20.0, 188.0),
        Vec2::new(98.0, 66.0),
        "",
    ),
];

/// Whose roadblocks stand on `day`.
pub fn force_on(day: i64) -> Force {
    if day >= ARMY_FROM_DAY {
        Force::Army
    } else {
        Force::Police
    }
}

/// The picture of `of_it` on a street running up the screen where `runs_up`. The army's two sidewalks have the
/// same one.
pub fn piece(force: Force, of_it: Piece, runs_up: bool) -> Picture {
    let whose = match force {
        Force::Police => "police",
        Force::Army => "army",
    };
    let part = match (of_it, force) {
        (Piece::Sidewalk, _) | (Piece::SidewalkBeyond, Force::Army) => "sidewalk",
        (Piece::SidewalkBeyond, Force::Police) => "sidewalk_beyond",
        (Piece::Alley, _) => "alley",
        (Piece::RoadOpen, _) => "road_open",
        (Piece::Road, _) => "road",
    };
    let way = if runs_up { "up" } else { "across" };
    let named = format!("{whose}_{part}_{way}");
    PIECES
        .iter()
        .find(|row| row.0 == named)
        .map(of_row)
        .expect("the kit has a picture for every force, part and way")
}

/// The booth on `place`, its door open where it is and shows, its lamps lit where there is power.
///
/// Where a caller has none of its own: `open` is `false`, `powered` is `true`.
pub fn booth(place: sidewalk_filling::Place, open: bool, powered: bool) -> Picture {
    let shut = BOOTHS.iter().find(|(where_it_is, _)| *where_it_is == place);
    let opened = BOOTHS_OPEN
        .iter()
        .find(|(where_it_is, _)| *where_it_is == place);
    let its = if open && opened.is_some() {
        opened
    } else {
        shut
    };
    let its = its
        .map(|(_, row)| of_row(row))
        .expect("every place has a booth");
    if powered { its } else { its.without_power() }
}

/// How many pictures a boom's arm takes from lowered (0) to raised (the last).
pub fn boom_steps() -> i64 {
    BOOMS_UP.len() as i64
}

/// The boom at `step`, over the road of a street running up the screen where `runs_up`, its lamps lit where
/// there is power.
///
/// Where a caller has none of its own: `powered` is `true`.
pub fn boom(runs_up: bool, step: i64, powered: bool) -> Picture {
    let steps: &[Row] = if runs_up { BOOMS_UP } else { BOOMS_ACROSS };
    // A step below zero counts from the end, as an index of the old list does.
    let at = if step < 0 {
        steps.len() as i64 + step
    } else {
        step
    };
    let its = usize::try_from(at)
        .ok()
        .and_then(|at| steps.get(at))
        .map(of_row)
        .expect("a boom is asked for by a step it has");
    if powered { its } else { its.without_power() }
}

/// Every picture a row drawn as `look` can show, whichever force's it is; empty for a look that is drawn
/// another way.
pub fn drawn_as(look: event_def::Look) -> Vec<Picture> {
    let mut found: Vec<Picture> = Vec::new();
    if matches!(
        look,
        event_def::Look::Roadblock | event_def::Look::ClosingRoadblock
    ) {
        found.extend(PIECES.iter().map(of_row));
    } else if look == event_def::Look::CheckpointHut {
        found.extend(BOOTHS.iter().map(|(_, row)| of_row(row)));
        found.extend(BOOTHS_OPEN.iter().map(|(_, row)| of_row(row)));
        let dark: Vec<Picture> = found.iter().map(Picture::without_power).collect();
        found.extend(dark);
    } else if look == event_def::Look::CheckpointGate {
        found.extend(BOOMS_UP.iter().chain(BOOMS_ACROSS).map(of_row));
        let dark: Vec<Picture> = found.iter().map(Picture::without_power).collect();
        found.extend(dark);
    }
    found
}

/// The picture that stands for a row drawn as `look` at any size, in a thought or a badge, for a roadblock of
/// `force`: the open one is told by a sidewalk's barrier and the closing one by the road's with its sign.
///
/// Where a caller has none of its own: `force` is `Force::Police`.
pub fn icon(look: event_def::Look, force: Force) -> String {
    if look == event_def::Look::Roadblock {
        piece(force, Piece::Sidewalk, true).picture()
    } else if look == event_def::Look::ClosingRoadblock {
        piece(force, Piece::Road, true).picture()
    } else if look == event_def::Look::CheckpointHut {
        booth(sidewalk_filling::Place::Upper, false, true).picture()
    } else if look == event_def::Look::CheckpointGate {
        boom(true, 0, true).picture()
    } else {
        String::new()
    }
}

/// One picture of the kit.
#[derive(Clone, Debug)]
pub struct Picture {
    named: String,
    middle: Vec2,
    middle_of_the_shadow: Vec2,
    shadow_named: String,
}

impl Picture {
    /// Where a caller has none of its own: `shadow_of` is `""`.
    pub fn new(
        named: &'static str,
        on_the_picture: Vec2,
        on_the_shadow: Vec2,
        shadow_of: &'static str,
    ) -> Self {
        let shadow = if shadow_of.is_empty() {
            named
        } else {
            shadow_of
        };
        Self {
            named: format!("{FOLDER}{named}"),
            middle: on_the_picture,
            middle_of_the_shadow: on_the_shadow,
            shadow_named: format!("{FOLDER}{shadow}_shadow"),
        }
    }

    pub fn picture(&self) -> String {
        self.named.clone()
    }

    /// The same one with its lamps out, for a city with no power: a booth or a boom, whose shadow is the same.
    pub fn without_power(&self) -> Self {
        Self {
            named: format!("{}_dark", self.named),
            ..self.clone()
        }
    }

    pub fn shadow(&self) -> String {
        self.shadow_named.clone()
    }

    /// The point of its canvas, from the top left, that lies on the middle of its ground.
    pub fn middle(&self) -> Vec2 {
        self.middle
    }

    /// The same point of its shadow's canvas.
    pub fn middle_of_the_shadow(&self) -> Vec2 {
        self.middle_of_the_shadow
    }
}

#[cfg(test)]
mod tests;
