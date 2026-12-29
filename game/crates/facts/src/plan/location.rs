//! A place a dawn's draw may put an event on, and what stands there.
//!
//! Replaces `src/events/model/location.gd`.

use crate::below::*;

/// What ground a location is, which decides the tiles a row may stand on in it (`takes()`): a street's sidewalk, a
/// street's section (its carriageway, for an event that spans the street or drives it), an alley, an open lot (a
/// square or a park), or a junction box.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum LocationKind {
    Sidewalk,
    Section,
    Alley,
    Open,
    Junction,
}

/// One location of a street, the place a drawn event stands: a street is split along its length into three
/// sections, an event that spans the street takes a whole section, and otherwise a section holds two locations, one
/// per sidewalk, so a street has up to six. A `Location` is either of the two kinds: a sidewalk location (one
/// sidewalk band of one section) or a section (the street's whole width over the section's length);
#[derive(Clone, Debug)]
pub struct Location {
    /// None for an alley, an open lot and a junction's box, which are on no street.
    segment: Option<Segment>,
    /// Which of its street's three sections the location is in, 0 to 2 along the street from its first junction.
    section: i64,
    tiles: CellRect,
    center: Vec2,
    view: View,
    /// False where a fixed part holds the ground for the day (`DayLocations.lay_out()`).
    available: bool,
    /// What a phase put here, or none while nothing has.
    plan: Option<PlanId>,
    /// Whether a body of the region wall holds it, which has no number among the day's plans.
    is_the_walls: bool,
    /// The beat her walk stood here (`take_for_her_walk()`) and has not given back, or null.
    beat: Option<PlanId>,
    kind: LocationKind,
    /// Whether a draw has filled it, with an event or with nothing (`record()`).
    drawn: bool,
    /// The tiles of the whole thing it is a part of, for a location of no street (`part_of()`).
    whole: CellRect,
}

impl Location {
    /// `whole` is the tiles of the whole thing a location of no street is a part of (`part_of()`): an alley's third
    /// its alley's rect, an open lot's cell its lot's bounds, a junction box its own rect; a street's location
    /// passes none.
    /// The old default of `kind`: `Kind.SECTION`.
    /// The old default of `whole`: `Rect2i()`.
    pub fn new(
        segment: Option<Segment>,
        section: i64,
        tiles: CellRect,
        center: Vec2,
        view: View,
        available: bool,
        kind: LocationKind,
        whole: CellRect,
    ) -> Self {
        Self {
            segment,
            section,
            tiles,
            center,
            view,
            available,
            plan: None,
            is_the_walls: false,
            beat: None,
            kind,
            drawn: false,
            whole,
        }
    }

    /// The street the location is part of.
    pub fn segment(&self) -> Option<&Segment> {
        self.segment.as_ref()
    }

    /// The tiles the location covers.
    pub fn tiles(&self) -> CellRect {
        self.tiles
    }

    /// The tiles of the whole thing the location is a part of, the unit it draws with (`DayUnits`): a sidewalk's or
    /// a section's street (`StreetNetwork.Segment.tile_rect()`); an alley's third its alley, an open lot's cell its
    /// lot, a junction box itself, as each was told at layout.
    pub fn part_of(&self) -> CellRect {
        self.segment.map_or(self.whole, |street| street.tile_rect())
    }

    /// The tiles a route starting in the location may lie on: for a sidewalk or a section, its street's rect grown
    /// by a street's width at both ends along the street, so the junction boxes at its ends are on it and nothing
    /// past them; for any other location, the whole it is a part of (`part_of()`).
    pub fn run(&self) -> CellRect {
        self.segment.map_or(self.whole, |street| street.run_rect())
    }

    /// The middle of the location, in world space.
    /// Old name: `centre`.
    pub fn center(&self) -> Vec2 {
        self.center
    }

    /// The view the location is in (`PlacementView.View`), told it at dawn.
    pub fn view(&self) -> View {
        self.view
    }

    /// Whether the location is open to an event at all today: false on ground a fixed part holds, a closure, a hard
    /// seal's street, the region wall or one of its doors, or the home's streets.
    pub fn is_available(&self) -> bool {
        self.available
    }

