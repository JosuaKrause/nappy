//! She walks into somebody: he is moved apart from her as a walker of the crowd is, steps aside of his way and comes back.
//!
//! Replaces `src/events/simulation/behaviours/event_bump.gd`.

use super::turn::moved_by;
use base::crowd_numbers::{
    BUMP_DURATION, BUMP_INNER_RADIUS, BUMP_INTENSITY, BUMP_OUTER_RADIUS, BUMP_PLAYER_SHARE,
    BUMP_RADIUS, STEER_SPEED,
};
use base::floats::maxf;
use base::{Vec2, field, tuning};
use facts::{Mover, WorldMap};
use ports::{
    Ability, AbilityKind, AroundAnEvent, Aside, EventCore, EventState, Told, bump_direction,
    bump_overlap, mover_for, place_back, startle_left,
};
use rows::{EventDef, look_boxes};

/// Where he is beside his way, and whether she touches one of them. None of it is saved: nobody leaves the world while she
/// could see where he stands.
#[derive(Clone, Debug)]
pub(super) struct Bump {
    /// He walks a route and stands beside it; one without walks on from where he was moved.
    is_on_a_route: bool,
    /// Where the others of the row go behind him: back is negative, and to the side.
    followers: Vec<Vec2>,
    aside: Vec2,
    stays_aside_for: f64,
    /// The place of his way he walks back to.
    back_to: Option<Vec2>,
    /// He is moved no more until she is clear of him: he stands as far aside as he goes, or had to come back.
    stands_his_ground: bool,
    touched: bool,
    /// His age when he was last startled, and where from his place the one she walked into stood.
    startled_when: f64,
    startled_at: Vec2,
}

impl Bump {
    pub fn of(row: &EventDef) -> Self {
        Self {
            is_on_a_route: row.moves() && !row.pursues(),
            followers: look_boxes::followers(row.look().picture(), row.look().trails_behind()),
            aside: Vec2::ZERO,
            stays_aside_for: 0.0,
            back_to: None,
            stands_his_ground: false,
            touched: false,
            startled_when: f64::NEG_INFINITY,
            startled_at: Vec2::ZERO,
        }
    }

    fn come_nearer_his_way(&mut self, delta: f64) {
        if self.stays_aside_for == 0.0 {
            self.aside = self.aside.move_toward(Vec2::ZERO, STEER_SPEED * delta);
        }
    }

    /// Where he stands when his way has come to `on_his_way`; `None` where he cannot stand there, and then he goes back.
    fn beside(
        &mut self,
        on_his_way: Vec2,
        delta: f64,
        core: &dyn EventState,
        around: &AroundAnEvent<'_>,
    ) -> Option<Vec2> {
        self.come_nearer_his_way(delta);
        let at = on_his_way + self.aside;
        let (world, mover) = (world_of(around), mover_for(core.row()));
        if self.aside == Vec2::ZERO
            || (may_stand_beside(around, mover, on_his_way, at, road_at(world, on_his_way))
                && around.ways.move_to(world, core.place(), at, mover) == at)
        {
            return Some(at);
        }
        self.goes_back_to(on_his_way);
        None
    }

    fn goes_back_to(&mut self, on_his_way: Vec2) -> bool {
        if self.aside == Vec2::ZERO {
            return false;
        }
        self.back_to = Some(on_his_way);
        self.stands_his_ground = true;
        true
    }

    /// One step of the walk back to his way, which waits for him.
    fn steps_back(
        &mut self,
        delta: f64,
        core: &mut dyn EventCore,
        around: &AroundAnEvent<'_>,
    ) -> Option<Vec2> {
        let back_to = self.back_to?;
        let here = core.place();
        let toward = here.move_toward(back_to, STEER_SPEED * delta);
        let reached = around
            .ways
            .move_to(world_of(around), here, toward, mover_for(core.row()));
        if reached == here {
            // He is on it, or something put down since stands between, and his route says what then.
            self.aside = Vec2::ZERO;
            self.back_to = None;
            return None;
        }
        core.arrive_at(reached);
        self.aside = reached - back_to;
        Some(reached)
    }

    /// Moves him, no farther off his way than he may go and only where he may stand.
    fn step_out(&mut self, by: Vec2, core: &mut dyn EventCore, around: &AroundAnEvent<'_>) {
        let (world, mover) = (world_of(around), mover_for(core.row()));
        let here = core.place();
        let his_way = here - self.aside;
        let moved = moved_by(here, by, around.ways.step(world, here, by, mover));
        let aside = (self.aside + moved).limit_length(tuning::BUMP_STEP_ASIDE);
        let road = road_at(world, his_way).min(road_at(world, here));
        if may_stand_beside(around, mover, his_way, his_way + aside, road) {
            self.aside = aside;
            core.arrive_at(his_way + aside);
            self.stands_his_ground = aside.length() > tuning::BUMP_STEP_ASIDE - 0.01;
        }
    }

