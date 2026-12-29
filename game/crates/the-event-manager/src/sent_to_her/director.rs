//! Who sends her what she meets on her way: it asks each of its lists in its step, sends what is due, and answers for the
//! warnings it put up.
//!
//! Replaces `src/events/simulation/event_director.gd` and `src/events/simulation/events_ahead.gd` where they ask the
//! files beside this one.

use super::burning_front::{self, BurningFront};
use super::clear_ways::ClearWays;
use super::down_her_line::{self, Lane};
use super::encounters::Encounters;
use super::in_the_lane::{Asked, ByRoad};
use super::lesson_walk::LessonWalk;
use super::on_her_way::{self, OnHerWay};
use super::poster_pursuer::PosterPursuer;
use super::queue::{DayStart, Queue};
use super::set_off::SetOff;
use super::sited::{self, Sited};
use super::siting::{Siting, ToLay};
use super::units_ahead::{self, UnitsAhead};
use super::{is_under_way, men_out};
use crate::manager::warned_to_come;
use base::{Cell, EventKind, Vec2, run_trace};
use facts::{BodyOwner, EventId, EventPlan, PlanId};
use ports::{
    AroundHer, Comes, ComesBy, EventWord, GoesOnBy, LocationId, MayGoOn, Owed, OwnsWarnings,
    SendAsk, SendsToHer, Sent, Spawn, Told, Warned, WarnedBy, WarningId, WhatStands,
};
use rows::day_spec::{DaySpec, Section};
use rows::event_def::SpawnMode;
use rows::{EventDef, picture_names};
use std::rc::Rc;

/// How soon a turn that sent nothing comes again, in seconds of walking.
const ASKED_AGAIN_AFTER: f64 = 1.0;
/// The row of draws of what is sent on a walk no dawn planned: a section of the escape, or a staged scene.
const OF_A_WALK_HANDED_OVER: &str = "finale-ahead";

#[cfg(test)]
mod tests;

/// Sends her what she meets while she walks. See the module.
#[derive(Clone, Debug, Default)]
pub struct Director {
    /// The day that is walked, `None` before the first.
    spec: Option<DaySpec>,
    queue: Queue,
    ways: ClearWays,
    lesson: LessonWalk,
    siting: Siting,
    /// Whether her walk lays places today: the day left it one, or something handed it one since.
    lays_places: bool,
    on_her_way: OnHerWay,
    burning: BurningFront,
    /// Rows of her route that are laid just ahead of her, by their names.
    just_ahead: Vec<String>,
    /// Marbles of her route that are to be sent ahead of her and found no room.
    waits_for_room: Vec<Rc<EventDef>>,
    dog: OwedDog,
    units: UnitsAhead,
    set_off: SetOff,
    pursuer: PosterPursuer,
    encounters: Encounters,
}

/// The dog that charges down her heading, while there is nowhere for it: its lesson is not lost.
#[derive(Clone, Debug, Default)]
struct OwedDog {
    row: Option<Rc<EventDef>>,
    again_in: f64,
    was_told_of: bool,
}

impl Director {
    /// What the clock sends in this step.
    fn due(&mut self, delta: f64, around: &AroundHer<'_>) -> Option<(Rc<EventDef>, Sited)> {
        let at = around.her.place;
        self.lesson.note_where_she_is(at, around);
        if self.queue.owed() == 0 && self.waits_for_room.is_empty() || !is_under_way(around) {
            return None;
        }
        let heading = around.her.velocity / around.her.velocity.length();
        if self.lesson.holds_her(at, around) {
            let (queue, ways) = (&mut self.queue, &self.ways);
            return self.lesson.send(delta, at, heading, queue, ways, around);
        }
        if !self.queue.is_due(delta) {
            return None;
        }
        if let Some(waited) = self.send_what_waited(at, heading, around) {
            return Some(waited);
        }
        if self.queue.owed() == 0 {
            self.queue.ask_again_after(ASKED_AGAIN_AFTER);
            return None;
        }
        let next = self.queue.peek()?;
        if next.is_a_marble && self.is_a_place(&next.row) {
            self.queue.hand_to_her_walk(&next.row, self.lays_places);
            if self.lays_places {
                let is_just_ahead = self.just_ahead.iter().any(|id| id == next.row.id());
                self.on_her_way.owe_from_her_route(&next.row, is_just_ahead);
            }
            return None;
        }
        let found = sited::find(&next.row, at, heading, &mut self.queue, &self.ways, around);
        let Some(sited) = found else {
            // One that is sent ahead of her never holds up her route: its marble is spent, and it waits for room.
            if next.is_a_marble && next.row.is_sent_ahead() {
                let handed = self.queue.hand_out(&next, around.rows);
                self.waits_for_room.push(handed);
            }
            self.queue.ask_again_after(ASKED_AGAIN_AFTER);
            return None;
        };
        Some((self.queue.hand_out(&next, around.rows), sited))
    }

