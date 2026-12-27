//! The core of an event with the abilities beside it, as one of them is lent it.
//!
//! Replaces `EventInstance.Figure` and what `src/events/simulation/event_instance.gd` asks its behaviors.

use super::core::Core;
use super::noise;
use base::{Cell, GroundShape, Vec2, VehicleFootprint};
use facts::{EventId, MoveId, WorldMap};
use ports::{
    Ability, AbilityAsk, AbilityKind, AroundAnEvent, Aside, Begin, EventCore, EventPhase,
    EventState, GroundAndPlans, HerNow, Told, VehicleDoor, mover_for,
};
use rows::pursuit_spec::Start;
use rows::{EventDef, event_boxes};
use std::ops::{Deref, DerefMut};
use std::rc::Rc;

/// An ability, `None` while it has its turn.
pub(super) type Slot = Option<Box<dyn Ability>>;

/// How long one whose way to her is shut stands facing her before it turns away, in seconds.
const FACES_HER_SHUT_OFF: f64 = 1.2;

/// Between two men who get out by one side of a car, in px.
const OFFICER_SPACING: f64 = 28.0;

/// The core and the other abilities, to read or to change, and where she is for this turn.
pub(super) struct Turn<'h, C, S> {
    core: C,
    slots: S,
    her: Option<&'h HerNow>,
}

impl<'h, C, S> Turn<'h, C, S> {
    pub fn new(core: C, slots: S, her: Option<&'h HerNow>) -> Self {
        Self { core, slots, her }
    }
}

/// What one who wanted to go `by` from `from` was moved by, when he came to `to`. **It is not the way between the two
/// places**, whose sum was rounded: where a whole part of the step was taken, that part is it.
pub(super) fn moved_by(from: Vec2, by: Vec2, to: Vec2) -> Vec2 {
    let wanted = from + by;
    let part = |to: f32, wanted: f32, by: f32, from: f32| if to == wanted { by } else { to - from };
    Vec2 {
        x: part(to.x, wanted.x, by.x, from.x),
        y: part(to.y, wanted.y, by.y, from.y),
    }
}

/// One that may change what it is lent.
pub(super) type Changing<'a> = Turn<'a, &'a mut Core, &'a mut [Slot]>;

impl<C: Deref<Target = Core>, S: Deref<Target = [Slot]>> Turn<'_, C, S> {
    pub fn core(&self) -> &Core {
        &self.core
    }
    pub fn abilities(&self) -> impl Iterator<Item = &dyn Ability> {
        self.slots.iter().filter_map(|slot| slot.as_deref())
    }
    pub fn has(&self, kind: AbilityKind) -> bool {
        self.abilities().any(|ability| ability.kind() == kind)
    }
    /// How fast it goes away, 0 for one that cannot.
    pub fn leaves_at(&self) -> f64 {
        self.abilities()
            .find_map(|ability| ability.leaves_at())
            .unwrap_or(0.0)
    }
}

impl<C: DerefMut<Target = Core>, S: DerefMut<Target = [Slot]>> Turn<'_, C, S> {
    pub fn core_mut(&mut self) -> &mut Core {
        &mut self.core
    }
    /// Gives each ability its turn, in the list's order.
    pub fn each(&mut self, mut turn: impl FnMut(&mut dyn Ability, &mut dyn EventCore)) {
        self.first(|ability, core| {
            turn(ability, core);
            None::<()>
        });
    }
    /// The same until one answers.
    pub fn first<T>(
        &mut self,
        mut turn: impl FnMut(&mut dyn Ability, &mut dyn EventCore) -> Option<T>,
    ) -> Option<T> {
        for at in 0..self.slots.len() {
            let Some(mut ability) = self.slots[at].take() else {
                continue;
            };
            let mut lent = Turn {
                core: &mut *self.core,
                slots: &mut *self.slots,
                her: self.her,
            };
            let answer = turn(&mut *ability, &mut lent);
            self.slots[at] = Some(ability);
            if answer.is_some() {
                return answer;
            }
        }
        None
    }
}

