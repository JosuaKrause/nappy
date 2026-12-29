//! What the crowd costs her baby, on drawn streets with the main road: the outcomes of `tests/crowd_rig.gd`'s floor
//! cases. The bodies, their sources and the day's placement are the crowd's own; the ground's decay is
//! `ports::GroundForTheBaby`, a value of a contract.

use super::*;
use base::tuning;
use ports::GroundForTheBaby;

const STEP: f64 = 1.0 / 60.0;
const MAIN: i64 = 5;
const SEED: i64 = 4242;

impl Street {
    /// The first day, its field round `at`.
    fn starts_a_day_at(&mut self, at: Vec2) {
        let day = crate::DayOfTheCrowd {
            day: 1,
            focus: Some(at),
            is_empty: false,
            is_city_view: false,
            walkers_uniformly: false,
            walkers_by: 1.0,
            cars_by: 1.0,
        };
        self.focus = Some(at);
        let mut draws = base::Random::new(base::hash::hash_text(&format!("crowd:{SEED}:1")));
        self.keeper
            .start_day(&mut around!(self), None, &day, &mut draws);
    }

    fn a_step_of_the_day(&mut self) {
        let (mut orders, mut told) = (Vec::new(), Vec::new());
        self.keeper
            .step(&mut around!(self), None, STEP, &mut orders, &mut told);
    }

    /// What the ground at `at` takes out of her excitement each second of walking.
    fn gives_back(&self, at: Vec2) -> f64 {
        let ground = GroundForTheBaby::of_the_city(self.city(), at, false);
        tuning::EXCITEMENT_DECAY_WALKING * ground.quiets
    }

    /// What the crowd gives at `at` on the mean of this many steps of traffic.
    fn floor_at(&mut self, at: Vec2, steps: u32) -> f64 {
        self.starts_a_day_at(at);
        let mut total = 0.0;
        for _ in 0..steps {
            self.a_step_of_the_day();
            total += self.all_given(at);
        }
        total / f64::from(steps)
    }

    /// The middle of the sidewalk of the up street with the least walkers, half way down the map.
    fn quietest_sidewalk(&self) -> Vec2 {
        let busy = |corridor| CrowdLanes::busyness_for(&self.map, true, corridor, false);
        let corridors = CrowdLanes::corridor_count(tuning::CITY_BLOCKS.x.into());
        let mut quietest = 0;
        for corridor in 1..corridors {
            if busy(corridor) < busy(quietest) {
                quietest = corridor;
            }
        }
        let up = self.map.lattice().up();
        let x = up.start_of(quietest) + up.curb_lanes()[0];
        let row = self.map.size_in_tiles().y / 2;
        self.map.grid().middle_of(Cell::new(x as i32, row))
    }

    /// The most that one of these walks over the main road costs her, what the ground takes back netted off: a walk
    /// from the far line of one sidewalk to the other, eight seconds of traffic between two.
    fn crossing_the_main_road_costs(&mut self, walks: u32) -> f64 {
        let up = self.map.lattice().up().clone();
        let lanes = up.sidewalk_lanes();
        let from = CrowdLanes::lane_center(&up, MAIN, 0);
        let to = CrowdLanes::lane_center(&up, MAIN, *lanes.last().expect("sidewalks"));
        let y = CrowdLanes::arterial_sidewalk(&self.map).y();
        let start = Vec2::new(from, y);
        self.starts_a_day_at(start);
        let mut worst = 0.0;
        for _ in 0..walks {
            for _ in 0..480 {
                self.a_step_of_the_day();
            }
            let mut walker = start;
            let mut paid = 0.0;
            while walker.x() < to {
                walker += Vec2::RIGHT * (tuning::WALK_SPEED * STEP);
                self.focus = Some(walker);
                self.a_step_of_the_day();
                paid += (self.all_given(walker) - self.gives_back(walker)) * STEP;
            }
            worst = base::floats::maxf(worst, paid);
            self.focus = Some(start);
        }
        worst
    }
}

