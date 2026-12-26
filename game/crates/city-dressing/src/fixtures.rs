//! The city's fixtures: the lamps of the crossings and the sides, the traffic and walk lights, and the street trees and
//! spot things that the other modules place. Replaces `src/city/street_fixture_plan.gd` and
//! `CityFixtures.laid_for()`.

use crate::{spots, trees};
use base::hash::hash_text;
use base::{Cell, OrderedSet, Random, Rect, SideId, StreetId, StreetSide, TileType, Vec2, words};
use facts::map::fixtures::CityFixtures;
use facts::map::marks_and_lights::TrafficSignals;
use facts::map::street_network::StreetNetwork;
use facts::{CityNow, WorldMap};
use ports::LessonRoutes;
use rows::day_spec::TutorialWalk;
use rows::fixture::{Fixture, Kind};
use rows::{PictureSizes, fixture_kinds};
use std::collections::BTreeSet;

const CORNERS: [Cell; 4] = [
    Cell::new(0, 0),
    Cell::new(1, 0),
    Cell::new(0, 1),
    Cell::new(1, 1),
];
const SHARE_WITH_A_LAMP: f64 = 0.25;
const LAMPS_TILE: i64 = 4;
const MOST_SHIFT: i64 = 6;

/// Every fixture of the city as the game lays them (`fixture_kinds::laid()`), for the finished draft. The lessons'
/// walks keep their corners free of lamps.
pub fn fixtures_for(
    city: CityNow<'_>,
    lessons: &dyn LessonRoutes,
    sizes: &PictureSizes,
) -> CityFixtures {
    with_corners_walked(city, &corners_of_the_first_walks(lessons), sizes)
}

/// The same, with the tiles the first walks go round given.
fn with_corners_walked(
    city: CityNow<'_>,
    walked: &OrderedSet<Cell>,
    sizes: &PictureSizes,
) -> CityFixtures {
    let kinds = fixture_kinds::laid();
    let planted = trees::planted(city, sizes);
    let mut standing = Vec::new();
    if kinds.contains(&Kind::StreetTree) {
        standing.extend(planted.iter().cloned());
    }
    standing.extend(laid_on(city, walked, &planted, &kinds));
    CityFixtures::new(&standing, city.grid())
}

fn laid_on(
    city: CityNow<'_>,
    walked: &OrderedSet<Cell>,
    planted: &[Fixture],
    kinds: &[Kind],
) -> Vec<Fixture> {
    let mut found = Vec::new();
    if trees::has_recipe_dawn_ground(city) {
        return found;
    }
    if kinds.contains(&Kind::StreetLamp) {
        found.extend(lamps_at_crossings(city, walked));
    }
    if kinds.contains(&Kind::TrafficLight) {
        found.extend(traffic_lights(city));
    }
    if kinds.contains(&Kind::WalkLight) {
        found.extend(walk_lights(city));
    }
    let at_a_crossing = |kind: &Kind| {
        matches!(
            *kind,
            Kind::StreetTree | Kind::StreetLamp | Kind::TrafficLight | Kind::WalkLight
        )
    };
    if !kinds.iter().all(at_a_crossing) {
        found.extend(
            along_the_sides(city, planted)
                .into_iter()
                .filter(|fixture| kinds.contains(&fixture.kind())),
        );
    }
    found
}

/// Lamps along the main road, what stands in the spots of the ordinary sides, and a lamp on a side with neither.
fn along_the_sides(city: CityNow<'_>, planted: &[Fixture]) -> Vec<Fixture> {
    let map = city.map;
    let mut found = Vec::new();
    let opened = spots::openings(city);
    for side in sides(city, base::StreetKind::Main) {
        add_a_lamp(city, &side, 1.0, &opened, &mut found);
    }
    let mut taken: BTreeSet<SideId> = BTreeSet::new();
    for tree in planted {
        let street = tree.street();
        let section = map.lattice().streets(street.runs_up);
        let along = if street.runs_up {
            tree.tile().x
        } else {
            tree.tile().y
        };
        taken.insert(SideId {
            street,
            curb_lane: section.offset_at(i64::from(along)) as i32,
        });
    }
    let sides = sides(city, base::StreetKind::Ordinary);
    let lessons = lesson_streets(city);
    let open_to_spots: Vec<StreetSide> = sides
        .iter()
        .filter(|side| !lessons.contains(&side.street()))
        .cloned()
        .collect();
    let spotted = spots::laid_on(city, &open_to_spots, &taken);
    for fixture in &spotted {
        let side = fixture.side().expect("a thing in a spot is on a side");
        taken.insert(side.identity());
    }
    found.extend(spotted);
    for side in &sides {
        if !taken.contains(&side.identity()) {
            add_a_lamp(city, side, SHARE_WITH_A_LAMP, &opened, &mut found);
        }
    }
    found
}