impl<C: Deref<Target = Core>, S: Deref<Target = [Slot]>> EventState for Turn<'_, C, S> {
    fn id(&self) -> EventId {
        self.core.now.id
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
        self.core.travelled
    }
    fn phase(&self) -> EventPhase {
        self.core.phase
    }
    fn is_waiting(&self) -> bool {
        self.core.is_waiting()
    }
    fn is_telegraphing(&self) -> bool {
        self.core.is_telegraphing()
    }
    fn is_telegraphing_still(&self) -> bool {
        self.core.row.holds_still() && self.core.is_telegraphing()
    }
    fn notice_has_run(&self) -> bool {
        self.core.notice_has_run
    }
    fn is_past_its_warning(&self) -> bool {
        self.core.is_past_its_warning()
    }
    fn warns_by_radius(&self) -> bool {
        self.core.warns_by_radius()
    }
    fn notice_is_a_warning(&self) -> bool {
        self.core.notice_is_a_warning()
    }
    fn is_standing_for_its_notice(&self) -> bool {
        self.core.is_standing_for_its_notice()
    }
    fn charge_radius(&self) -> f64 {
        self.core.charge_radius()
    }
    fn field_reaches(&self, at: Vec2) -> bool {
        noise::reaches(self, at)
    }
    fn her(&self) -> Option<&HerNow> {
        self.her
    }
    fn age(&self) -> f64 {
        self.core.age
    }
    fn notice_time(&self) -> f64 {
        self.core.notice_time()
    }
    fn chase_age(&self) -> f64 {
        self.core.chase_age()
    }
    fn walks(&self) -> &[Vec2] {
        &self.core.path
    }
    fn has_parked(&self) -> bool {
        self.core.phase == EventPhase::Parked
    }
    fn axis(&self) -> Vec2 {
        self.core.axis()
    }
    fn ground(&self) -> Option<GroundShape> {
        self.core.ground()
    }
    fn own_tiles(&self) -> &[Cell] {
        &self.core.own_tiles
    }
    fn body_place(&self) -> Vec2 {
        self.core.body_place()
    }
    fn runs_up(&self) -> bool {
        self.core.stance.lies_vertically()
    }
    fn stride(&self) -> f64 {
        self.core.stride
    }
    fn its_move(&self) -> MoveId {
        self.core.its_move
    }
    fn would_stand_in_her_view(&self, around: &AroundAnEvent<'_>) -> bool {
        if !around.view.picture().has_area() {
            return true;
        }
        if self.has(AbilityKind::Investigation) {
            let drawn = self.core.drawn();
            return self.core.man.is_some()
                && (!drawn.has_area() || around.view.sees_all(drawn))
                && self
                    .places_of_its_men(self.core.row.lets_out())
                    .iter()
                    .flatten()
                    .all(|feet| around.view.sees_all(event_boxes::raised_hand_rect(*feet)));
        }
        if !self.core.row.pursues() || !self.core.warns_by_radius() {
            return true;
        }
        around.view.sees_all(self.warning_rect())
    }
    fn share_in_her_view(&self, around: &AroundAnEvent<'_>) -> f64 {
        if around.view.picture().has_area() {
            around.view.share_seen(self.core.drawn())
        } else {
            0.0
        }
    }
    fn would_let_its_men_out_clear_of_her(&self, _around: &AroundAnEvent<'_>) -> bool {
        let (Some(man), Some(her)) = (&self.core.man, self.her) else {
            return true;
        };
        let gap = man.gets_out_no_nearer_than();
        self.places_of_its_men(self.core.row.lets_out())
            .iter()
            .flatten()
            .all(|feet| feet.distance_to(her.place) >= gap)
    }
    fn has_someone_to_take(&self, around: &AroundAnEvent<'_>) -> bool {
        let take = self
            .core
            .man
            .as_ref()
            .filter(|man| man.is_after_a_passer_by());
        let Some(take) = take.and_then(|man| man.pursuit()?.take()) else {
            return true;
        };
        // There are walkers on a city's streets alone.
        let Some(city) = around.on.ground.city() else {
            return false;
        };
        let (reach, inside) = (take.stops_within(), around.view.picture());
        self.places_of_its_men(self.core.row.lets_out())
            .iter()
            .filter_map(|places| places.first())
            .any(|door| {
                around
                    .passers_by
                    .walker_near(city, *door, reach, inside)
                    .is_some()
            })
    }
    fn says(&self, ask: AbilityAsk) -> bool {
        self.abilities().any(|ability| ability.says(ask))
    }
    fn tiles_under_the_band(&self) -> Vec<Cell> {
        let mut bands = self
            .abilities()
            .map(|ability| ability.tiles_under_the_band());
        bands.find(|tiles| !tiles.is_empty()).unwrap_or_default()
    }
    fn trail(&self) -> &[Vec2] {
        let mut trails = self.abilities().map(|ability| ability.trail());
        trails.find(|trail| !trail.is_empty()).unwrap_or_default()
    }
}

