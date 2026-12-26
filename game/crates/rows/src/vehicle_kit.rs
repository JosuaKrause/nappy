//! Replaces `src/events/data/vehicle_kit.gd`.

use crate::event_def;
use base::{OrderedMap, Vec2};

/// The pictures of a sliding door on its way open, one after another. `VehicleDoor` says when each shows.
pub const SLIDE_PICTURES: i64 = 3;

/// The eight ways a vehicle can head, in the order of `EightDirection`'s sectors, and the four of them a street
/// takes one that only parks.
pub const EIGHT_WAYS: &[&str] = &[
    "east",
    "south-east",
    "south",
    "south-west",
    "west",
    "north-west",
    "north",
    "north-east",
];

pub const STREET_WAYS: &[&str] = &["east", "south", "west", "north"];

const FOLDER: &str = "illustrated/event-vehicles/";

const SHADOWS: &str = "illustrated/long-shadows/";

/// The empty rows under what is drawn, by the view a heading is seen in: a van or truck seen from the side
/// stands on its canvas's bottom row and from every other view two above it. The repair van and its cones stand
/// on the bottom row whichever way they head.
const MARGINS: &[(&str, f64)] = &[("side", 0.0), ("front", 2.0), ("back", 2.0)];

const EIGHT_MARGINS: &[(&str, f64)] = &[
    ("side", 0.0),
    ("front", 2.0),
    ("back", 2.0),
    ("front_diagonal", 2.0),
    ("back_diagonal", 2.0),
];

const BOTTOM_ROW: &[(&str, f64)] = &[("side", 0.0), ("front", 0.0), ("back", 0.0)];

/// The pictures of the ice cream truck's seller seen beside the window, and those of the arm that comes out on
/// either side of the truck seen from an end.
const SELLING: &[&str] = &[
    "still",
    "blink",
    "looks",
    "holds_out",
    "puts_away",
    "digs_near",
    "digs_far",
    "lifts",
    "fills",
];

const SELLING_END_ON: &[&str] = &["still", "holds_out"];

/// The pictures of the man in the sewer crew's manhole, from the first rung up to a look round.
const WORKING: &[&str] = &[
    "up_00",
    "up_01",
    "up_02",
    "up_03",
    "up_04",
    "up_05",
    "up_06",
    "up_07",
    "up_08",
    "up_09",
    "up_10",
    "up_11",
    "up_12",
    "still",
    "brings",
    "over",
    "lays",
    "lets_go",
    "grips",
    "pushes",
    "rises",
    "top",
    "looks_left",
    "looks_right",
];

/// Where the pictures of the cable worker and of the power worker lie on their vans', in the order of
/// `STREET_WAYS`.
const CABLE_CORNERS: &[Vec2] = &[
    Vec2::new(17.0, 52.0),
    Vec2::new(15.0, 133.0),
    Vec2::new(144.0, 59.0),
    Vec2::new(15.0, 143.0),
];

const POWER_CORNERS: &[Vec2] = &[
    Vec2::new(22.0, 47.0),
    Vec2::new(14.0, 133.0),
    Vec2::new(160.0, 50.0),
    Vec2::new(15.0, 138.0),
];

