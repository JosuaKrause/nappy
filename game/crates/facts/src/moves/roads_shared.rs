//! The road the crowd's cars and the driving events share, and the way a driving car means to take.
//!
//! Replaces `src/world/road_share.gd`, `src/world/driven_way.gd`.

use std::cell::OnceCell;

use base::floats::{maxf, minf};

use crate::below::*;

/// What the crowd's cars and an event's car that has the road to itself know of each other
/// (`WorldMap.road_share()`): the junction boxes the event's car takes, which the crowd's cars stay out of, and
/// where the crowd's cars are, which it neither drives through nor turns into.
#[derive(Clone, Debug, Default)]
pub struct RoadShare {
    asked: i64,
    /// The event's car itself, for as long as it asks.
    it: Option<CarOnTheRoad>,
    /// The way it drives from where it is.
    way: Option<DrivenWay>,
    /// Whether a red light holds it at the junction before it, or she does.
    is_held: bool,
    taken: CellSet,
    /// The boxes it comes to behind others, each with the way those before it drive into it.
    cleared: OrderedMap<Cell, Vec2>,
    cars: Vec<CarOnTheRoad>,
    /// The boxes the crowd's cars hold, by what they hold them on (`HELD_UP`, `HELD_ACROSS`).
    held: OrderedMap<Cell, i64>,
}

impl RoadShare {
    /// What a car that holds a box holds it on: the street up the screen, the one across it, or both (their sum) in
    /// a turn.
    pub const HELD_UP: i64 = 1;

    pub const HELD_ACROSS: i64 = 2;

    /// It asks where the crowd's cars are, and is itself where `it` says, with `way` before it.
    pub fn asks(&mut self, it: &CarOnTheRoad, way: &DrivenWay) {
        self.asked = TELLS_FOR;
        self.it = Some(it.clone());
        self.way = Some(way.clone());
    }

    /// A red light holds it at the junction before it, or she does, or nothing does any more.
    pub fn is_held(&mut self, held: bool) {
        self.is_held = held;
    }

    /// It takes the junction `box`, for this tick.
    pub fn takes(&mut self, bounds: Cell) {
        self.taken.insert(bounds);
    }

    /// It comes to the junction `box` behind others, or will once they are through: for this tick only a car that
    /// drives into it along `heading`, as it will itself, has the right to.
    pub fn clears(&mut self, bounds: Cell, heading: Vec2) {
        self.cleared.insert(bounds, heading);
    }

    /// Whether a car of the crowd is in the way in `box` of one that drives through it straight on, up the screen
    /// where `vertical`; of one that `turns` there any car in it is.
    pub fn is_in_the_way_in(&self, bounds: Cell, vertical: bool, turns: bool) -> bool {
        let axes = self.held.get(&bounds).copied().unwrap_or(0);
        if turns {
            return axes != 0;
        }
        axes & (if vertical {
            Self::HELD_ACROSS
        } else {
            Self::HELD_UP
        }) != 0
    }

    /// How far along `way` its vehicle gets before it is in one of the crowd's cars, in px, looking `sees` px down
    /// it, as those cars stand now; `INF` where it is in none. One that is behind its middle where it stands is no
    /// matter: that one waits for it.
    pub fn room_along(&self, way: &DrivenWay, sees: f64) -> f64 {
        let ground = way.vehicle();
        let pieces = way.pieces();
        if pieces.is_empty() {
            return f64::INFINITY;
        }
        let from = pieces[0].place(0.0);
        let faces = pieces[0].heading();
        let near: Vec<&CarOnTheRoad> = self
            .cars
            .iter()
            .filter(|car| {
                let off = car.at() - from;
                off.length() < sees + 2.0 * ground.half_length(false)
                    && !(off.dot(faces) <= 0.0
                        && car.overlap(from, faces, ground.half_extents(faces)) > -BESIDE)
            })
            .collect();
        if near.is_empty() {
            return f64::INFINITY;
        }
        for piece in pieces {
            if piece.begins_after() > sees {
                break;
            }
            let half = ground.half_extents(piece.heading());
            let mut first = f64::INFINITY;
            for car in &near {
                first = minf(first, reaches(piece, half, car));
            }
            if first <= piece.length() {
                return piece.begins_after() + first;
            }
        }
        f64::INFINITY
    }