impl<C: Deref<Target = Core>, S: Deref<Target = [Slot]>> Turn<'_, C, S> {
    /// For each of `count` men, the places he may get out at, in the order they are tried. One that stands on its own
    /// ground has a door and three more sides; one that drives has the door of each side, her side first, and its own
    /// place, which is taken where none is open.
    pub fn places_of_its_men(&self, count: i64) -> Vec<Vec<Vec2>> {
        let core = self.core();
        let Some(man) = &core.man else {
            return Vec::new();
        };
        let reach = man.ground_shape().map_or(0.0, |shape| shape.reach());
        let door = VehicleDoor::of(core.row.look().picture(), core.heading);
        (0..count)
            .map(|man| {
                let aside = (man as f64 - (count - 1) as f64 * 0.5) * OFFICER_SPACING;
                match door {
                    Some(door) if core.row.body().stands_on_its_ground() => self
                        .places_round_its_body(
                            &door,
                            door.stands_at(reach, man, count),
                            reach,
                            aside,
                        ),
                    _ => self.places_at_its_sides(
                        door.map(|door| door.stands_at(reach, man, count)),
                        reach,
                        aside,
                    ),
                }
            })
            .collect()
    }

    fn places_round_its_body(
        &self,
        door: &VehicleDoor,
        before_the_door: Vec2,
        reach: f64,
        aside: f64,
    ) -> Vec<Vec2> {
        let heading = self.core.heading;
        let her_side = self.side_she_is_on();
        let clear = reach + VehicleDoor::CLEAR + door.stands_proud();
        let outside = |way: Vec2| self.outside_its_body(way, clear);
        if heading.y().abs() > heading.x().abs() {
            vec![
                outside(-heading) + her_side * before_the_door.y(),
                outside(her_side) + heading * aside,
                outside(-her_side) + heading * aside,
                outside(heading) + her_side * aside,
            ]
        } else {
            vec![
                outside(her_side) + heading * before_the_door.x(),
                outside(-her_side) + heading * before_the_door.x(),
                outside(-heading) + her_side * aside,
                outside(heading) + her_side * aside,
            ]
        }
    }
    fn outside_its_body(&self, way: Vec2, clear: f64) -> Vec2 {
        let (here, ground) = (self.core.place, self.core.solid_box());
        let to_the_edge = if way.x() + way.y() > 0.0 {
            ground.end() - here
        } else {
            here - ground.position
        };
        here + way * (way.x().abs() * to_the_edge.x() + way.y().abs() * to_the_edge.y() + clear)
    }

    fn places_at_its_sides(
        &self,
        before_the_door: Option<Vec2>,
        reach: f64,
        aside: f64,
    ) -> Vec<Vec2> {
        let core = self.core();
        let ground = core.row.vehicle_ground();
        // The picture shortens a car that drives up the screen, and its door with it.
        let along = match (&ground, before_the_door) {
            (Some(ground), Some(before)) if core.row.drives_at_its_real_size() => {
                before.x() * ground.half_extents(core.heading).x() * 2.0
                    / ground.on_the_ground().x()
            }
            _ => aside,
        };
        let half = match ground {
            Some(ground) => ground.half_extents(core.heading).y(),
            None => core
                .row
                .ground_shape()
                .map_or(0.0, |shape| shape.rounding_radius()),
        };
        let out = self.side_she_is_on() * (half + reach + VehicleDoor::CLEAR);
        let forward = core.heading * along;
        vec![
            core.place + out + forward,
            core.place - out + forward,
            core.place,
        ]
    }
    /// Its left where she is on neither side.
    fn side_she_is_on(&self) -> Vec2 {
        let across = self.core.heading.orthogonal();
        let is_on_the_other = self
            .her
            .is_some_and(|her| (her.place - self.core.place).dot(across) < 0.0);
        if is_on_the_other { -across } else { across }
    }

    /// The ground his warning's picture fills: for a roadblock's guard at the post on her side.
    fn warning_rect(&self) -> base::Rect {
        if self.has(AbilityKind::BarrierPost) {
            let her = self
                .her
                .map_or(Vec2::new(f64::INFINITY, f64::INFINITY), |her| her.place);
            return event_boxes::warning_guard_rect(
                self.core.stance.lies_vertically(),
                self.core.body_place(),
                her,
            );
        }
        let size = event_boxes::warning_picture_size(self.core.row.look());
        base::Rect::at(self.core.place - Vec2::new(size.x() * 0.5, size.y()), size)
    }
}

