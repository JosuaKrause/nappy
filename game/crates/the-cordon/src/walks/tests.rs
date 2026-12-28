//! How a walk is laid, on the drawn park with a way-finder that writes down what it is asked.

use super::*;
use crate::rig::{Closing, PARK};
use base::Rect;
use ports::{PathAsk, SeenGround, Walked};
use std::cell::RefCell;

/// Walks every line whole but those from `stops`, and answers `way` to each ask for one.
#[derive(Default)]
struct Paths {
    stops: Vec<Vec2>,
    way: Vec<Vec2>,
    asked: RefCell<Vec<PathAsk>>,
    /// What a trim of a line keeps of it.
    trims: Vec<(Vec2, Vec2)>,
}

impl WayFinder for Paths {
    fn passable_at(&self, _: &dyn WorldMap, _: Vec2, _: Mover) -> bool {
        unimplemented!()
    }
    fn step(&self, _: &dyn WorldMap, from: Vec2, by: Vec2, _: Mover) -> Vec2 {
        if self.stops.contains(&from) {
            Vec2::ZERO
        } else {
            by
        }
    }
    fn move_to(&self, _: &dyn WorldMap, _: Vec2, _: Vec2, _: Mover) -> Vec2 {
        unimplemented!()
    }
    fn walk(&self, _: &dyn WorldMap, _: Vec2, _: &[Vec2], _: f64, _: Mover) -> Walked {
        unimplemented!()
    }
    fn clear_line(&self, _: &dyn WorldMap, _: Vec2, _: Vec2, _: Mover, _: &[Cell]) -> bool {
        unimplemented!()
    }
    fn is_open_way(&self, _: &dyn WorldMap, _: Vec2, _: Vec2, _: Mover) -> bool {
        unimplemented!()
    }
    fn path(&self, _: &dyn WorldMap, asked: &PathAsk) -> Vec<Vec2> {
        self.asked.borrow_mut().push(asked.clone());
        self.way.clone()
    }
    fn reaches(&self, _: &dyn WorldMap, _: Vec2, _: Vec2, _: Mover, _: f64, _: &[Cell]) -> bool {
        unimplemented!()
    }
    fn way_out(
        &self,
        _: &dyn WorldMap,
        _: Vec2,
        _: Vec2,
        _: f64,
        _: Mover,
        _: CellRect,
    ) -> Vec<Vec2> {
        unimplemented!()
    }
    fn trim(&self, _: &dyn WorldMap, route: &[Vec2], _: Mover) -> Vec<Vec2> {
        match self.trims.iter().find(|(from, _)| *from == route[0]) {
            Some(&(from, to)) => vec![from, to],
            None => route.to_vec(),
        }
    }
}

struct Ground {
    park: Closing,
    ways: Paths,
    view: SeenGround,
}

impl Ground {
    fn new() -> Self {
        Self {
            park: Closing::new(),
            ways: Paths::default(),
            view: SeenGround {
                picture: Rect::default(),
                margin: 0.0,
                covered: None,
            },
        }
    }
    fn read(&self) -> Read<'_> {
        Read {
            world: &self.park.city,
            city: CityNow {
                map: &self.park.city.map,
                today: &self.park.city.today,
            },
            ways: &self.ways,
            starts: &self.park.starts,
            view: &self.view,
            drawing: Rect::default(),
            block: PARK,
        }
    }
    fn tiles(&self) -> CellRect {
        self.park.city.map.calm_area_rect(PARK)
    }
    fn at(&self, x: i32, y: i32) -> Vec2 {
        let tile = self.tiles().position + Cell::new(x, y);
        self.park.city.tile_to_world(tile)
    }
    fn tile(&self, x: i32, y: i32) -> Cell {
        self.tiles().position + Cell::new(x, y)
    }
}

#[test]
fn a_point_he_may_not_stand_on_gives_way_to_the_nearest_he_may_off_the_ground_to_be_left() {
    let mut ground = Ground::new();
    let open = ground.at(2, -1);
    assert_eq!(ground.read().standing_point(open, no_ground(), 3), open);
    ground.park.shut(ground.tile(2, -1));
    let near = ground
        .read()
        .standing_point(open + Vec2::new(3.0, 0.0), no_ground(), 3);
    assert_eq!(near, ground.at(3, -1));
    let inside = ground.at(2, 1);
    assert_eq!(
        ground.read().standing_point(inside, ground.tiles(), 3),
        ground.at(1, -1),
        "not on the park's ground"
    );
    // None within reach leaves the point as it is.
    let deep = ground.at(5, 6);
    assert_eq!(ground.read().standing_point(deep, ground.tiles(), 2), deep);
}

