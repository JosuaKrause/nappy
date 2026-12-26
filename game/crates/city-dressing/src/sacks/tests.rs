//! The kit of the garbage. Carries `test_trash_kit.gd`'s rule that each thing stands on its ground point.

use super::*;
use crate::Dressing;
use crate::fixtures::tests::recorded;
use crate::taken::{AtDawn, tests::on};
use ports::Dressing as _;
use std::rc::Rc;

#[test]
fn every_thing_stands_on_its_ground_point_and_is_solid_only_where_it_lies() {
    for thing in &THINGS {
        let at = trash_kit::ground_point(thing.name);
        let inside =
            (0.0..=thing.size.0).contains(&at.x()) && (0.0..=thing.size.1).contains(&at.y());
        assert!(inside, "{}", thing.name);
        let covered = trash_kit::covers(thing.name);
        for &(x, y, w, h) in thing.solid {
            assert!(covered.encloses(Rect::new(x, y, w, h)), "{}", thing.name);
        }
    }
}

/// The nearest place along the wall is taken first, down the screen before up it. A large heap that runs up the
/// screen is shorter than two tiles, so something small at its own place can leave both neighbors free.
#[test]
fn a_heap_whose_place_is_taken_moves_the_nearest_way_along_its_wall() {
    let (map, draft) = recorded(4242, false);
    let city = CityNow {
        map: &map,
        today: draft.so_far().today,
    };
    let none = AtDawn(&[]);
    let day = base::tuning::RUN_LENGTH_DAYS;
    let stand = |site: Site, kept: &[Rect]| {
        let mut sacks = Sacks::new(day, TakenGround::new(&[], kept, &[]));
        sacks.put_out(on(city, &none), &[site]);
        sacks.placed().map(|(_, one)| *one).next()
    };
    let along = |site: &Site, by: i32| Site {
        tile: site.tile + Cell::new(0, by),
        ..*site
    };
    let moved = sites_on(city, day)
        .into_iter()
        .filter(|site| site.pile && site.wall.x != 0 && site.roll < LARGE_OF_100)
        .find_map(|site| {
            let own = stand(site, &[]).filter(|one| one.name == "heap_large_up")?;
            // Between where the ground of the next place down begins and where that of the next one up ends.
            let ground = own.ground();
            let tile = map.grid().size_of(site.tile).y();
            let low = ground.end().y() - tile + CLEAR;
            let high = ground.position.y() + tile - CLEAR;
            let between = Vec2::new(ground.center().x(), (low + high) / 2.0);
            let kept = [Rect::at(between - Vec2::new(0.5, 0.5), Vec2::new(1.0, 1.0))];
            // Each neighbor takes the heap at its own place, the small thing there or not.
            let free = [1, -1].into_iter().all(|by| {
                let next = along(&site, by);
                let there = |kept: &[Rect]| {
                    stand(next, kept)
                        .filter(|one| one.name == "heap_large_up")
                        .map(|one| one.at)
                };
                let own_place = leant_on(city, next.wall, next.tile, "heap_large_up");
                wall_behind(city, next.tile) == site.wall
                    && there(&[]) == Some(own_place)
                    && there(&kept) == Some(own_place)
            });
            (low < high && free).then(|| (own, stand(site, &kept).expect("it goes on")))
        });
    let (own, moved) = moved.expect("a heap with room on both sides");
    assert_eq!(moved.name, "heap_large_up");
    assert!(moved.at.y() > own.at.y(), "down first");
}

/// On the first day of the large heaps the ground kept open for her is left to her.
#[test]
fn no_large_heap_stands_on_ground_kept_open_from_their_first_day() {
    let (map, draft) = recorded(4242, false);
    let map = Rc::new(map);
    let mut today = draft.so_far().today.clone();
    let all = [Rect::at(Vec2::ZERO, Vec2::new(100_000.0, 100_000.0))];
    let mut heaps = |kept_open: &[Rect]| {
        let mut dressing = Dressing::new(Rc::clone(&map), Rc::clone(&map));
        dressing.lay_the_day(&mut today, LARGE_DAY, &[], &[], kept_open);
        dressing
            .laid()
            .iter()
            .filter(|(name, _)| name.contains("heap_large"))
            .count()
    };
    assert!(heaps(&[]) > 0);
    assert_eq!(heaps(&all), 0);
}