    fn send_what_waited(
        &mut self,
        at: Vec2,
        heading: Vec2,
        around: &AroundHer<'_>,
    ) -> Option<(Rc<EventDef>, Sited)> {
        for line in 0..self.waits_for_room.len() {
            let row = self.waits_for_room[line].clone();
            let found = sited::find(&row, at, heading, &mut self.queue, &self.ways, around);
            if let Some(sited) = found {
                self.waits_for_room.remove(line);
                self.queue.begin_a_wait();
                return Some((row, sited));
            }
        }
        None
    }

    /// Whether a marble of the row names a place on her way and no moment.
    fn is_a_place(&self, row: &EventDef) -> bool {
        row.spawn_mode_on(self.queue.day()) == SpawnMode::Map && !row.is_sent_ahead()
    }

    /// Sends it by the way its row comes: warned of first, or made at once.
    fn send(&mut self, row: &Rc<EventDef>, sited: Sited, around: &mut AroundHer<'_>) {
        let her = around.her.place;
        let Some(start) = sited.path.first().copied() else {
            return;
        };
        if row.is_warned_in_its_lane() {
            warn_in_its_lane(row, her, &sited.path, around);
        } else if row.warns_before_it_exists() {
            if let [_, second, ..] = sited.path[..] {
                warn_down_her_line(row, her, (start - second).normalized(), around);
            }
        } else if row.comes_down_her_line() {
            self.send_down_her_line(row, sited.path, around);
        } else if row.pursues() {
            self.warn_down_her_heading(row, start, around);
        } else {
            send_across(row, sited, around);
        }
    }

    /// On foot down her street with no warning: from the middle of its beat, for one that goes on through the city.
    fn send_down_her_line(
        &mut self,
        row: &Rc<EventDef>,
        path: Vec<Vec2>,
        around: &mut AroundHer<'_>,
    ) {
        let far = path[0].distance_to(around.her.place);
        let aged = if row.is_sent_ahead() {
            row.age_at_a_point_of_its_beat(self.queue.draw())
        } else {
            row.age_when_warned()
        };
        let asked = Spawn {
            aged,
            ..sent_down(row, path, around)
        };
        around.events.spawn(&mut around.on, &asked);
        let text = format!(
            "{} comes at her from {far:.0}px in front of her at {}, unannounced",
            row.id(),
            her_tile(around),
        );
        around.trace.note("ahead", text);
    }

    /// `sited` is any place on the way it is to come down.
    fn warn_down_her_heading(
        &mut self,
        row: &Rc<EventDef>,
        sited: Vec2,
        around: &mut AroundHer<'_>,
    ) {
        let her = around.her.place;
        let direction = (sited - her).normalized();
        if direction == Vec2::ZERO {
            return;
        }
        if let Some(place) = down_her_line::down_her_heading(row, her, direction, around) {
            let way = ComesBy::HerHeading { direction };
            warn_of(row, way, place, Some(direction), false, around);
            self.dog.was_told_of = false;
            return;
        }
        self.owe_the_dog(row.clone());
        if !self.dog.was_told_of {
            self.dog.was_told_of = true;
            let text = format!(
                "{} has nowhere off screen to stand down her heading at {}; owed again",
                row.id(),
                her_tile(around),
            );
            around.trace.note("ahead", text);
        }
    }

    fn owe_the_dog(&mut self, row: Rc<EventDef>) {
        self.dog.row = Some(row);
        self.dog.again_in = ASKED_AGAIN_AFTER;
    }

    fn send_the_owed_dog(&mut self, delta: f64, around: &mut AroundHer<'_>) {
        if self.dog.row.is_none() || !is_under_way(around) {
            return;
        }
        self.dog.again_in -= delta;
        if self.dog.again_in > 0.0 {
            return;
        }
        if let Some(row) = self.dog.row.take() {
            let ahead = around.her.place + around.her.velocity.normalized();
            self.warn_down_her_heading(&row, ahead, around);
        }
    }