/// **The vehicles of the events at their real size, one row a vehicle** (`all()`): its pictures, the page that
/// holds them, the point its shadow is laid by, and where its doors and the person who moves in it lie on it.
/// The pictures are modelled, 25 px to a metre beside her (`art/illustrated/event-vehicles/`, their long
/// shadows in `art/illustrated/long-shadows/`; `docs/GRAPHICS.md`, "The vehicles at real size").
///
/// **Data, with no scene and no choice**: the pictures are named and never loaded. A vehicle that stands is
/// drawn from its row where its event's body names it (`BodySpec::vehicles()`), its picture in a badge or a
/// thought too (`icon()`), and one that drives where its row says that the game draws it (`driving_as()`). The
/// others wait for the step of golden-pelican's plan that brings them to real size
/// (`docs/todo/2026-12-14-golden-pelican/plan.md`, section 8: J and K); until then their pages are loaded by
/// nothing and the game draws what their event's look draws.
///
/// **No size of the ground is written here**: `VehicleFootprint` is the one table of the vehicles' sizes.
///
/// **Where a door is in a wall, when it opens and where whoever gets out stands is `VehicleDoor`'s**
/// (`VehicleDoor::of()`), and the ground every vehicle covers is `VehicleFootprint`'s: a row only names the
/// pictures of its door and where each lies on the vehicle's.
///
/// The pictures' own numbers lie beside them (`<name>_places.json`, and `long-shadows/shadows.json`), and the
/// suite holds this table to them.
#[derive(Clone, Debug)]
pub struct VehicleKit {
    /// Starts as `""`.
    name: &'static str,
    /// Starts as `event_def::Look::None`.
    look: event_def::Look,
    /// Starts as `""`.
    page: &'static str,
    ways: Vec<&'static str>,
    /// Starts as `false`.
    drives: bool,
    /// Starts as `false`.
    is_drawn_driving: bool,
    /// Starts as `Vec2::ZERO`.
    ground_point_on_the_shadow: Vec2,
    canvas_margins: OrderedMap<&'static str, f64>,
    doors: OrderedMap<&'static str, Vec<Overlay>>,
    people: OrderedMap<&'static str, Vec<Overlay>>,
    /// The round of the person who works at it, where it is a set one (`worker_round()`).
    round: Vec<Beat>,
    /// Each lamp of `VehicleLamps` it has a picture of, with the ways that show it.
    lamps: OrderedMap<&'static str, Vec<&'static str>>,
}

impl VehicleKit {
    pub fn new(
        vehicle: &'static str,
        look_of_it: event_def::Look,
        page_of_it: &'static str,
        headed: &[&'static str],
        margins: &OrderedMap<&'static str, f64>,
        on_the_shadow: Vec2,
    ) -> Self {
        todo!()
    }

    /// The row named `vehicle`, or `None` where the table has none.
    pub fn of(vehicle: &'static str) -> Self {
        todo!()
    }

    /// The vehicle the game draws a car that drives and looks like `look` from, or `None` for a look that is
    /// drawn another way.
    pub fn driving_as(look_of_it: event_def::Look) -> Self {
        todo!()
    }

    /// The vehicles the game draws as they stand from a look of theirs, the one that stands for it first; none
    /// for a look that drives or is drawn another way. What stands beside a vehicle in pictures of its own is
    /// one of them.
    pub fn standing_as(look_of_it: event_def::Look) -> Vec<VehicleKit> {
        todo!()
    }

    /// Every vehicle rendered from a model. The delivery row has three bodies, one of which the game picks by
    /// where it parks, and the burnt-out cars are four wrecks of one row.
    pub fn all() -> Vec<VehicleKit> {
        todo!()
    }

    /// The vehicle's name, which its pictures are named by, and its ground in `VehicleFootprint::of()`.
    pub fn name(&self) -> &'static str {
        todo!()
    }

    /// The look of the row that is drawn with it.
    pub fn look(&self) -> event_def::Look {
        todo!()
    }

