//! The people and the cars of the day with everything they ask of the others, which is why they are joined here: the
//! crowd names no other part, and what it is lent for a call is made of the city, the lights, the ways and the picture.
//!
//! What a step hands them is `ports::AroundTheCrowd`.

use crate::Made;
use crate::events::trace_its_rim;
use base::hash::hash_text;
use base::screen::{DESIGN_SIZE, ROTATED_SIZE};
use base::{Cell, DrawKind, Random, Rect, Vec2, tuning};
use crowd::{Arcs, Curbs, DayOfTheCrowd, Huts, Keeper, Kit};
use facts::{CityMap, CityNow, DayStreets, Gates, Moves, TrafficSignals};
use figures::PanTimetable;
use finding_the_way::{Navigator, WayPastHer};
use paint::HaloNow;
use paint::{DrawList, Look};
use ports::{
    AllThatLands, AroundTheCrowd, CameraWay, CarsMakeWay, Crowd, CrowdId, CrowdView,
    ExcitementSources, HeldGround, HerNow, HerOnTheStreet, HerOrder, HutLines, PassersBy, SourceId,
    Told, Turns,
};
use rows::{DaySpec, EventCatalogue};
use std::rc::Rc;

/// How far past the picture a drawing is still made, in px. Replaces `DrawnView.MARGIN`.
const PAST_THE_PICTURE: f64 = 64.0;

/// How many are there, for the figures the page saves.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Counted {
    pub walkers: usize,
    pub cars: usize,
}

/// What of the crowd the events ask and what of it both write on. Lent for one call.
pub(crate) struct OfTheCrowd<'a> {
    pub passers_by: &'a mut dyn PassersBy,
    pub huts: &'a mut dyn HutLines,
    pub moves: &'a mut Moves,
    pub gates: &'a Gates,
    pub turns: &'a dyn Turns,
}

/// The crowd of one city, joined with what it is lent.
pub struct People {
    keeper: Keeper,
    kit: Kit,
    gates: Gates,
    moves: Moves,
    huts: Huts,
    turns: Rc<Arcs>,
}

/// What of the city a call of the crowd reads and what of it the crowd moves on.
pub(crate) struct Streets<'a> {
    pub city: CityNow<'a>,
    pub lights: &'a mut TrafficSignals,
}

/// What the crowd takes for seen from a camera that stands at `camera`: the picture, a margin round it for what is
/// drawn, and the square that holds it upright and turned. Replaces `src/ui/screen_crowd_view.gd`.
pub(crate) fn seen_from(camera: Vec2) -> CrowdView {
    let half = tuning::VIEW_HALF_EXTENT;
    let shown = Rect::at(camera - half, half * 2.0);
    let zoom = DESIGN_SIZE.x() / (half.x() * 2.0);
    let long = DESIGN_SIZE.x().max(ROTATED_SIZE.x()) / zoom;
    let high = DESIGN_SIZE.y().max(ROTATED_SIZE.y()) / zoom;
    let square = Vec2::new(long, high);
    CrowdView {
        drawn: shown.grow(PAST_THE_PICTURE),
        shown,
        square: Rect::at(camera - square * 0.5, square),
    }
}

impl People {
    /// Nobody yet: a day begins with [`People::begin_the_day`].
    pub fn of(map: &CityMap, made: &Made) -> Self {
        let lattice = Rc::new(map.lattice().clone());
        let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
        let boom = rows.by_id("checkpoint_gate");
        let boom = boom.expect("the catalogue has the row of the checkpoint's gate");
        let kit = Kit::new(map, &made.sizes);
        let curbs = Curbs::new(map, kit.curb_grounds());
        Self {
            keeper: Keeper::new(map, boom, curbs, Box::new(kit.places_of_cars())),
            gates: Gates::default(),
            moves: Moves::default(),
            huts: Huts::new(&lattice),
            turns: Rc::new(Arcs::new(&lattice)),
            kit,
        }
    }

    /// So many steps of the city went by before its first day.
    pub(crate) fn nobody_was_out_for(&mut self, steps: u32) {
        self.keeper.nobody_was_out_for(steps);
    }

    /// Before a day's events begin: nobody means to step anywhere yet, and the booms are the day's.
    pub(crate) fn clear_for_the_day(&mut self, gates: Gates) {
        self.moves = Moves::default();
        self.gates = gates;
    }

