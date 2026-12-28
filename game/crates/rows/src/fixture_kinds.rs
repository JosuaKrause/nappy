//! **What each kind of street fixture is, one row a kind** (`Row`): how large its foot is, how it stands behind
//! the road, whether it has a body, what it hides, how many of it a city has, and, for a kind that is drawn,
//! which picture it is drawn as for the way it faces and which long shadow it casts. The placers that site a
//! fixture (`StreetFixturePlan`, `StreetSpots`) and the node that draws it (`FixtureSprite`) read the one row,
//! so the foot that is kept clear and the foot that is drawn are one size.
//!
//! **Which kinds the game lays is `laid()`**, and a kind's site is there whether or not it is laid: laying one
//! more moves nothing that stood.
//!
//! **Data, with no scene**: the pictures are named and never loaded, so the placer asks it with no page of the
//! atlas there. A street tree has no row: its sizes are `TreePictures`'. A foot is given as it lies on the
//! screen on a street running across and on one running up, where the same thing turned a quarter is as long as
//! the camera shows it.
//!
//! Replaces `src/city/fixture_kinds.gd`.

use crate::fixture;
use base::{Cell, OrderedMap, Vec2};

/// The kinds the game lays. A step that shows a kind adds it here; a suite or a probe hands in every kind.
const LAID: &[fixture::Kind] = &[
    fixture::Kind::StreetTree,
    fixture::Kind::StreetLamp,
    fixture::Kind::TrafficLight,
    fixture::Kind::WalkLight,
];

/// The word of each way in a picture's name: down the screen is south, toward the viewer.
pub const WORDS: &[(Cell, &str)] = &[
    (Cell::DOWN, "south"),
    (Cell::RIGHT, "east"),
    (Cell::UP, "north"),
    (Cell::LEFT, "west"),
];

/// Where the ground under a street lamp's head lies from its foot, for the way its arm reaches: the head hangs
/// 17 px out over the side it faces, seen as 17 across the screen and 11 up or down it, where the pictures show
/// it.
const LAMP_LIGHT_ON_GROUND: &[(Cell, Vec2)] = &[
    (Cell::DOWN, Vec2::new(0.0, 11.0)),
    (Cell::RIGHT, Vec2::new(17.0, 0.0)),
    (Cell::UP, Vec2::new(0.0, -11.0)),
    (Cell::LEFT, Vec2::new(-17.0, 0.0)),
];

/// Where the middle of a street lamp's foot lies on its picture of each way.
const LAMP_FEET: &[(Cell, Vec2)] = &[
    (Cell::DOWN, Vec2::new(9.0, 82.0)),
    (Cell::RIGHT, Vec2::new(9.0, 86.0)),
    (Cell::UP, Vec2::new(9.0, 93.0)),
    (Cell::LEFT, Vec2::new(26.0, 86.0)),
];

/// How near the road a thing at the curb stands, in px: the near face of its foot this far behind the road's
/// edge.
const BEHIND_THE_ROAD: f64 = 6.0;

/// How far behind the road's edge the middle of a bin's foot lies, so that its trash lies on the sidewalk.
const BINS_MIDDLE_BEHIND: f64 = 14.0;

/// How far a box as high as a mailbox covers behind it.
const HIDDEN_BEHIND_A_BOX: f64 = 20.0;

/// The kinds the game lays.
pub fn laid() -> Vec<fixture::Kind> {
    LAID.to_vec()
}

/// The row of `kind`, or `None` for a kind that has none, a street tree. Made anew for whoever asks, so a
/// reader that asks it often keeps the one it got. **Each foot is what the kind's picture covers below her
/// head.**
pub fn of(kind: fixture::Kind) -> Option<Row> {
    match kind {
        fixture::Kind::StreetLamp | fixture::Kind::SideLamp => Some(street_lamp()),
        fixture::Kind::TrafficLight | fixture::Kind::WalkLight => Some(Row::new(
            Vec2::new(10.0, 6.0),
            Vec2::new(10.0, 6.0),
            BEHIND_THE_ROAD,
        )),
        fixture::Kind::Hydrant => Some(body(Vec2::new(50.0, 10.0), Vec2::new(15.0, 32.0), 50, 0.0)),
        fixture::Kind::Mailbox => Some(body(
            Vec2::new(15.0, 10.0),
            Vec2::new(16.0, 10.0),
            25,
            HIDDEN_BEHIND_A_BOX,
        )),
        fixture::Kind::RelayBox => Some(body(
            Vec2::new(15.0, 9.0),
            Vec2::new(14.0, 10.0),
            12,
            HIDDEN_BEHIND_A_BOX,
        )),
        fixture::Kind::NewsBoxes => Some(body(
            Vec2::new(36.0, 7.0),
            Vec2::new(11.0, 23.0),
            0,
            HIDDEN_BEHIND_A_BOX,
        )),
        fixture::Kind::BikeStand => Some(body(Vec2::new(24.0, 3.0), Vec2::new(4.0, 16.0), 43, 0.0)),
        fixture::Kind::Bicycle => Some(body(Vec2::new(44.0, 8.0), Vec2::new(12.0, 28.0), 0, 0.0)),
        fixture::Kind::Bin => {
            let mut bin = body(Vec2::new(15.0, 10.0), Vec2::new(15.0, 10.0), 50, 0.0);
            bin.behind_across = BINS_MIDDLE_BEHIND - 5.0;
            bin.behind_up = BINS_MIDDLE_BEHIND - 7.5;
            Some(bin)
        }
        fixture::Kind::StreetTree => None,
    }
}

