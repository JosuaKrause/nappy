//! **Wherever a task sends her an open way leads**: this suite plays the whole day, since what shuts a street (the seals,
//! the closures, the regions' walls, the events, each drawn by another part) and who chooses the place of a task are asked
//! together by the root alone. Real cities, each of a day that had a place without one before the rule; a day is made of
//! what the generator and every draw of a dawn lay, which no drawn city holds.
//!
//! The ground is walked here tile by tile and not asked of the day's own reach, which is what the tasks ask.

use super::*;
use base::TileType;
use facts::WorldMap as _;
use real_day::play as play_in;

/// The marks of the tiles an open way from her door leads to, by the map's rows: over no shut ground, over no park that was
/// taken, and over a street's road from one sidewalk to the other alone. A region's door shuts nothing.
struct OpenWays {
    size: Cell,
    reached: Vec<bool>,
}

impl OpenWays {
    fn of(play: &Play) -> Self {
        let city = play.city.now();
        let size = city.map.size_in_tiles();
        let mut ways = Self {
            size,
            reached: vec![false; usize::try_from(size.x * size.y).expect("tiles")],
        };
        let mut shut = ways.reached.clone();
        let plans = play.events().plans().plans().iter();
        let bodies: Vec<facts::EventPlan> =
            plans.filter(|plan| plan.obstructs()).cloned().collect();
        let bodies = facts::plan::placing::blocked_by(city, &bodies);
        let soft = city.today.soft_sealed_tiles();
        let taken = city.tiles_of_type(TileType::Spoiled);
        for tile in bodies.iter().chain(soft.iter()).chain(taken) {
            if let Some(at) = ways.at(*tile) {
                shut[at] = true;
            }
        }
        // Whether the road of a street on this tile runs across the screen.
        let road = |tile: Cell| {
            let is_road = city.tile_at(tile) == TileType::Road;
            let street = city.map.street_network().segment_containing(tile);
            street
                .filter(|_| is_road)
                .map(|street| street.is_horizontal())
        };
        let home = city.map.home_tile();
        let mut queue = vec![home];
        while let Some(tile) = queue.pop() {
            for step in [Cell::LEFT, Cell::RIGHT, Cell::UP, Cell::DOWN] {
                let next = tile + step;
                let Some(at) = ways.at(next) else {
                    continue;
                };
                let goes_along = [tile, next].map(road).contains(&Some(step.y == 0));
                let is_ground = city.map.is_walkable(next) && !city.map.post_tiles().has(&next);
                if is_ground && !shut[at] && !goes_along && !ways.reached[at] {
                    ways.reached[at] = true;
                    queue.push(next);
                }
            }
        }
        ways
    }

    fn at(&self, tile: Cell) -> Option<usize> {
        let is_on_the_map =
            tile.x >= 0 && tile.y >= 0 && tile.x < self.size.x && tile.y < self.size.y;
        is_on_the_map.then(|| usize::try_from(tile.y * self.size.x + tile.x).expect("on the map"))
    }

    fn lead_to(&self, tile: Cell) -> bool {
        self.at(tile).is_some_and(|at| self.reached[at])
    }
}

/// The tiles of the day's mark and, once she has read it, of the ground she is sent to for its task, each with whether an open
/// way leads there.
fn sent_to(play: &mut Play) -> [(Cell, bool); 2] {
    let mark = play.events().tasks().on_offer().expect("a mark").clone();
    let first = (mark.ground, OpenWays::of(play).lead_to(mark.ground));
    put(play, mark.at);
    walk(play, Vec2::ZERO, 1);
    let task = play.events().tasks().on_offer().expect("its task");
    assert!(!task.step.is_pickup, "she reads it where she stands on it");
    let ground = task.ground;
    [first, (ground, OpenWays::of(play).lead_to(ground))]
}

/// Cities and days whose mark (city 6, 5 on day 10 and 16) or whose task (3, 5 on day 11, 15 and 16) is without an open way
/// where any way at all will do.
const DAYS: [(i64, i64); 6] = [(6, 6), (3, 7), (5, 10), (5, 11), (16, 11), (15, 13)];

/// Those, or every day with a mark in two hundred cities where the large set is asked for (`OLD_SWEEPS=all`).
#[test]
fn an_open_way_leads_to_the_mark_and_to_the_task_behind_it() {
    let mut shut_off = Vec::new();
    let days = if real_day::is_the_large_set_asked_for() {
        let every_day = |seed| (6..=13).map(move |day| (seed, day));
        (1..=200).flat_map(every_day).collect()
    } else {
        DAYS.to_vec()
    };
    for (seed, day) in days {
        let mut play = play_in(seed, seed, &format!("day={day}"));
        let [mark, task] = sent_to(&mut play);
        if !(mark.1 && task.1) {
            shut_off.push((seed, day, mark, task));
        }
    }
    assert!(shut_off.is_empty(), "{shut_off:?}");
}

/// **The day 8 a player met**, in the city of their run, where the fire of their day 3 had burned at (126,126): the house's door
/// stands at a corner whose streets are shut on three sides, and on the fourth leaves the road past two things. *"tasks must
/// not have their destination on inaccessible places"* (inbox #3135 in coral-stork). The second city's burnt house has no
/// way to it at all.
#[test]
fn a_burnt_house_no_open_way_leads_to_is_not_where_she_is_sent() {
    for (seed, burned) in [
        (1_927_489_207, Cell::new(126, 126)),
        (6, Cell::new(111, 198)),
    ] {
        let mut day_three = play_in(seed, seed, "day=3");
        let city = day_three.city.now();
        let at = city.tile_to_world(burned);
        let (run, rows) = (&mut day_three.run, &day_three.city.rows);
        let left = Told::ScarLeft(BURNT, at);
        keep_for_the_days_to_come((run, &mut base::RunTrace::new()), (city, rows), &[left]);
        run.header_mut().set_day(8);
        let run = run.clone();
        let mut play = real_day::play_the_run(seed, run, "day=8");
        assert!(!OpenWays::of(&play).lead_to(burned), "{seed}: shut in");
        let sent = sent_to(&mut play);
        assert!(sent.iter().all(|(_, is_open)| *is_open), "{seed}: {sent:?}");
        let arrow = play.events().arrow_points_at().expect("a task has one");
        assert!(arrow.distance_to(at) > 400.0, "{seed}: another house burns");
    }
}
