//! The day-3 dog on a real day: its badge is up alone for its half second before there is a dog at all, and the dog is
//! in the picture as that time ends (PLAYTEST-145 12). Carried from `tests/test_events_pursuit.gd`'s warning, badge to
//! visible; the chase that follows is `an-event`'s.

use super::rig::{self, STEP};
use base::Vec2;
use ports::LiveEvents;

const DOG: &str = "charging_dog";

#[test]
fn the_lessons_dog_has_its_badge_up_before_it_is_there_and_is_seen_as_the_badge_time_ends() {
    for seed in [4242, 7] {
        let mut play = rig::play(seed, seed, "day=3&invincible");
        let warned_for = rig::row(&play, DOG).warned_for();
        let ways = [Vec2::RIGHT, Vec2::DOWN, Vec2::LEFT, Vec2::UP];
        let (mut way, mut was, mut stuck) = (0, rig::her(&play), 0);
        let (mut badge, mut there, mut seen) = (None, None, None);
        for step in 0..(40.0 / STEP) as u32 {
            rig::step(&mut play, ways[way], false);
            let now = f64::from(step) * STEP;
            // She turns where something holds her, until the dog is after her.
            stuck = if rig::her(&play).distance_to(was) < 0.5 {
                stuck + 1
            } else {
                0
            };
            was = rig::her(&play);
            if stuck > 15 && badge.is_none() {
                (way, stuck) = ((way + 1) % ways.len(), 0);
            }
            let manager = play.events().manager();
            let mut badges = manager.warnings().badges().into_iter();
            let is_up = badges.any(|one| one.row.id().starts_with(DOG));
            if badge.is_none() && is_up {
                badge = Some(now);
            }
            let living = manager.living();
            let dog = living
                .ids()
                .iter()
                .filter_map(|&id| living.now(id))
                .find(|one| one.row.id().starts_with(DOG));
            if let Some(dog) = dog {
                there.get_or_insert(now);
                if rig::picture(&play).intersects(dog.drawn) {
                    seen = Some(now);
                    break;
                }
            }
            assert!(
                there.is_some() || badge.is_none() || is_up,
                "seed {seed}: the badge went out before there was a dog"
            );
        }
        let badge = badge.unwrap_or_else(|| panic!("seed {seed}: the dog's badge never went up"));
        let there = there.unwrap_or_else(|| panic!("seed {seed}: the dog never came"));
        let seen = seen.unwrap_or_else(|| panic!("seed {seed}: the dog was never seen"));
        assert!(
            there - badge >= warned_for - 1.5 * STEP,
            "seed {seed}: the badge was up {:.2} s before there was a dog",
            there - badge
        );
        // The old suite's bound, a tenth of a second round its half second, and a step of this page: on 4242 and 7 it is
        // seen 0.60 s after its badge.
        assert!(
            (seen - badge - warned_for).abs() <= 0.1 + STEP,
            "seed {seed}: seen {:.2} s after its badge, warned for {warned_for}",
            seen - badge
        );
    }
}
