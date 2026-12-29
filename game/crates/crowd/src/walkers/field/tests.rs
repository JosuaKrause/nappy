//! The patch of city the crowd lives in: in the open, at the city's edge, seen whole, and on a scene's cut-out stretch.

use super::Field;
use crate::walkers::tests::{bare_streets, streets_with};
use base::{Cell, CellRect, OrderedMap, Vec2, tuning};
use facts::{AuthoredScene, CityMap, CityNow, Stretch, Today, WorldMap};
use ports::{CrowdField, StretchEnd};

struct City {
    map: CityMap,
    today: Today,
    field: Field,
}

impl City {
    fn of(map: CityMap) -> Self {
        Self {
            today: Today::new(&map),
            field: Field::new(&map),
            map,
        }
    }
    fn now(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }
    fn look_at(&mut self, at: Vec2) {
        let city = CityNow {
            map: &self.map,
            today: &self.today,
        };
        self.field.center_on(city, at);
    }
    fn size(&self) -> Vec2 {
        self.now().world_size()
    }
    /// How much of the city lies in the field's square, in px by px.
    fn land(&self) -> f64 {
        let (center, half, size) = (self.field.center(), self.field.half_extent(), self.size());
        let across = size.x().min(center.x() + half) - (center.x() - half).max(0.0);
        let down = size.y().min(center.y() + half) - (center.y() - half).max(0.0);
        across * down
    }
}

fn last_street() -> i64 {
    i64::from(tuning::CITY_BLOCKS.x)
}

#[test]
fn in_the_open_it_is_a_square_round_her_and_a_street_more_is_still_in_it() {
    let mut city = City::of(bare_streets());
    let middle = city.size() / 2.0;
    city.look_at(middle);
    let radius = tuning::CROWD_FIELD_RADIUS;
    assert_eq!(city.field.center(), middle);
    assert_eq!(city.field.looks_at(), middle);
    assert_eq!(city.field.half_extent(), radius);
    let far = radius + city.map.lattice().widest_street_px();
    for side in [Vec2::RIGHT, Vec2::LEFT, Vec2::DOWN, Vec2::UP] {
        assert!(!city.field.has_left(middle + side * far), "{side:?}");
        assert!(city.field.has_left(middle + side * (far + 1.0)), "{side:?}");
    }
    let inside = city.field.well_inside();
    assert_eq!(
        inside.position,
        middle - Vec2::new(radius - 1.0, radius - 1.0)
    );
    assert_eq!(inside.size, Vec2::ONE * (radius - 1.0) * 2.0);
    assert_eq!(
        city.field.along_bounds(true),
        (middle.y() - radius, middle.y() + radius)
    );
    assert_eq!(
        city.field.along_bounds(false),
        (middle.x() - radius, middle.x() + radius)
    );
}

/// The crowd round her is no thinner for the city ending beside her: the square holds as much of it everywhere.
#[test]
fn at_the_edge_of_the_city_it_grows_until_it_holds_as_much_city() {
    let mut city = City::of(bare_streets());
    let size = city.size();
    let wanted = tuning::CROWD_FIELD_RADIUS * tuning::CROWD_FIELD_RADIUS * 4.0;
    for at in [
        Vec2::new(0.0, 0.0),
        Vec2::new(size.x(), size.y() / 2.0),
        Vec2::new(size.x() / 2.0, 100.0),
        size,
    ] {
        city.look_at(at);
        assert!(city.field.half_extent() > tuning::CROWD_FIELD_RADIUS);
        let share = city.land() / wanted;
        assert!((0.95..=1.05).contains(&share), "{share} at {at:?}");
    }
    // What of it lies off the map is no place to be.
    city.look_at(Vec2::ZERO);
    let inside = city.field.well_inside();
    assert_eq!(inside.position, Vec2::ONE);
    assert_eq!(city.field.along_bounds(true).0, 0.0);
    city.look_at(size);
    assert_eq!(city.field.well_inside().end(), size - Vec2::ONE);
    assert_eq!(city.field.along_bounds(false).1, size.x());
}

#[test]
fn its_streets_are_those_of_the_city_alone() {
    let mut city = City::of(bare_streets());
    city.look_at(Vec2::ZERO);
    assert_eq!(city.field.corridors(true, None).0, 0);
    city.look_at(city.size());
    assert_eq!(city.field.corridors(false, None).1, last_street());
    assert_eq!(city.field.corridors(true, Some(1.0e6)).1, last_street());
    assert_eq!(city.field.corridors(true, Some(-1.0e6)).0, 0);
    // For a shot's field the first street is one that lies in it whole.
    let street = city.map.lattice().streets(true);
    let (begins, ends) = (street.start_px(2), street.end_px(2));
    let to = street.start_px(5) + 1.0;
    assert_eq!(city.field.streets_between(true, ends - 1.0, to), (2, 5));
    assert_eq!(city.field.streets_between(true, ends, to), (3, 5));
    assert_eq!(city.field.streets_between(true, begins - 1.0, to), (2, 5));
}

