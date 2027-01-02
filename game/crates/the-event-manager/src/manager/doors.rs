//! The checkpoints as she meets them: who takes her in, holds her and lets her out, and the guard who comes after her when
//! she walks through under a raised boom. Replaces `src/events/simulation/checkpoint_controller.gd`.

use super::around::AroundTheEvents;
use super::living::Living;
use base::floats::{maxf, signf};
use base::run_trace::tile;
use base::words::fixed;
use base::{Vec2, tuning};
use facts::EventId;
use ports::{
    EventNow, EventPhase, EventWord, EventsAtHand, GuardNow, HerOrder, InView, LiveEvents, Spawn,
    Told, WarningClock,
};
use rows::{EventDef, event_boxes::raised_hand_rect};
use std::rc::Rc;

/// How far past touching a hut she is put down as it lets her out, in px.
const RELEASE_MARGIN: f64 = 8.0;

/// A door she walked through under a warning, and what of it is told once the warning is over.
#[derive(Clone, Copy, Debug)]
struct Crossed {
    at: Vec2,
    axis: Vec2,
}

/// The warning that runs since she walked through a door.
#[derive(Clone, Copy, Debug)]
struct Crossing {
    door: EventId,
    hut: EventId,
    /// Which side of the door she came out on.
    side: f64,
    runs_for: f64,
}

/// The doors of a day, as she goes through them.
pub struct Doors {
    warns_for: f64,
    guard: Rc<EventDef>,
    /// Who holds her or held her last, and from which side she went in.
    entered: Vec<(EventId, f64)>,
    last_seen_at: Option<Vec2>,
    last_put_down: u32,
    guard_after_her: Option<EventId>,
    crossing: Option<Crossing>,
    clock: WarningClock,
    /// Further doors she walked through while the warning runs.
    held: Vec<Crossed>,
}

fn stands(now: &EventNow) -> bool {
    now.phase < EventPhase::Leaving
}

impl Living {
    /// The hut or talker that would begin to hold her at `at`: the nearest in whose reach she is, none while one holds her.
    pub(super) fn hold_that_would_begin(&self, at: Vec2) -> Option<EventId> {
        if self.door_parts().any(|(_, guard)| guard.is_chatting) {
            return None;
        }
        let mut nearest = None;
        let mut range = f64::INFINITY;
        for (now, guard) in self.door_parts() {
            if !guard.detains_her || !stands(now) || (!guard.detains_again && guard.has_chatted) {
                continue;
            }
            let far = now.place.distance_to(at);
            if far > guard.detain_distance
                || far >= range
                || self.latches.get(&now.id).is_some_and(|latch| latch.holds())
                || (guard.detains_again && self.is_on_a_booms_road(now, at))
            {
                continue;
            }
            nearest = Some(now.id);
            range = far;
        }
        nearest
    }

    /// Whether `at` is on the road under the boom of `door`'s own line: she walks there under the boom and not into a hut.
    fn is_on_a_booms_road(&self, door: &EventNow, at: Vec2) -> bool {
        self.door_parts()
            .filter(|(_, guard)| guard.is_a_boom)
            .any(|(boom, _)| {
                let axis = boom.facing;
                let offset = at - boom.place;
                (door.place - boom.place).dot(axis).abs() <= 1.0
                    && (offset - axis * offset.dot(axis)).length() <= boom.reach.solid
            })
    }
}

impl Doors {
    pub fn new(warns_for: f64, guard: Rc<EventDef>) -> Self {
        Self {
            warns_for,
            guard,
            entered: Vec::new(),
            last_seen_at: None,
            last_put_down: 0,
            guard_after_her: None,
            crossing: None,
            clock: WarningClock::default(),
            held: Vec::new(),
        }
    }

    pub fn clear(&mut self) {
        self.entered.clear();
        self.last_seen_at = None;
        self.guard_after_her = None;
        self.call_off();
    }

    fn call_off(&mut self) {
        self.crossing = None;
        self.clock.stop();
        self.held.clear();
    }

    /// The hands at the doors go up or down, the lines are watched for her walking through, and then holds end and begin.
    pub fn step(&mut self, delta: f64, living: &mut Living, around: &mut AroundTheEvents<'_>) {
        self.raise_the_hands(living, around);
        self.watch_the_lines(delta, living, around);
        self.let_her_out(living, around);
        let place = around.her.place;
        for (_, latch) in living.latches.iter_mut() {
            latch.update(place);
        }
        let spent: Vec<EventId> = living
            .latches
            .iter()
            .filter(|(id, latch)| !latch.holds() || living.live.get(**id).is_none())
            .map(|(id, _)| *id)
            .collect();
        for id in spent {
            living.latches.erase(&id);
        }
        self.begin_a_hold(living, around);
    }

