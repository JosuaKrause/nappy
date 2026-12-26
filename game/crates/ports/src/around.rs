//! The smaller seams: house fronts, the lamps, the cordon and the hands that carry it, a part's day, and the page.

use base::{Cell, CellRect, Rect, Vec2};
use rows::DaySpec;

/// A part that lives a day. The root begins and ends each in the order it lists them, where the old day's flow named
/// every one of them. The lent things of a day's beginning are the part's own business and handed to its maker.
pub trait LivesADay {
    fn begin_day(&mut self, spec: &DaySpec);
    fn end_day(&mut self);
}

/// The fronts of the houses, for a fire that burns in one, a neighbor who goes in and a van that stops before one.
/// Implemented by `houses`.
pub trait Fronts {
    /// The front behind `at`, no farther than `within`.
    fn front_behind(&self, at: Vec2, within: f64) -> Option<FrontNow>;
    /// The front whose door is on this tile's sidewalk.
    fn front_at(&self, tile: Cell) -> Option<FrontNow>;
}

/// One front as others need it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct FrontNow {
    /// The house, by its line in the city's list, and which side of it this is, one of the four.
    pub house: u32,
    pub side: Cell,
    pub wall: Rect,
    /// The door's sill, and the way in.
    pub door: Vec2,
    pub inward: Vec2,
    pub floors: u32,
}

/// What is asked of a front from outside, put on a list and carried out by `houses`.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum FrontOrder {
    /// The door stands this far open, 0 to 1.
    Door { house: u32, side: Cell, open: f64 },
    /// It burns, from here on.
    Burns { house: u32, side: Cell },
}

/// The street lamps' one switch, read by whatever draws a lamp.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct LampsNow {
    /// The city has power.
    pub has_power: bool,
    /// How strong the light on the ground is, 0 to 1; the glass burns wherever it is over 0.
    pub strength: f64,
}

/// The way through the park round the cordon, kept as more of it is shut. Implemented by `the-cordon`, asked by
/// `resistance`. Replaces `src/resistance/kept_walk_field.gd` as asked from outside.
pub trait KeptWalk {
    fn forget(&mut self);
    /// Tiles from the door, by the map's own numbering of tiles; -1 where none lead.
    fn lay(&mut self, door: Cell, shut: &[Cell]) -> &[i32];
}

/// The cordon as the resistance commands it. Implemented by `the-cordon`.
pub trait Cordon {
    /// It goes up round this ground with this many officers.
    fn go_up(&mut self, round: CellRect, officers: u32);
    fn come_down(&mut self);
    /// Whether it lets nobody through at `at`.
    fn shuts(&self, at: Vec2) -> bool;
    /// Whether everybody it wanted out of the park is out.
    fn is_empty_of_people(&self) -> bool;
}

/// Who is in a park. Implemented by `park-people`, asked by `the-cordon`, which sends them home.
pub trait ParkFolk {
    /// Those on `ground`: number and place.
    fn people_on(&self, ground: CellRect) -> Vec<(u32, Vec2)>;
    /// This one leaves its place and is the asker's to move from here on; what its picture is made from comes with it.
    fn take(&mut self, person: u32) -> Option<ParkPersonSeen>;
}

/// What the picture of somebody in a park is made from.
#[derive(Clone, Debug, PartialEq)]
pub struct ParkPersonSeen {
    pub place: Vec2,
    pub facing: Vec2,
    /// Which figure, in which coat, doing what.
    pub figure: &'static str,
    pub coat: base::Color,
    pub doing: &'static str,
    /// Seconds into it.
    pub clock: f64,
}

/// Where a figure's hands are on its picture, a table made with the sheets. Asked by whoever draws a thing carried.
pub trait HandPlaces {
    /// From the feet, for the figure's picture of this name turned this way of sixteen, in this frame.
    fn hand(&self, figure: &str, way: u8, frame: u32) -> Vec2;
}

/// The screen a picture is laid out on.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct ScreenFit {
    /// The window in px.
    pub window: Vec2,
    /// The layout is turned by a quarter, on a phone held upright.
    pub is_turned: bool,
    pub has_touch: bool,
}

/// The browser's store. Implemented by the shell. What is written is there for the next call at once; whether the
/// browser kept it is told later ([`crate::Told::SaveSettled`]).
pub trait Store {
    fn read(&self, key: &str) -> Option<String>;
    fn write(&mut self, key: &str, text: &str);
    fn delete(&mut self, key: &str);
}