    // What her walk lays.

    fn owe_on_her_way(&mut self, id: PlanId, around: &mut AroundHer<'_>) {
        let row = around.on.plans.plan(id).row().clone();
        self.lays_places = true;
        self.siting.prepare(&row, around);
        self.on_her_way.owe(id);
    }

    fn owe_those_for_her_walk(&mut self, drawn: &[PlanId], around: &mut AroundHer<'_>) {
        for id in units_ahead::for_her_walk(drawn, &*around.on.plans) {
            self.owe_on_her_way(id, around);
        }
    }

    /// Reads the ground of every row a unit may hand her walk today, and has one place of each judged, so that no step of
    /// the walk is the first to.
    fn prepare_for_what_a_unit_may_hand_her(
        &mut self,
        day: i64,
        heat: i64,
        around: &mut AroundHer<'_>,
    ) {
        let rows = around.rows.of_kind(EventKind::Recurring, day, heat);
        for row in rows {
            if row.is_handed_to_her_walk() && row.spawn_mode_on(day) == SpawnMode::Map {
                self.siting.prepare(&row, around);
            }
        }
    }

    /// Puts these rows among the next `size` things on her route. The answer names all of
    /// them, as they lie in the bag: what the rest of the bag took depends on how far into it the day had got.
    fn rig_her_route(
        &mut self,
        rows: &[Rc<EventDef>],
        size: u32,
        is_just_ahead: bool,
        around: &mut AroundHer<'_>,
    ) -> Sent {
        if !self.queue.has_a_route() {
            return Sent::Nothing;
        }
        let ids: Vec<String> = rows.iter().map(|row| row.id().to_owned()).collect();
        let heat = around.run.resistance().progress();
        let rigged = self.queue.rig(&ids, size as usize, heat, around.rows);
        if rigged.is_empty() {
            return Sent::Nothing;
        }
        self.lays_places = true;
        if is_just_ahead {
            self.just_ahead.extend(ids.iter().cloned());
        }
        for id in &ids {
            let row = self.queue.route_row(id).cloned();
            if let Some(row) = row.filter(|row| self.is_a_place(row)) {
                self.siting.prepare(&row, around);
            }
        }
        Sent::NextOnHerRoute(rigged)
    }

    fn put_up_a_mast(&mut self, tiles: &[Cell], around: &mut AroundHer<'_>) -> Sent {
        let Some(mast) = around.rows.mast() else {
            return Sent::Nothing;
        };
        let row = around
            .rows
            .heated(&mast, around.run.resistance().progress());
        let plan = ToLay::New(Box::new(EventPlan::new(&row, Vec2::INF, &[])));
        let laid = self.siting.lay_among(&plan, tiles, around);
        self.siting.end_look();
        let Some(id) = laid else {
            return Sent::Nothing;
        };
        on_her_way::name_the_mast(id, around);
        around.on.take_the_ground_of(id);
        Sent::Placed(vec![id])
    }

    /// The first set piece her walk was owed and she never came near is lit where nobody is, as she comes home: over the
    /// moment it stands, and burnt out for the days to come.
    fn light_what_she_never_met(&mut self, at: Vec2, around: &mut AroundHer<'_>) -> Sent {
        if !self.lays_places {
            return Sent::Nothing;
        }
        for id in around.on.plans.ids().to_vec() {
            let today = around.on.plans.today(id);
            if today.is_waiting_to_be_seen() {
                burning_front::comes_to_pass(id, around);
                around.on.plans.today_mut(id).spend();
                self.say_it_was_never_met(id, at, "burns", around);
                return Sent::Placed(vec![id]);
            }
            let was_met = today.has_been_in_the_world() || today.is_spent();
            if was_met || !around.on.plans.plan(id).is_a_set_piece_on_her_way() {
                continue;
            }
            let run = &*around.run;
            let mut random = run.day_rng(run.header().day(), "dusk-fire");
            let mut draw = |low, high| random.randi_range(low, high);
            if !self.siting.lay_off_her_path(id, at, &mut draw, around) {
                continue;
            }
            around.events.stream(&mut around.on, id, true);
            around.events.stream(&mut around.on, id, false);
            around.on.plans.today_mut(id).spend();
            around.on.ground.release(BodyOwner::Plan(id));
            self.say_it_was_never_met(id, at, "lit at dusk", around);
            return Sent::Placed(vec![id]);
        }
        Sent::Nothing
    }

