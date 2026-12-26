//! What stands in a park, the pieces of its playground, and whether her way stays free past them.
//!
//! Replaces `src/city/playground.gd`, `src/city/park_furniture.gd`.

use crate::below::*;

use base::floats::{ceili, floori, maxf, minf, roundi};
use base::hash::hash_text;
use base::polygons::where_segments_cross;
use base::sort::sort_custom;
use rows::{park_bin, park_seat, park_things};

/// What a bench is among the things of a park.
const BENCH: &str = "bench";
const BUSH: &str = "bush";
const LAMP: &str = "park_lamp";

/// A playground's ground and what stands on it: how much ground it takes, where each piece's foot lies on it from
/// its corner, and where its floor is open on each side.
#[derive(Clone, Copy)]
struct Set {
    ground: Vec2,
    pieces: &'static [(&'static str, Vec2)],
    open: &'static [(Cell, f64)],
}

/// The playgrounds from the large one to the small: the first that fits is laid, else the last.
const SETS: [Set; 2] = [
    Set {
        ground: Vec2::new(256.0, 192.0),
        pieces: &[
            ("swing", Vec2::new(62.0, 52.0)),
            ("slide", Vec2::new(196.0, 52.0)),
            ("seesaw", Vec2::new(74.0, 150.0)),
            ("sandbox", Vec2::new(204.0, 150.0)),
        ],
        open: &[
            (Cell::LEFT, 90.0),
            (Cell::RIGHT, 90.0),
            (Cell::UP, 118.0),
            (Cell::DOWN, 137.0),
        ],
    },
    Set {
        ground: Vec2::new(96.0, 96.0),
        pieces: &[("swing", Vec2::new(48.0, 46.0))],
        open: &[
            (Cell::LEFT, 75.0),
            (Cell::RIGHT, 75.0),
            (Cell::UP, 48.0),
            (Cell::DOWN, 48.0),
        ],
    },
];

const IN_THE_SAND: [(Vec2, &str); 3] = [
    (Vec2::new(-21.0, 8.0), "east"),
    (Vec2::new(23.0, 10.0), "west"),
    (Vec2::new(1.0, -15.0), "south"),
];
/// From the swings' foot to who pushes the child on the western seat.
const BEHIND_THE_SEAT: Vec2 = Vec2::new(-15.0, -18.0);
/// From the slide's foot to its mat.
const MAT: Vec2 = Vec2::new(-48.0, 1.0);
const SWING_REACH: Vec2 = Vec2::new(60.0, 30.0);

const TREES_PER_BLOCK: f64 = 10.0;
const FEWEST_BENCHES: i64 = 3;
const BENCHES_PER_BLOCK: f64 = 1.5;
const MOST_BENCHES: i64 = 12;
/// The least between two benches along the paths, in a park and in a large one.
const APART: f64 = 90.0;
const APART_IN_A_LARGE_PARK: f64 = 150.0;
const BETWEEN_BENCHES: f64 = 40.0;
/// How many orders of picking are tried for a park that is left fewer benches than it is owed.
const BENCH_ORDERS: i32 = 40;
const ROUND_THE_PLACE: i64 = 1;
const ROUND_A_LARGE_PLACE: i64 = 4;
const ROUND_A_LARGE_PLAYGROUND: i64 = 3;
const ROUND_A_MIDDLE: i64 = 2;
const BED_OFF: f64 = 8.0;
const LAMP_OFF: f64 = 6.0;
const BIN_OFF: f64 = 4.0;
const MOST_BEDS: i64 = 4;
const BETWEEN_LAMPS: f64 = 190.0;
const LAST_LAMP_FROM_THE_EDGE: f64 = 10.0;
const LAST_LAMP_OFF: [f64; 4] = [LAMP_OFF, 14.0, 22.0, 30.0];
/// The height of a lamp's picture that its lantern takes.
const LANTERN: f64 = 24.0;
const PAST_A_BENCH: f64 = 10.0;
const BESIDE_A_BENCH: f64 = 8.0;
const WAYS_ROUND: i32 = 4;
/// How far apart the points are at which what hides a figure is looked at.
const LOOKED_AT: f64 = 4.0;
/// Places tried for the middle of the open lawn.
const PLACES_TRIED: f64 = 200.0;
const KEPT_OPEN: f64 = 0.6;
const WIDEST_LAWN: f64 = 140.0;
const IN_A_GROUP: (i64, i64) = (2, 5);
const GROUP_REACH: Vec2 = Vec2::new(58.0, 40.0);
const BETWEEN_GROUPS: f64 = 96.0;
const TRUNK_INSET: f64 = 16.0;
const BY_THE_EDGE: f64 = 0.75;
const EDGE_BAND: f64 = 80.0;
const OVER_THE_SIDEWALK: f64 = 24.0;
const GROUP_TRIES: f64 = 80.0;
const TREE_TRIES: i64 = 32;
const KINDS_BY_THE_EDGE: [&str; 5] = [
    "wood_pine",
    "park_oak",
    "wood_beech",
    "park_maple",
    "park_birch",
];
const KINDS_WITHIN: [&str; 4] = ["park_maple", "park_birch", "park_oak", "park_birch"];
const BUSHES: f64 = 0.4;

/// How one playground is laid out: which pieces stand on it and where, where the mat lies at the slide's end, where
/// the children are and where the floor is open. Told by its ground alone and held by the park's layout
/// (`ParkLayout.laid_out()`), so what draws the floor, what stands the pieces, where day 12's task is and who
/// stands the children all ask the same answer.
#[derive(Clone, Debug, PartialEq)]
pub struct Playground {
    pieces: Vec<PlayPiece>,
    corner: Vec2,
    open: OrderedMap<Cell, f64>,
}

impl Playground {
    /// How much ground a child at play takes, in px.
    pub const CHILDS_ROOM: Vec2 = Vec2::new(14.0, 26.0);