/// One kind's row: values set once and read through their methods.
#[derive(Clone, Debug)]
pub struct Row {
    /// Starts as `Vec2::ZERO`.
    foot_across: Vec2,
    /// Starts as `Vec2::ZERO`.
    foot_up: Vec2,
    /// Starts as `0.0`.
    behind_across: f64,
    /// Starts as `0.0`.
    behind_up: f64,
    /// Starts as `false`.
    has_a_body: bool,
    /// Starts as `0.0`.
    hides: f64,
    /// Starts as `0`.
    how_many: i64,
    /// Starts as `""`.
    picture: &'static str,
    /// Starts as `""`.
    lit_picture: &'static str,
    /// Starts as `""`.
    glass_picture: &'static str,
    /// Starts as `""`.
    ground_light: &'static str,
    on_ground: OrderedMap<Cell, Vec2>,
    feet: OrderedMap<Cell, Vec2>,
    /// Starts as `""`.
    shadow: &'static str,
    /// Starts as `Vec2::ZERO`.
    shadow_foot: Vec2,
}

impl Row {
    /// A kind whose foot is `foot_across` px on the screen on a street running across and `foot_up` on one
    /// running up, its near face `behind_the_road` px behind the edge of the road.
    pub fn new(foot_across: Vec2, foot_up: Vec2, behind_the_road: f64) -> Self {
        Self {
            foot_across,
            foot_up,
            behind_across: behind_the_road,
            behind_up: behind_the_road,
            has_a_body: false,
            hides: 0.0,
            how_many: 0,
            picture: "",
            lit_picture: "",
            glass_picture: "",
            ground_light: "",
            on_ground: OrderedMap::new(),
            feet: OrderedMap::new(),
            shadow: "",
            shadow_foot: Vec2::ZERO,
        }
    }

    /// **A kind that is drawn**: as the region `picture`, casting the region `shadow`, each with `%s` where the
    /// word of the way it faces goes; `feet` is where the middle of the foot lies on the picture of each way,
    /// and `shadow_foot` where it lies on every shadow, in px from the top left corner. Answers the row, for
    /// the one that makes it.
    pub fn drawn_as(
        self,
        picture: &'static str,
        feet: &OrderedMap<Cell, Vec2>,
        shadow: &'static str,
        shadow_foot: Vec2,
    ) -> Self {
        let mut row = self;
        row.picture = picture;
        row.feet = copy_of(feet);
        row.shadow = shadow;
        row.shadow_foot = shadow_foot;
        row
    }

    /// **A kind that lights up**: lit, it is drawn as `lit_picture`, with `glass_picture` (the lit glass alone,
    /// on the same canvas) over it in its own color, each with `%s` for the way's word, and it lays the region
    /// `ground_light` on the ground, its middle `on_ground` px from the fixture's place for each way, which is
    /// under its head and not under its foot. Answers the row, for the one that makes it.
    pub fn lights_up(
        self,
        lit_picture: &'static str,
        glass_picture: &'static str,
        ground_light: &'static str,
        on_ground: &OrderedMap<Cell, Vec2>,
    ) -> Self {
        let mut row = self;
        row.lit_picture = lit_picture;
        row.glass_picture = glass_picture;
        row.ground_light = ground_light;
        row.on_ground = copy_of(on_ground);
        row
    }

    /// Whether it lights up (`lights_up()`): only then does it have a lit picture, a glass and a light.
    pub fn has_a_light(&self) -> bool {
        !self.ground_light.is_empty()
    }

    /// The ground its foot covers on the screen, on a street running up the screen where `runs_up` and across
    /// it where not, in px.
    pub fn foot(&self, runs_up: bool) -> Vec2 {
        if runs_up {
            self.foot_up
        } else {
            self.foot_across
        }
    }

