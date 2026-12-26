//! The road the crowd's cars and the driving events share, and the way a driving car means to take.
//!
//! Replaces `src/world/road_share.gd`, `src/world/driven_way.gd`.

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
    held: CellSet,
}

impl RoadShare {
    /// What a car that holds a box holds it on: the street up the screen, the one across it, or both (their sum) in
    /// a turn.
    pub const HELD_UP: i64 = 1;

    pub const HELD_ACROSS: i64 = 2;

    /// It asks where the crowd's cars are, and is itself where `it` says, with `way` before it.
    pub fn asks(&mut self, it: &CarOnTheRoad, way: &DrivenWay) {
        todo!()
    }

    /// A red light holds it at the junction before it, or she does, or nothing does any more.
    pub fn is_held(&mut self, held: bool) {
        todo!()
    }

    /// It takes the junction `box`, for this tick.
    pub fn takes(&mut self, bounds: Cell) {
        todo!()
    }

    /// It comes to the junction `box` behind others, or will once they are through: for this tick only a car that
    /// drives into it along `heading`, as it will itself, has the right to.
    pub fn clears(&mut self, bounds: Cell, heading: Vec2) {
        todo!()
    }

    /// Whether a car of the crowd is in the way in `box` of one that drives through it straight on, up the screen
    /// where `vertical`; of one that `turns` there any car in it is.
    pub fn is_in_the_way_in(&self, bounds: Cell, vertical: bool, turns: bool) -> bool {
        todo!()
    }

    /// How far along `way` its vehicle gets before it is in one of the crowd's cars, in px, looking `sees` px down
    /// it, as those cars stand now; `INF` where it is in none. One that is behind its middle where it stands is no
    /// matter: that one waits for it.
    pub fn room_along(&self, way: &DrivenWay, sees: f64) -> f64 {
        todo!()
    }

    /// Whether an event's car asks where its cars are.
    pub fn is_asked(&self) -> bool {
        todo!()
    }

    /// Whether a car of the crowd set down at `at`, or coming out of a turn there, facing `heading` and reaching
    /// `half`, would be `gap` px clear of the event's car in its lane, and out of the road it is about to drive:
    /// the lanes' own index knows only the crowd's.
    pub fn is_clear_of_it(&self, at: Vec2, heading: Vec2, half: Vec2, gap: f64) -> bool {
        todo!()
    }

    /// Its cars are at `cars` and hold the boxes `held`.
    pub fn tell(&mut self, cars: &[CarOnTheRoad], held: &CellSet) {
        todo!()
    }

    /// Whether the event's car is about to drive over the ground somebody walks who sets out from `from` along
    /// `heading`, as far as a road is wide. One that a red light holds, or she, comes over nobody's.
    pub fn comes_over(&self, from: Vec2, heading: Vec2) -> bool {
        todo!()
    }

    /// The boxes an event's car takes, which are the crowd's again unless it takes them once more before the next
    /// ask.
    pub fn boxes_taken(&self) -> Vec<Cell> {
        todo!()
    }

    /// The boxes it comes to behind others, each with the one way a car may drive into it, on the same terms.
    pub fn boxes_cleared(&self) -> &OrderedMap<Cell, Vec2> {
        todo!()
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
        todo!()
    }

    pub fn at(&self) -> Vec2 {
        todo!()
    }

    /// How deep the ground of another that faces `heading` with its middle at `there`, reaching `half`, lies in its
    /// own, in px, by the axes of both; below nothing with room between them.
    pub fn overlap(&self, there: Vec2, heading: Vec2, half: Vec2) -> f64 {
        todo!()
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
        todo!()
    }

    /// The ground of what drives it.
    pub fn vehicle(&self) -> &VehicleFootprint {
        todo!()
    }

    /// Straight on from `from` along `heading` for `length` px.
    pub fn goes_straight(&mut self, from: Vec2, heading: Vec2, length: f64) {
        todo!()
    }

    /// One place of an arc, the next `PLACES_EVERY` further on.
    pub fn passes(&mut self, at: Vec2, heading: Vec2) {
        todo!()
    }

    /// It comes onto a street that `runs_up` the screen, or across it, out of another street.
    pub fn turns_onto(&mut self, runs_up: bool) {
        todo!()
    }

    pub fn is_turning_onto(&self, runs_up: bool) -> bool {
        todo!()
    }

    /// Whether the vehicle touches `her` with its front or its side within its first `road` px, with her where she
    /// is, or at `middle` with her stroller at `stroller` (`VehicleThere.where_she_walks()`).
    /// The old default of `middle`: `her.middle()`.
    /// The old default of `stroller`: `her.stroller()`.
    pub fn touches(&self, her: &HerGround, road: f64, middle: Vec2, stroller: Vec2) -> bool {
        todo!()
    }

    /// Whether `her` is, and stays for `VehicleTouch.SEES_HER_COME` `going` as she does, clear of the band each
    /// piece within its first `road` px sweeps (`VehicleThere.stays_clear_of_its_band()`): then it meets her
    /// nowhere on them. The pieces are the ones `touches()` asks, one that begins at the very end of the road
    /// included.
    pub fn stays_clear_of(&self, her: &HerGround, going: Vec2, road: f64) -> bool {
        todo!()
    }

    /// The pieces of it the vehicle can be over `ground` on: the straight ones, and the places along its arcs where
    /// any of those comes near.
    pub fn pieces_near(&self, ground: Rect) -> Vec<WayPiece> {
        todo!()
    }

    /// How far along it its first arc begins, in px, `INF` where it has none.
    pub fn turns_after(&self) -> f64 {
        todo!()
    }

    /// How long all of it is, in px.
    pub fn length(&self) -> f64 {
        todo!()
    }

    pub fn pieces(&self) -> &[WayPiece] {
        todo!()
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
    there: Option<VehicleThere>,
}

impl WayPiece {
    pub fn new(
        vehicle: &VehicleFootprint,
        from: Vec2,
        heading: Vec2,
        length: f64,
        begins: f64,
    ) -> Self {
        todo!()
    }

    /// How far along the whole way it begins, in px.
    pub fn begins_after(&self) -> f64 {
        todo!()
    }

    pub fn length(&self) -> f64 {
        todo!()
    }

    pub fn heading(&self) -> Vec2 {
        todo!()
    }

    /// Where the vehicle's middle is `on` px along this piece.
    pub fn place(&self, on: f64) -> Vec2 {
        todo!()
    }

    /// The vehicle where this piece begins, made when it is first asked for: nobody asks of most places of an arc.
    pub fn there(&self) -> VehicleThere {
        todo!()
    }
}