    pub(crate) fn lent_to_the_events(&mut self) -> OfTheCrowd<'_> {
        OfTheCrowd {
            passers_by: &mut self.keeper,
            huts: &mut self.huts,
            moves: &mut self.moves,
            gates: &self.gates,
            turns: &*self.turns,
        }
    }

    /// Every boom up, as a car that waits at one gets it: the crowd's cars do not come on a test's word.
    #[cfg(test)]
    pub(crate) fn raise_the_booms(&mut self) {
        for gate in 0..self.gates.all().len() {
            self.gates
                .gate_to_move(facts::GateId(gate as u32))
                .set_boom_up(true);
        }
    }

    pub(crate) fn turns(&self) -> Rc<dyn Turns> {
        self.turns.clone()
    }

    /// What she is to a vehicle by what the crowd's cars wait for: the events' cars, which step before them, read what was
    /// followed in the step before.
    pub(crate) fn what_she_is_to_a_car(&self, her: &HerNow, city: CityNow<'_>) -> HerOnTheStreet {
        self.keeper.crosswalk_wish().her_on_the_street(her, &city)
    }

    /// The cars on `tiles`, where a body was laid, are taken off where she does not see it.
    pub(crate) fn clear_of_cars(
        &mut self,
        streets: Streets<'_>,
        (view, focus): (&CrowdView, Vec2),
        tiles: &[Cell],
    ) {
        if tiles.is_empty() {
            return;
        }
        self.lent(
            streets,
            (view, Some(focus), None),
            None,
            |keeper, around| {
                keeper.recycle_cars_on(around, tiles);
            },
        );
    }

    /// Lends the keeper all it asks for one call.
    fn lent<T>(
        &mut self,
        streets: Streets<'_>,
        (view, focus, shot): (&CrowdView, Option<Vec2>, Option<&dyn CameraWay>),
        lands: Option<&AllThatLands>,
        call: impl FnOnce(&mut Keeper, &mut AroundTheCrowd<'_>) -> T,
    ) -> T {
        let mut around = AroundTheCrowd {
            city: streets.city,
            lights: streets.lights,
            gates: &mut self.gates,
            moves: &mut self.moves,
            huts: &mut self.huts,
            ways: &Navigator,
            turns: &*self.turns,
            past_her: &WayPastHer,
            view,
            focus: focus.as_ref(),
            shot,
            lands,
            makes: &self.kit,
        };
        call(&mut self.keeper, &mut around)
    }

    /// The day's whole crowd round `at`, as dense as the day says, or nobody at all. A day that begins without cars on
    /// its lesson's way has them taken aside before anybody is made, but where it `keeps_cars` until she sets out: the
    /// street behind the title has its traffic. Replaces `DayDirector._start_the_crowd()`.
    pub(crate) fn begin_the_day(
        &mut self,
        streets: Streets<'_>,
        (day, spec, keeps_cars): (&DayStreets, &DaySpec, bool),
        (at, view): (Vec2, &CrowdView),
        draws: &mut Random,
    ) {
        let (map, share) = (streets.city.map, spec.crowd_share());
        let route = day.tutorial().filter(|_| spec.starts_car_free());
        if share > 0.0 {
            self.keeper.use_car_free_start(route, map, !keeps_cars);
        }
        let crowd = DayOfTheCrowd {
            day: spec.day_number(),
            focus: Some(at),
            is_empty: false,
            is_city_view: false,
            walkers_uniformly: false,
            walkers_by: share,
            cars_by: share,
        };
        self.lent(streets, (view, None, None), None, |keeper, around| {
            keeper.forget_her(around);
            if share > 0.0 {
                keeper.start_day(around, Some(day), &crowd, draws);
            } else {
                keeper.clear(around);
            }
        });
    }

    /// One step of the lights and of everybody on the street, with her as she is now once she walks among them. The crowd's
    /// field lies round `focus`: she, or where the camera of an opening shot is.
    pub(crate) fn step(
        &mut self,
        streets: Streets<'_>,
        (her, focus, shot): (Option<&HerNow>, Vec2, Option<&dyn CameraWay>),
        (view, lands): (&CrowdView, Option<&AllThatLands>),
        delta: f64,
        (orders, told): (&mut Vec<HerOrder>, &mut Vec<Told>),
    ) {
        self.lent(
            streets,
            (view, Some(focus), shot),
            lands,
            |keeper, around| keeper.step(around, her, delta, orders, told),
        );
    }

    /// No car comes on this ground, or none anywhere, and those out of sight there are parked.
    pub(crate) fn hold_new_cars(
        &mut self,
        streets: Streets<'_>,
        looks_at: Vec2,
        on: Option<HeldGround>,
    ) {
        let view = &seen_from(looks_at);
        self.lent(streets, (view, None, None), None, |keeper, around| {
            keeper.hold_new_cars(around, on);
        });
    }

    /// No ground is held free of cars any more, but where the whole city's cars are held.
    pub(crate) fn let_new_cars_in(&mut self) {
        self.keeper.let_new_cars_in();
    }

    /// The opening shot begins: the streets round its camera get their people, and cars drive where it will look.
    pub(crate) fn go_along(
        &mut self,
        streets: Streets<'_>,
        looks_at: Vec2,
        camera: &dyn CameraWay,
    ) {
        let seed = streets.city.map.city_seed();
        let draws = |stream: &str| Random::new(hash_text(&format!("{stream}:{seed}")));
        let places = self.kit.places_of_cars();
        let lent = (&seen_from(looks_at), Some(looks_at), Some(camera));
        self.lent(streets, lent, None, |keeper, around| {
            keeper.seat_walkers_for_the_shot(around, draws("opening_shot_walkers"));
            let timetable = Box::new(PanTimetable::default());
            let draws = draws("opening_shot_cars");
            keeper.seat_cars_for_the_shot(around, camera, timetable, &places, draws);
        });
    }

    /// The view has jumped there: the cars in it are parked and every walker has a new place.
    pub(crate) fn cut_to(&mut self, streets: Streets<'_>, looks_at: Vec2) {
        let view = &seen_from(looks_at);
        self.lent(streets, (view, None, None), None, |keeper, around| {
            keeper.park_cars_in(around, view.shown);
            keeper.place_the_walkers_anew(around);
        });
    }

    /// Her own camera has the view back: the shot's cars go, no other comes in, and the walkers are the day's number again.
    pub(crate) fn let_go_of_the_shot(&mut self, streets: Streets<'_>, looks_at: Vec2) {
        let view = &seen_from(looks_at);
        self.lent(streets, (view, None, None), None, |keeper, around| {
            keeper.let_go_of_the_shot_cars(around);
            keeper.hold_new_cars(around, None);
            keeper.let_go_of_the_shot_walkers(around);
        });
    }

    /// Everybody's picture `between` their last two steps.
    pub(crate) fn draw(
        &self,
        between: f64,
        glows: &[(SourceId, HaloNow)],
        made: &Made,
        list: &mut DrawList,
    ) {
        for seen in self.keeper.seen() {
            let from = list.drawn().len();
            made.crowd.draw(seen, between, &made.pictures, list);
            trace_its_rim(
                glows,
                SourceId::Crowd(seen.id),
                (from, DrawKind::Crowd),
                list,
            );
        }
    }

    /// One of them alone, for the beat on what ended the day.
    pub(crate) fn draw_one(&self, id: CrowdId, between: f64, made: &Made, list: &mut DrawList) {
        if let Some(seen) = self.keeper.seen().into_iter().find(|seen| seen.id == id) {
            made.crowd.draw(seen, between, &made.pictures, list);
        }
    }

    pub fn crowd(&self) -> &Keeper {
        &self.keeper
    }

    /// What of the crowd excites the baby.
    pub(crate) fn sources(&self) -> &dyn ExcitementSources {
        &self.keeper
    }

    pub(crate) fn sources_mut(&mut self) -> &mut dyn ExcitementSources {
        &mut self.keeper
    }

    /// How many are out, and how many of those stand `within`.
    pub fn counted(&self, within: Rect) -> [Counted; 2] {
        let mut counted = [Counted::default(); 2];
        for seen in self.keeper.seen() {
            let is_within = seen.is_shown && within.has_point(seen.place);
            for (count, counts) in counted.iter_mut().zip([true, is_within]) {
                match seen.id {
                    CrowdId::Walker(_) => count.walkers += usize::from(counts),
                    CrowdId::Car(_) => count.cars += usize::from(counts),
                }
            }
        }
        counted
    }
}

#[cfg(test)]
mod recorded;
#[cfg(test)]
pub(crate) mod tests;

mod staged;
pub use staged::Actor;