    /// The atlas group that holds its pictures and its shadows.
    pub fn page(&self) -> &'static str {
        todo!()
    }

    /// Whether it drives, its body and its wheels apart, or only stands, in one picture.
    pub fn drives(&self) -> bool {
        todo!()
    }

    /// The ways it has pictures for, as words of `EIGHT_WAYS`.
    pub fn headings(&self) -> Vec<&'static str> {
        todo!()
    }

    /// The picture that stands for it at any size, in a badge or a thought: its side.
    pub fn icon(&self) -> String {
        todo!()
    }

    /// Every picture it is drawn from while it stands, whoever works at it included.
    pub fn standing_pictures(&self) -> Vec<&'static str> {
        todo!()
    }

    /// The body of the vehicle named `vehicle` heading `way`, or the whole of one that only stands.
    pub fn body_picture(vehicle: &'static str, way: &'static str) -> String {
        todo!()
    }

    /// The wheels of a vehicle that drives, on the body's canvas, heading along `sector` (`EightDirection`)
    /// once it has covered `travelled` px of road (`RollingWheels::picture()`).
    pub fn wheels_picture(vehicle: &'static str, sector: i64, travelled: f64) -> String {
        todo!()
    }

    /// The long shadow of the vehicle named `vehicle` heading `way`.
    pub fn shadow_picture(vehicle: &'static str, way: &'static str) -> String {
        todo!()
    }

    /// Its picture heading `way`: the body of one that drives, the whole of one that stands.
    pub fn body(&self, way: &'static str) -> String {
        todo!()
    }

    /// The wheels under `body()` of one that drives, once it has covered `travelled` px of road
    /// (`RollingWheels::picture()`); nothing for one that stands, whose wheels are in its picture.
    pub fn wheels(&self, way: &'static str, travelled: f64) -> String {
        todo!()
    }

    /// The long shadow it casts heading `way`.
    pub fn shadow(&self, way: &'static str) -> String {
        todo!()
    }

    /// The point of `shadow()`'s canvas that lies on the middle of the vehicle's ground line.
    pub fn ground_point_on_the_shadow(&self) -> Vec2 {
        todo!()
    }

    /// The empty rows below what each view draws, by view, as `ModelledVehicle` takes them.
    pub fn canvas_margins(&self) -> &OrderedMap<&'static str, f64> {
        todo!()
    }

    /// The round of the person who works at it, one step after another and then over again, where it is a set
    /// one: the cable crew's and the power crew's. Empty for every other vehicle, the seller's and the sewer
    /// crew's included, whose rounds are drawn anew each time (`VanCrewClock`).
    pub fn worker_round(&self) -> Vec<Beat> {
        todo!()
    }

    /// The pictures of its doors heading `way`, each door's in the order it opens, the open one last; none
    /// where it has no door or its door is turned away.
    pub fn doors(&self, way: &'static str) -> &[Overlay] {
        todo!()
    }

    /// The pictures of the person who moves in it, heading `way`: the ice cream truck's seller, whoever works
    /// at the repair van's site, or the two in the fire truck's front seats.
    pub fn people(&self, way: &'static str) -> &[Overlay] {
        todo!()
    }

    /// The lamps it has pictures of, by their names in `VehicleLamps`.
    pub fn lamps(&self) -> &[&'static str] {
        todo!()
    }

    /// Whether the lamp `named` is seen on it heading `way`.
    pub fn shows_lamp(&self, way: &'static str, named: &'static str) -> bool {
        todo!()
    }

    /// The lamp `named` while it shines, with the light round it, to be laid over `body()` on the same foot:
    /// its canvas is higher and wider than the body's, by the same on both sides.
    pub fn lamp(&self, way: &'static str, named: &'static str) -> String {
        todo!()
    }
}

/// **One step of the round somebody at a vehicle goes through** (`worker_round()`): the word of its picture,
/// and the least and the most seconds it is held.
#[derive(Clone, Debug)]
pub struct Beat {
    /// Starts as `""`.
    step: &'static str,
    /// Starts as `Vec2::ZERO`.
    held: Vec2,
}

impl Beat {
    pub fn new(word: &'static str, least: f64, most: f64) -> Self {
        todo!()
    }

    pub fn step(&self) -> &'static str {
        todo!()
    }

    /// The least and the most seconds it is held.
    pub fn held(&self) -> Vec2 {
        todo!()
    }
}

/// **A small picture laid on a vehicle's**: a door open or on its way, or the person who moves in it at one
/// step.
#[derive(Clone, Debug)]
pub struct Overlay {
    /// Starts as `""`.
    picture: &'static str,
    /// Starts as `Vec2::ZERO`.
    at: Vec2,
}

impl Overlay {
    pub fn new(named: &'static str, corner: Vec2) -> Self {
        todo!()
    }

    pub fn picture(&self) -> &'static str {
        todo!()
    }

    /// Where its top left corner lies, counted from the top left corner of the vehicle's picture of the same
    /// way.
    pub fn at(&self) -> Vec2 {
        todo!()
    }
}