/// The page's own counts and pictures. Implemented by the shell; nothing it does or fails to do reaches the game.
pub trait Page {
    /// Sends a count by its name.
    fn count(&mut self, name: &str);
    /// Keeps a line of the run log.
    fn log(&mut self, line: &str);
    /// Asks for the picture on the screen under this name, for the log.
    fn keep_the_picture(&mut self, name: &str);
}

/// Fronts that are given.
#[derive(Clone, Debug, Default)]
pub struct FakeFronts(pub Vec<FrontNow>);

impl Fronts for FakeFronts {
    fn front_behind(&self, at: Vec2, within: f64) -> Option<FrontNow> {
        self.0
            .iter()
            .find(|front| front.door.distance_to(at) <= within)
            .copied()
    }
    fn front_at(&self, _tile: Cell) -> Option<FrontNow> {
        self.0.first().copied()
    }
}

/// A store that keeps what it is given.
#[derive(Clone, Debug, Default)]
pub struct FakeStore(pub Vec<(String, String)>);

impl Store for FakeStore {
    fn read(&self, key: &str) -> Option<String> {
        self.0
            .iter()
            .find(|(kept, _)| kept == key)
            .map(|(_, text)| text.clone())
    }
    fn write(&mut self, key: &str, text: &str) {
        self.delete(key);
        self.0.push((key.to_owned(), text.to_owned()));
    }
    fn delete(&mut self, key: &str) {
        self.0.retain(|(kept, _)| kept != key);
    }
}

/// A page that writes down what it is given.
#[derive(Clone, Debug, Default)]
pub struct FakePage {
    pub counts: Vec<String>,
    pub lines: Vec<String>,
    pub pictures: Vec<String>,
}

impl Page for FakePage {
    fn count(&mut self, name: &str) {
        self.counts.push(name.to_owned());
    }
    fn log(&mut self, line: &str) {
        self.lines.push(line.to_owned());
    }
    fn keep_the_picture(&mut self, name: &str) {
        self.pictures.push(name.to_owned());
    }
}

/// A cordon, a park and a kept way that are what they are told to be.
#[derive(Clone, Debug, Default)]
pub struct FakePark {
    pub people: Vec<(u32, ParkPersonSeen)>,
    pub up: Option<(CellRect, u32)>,
    pub shut: Vec<Rect>,
    pub lengths: Vec<i32>,
    pub laid: Vec<(Cell, Vec<Cell>)>,
}

impl ParkFolk for FakePark {
    fn people_on(&self, _ground: CellRect) -> Vec<(u32, Vec2)> {
        self.people
            .iter()
            .map(|(person, seen)| (*person, seen.place))
            .collect()
    }
    fn take(&mut self, person: u32) -> Option<ParkPersonSeen> {
        let line = self.people.iter().position(|(here, _)| *here == person)?;
        Some(self.people.remove(line).1)
    }
}

impl Cordon for FakePark {
    fn go_up(&mut self, round: CellRect, officers: u32) {
        self.up = Some((round, officers));
    }
    fn come_down(&mut self) {
        self.up = None;
    }
    fn shuts(&self, at: Vec2) -> bool {
        self.up.is_some() && self.shut.iter().any(|ground| ground.has_point(at))
    }
    fn is_empty_of_people(&self) -> bool {
        self.people.is_empty()
    }
}

impl KeptWalk for FakePark {
    fn forget(&mut self) {
        self.laid.clear();
    }
    fn lay(&mut self, door: Cell, shut: &[Cell]) -> &[i32] {
        self.laid.push((door, shut.to_vec()));
        &self.lengths
    }
}

/// Hands at one place.
#[derive(Clone, Copy, Debug, Default)]
pub struct FakeHands(pub Vec2);

impl HandPlaces for FakeHands {
    fn hand(&self, _figure: &str, _way: u8, _frame: u32) -> Vec2 {
        self.0
    }
}

/// A part whose days are written down.
#[derive(Clone, Debug, Default)]
pub struct FakeDays {
    pub begun: Vec<DaySpec>,
    pub ended: u32,
}

impl LivesADay for FakeDays {
    fn begin_day(&mut self, spec: &DaySpec) {
        self.begun.push(spec.clone());
    }
    fn end_day(&mut self) {
        self.ended += 1;
    }
}