    /// Whether an event's car asks where its cars are.
    pub fn is_asked(&self) -> bool {
        self.asked > 0
    }

    /// Whether a car of the crowd set down at `at`, or coming out of a turn there, facing `heading` and reaching
    /// `half`, would be `gap` px clear of the event's car in its lane, and out of the road it is about to drive:
    /// the lanes' own index knows only the crowd's.
    pub fn is_clear_of_it(&self, at: Vec2, heading: Vec2, half: Vec2, gap: f64) -> bool {
        let Some(it) = &self.it else {
            return true;
        };
        if self.asked <= 0 {
            return true;
        }
        if it.overlap(at, heading, half + Vec2::new(gap, 0.0)) > 0.0 {
            return false;
        }
        !self.drives_into(&CarOnTheRoad::new(at, heading, half))
    }

    /// Its cars are at `cars` and hold the boxes `held`.
    pub fn tell(&mut self, cars: &[CarOnTheRoad], held: &OrderedMap<Cell, i64>) {
        self.asked -= 1;
        if self.asked > 0 {
            self.cars = cars.to_vec();
            self.held = held.clone();
        } else {
            self.cars = Vec::new();
            self.held = OrderedMap::new();
        }
    }

    /// Whether the event's car is about to drive over the ground somebody walks who sets out from `from` along
    /// `heading`, as far as a road is wide. One that a red light holds, or she, comes over nobody's.
    pub fn comes_over(&self, from: Vec2, heading: Vec2) -> bool {
        if self.asked <= 0 || self.way.is_none() || self.is_held {
            return false;
        }
        self.drives_into(&CarOnTheRoad::new(
            from + heading * OVER_A_ROAD,
            heading,
            Vec2::new(OVER_A_ROAD, AS_WIDE_AS_HE_IS),
        ))
    }

    /// Whether the way before the event's car leads over the ground of `there`.
    fn drives_into(&self, there: &CarOnTheRoad) -> bool {
        self.way.as_ref().is_some_and(|way| {
            way.pieces().iter().any(|piece| {
                let half = way.vehicle().half_extents(piece.heading());
                reaches(piece, half, there) <= piece.length()
            })
        })
    }

    /// The boxes an event's car takes, taken out of this value: they are the crowd's again unless it takes them once
    /// more before the next ask.
    pub fn boxes_taken(&mut self) -> Vec<Cell> {
        let boxes: Vec<Cell> = self.taken.iter().copied().collect();
        self.taken.clear();
        boxes
    }

    /// The boxes it comes to behind others, each with the one way a car may drive into it, taken out on the same
    /// terms.
    pub fn boxes_cleared(&mut self) -> OrderedMap<Cell, Vec2> {
        std::mem::take(&mut self.cleared)
    }
}

/// One car of the crowd: where its middle is, the way it faces, and from its middle to its bumper and to its side,
/// as seen.
#[derive(Clone, Debug, PartialEq)]
pub struct CarOnTheRoad {
    at: Vec2,
    heading: Vec2,
    half: Vec2,
}

impl CarOnTheRoad {
    pub fn new(at: Vec2, heading: Vec2, half: Vec2) -> Self {
        Self { at, heading, half }
    }

    pub fn at(&self) -> Vec2 {
        self.at
    }

    /// How far its ground reaches along `axis` to each side of its middle.
    fn reach_along(&self, axis: Vec2) -> f64 {
        self.heading.dot(axis).abs() * self.half.x()
            + self.heading.orthogonal().dot(axis).abs() * self.half.y()
    }

