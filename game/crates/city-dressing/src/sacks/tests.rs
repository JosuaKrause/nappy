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

/// The thing of the kit whose picture is `picture`, and its size.
pub(crate) fn picture_of(picture: &str) -> (&'static str, Vec2) {
    let found = THINGS.iter().find(|thing| thing.picture == picture);
    let thing = found.expect("a picture of the kit");
    (thing.name, Vec2::new(thing.size.0, thing.size.1))
}

/// Single sacks and doubled ones from the start; from the eighth day torn sacks and heaps, some with boards; from the
/// twelfth large ones, never in an alley and never where one gives way.
#[test]
fn each_kind_of_garbage_comes_on_its_day_and_by_its_roll() {
    let of = |pile: bool, wall: Cell, roll: i64, day: i64| {
        let site = Site {
            tile: Cell::ZERO,
            wall,
            pile,
            roll,
            in_an_alley: false,
        };
        site.pictures(day, true)
    };
    for (roll, day, look) in [
        (0, 7, "sack_a"),
        (0, 8, "sack_torn"),
        (14, 8, "sack_torn"),
        (15, 8, "sack_a"),
        (59, 8, "sack_a"),
        (60, 8, "sack_b"),
        (99, 5, "sack_b"),
    ] {
        assert_eq!(
            of(false, Cell::UP, roll, day),
            [look],
            "{roll} on day {day}"
        );
    }
    assert_eq!(of(true, Cell::UP, 0, 7), ["sacks_two"]);
    for (wall, roll, day, looks) in [
        (Cell::UP, 0, 8, &["heap_small_across", "sacks_two"][..]),
        (Cell::LEFT, 64, 11, &["heap_small_up", "sacks_two"]),
        (Cell::UP, 65, 12, &["heap_boards_across", "sacks_two"]),
        (Cell::RIGHT, 65, 12, &["heap_boards_up", "sacks_two"]),
        (Cell::UP, 0, 11, &["heap_small_across", "sacks_two"]),
        (
            Cell::UP,
            49,
            12,
            &["heap_large_across", "heap_small_across", "sacks_two"],
        ),
        (
            Cell::RIGHT,
            49,
            12,
            &["heap_large_up", "heap_small_up", "sacks_two"],
        ),
        (Cell::UP, 50, 12, &["heap_small_across", "sacks_two"]),
    ] {
        assert_eq!(of(true, wall, roll, day), looks, "{roll} on day {day}");
    }
    let mut site = Site {
        tile: Cell::ZERO,
        wall: Cell::UP,
        pile: true,
        roll: 0,
        in_an_alley: false,
    };
    assert_eq!(site.pictures(14, false).len(), 2, "one that gives way");
    site.in_an_alley = true;
    assert_eq!(site.pictures(14, true).len(), 2);
}

/// The alleys begin on the fifth day and the walls along the streets on the sixth, with half as many as their share from
/// then on: 22 tiles in 100 on the last day, 35 of them in 100 a pile.
#[test]
fn the_streets_begin_a_day_after_the_alleys_with_half_their_share() {
    let (map, draft) = recorded(4242, false);
    let city = CityNow {
        map: &map,
        today: draft.so_far().today,
    };
    let size = map.size_in_tiles();
    let tiles = || (0..size.y).flat_map(move |y| (0..size.x).map(move |x| Cell::new(x, y)));
    let alleys = city.tiles_of_type(TileType::Alley).len() as f64;
    let walls = tiles().filter(|&tile| {
        city.tile_at(tile) == TileType::Sidewalk && wall_behind(city, tile) != Cell::ZERO
    });
    let walls = walls.count() as f64;
    let share = |day: i64| {
        let sites = sites_on(city, day);
        let in_alleys = sites.iter().filter(|site| site.in_an_alley).count() as f64;
        let piles = sites.iter().filter(|site| site.pile).count() as f64;
        let all = sites.len() as f64;
        (in_alleys / alleys, (all - in_alleys) / walls, piles / all)
    };
    assert!(sites_on(city, 4).is_empty());
    let (in_alleys, along_streets, _) = share(5);
    assert!(in_alleys > 0.0 && along_streets == 0.0);
    for (day, wanted) in [(6, 0.022), (7, 0.066), (14, 0.22)] {
        let (_, along_streets, _) = share(day);
        assert!(
            (along_streets / wanted - 1.0).abs() < 0.2,
            "day {day}: {along_streets}"
        );
    }
    let (in_alleys, _, piles) = share(14);
    assert!((in_alleys - 0.22).abs() < 0.06, "{in_alleys}");
    assert!((piles - 0.35).abs() < 0.05, "{piles}");
}