/// The floor of the main road and of the quietest street over `steps`, and the dearest of `walks` over the main road.
fn floors(steps: u32, walks: u32) {
    let mut street = Street::on_a_main_road(MAIN);
    let arterial_at = CrowdLanes::arterial_sidewalk(&street.map);
    let quiet_at = street.quietest_sidewalk();
    let (arterial_back, quiet_back) = (street.gives_back(arterial_at), street.gives_back(quiet_at));
    let arterial = street.floor_at(arterial_at, steps);
    let quiet = Street::on_a_main_road(MAIN).floor_at(quiet_at, steps);
    let crossing = Street::on_a_main_road(MAIN).crossing_the_main_road_costs(walks);
    assert!(arterial > arterial_back, "{arterial} of {arterial_back}");
    assert!(
        crossing < tuning::METER_MAX / 2.0,
        "expensive, not fatal: {crossing}"
    );
    assert!(quiet < quiet_back * 0.5, "{quiet} of {quiet_back}");
    assert!(
        arterial > quiet * 2.0,
        "a different place: {arterial} and {quiet}"
    );
}

#[test]
fn a_busy_street_never_lets_the_meter_fall_and_a_quiet_one_does() {
    floors(600, 2);
}

#[test]
#[ignore = "the large set, asked for by `-- --ignored large`"]
fn large_a_busy_street_and_a_quiet_one_over_half_a_minute_and_eight_crossings() {
    floors(1800, 8);
}

/// The blocks laid as park, so that no house stands between a block's middle and the streets round it.
#[test]
fn the_middle_of_every_block_is_out_of_the_crowds_earshot() {
    let (bare, _) = bare_streets();
    let mut draft = Street::draft_of_the_streets();
    draft.lay_main_road(MAIN);
    for tile in CellRect::at(Cell::ZERO, bare.map_tiles()).cells() {
        let at = bare.offsets_at(tile);
        if at.x < 0 && at.y < 0 {
            draft.set_tile(tile, TileType::Park);
        }
    }
    let mut street = Street::on(bare, draft.finish());
    let lattice = street.map.lattice().clone();
    let middle = |block: i64| {
        let up = lattice.up();
        let across = lattice.across();
        Vec2::new(
            (up.middle_px(block) + up.middle_px(block + 1)) * 0.5,
            (across.middle_px(block) + across.middle_px(block + 1)) * 0.5,
        )
    };
    street.starts_a_day_at(middle(MAIN));
    for _ in 0..300 {
        street.a_step_of_the_day();
    }
    for block in 0..i64::from(tuning::CITY_BLOCKS.x) {
        let given = street.all_given(middle(block));
        assert_eq!(given, 0.0, "block {block}");
    }
}

/// What one walker gives at `off` px from him.
fn a_walker_gives(off: f64) -> f64 {
    let mut street = Street::new();
    let at = street.in_a_lane(false);
    let him = street.stands(false, at, Vec2::RIGHT, 60.0);
    street.gives(him, street.now(him).place + Vec2::new(0.0, off))
}

/// Somebody at her elbow costs less than walking gets back, so an empty sidewalk reads as recovery; the sidewalk's
/// width between them costs less than half of it; and walking into him costs more than walking gets back.
#[test]
fn a_close_pass_costs_and_a_wide_one_does_not() {
    let width = bare_streets().0.up().sidewalk_px();
    let near = a_walker_gives(0.0);
    assert!(
        near > 0.0 && near < tuning::EXCITEMENT_DECAY_WALKING,
        "{near}"
    );
    let wide = a_walker_gives(width);
    assert!(wide < near * 0.5, "{wide} of {near}");
    let mut street = Street::new();
    let from = street.in_a_lane(false);
    let him = street.stands(false, from, Vec2::RIGHT, 60.0);
    let here = from + Vec2::new(0.0, -9.0);
    let (_, told) = street.step_her(&HerNow::standing(here, Vec2::UP));
    assert_eq!(told.len(), 1, "walked into: {told:?}");
    let jolted = street.gives(him, street.now(him).place);
    assert!(jolted > tuning::EXCITEMENT_DECAY_WALKING, "{jolted}");
}