    /// How deep the ground of another that faces `heading` with its middle at `there`, reaching `half`, lies in its
    /// own, in px, by the axes of both; below nothing with room between them.
    pub fn overlap(&self, there: Vec2, heading: Vec2, half: Vec2) -> f64 {
        let other = Self::new(there, heading, half);
        let mut least = f64::INFINITY;
        for axis in [
            self.heading,
            self.heading.orthogonal(),
            heading,
            heading.orthogonal(),
        ] {
            let room = self.reach_along(axis) + other.reach_along(axis)
                - (there - self.at).dot(axis).abs();
            least = minf(least, room);
        }
        least
    }
}

/// The way a vehicle will drive from where it is now, in the pieces it is made of: straight ones, each worked out
/// in one go, and single places along an arc. Whoever drives lays it for its vehicle (`CarStrategy.its_way()`), and
/// `WayPastHer` asks it; it knows no street, no crosswalk and no light.
#[derive(Clone, Debug, PartialEq)]
pub struct DrivenWay {
    /// What drives it.
    vehicle: VehicleFootprint,
    pieces: Vec<WayPiece>,
    length: f64,
    /// What the places along its arcs lie in.
    arcs: Rect,
    /// How far along it its first place of an arc is.
    turns_after: f64,
    /// The direction of the street it turns onto out of another, where it does.
    turns_onto_up: bool,
    turns_onto_across: bool,
}

impl DrivenWay {
    /// How far apart the places along an arc are laid, in px.
    pub const PLACES_EVERY: f64 = 4.0;

    pub fn new(vehicle: &VehicleFootprint) -> Self {
        Self {
            vehicle: *vehicle,
            pieces: Vec::new(),
            length: 0.0,
            arcs: Rect::default(),
            turns_after: f64::INFINITY,
            turns_onto_up: false,
            turns_onto_across: false,
        }
    }

    /// The ground of what drives it.
    pub fn vehicle(&self) -> &VehicleFootprint {
        &self.vehicle
    }

    /// Straight on from `from` along `heading` for `length` px.
    pub fn goes_straight(&mut self, from: Vec2, heading: Vec2, length: f64) {
        self.pieces.push(WayPiece::new(
            &self.vehicle,
            from,
            heading,
            length,
            self.length,
        ));
        self.length += length;
    }

    /// One place of an arc, the next `PLACES_EVERY` further on.
    pub fn passes(&mut self, at: Vec2, heading: Vec2) {
        self.turns_after = minf(self.turns_after, self.length);
        self.arcs = if self.arcs.position != Vec2::ZERO {
            self.arcs.expand(at)
        } else {
            Rect {
                position: at,
                size: Vec2::ZERO,
            }
        };
        self.pieces
            .push(WayPiece::new(&self.vehicle, at, heading, 0.0, self.length));
        self.length += Self::PLACES_EVERY;
    }

    /// It comes onto a street that `runs_up` the screen, or across it, out of another street.
    pub fn turns_onto(&mut self, runs_up: bool) {
        self.turns_onto_up = self.turns_onto_up || runs_up;
        self.turns_onto_across = self.turns_onto_across || !runs_up;
    }

    pub fn is_turning_onto(&self, runs_up: bool) -> bool {
        if runs_up {
            self.turns_onto_up
        } else {
            self.turns_onto_across
        }
    }

    /// Whether the vehicle touches `her` with its front or its side within its first `road` px, with her where she
    /// is, or at `middle` with her stroller at `stroller` (`VehicleThere.where_she_walks()`).
    /// The old default of `middle`: `her.middle()`.
    /// The old default of `stroller`: `her.stroller()`.
    pub fn touches(&self, her: &HerGround, road: f64, middle: Vec2, stroller: Vec2) -> bool {
        for piece in &self.pieces {
            let left = minf(piece.length(), road - piece.begins_after());
            if left < 0.0 {
                return false;
            }
            if piece.there().straight_on_until(her, middle, stroller) <= left {
                return true;
            }
        }
        false
    }

    /// Whether `her` is, and stays for `VehicleTouch.SEES_HER_COME` `going` as she does, clear of the band each
    /// piece within its first `road` px sweeps (`VehicleThere.stays_clear_of_its_band()`): then it meets her
    /// nowhere on them. The pieces are the ones `touches()` asks, one that begins at the very end of the road
    /// included.
    pub fn stays_clear_of(&self, her: &HerGround, going: Vec2, road: f64) -> bool {
        for piece in &self.pieces {
            if piece.begins_after() > road {
                return true;
            }
            if !piece.there().stays_clear_of_its_band(her, going) {
                return false;
            }
        }
        true
    }