#[test]
fn a_leg_walked_whole_is_straight_and_another_is_the_way_round_never_into_the_parks_middle() {
    let mut ground = Ground::new();
    let (a, b, c) = (ground.at(1, -1), ground.at(4, -1), ground.at(8, -1));
    assert_eq!(ground.read().lay(a, &[b, c], no_ground(), true), [b, c]);
    assert!(ground.ways.asked.borrow().is_empty());
    let round = ground.at(6, -3);
    ground.ways.stops = vec![b];
    ground.ways.way = vec![round, c];
    let park = ground.tiles();
    assert_eq!(ground.read().lay(a, &[b, c], park, true), [b, round, c]);
    let asked = ground.ways.asked.borrow()[0].clone();
    assert_eq!((asked.from, asked.to, asked.near), (b, c, 0.0));
    assert_eq!((asked.avoid, asked.inner), (park, park.grow(-1)));
    // With no way round, the point itself.
    ground.ways.way.clear();
    assert_eq!(ground.read().lay(a, &[b, c], park, true), [b, c]);
}

#[test]
fn a_walk_laid_again_keeps_every_point_and_one_laid_first_settles_what_is_shut() {
    let mut ground = Ground::new();
    ground.park.shut(ground.tile(4, -1));
    let (a, b) = (ground.at(1, -1), ground.at(4, -1));
    assert_eq!(ground.read().lay(a, &[b], no_ground(), false), [b]);
    let settled = ground.read().lay(a, &[b], no_ground(), true);
    assert_ne!(settled, [b]);
    assert!(
        ground
            .read()
            .stands(ground.park.city.world_to_tile(settled[0]), no_ground())
    );
}

#[test]
fn nobody_is_laid_through_what_stands_in_the_park_where_the_way_round_can_be_walked() {
    let ground = Ground::new();
    let map = &ground.park.city.map;
    let furniture = map.park_furniture(PARK).expect("a park");
    let bench = furniture.benches().first().expect("a bench").foot();
    let middle = bench.center();
    let (from, to) = (middle - Vec2::new(0.0, 40.0), middle + Vec2::new(0.0, 40.0));
    let laid = ground.read().lay(from, &[to], no_ground(), false);
    assert!(laid.len() > 1, "{laid:?}");
    assert_eq!(laid.last(), Some(&to));
    let mut at = from;
    for &point in &laid {
        for i in 0..=40 {
            assert!(
                !bench.has_point(at.lerp(point, f64::from(i) / 40.0)),
                "{point:?}"
            );
        }
        at = point;
    }
}

#[test]
fn a_way_up_to_a_person_ends_beside_him_or_goes_on_toward_him_as_the_ground_lets() {
    let mut ground = Ground::new();
    let (from, to) = (ground.at(1, -1), ground.at(9, -1));
    let beside = to - Vec2::new(48.0, 0.0);
    ground.ways.trims = vec![(from, beside)];
    assert_eq!(ground.read().way_up_to(from, to), [beside]);
    assert!(ground.ways.asked.borrow().is_empty());
    // Too far short of him: the way round to beside him, and on as far as the ground lets him.
    let short = to - Vec2::new(49.0, 0.0);
    let (round, on) = (ground.at(5, -2), to - Vec2::new(10.0, 0.0));
    ground.ways.trims = vec![(from, short), (round, on)];
    ground.ways.way = vec![round];
    assert_eq!(ground.read().way_up_to(from, to), [round, on]);
    assert_eq!(ground.ways.asked.borrow()[0].near, 48.0);
    ground.ways.way = vec![to];
    assert_eq!(ground.read().way_up_to(from, to), [to]);
    // No way and nothing straight: he stands.
    ground.ways.way.clear();
    ground.ways.trims = vec![(from, from)];
    assert_eq!(ground.read().way_up_to(from, to).first(), Some(&from));
}

#[test]
fn the_tiles_a_walk_crosses_are_each_named_once_without_the_one_it_starts_on() {
    let ground = Ground::new();
    let (a, b) = (ground.at(1, -1), ground.at(3, -1));
    let found = ground.read().tiles_along(a, &[b, a]);
    assert_eq!(found, [ground.tile(2, -1), ground.tile(3, -1)]);
    assert_eq!(length_of(&[a, b, a]), 128.0);
    assert_eq!(length_from(a, &[b, a]), 128.0);
}