    /// The playground on `ground`, in px of the city.
    pub fn new(ground: Rect) -> Self {
        let small = SETS[SETS.len() - 1];
        let laid = SETS
            .iter()
            .find(|set| set.ground.x <= ground.size.x && set.ground.y <= ground.size.y)
            .copied()
            .unwrap_or(small);
        let corner = (ground.center() - laid.ground * 0.5).floor();
        Self {
            pieces: laid
                .pieces
                .iter()
                .map(|&(thing, at)| PlayPiece::new(thing, corner + at))
                .collect(),
            corner,
            open: laid.open.iter().copied().collect(),
        }
    }

    pub fn pieces(&self) -> &[PlayPiece] {
        &self.pieces
    }

    /// The middle of the foot of `thing`, INF where this playground has none.
    pub fn place_of(&self, thing: &str) -> Vec2 {
        self.pieces
            .iter()
            .find(|piece| piece.thing == thing)
            .map_or(Vec2::INF, |piece| piece.at)
    }

    /// The ground round the swings that day 12's task is touched on (`ResistanceDirector._shape_the_touch()`): the
    /// half axes of an ellipse round the middle of their foot. It is so much larger than the foot that her body is
    /// on it wherever the swings stop her, at their ends and corners too, where her stroller, pushed before her,
    /// holds her 22 px off; and it ends short of the middle of a path beside the playground.
    pub fn swing_reach() -> Vec2 {
        SWING_REACH
    }

    /// The middle of the light mat at the slide's end, where feet land; INF where there is no slide.
    pub fn mat(&self) -> Vec2 {
        self.place_of("slide") + MAT
    }

    /// Where along the side `side` of the ground, a unit step outward, the floor is open between the pieces, in px
    /// of the city.
    pub fn open_at(&self, side: Cell) -> f64 {
        let along = *self
            .open
            .get(&side)
            .expect("a playground is open on all four sides");
        along
            + if side.x == 0 {
                self.corner.x()
            } else {
                self.corner.y()
            }
    }

    /// Who swings is placed this far south of the ground under the seat, in px, so as to be drawn over the frame;
    /// the pictures lie that much further up.
    pub const BEFORE_THE_FRAME: Vec2 = Vec2::new(0.0, 1.0);

    /// Where children may kneel in the sandbox, those that come first to be filled first; none where there is no
    /// sandbox.
    pub fn children(&self) -> Vec<ChildSpot> {
        let sandbox = self.place_of("sandbox");
        if !sandbox.is_finite() {
            return Vec::new();
        }
        IN_THE_SAND
            .iter()
            .map(|&(off, way)| ChildSpot::new(sandbox + off, way, Play::InTheSand))
            .collect()
    }

    /// Where the two at the swings are, who swings and who pushes, both facing the viewer as the swings do. Neither
    /// is there without the other.
    pub fn at_the_swings(&self) -> [ChildSpot; 2] {
        let swings = self.place_of("swing");
        [
            ChildSpot::new(Self::seat_at(swings), "south", Play::Swings),
            ChildSpot::new(swings + BEHIND_THE_SEAT, "south", Play::Pushes),
        ]
    }

    /// Where who swings is placed on the swings whose foot has its middle at `swings`: under the western seat.
    pub fn seat_at(swings: Vec2) -> Vec2 {
        swings + (Vec2::new(-15.0, 0.0) + Self::BEFORE_THE_FRAME)
    }
}

/// What a child does at its place.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Play {
    InTheSand,
    Swings,
    Pushes,
}

/// One piece: its name in `ParkThings`, and the middle of its foot.
#[derive(Clone, Debug, PartialEq)]
pub struct PlayPiece {
    thing: String,
    at: Vec2,
}

impl PlayPiece {
    pub fn new(thing: &str, at: Vec2) -> Self {
        Self {
            thing: thing.to_string(),
            at,
        }
    }

    pub fn thing(&self) -> &str {
        &self.thing
    }

    pub fn at(&self) -> Vec2 {
        self.at
    }

    /// The ground it covers.
    pub fn foot(&self) -> Rect {
        foot_of(&self.thing, self.at)
    }
}

/// A place a child is at: where, the way it faces, and what it does there.
#[derive(Clone, Debug, PartialEq)]
pub struct ChildSpot {
    at: Vec2,
    way: String,
    play: Play,
}

impl ChildSpot {
    pub fn new(at: Vec2, way: &str, play: Play) -> Self {
        Self {
            at,
            way: way.to_string(),
            play,
        }
    }

    pub fn at(&self) -> Vec2 {
        self.at
    }

    pub fn way(&self) -> &str {
        &self.way
    }

    pub fn play(&self) -> Play {
        self.play
    }

    /// The room kept for the child here.
    pub fn room(&self) -> Rect {
        Rect::at(
            self.at - Playground::CHILDS_ROOM * Vec2::new(0.5, 1.0),
            Playground::CHILDS_ROOM,
        )
    }
}

/// What stands in one park, and where: its playground's pieces, its middle, its benches, its trash cans, flower
/// beds, lamps and trees, each where it has a reason to stand by the paths. Worked out once, when it is made, from
/// how the park is laid out (`ParkLayout`) and a number drawn from the city's seed; the city map holds one for each
/// park, so a park looks the same every morning.
#[derive(Clone, Debug)]
pub struct ParkFurniture {
    layout: ParkLayout,
    lots: f64,
    open_lawn_at: Vec2,
    open_lawn_reach: f64,
    benches: Vec<ParkStanding>,
    trees: Vec<ParkStanding>,
    /// The playground, none where the park has none, and its pieces.
    playground: Option<Playground>,
    pieces: Vec<ParkStanding>,
    /// What stands in the middle, none for nothing.
    middle: Option<ParkStanding>,
    bins: Vec<ParkStanding>,
    beds: Vec<ParkStanding>,
    lamps: Vec<ParkStanding>,
    /// Everything that stops her.
    solids: Vec<ParkStanding>,
    /// What everything placed later keeps off: the pictures of the pieces, the middle and the benches, and the room
    /// of the children at the playground.
    drawn: Vec<Rect>,
}

impl ParkFurniture {
    /// What the bin beside a bench is called among the things of a park.
    pub const BIN: &str = "bin";