    /// The pieces of it the vehicle can be over `ground` on: the straight ones, and the places along its arcs where
    /// any of those comes near.
    pub fn pieces_near(&self, ground: Rect) -> Vec<WayPiece> {
        if self.arcs.position == Vec2::ZERO
            || self.arcs.grow(self.vehicle.reach()).intersects(ground)
        {
            return self.pieces.clone();
        }
        self.pieces
            .iter()
            .filter(|piece| piece.length() > 0.0)
            .cloned()
            .collect()
    }

    /// How far along it its first arc begins, in px, `INF` where it has none.
    pub fn turns_after(&self) -> f64 {
        self.turns_after
    }

    /// How long all of it is, in px.
    pub fn length(&self) -> f64 {
        self.length
    }

    pub fn pieces(&self) -> &[WayPiece] {
        &self.pieces
    }
}

/// One piece of it: straight on from a place, or that place alone. It holds the vehicle and not the way, which
/// holds it.
#[derive(Clone, Debug, PartialEq)]
pub struct WayPiece {
    vehicle: VehicleFootprint,
    comes_from: Vec2,
    heading: Vec2,
    length: f64,
    begins: f64,
    /// The vehicle where this piece begins, made once it is first asked for.
    there: OnceCell<VehicleThere>,
}

impl WayPiece {
    pub fn new(
        vehicle: &VehicleFootprint,
        from: Vec2,
        heading: Vec2,
        length: f64,
        begins: f64,
    ) -> Self {
        Self {
            vehicle: *vehicle,
            comes_from: from,
            heading,
            length,
            begins,
            there: OnceCell::new(),
        }
    }

    /// How far along the whole way it begins, in px.
    pub fn begins_after(&self) -> f64 {
        self.begins
    }

    pub fn length(&self) -> f64 {
        self.length
    }

    pub fn heading(&self) -> Vec2 {
        self.heading
    }

    /// Where the vehicle's middle is `on` px along this piece.
    pub fn place(&self, on: f64) -> Vec2 {
        self.comes_from + self.heading * on
    }

    /// The vehicle where this piece begins, made when it is first asked for: nobody asks of most places of an arc.
    pub fn there(&self) -> VehicleThere {
        *self
            .there
            .get_or_init(|| VehicleThere::new(&self.vehicle, self.comes_from, self.heading))
    }
}

/// For how many of the crowd's ticks one ask has it go on telling.
const TELLS_FOR: i64 = 3;

/// How deep two cars may lie in each other's ground and count as past each other: a car's picture is no box at its
/// corners.
const GRAZES: f64 = 1.0;

/// How near one behind it counts as touching it.
const BESIDE: f64 = 12.0;

/// Half of the widest road there is, and half of somebody on foot, in px.
const OVER_A_ROAD: f64 = 64.0;
const AS_WIDE_AS_HE_IS: f64 = 8.0;

/// How far along `piece` one of `half` is before it is in `car`: 0 where it is from the start, `INF` where it never is.
fn reaches(piece: &WayPiece, half: Vec2, car: &CarOnTheRoad) -> f64 {
    let forward = piece.heading();
    if piece.length() == 0.0 {
        return if car.overlap(piece.place(0.0), forward, half) > GRAZES {
            0.0
        } else {
            f64::INFINITY
        };
    }
    let off = car.at() - piece.place(0.0);
    if off.dot(forward.orthogonal()).abs()
        >= half.y() + car.reach_along(forward.orthogonal()) - GRAZES
    {
        return f64::INFINITY;
    }
    let along = off.dot(forward);
    if along <= 0.0 {
        f64::INFINITY
    } else {
        maxf(0.0, along - half.x() - car.reach_along(forward))
    }
}

#[cfg(test)]
mod tests;