    fn is_guard_after_her(&self, living: &Living) -> bool {
        self.guard_after_her
            .and_then(|id| living.now(id))
            .is_some_and(stands)
    }

    /// The hut that warns her has its guard's hand up, every other one's is down.
    fn raise_the_hands(&self, living: &mut Living, around: &mut AroundTheEvents<'_>) {
        let warns = self.crossing.map(|crossing| crossing.hut);
        // By line of the list, which a hand going up or down does not change.
        for line in 0..LiveEvents::ids(living).len() {
            let hut = LiveEvents::ids(living)[line];
            let guard = living.now(hut).and_then(|now| now.guard);
            let Some(is_warning) = guard.and_then(|g| g.detains_again.then_some(g.is_warning))
            else {
                continue;
            };
            let raise = warns == Some(hut);
            if raise && !is_warning {
                around.told.push(Told::PursuitWarned(self.guard.id()));
            }
            let her = around.her.clone();
            living.tell(
                &mut around.on(),
                Some(&her),
                hut,
                EventWord::RaiseTheGuardsHand(raise),
            );
        }
    }

    fn watch_the_lines(
        &mut self,
        delta: f64,
        living: &mut Living,
        around: &mut AroundTheEvents<'_>,
    ) {
        let here = around.her.place;
        let was_put_down = around.her.times_put_down != self.last_put_down;
        self.last_put_down = around.her.times_put_down;
        let Some(was) = self.last_seen_at.replace(here).filter(|_| !was_put_down) else {
            return;
        };
        let was_called_off = self.run_the_warning(here, delta, living, around);
        let crossed = living
            .door_parts()
            .filter(|(_, guard)| guard.detains_again || guard.is_a_boom)
            .find(|(now, _)| crosses(now, was, here))
            .map(|(now, guard)| (now.clone(), guard));
        let Some((door, guard)) = crossed else {
            return;
        };
        let boom = match (guard.is_a_boom, guard.is_raised) {
            (false, _) => "",
            (true, true) => ", the boom up",
            (true, false) => ", the boom down",
        };
        around.trace.note(
            "checkpoint",
            format!(
                "{} at {} walked through, heading {} — not inspected{boom}",
                door.row.id(),
                tile(around.ground.grid().tile_at(door.place)),
                heading_name(here - was),
            ),
        );
        if was_called_off {
            return;
        }
        let through = Crossed {
            at: door.place,
            axis: door.facing,
        };
        if self.crossing.is_some() {
            // Back through a door that is held takes it off again.
            let widest = widest_street(&*around.ground);
            let is_that = |held: &Crossed| {
                held.axis.dot(through.axis).abs() >= 0.99
                    && (through.at - held.at).dot(through.axis).abs() <= 1.0
                    && through.at.distance_to(held.at) <= widest
            };
            match self.held.iter().position(is_that) {
                Some(line) => {
                    self.held.remove(line);
                }
                None => self.held.push(through),
            }
            return;
        }
        if !self.start_the_warning(&door, here, living, around) {
            tell_crossed(through, around.told);
        }
    }

    fn start_the_warning(
        &mut self,
        door: &EventNow,
        here: Vec2,
        living: &Living,
        around: &mut AroundTheEvents<'_>,
    ) -> bool {
        if self.is_guard_after_her(living) {
            return false;
        }
        let Some(hut) = hut_that_warns(door, here, living, around.view, &*around.ground) else {
            return false;
        };
        self.crossing = Some(Crossing {
            door: door.id,
            hut: hut.id,
            side: signf((here - door.place).dot(door.facing)),
            runs_for: 0.0,
        });
        self.clock.start(0.0, self.warns_for);
        around.trace.note(
            "checkpoint",
            format!(
                "{} at {} warns her: back across within {}s or a guard comes",
                hut.row.id(),
                tile(around.ground.grid().tile_at(hut.place)),
                fixed(self.warns_for, 1),
            ),
        );
        true
    }

