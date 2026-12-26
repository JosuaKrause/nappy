//! The chalk marks of the resistance's alleys, the traffic lights of the main road, and which junctions a car may drive on from.
//!
//! Replaces `src/city/chalk_marks.gd`, `src/city/traffic_signals.gd`, `src/city/through_roads.gd`.

use crate::below::*;

/// Where a chalk mark of the resistance may stand in the city, worked out from the map alone: one tile into its
/// alley from each mouth. The day's mark is placed on one of these tiles and moved to another of them
/// (`ResistanceDirector`), and nothing the city puts down for looks hides one (`TakenGround`).
#[derive(Clone, Debug)]
pub struct ChalkMarks {
    /// The tile of each mouth, in the order of the map's alley tiles (`CityMap.tiles_of_type()`), so that a seeded
    /// draw over them is the same every time.
    tiles: Vec<Cell>,
    /// Mouth -> the tile its mark stands on.
    by_mouth: OrderedMap<Cell, Cell>,
    /// Every tile of `_tiles`, as a set.
    set: CellSet,
    /// The ground each one's picture lies on.
    pictures: Vec<Rect>,
    pictures_near: RectBuckets,
}

impl ChalkMarks {
    /// Half as wide and half as deep as a mark is drawn, in px.
    pub const HALF_EXTENT: Vec2 = Vec2::new(16.0, 16.0);

    pub fn new(map: &CityMap) -> Self {
        todo!()
    }

    /// The tiles a mark may stand on, one for each mouth, so touching it within `ContactPoint.REACH` (36px) of its
    /// centre, 48px in from the street's edge, takes her at least 12px inside the alley.
    pub fn tiles(&self) -> &[Cell] {
        todo!()
    }

    /// Whether a mark may stand on `tile`.
    pub fn may_stand_on(&self, tile: Cell) -> bool {
        todo!()
    }

    /// Whether `mouth` is an alley's mouth whose mark stands on `tile`.
    pub fn belongs_to(&self, tile: Cell, mouth: Cell) -> bool {
        todo!()
    }

    /// Whether `picture`, a world rect, lies over any part of a mark that may stand somewhere under it.
    pub fn is_hidden_by(&self, picture: Rect) -> bool {
        todo!()
    }
}

/// The four states of a junction, in cycle order. Amber belongs to the arm that is *losing* the green — it is a
/// clearance period, so the crossing arm stays red through it.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum SignalPhase {
    MainGreen,
    MainAmber,
    SideGreen,
    SideAmber,
}

/// Which arm of a signalled junction is being let through, and when. A signal is a timing problem where a zebra is
/// a gap-hunting one, and that is the whole reason main roads have them. An ordinary street is crossed by watching
/// for a gap and by traffic that gives way to somebody standing at the kerb; a main road is crossed by waiting for
/// the light.
#[derive(Clone, Debug)]
pub struct TrafficSignals {
    /// The junctions with lights standing on them (`has_lights()`), read off the map once: the old class asks the map
    /// it holds.
    with_lights: CellSet,
    /// Every light of the city (`heads()`), read off the map once.
    heads: Vec<SignalHead>,
    /// Simulated seconds since the day began (`Crowd.start_day()` sets it back to zero).
    elapsed: f64,
    /// Whether the lights have power.
    powered: bool,
    /// How far apart two of its junctions lie along the main road, in px: one period of the streets that cross it.
    apart: f64,
    /// How long a junction box is along the main road, in px: as long as the streets that cross it are wide.
    bounds: f64,
}

impl TrafficSignals {
    /// Whether whoever comes along a street that runs up the screen (`vertical`), or across it, has to stop at the
    /// crossroads `junction` now: a light decides it and shows no green. **Amber is not green.** The old `GiveWay.is_red()`,
    /// which was handed the signals.
    pub fn is_red(&self, junction: Cell, vertical: bool) -> bool {
        todo!()
    }

    /// Whether the lights have power (see `_powered`).
    pub fn is_powered(&self) -> bool {
        todo!()
    }

    /// Switches the lights' power: the blackout puts it out and restores it, and a scripted scene puts it out
    /// before it draws. A light stands where it stood either way (`has_lights()`).
    pub fn use_power(&mut self, on: bool) {
        todo!()
    }

    /// Takes the lights back to the top of their cycle, as `Crowd.start_day()` does with the traffic.
    pub fn restart_cycle(&mut self) {
        todo!()
    }

    pub fn new(map: &CityMap) -> Self {
        todo!()
    }

    pub fn advance(&mut self, delta: f64) {
        todo!()
    }

