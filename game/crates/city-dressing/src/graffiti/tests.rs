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

/// The first task sprays the walls nearest her door, and each later one the nearest wall that is left and others
/// wherever they come; two places are 12 tiles apart where the walls allow it.
#[test]
fn the_first_tags_are_the_nearest_to_her_door() {
    let line: Vec<Cell> = (0..100).map(|at| Cell::new(at * 12, 0)).collect();
    let mut starts = (BTreeSet::new(), BTreeSet::new());
    let mut shifts = BTreeSet::new();
    for seed in 0..40 {
        let places = GraffitiPlaces::of(&line, Cell::new(0, 0), &mut Random::new(seed));
        let tiles: Vec<i32> = places.positions.keys().map(|tile| tile.x / 12).collect();
        assert_eq!(
            tiles[..4],
            [0, 1, 2, 3],
            "none is dropped for being 12 apart"
        );
        assert_eq!(tiles[4], 4, "the next task's first is the nearest left");
        assert!(
            tiles[5..].iter().any(|&at| at > 40),
            "and its others are anywhere"
        );
        assert_ne!(tiles[..12], (0..12).collect::<Vec<_>>()[..]);
        starts.0.insert(places.looks[0].sign as i32);
        starts.1.insert(places.looks[0].picture);
        shifts.extend(places.looks.iter().map(|look| look.shift as i32));
    }
    assert_eq!(starts.0.len(), 3, "a run starts with any sign");
    assert_eq!(starts.1.len(), GRAFFITI_PAIRS.len(), "and any color");
    assert_eq!(shifts.into_iter().collect::<Vec<_>>(), [-2, -1, 0, 1, 2]);
}