    /// The grass between what is drawn of a bench and what is drawn of anything else.
    pub const ROOM: f64 = 4.0;

    /// The things of the park laid out as `layout`, drawn from `number`; `lots` is how many blocks' worth of ground
    /// it has, and `playground` its playground, none where it has none.
    pub fn new(
        layout: &ParkLayout,
        number: i64,
        lots: f64,
        playground: Option<&Playground>,
    ) -> Self {
        let pieces: Vec<ParkStanding> = playground.map_or_else(Vec::new, |ground| {
            ground
                .pieces
                .iter()
                .map(|piece| ParkStanding::new(piece.at, &piece.thing, None))
                .collect()
        });
        let mut furniture = Self {
            layout: layout.clone(),
            lots: maxf(1.0, lots),
            open_lawn_at: Vec2::ZERO,
            open_lawn_reach: 0.0,
            benches: Vec::new(),
            trees: Vec::new(),
            playground: playground.cloned(),
            solids: pieces.clone(),
            drawn: pieces.iter().map(ParkStanding::drawn).collect(),
            pieces,
            middle: None,
            bins: Vec::new(),
            beds: Vec::new(),
            lamps: Vec::new(),
        };
        if let Some(ground) = playground {
            furniture.drawn.extend(
                ground
                    .children()
                    .iter()
                    .chain(&ground.at_the_swings())
                    .map(ChildSpot::room),
            );
        }
        if !layout.middle().is_empty() {
            let middle = ParkStanding::new(layout.paths().meets(), layout.middle(), None);
            furniture.solids.push(middle.clone());
            furniture.middle = Some(middle);
        }
        furniture.find_the_open_lawn();
        furniture.stand_the_benches(&mut stream("benches", number));
        furniture.stand_the_lamps(&mut stream("lamps", number));
        furniture.stand_the_bins();
        furniture.lay_the_beds(&mut stream("beds", number));
        furniture.plant_the_trees(&mut stream("trees", number));
        furniture
    }

    pub fn benches(&self) -> &[ParkStanding] {
        &self.benches
    }

    /// The playground, whose pieces are among `others()`; none for a park without one.
    pub fn playground(&self) -> Option<&Playground> {
        self.playground.as_ref()
    }

    /// The playground's pieces, among `others()` too.
    pub fn pieces(&self) -> &[ParkStanding] {
        &self.pieces
    }

    /// What stands beside the benches and the trees: the playground's pieces, the middle, the trash cans, the beds
    /// and the lamps.
    pub fn others(&self) -> Vec<ParkStanding> {
        let mut found = self.pieces.clone();
        found.extend(self.middle.iter().cloned());
        found.extend(self.bins.iter().cloned());
        found.extend(self.beds.iter().cloned());
        found.extend(self.lamps.iter().cloned());
        found
    }

    /// Everything that stops her: the playground's pieces, the middle, the benches, the trash cans, the beds and
    /// the trees' trunks.
    pub fn solids(&self) -> &[ParkStanding] {
        &self.solids
    }

    pub fn trees(&self) -> &[ParkStanding] {
        &self.trees
    }

    /// The trees that stand clear of a fence `depth` px deep round the park's edge.
    pub fn trees_within_a_fence(&self, depth: f64) -> Vec<ParkStanding> {
        let inside = self.layout.lawn().grow(-TRUNK_INSET - depth);
        self.trees
            .iter()
            .filter(|tree| inside.has_point(tree.at))
            .cloned()
            .collect()
    }

    /// What is drawn of everything that stands here, with the room of the children at the playground, and of a lamp
    /// the ground of its foot: its shaft hides nobody.
    pub fn pictures(&self) -> Vec<Rect> {
        let mut found = self.drawn.clone();
        found.extend(self.trees.iter().map(ParkStanding::drawn));
        found.extend(self.lamps.iter().map(|lamp| lamp.foot().grow(Self::ROOM)));
        found
    }

    /// Whether what is drawn over `ground` stands clear of the gravel, the playground and everything that stands
    /// here.
    pub fn is_free(&self, ground: Rect) -> bool {
        self.layout.is_clear(ground)
            && !self.pictures().iter().any(|drawn| drawn.intersects(ground))
    }

    /// Whether something solid `reach` px to each side of `at` leaves her way between itself and everything solid
    /// that stands here; what has no body, `reach` zero, narrows no way and only stands off it. A lamp narrows none
    /// either, and nothing stands on one.
    pub fn leaves_her_way(&self, at: Vec2, reach: f64) -> bool {
        let room = if reach > 0.0 {
            reach + ParkLayout::HER_WAY
        } else {
            PAST_A_BENCH
        };
        self.solids
            .iter()
            .all(|thing| !thing.foot().grow(room).has_point(at))
            && self
                .lamps
                .iter()
                .all(|lamp| !lamp.foot().grow(reach + PAST_A_BENCH).has_point(at))
    }

    /// How much of a figure is hidden behind the trees and what stands in the middle, from 0 to 1: the share of
    /// `figure`, how wide and how high somebody is drawn, standing with their feet at `at`, that lies behind those
    /// nearer the viewer. A fountain and a statue hide all their pictures lie over. Read at a point every
    /// `LOOKED_AT` px.
    pub fn share_hidden(&self, at: Vec2, figure: Vec2) -> f64 {
        let seen = Rect::at(at - figure * Vec2::new(0.5, 1.0), figure);
        let before: Vec<&ParkStanding> = self
            .trees
            .iter()
            .filter(|tree| tree.at.y > at.y && tree.drawn().intersects(seen))
            .collect();
        let middle = match &self.middle {
            Some(middle) if middle.at.y > at.y => middle.drawn(),
            Some(_) | None => Rect::default(),
        };
        if before.is_empty() && !middle.intersects(seen) {
            return 0.0;
        }
        let points = (figure / LOOKED_AT).ceil();
        let mut hidden = 0;
        for row in 0..points.y as i64 {
            for column in 0..points.x as i64 {
                let point = seen.position
                    + (Vec2::new(column as f64, row as f64) + Vec2::ONE * 0.5) * figure / points;
                if middle.has_point(point)
                    || before
                        .iter()
                        .any(|tree| park_things::tree_covers(&tree.thing, point - tree.at))
                {
                    hidden += 1;
                }
            }
        }
        f64::from(hidden) / (points.x() * points.y())
    }

