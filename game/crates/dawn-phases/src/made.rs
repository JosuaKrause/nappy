//! What a dawn has made so far: the one value that goes through its phases. Replaces what
//! `src/events/model/dawn_context.gd` builds.

use crate::Given;
use base::{Cell, CellRect, Rect};
use facts::{CalmAreas, DayEvents, EventPlan, PlanId};
use ports::{
    DawnsDraw, GroundForRows, LocationId, PlaceBook, PlaceJudge, RoomOnTheStreet, RulesAsk,
    StreetRule,
};
use rows::EventDef;
use std::rc::Rc;

/// A line of the dawn's own account for the run log.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Note {
    pub kind: &'static str,
    pub text: String,
}

/// What the root keeps of a dawn for the rest of the day.
pub type PartsOfADay = (
    DayEvents,
    Box<dyn PlaceBook>,
    Rc<dyn GroundForRows>,
    Box<dyn DawnsDraw>,
);

/// **The day as far as the phases have come.** Each phase adds to it and reads what was added before it; when the last
/// has run, the root takes it apart ([`Made::into_parts`]).
pub struct Made {
    events: DayEvents,
    book: Box<dyn PlaceBook>,
    ground: Rc<dyn GroundForRows>,
    kept_clean: Cell,
    quiet: Vec<Rect>,
    her_lines: Box<dyn RoomOnTheStreet>,
    off_the_routes: Box<dyn StreetRule>,
    draw: Option<Box<dyn DawnsDraw>>,
    notes: Vec<Note>,
}

impl Made {
    pub(crate) fn new(given: &Given<'_>) -> Self {
        let Given { city, spec, .. } = *given;
        let corridor = given.corridor();
        // Asked of the scars before the day's rules stand, so it is a judge of its own: her lines read neither the calm
        // ground nor what is drawn.
        let lines = RulesAsk {
            corridor,
            doors: given.doors,
            keeps_the_main_road_open: true,
            ..RulesAsk::default()
        };
        let rules = given.makes_rules;
        Self {
            events: DayEvents::over(given.calm.clone(), given.standing.plans().to_vec()),
            book: given.makes_the_draw.book(city, given.walk),
            ground: rules.ground(city, corridor, spec.keeps_the_home_streets_clear()),
            kept_clean: CalmAreas::NONE,
            quiet: Vec::new(),
            her_lines: rules.room(city, &lines),
            off_the_routes: rules.off_the_routes(city, corridor, home_street_ground(given)),
            draw: None,
            notes: Vec::new(),
        }
    }

    pub fn events(&self) -> &DayEvents {
        &self.events
    }

    pub fn notes(&self) -> &[Note] {
        &self.notes
    }

    /// The day's plans, the book of places, the ground for rows and the draw that goes on while she walks.
    pub fn into_parts(self) -> PartsOfADay {
        let draw = self.draw.expect("the draw's phase runs in every dawn");
        (self.events, self.book, self.ground, draw)
    }

    pub(crate) fn add(&mut self, plan: EventPlan) -> PlanId {
        self.events.add(plan)
    }

    pub(crate) fn note(&mut self, kind: &'static str, text: String) {
        self.notes.push(Note { kind, text });
    }

    pub(crate) fn book(&self) -> &dyn PlaceBook {
        &*self.book
    }

    pub(crate) fn book_to_write(&mut self) -> &mut dyn PlaceBook {
        &mut *self.book
    }

    pub(crate) fn ground(&self) -> &Rc<dyn GroundForRows> {
        &self.ground
    }

    /// Adds `plan` and gives it `place`, so that nothing is drawn there.
    pub(crate) fn stand_at(&mut self, plan: EventPlan, place: LocationId) {
        let id = self.events.add(plan);
        self.book.assign(place, id);
    }

    /// Gives `id` the place that holds the tile `plan` stands on, where there is one.
    pub(crate) fn hold_its_place(&mut self, given: &Given<'_>, plan: &EventPlan, id: PlanId) {
        if let Some(place) = self.place_under(given, plan) {
            self.book.assign(place, id);
        }
    }

    /// Has the wall hold the place that holds the tile `body` stands on, where there is one.
    pub(crate) fn hold_a_place_for_the_wall(&mut self, given: &Given<'_>, body: &EventPlan) {
        if let Some(place) = self.place_under(given, body) {
            self.book.hold_for_the_wall(place);
        }
    }