    fn say_it_was_never_met(&self, id: PlanId, at: Vec2, how: &str, around: &mut AroundHer<'_>) {
        let plan = around.on.plans.plan(id);
        let (row, place) = (plan.row().id(), plan.placed_at());
        around.on.told.push(Told::EventLitUnmet(row));
        let text = format!(
            "{row} was never met: {how} at {}, {:.0}px from where she finished the day, {}",
            run_trace::tile(around.on.ground.world_to_tile(place)),
            place.distance_to(at),
            self.what_her_walk_waited_on(),
        );
        around.trace.note("ahead", text);
    }

    fn what_her_walk_waited_on(&self) -> String {
        let waits = [self.siting.waits(), self.burning.waits()];
        if waits.iter().all(|waits| waits.is_empty()) {
            return "her walk waited on nothing".to_owned();
        }
        let parts: Vec<String> = waits
            .iter()
            .flat_map(|waits| waits.iter())
            .map(|(why, times)| format!("{why} x{times}"))
            .collect();
        format!("her walk waited on {}", parts.join("; "))
    }

    fn draw_round(
        &mut self,
        at: Vec2,
        reach: f64,
        around: &mut AroundHer<'_>,
    ) -> Option<Vec<PlanId>> {
        let drawn = units_ahead::draw_round(at, reach, around)?;
        self.owe_those_for_her_walk(&drawn, around);
        Some(drawn)
    }

    /// Whatever stands in the section goes in the moment the plan comes.
    fn take_a_section(
        &mut self,
        section: LocationId,
        plan: EventPlan,
        around: &mut AroundHer<'_>,
    ) -> Sent {
        let Some(place) = around.book.get(section) else {
            return Sent::Nothing;
        };
        let (middle, tiles) = (place.center(), place.tiles());
        self.draw_round(middle, around.draw.draw_ahead(), around);
        let ground = around.on.ground.tile_rect_to_world(tiles);
        let plans = &*around.on.plans;
        let stands_there = |id: &PlanId| {
            let old = plans.plan(*id);
            old.is_placed() && !plans.today(*id).is_spent() && ground.has_point(old.placed_at())
        };
        let gone: Vec<PlanId> = plans.ids().iter().copied().filter(stands_there).collect();
        let new = around.on.lay(plan);
        around.book.assign(section, new);
        around.events.swap_section(&mut around.on, &gone, new);
        Sent::Placed(vec![new])
    }

    // What a warning of its own comes to.

    fn comes_down_her_line(
        &self,
        warning: &Warned,
        direction: Vec2,
        around: &mut AroundHer<'_>,
    ) -> Comes {
        let (row, her) = (&warning.row, around.her.place);
        let Some(place) = further(warning, direction, around) else {
            return Comes::NotYet;
        };
        let path = sited::open_route(row, place, her, direction, around);
        let is_clear = self.ways.among_all().to_send(&path, row, &*around.on.plans);
        if path.len() < 2 || !is_clear {
            return Comes::Never;
        }
        let asked = Spawn {
            is_the_pelican: warning.is_the_pelican,
            ..warned_to_come(row, path, &*around.on.ground)
        };
        let id = around.events.spawn(&mut around.on, &asked);
        note_it_came(&warning.logged_name, place, around);
        Comes::Came(vec![id])
    }

    fn comes_down_its_lane(
        &self,
        warning: &Warned,
        lane: &Lane,
        around: &mut AroundHer<'_>,
    ) -> Comes {
        let (row, her) = (&warning.row, around.her.place);
        let Some(place) = lane.place_for(row, her, around) else {
            return Comes::NotYet;
        };
        let clear = self.ways.among_all();
        let by_road = ByRoad { row, clear, around };
        let path = by_road.leg(place, her, lane.going, warning.her, &mut Asked::default());
        if path.is_empty() || !clear.to_send(&path, row, &*around.on.plans) {
            return Comes::Never;
        }
        let far = path[0].distance_to(her);
        let asked = Spawn {
            goes_on_by: GoesOnBy::TheDaysRule,
            ..warned_to_come(row, path, &*around.on.ground)
        };
        let id = around.events.spawn(&mut around.on, &asked);
        let text = format!(
            "{} comes down the road at her from ahead of her, {far:.0}px up it, at {}, its warning over",
            row.id(),
            her_tile(around),
        );
        around.trace.note("ahead", text);
        Comes::Came(vec![id])
    }
}