    /// The walk from `from` to `to` led round what stands here: the points to go by, `to` the last of them. Who
    /// sits gets up to the front of their own bench first, so nobody walks through a back rest. Asked for people
    /// the navigator does not know these things of, since it reads the ground tile by tile and a bench is a third
    /// of a tile deep.
    pub fn way_round_what_stands(&self, from: Vec2, to: Vec2) -> Vec<Vec2> {
        self.led_round(from, to, WAYS_ROUND)
    }

    /// Whether `ground` reaches onto the open lawn.
    pub fn is_on_the_open_lawn(&self, ground: Rect) -> bool {
        self.open_lawn_at
            .distance_to(self.open_lawn_at.clamp(ground.position, ground.end()))
            < self.open_lawn_reach
    }
}

/// The places offered to the benches, by what lies before them.
#[derive(Default)]
struct Offered {
    by_the_playground: Vec<ParkStanding>,
    by_the_place: Vec<ParkStanding>,
    by_a_path: Vec<ParkStanding>,
}

impl Offered {
    /// Every place, in the order a bench still owed is looked for: by the place, the playground, then a path.
    fn anywhere(&self) -> Vec<ParkStanding> {
        let mut anywhere = self.by_the_place.clone();
        anywhere.extend(self.by_the_playground.iter().cloned());
        anywhere.extend(self.by_a_path.iter().cloned());
        anywhere
    }
}

/// One thing that stands: the middle of its foot, and what it is, by its name in `ParkThings.FEET`, or `BIN`.
#[derive(Clone, Debug, PartialEq)]
pub struct ParkStanding {
    at: Vec2,
    thing: String,
    /// Which way it faces: a bench by the names of `rows::park_seat::FACES`. None for what faces nowhere.
    way: Option<String>,
    /// The foot of the trash can that stands at a bench's end, which is walked round with it; empty for none.
    with: Rect,
}

impl ParkStanding {
    /// Which way somebody sits on it and which picture it has; none for what faces nowhere. A bench's `foot()` is by it.
    pub fn way(&self) -> Option<&str> {
        self.way.as_deref()
    }

    pub fn new(at: Vec2, thing: &str, way: Option<&str>) -> Self {
        Self {
            at,
            thing: thing.to_string(),
            way: way.map(str::to_string),
            with: Rect::default(),
        }
    }

    pub fn at(&self) -> Vec2 {
        self.at
    }

    pub fn thing(&self) -> &str {
        &self.thing
    }

    /// The ground its foot stands on.
    pub fn foot(&self) -> Rect {
        match &self.way {
            Some(way) if self.thing == BENCH => {
                let foot = park_seat::foot(way);
                Rect::at(self.at + foot.position, foot.size)
            }
            Some(_) | None => foot_of(&self.thing, self.at),
        }
    }

    /// Whether it is too high for whoever chases her to run over: a fountain, a statue and a slide. He runs between
    /// the swings' legs.
    pub fn stops_a_chaser(&self) -> bool {
        matches!(self.thing.as_str(), "fountain" | "statue" | "slide")
    }

    /// The tiles of `grid` its foot covers, as what a day stands covers its own (`GroundShape.tiles_under()`); its
    /// foot is wider than deep.
    pub fn tiles_under(&self, grid: &TileGrid) -> Vec<Cell> {
        let ground = self.foot();
        GroundShape::segment(
            (ground.size.x() - ground.size.y()) * 0.5,
            ground.size.y() * 0.5,
        )
        .tiles_under(grid, ground.center(), Vec2::RIGHT)
    }

    /// The ground somebody walks round: its foot, and with it what stands so near that nobody goes between.
    pub fn walked_round(&self) -> Rect {
        let foot = self.foot();
        if self.with.has_area() {
            foot.merge(self.with)
        } else {
            foot
        }
    }

    /// What it is drawn over.
    pub fn drawn(&self) -> Rect {
        let drawn = match &self.way {
            Some(way) if self.thing == BENCH => park_seat::drawn(way),
            Some(_) | None if self.thing == ParkFurniture::BIN => park_bin::drawn(),
            Some(_) | None if park_things::TREES.contains(&self.thing.as_str()) => {
                park_things::tree_drawn(&self.thing)
            }
            Some(_) | None => park_things::drawn(&self.thing),
        };
        Rect::at(self.at + drawn.position, drawn.size)
    }
}

/// The ground the foot of `thing` stands on at `at`, for everything but a bench.
fn foot_of(thing: &str, at: Vec2) -> Rect {
    let foot = if thing == ParkFurniture::BIN {
        park_bin::FOOT
    } else {
        park_things::FEET
            .iter()
            .find(|(name, _)| *name == thing)
            .expect("a thing of a park with a foot")
            .1
    };
    Rect::at(at + foot.position, foot.size)
}

/// The draws of one kind of thing in the park: each kind has its own, so that one kind's number does not move
/// another's places.
fn stream(what: &str, number: i64) -> Random {
    Random::new(hash_text(&format!("park_furniture:{what}:{number}")))
}

fn face_of(way: Option<&str>) -> Vec2 {
    park_seat::FACES
        .iter()
        .find(|(name, _)| Some(*name) == way)
        .expect("a bench faces one of the four ways")
        .1
}

fn pick_one(rng: &mut Random, things: &mut Vec<ParkStanding>) -> ParkStanding {
    let at = rng.randi_range(0, things.len() as i64 - 1) as usize;
    things.remove(at)
}

fn lies_over(pictures: &[Rect], ground: Rect) -> bool {
    let roomy = ground.grow(ParkFurniture::ROOM);
    pictures.iter().any(|other| other.intersects(roomy))
}

fn lantern_of(lamp: &ParkStanding) -> Rect {
    let drawn = lamp.drawn();
    Rect::at(drawn.position, Vec2::new(drawn.size.x(), LANTERN))
}