#[test]
fn the_view_of_the_whole_city_takes_all_of_it_wherever_she_is() {
    let mut city = City::of(bare_streets());
    city.field.use_city_view(true);
    city.look_at(Vec2::new(100.0, 100.0));
    let size = city.size();
    assert_eq!(city.field.center(), size / 2.0);
    assert_eq!(city.field.half_extent(), size.x().max(size.y()) / 2.0);
    assert_eq!(city.field.corridors(true, None), (0, last_street()));
    city.field.use_city_view(false);
    city.look_at(size / 2.0);
    assert_eq!(city.field.half_extent(), tuning::CROWD_FIELD_RADIUS);
}

/// A scene's stretch over the bare streets: the tiles of `rects`, each as the city has it.
fn cut_out(rects: &[CellRect]) -> CityMap {
    streets_with(|draft| {
        let mut tiles = OrderedMap::new();
        for tile in rects.iter().flat_map(|rect| rect.cells()) {
            tiles.insert(tile, draft.so_far().tile_at(tile));
        }
        draft.lay_a_scene(AuthoredScene {
            stretch: Some(Stretch {
                tiles,
                ..Stretch::default()
            }),
            ..AuthoredScene::default()
        });
    })
}

fn end(runs_up: bool, corridor: i64, along: i64, inward: f64) -> StretchEnd {
    StretchEnd {
        runs_up,
        corridor,
        along,
        inward,
    }
}

/// The stretch's streets end where the ground runs into the void with more than a junction behind the end, and the box
/// is the whole stretch wherever the camera looks.
#[test]
fn on_a_stretch_the_crowd_comes_in_at_its_streets_ends_and_the_box_stays() {
    let lattice = bare_streets().lattice().clone();
    let (across, up) = (lattice.across(), lattice.up());
    let (first, past) = (up.block_middle(2), up.block_middle(5));
    let street = CellRect::at(
        Cell::new(first as i32, across.start_of(4) as i32),
        Cell::new((past - first) as i32, across.width() as i32),
    );
    // Two loose pieces of a street that runs up: one a tile longer than the street across it is wide, one that long.
    let wide = across.width();
    let piece = |corridor: i64, long: i64| {
        CellRect::at(
            Cell::new(up.start_of(corridor) as i32, across.block_middle(7) as i32),
            Cell::new(up.width() as i32, long as i32),
        )
    };
    let map = cut_out(&[street, piece(8, wide + 1), piece(10, wide)]);
    let mut city = City::of(map);
    let looking = Vec2::new(123.0, 456.0);
    city.look_at(looking);
    assert!(!city.field.has_stretch());
    let lent = CityNow {
        map: &city.map,
        today: &city.today,
    };
    city.field.use_stretch(lent);
    assert!(city.field.has_stretch());
    let ends = city.field.ends_of_the_stretch();
    let (top, long_one) = (across.block_middle(7), 8);
    for wanted in [
        end(false, 4, first, 1.0),
        end(false, 4, past - 1, -1.0),
        end(true, long_one, top, 1.0),
        end(true, long_one, top + wide, -1.0),
    ] {
        assert!(ends.contains(&wanted), "{wanted:?} of {ends:?}");
    }
    assert_eq!(ends.len(), 4, "{ends:?}");
    assert_eq!(city.field.looks_at(), looking);
    let all = city
        .now()
        .tile_rect_to_world(street.merge(piece(8, wide + 1)).merge(piece(10, wide)));
    assert_eq!(city.field.center(), all.center());
    let half = all.size.x().max(all.size.y()) / 2.0 + tuning::TILE_SIZE as f64;
    assert_eq!(city.field.half_extent(), half);
    city.look_at(Vec2::new(999.0, 999.0));
    assert_eq!(city.field.center(), all.center(), "the box stays");
    assert_eq!(city.field.looks_at(), Vec2::new(999.0, 999.0));
}

#[test]
fn a_new_field_lies_at_the_maps_corner_and_weighs_its_streets() {
    let map = crate::walkers::tests::bare_streets();
    let field = crate::walkers::Field::new(&map);
    assert!(!ports::CrowdField::weighs_walkers_uniformly(&field));
    assert_eq!(ports::CrowdField::center(&field), base::Vec2::ZERO);
    assert_eq!(ports::CrowdField::looks_at(&field), base::Vec2::ZERO);
    let half = ports::CrowdField::half_extent(&field);
    assert!(half > base::tuning::CROWD_FIELD_RADIUS, "grown at the edge");
    assert!(ports::CrowdField::well_inside(&field).has_area());
}