impl SendsToHer for Director {
    fn draw_what_comes_near(&mut self, around: &mut AroundHer<'_>) {
        let drawn = self.units.step(around);
        self.owe_those_for_her_walk(&drawn, around);
    }

    fn site_what_is_on_her_way(&mut self, delta: f64, around: &mut AroundHer<'_>) {
        let siting = self.lays_places.then_some(&mut self.siting);
        self.on_her_way.step(delta, siting, around);
        self.burning.step(delta, around);
    }

    fn place_what_is_owed(&mut self, delta: f64, around: &mut AroundHer<'_>) {
        self.send_the_owed_dog(delta, around);
        if let Some((row, sited)) = self.due(delta, around) {
            self.send(&row, sited, around);
        }
    }

    fn watch_what_sets_off(&mut self, around: &mut AroundHer<'_>) {
        self.set_off.step(around);
    }

    fn let_the_officers_out(&mut self, around: &mut AroundHer<'_>) {
        if let Some(spec) = &self.spec {
            men_out::step(spec, around);
        }
    }

    fn watch_the_encounters(&mut self, delta: f64, around: &mut AroundHer<'_>) {
        self.encounters.watch(delta, around);
    }

    fn caught_by(&mut self, event: EventId, around: &mut AroundHer<'_>) {
        self.encounters.caught_by(event, around);
    }

    fn begin_day(&mut self, spec: &DaySpec, around: &mut AroundHer<'_>) {
        *self = Self {
            spec: Some(spec.clone()),
            queue: std::mem::take(&mut self.queue),
            encounters: std::mem::take(&mut self.encounters),
            ways: ClearWays::of_the_day(&*around.on.plans),
            on_her_way: OnHerWay::of_the_day(&*around.on.plans),
            burning: BurningFront::of_the_day(&*around.on.plans),
            ..Self::default()
        };
        self.encounters
            .count_under(u32::try_from(spec.day_number()).unwrap_or(0));
        // A section of the escape stands on the run's last day, and nothing of the day's own is laid on it.
        let is_a_day = spec.section_kind() == Section::None;
        let (day, stream, heat) = if is_a_day {
            let heat = around.run.resistance().progress();
            (spec.day_number(), "ahead", heat)
        } else {
            (around.run.header().day(), OF_A_WALK_HANDED_OVER, 0)
        };
        if is_a_day {
            if let Some(row) = self.burning.prepare(around) {
                self.lays_places = true;
                self.siting.prepare(&row, around);
            }
            for row in self.on_her_way.rows(&*around.on.plans) {
                self.lays_places = true;
                self.siting.prepare(&row, around);
            }
            self.prepare_for_what_a_unit_may_hand_her(day, heat, around);
        }
        let start = DayStart {
            day,
            heat,
            sends: spec.director_sends(),
            wait_share: spec.handout_wait_share(),
            has_a_way_with_lessons: around.first_days_route.is_some(),
            plans: &*around.on.plans,
        };
        let random = around.run.day_rng(day, stream);
        self.queue.start_day(start, random, around.rows);
    }

    fn end_day(&mut self) -> Vec<Told> {
        self.encounters.end_day()
    }

    fn what_the_route_will_send(&self, around: &AroundHer<'_>) -> Vec<EventPlan> {
        self.lesson
            .what_will_be_sent(&self.queue, around)
            .into_iter()
            .collect()
    }

    fn owed(&self) -> u32 {
        u32::try_from(self.queue.owed() + self.waits_for_room.len()).unwrap_or(u32::MAX)
    }

