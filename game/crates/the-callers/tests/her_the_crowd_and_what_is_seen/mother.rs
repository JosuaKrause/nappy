//! `stroller.gd`'s step, `baby.gd`'s, and the camera.
use base::{HerGround, Vec2, tuning};
use facts::WorldMap;
use ports::*;

struct Mother {
    now: HerNow,
    seen: HerSeen,
    shove: Vec2,
    detained: f64,
    led: Option<(Vec2, f64)>,
}
impl Mother {
    fn step(
        &mut self,
        delta: f64,
        keys: &HerKeys,
        world: &dyn WorldMap,
        slide: &dyn Slide,
        solid: &SolidNearHer,
    ) -> HerNow {
        self.seen.place_before = self.now.place;
        let travel = world.ground_rule().travel();
        let mut way = travel.heading_seen(keys.way);
        if self.detained > 0.0 {
            self.detained = (self.detained - delta).max(0.0);
            way = Vec2::default();
        }
        let slope = world.slope_dir_at(self.now.place);
        let _ = slope;
        let mut top = if keys.runs {
            tuning::RUN_SPEED
        } else {
            tuning::WALK_SPEED
        };
        if let Some((to, speed)) = self.led {
            way = to;
            top = speed;
        }
        self.now.steering = way;
        let (going, wanted) = (
            travel.of_seen(self.now.velocity),
            travel.of_seen(travel.step(way, top)),
        );
        self.now.velocity =
            travel.seen(going.move_toward(wanted, tuning::quickness(going, wanted) * delta));
        let before = self.now.place;
        // With the baby on her arm the stroller's circle is off, and the least angle to go along a wall is the
        // world's (15 degrees in the city, 5 in the building).
        let stroller =
            (!self.now.is_carrying).then_some(self.now.facing * tuning::PLAYER_BODY_RADIUS);
        let slid = slide.slide(
            before,
            stroller,
            self.now.velocity * delta,
            solid,
            world.goes_along_a_wall_from(),
        );
        let to = if self.led.is_some() {
            before + self.now.velocity * delta
        } else {
            slid.to
        };
        self.now.place = to;
        self.now.went = (to - before) / delta;
        if self.shove != Vec2::default() {
            self.now.place = slide
                .push(self.now.place, stroller, self.shove * delta, solid)
                .to;
            self.shove = self.shove.move_toward(Vec2::default(), 900.0 * delta);
        }
        self.now.ground = HerGround::new(self.now.place);
        // `_figure.cover()`: shares of a cycle, and what this step took of it.
        {
            self.seen.stride += 0.0;
            self.seen.covered_last_step = 0.0;
            self.seen.facing = self.now.facing;
        }
        self.now.clone()
    }
}
struct Baby {
    now: BabyNow,
}
impl Baby {
    fn step(
        &mut self,
        delta: f64,
        her: &HerNow,
        world: &dyn WorldMap,
        ground: &GroundForTheBaby,
        owners: &mut [&mut dyn ExcitementSources],
        told: &mut Vec<Told>,
    ) {
        let gives = {
            let read: Vec<&dyn ExcitementSources> = owners.iter().map(|o| &**o).collect();
            everything_at(&read, world, her.place)
        };
        let mut incoming: f64 = gives.iter().fold(0.0, |sum, (_, gives)| sum + gives);
        let running = 14.0 * her.run_excess;
        incoming += running;
        if ground.is_an_alley {
            incoming += 3.0;
        }
        for (source, gives) in &gives {
            for owner in owners.iter_mut() {
                if owner.sources().contains(source) {
                    owner.take_what_landed(*source, gives * self.now.sensitivity * delta, told);
                    break;
                }
            }
        }
        // `_world.decay_multiplier(place)`: calm, precinct, alley, main road, the package; lobby and basement in the building.
        let share = ground.quiets;
        self.now.decay_rate = tuning::EXCITEMENT_DECAY_WALKING * share;
        self.now.excitement = (self.now.excitement + (incoming - self.now.decay_rate) * delta)
            .clamp(0.0, tuning::METER_MAX);
        told.push(Told::BabyStateChanged(self.now.state));
    }
}