    /// Where the one of them nearest `her` stands, from his place.
    fn nearest_to(&self, her: Vec2, core: &dyn EventState) -> Vec2 {
        let here = core.place();
        let back = |px: f64| match core.trail() {
            [] => here - core.heading() * maxf(px, 0.0),
            trail => place_back(trail, px),
        };
        let mut nearest = Vec2::ZERO;
        for slot in &self.followers {
            let behind = back(-slot.x());
            let way = (back(maxf(-slot.x() - 1.0, 0.0)) - back(-slot.x() + 1.0)).normalized();
            let at = behind + way.orthogonal() * slot.y() - here;
            if (here + at).distance_squared_to(her) < (here + nearest).distance_squared_to(her) {
                nearest = at;
            }
        }
        nearest
    }
}

/// The ground he stands on, as it is now.
fn world_of<'a>(around: &'a AroundAnEvent<'_>) -> &'a dyn WorldMap {
    &*around.on.ground
}

/// Whether he may stand at `at` beside this place of his way: the ground between is open to him, so he can walk back over
/// it, and none of it is more of a road than `road`, since the cars would stop for him there.
fn may_stand_beside(
    around: &AroundAnEvent<'_>,
    mover: Mover,
    his_way: Vec2,
    at: Vec2,
    road: u8,
) -> bool {
    let world = world_of(around);
    around.ways.move_to(world, his_way, at, mover) == at
        && [0.25, 0.5, 0.75, 1.0]
            .into_iter()
            .all(|part| road_at(world, his_way.lerp(at, part)) <= road)
}

/// How much of a road the ground is: 0 for none, 1 for a crossing, 2 for the carriageway.
fn road_at(world: &dyn WorldMap, at: Vec2) -> u8 {
    let tile = world.grid().tile_at(at);
    if world.is_crossing(tile) {
        1
    } else if world.is_street(tile) && world.is_carriageway(tile) {
        2
    } else {
        0
    }
}

impl Ability for Bump {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Bump
    }
    fn step(&mut self, _core: &mut dyn EventCore, _around: &mut AroundAnEvent<'_>, delta: f64) {
        self.stays_aside_for = maxf(0.0, self.stays_aside_for - delta);
        if !self.is_on_a_route {
            self.come_nearer_his_way(delta);
        }
    }
    fn step_leaving(
        &mut self,
        _core: &mut dyn EventCore,
        _around: &mut AroundAnEvent<'_>,
        delta: f64,
    ) {
        self.stays_aside_for = maxf(0.0, self.stays_aside_for - delta);
        self.come_nearer_his_way(delta);
    }
    fn step_aside(
        &mut self,
        aside: Aside,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
    ) -> Option<Vec2> {
        match aside {
            Aside::Beside { on_its_way, delta } => self.beside(on_its_way, delta, &*core, around),
            Aside::GoesBackTo(place) => self.goes_back_to(place).then_some(place),
            Aside::StepsBack { delta } => self.steps_back(delta, core, around),
        }
    }
    fn meet_her(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
    ) -> Option<Vec2> {
        let her = around.her?.place;
        let nearest = self.nearest_to(her, &*core);
        let away = core.place() + nearest - her;
        let overlap = bump_overlap(away.length(), self.touched, BUMP_RADIUS);
        if overlap == 0.0 {
            self.touched = false;
            self.stands_his_ground = self.back_to.is_some();
            return Some(Vec2::ZERO);
        }
        let out = bump_direction(away, core.heading());
        // Only the first steps aside: the ones behind stand where he stood.
        if nearest == Vec2::ZERO && !self.stands_his_ground {
            self.step_out(out * overlap * (1.0 - BUMP_PLAYER_SHARE), core, around);
        }
        self.stays_aside_for = tuning::BUMP_STEP_ASIDE_TIME;
        if !self.touched {
            self.touched = true;
            self.startled_when = core.age();
            self.startled_at = nearest;
            around.on.told.push(Told::CrowdBumped(her, None));
        }
        Some(-out * overlap)
    }
    /// The crowd's own jolt.
    fn adds_at(&self, core: &dyn EventState, at: Vec2) -> f64 {
        let left = startle_left(
            BUMP_DURATION - (core.age() - self.startled_when),
            BUMP_DURATION,
        );
        if left == 0.0 {
            return 0.0;
        }
        let from = core.place() + self.startled_at;
        field::falloff(
            at.distance_to(from),
            BUMP_INTENSITY * left,
            BUMP_INNER_RADIUS,
            BUMP_OUTER_RADIUS,
        )
    }
}

#[cfg(test)]
mod tests;