/// Both sides of every street of this kind that is sidewalk and of this kind from end to end, but her own.
fn sides(city: CityNow<'_>, kind: base::StreetKind) -> Vec<StreetSide> {
    let map = city.map;
    let home = map.home_tile_rect();
    let her_own = home
        .has_area()
        .then(|| {
            map.street_network()
                .segment_containing(Cell::new(home.position.x, home.end().y))
        })
        .flatten()
        .map(|segment| segment.key());
    let mut found = Vec::new();
    for segment in map.street_segments() {
        if her_own == Some(segment.key()) {
            continue;
        }
        let lanes = segment.section(map.lattice()).curb_lanes();
        let mut both = Vec::new();
        for &lane in lanes {
            let side = StreetSide::new(map.lattice(), segment.key(), lane);
            let tiles = side.tiles();
            let ends = [tiles.position, tiles.end() - Cell::new(1, 1)];
            if ends
                .iter()
                .all(|&tile| map.street_kind_at(side.runs_up(), tile) == kind)
                && map
                    .rect_tiles(tiles)
                    .into_iter()
                    .all(|tile| city.tile_at(tile) == TileType::Sidewalk)
            {
                both.push(side);
            }
        }
        if both.len() == lanes.len() {
            found.extend(both);
        }
    }
    found
}

fn lesson_streets(city: CityNow<'_>) -> BTreeSet<StreetId> {
    let mut found = BTreeSet::new();
    if let Some(ground) = city.map.tutorial_ground() {
        for walk in ground.walks() {
            found.extend(walk.lesson_street_keys());
        }
    }
    found
}

fn traffic_lights(city: CityNow<'_>) -> Vec<Fixture> {
    let map = city.map;
    let mut found = Vec::new();
    for head in TrafficSignals::new(map).heads() {
        let tile = city.world_to_tile(head.place());
        let Some(segment) = map.street_network().segment_containing(tile) else {
            continue;
        };
        let into = map.lattice().offsets_at(tile);
        let offset = if segment.is_horizontal() {
            into.y
        } else {
            into.x
        };
        let side = StreetSide::new(map.lattice(), segment.key(), i64::from(offset));
        let size = row_of(Kind::TrafficLight).foot(side.runs_up());
        let heading = head.heading();
        found.push(Fixture::on_a_side(
            Kind::TrafficLight,
            Rect::at(head.place() - size * 0.5, size),
            &side,
            -Cell::new(heading.x() as i32, heading.y() as i32),
        ));
    }
    found
}

fn walk_lights(city: CityNow<'_>) -> Vec<Fixture> {
    let map = city.map;
    let mut found = Vec::new();
    let signals = TrafficSignals::new(map);
    for y in 0..StreetNetwork::junction_count().y {
        let junction = Cell::new(map.main_road_corridor() as i32, y);
        if !signals.has_lights(junction) {
            continue;
        }
        for corner in CORNERS {
            let at = place_at(city, junction, corner, Kind::WalkLight);
            let tile = city.world_to_tile(at);
            if city.tile_at(tile) == TileType::Sidewalk {
                let facing = Cell::new(-outward(corner).x, 0);
                found.push(Fixture::in_a_crossing(Kind::WalkLight, at, tile, facing));
            }
        }
    }
    found
}

fn row_of(kind: Kind) -> fixture_kinds::Row {
    fixture_kinds::of(kind).expect("every kind here has a row")
}

/// One side lamp at one end of a side, where its roll falls under `share` and an end is clear.
fn add_a_lamp(
    city: CityNow<'_>,
    side: &StreetSide,
    share: f64,
    opened: &[base::CellRect],
    found: &mut Vec<Fixture>,
) {
    let name = format!(
        "fixture_side_lamp:{}:{}:{}",
        city.map.city_seed(),
        words::street(side.street()),
        side.lane()
    );
    let mut draws = Random::new(hash_text(&name));
    if draws.randf() >= share {
        return;
    }
    let row = row_of(Kind::SideLamp);
    let size = row.foot(side.runs_up());
    let long = if side.runs_up() { size.y() } else { size.x() };
    let ends: Vec<Rect> = [false, true]
        .into_iter()
        .map(|far| side.stretch(far, LAMPS_TILE, 1))
        .filter(|&tile| spots::is_clear(side, tile, 0.0, opened))
        .collect();
    if ends.is_empty() {
        return;
    }
    let in_tile = ends[draws.randi_range(0, ends.len() as i64 - 1) as usize];
    let (low, high) = if side.runs_up() {
        (in_tile.position.y(), in_tile.end().y())
    } else {
        (in_tile.position.x(), in_tile.end().x())
    };
    let shift = draws.randi_range(0, MOST_SHIFT) as f64;
    let along = if in_tile == side.stretch(true, LAMPS_TILE, 1) {
        high - shift - long
    } else {
        low + shift
    };
    let foot = side.foot_at(along, size, row.behind_the_road(side.runs_up()));
    found.push(Fixture::on_a_side(
        Kind::SideLamp,
        foot,
        side,
        side.toward_the_road(),
    ));
}