    /// Whether a junction has lights standing on it at all: one of the two corridors crossing there is a main road.
    /// Every junction on the spine has them and no other one does, which is what makes the lights a property of the
    /// street rather than a scattering of them. A fact about the lattice, so the blackout does not change it — see
    /// `is_signalled()` for the question the traffic asks.
    pub fn has_lights(&self, junction: Cell) -> bool {
        todo!()
    }

    /// Every head of the city, junction by junction down each street with lights and one to each of `HEADINGS`, but
    /// where the city has no sidewalk under it: what the city draws and what the map's fixtures place the lights by
    /// (`StreetFixturePlan`). A fact about the lattice, as `has_lights()` is.
    pub fn heads(&self) -> &[SignalHead] {
        todo!()
    }

    /// Whether a light is deciding this junction right now: it has lights, and they have power. A dark light
    /// decides nothing, so a spine junction in the blackout is a junction of two streets with nobody deciding it,
    /// and the crowd's own give-way rule — nearest first, then right before left — takes it, exactly as it takes
    /// every side street's.
    pub fn is_signalled(&self, junction: Cell) -> bool {
        todo!()
    }

    /// Which axis is the *main* arm of a junction — the one that gets the long green. Always the north-south one,
    /// because there is one main road and it runs north to south. Kept as a function rather than folded away
    /// because everything below reads better stated over an arm than over an axis, and because a city with a second
    /// spine would change this and nothing else.
    pub fn main_arm_is_vertical(&self, junction: Cell) -> bool {
        todo!()
    }

    /// Whether one arm of a junction has green right now. Amber is not green: a car far enough out to stop must
    /// stop for it, which is what `stopping_for` decides.
    pub fn green_for(&self, junction: Cell, vertical: bool) -> bool {
        todo!()
    }

    /// Whether the walk over the main road at a junction is open to people on foot: while the street that crosses
    /// it has its green, which is while the main road's cars are held. What the light for people on foot shows
    /// (`WalkLight`). It closes with that green and not when the cars go: they stand on through the amber, which is
    /// the time somebody who set out in the last moment has to get over. Never open with the power out.
    pub fn walk_is_open(&self, junction: Cell) -> bool {
        todo!()
    }

    /// In how many seconds one arm of a junction has green next: nothing while it has, and never (`INF`) where no
    /// light decides. What a car that comes to a crosswalk she waits at for her light has to know before the light
    /// changes (`HerCrossing`).
    pub fn seconds_until_green(&self, junction: Cell, vertical: bool) -> f64 {
        todo!()
    }

    /// Whether the light is telling this arm to stop — red, or the amber that precedes its own red. Split out from
    /// `green_for` because a car and a person want opposite halves of it: a driver on amber may carry on if it
    /// cannot stop, and a person must never step out on one.
    pub fn amber_for(&self, junction: Cell, vertical: bool) -> bool {
        todo!()
    }
}

/// One head: its junction, the way the traffic it stops drives, and the place it stands at in px.
#[derive(Clone, Debug)]
pub struct SignalHead {
    junction: Cell,
    heading: Vec2,
    place: Vec2,
}

impl SignalHead {
    pub fn new(at_junction: Cell, stopping: Vec2, at: Vec2) -> Self {
        todo!()
    }

    pub fn junction(&self) -> Cell {
        todo!()
    }

    pub fn heading(&self) -> Vec2 {
        todo!()
    }

    pub fn place(&self) -> Vec2 {
        todo!()
    }
}

/// The streets a car can drive into and go on from, without turning round: of the stretches of carriageway between
/// two junction boxes, the ones that are a car's from the middle of one box to the middle of the next, and whose
/// two boxes each keep a second such stretch to leave by once every box with fewer than two has been dropped, with
/// its stretches, until none is left to drop (the 2-core of the graph of boxes and stretches).
#[derive(Clone, Debug, PartialEq)]
pub struct ThroughRoads {
    /// The open stretches: `Vector3i(box.x, box.y, 0)` for the one east of box `(x, y)` and `Vector3i(box.x, box.y,
    /// 1)` for the one south of it, boxes numbered by their corridors.
    stretches: StreetSet,
}

impl ThroughRoads {
    /// The through roads of `map` as `as_it_drives` may stand on it now.
    pub fn over(map: &CityMap, as_it_drives: Mover) -> Self {
        todo!()
    }

    /// Whether a car at junction box `box` (its corridors' indices) may take the street leaving it `toward` (one
    /// step along one axis): that stretch is a car's to the next box, and from the next box there is a way on that
    /// is not the way back.
    pub fn goes_on(&self, bounds: Cell, toward: Cell) -> bool {
        todo!()
    }
}