    /// The warning goes on, and answers whether it was called off in this step. Once it is over the guard comes.
    fn run_the_warning(
        &mut self,
        here: Vec2,
        delta: f64,
        living: &mut Living,
        around: &mut AroundTheEvents<'_>,
    ) -> bool {
        let Some(mut crossing) = self.crossing else {
            return false;
        };
        let (Some(door), Some(hut)) = (living.now(crossing.door), living.now(crossing.hut)) else {
            self.call_off();
            return false;
        };
        let why = if living.door_holding_her_at(here).is_some() {
            Some("she is held at a door")
        } else if signf((here - door.place).dot(door.facing)) != crossing.side {
            Some("she went back")
        } else {
            None
        };
        if let Some(why) = why {
            let after = fixed(crossing.runs_for, 1);
            around.trace.note(
                "checkpoint",
                format!("the crossing's warning is called off after {after}s: {why}"),
            );
            self.call_off();
            return true;
        }
        crossing.runs_for += delta;
        self.crossing = Some(crossing);
        if !self.clock.has_run(crossing.runs_for) {
            return false;
        }
        let through = Crossed {
            at: door.place,
            axis: door.facing,
        };
        // He steps out on her side of the hut.
        let side = if (here - hut.place).dot(through.axis) < 0.0 {
            -1.0
        } else {
            1.0
        };
        let steps_out_at = hut.place + through.axis * side * hut.reach.solid;
        if !self.is_guard_after_her(living) {
            let her = around.her.clone();
            let mut on = around.on();
            living.tell(&mut on, Some(&her), crossing.hut, EventWord::OpenTheDoor);
            let facing = facts::unplanned_heading(&*on.ground, &self.guard, steps_out_at);
            let guard = Spawn::at(&self.guard, steps_out_at, facing);
            let guard = living.spawn(&mut on, &guard);
            // His way back once he has given up: the way he came, in at the door he came out by.
            let out_of_the_hut = EventWord::GotOutOf {
                vehicle: crossing.hut,
                at: steps_out_at,
            };
            living.tell(&mut on, Some(&her), guard, out_of_the_hut);
            self.guard_after_her = Some(guard);
        }
        tell_crossed(through, around.told);
        for held in &self.held {
            tell_crossed(*held, around.told);
        }
        self.call_off();
        false
    }

    /// Each hold that is over puts her down on the far side of its hut, **at once**: the latches, the next hold and what ends
    /// the day read her there.
    fn let_her_out(&mut self, living: &mut Living, around: &mut AroundTheEvents<'_>) {
        let is_over = |(now, guard): &(&EventNow, GuardNow)| {
            guard.detains_again
                && !guard.is_chatting
                && self.entered.iter().any(|(id, _)| *id == now.id)
        };
        let over: Vec<(EventNow, GuardNow)> = living
            .door_parts()
            .filter(is_over)
            .map(|(now, guard)| (now.clone(), guard))
            .collect();
        for (hut, guard) in over {
            let line = self.entered.iter().position(|(id, _)| *id == hut.id);
            let (_, side) = self.entered.remove(line.expect("it was among them"));
            let axis = hut.facing;
            let clear = hut.reach.solid + tuning::PLAYER_BODY_RADIUS + RELEASE_MARGIN;
            let offset = around.her.place - hut.place;
            let along = offset.dot(axis);
            let released_along = -side * maxf(along.abs(), clear);
            let across = offset - axis * along;
            let at = hut.place + axis * released_along + across;
            let held_at_a_door = around.her.is_held_at_a_door;
            *around.her = around.lets_her_out.carry_out(&[
                HerOrder::TeleportTo(at),
                HerOrder::ShowAfterInspection,
                HerOrder::ReleaseCameraFocus,
            ]);
            around.her.is_held_at_a_door = held_at_a_door;
            around.told.push(Told::LetOutOfTheHold);
            latch_what_she_stands_in(living, at);
            around.told.push(Told::DoorCrossed {
                at: hut.place,
                way: axis,
                inspected: true,
            });
            around.trace.note(
                "checkpoint",
                format!(
                    "{} at {}, {}s, released on the {} side",
                    hut.row.id(),
                    tile(around.ground.grid().tile_at(hut.place)),
                    fixed(guard.detains_for, 1),
                    compass_of(axis, released_along),
                ),
            );
        }
    }

