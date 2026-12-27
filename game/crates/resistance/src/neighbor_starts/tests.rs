use super::{NeighborStarts, StartsAmong};
use crate::testing::{lattice, town};
use base::{Cell, Rect, TileType, Vec2};
use facts::{CityMap, CityNow, Today, WorldMap};
use ports::{SeenGround, Sight, Start, StartAsk, StartRule, WhereToStart};
use std::cell::RefCell;

/// Legal ground, open ground and her view as a test sets them, with every tile asked about legal ground written down.
#[derive(Default)]
struct Ground {
    not_legal: Vec<Vec2>,
    not_open: Vec<Cell>,
    in_view: Vec<Vec2>,
    asked_legal: RefCell<Vec<Vec2>>,
}

impl WhereToStart for Ground {
    fn allows(&self, _: Sight<'_>, rules: &[StartRule], _: &StartAsk, at: Vec2) -> bool {
        match rules {
            [StartRule::LegalGround] => {
                self.asked_legal.borrow_mut().push(at);
                !self.not_legal.contains(&at)
            }
            [StartRule::DrawingOffTheView] => !self.in_view.contains(&at),
            other => panic!("no other rule is asked: {}", other.len()),
        }
    }
    fn is_open_where_legal(&self, _: Sight<'_>, _: &StartAsk, tile: Cell) -> bool {
        !self.not_open.contains(&tile)
    }
    fn comes_to_her(&self, _: Sight<'_>, _: &StartAsk, _: Vec2, _: Vec2) -> bool {
        panic!("not asked")
    }
    fn start_out_of_sight(&self, _: Sight<'_>, _: &StartAsk, _: &[Vec2], _: bool) -> Option<Start> {
        panic!("not asked")
    }
    fn across_the_street(&self, _: Sight<'_>, _: &StartAsk) -> Vec2 {
        panic!("not asked")
    }
    fn just_out_of_sight(&self, _: Sight<'_>, _: Rect, _: Vec2, _: Vec2) -> Vec2 {
        panic!("not asked")
    }
}

/// The band either side of the walk asked for, and how far from her a start has to be.
const BAND: i64 = 2;
const CLEAR: f64 = 400.0;

struct Town {
    map: CityMap,
    today: Today,
    /// A tile's walk home is its column.
    field: Vec<i32>,
    view: SeenGround,
    ground: Ground,
}

impl Town {
    fn new() -> Self {
        let map = town();
        let today = Today::new(&map);
        let size = map.size_in_tiles();
        let field = (0..size.x * size.y).map(|at| at % size.x).collect();
        Self {
            map,
            today,
            field,
            view: SeenGround {
                picture: Rect::at(Vec2::ZERO, Vec2::ZERO),
                margin: 0.0,
                covered: None,
            },
            ground: Ground::default(),
        }
    }

    fn among(&self, her: Vec2) -> StartsAmong<'_> {
        StartsAmong {
            city: CityNow {
                map: &self.map,
                today: &self.today,
            },
            view: &self.view,
            starts: &self.ground,
            field: &self.field,
            asked: StartAsk {
                her,
                drawing: Rect::at(Vec2::ZERO, Vec2::ZERO),
                mover: None,
                in_sight: false,
            },
        }
    }

    fn sidewalk(&self, columns: std::ops::RangeInclusive<i32>) -> Vec<Cell> {
        let city = self.among(Vec2::ZERO).city;
        let all = city.tiles_of_type(TileType::Sidewalk);
        all.iter()
            .copied()
            .filter(|tile| columns.contains(&tile.x))
            .collect()
    }

    fn at(&self, tile: Cell) -> Vec2 {
        self.among(Vec2::ZERO).city.tile_to_world(tile)
    }
}

/// Far from every tile of the town.
const AWAY: Vec2 = Vec2::new(-9000.0, -9000.0);

#[test]
fn every_sidewalk_tile_within_the_band_is_offered_in_the_maps_order() {
    let town = Town::new();
    let mut starts = NeighborStarts::new(BAND, CLEAR);
    let wanted = i64::from(lattice().up().width() as i32) + 6;
    let low = (wanted - BAND) as i32;
    let high = (wanted + BAND) as i32;
    let expected = town.sidewalk(low..=high);
    assert!(expected.len() > 10);
    assert!(
        expected
            .windows(2)
            .all(|two| (two[0].y, two[0].x) < (two[1].y, two[1].x))
    );
    assert_eq!(starts.offered(wanted, &town.among(AWAY)), expected);
}