fn corners_of(ground: Rect) -> [Vec2; 4] {
    let end = ground.end();
    [
        ground.position,
        Vec2::new(end.x(), ground.position.y()),
        end,
        Vec2::new(ground.position.x(), end.y()),
    ]
}

/// Whether a straight walk from `from` to `to` comes near `thing`.
fn comes_near(thing: &ParkStanding, from: Vec2, to: Vec2) -> bool {
    let foot = thing.walked_round();
    // A walk whose own box stays clear of the foot comes near none of its edges, and most do.
    if !Rect::at(from, to - from)
        .abs()
        .grow(BESIDE_A_BENCH + 1.0)
        .intersects(foot)
    {
        return false;
    }
    if foot.has_point(from) {
        return true;
    }
    let near = foot.grow(BESIDE_A_BENCH);
    let corners = corners_of(if near.has_point(from) || near.has_point(to) {
        foot
    } else {
        near
    });
    (0..corners.len()).any(|number| {
        where_segments_cross(from, to, corners[number], corners[(number + 1) % 4]).is_some()
    })
}

/// Where somebody who sits on `thing` gets up to.
fn in_front_of(thing: &ParkStanding) -> Vec2 {
    let way = if thing.thing == BENCH {
        thing.way()
    } else {
        Some(park_seat::SOUTH)
    };
    let ahead = face_of(way);
    let foot = thing.foot();
    foot.center() + ahead * (ahead.dot(foot.size).abs() * 0.5 + PAST_A_BENCH)
}

fn round_the_corners(thing: &ParkStanding, from: Vec2, to: Vec2) -> Vec<Vec2> {
    let corners = corners_of(thing.walked_round().grow(PAST_A_BENCH));
    let mut best = Vec::new();
    let mut shortest = f64::INFINITY;
    for first in 0..corners.len() {
        for turn in [0, 1, -1] {
            let mut by = vec![corners[first]];
            if turn != 0 {
                by.push(corners[(first as i64 + turn).rem_euclid(4) as usize]);
            }
            let last = by[by.len() - 1];
            if comes_near(thing, from, by[0]) || comes_near(thing, last, to) {
                continue;
            }
            let length = from.distance_to(by[0]) + by[0].distance_to(last) + last.distance_to(to);
            if length < shortest {
                shortest = length;
                best = by;
            }
        }
    }
    best
}

/// The box that holds everything a group of the kinds of `sorts` round `middle` can cover.
fn reach_of_a_group(middle: Vec2, sorts: &[&str]) -> Rect {
    let mut covered = park_things::tree_drawn(sorts[0]);
    for kind in sorts {
        covered = covered
            .merge(park_things::tree_drawn(kind))
            .merge(foot_of(kind, Vec2::ZERO));
    }
    // A px more than the group reaches, for the rounding of a place.
    let out = GROUP_REACH + Vec2::ONE;
    Rect::at(middle - out + covered.position, out * 2.0 + covered.size)
}

/// Tries `GROUP_TRIES` places a block on `lawn`, of `lots` blocks, for groups of trees, each at least `BETWEEN_GROUPS` from every group that stands:
/// by the edge all of them, farther in one in four. `plant` plants a group of the kinds it is handed at a place and
/// answers whether one tree of it stands and whether the park now has all the trees it is owed, which ends the
/// search.
fn seek_places_for_groups(
    rng: &mut Random,
    lawn: Rect,
    lots: f64,
    mut plant: impl FnMut(&mut Random, Vec2, &'static [&'static str]) -> (bool, bool),
) {
    let mut middles: Vec<Vec2> = Vec::new();
    let mut tried = 0.0;
    let mut is_full = false;
    while !is_full && tried < GROUP_TRIES * lots {
        tried += 1.0;
        let x = rng.randf_range(lawn.position.x(), lawn.end().x());
        let y = rng.randf_range(lawn.position.y(), lawn.end().y());
        let at = Vec2::new(x, y);
        let is_by_the_edge = !lawn.grow(-EDGE_BAND).has_point(at);
        if !is_by_the_edge && rng.randf() < BY_THE_EDGE {
            continue;
        }
        if middles
            .iter()
            .any(|other| other.distance_to(at) < BETWEEN_GROUPS)
        {
            continue;
        }
        let kinds: &'static [&'static str] = if is_by_the_edge {
            &KINDS_BY_THE_EDGE
        } else {
            &KINDS_WITHIN
        };
        let (stood, full) = plant(rng, at, kinds);
        is_full = full;
        if stood {
            middles.push(at);
        }
    }
}

fn leaves_her_way_between(trunk: Rect, feet: &[Rect]) -> bool {
    let her_way = trunk.grow(ParkLayout::HER_WAY);
    !feet.iter().any(|foot| foot.intersects(her_way))
}

impl ParkFurniture {
    fn led_round(&self, from: Vec2, to: Vec2, deep: i32) -> Vec<Vec2> {
        let mut way = Vec::new();
        let mut at = from;
        for _ in 0..=self.solids.len() {
            let Some(next) = self.first_between(at, to) else {
                break;
            };
            if deep == 0 {
                break;
            }
            if next.walked_round().has_point(at) {
                way.push(in_front_of(next));
            } else {
                let corners = round_the_corners(next, at, to);
                if corners.is_empty() {
                    break;
                }
                way.extend(self.led_round(at, corners[0], deep - 1));
                way.extend_from_slice(&corners[1..]);
            }
            at = way[way.len() - 1];
        }
        way.push(to);
        way
    }

    fn first_between(&self, from: Vec2, to: Vec2) -> Option<&ParkStanding> {
        let mut first: Option<&ParkStanding> = None;
        for bench in &self.solids {
            if bench.thing == Self::BIN
                || bench.walked_round().has_point(to)
                || !comes_near(bench, from, to)
            {
                continue;
            }
            if first.is_none_or(|first| {
                from.distance_squared_to(bench.at) < from.distance_squared_to(first.at)
            }) {
                first = Some(bench);
            }
        }
        first
    }