    /// The ground between the edge of the road and the near face of the foot, in px.
    pub fn behind_the_road(&self, runs_up: bool) -> f64 {
        if runs_up {
            self.behind_up
        } else {
            self.behind_across
        }
    }

    /// Whether she and everybody else go round it: true for what is wider than a post and stands at her height.
    pub fn has_a_body(&self) -> bool {
        self.has_a_body
    }

    /// How far up the screen from its foot its picture covers whoever stands there, in px; `0` where it hides
    /// nobody.
    pub fn hides(&self) -> f64 {
        self.hides
    }

    /// **How many of it a city has**, a start value: the number of mailboxes and relay mailboxes, which are
    /// counted out, and for a hydrant, a stand and a bin, which a spot draws, its weight among the three. `0`
    /// for the others, whose number follows from the streets or from another kind's.
    pub fn how_many(&self) -> i64 {
        self.how_many
    }

    /// The region it is drawn as, turned toward `way`, lit or not; lit only for a kind that lights up.
    ///
    /// Where a caller has none of its own: `lit` is `false`.
    pub fn picture(&self, way: Cell, lit: bool) -> String {
        named(if lit { self.lit_picture } else { self.picture }, way)
    }

    /// The region of its lit glass alone, turned toward `way`.
    pub fn glass(&self, way: Cell) -> String {
        named(self.glass_picture, way)
    }

    /// The region of the light it lays on the ground, one for every way.
    pub fn ground_light(&self) -> &'static str {
        self.ground_light
    }

    /// Where the middle of that light lies, in px from the fixture's place, turned toward `way`.
    pub fn light_on_ground(&self, way: Cell) -> Vec2 {
        *self
            .on_ground
            .get(&way)
            .expect("only a kind that lights up is asked, turned one of the four ways")
    }

    /// Where the middle of its foot lies on that picture, in px from the picture's top left corner.
    pub fn foot_on_picture(&self, way: Cell) -> Vec2 {
        *self
            .feet
            .get(&way)
            .expect("only a drawn kind is asked, turned one of the four ways")
    }

    /// The region of the long shadow it casts, turned toward `way`.
    pub fn shadow(&self, way: Cell) -> String {
        named(self.shadow, way)
    }

    /// Where the middle of its foot lies on a shadow's picture, in px from the top left corner.
    pub fn foot_on_shadow(&self) -> Vec2 {
        self.shadow_foot
    }
}

/// The name of `template` turned toward `way`, the word of the way where its `%s` is.
fn named(template: &str, way: Cell) -> String {
    let (_, word) = WORDS
        .iter()
        .find(|(of, _)| *of == way)
        .expect("a drawn kind is turned one of the four ways");
    template.replace("%s", word)
}

/// A table of the four ways as the ordered map a row holds.
fn by_way(table: &[(Cell, Vec2)]) -> OrderedMap<Cell, Vec2> {
    let mut map = OrderedMap::new();
    for &(way, at) in table {
        map.insert(way, at);
    }
    map
}

fn copy_of(map: &OrderedMap<Cell, Vec2>) -> OrderedMap<Cell, Vec2> {
    let mut copy = OrderedMap::new();
    for (&way, &at) in map.iter() {
        copy.insert(way, at);
    }
    copy
}

/// A kind with a body, `how_many` of it a city, its picture covering `hides` px behind it.
fn body(foot_across: Vec2, foot_up: Vec2, how_many: i64, hides: f64) -> Row {
    let mut row = Row::new(foot_across, foot_up, BEHIND_THE_ROAD);
    row.has_a_body = true;
    row.how_many = how_many;
    row.hides = hides;
    row
}

/// **The street lamp**: a foot of 12 by 8 px under a shaft that rises 83, its arm reaching out to the side it
/// faces. 6 px behind the road's edge it stands on the sidewalk's outer rim, where her path and the walkers'
/// lanes leave it beside them. No yellow or orange is in its dark picture, so it is not read as a mark; its
/// lit picture differs from it in the glass alone, on the same canvas, and the glass picture is those pixels
/// of it by themselves.
fn street_lamp() -> Row {
    Row::new(Vec2::new(12.0, 8.0), Vec2::new(12.0, 8.0), BEHIND_THE_ROAD)
        .drawn_as(
            "illustrated/street-fixtures/street_lamp_%s",
            &by_way(LAMP_FEET),
            "illustrated/long-shadows/street_lamp_%s",
            Vec2::new(69.0, 4.0),
        )
        .lights_up(
            "illustrated/street-fixtures/street_lamp_%s_lit",
            "illustrated/street-fixtures/street_lamp_%s_glass",
            "props/street_lamp_light",
            &by_way(LAMP_LIGHT_ON_GROUND),
        )
}

#[cfg(test)]
mod tests;