/// The gap between two grounds along the wider of the two axes, below zero where they overlap.
fn gap(a: Rect, b: Rect) -> f64 {
    let along = |low: f64, high: f64, low_b: f64, high_b: f64| (low_b - high).max(low - high_b);
    along(a.position.x(), a.end().x(), b.position.x(), b.end().x()).max(along(
        a.position.y(),
        a.end().y(),
        b.position.y(),
        b.end().y(),
    ))
}

/// Two things keep 2 px between them, and two large ones let her through with 4 px to spare.
#[test]
fn things_keep_apart_and_large_ones_leave_her_a_way_between() {
    let mut nearest = f64::INFINITY;
    let mut nearest_large = f64::INFINITY;
    for (seed, uneven) in [(4242, false), (4245, false), (4247, true)] {
        let (map, draft) = recorded(seed, uneven);
        let city = CityNow {
            map: &map,
            today: draft.so_far().today,
        };
        let none = AtDawn(&[]);
        let day = base::tuning::RUN_LENGTH_DAYS;
        let mut sacks = Sacks::new(day, TakenGround::new(&[], &[], &[]));
        sacks.put_out(on(city, &none), &sites_on(city, day));
        let out: Vec<Placed> = sacks.placed().map(|(_, one)| *one).collect();
        for thing in &out {
            let tile = city.world_to_tile(thing.at);
            assert_eq!(
                city.tile_at(tile),
                city.tile_at(thing.site.tile),
                "from an alley to a street"
            );
            if thing.site.wall == Cell::ZERO {
                continue;
            }
            // Never past the end of its wall, whichever way it runs.
            let ground = thing.ground();
            let across = thing.site.wall.y != 0;
            for end in [
                ground.position + Vec2::new(0.5, 0.5),
                ground.end() - Vec2::new(0.5, 0.5),
            ] {
                let at = if across {
                    Vec2::new(end.x(), thing.at.y())
                } else {
                    Vec2::new(thing.at.x(), end.y())
                };
                let behind = wall_behind(city, city.world_to_tile(at));
                assert_eq!(behind, thing.site.wall, "{} at {:?}", thing.name, thing.at);
            }
        }
        for (i, a) in out.iter().enumerate() {
            for b in &out[i + 1..] {
                let between = gap(a.ground(), b.ground());
                nearest = nearest.min(between);
                if a.stops_her() && b.stops_her() {
                    nearest_large = nearest_large.min(between);
                }
            }
        }
    }
    assert!((2.0..4.0).contains(&nearest), "{nearest}");
    // They move by whole tiles, so the nearest two are the first tile past what she needs.
    let her_way = rows::sidewalk_stance::HER_WIDTH + 4.0;
    assert!(
        (her_way..her_way + 32.0).contains(&nearest_large),
        "{nearest_large}"
    );
}

/// A thing leans on the wall behind it, its middle as far from the wall as its kit says, whichever side that is; what
/// has no wall stands in the middle of its tile.
#[test]
fn a_thing_leans_on_the_wall_behind_it() {
    let (map, draft) = recorded(4242, false);
    let city = CityNow {
        map: &map,
        today: draft.so_far().today,
    };
    let mut walls = std::collections::BTreeSet::new();
    for site in sites_on(city, 14) {
        let at = leant_on(city, site.wall, site.tile, "sack_a");
        let ground = map.grid().rect_of(base::CellRect::at(site.tile, Cell::ONE));
        let wanted = match (site.wall.x, site.wall.y) {
            (0, -1) => Vec2::new(ground.center().x(), ground.position.y() + 11.0),
            (0, 1) => Vec2::new(ground.center().x(), ground.end().y() - 11.0),
            (-1, 0) => Vec2::new(ground.position.x() + 11.0, ground.center().y()),
            (1, 0) => Vec2::new(ground.end().x() - 11.0, ground.center().y()),
            _ => ground.center(),
        };
        walls.insert((site.wall.x, site.wall.y));
        if site.wall.y != 0 {
            // A large heap across fills its tile and the next: its middle is over the edge between them.
            let heap = Placed {
                site,
                name: "heap_large_across",
                at: leant_on(city, site.wall, site.tile, "heap_large_across"),
            };
            let body = heap.body();
            let middle = (body[0].position.x() + body[1].end().x()) * 0.5;
            assert!((middle - ground.end().x()).abs() <= 0.5, "{middle}");
        }
        assert_eq!(at, wanted.round(), "{site:?}");
    }
    assert!(walls.len() >= 4, "{walls:?}");
}