/// At most one lamp at each junction of two ordinary streets, on a corner between two of its arms that no first lesson
/// walks round.
fn lamps_at_crossings(city: CityNow<'_>, walked: &OrderedSet<Cell>) -> Vec<Fixture> {
    let mut found = Vec::new();
    let count = StreetNetwork::junction_count();
    for y in 0..count.y {
        for x in 0..count.x {
            let junction = Cell::new(x, y);
            if !is_ordinary(city, junction) {
                continue;
            }
            let corners = corners_for_a_lamp(city, junction, walked);
            if corners.is_empty() {
                continue;
            }
            let name = format!(
                "fixture_lamp:{}:{}",
                city.map.city_seed(),
                words::cell(junction)
            );
            let mut draws = Random::new(hash_text(&name));
            let corner = corners[draws.randi_range(0, corners.len() as i64 - 1) as usize];
            let over_the_road_up = draws.randi_range(0, 1) == 0;
            found.push(lamp_at(city, junction, corner, over_the_road_up));
        }
    }
    found
}

fn is_ordinary(city: CityNow<'_>, junction: Cell) -> bool {
    let map = city.map;
    let square = map.lattice().box_rect(junction);
    let ordinary = |vertical: bool, index: i32, along: i32| {
        map.street_kind(vertical, i64::from(index), i64::from(along)) == base::StreetKind::Ordinary
    };
    [square.position.y, square.end().y - 1]
        .into_iter()
        .all(|along| ordinary(true, junction.x, along))
        && [square.position.x, square.end().x - 1]
            .into_iter()
            .all(|along| ordinary(false, junction.y, along))
}

fn corners_for_a_lamp(city: CityNow<'_>, junction: Cell, walked: &OrderedSet<Cell>) -> Vec<Cell> {
    let map = city.map;
    let arms: Vec<Cell> = map
        .street_network()
        .at_junction(junction)
        .into_iter()
        .filter(|segment| map.has_street(segment.key()))
        .map(|segment| segment.other_end(junction) - junction)
        .collect();
    CORNERS
        .into_iter()
        .filter(|&corner| {
            let out = outward(corner);
            arms.contains(&Cell::new(out.x, 0))
                && arms.contains(&Cell::new(0, out.y))
                && !walked.has(&city.grid().tile_at(place_at(
                    city,
                    junction,
                    corner,
                    Kind::StreetLamp,
                )))
        })
        .collect()
}

fn corners_of_the_first_walks(lessons: &dyn LessonRoutes) -> OrderedSet<Cell> {
    let mut found = OrderedSet::new();
    for walk in [TutorialWalk::First, TutorialWalk::Second] {
        if let Some(route) = lessons.route_for(walk) {
            for tile in route.corners_of_the_line().iter() {
                found.insert(*tile);
            }
        }
    }
    found
}

fn lamp_at(city: CityNow<'_>, junction: Cell, corner: Cell, over_the_road_up: bool) -> Fixture {
    let at = place_at(city, junction, corner, Kind::StreetLamp);
    let inward = -outward(corner);
    let facing = if over_the_road_up {
        Cell::new(inward.x, 0)
    } else {
        Cell::new(0, inward.y)
    };
    Fixture::in_a_crossing(Kind::StreetLamp, at, city.grid().tile_at(at), facing)
}

fn place_at(city: CityNow<'_>, junction: Cell, corner: Cell, kind: Kind) -> Vec2 {
    let row = row_of(kind);
    let out = outward(corner);
    let reach =
        Vec2::new(row.behind_the_road(true), row.behind_the_road(false)) + row.foot(false) * 0.5;
    city.map.lattice().curb_corner(junction, corner)
        + Vec2::new(f64::from(out.x), f64::from(out.y)) * reach
}

fn outward(corner: Cell) -> Cell {
    corner * 2 - Cell::new(1, 1)
}

#[cfg(test)]
pub(crate) mod tests;
