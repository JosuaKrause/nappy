//! The edge cut into stretches, and which of them the last gap may be.

use super::*;
use crate::rig::{PARK, drawn_city};
use facts::{CityNow, ParkFence};

fn cut(leave_out: Option<Cell>) -> (Line, Rect) {
    let map = drawn_city();
    let today = facts::Today::new(&map);
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let tiles = map.calm_area_rect(PARK);
    let area = city.tile_rect_to_world(tiles);
    let mut runs = ParkFence::fence(&map, PARK);
    runs.retain(
        |run| !matches!(run.closed(), Closed::Park(side) if Some(side.outward()) == leave_out),
    );
    (Line::cut(&city, tiles, area, &runs), area)
}

#[test]
fn the_edge_is_cut_clockwise_from_the_north_west_into_stretches_of_about_a_tile() {
    let (line, area) = cut(None);
    let size = line.rect.size;
    assert_eq!(line.rect, area.grow(-12.0));
    let across = (size.x() / 32.0).round() as usize;
    let down = (size.y() / 32.0).round() as usize;
    assert_eq!(line.stretches.len(), 2 * (across + down));
    assert_eq!(line.stretches[0].a, line.rect.position);
    assert_eq!(line.stretches[0].outward, Cell::UP);
    assert_eq!(line.stretches[across].outward, Cell::RIGHT);
    for pair in line.stretches.windows(2) {
        assert_eq!(pair[0].b, pair[1].a);
    }
    assert!((line.perimeter() - 2.0 * (size.x() + size.y())).abs() < 0.01);
    for stretch in &line.stretches {
        assert!(stretch.needed && !stretch.tiles.is_empty() && !stretch.taped);
    }
}

#[test]
fn a_side_with_no_way_in_needs_no_tape_and_is_never_the_gap() {
    let (line, _) = cut(Some(Cell::RIGHT));
    for stretch in &line.stretches {
        assert_eq!(stretch.needed, stretch.outward != Cell::RIGHT);
    }
    let needed = line.stretches.iter().filter(|s| s.needed).count();
    assert_eq!(line.needed_count(), needed);
    let found = line.candidates_nearest_first(line.rect.center());
    assert_eq!(found.len(), needed);
    assert!(found.iter().all(|&k| line.stretches[k].needed));
    assert!(!line.every_needed_is_taped());
    let mut line = line;
    for stretch in &mut line.stretches {
        stretch.taped = stretch.needed;
    }
    assert!(line.every_needed_is_taped());
}

#[test]
fn distances_round_the_line_and_the_boundary_nearest_one_count_across_the_start() {
    let (line, _) = cut(None);
    let corner = line.rect.position;
    let along_top = line.stretches[0].length();
    assert!((line.along(corner + Vec2::new(40.0, -9.0)) - 40.0).abs() < 0.01);
    assert_eq!(line.boundary_at(along_top), 1);
    assert_eq!(line.boundary_at(line.perimeter() - 1.0), 0);
    assert_eq!(line.boundary_at(-along_top), line.stretches.len() - 1);
}

#[test]
fn the_gap_is_two_stretches_where_the_one_before_is_on_the_same_side_and_nearest_her_comes_first() {
    let (line, _) = cut(None);
    // The first stretch of the north side has the west side's last before it.
    assert_eq!(line.gap_of(0), [0]);
    assert_eq!(
        line.gap_point(0),
        (line.stretches[0].a + line.stretches[0].b) * 0.5
    );
    assert_eq!(line.gap_of(3), [3, 2]);
    assert_eq!(line.gap_point(3), line.stretches[3].a);
    let her = line.gap_point(3) + Vec2::new(1.0, -5.0);
    let found = line.candidates_nearest_first(her);
    assert_eq!(found[0], 3);
    let far: Vec<f64> = found
        .iter()
        .map(|&k| her.distance_to(line.gap_point(k)))
        .collect();
    assert!(far.windows(2).all(|w| w[0] <= w[1]));
    // Level ones keep the line's order.
    let level = line.candidates_nearest_first(line.gap_point(3));
    assert_eq!(&level[1..3], [2, 4]);
}