#[test]
fn a_bump_is_survivable_and_a_careless_walk_is_not() {
    let mut street = Street::new();
    let from = street.in_a_lane(false);
    let him = street.stands(false, from, Vec2::RIGHT, 60.0);
    street.focus = Some(from);
    let plain = street.gives(him, street.now(him).place);
    street.step_her(&HerNow::standing(from + Vec2::new(0.0, -9.0), Vec2::UP));
    let mut one = 0.0;
    for _ in 0..600 {
        one += (street.gives(him, street.now(him).place) - plain) * STEP;
        street.goes_on(1);
    }
    let calm = tuning::EXCITEMENT_CALM_THRESHOLD;
    assert!(one < calm, "one bump does not freeze the meter: {one}");
    assert!(one * 4.0 > calm, "four in a row do: {one}");
    assert!(
        one * 10.0 > tuning::METER_MAX,
        "a careless walk loses the day: {one}"
    );
}

/// Between two walkers in the two lanes of a sidewalk there is a line with no contact on it, wide enough to aim at: as
/// wide as her own body at the least, between where a contact with the one begins and where one with the other does.
#[test]
fn there_is_a_line_between_two_lanes_of_walkers() {
    let lattice = bare_streets().0;
    let street = lattice.across();
    let lanes = street.sidewalk_lanes();
    let line = |lane| CrowdLanes::walker_lane_center(street, 4, lane, lanes);
    let (near, far) = (line(lanes[0]), line(lanes[1]));
    let clear = (far - near).abs() - Keeper::BUMP_RADIUS * 2.0;
    assert!(clear >= tuning::PLAYER_BODY_RADIUS, "{clear}");
    // The midline, her own width of it, and half a px inside the distance a contact that has begun would last to: a
    // contact begins only nearer than `Keeper::BUMP_RADIUS`, which alone keeps these clear.
    let half_way = (near + far) * 0.5;
    let lasting = tuning::BUMP_CLEAR_RADIUS - 0.5;
    for at in [
        half_way - tuning::PLAYER_BODY_RADIUS * 0.5,
        half_way,
        half_way + tuning::PLAYER_BODY_RADIUS * 0.5,
        near + (far - near).signum() * lasting,
        far - (far - near).signum() * lasting,
    ] {
        let mut street = Street::new();
        let x = street.in_a_lane(false).x();
        for y in [near, far] {
            street.stands(false, Vec2::new(x, y), Vec2::RIGHT, 60.0);
        }
        let (_, told) = street.step_her(&HerNow::standing(Vec2::new(x, at), Vec2::UP));
        assert!(told.is_empty(), "{at} between {near} and {far}: {told:?}");
    }
}

#[test]
fn a_car_is_louder_and_carries_further_than_a_person() {
    let mut street = Street::new();
    let on_the_road = street.in_a_lane(true);
    let car = street.stands(true, on_the_road, Vec2::RIGHT, 130.0);
    let gives = |off: f64| street.gives(car, street.now(car).place + Vec2::new(0.0, off));
    assert!(gives(0.0) > a_walker_gives(0.0));
    let past_a_walker = tuning::PEDESTRIAN_OUTER_RADIUS + 1.0;
    assert_eq!(a_walker_gives(past_a_walker), 0.0);
    assert!(gives(past_a_walker) > 0.0);
    // Faster than she walks, and no faster than what comes with a siren.
    let lattice = Rc::new(bare_streets().0);
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let truck = rows.by_id("fire_truck").expect("the truck's row");
    assert!(tuning::CAR_SPEED.x() > tuning::WALK_SPEED);
    assert!(tuning::CAR_SPEED.y() <= truck.speed());
}