    fn begin_a_hold(&mut self, living: &mut Living, around: &mut AroundTheEvents<'_>) {
        let place = around.her.place;
        let Some(id) = living.hold_that_would_begin(place) else {
            return;
        };
        let her = around.her.clone();
        living.tell(&mut around.on(), Some(&her), id, EventWord::StartTheChat);
        let now = living.now(id).expect("it holds her").clone();
        let guard = now.guard.expect("who holds her has a guard's part");
        if guard.detains_again {
            // Out of sight, and the camera on the door, in the step the hold starts.
            around.orders.push(HerOrder::HideForInspection);
            around.orders.push(HerOrder::FocusCameraOn(now.place));
            if self.is_guard_after_her(living)
                && let Some(after_her) = self.guard_after_her
            {
                living.tell(
                    &mut around.on(),
                    Some(&her),
                    after_her,
                    EventWord::GiveUpTheChase,
                );
            }
            let side = if (place - now.place).dot(now.facing) < 0.0 {
                -1.0
            } else {
                1.0
            };
            self.entered.retain(|(held, _)| *held != id);
            self.entered.push((id, side));
        }
        around.orders.push(HerOrder::Detain(guard.detains_for));
        around.told.push(Told::PlayerDetained(now.row.id()));
        let (awake, meter) = if her.baby_is_awake {
            ("awake", format!("+{}", fixed(tuning::CHAT_EXCITEMENT, 0)))
        } else {
            ("asleep", "+0 (asleep)".to_string())
        };
        around.trace.note(
            "chat",
            format!(
                "{} at {}, {}s, baby {awake}, meter {meter}",
                now.row.id(),
                tile(around.ground.grid().tile_at(now.place)),
                fixed(guard.detains_for, 1),
            ),
        );
    }
}

/// Every hut in whose reach she was put down holds her again only once she has left it.
fn latch_what_she_stands_in(living: &mut Living, at: Vec2) {
    let reached: Vec<(EventId, Vec2, f64)> = living
        .door_parts()
        .filter(|(now, guard)| {
            guard.detains_again && stands(now) && now.place.distance_to(at) <= guard.detain_distance
        })
        .map(|(now, guard)| (now.id, now.place, guard.detain_distance))
        .collect();
    for (id, place, reach) in reached {
        let mut latch = ports::ReleaseLatch::default();
        latch.arm(place, reach);
        living.latches.insert(id, latch);
    }
}

fn tell_crossed(door: Crossed, told: &mut Vec<Told>) {
    told.push(Told::DoorCrossed {
        at: door.at,
        way: door.axis,
        inspected: false,
    });
}

fn widest_street(ground: &dyn ports::HoldsGround) -> f64 {
    ground
        .lattice()
        .map_or(0.0, base::StreetLattice::widest_street_px)
}

/// The hut of the door's own line whose guard warns her: the farthest whose raised hand she would see whole, else the
/// nearest; the farthest of all where no picture was taken yet.
fn hut_that_warns(
    door: &EventNow,
    here: Vec2,
    living: &Living,
    view: &dyn InView,
    ground: &dyn ports::HoldsGround,
) -> Option<EventNow> {
    let axis = door.facing;
    let widest = widest_street(ground);
    let (mut nearest, mut farthest, mut seen) = (None, None, None);
    let (mut nearest_at, mut farthest_at, mut seen_at) = (f64::INFINITY, -1.0, -1.0);
    for (now, guard) in living.door_parts() {
        if !guard.detains_again
            || !stands(now)
            || now.facing.dot(axis).abs() < 0.99
            || (now.place - door.place).dot(axis).abs() > 1.0
            || now.place.distance_to(door.place) > widest
        {
            continue;
        }
        let far = now.place.distance_to(here);
        if far > farthest_at {
            farthest_at = far;
            farthest = Some(now);
        }
        if far < nearest_at {
            nearest_at = far;
            nearest = Some(now);
        }
        if far > seen_at && view.sees_all(raised_hand_rect(guard.feet)) {
            seen_at = far;
            seen = Some(now);
        }
    }
    let otherwise = if view.picture().has_area() {
        nearest
    } else {
        farthest
    };
    seen.or(otherwise).cloned()
}

/// Whether the way from `was` to `here` goes over the door's line within its own width.
fn crosses(door: &EventNow, was: Vec2, here: Vec2) -> bool {
    let axis = door.facing;
    let before = (was - door.place).dot(axis);
    let after = (here - door.place).dot(axis);
    if (before < 0.0) == (after < 0.0) {
        return false;
    }
    let offset = was.lerp(here, before / (before - after)) - door.place;
    (offset - axis * offset.dot(axis)).length() <= door.reach.solid
}

fn compass_of(axis: Vec2, along: f64) -> &'static str {
    let is_across = axis.x().abs() > axis.y().abs();
    match (is_across, along > 0.0) {
        (true, true) => "east",
        (true, false) => "west",
        (false, true) => "south",
        (false, false) => "north",
    }
}

fn heading_name(heading: Vec2) -> &'static str {
    if heading.x().abs() > heading.y().abs() {
        compass_of(Vec2::new(1.0, 0.0), heading.x())
    } else {
        compass_of(Vec2::new(0.0, 1.0), heading.y())
    }
}