impl<C: DerefMut<Target = Core>, S: DerefMut<Target = [Slot]>> EventCore for Turn<'_, C, S> {
    fn arrive_at(&mut self, at: Vec2) {
        self.core.place = at;
    }
    fn cover(&mut self, px: f64) {
        self.core.travelled += px;
    }
    fn step_by(&mut self, by: Vec2, around: &AroundAnEvent<'_>) -> f64 {
        let world: &dyn WorldMap = &*around.on.ground;
        let to = around
            .ways
            .step(world, self.core.place, by, mover_for(&self.core.row));
        let moved = moved_by(self.core.place, by, to).length();
        self.core.place = to;
        self.core.travelled += moved;
        moved
    }
    fn turn_to(&mut self, heading: Vec2) {
        self.core.heading = heading;
    }
    fn walk_on(&mut self, points: Vec<Vec2>) {
        self.core.path.extend(points.into_iter().skip(1));
    }
    fn walk_anew(&mut self, points: Vec<Vec2>) {
        self.core.path = points;
        self.core.travelled = 0.0;
    }
    fn take_back_its_step(&mut self, heading: Vec2, travelled: f64, stride: f64) {
        self.core.heading = heading;
        self.core.travelled = travelled;
        self.core.stride = stride;
        self.core.covered_last = 0.0;
    }
    fn go_inside(&mut self, at: Vec2) {
        self.core.is_inside = true;
        self.core.place = at;
    }
    fn come_out(&mut self, at: Vec2) {
        self.core.is_inside = false;
        self.core.place = at;
        self.appear_where_it_stands();
    }
    fn appear_where_it_stands(&mut self) {
        self.core.seen.place_before = self.core.place;
    }
    /// Nothing is kept of it, nor of the next but one: the pieces of a body are laid out by its heading whenever they are
    /// asked for.
    fn turn_its_body_to(&mut self, _axis: Vec2) {}
    fn pin_its_body(&mut self, at: Option<Vec2>) {
        self.core.body_pinned_at = at;
    }
    fn lay_its_body_on(&mut self, _ground: &VehicleFootprint, _heading: Vec2) {}
    fn be_only_its_barrier(&mut self) {
        self.core.go_to(EventPhase::BarrierAlone);
        self.core.notice.stop();
    }
    fn go_to(&mut self, phase: EventPhase) {
        self.core.go_to(phase);
    }
    fn hold_the_notice(&mut self) {
        let step = self.core.last_step;
        self.core.notice.hold(step);
    }
    fn wait_for_her_again(&mut self) {
        self.core.notice.stop();
        self.core.go_to(EventPhase::Waiting);
    }
    fn notice_her(&mut self) {
        self.core.notice_her();
        let is_over = self
            .abilities()
            .find_map(|ability| ability.is_its_warning_over());
        self.core.settle_the_notice(is_over);
    }
    fn warning_went_up(&mut self, on: &mut GroundAndPlans<'_>) {
        if self.core.counts_a_charge() && !self.core.row.starts_by(Start::ChargesAtOnce) {
            let name = self.core.charger_name();
            self.core.charge.warn(name, on.told);
        }
    }
    fn charge_began(&mut self, on: &mut GroundAndPlans<'_>) {
        if self.core.counts_a_charge() {
            let name = self.core.charger_name();
            self.core.charge.begin(name, on.told);
        }
    }
    fn charge_is_over(&mut self) {
        self.core.charge.count_as_over();
    }
    /// What leaves something behind stops where that belongs, and what has no way to go is simply over.
    fn be_done(&mut self, may_park: bool, on: &mut GroundAndPlans<'_>) {
        if self.core.phase >= EventPhase::Parked {
            return;
        }
        let how = Told::PursuitEnded {
            row: self.core.charger_name(),
            shaken_off: self.core.gave_up,
        };
        self.core.end_the_charge(how, on.told);
        if self.core.row.parks_where_it_arrives() && may_park {
            self.core.go_to(EventPhase::Parked);
            // Its stride goes by the ground it covered, so that ends here with the whole of its way.
            let mut length = 0.0;
            for leg in self.core.path.windows(2) {
                length += leg[1].distance_to(leg[0]);
            }
            self.core.travelled = length;
        } else if self.leaves_at() <= 0.0 || !self.core.row.leaves_behind().is_empty() {
            self.core.go_to(EventPhase::Gone);
        } else {
            self.core.go_to(EventPhase::Leaving);
            let leaving = Begin::Leaving {
                way: Vec::new(),
                speed: None,
                keep_off: base::CellRect::default(),
            };
            self.begin(leaving, on);
        }
    }
    fn end_its_route(&mut self, on: &mut GroundAndPlans<'_>) {
        if self.core.row.drives() {
            self.core.ends_its_route = true;
        } else {
            self.be_done(true, on);
        }
    }
    fn give_up(&mut self, on: &mut GroundAndPlans<'_>) {
        self.core.gave_up = true;
        self.be_done(true, on);
    }
    fn is_shut_off(&mut self, on: &mut GroundAndPlans<'_>) {
        self.be_done(true, on);
        if self.core.is_leaving() {
            self.begin(Begin::FacingHerFirst(FACES_HER_SHUT_OFF), on);
        }
    }
    fn stopped_her(&mut self, on: &mut GroundAndPlans<'_>) {
        self.core.go_to(EventPhase::Stopped);
        let how = Told::PursuitCaught(self.core.charger_name());
        self.core.end_the_charge(how, on.told);
    }
    fn begin(&mut self, what: Begin, on: &mut GroundAndPlans<'_>) -> bool {
        let her = self.her;
        let mut began = false;
        self.first(|ability, core| {
            began |= ability.begin(&what, core, her, on);
            (began && !what.is_for_all()).then_some(())
        });
        began
    }
    fn step_aside(&mut self, aside: Aside, around: &mut AroundAnEvent<'_>) -> Option<Vec2> {
        self.first(|ability, core| {
            (ability.kind() == AbilityKind::Bump).then(|| ability.step_aside(aside, core, around))
        })
        .unwrap_or(match aside {
            Aside::Beside { on_its_way, .. } => Some(on_its_way),
            Aside::GoesBackTo(_) | Aside::StepsBack { .. } => None,
        })
    }
    fn walk_back(&mut self, around: &mut AroundAnEvent<'_>, px: f64) -> bool {
        self.first(|ability, core| {
            (ability.kind() == AbilityKind::Officer).then(|| ability.walk_back(core, around, px))
        })
        .unwrap_or(false)
    }
}

#[cfg(test)]
mod tests;
