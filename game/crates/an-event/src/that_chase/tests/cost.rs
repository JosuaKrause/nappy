//! What the step of ten chasers costs, timed from outside, since no part reads a clock: a release build of the tests run
//! with `STEPS`, `TIMES` and, for chasers out of her picture, `FAR` in the environment, less the same run of no steps.
//! The ways are the fake's, so it is the events' own work and none of the way-finder's.

use super::super::testing::*;
use base::{Vec2, tuning};
use ports::{EventPhase, LiveEvent, SeenGround, Spawn};
use rows::day_spec::DaySpec;
use rows::event_def::HEAT_INVESTIGATES_LEVEL;

/// The men in uniform sent after her, chasing from their first step; with `STOPS`, the men a patrol car lets out, who
/// only stop her, so that what the caret over them looks ahead for is done as well.
#[test]
#[ignore = "a figure and no rule"]
fn what_the_steps_of_ten_chasers_cost() {
    let read = |name: &str| std::env::var(name).ok().and_then(|word| word.parse().ok());
    let (steps, times): (u32, u32) = (read("STEPS").unwrap_or(0), read("TIMES").unwrap_or(1));
    let off = if std::env::var("FAR").is_ok() {
        1500.0
    } else {
        120.0
    };
    for _ in 0..times {
        let mut street = Street::new();
        let mut row = street.rows.by_id("policeman_giving_chase").expect("a row");
        if std::env::var("STOPS").is_ok() {
            let patrol = street.rows.by_id("police_patrol").expect("a row");
            let heated = street.rows.heated(&patrol, HEAT_INVESTIGATES_LEVEL);
            let day = DaySpec::for_day(8, tuning::DAY_LENGTH_SECONDS);
            row = street.rows.man_out_of(&heated, &day);
        }
        // She goes on ahead of them at their own pace, so that they chase through every step.
        let on = Vec2::new(row.chase_speed() * STEP, 0.0);
        street.put_her(Vec2::new(100.0 + off, 800.0));
        street.view = SeenGround::around(street.her.place);
        let mut events: Vec<_> = (0..10)
            .map(|number| {
                let at = Vec2::new(100.0, 710.0 + 20.0 * f64::from(number));
                let spawn = Spawn::at(&row, at, Vec2::new(1.0, 0.0));
                street.make_with(&spawn, &Chasers)
            })
            .collect();
        for _ in 0..steps {
            street.put_her(street.her.place + on);
            street.view = SeenGround::around(street.her.place);
            for event in &mut events {
                street.step(event, STEP);
            }
        }
        for event in events.iter().filter(|_| steps > 0) {
            assert!(event.now().phase < EventPhase::Leaving && event.now().is.chasing);
            let gap = event.now().place.distance_to(street.her.place);
            assert!(gap > off * 0.5, "{gap}");
            let drawn = street.view.picture.intersects(event.now().drawn);
            assert_eq!(drawn, off < 1000.0);
        }
    }
}