    fn find_the_open_lawn(&mut self) {
        let lawn = self.layout.lawn();
        let step = maxf(16.0, (lawn.area() / PLACES_TRIED).sqrt());
        let mut widest = 0.0;
        for row in 0..floori(lawn.size.y() / step) {
            for column in 0..floori(lawn.size.x() / step) {
                let at = lawn.position + Vec2::new(column as f64 + 0.5, row as f64 + 0.5) * step;
                let end = lawn.end();
                let reach = minf(
                    self.layout.clear_round(at),
                    minf(
                        minf(at.x() - lawn.position.x(), end.x() - at.x()),
                        minf(at.y() - lawn.position.y(), end.y() - at.y()),
                    ),
                );
                if reach > widest {
                    widest = reach;
                    self.open_lawn_at = at;
                }
            }
        }
        self.open_lawn_reach = minf(widest * KEPT_OPEN, WIDEST_LAWN);
    }

    fn stand_the_benches(&mut self, rng: &mut Random) {
        let offered = self.offered_benches();
        self.pick_benches(rng, &offered);
    }

    /// The places of the layout where a bench has room, by what lies before them.
    fn offered_benches(&self) -> Offered {
        let inside = self.layout.lawn().grow(-ParkLayout::HER_WAY);
        let mut offered = Offered::default();
        for spot in self.layout.bench_spots() {
            let bench = ParkStanding::new(spot.at(), BENCH, Some(spot.way()));
            if !inside.encloses(bench.foot())
                || self.is_on_the_open_lawn(bench.foot())
                || self.is_drawn_over(bench.drawn())
                || !self.clears_the_rest(&bench)
            {
                continue;
            }
            if spot.looks_at_the_playground() {
                offered.by_the_playground.push(bench);
            } else if spot.is_by_the_place() {
                offered.by_the_place.push(bench);
            } else {
                offered.by_a_path.push(bench);
            }
        }
        offered
    }

    /// Stands benches of the places offered, as many as the park is wanted to have and is owed.
    fn pick_benches(&mut self, rng: &mut Random, offered: &Offered) {
        let is_large = self.lots > 1.5;
        let wanted = roundi(self.lots * BENCHES_PER_BLOCK).clamp(FEWEST_BENCHES, MOST_BENCHES);
        let apart = if is_large {
            APART_IN_A_LARGE_PARK
        } else {
            APART
        };
        let owed = FEWEST_BENCHES.max(ceili(self.lots));
        let anywhere = offered.anywhere();
        let before = self.drawn.clone();
        let mut most: Vec<ParkStanding> = Vec::new();
        // One order of picking can leave a park fewer than it is owed, where another does not.
        for _order in 0..BENCH_ORDERS {
            self.benches.clear();
            self.drawn.clone_from(&before);
            if self.middle.is_some() {
                let round = if is_large {
                    ROUND_A_LARGE_PLACE
                } else {
                    ROUND_A_MIDDLE
                };
                self.take_the_straightest(rng, &offered.by_the_place, round);
            }
            self.stand_round_the_playground(rng, &offered.by_the_playground);
            if self.middle.is_none() {
                let round = if is_large {
                    ROUND_A_LARGE_PLACE
                } else {
                    ROUND_THE_PLACE
                };
                let until = wanted.min(self.benches.len() as i64 + round);
                self.take(rng, &offered.by_the_place, until, BETWEEN_BENCHES);
            }
            self.take(rng, &offered.by_a_path, wanted, apart);
            // Whatever is still owed stands wherever a bench can.
            self.take(rng, &anywhere, owed, BETWEEN_BENCHES);
            self.take(rng, &anywhere, owed, ParkLayout::HER_WAY);
            if self.benches.len() > most.len() {
                most.clone_from(&self.benches);
            }
            if most.len() as i64 >= owed {
                break;
            }
        }
        self.benches = most;
        self.drawn = before;
        if let Some(middle) = &self.middle {
            self.drawn.push(middle.drawn());
        }
        for bench in &self.benches {
            self.drawn.push(bench.drawn());
            self.solids.push(bench.clone());
        }
    }

    fn stand_round_the_playground(&mut self, rng: &mut Random, offered: &[ParkStanding]) {
        if self.pieces.len() <= 1 {
            let until = self.benches.len() as i64 + 1;
            self.take(rng, offered, until, BETWEEN_BENCHES);
            return;
        }
        let until = self.benches.len() as i64 + ROUND_A_LARGE_PLAYGROUND;
        for &(way, _) in park_seat::FACES {
            let on_this_side: Vec<ParkStanding> = offered
                .iter()
                .filter(|bench| bench.way() == Some(way))
                .cloned()
                .collect();
            let one_more = until.min(self.benches.len() as i64 + 1);
            self.take(rng, &on_this_side, one_more, BETWEEN_BENCHES);
        }
    }

    /// Takes benches from `offered` in an order drawn anew, until there are `until` or none is left.
    fn take(&mut self, rng: &mut Random, offered: &[ParkStanding], until: i64, apart: f64) {
        let mut left = offered.to_vec();
        while (self.benches.len() as i64) < until && !left.is_empty() {
            let pick = rng.randi_range(0, left.len() as i64 - 1) as usize;
            let bench = left.swap_remove(pick);
            self.take_one(bench, apart);
        }
    }

    fn take_the_straightest(&mut self, rng: &mut Random, offered: &[ParkStanding], until: i64) {
        let middle = self.middle.as_ref().expect("a middle to look at").at;
        let asides: Vec<f64> = offered
            .iter()
            .map(|bench| {
                let off =
                    (bench.foot().center() - middle) * (Vec2::ONE - face_of(bench.way()).abs());
                (off.x() + off.y()).abs() + rng.randf()
            })
            .collect();
        let mut straightest: Vec<usize> = (0..offered.len()).collect();
        sort_custom(&mut straightest, |&one, &other| asides[one] < asides[other]);
        for index in straightest {
            if self.benches.len() as i64 == until {
                return;
            }
            self.take_one(offered[index].clone(), BETWEEN_BENCHES);
        }
    }