    fn ask(&mut self, ask: SendAsk, around: &mut AroundHer<'_>) -> Sent {
        match ask {
            SendAsk::OweTheReturn => {
                let before = self.queue.owed();
                let heat = around.run.resistance().progress();
                self.queue.owe_the_return(heat, around.rows);
                if self.queue.owed() > before {
                    Sent::Owed
                } else {
                    Sent::Nothing
                }
            }
            SendAsk::APursuer => match &self.spec {
                Some(spec) => self.pursuer.ask_for_one(spec, around),
                None => Sent::Nothing,
            },
            SendAsk::AMast(tiles) => self.put_up_a_mast(&tiles, around),
            SendAsk::TheGroundRound(at, reach) => self
                .draw_round(at, reach, around)
                .map_or(Sent::Nothing, Sent::Placed),
            SendAsk::AFewOfTheGroundRound(at, reach, few) => {
                match units_ahead::draw_a_few_round(at, reach, few, around) {
                    Some(drawn) => {
                        self.owe_those_for_her_walk(&drawn, around);
                        Sent::Placed(drawn)
                    }
                    None => Sent::Nothing,
                }
            }
            SendAsk::OnHerRoute {
                rows,
                size,
                just_ahead,
            } => self.rig_her_route(&rows, size, just_ahead, around),
            SendAsk::OnHerWay(id) => {
                self.owe_on_her_way(id, around);
                Sent::Owed
            }
            SendAsk::InASection(section, plan) => self.take_a_section(section, *plan, around),
            SendAsk::WhatSheNeverMet(at) => self.light_what_she_never_met(at, around),
            SendAsk::ARouteFrom(bag) => {
                let Some(spec) = &self.spec else {
                    return Sent::Nothing;
                };
                // A scene's walk is handed over whole, as the escape's is, and has that walk's row of draws.
                let day = around.run.header().day();
                let start = DayStart {
                    day,
                    heat: 0,
                    sends: spec.director_sends(),
                    wait_share: spec.handout_wait_share(),
                    has_a_way_with_lessons: false,
                    plans: &*around.on.plans,
                };
                let random = around.run.day_rng(day, OF_A_WALK_HANDED_OVER);
                self.queue.start_day(start, random, around.rows);
                let heat = around.run.resistance().progress();
                self.queue.start_a_scenes_route(&bag, heat, around.rows);
                if self.queue.owed() > 0 {
                    Sent::Owed
                } else {
                    Sent::Nothing
                }
            }
            SendAsk::Force(row, every) => {
                self.queue.force(&row, every);
                Sent::Owed
            }
        }
    }
}

impl MayGoOn for Director {
    fn may_take(
        &self,
        on: WhatStands<'_>,
        rule: GoesOnBy,
        row: &Rc<EventDef>,
        leg: &[Vec2],
    ) -> bool {
        self.ways.among_all().may_take(on, rule, row, leg)
    }
}

impl OwnsWarnings for Director {
    fn comes(&mut self, warning: &Warned, _id: WarningId, around: &mut AroundHer<'_>) -> Comes {
        match &warning.way {
            ComesBy::HerLine { direction } => self.comes_down_her_line(warning, *direction, around),
            ComesBy::HerHeading { direction } => {
                comes_down_her_heading(warning, *direction, around)
            }
            ComesBy::ItsLane {
                lane,
                going,
                low,
                high,
            } => {
                let lane = Lane {
                    at: *lane,
                    going: *going,
                    low: *low,
                    high: *high,
                };
                self.comes_down_its_lane(warning, &lane, around)
            }
            ComesBy::OutOfSight { start, bearing } => {
                self.pursuer.comes(warning, *start, *bearing, around)
            }
            ComesBy::SetsOff(plan) => self.set_off.comes(*plan, around),
            // Neither is one it puts up.
            ComesBy::ToAStop(_) | ComesBy::ItsOwners(_) => Comes::Never,
        }
    }

    fn search_again(&mut self, owed: Owed, around: &mut AroundHer<'_>) {
        self.pursuer.search_again(owed, around);
    }

    fn was_withdrawn(&mut self, warning: &Warned, _id: WarningId, around: &mut AroundHer<'_>) {
        match &warning.way {
            ComesBy::HerHeading { .. } => self.owe_the_dog(warning.row.clone()),
            ComesBy::SetsOff(plan) => self.set_off.is_free_again(*plan),
            ComesBy::OutOfSight { .. } => self.pursuer.was_withdrawn(warning, around),
            ComesBy::HerLine { .. }
            | ComesBy::ItsLane { .. }
            | ComesBy::ToAStop(_)
            | ComesBy::ItsOwners(_) => {}
        }
    }
}

