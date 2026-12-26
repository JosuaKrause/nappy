use super::*;

/// A grid of places, far enough apart and near enough to fill the run's tags.
fn places(seed: i64) -> GraffitiPlaces {
    let cells: Vec<Cell> = (0..100)
        .map(|at| Cell::new((at % 10) * 13, (at / 10) * 13))
        .collect();
    let mut near = cells.clone();
    near.extend(cells.iter().map(|&cell| cell + Cell::new(3, 3)));
    GraffitiPlaces::of(&near, Cell::new(0, 0), &mut Random::new(seed))
}

#[test]
fn the_tags_are_far_apart_and_their_number_follows_the_tasks() {
    let places = places(5);
    let tiles: Vec<Cell> = places.positions.keys().copied().collect();
    assert_eq!(tiles.len(), 32, "the last step of the table");
    for (i, a) in tiles.iter().enumerate() {
        for b in &tiles[i + 1..] {
            assert!(
                (a.x - b.x).abs().max((a.y - b.y).abs()) >= SPACING,
                "{a:?} {b:?}"
            );
        }
    }
    let mut tags = Graffiti::new(places);
    for (progress, standing) in [(-1, 0), (0, 0), (1, 4), (8, 32), (9, 32)] {
        tags.count_the_tasks(progress);
        assert_eq!(tags.standing(), standing, "after {progress} tasks");
    }
    tags.count_the_tasks(1);
    assert!(tags.tag_at(tiles[3]).is_some());
    assert!(tags.tag_at(tiles[4]).is_none(), "not sprayed yet");
    assert!(tags.has_a_place_at(tiles[4]));
}

#[test]
fn neighbors_in_the_order_differ_and_every_second_group_keeps_its_wall_bare() {
    let tags = Graffiti::new(places(9));
    let looks = &tags.places.looks;
    for pair in looks.windows(2) {
        assert_ne!(pair[0].sign, pair[1].sign);
        assert_ne!(pair[0].picture, pair[1].picture);
    }
    assert!(
        looks
            .iter()
            .all(|look| look.shift.abs() <= MOST_SHIFT as f64)
    );
    let bare: Vec<bool> = tags
        .places
        .positions
        .keys()
        .take(8)
        .map(|&tile| tags.keeps_bare(tile))
        .collect();
    assert_eq!(bare, [true, false, true, false, false, true, false, true]);
}