    fn take_one(&mut self, bench: ParkStanding, apart: f64) {
        let foot = bench.foot();
        let free = self
            .benches
            .iter()
            .all(|other| !other.foot().grow(apart).intersects(foot));
        if free && !self.is_drawn_over(bench.drawn()) {
            self.drawn.push(bench.drawn());
            self.benches.push(bench);
        }
    }

    fn is_drawn_over(&self, ground: Rect) -> bool {
        lies_over(&self.drawn, ground)
    }

    fn clears_the_rest(&self, bench: &ParkStanding) -> bool {
        self.solids.iter().all(|thing| {
            !thing
                .foot()
                .grow(ParkLayout::HER_WAY)
                .intersects(bench.foot())
        }) && self
            .middle
            .as_ref()
            .is_none_or(|middle| !middle.drawn().intersects(bench.drawn()))
    }

    /// A trash can at the end of every second bench.
    fn stand_the_bins(&mut self) {
        // The benches stand among the solids after the pieces and the middle, in their own order.
        let first_bench = self.pieces.len() + usize::from(self.middle.is_some());
        let mut number = 1;
        while number < self.benches.len() {
            let ahead = face_of(self.benches[number].way());
            // The end nearer the viewer before the other one, where the bench stands before the can.
            let alongs = if ahead.y == 0.0 {
                [Vec2::DOWN, Vec2::UP]
            } else {
                [Vec2::RIGHT, Vec2::LEFT]
            };
            for along in alongs {
                let bench = &self.benches[number];
                let reach =
                    (bench.foot().size + park_bin::FOOT.size).dot(along.abs()) * 0.5 + BIN_OFF;
                let can = ParkStanding::new(
                    (bench.foot().center() + along * reach).round(),
                    Self::BIN,
                    None,
                );
                if self.may_stand(&can, Some(first_bench + number))
                    && !self.is_behind_a_lamp(can.drawn())
                {
                    self.benches[number].with = can.foot();
                    self.solids[first_bench + number].with = can.foot();
                    self.drawn.push(can.drawn());
                    self.solids.push(can.clone());
                    self.bins.push(can);
                    break;
                }
            }
            number += 2;
        }
    }

    fn lay_the_beds(&mut self, rng: &mut Random) {
        let mut offered = Vec::new();
        for way in self.layout.paths().runs() {
            let thing = if way.toward().x == 0 {
                "round_bed"
            } else {
                "long_bed"
            };
            let foot = foot_of(thing, Vec2::ZERO);
            for at in self.layout.beside(way, foot, BED_OFF) {
                offered.push(ParkStanding::new(at.round(), thing, None));
            }
        }
        while (self.beds.len() as i64) < roundi(self.lots).min(MOST_BEDS) && !offered.is_empty() {
            let bed = pick_one(rng, &mut offered);
            if self.may_stand(&bed, None)
                && self.layout.is_clear(bed.foot().grow(BED_OFF - 1.0))
                && !self.is_behind_a_lamp(bed.drawn())
            {
                self.drawn.push(bed.drawn());
                self.solids.push(bed.clone());
                self.beds.push(bed);
            }
        }
    }

    fn stand_the_lamps(&mut self, rng: &mut Random) {
        let lamp_foot = foot_of(LAMP, Vec2::ZERO);
        let lamp = |at: Vec2| ParkStanding::new(at, LAMP, None);
        if self.layout.way_in().has_area() {
            let by_the_way: Vec<ParkStanding> = self
                .layout
                .beside_the_way_in(lamp_foot)
                .into_iter()
                .map(lamp)
                .collect();
            let middle = self.layout.way_in().center();
            self.stand_the_nearest_lamp(&by_the_way, middle, ParkLayout::HER_WAY);
        }
        let ways: Vec<(ParkWay, Vec<ParkStanding>)> = self
            .layout
            .paths()
            .runs()
            .iter()
            .map(|way| {
                let beside = self.layout.beside(way, lamp_foot, LAMP_OFF);
                let by_this = beside.into_iter().map(|at| lamp(at.round())).collect();
                (way.clone(), by_this)
            })
            .collect();
        let meets = self.layout.paths().meets();
        self.light_the_ways(rng, &ways, meets);
        self.light_by_the_edge(meets, |layout, off| {
            ways.iter()
                .flat_map(|(way, _)| layout.beside(way, lamp_foot, off))
                .map(|at| lamp(at.round()))
                .collect()
        });
    }

    /// The lamps of the ways, each way with the places beside it: the nearest to each way's end, the nearest to
    /// where the ways meet, and in a large park more all along.
    fn light_the_ways(
        &mut self,
        rng: &mut Random,
        ways: &[(ParkWay, Vec<ParkStanding>)],
        meets: Vec2,
    ) {
        let mut anywhere = Vec::new();
        for (way, by_this) in ways {
            let end = way.points()[way.points().len() - 1];
            self.stand_the_nearest_lamp(by_this, end, ParkLayout::HER_WAY);
            anywhere.extend_from_slice(by_this);
        }
        self.stand_the_nearest_lamp(&anywhere, meets, ParkLayout::HER_WAY);
        while self.lots > 1.5 && !anywhere.is_empty() {
            let next = pick_one(rng, &mut anywhere);
            if self.may_be_lit(&next, ParkLayout::HER_WAY) {
                self.lamps.push(next);
            }
        }
    }

    /// One lamp nearer the park's edge for a park that has none, of the places `offered` gives beside its ways, each
    /// time farther from the gravel, until one may stand.
    fn light_by_the_edge(
        &mut self,
        meets: Vec2,
        mut offered: impl FnMut(&ParkLayout, f64) -> Vec<ParkStanding>,
    ) {
        for off in LAST_LAMP_OFF {
            if self.lamps.is_empty() {
                let last = offered(&self.layout, off);
                self.stand_the_nearest_lamp(&last, meets, LAST_LAMP_FROM_THE_EDGE);
            }
        }
    }