/// A sack whose place is taken goes up to three tiles along its wall, and no farther.
#[test]
fn a_sack_goes_three_tiles_along_its_wall_at_the_most() {
    let (map, draft) = recorded(4242, false);
    let city = CityNow {
        map: &map,
        today: draft.so_far().today,
    };
    let none = AtDawn(&[]);
    let stand = |site: Site, kept: &[Rect]| {
        let mut sacks = Sacks::new(5, TakenGround::new(&[], kept, &[]));
        sacks.put_out(on(city, &none), &[site]);
        sacks.placed().map(|(_, one)| *one).next()
    };
    let along = |site: &Site, by: i32| site.tile + Cell::new(by, 0);
    let mut tried = 0;
    for site in sites_on(city, 14) {
        let free = (-4..=4).all(|by| {
            let there = Site {
                tile: along(&site, by),
                pile: false,
                ..site
            };
            let own = leant_on(city, site.wall, there.tile, "sack_a");
            site.wall == Cell::UP
                && wall_behind(city, there.tile) == site.wall
                && city.tile_at(there.tile) == city.tile_at(site.tile)
                && stand(there, &[]).is_some_and(|one| one.at.x() == own.x())
        });
        if !free {
            continue;
        }
        tried += 1;
        let site = Site {
            pile: false,
            ..site
        };
        let taken = |by: i32| {
            let of = base::CellRect::at(along(&site, by), Cell::ONE);
            let ground = map.grid().rect_of(of);
            Rect::at(ground.center() - Vec2::new(1.0, 16.0), Vec2::new(2.0, 32.0))
        };
        let beside = stand(site, &[0].map(taken)).expect("the next tile");
        assert_eq!(map.grid().tile_at(beside.at), along(&site, 1));
        let moved = stand(site, &[-2, -1, 0, 1, 2].map(taken)).expect("the third tile");
        assert_eq!(
            map.grid().tile_at(moved.at),
            along(&site, 3),
            "down before up"
        );
        let other = stand(site, &[-2, -1, 0, 1, 2, 3].map(taken)).expect("the third the other way");
        assert_eq!(map.grid().tile_at(other.at), along(&site, -3));
        assert!(stand(site, &[-3, -2, -1, 0, 1, 2, 3].map(taken)).is_none());
    }
    assert!(tried > 0);
}

/// A large heap stops her on the ground of its sacks and its chair, each drawn out to the wall behind it.
#[test]
fn a_large_heap_is_solid_from_its_sacks_to_the_wall_it_leans_on() {
    let heap = |name, wall| {
        let site = Site {
            tile: Cell::ZERO,
            wall,
            pile: true,
            roll: 0,
            in_an_alley: false,
        };
        let one = Placed {
            site,
            name,
            at: Vec2::new(100.0, 200.0),
        };
        one.solid().collect::<Vec<_>>()
    };
    assert_eq!(
        heap("heap_large_up", Cell::RIGHT),
        [
            Rect::new(84.0, 177.0, 33.0, 42.0),
            Rect::new(84.0, 219.0, 33.0, 6.0),
        ]
    );
    assert_eq!(
        heap("heap_large_up", Cell::LEFT),
        [
            Rect::new(83.0, 177.0, 32.0, 42.0),
            Rect::new(83.0, 219.0, 15.0, 6.0),
        ]
    );
    assert_eq!(
        heap("heap_large_across", Cell::UP),
        [
            Rect::new(64.0, 180.0, 62.0, 29.0),
            Rect::new(126.0, 180.0, 19.0, 20.0),
        ]
    );
    assert!(heap("heap_small_up", Cell::RIGHT).is_empty());
}

/// The way past a large heap is the rest of its sidewalk, and two tiles on from it either way where she can walk there.
#[test]
fn the_way_past_a_large_heap_is_the_rest_of_the_sidewalk_and_two_tiles_on() {
    let (map, draft) = recorded(4242, false);
    let city = CityNow {
        map: &map,
        today: draft.so_far().today,
    };
    let none = AtDawn(&[]);
    let mut sacks = Sacks::new(12, TakenGround::new(&[], &[], &[]));
    sacks.put_out(on(city, &none), &sites_on(city, 14));
    let mut longest = 0.0_f64;
    for (_, heap) in sacks.placed().filter(|(_, one)| one.stops_her()) {
        let way = way_past(city, heap);
        let body = heap.body();
        let body = body[1..].iter().fold(body[0], |all, &one| all.merge(one));
        let along_x = heap.site.wall.y != 0;
        let (over, deep) = if along_x {
            (way.size.x() - body.size.x(), way.size.y() + body.size.y())
        } else {
            (way.size.y() - body.size.y(), way.size.x() + body.size.x())
        };
        let sidewalk = if along_x { 72.0 } else { 80.0 };
        assert!((deep - sidewalk).abs() < 0.01, "{deep} of {sidewalk}");
        longest = longest.max(over);
        assert!(gap(way, body) >= 0.0, "beside it, not under it");
    }
    // Two tiles of a block are 64 px, and two of a street it meets up to 88.
    assert!((128.0..=176.0).contains(&longest), "{longest}");
}