fn warn_of(
    row: &Rc<EventDef>,
    way: ComesBy,
    place: Vec2,
    along: Option<Vec2>,
    is_the_pelican: bool,
    around: &mut AroundHer<'_>,
) {
    let row = row.as_warned();
    around.warnings.put_up(Warned {
        logged_name: picture_names::named_for_the_log(row.id(), is_the_pelican),
        row,
        is_the_pelican,
        by: WarnedBy::Sender,
        way,
        place,
        her: around.her.place,
        along,
    });
}

/// Whether it comes as the pelican is drawn as its badge goes up, since the badge's own lines in the log name it.
fn warn_down_her_line(row: &Rc<EventDef>, her: Vec2, direction: Vec2, around: &mut AroundHer<'_>) {
    let is_the_pelican = around.events.rolls_a_pelican(&mut around.on, row);
    if let Some(place) = down_her_line::down_her_line(row, her, direction, around) {
        let way = ComesBy::HerLine { direction };
        warn_of(row, way, place, Some(direction), is_the_pelican, around);
    }
}

fn warn_in_its_lane(row: &Rc<EventDef>, her: Vec2, path: &[Vec2], around: &mut AroundHer<'_>) {
    let [first, second, ..] = path[..] else {
        return;
    };
    let going = (second - first).normalized();
    if going == Vec2::ZERO {
        return;
    }
    let (low, high) = down_her_line::lane_ends(&*around.on.ground, going);
    let lane = Lane {
        at: first,
        going,
        low,
        high,
    };
    if let Some(place) = lane.place_for(row, her, around) {
        let way = ComesBy::ItsLane {
            lane: first,
            going,
            low,
            high,
        };
        warn_of(row, way, place, None, false, around);
    }
}

/// Across her path, in view as it crouches; a patrol of the road goes on through the city from there.
fn send_across(row: &Rc<EventDef>, sited: Sited, around: &mut AroundHer<'_>) {
    let from = sited.crosses_at.unwrap_or(sited.path[0]);
    let asked = sent_down(row, sited.path, around);
    let id = around.events.spawn(&mut around.on, &asked);
    if sited.holds_longer > 0.0 {
        let word = EventWord::HoldStill(sited.holds_longer);
        around
            .events
            .tell(&mut around.on, Some(around.her), id, word);
    }
    let text = format!(
        "{} {} {:.0}px in front of her at {}",
        row.id(),
        if sited.crosses_at.is_some() {
            "crosses"
        } else {
            "comes at her from"
        },
        from.distance_to(around.her.place),
        her_tile(around),
    );
    around.trace.note("ahead", text);
}

fn comes_down_her_heading(warning: &Warned, direction: Vec2, around: &mut AroundHer<'_>) -> Comes {
    let Some(place) = further(warning, direction, around) else {
        return Comes::NotYet;
    };
    let asked = warned_to_come(&warning.row, vec![place], &*around.on.ground);
    let id = around.events.spawn(&mut around.on, &asked);
    note_it_came(warning.row.id(), place, around);
    Comes::Came(vec![id])
}

/// Where one that keeps its line would come from now.
fn further(warning: &Warned, direction: Vec2, around: &AroundHer<'_>) -> Option<Vec2> {
    let (chosen, stood) = (warning.place, warning.her);
    let her = around.her.place;
    let view = around.view;
    down_her_line::further_along_the_line(&warning.row, chosen, stood, her, direction, view, around)
}

fn sent_down(row: &Rc<EventDef>, path: Vec<Vec2>, around: &AroundHer<'_>) -> Spawn {
    let at = path[0];
    let facing = facts::unplanned_heading(&*around.on.ground, row, at);
    Spawn {
        route: path,
        goes_on_by: if row.is_sent_ahead() {
            GoesOnBy::TheDaysRule
        } else {
            GoesOnBy::ItsRouteAlone
        },
        ..Spawn::at(row, at, facing)
    }
}

fn note_it_came(name: &str, place: Vec2, around: &mut AroundHer<'_>) {
    let text = format!(
        "{name} comes at her from {:.0}px in front of her at {}, its warning over",
        place.distance_to(around.her.place),
        her_tile(around),
    );
    around.trace.note("ahead", text);
}

fn her_tile(around: &AroundHer<'_>) -> String {
    run_trace::tile(around.on.ground.world_to_tile(around.her.place))
}
