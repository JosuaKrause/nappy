//! The day's events as they are gathered at dawn.
//!
//! Replaces `src/events/model/day_events.gd`, `src/events/model/calm_areas.gd`.

use crate::below::*;

/// What the day's events are, read through one object while dawn plans them: the rows in the order they were
/// placed, and the facts derived from them — which calm areas each spoils and whether one is a pursuit — kept in
/// step with every row added. The dawn's context makes one per walk (`DawnContext.events()`, with `over()`) and the
/// dawn's passes are its only writers;
#[derive(Clone, Debug, PartialEq)]
pub struct DayEvents {
    calm: CalmAreas,
    rows: Vec<EventPlan>,
    standing: Vec<EventPlan>,
    /// Calm block -> the rows spoiling it (`Array`EventPlan``), in plan order.
    spoilers: OrderedMap<Cell, Vec<PlanId>>,
    pursuits: i64,
}

impl DayEvents {
    /// An empty plan over `calm`, with `standing` the bodies planned before the catalogue: the day's seals and the
    /// region wall's own bodies, or the escape city's seals on its walk. They stand for the whole plan and are not
    /// its rows: none of them spoils a calm area, since they are the streets' rather than the day's noise.
    /// The old default of `standing`: `[]`.
    pub fn over(calm: CalmAreas, standing: Vec<EventPlan>) -> Self {
        todo!()
    }

    /// Adds `row` after every row already planned.
    pub fn add(&mut self, row: EventPlan) -> PlanId {
        todo!()
    }

    /// Adds each of `rows`, in order.
    pub fn add_all(&mut self, rows: Vec<EventPlan>) {
        todo!()
    }

    /// Every row, in the order placed: what the walk streams, and what a placement is spaced against.
    pub fn placements(&self) -> &[EventPlan] {
        todo!()
    }

    /// How many rows there are.
    pub fn size(&self) -> i64 {
        todo!()
    }

    /// The bodies handed in as standing for the whole plan (`over()`).
    pub fn standing(&self) -> &[EventPlan] {
        todo!()
    }

    /// The rows whose field reaches `block`'s calm ground, in plan order. A playground, a scar the run left and a
    /// row not yet placed never count (`EventPlan.spoils()`).
    pub fn spoilers_of(&self, block: Cell) -> &[PlanId] {
        todo!()
    }

    /// Whether any row's field reaches `block`'s calm ground.
    pub fn is_spoiled(&self, block: Cell) -> bool {
        todo!()
    }

    /// Whether any row is a pursuit.
    pub fn has_a_pursuit(&self) -> bool {
        todo!()
    }
}

/// The day's calm areas as dawn sees them: which they are, the calm ground and the calm tiles of each, which of
/// them she settled in this act, and the one that does not count today. A calm area is a park or a quiet block
/// where the baby can settle; its calm ground is the part of its lot she settles on
/// (`ClosurePlanner.calm_area_rect()`: a courtyard's court, a park's open rect). Worked out once and handed to
/// whoever asks:
#[derive(Clone, Debug, PartialEq)]
pub struct CalmAreas {
    blocks: Vec<Cell>,
    /// Calm block -> its calm ground, in tiles (`Rect2i`).
    rects: OrderedMap<Cell, CellRect>,
    /// Calm block -> the same ground in world space (`Rect2`).
    grounds: OrderedMap<Cell, Rect>,
    /// The areas she settled in this act, most recent first, as handed in.
    used: Vec<Cell>,
    besides: Cell,
}

impl CalmAreas {
    /// The calm areas of `map` today. `used` is every area she has settled in this act, most recent first
    /// (`RunCalendar.settled_this_act()`); it may name an area that is no longer calm, which counts for nothing
    /// here. `day` and `target` (the tiles of the day's narrow resistance target,
    /// `ResistanceDirector.target_ground()`) decide the area that does not count today (`besides()`).
    /// The old default of `used`: `[]`.
    /// The old default of `day`: `0`.
    /// The old default of `target`: `[]`.
    pub fn of(map: &CityMap, used: &[Cell], day: i64, target: &[Cell]) -> Self {
        todo!()
    }

    /// Today's calm blocks, in the map's order.
    pub fn blocks(&self) -> Vec<Cell> {
        todo!()
    }

    /// `block`'s calm ground, in tiles.
    pub fn rect_of(&self, block: Cell) -> CellRect {
        todo!()
    }

    /// `block`'s calm ground in world space: what an event's field reaching it is measured against.
    pub fn ground_of(&self, block: Cell) -> Rect {
        todo!()
    }

    /// Every area she settled in this act, most recent first, calm today or not.
    pub fn used(&self) -> Vec<Cell> {
        todo!()
    }

    /// The calm ground nothing may be placed near today: the ground of every calm area she has not settled in this
    /// act. A placement rule rather than a repair: the events go somewhere else instead, which is the city skill's
    /// *checked before they are accepted, never repaired afterwards*. The areas she *has* used are not in it:
    /// `DawnSpoilers` is aimed at exactly those, and this rule would otherwise cancel it.
    pub fn unused_ground(&self) -> Vec<Rect> {
        todo!()
    }

    /// The area that does not count today, or `NONE`. See `of()`.
    pub fn besides(&self) -> Cell {
        todo!()
    }
}