    /// Whether a phase has already put a plan here (`take()`), so no draw happens for it.
    pub fn is_taken(&self) -> bool {
        self.plan.is_some() || self.is_the_walls
    }

    /// Whether a body of the region wall holds it for the day (`take_for_the_wall()`).
    pub fn is_the_walls(&self) -> bool {
        self.is_the_walls
    }

    /// A body of the region wall holds the place for the day. It stands beside the day's plans and has no number among
    /// them while the dawn runs, so the place names no plan: that it is held is all there is to ask.
    pub fn take_for_the_wall(&mut self) {
        self.is_the_walls = true;
    }

    /// Puts `plan` here for the day, as a phase assigns it: by `StreetLocations` on a street, by `DayLocations` on
    /// the ground beyond the streets.
    pub fn take(&mut self, plan: PlanId) {
        self.plan = Some(plan);
    }

    /// Whether a draw may still fill it: available, nothing put here and not drawn yet. What a unit's draw speaks
    /// for (`UnitRoom`, `MarbleDraw`) and what a phase may still fill (`DayLocations.open_locations()`).
    pub fn is_open(&self) -> bool {
        self.available && !self.is_taken() && !self.drawn
    }

    /// Whether `other` lies inside this location's section: the same street and the same section, whichever side.
    /// What `StreetLocations` takes along with a section.
    pub fn shares_a_section_with(&self, other: &Location) -> bool {
        other.segment == self.segment && other.section == self.section
    }

    /// What ground the location is (`Kind`).
    pub fn kind(&self) -> LocationKind {
        self.kind
    }

    /// Whether a row may stand on a tile of `type` in this location: a sidewalk location takes anything but the
    /// carriageway and the crossings, a section its carriageway (`ROAD`), an alley its alley, an open lot its park
    /// or square, a junction box its street ground (its sidewalk corners, its carriageway and its crossings).
    pub fn takes(&self, kind: TileType) -> bool {
        match self.kind {
            LocationKind::Sidewalk => kind != TileType::Road && kind != TileType::Crossing,
            LocationKind::Section => kind == TileType::Road,
            LocationKind::Alley => kind == TileType::Alley,
            LocationKind::Open => kind == TileType::Park || kind == TileType::Square,
            LocationKind::Junction => {
                kind == TileType::Crossing || kind == TileType::Sidewalk || kind == TileType::Road
            }
        }
    }

    /// Stands `plan`, a beat her walk lays, here for the day (`DayLocations.take_for_her_walk()`), and remembers it
    /// as the beat: the location is the one place that says a beat stands on it, and the unit reads it from its
    /// locations (`PlacementUnit.beats()`).
    pub fn take_for_her_walk(&mut self, plan: PlanId) {
        self.plan = Some(plan);
        self.beat = Some(plan);
    }

    /// The beat her walk stands here, while it is what stands here, else null: a section swapped in over it (day
    /// 13's task roadblock, `take()`) ends it without a second call.
    pub fn beat(&self) -> Option<PlanId> {
        self.beat.filter(|beat| self.plan == Some(*beat))
    }

    /// Gives the location back where `plan` is the beat here: a beat her walk laid here and has laid somewhere else
    /// (`DayLocations.give_back()`). Where something else stands here, or nothing, it changes nothing. Whether a
    /// draw has filled it stays as it was: a location whose unit has not drawn is open again, and one whose unit
    /// has is drawn with nothing on it (`MarbleDraw.draw()` left it drawn while the beat stood on it).
    pub fn give_back(&mut self, plan: PlanId) {
        if self.plan == Some(plan) {
            self.plan = None;
        }
        if self.beat == Some(plan) {
            self.beat = None;
        }
    }

    /// Whether a draw has filled it yet, with an event or with nothing.
    pub fn is_drawn(&self) -> bool {
        self.drawn
    }

    /// Records what the draw put here: `plan`, or nothing for the empty event.
    pub fn record(&mut self, plan: Option<PlanId>) {
        self.drawn = true;
        if plan.is_some() {
            self.plan = plan;
        }
    }
}

#[cfg(test)]
mod tests;