#[test]
fn a_tile_near_her_in_view_not_legal_or_not_open_is_left_out() {
    let mut town = Town::new();
    let wanted = 9;
    let all = town.sidewalk(7..=11);
    let [near, seen, illegal, shut] = [all[0], all[3], all[5], all[8]];
    town.ground.in_view.push(town.at(seen));
    town.ground.not_legal.push(town.at(illegal));
    town.ground.not_open.push(shut);
    let her = town.at(near) + Vec2::new(0.0, -(CLEAR - 1.0));
    let kept = NeighborStarts::new(BAND, CLEAR).offered(wanted, &town.among(her));
    for tile in &all {
        let clear = town.at(*tile).distance_to(her) >= CLEAR;
        let left_out = !clear || [seen, illegal, shut].contains(tile);
        assert_eq!(kept.contains(tile), !left_out, "{tile:?}");
    }
    assert!(!kept.contains(&near));
    // What was only in her view is offered once it is not, and she may stand elsewhere.
    town.ground.in_view.clear();
    let offered = NeighborStarts::new(BAND, CLEAR).offered(wanted, &town.among(AWAY));
    assert!(offered.contains(&seen) && offered.contains(&near));
    assert!(!offered.contains(&illegal) && !offered.contains(&shut));
}

#[test]
fn a_tile_no_walk_reaches_is_in_no_band() {
    let mut town = Town::new();
    let all = town.sidewalk(0..=2);
    let width = town.map.size_in_tiles().x;
    let gone = all[0];
    town.field[(gone.y * width + gone.x) as usize] = -1;
    let offered = NeighborStarts::new(BAND, CLEAR).offered(0, &town.among(AWAY));
    assert_eq!(offered, all[1..]);
}

#[test]
fn whether_one_tile_is_offered_agrees_with_the_list() {
    let mut town = Town::new();
    let all = town.sidewalk(7..=11);
    town.ground.not_legal.push(town.at(all[2]));
    let mut starts = NeighborStarts::new(BAND, CLEAR);
    let offered = starts.offered(9, &town.among(AWAY));
    for tile in town.sidewalk(0..=20) {
        assert_eq!(
            starts.is_offered(9, tile, &town.among(AWAY)),
            offered.contains(&tile),
            "{tile:?}"
        );
    }
}

#[test]
fn legal_ground_is_asked_once_at_dawn_of_each_tile_of_the_band() {
    let mut town = Town::new();
    let refused = town.sidewalk(7..=11)[1];
    town.ground.not_legal.push(town.at(refused));
    let mut fresh = NeighborStarts::new(BAND, CLEAR);
    let unprimed = fresh.offered(9, &town.among(AWAY));
    town.ground.asked_legal.borrow_mut().clear();
    let mut starts = NeighborStarts::new(BAND, CLEAR);
    starts.prime(9, &town.among(AWAY));
    let band = town.sidewalk(7..=11);
    let asked: Vec<Vec2> = band.iter().map(|&tile| town.at(tile)).collect();
    assert_eq!(*town.ground.asked_legal.borrow(), asked);
    town.ground.asked_legal.borrow_mut().clear();
    assert_eq!(starts.offered(9, &town.among(AWAY)), unprimed);
    assert!(
        town.ground.asked_legal.borrow().is_empty(),
        "the answers were kept"
    );
    // A band that has moved by a tile asks of its new column only.
    starts.offered(10, &town.among(AWAY));
    let new: Vec<Vec2> = town
        .sidewalk(12..=12)
        .iter()
        .map(|&tile| town.at(tile))
        .collect();
    assert_eq!(*town.ground.asked_legal.borrow(), new);
}

#[test]
fn what_is_kept_is_asked_again_once_it_is_forgotten_or_the_day_changes_its_record() {
    let mut town = Town::new();
    let mut starts = NeighborStarts::new(BAND, CLEAR);
    starts.prime(9, &town.among(AWAY));
    let count = town.ground.asked_legal.borrow().len();
    starts.forget();
    town.ground.asked_legal.borrow_mut().clear();
    starts.offered(9, &town.among(AWAY));
    starts.offered(9, &town.among(AWAY));
    assert_eq!(
        town.ground.asked_legal.borrow().len(),
        2 * count,
        "nothing is kept"
    );
    starts.prime(9, &town.among(AWAY));
    town.ground.asked_legal.borrow_mut().clear();
    town.today.clear_day_soft_seals();
    starts.offered(9, &town.among(AWAY));
    starts.offered(9, &town.among(AWAY));
    assert_eq!(
        town.ground.asked_legal.borrow().len(),
        count,
        "once more, and kept again"
    );
}