    fn place_under(&self, given: &Given<'_>, plan: &EventPlan) -> Option<LocationId> {
        let tile = given.tile_of(plan.placed_at());
        self.book.holding(tile, given.city.tile_at(tile))
    }

    pub(crate) fn keep_clean(&mut self, block: Cell) {
        self.kept_clean = block;
    }

    pub(crate) fn kept_clean(&self) -> Cell {
        self.kept_clean
    }

    /// Nothing asked for from now on may be loud on this ground.
    pub(crate) fn keep_quiet(&mut self, ground: Vec<Rect>) {
        self.quiet = ground;
    }

    pub(crate) fn hold_the_draw(&mut self, draw: Box<dyn DawnsDraw>) {
        self.draw = Some(draw);
    }

    /// What was placed so far and what stands beside it.
    pub(crate) fn placed_and_standing(&self) -> Vec<&EventPlan> {
        let placed = self.events.placements().iter();
        placed.chain(self.events.standing()).collect()
    }

    pub(crate) fn placed(&self) -> Vec<&EventPlan> {
        self.events.placements().iter().collect()
    }

    /// **The day's rules of the street**, over what is known of the day by now. Asked for only once the calm area kept
    /// clean is decided; each asker has its own, since two made for the same settings answer alike.
    pub(crate) fn rules(&self, given: &Given<'_>) -> Box<dyn RoomOnTheStreet> {
        let spec = given.spec;
        let mut leave_alone = if spec.keeps_the_unused_calm_clean() {
            given.calm.unused_ground()
        } else {
            Vec::new()
        };
        if self.kept_clean != CalmAreas::NONE {
            leave_alone.push(given.calm.ground_of(self.kept_clean));
        }
        let asked = RulesAsk {
            corridor: given.corridor(),
            leave_alone: &leave_alone,
            doors: given.doors,
            notices_one_at_a_time: spec.notices_one_at_a_time(),
            keeps_her_walk_open: spec
                .keeps_her_walk_open()
                .then_some((given.standing.plans(), given.walk)),
            keeps_the_main_road_open: !spec.seals_off_the_main_road(),
            fires: given.fires,
            judges_what_is_drawn: true,
        };
        let mut rules = given.makes_rules.room(given.city, &asked);
        if !self.quiet.is_empty() {
            rules.keep_quiet(&self.quiet);
        }
        rules
    }

    /// A judge of places over the day's rules.
    pub(crate) fn judge(
        &self,
        given: &Given<'_>,
        asked: &ports::JudgeAsk<'_>,
    ) -> Box<dyn PlaceJudge> {
        given.makes_the_draw.judge(
            asked,
            Rc::clone(given.builds),
            Rc::clone(&self.ground),
            self.rules(given),
        )
    }

    /// **Whether `plan` leaves the day's routes their ground**, what a scar and a spoiler are asked: no body on a tile a
    /// route runs along nor in the street she starts on, a line for her past it, and a way across at each junction.
    pub(crate) fn keeps_the_routes(&mut self, given: &Given<'_>, plan: &EventPlan) -> bool {
        let tile = given.tile_of(plan.placed_at());
        let placed = self.events.placements().iter();
        let among: Vec<&EventPlan> = placed.chain(self.events.standing()).collect();
        self.off_the_routes.allows(given.city, plan, tile, &[])
            && self.her_lines.keeps_her_lines(given.city, plan, &among)
    }

    /// `row` stood on the first of `tiles` that leaves the routes their ground.
    pub(crate) fn first_that_stands(
        &mut self,
        given: &Given<'_>,
        row: &Rc<EventDef>,
        tiles: impl IntoIterator<Item = Cell>,
    ) -> Option<EventPlan> {
        tiles
            .into_iter()
            .map(|tile| EventPlan::new(row, given.world_of(tile), &[]))
            .find(|plan| self.keeps_the_routes(given, plan))
    }
}

/// The street her front door opens onto, which nothing is placed on: a stretch she does not choose to walk is no place
/// for something to choose about.
fn home_street_ground(given: &Given<'_>) -> CellRect {
    given.city.map.home_street().tile_rect()
}

#[cfg(test)]
mod tests;