    fn stand_the_nearest_lamp(&mut self, offered: &[ParkStanding], to: Vec2, from_the_edge: f64) {
        let mut nearest: Option<&ParkStanding> = None;
        for lamp in offered {
            if nearest.is_none_or(|nearest| {
                lamp.at.distance_squared_to(to) < nearest.at.distance_squared_to(to)
            }) && self.may_be_lit(lamp, from_the_edge)
            {
                nearest = Some(lamp);
            }
        }
        if let Some(nearest) = nearest {
            self.lamps.push(nearest.clone());
        }
    }

    fn may_be_lit(&self, lamp: &ParkStanding, from_the_edge: f64) -> bool {
        // Its shaft may cross a picture behind it, or the playground; its foot and its lantern may not.
        let lantern = lantern_of(lamp);
        let foot = lamp.foot();
        self.layout.lawn().grow(-from_the_edge).encloses(foot)
            && self.layout.lawn().grow(OVER_THE_SIDEWALK).encloses(lantern)
            && self.layout.is_clear(foot)
            && !self.is_on_the_open_lawn(foot)
            && !self.is_drawn_over(foot)
            && !self.is_drawn_over(lantern)
            && !lantern.intersects(self.layout.play_ground())
            && self
                .lamps
                .iter()
                .all(|other| other.at.distance_to(lamp.at) >= BETWEEN_LAMPS)
    }

    fn is_behind_a_lamp(&self, ground: Rect) -> bool {
        self.lamps.iter().any(|lamp| {
            lamp.foot().grow(Self::ROOM).intersects(ground)
                || lantern_of(lamp).grow(Self::ROOM).intersects(ground)
        })
    }

    /// Whether `thing` may stand; `beside` is the place among the solids of the bench it stands at the end of.
    fn may_stand(&self, thing: &ParkStanding, beside: Option<usize>) -> bool {
        let foot = thing.foot();
        if !self.layout.lawn().grow(-ParkLayout::HER_WAY).encloses(foot)
            || !self.layout.is_clear(foot)
            || self.is_on_the_open_lawn(foot)
        {
            return false;
        }
        let over = thing.drawn().grow(Self::ROOM);
        let beside_drawn = beside.map(|index| self.solids[index].drawn());
        if self
            .drawn
            .iter()
            .any(|other| other.intersects(over) && beside_drawn != Some(*other))
        {
            return false;
        }
        self.solids.iter().enumerate().all(|(index, other)| {
            Some(index) == beside || !other.foot().grow(ParkLayout::HER_WAY).intersects(foot)
        })
    }

    fn plant_the_trees(&mut self, rng: &mut Random) {
        // The solids' feet, read once: every group picks those near it.
        let mut taken: Vec<Rect> = self.solids.iter().map(ParkStanding::foot).collect();
        let owed = roundi(TREES_PER_BLOCK * self.lots);
        let lawn = self.layout.lawn();
        seek_places_for_groups(rng, lawn, self.lots, |rng, at, kinds| {
            let stood = self.plant_a_group(rng, at, kinds, owed, &mut taken);
            (stood, self.trees.len() as i64 >= owed)
        });
    }

    fn plant_a_group(
        &mut self,
        rng: &mut Random,
        middle: Vec2,
        kinds: &[&str],
        owed: i64,
        taken: &mut Vec<Rect>,
    ) -> bool {
        let kind = kinds[rng.randi_range(0, kinds.len() as i64 - 1) as usize];
        let many = rng.randi_range(IN_A_GROUP.0, IN_A_GROUP.1);
        let bush = rng.randf() < BUSHES;
        let mut sorts = vec![kind];
        if bush {
            sorts.push(BUSH);
        }
        let reach = reach_of_a_group(middle, &sorts);
        let mut feet: Vec<Rect> = taken
            .iter()
            .filter(|foot| foot.intersects(reach.grow(ParkLayout::HER_WAY)))
            .copied()
            .collect();
        let pictured: Vec<Rect> = self
            .drawn
            .iter()
            .filter(|drawn| drawn.intersects(reach.grow(Self::ROOM)))
            .copied()
            .collect();
        let lamps: Vec<ParkStanding> = self
            .lamps
            .iter()
            .filter(|lamp| {
                lamp.drawn().intersects(reach) || lamp.foot().grow(Self::ROOM).intersects(reach)
            })
            .cloned()
            .collect();
        let inside = self.layout.lawn().grow(-TRUNK_INSET);
        let mut planted = 0;
        for _try in 0..many * TREE_TRIES {
            if planted == many || self.trees.len() as i64 == owed {
                break;
            }
            let way = Vec2::from_angle(rng.randf() * std::f64::consts::TAU);
            let far = rng.randf().sqrt();
            let at = (middle + way * far * GROUP_REACH).round();
            let named = if bush && planted == many - 1 {
                BUSH
            } else {
                kind
            };
            let foot = foot_of(named, at);
            if !inside.has_point(at) || !leaves_her_way_between(foot, &feet) {
                continue;
            }
            let tree = ParkStanding::new(at, named, None);
            if self.may_be_planted(&tree, &pictured, &lamps) {
                self.solids.push(tree.clone());
                self.trees.push(tree);
                taken.push(foot);
                feet.push(foot);
                planted += 1;
            }
        }
        planted > 0
    }

    fn may_be_planted(
        &self,
        tree: &ParkStanding,
        pictured: &[Rect],
        lamps: &[ParkStanding],
    ) -> bool {
        // A bush's foot reaches a px nearer the viewer than its picture.
        let crown = tree.drawn().merge(tree.foot());
        // A crown behind a lamp hides nothing of it.
        if lamps.iter().any(|lamp| {
            lamp.at.y < tree.at.y && lamp.drawn().intersects(crown)
                || lamp.foot().grow(Self::ROOM).intersects(tree.foot())
        }) {
            return false;
        }
        self.layout.lawn().grow(OVER_THE_SIDEWALK).encloses(crown)
            && self.layout.is_clear(crown)
            && !self.is_on_the_open_lawn(crown)
            && !lies_over(pictured, crown)
    }
}

#[cfg(test)]
mod tests;
