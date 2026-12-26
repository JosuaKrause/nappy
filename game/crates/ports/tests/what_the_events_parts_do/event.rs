//! EventInstance: a core and its abilities, one lent the core while it runs.
use base::*;
use facts::*;
use ports::*;
use rows::EventDef;
use std::rc::Rc;

pub struct Core {
    id: EventId,
    row: Rc<EventDef>,
    place: Vec2,
    heading: Vec2,
    phase: EventPhase,
    walks: Vec<Vec2>,
    tiles: Vec<Cell>,
    axis: Vec2,
    asked: Vec<Begin>,
}
pub struct Event {
    core: Core,
    abilities: Vec<Option<Box<dyn Ability>>>,
    now: EventNow,
    seen: EventSeen,
    its_move: MoveId,
}

/// The core with the abilities that are not running now.
struct Within<'a> {
    core: &'a mut Core,
    others: &'a mut [Option<Box<dyn Ability>>],
    her: Option<&'a HerNow>,
}
impl EventState for Within<'_> {
    fn id(&self) -> EventId {
        self.core.id
    }
    fn row(&self) -> &Rc<EventDef> {
        &self.core.row
    }
    fn place(&self) -> Vec2 {
        self.core.place
    }
    fn heading(&self) -> Vec2 {
        self.core.heading
    }
    fn travelled(&self) -> f64 {
        0.0
    }
    fn phase(&self) -> EventPhase {
        self.core.phase
    }
    fn age(&self) -> f64 {
        0.0
    }
    fn notice_time(&self) -> f64 {
        0.0
    }
    fn chase_age(&self) -> f64 {
        0.0
    }
    fn walks(&self) -> &[Vec2] {
        &self.core.walks
    }
    fn has_parked(&self) -> bool {
        false
    }
    fn axis(&self) -> Vec2 {
        self.core.axis
    }
    fn ground(&self) -> Option<GroundShape> {
        None
    }
    fn own_tiles(&self) -> &[Cell] {
        &self.core.tiles
    }
    fn is_waiting(&self) -> bool {
        self.core.phase == EventPhase::Waiting
    }
    fn is_telegraphing(&self) -> bool {
        self.core.phase == EventPhase::Telegraphing
    }
    fn is_telegraphing_still(&self) -> bool {
        false
    }
    fn notice_has_run(&self) -> bool {
        false
    }
    fn is_past_its_warning(&self) -> bool {
        false
    }
    fn warns_by_radius(&self) -> bool {
        false
    }
    fn notice_is_a_warning(&self) -> bool {
        false
    }
    fn is_standing_for_its_notice(&self) -> bool {
        false
    }
    fn charge_radius(&self) -> f64 {
        0.0
    }
    fn field_reaches(&self, _: Vec2) -> bool {
        false
    }
    fn her(&self) -> Option<&HerNow> {
        self.her
    }
    fn body_place(&self) -> Vec2 {
        self.core.place
    }
    fn runs_up(&self) -> bool {
        false
    }
    fn stride(&self) -> f64 {
        0.0
    }
    fn its_move(&self) -> MoveId {
        MoveId(0)
    }
    fn would_stand_in_her_view(&self, _: &AroundAnEvent<'_>) -> bool {
        false
    }
    fn share_in_her_view(&self, _: &AroundAnEvent<'_>) -> f64 {
        0.0
    }
    fn would_let_its_men_out_clear_of_her(&self, _: &AroundAnEvent<'_>) -> bool {
        false
    }
    fn has_someone_to_take(&self, _: &AroundAnEvent<'_>) -> bool {
        false
    }
    fn trail(&self) -> &[Vec2] {
        self.others
            .iter()
            .flatten()
            .map(|a| a.trail())
            .find(|t| !t.is_empty())
            .unwrap_or(&[])
    }
    fn says(&self, ask: AbilityAsk) -> bool {
        self.others.iter().flatten().any(|a| a.says(ask))
    }
    fn tiles_under_the_band(&self) -> Vec<Cell> {
        self.others
            .iter()
            .flatten()
            .flat_map(|a| a.tiles_under_the_band())
            .collect()
    }
}
impl EventCore for Within<'_> {
    fn arrive_at(&mut self, at: Vec2) {
        self.core.place = at
    }
    fn step_by(&mut self, by: Vec2, around: &AroundAnEvent<'_>) -> f64 {
        let to = around.ways.step(
            &*around.on.ground,
            self.core.place,
            by,
            mover_for(&self.core.row),
        );
        let came = self.core.place.distance_to(to);
        self.core.place = to;
        came
    }
    fn turn_to(&mut self, heading: Vec2) {
        self.core.heading = heading
    }
    fn walk_on(&mut self, points: Vec<Vec2>) {
        self.core.walks.extend(points.into_iter().skip(1))
    }
    fn walk_anew(&mut self, points: Vec<Vec2>) {
        self.core.walks = points
    }
    fn cover(&mut self, _: f64) {}
    fn take_back_its_step(&mut self, _: Vec2, _: f64, _: f64) {}
    fn go_inside(&mut self, _: Vec2) {}
    fn come_out(&mut self, _: Vec2) {}
    fn appear_where_it_stands(&mut self) {}
    fn lay_its_body_on(&mut self, _: &VehicleFootprint, _: Vec2) {}
    fn notice_her(&mut self) {
        self.core.phase = EventPhase::Telegraphing
    }
    fn warning_went_up(&mut self, on: &mut GroundAndPlans<'_>) {
        on.told.push(Told::PursuitWarned(self.core.row.id()))
    }
    fn charge_began(&mut self, on: &mut GroundAndPlans<'_>) {
        on.told.push(Told::PursuitBegan(self.core.row.id()))
    }
    fn charge_is_over(&mut self) {}
    fn be_done(&mut self, may_park: bool, on: &mut GroundAndPlans<'_>) {
        if self.core.phase > EventPhase::Stopped {
            return;
        }
        if may_park && self.core.row.parks_where_it_arrives() {
            self.core.phase = EventPhase::Parked;
            return;
        }
        if self
            .others
            .iter()
            .flatten()
            .find_map(|a| a.leaves_at())
            .unwrap_or(0.0)
            <= 0.0
        {
            self.core.phase = EventPhase::Gone;
            return;
        }
        self.core.phase = EventPhase::Leaving;
        self.begin(
            Begin::Leaving {
                way: Vec::new(),
                speed: None,
                keep_off: CellRect::default(),
            },
            on,
        );
    }
    fn end_its_route(&mut self, on: &mut GroundAndPlans<'_>) {
        self.be_done(true, on)
    }
    fn give_up(&mut self, on: &mut GroundAndPlans<'_>) {
        on.told.push(Told::PursuitEnded {
            row: self.core.row.id(),
            shaken_off: true,
        });
        self.be_done(true, on)
    }
    fn is_shut_off(&mut self, on: &mut GroundAndPlans<'_>) {
        self.be_done(true, on);
        if self.core.phase == EventPhase::Leaving {
            self.begin(Begin::FacingHerFirst(1.2), on);
        }
    }
    fn stopped_her(&mut self, on: &mut GroundAndPlans<'_>) {
        self.core.phase = EventPhase::Stopped;
        on.told.push(Told::PursuitCaught(self.core.row.id()))
    }
    fn walk_back(&mut self, around: &mut AroundAnEvent<'_>, px: f64) -> bool {
        for at in 0..self.others.len() {
            let Some(mut other) = self.others[at].take() else {
                continue;
            };
            let did = other.walk_back(
                &mut Within {
                    core: self.core,
                    others: self.others,
                    her: self.her,
                },
                around,
                px,
            );
            self.others[at] = Some(other);
            if did {
                return true;
            }
        }
        false
    }
    fn turn_its_body_to(&mut self, axis: Vec2) {
        self.core.axis = axis
    }
    fn pin_its_body(&mut self, _: Option<Vec2>) {}
    fn be_only_its_barrier(&mut self) {}
    fn go_to(&mut self, phase: EventPhase) {
        self.core.phase = phase
    }
    fn hold_the_notice(&mut self) {}
    fn wait_for_her_again(&mut self) {}
    fn begin(&mut self, what: Begin, on: &mut GroundAndPlans<'_>) -> bool {
        // "It begins at once": the one asked needs her and what the event is written on; the one that asks holds both.
        let mut began = false;
        for at in 0..self.others.len() {
            let Some(mut other) = self.others[at].take() else {
                continue;
            };
            self.core.asked.push(what.clone());
            let her = self.her;
            let did = other.begin(
                &what,
                &mut Within {
                    core: self.core,
                    others: self.others,
                    her,
                },
                her,
                on,
            );
            self.others[at] = Some(other);
            began |= did;
            if did && !what.is_for_all() {
                return true;
            }
        }
        began
    }
    fn step_aside(&mut self, aside: Aside, around: &mut AroundAnEvent<'_>) -> Option<Vec2> {
        for at in 0..self.others.len() {
            let Some(mut other) = self.others[at].take() else {
                continue;
            };
            let did = other.step_aside(
                aside,
                &mut Within {
                    core: self.core,
                    others: self.others,
                    her: self.her,
                },
                around,
            );
            self.others[at] = Some(other);
            if did.is_some() {
                return did;
            }
        }
        None
    }
}
/// The core with all its abilities, for what changes nothing.
struct AsItIs<'a> {
    core: &'a Core,
    abilities: &'a [Option<Box<dyn Ability>>],
    her: Option<&'a HerNow>,
}
impl EventState for AsItIs<'_> {
    fn id(&self) -> EventId {
        self.core.id
    }
    fn row(&self) -> &Rc<EventDef> {
        &self.core.row
    }
    fn place(&self) -> Vec2 {
        self.core.place
    }
    fn heading(&self) -> Vec2 {
        self.core.heading
    }
    fn travelled(&self) -> f64 {
        0.0
    }
    fn phase(&self) -> EventPhase {
        self.core.phase
    }
    fn age(&self) -> f64 {
        0.0
    }
    fn notice_time(&self) -> f64 {
        0.0
    }
    fn chase_age(&self) -> f64 {
        0.0
    }
    fn walks(&self) -> &[Vec2] {
        &self.core.walks
    }
    fn has_parked(&self) -> bool {
        false
    }
    fn axis(&self) -> Vec2 {
        self.core.axis
    }
    fn ground(&self) -> Option<GroundShape> {
        None
    }
    fn own_tiles(&self) -> &[Cell] {
        &self.core.tiles
    }
    fn is_waiting(&self) -> bool {
        self.core.phase == EventPhase::Waiting
    }
    fn is_telegraphing(&self) -> bool {
        self.core.phase == EventPhase::Telegraphing
    }
    fn is_telegraphing_still(&self) -> bool {
        false
    }
    fn notice_has_run(&self) -> bool {
        false
    }
    fn is_past_its_warning(&self) -> bool {
        false
    }
    fn warns_by_radius(&self) -> bool {
        false
    }
    fn notice_is_a_warning(&self) -> bool {
        false
    }
    fn is_standing_for_its_notice(&self) -> bool {
        false
    }
    fn charge_radius(&self) -> f64 {
        0.0
    }
    fn field_reaches(&self, _: Vec2) -> bool {
        false
    }
    fn her(&self) -> Option<&HerNow> {
        self.her
    }
    fn body_place(&self) -> Vec2 {
        self.core.place
    }
    fn runs_up(&self) -> bool {
        false
    }
    fn stride(&self) -> f64 {
        0.0
    }
    fn its_move(&self) -> MoveId {
        MoveId(0)
    }
    fn would_stand_in_her_view(&self, _: &AroundAnEvent<'_>) -> bool {
        false
    }
    fn share_in_her_view(&self, _: &AroundAnEvent<'_>) -> f64 {
        0.0
    }
    fn would_let_its_men_out_clear_of_her(&self, _: &AroundAnEvent<'_>) -> bool {
        false
    }
    fn has_someone_to_take(&self, _: &AroundAnEvent<'_>) -> bool {
        false
    }
    fn trail(&self) -> &[Vec2] {
        self.abilities
            .iter()
            .flatten()
            .map(|a| a.trail())
            .find(|t| !t.is_empty())
            .unwrap_or(&[])
    }
    fn says(&self, ask: AbilityAsk) -> bool {
        self.abilities.iter().flatten().any(|a| a.says(ask))
    }
    fn tiles_under_the_band(&self) -> Vec<Cell> {
        self.abilities
            .iter()
            .flatten()
            .flat_map(|a| a.tiles_under_the_band())
            .collect()
    }
}
impl Event {
    fn as_it_is<'a>(&'a self, her: Option<&'a HerNow>) -> AsItIs<'a> {
        AsItIs {
            core: &self.core,
            abilities: &self.abilities,
            her,
        }
    }
    fn each(
        &mut self,
        her: Option<&HerNow>,
        mut run: impl FnMut(&mut dyn Ability, &mut dyn EventCore),
    ) {
        for at in 0..self.abilities.len() {
            let Some(mut one) = self.abilities[at].take() else {
                continue;
            };
            run(
                &mut *one,
                &mut Within {
                    core: &mut self.core,
                    others: &mut self.abilities,
                    her,
                },
            );
            self.abilities[at] = Some(one);
        }
    }
    pub fn step(&mut self, around: &mut AroundAnEvent<'_>, delta: f64) {
        if let Some(m) = around.on.moves.proposed.the_move_mut(self.its_move) {
            m.propose(self.core.place)
        }
        let her = around.her;
        self.each(her, |a, core| a.before_its_step(core, around, delta));
        self.each(her, |a, core| a.mind_the_notice(core, around, delta));
        self.each(her, |a, core| a.go_on_beside_it(core, around, delta));
        self.each(her, |a, core| {
            if a.is_stepped() {
                a.step(core, around, delta)
            }
        });
        let mut ends = false;
        self.each(her, |a, core| ends = a.check_its_step(core, around, ends));
        if let Some(m) = around.on.moves.proposed.the_move_mut(self.its_move) {
            m.step_to(self.core.place);
            self.core.place = m.commit()
        }
        // what others and the look read, of what the abilities keep
        self.each(her, |a, core| a.after_its_step(core, around));
        for a in self.abilities.iter().flatten() {
            a.shows(&mut self.now, &mut self.seen)
        }
    }
    pub fn hear(&mut self, word: &EventWord, her: Option<&HerNow>, on: &mut GroundAndPlans<'_>) {
        let what = match word {
            EventWord::GoInAt(door) => Begin::GoingIn(*door),
            EventWord::LetOut(man) => Begin::LettingOut(*man),
            EventWord::GotOutOf(car) => Begin::ComingOutOf(*car),
            EventWord::GoOnBy(rule) => Begin::GoingOnBy(*rule),
            EventWord::ForgetHerRun => Begin::ForgettingHerRun,
            _ => return,
        };
        let mut done = false;
        self.each(her, |a, core| {
            if !done || what.is_for_all() {
                done |= a.begin(&what, core, her, on)
            }
        });
    }
    pub fn ends_her_day_at(&self, world: &dyn WorldMap, her: &HerNow) -> bool {
        self.abilities
            .iter()
            .flatten()
            .find_map(|a| a.strikes(&self.as_it_is(Some(her)), world, her))
            .unwrap_or(false)
    }
    pub fn save(&self) -> EventSave {
        let mut kept = OrderedMap::new();
        for (name, state) in self
            .abilities
            .iter()
            .flatten()
            .filter_map(|a| a.save(&self.as_it_is(None)))
        {
            kept.insert(name.to_owned(), state);
        }
        EventSave::new(0.0, 0.0, f64::INFINITY, kept)
    }
    pub fn restore(&mut self, from: &EventSave, on: &mut GroundAndPlans<'_>) {
        self.each(None, |a, core| a.stand_on_its_route(core, on));
        self.each(None, |a, core| a.restore(&Json::Null, core, on));
    }
}
