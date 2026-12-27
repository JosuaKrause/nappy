use super::*;
use crate::drawn_ground::{Ground, TILE, middle, tiles};
use base::CellRect;
use base::TileType;
use facts::CityDraft;

fn walker() -> Mover {
    Mover::on_foot(0.0)
}

fn wide(reach: f64) -> Mover {
    Mover::on_foot(reach)
}

fn goes(ground: &Ground, from: Vec2, by: Vec2, mover: Mover) -> Vec2 {
    Navigator::part_of_the_step(&ground.now(), from, by, mover)
}

/// Twelve tiles square with a wall down the sixth column.
fn walled() -> Ground {
    Ground::yard(12, 12, &[CellRect::new(5, 0, 1, 12)])
}

// --------------------------------------------------------------------------------------------------------- a step ---

#[test]
fn a_step_is_swept_so_a_long_frame_cannot_tunnel() {
    let ground = walled();
    let from = middle(4, 5);
    let across = Vec2::new(3.0 * TILE, 0.0);
    assert_eq!(goes(&ground, from, across, walker()), Vec2::ZERO);
    let slanted = Vec2::new(3.0 * TILE, 2.0 * TILE);
    assert_eq!(
        goes(&ground, from, slanted, walker()),
        Vec2::new(0.0, 2.0 * TILE),
        "it slides along the wall"
    );
    let open = Ground::yard(12, 12, &[]);
    assert_eq!(goes(&open, from, slanted, walker()), slanted);
}

#[test]
fn it_slides_along_the_larger_part_first_and_takes_the_other_where_that_is_shut() {
    // Shut on the right and below: a step down and to the right goes neither way but the one left open.
    let ground = Ground::yard(
        8,
        8,
        &[CellRect::new(4, 0, 1, 8), CellRect::new(0, 4, 8, 1)],
    );
    let at = middle(3, 3);
    assert_eq!(
        goes(&ground, at, Vec2::new(40.0, 20.0), walker()),
        Vec2::ZERO
    );
    assert_eq!(
        goes(&ground, at, Vec2::new(40.0, -20.0), walker()),
        Vec2::new(0.0, -20.0)
    );
    assert_eq!(
        goes(&ground, at, Vec2::new(-20.0, 40.0), walker()),
        Vec2::new(-20.0, 0.0)
    );
    // Both parts open and the whole not, round a corner: the larger is taken, of two as long the one across.
    let corner = Ground::yard(8, 8, &[CellRect::new(4, 4, 1, 1)]);
    let goes = |by: Vec2| goes(&corner, at, by, walker());
    assert_eq!(goes(Vec2::new(32.0, 33.0)), Vec2::new(0.0, 33.0));
    assert_eq!(goes(Vec2::new(33.0, 32.0)), Vec2::new(33.0, 0.0));
    assert_eq!(goes(Vec2::new(32.0, 32.0)), Vec2::new(32.0, 0.0));
}

#[test]
fn a_step_keeps_the_body_clear_of_what_it_walks_toward() {
    let ground = walled();
    let from = Vec2::new(5.0 * TILE - 12.0, middle(4, 5).y());
    let toward = Vec2::new(10.0, 0.0);
    assert_eq!(goes(&ground, from, toward, walker()), toward);
    assert_eq!(goes(&ground, from, toward, wide(9.0)), Vec2::ZERO);
    let along = Vec2::new(0.0, 10.0);
    assert_eq!(goes(&ground, from, along, wide(9.0)), along);
}

#[test]
fn however_wide_it_keeps_no_more_than_half_a_tile_less_a_px_clear() {
    let ground = walled();
    // 16 px short of the wall after its step: one that kept 16 px clear would touch it.
    let from = Vec2::new(5.0 * TILE - 26.0, middle(4, 5).y());
    let toward = Vec2::new(10.0, 0.0);
    assert_eq!(goes(&ground, from, toward, wide(30.0)), toward);
    let nearer = from + Vec2::new(1.5, 0.0);
    assert_eq!(goes(&ground, nearer, toward, wide(30.0)), Vec2::ZERO);
}

#[test]
fn one_standing_on_blocked_ground_walks_off_it_and_nobody_walks_on() {
    let mut ground = Ground::yard(12, 12, &[CellRect::new(8, 8, 1, 1)]);
    ground.body(&tiles(5, 5, 2, 1));
    let on = Vec2::new(TILE, 0.0);
    assert_eq!(
        goes(&ground, middle(5, 5), on, walker()),
        on,
        "across the rest of it"
    );
    assert_eq!(goes(&ground, middle(4, 5), on, walker()), Vec2::ZERO);
    assert_eq!(
        goes(&ground, middle(8, 8), on, walker()),
        on,
        "out of a building"
    );
    // Out of a body he is still stopped by the walls.
    ground.body(&tiles(7, 8, 1, 1));
    assert_eq!(goes(&ground, middle(7, 8), on, walker()), Vec2::ZERO);
}

/// Out of closed ground of the day the whole step is asked about the ground's own type alone, though clear ground and
/// more closed ground lie on the way.
#[test]
fn from_closed_ground_of_the_day_a_step_may_cross_more_of_it() {
    let mut ground = Ground::yard(12, 12, &[]);
    ground.today.seal_soft_tile(Cell::new(3, 5));
    ground.today.seal_soft_tile(Cell::new(5, 5));
    let on = Vec2::new(2.0 * TILE, 0.0);
    assert_eq!(goes(&ground, middle(3, 5), on, walker()), on);
    assert_eq!(goes(&ground, middle(1, 5), on, walker()), Vec2::ZERO);
}

#[test]
fn a_move_to_a_place_reached_lands_on_it_exactly() {
    let ground = walled();
    let from = Vec2::new(10.1, 10.7);
    let to = Vec2::new(20.3, 30.9);
    assert_eq!(Navigator.move_to(&ground.now(), from, to, walker()), to);
    let beyond = Vec2::new(8.0 * TILE, from.y());
    assert_eq!(
        Navigator.move_to(&ground.now(), from, beyond, walker()),
        from
    );
}

// ------------------------------------------------------------------------------------------- a walk down places ---

fn walk(ground: &Ground, from: Vec2, points: &[Vec2], distance: f64) -> Walked {
    Navigator.walk(&ground.now(), from, points, distance, walker())
}

#[test]
fn a_walk_drops_each_place_as_it_is_reached_and_says_what_is_left_of_it() {
    let ground = Ground::yard(12, 12, &[]);
    let from = Vec2::new(20.0, 20.0);
    let points = [
        Vec2::new(30.0, 20.0),
        Vec2::new(30.0, 40.0),
        Vec2::new(90.0, 40.0),
    ];
    let part = walk(&ground, from, &points, 15.0);
    assert_eq!(part.at, Vec2::new(30.0, 25.0));
    assert_eq!(part.left, points[1..]);
    assert_eq!((part.travelled, part.unwalked), (15.0, 0.0));
    assert_eq!((part.heading, part.toward), (Vec2::DOWN, Vec2::DOWN));
    assert!(!part.stopped);
    let further = walk(&ground, from, &points, 25.0);
    assert_eq!(
        further.at,
        Vec2::new(30.0, 35.0),
        "no further than it was given"
    );
    let whole = walk(&ground, from, &points, 200.0);
    assert_eq!(whole.at, points[2]);
    assert!(whole.left.is_empty());
    assert_eq!((whole.travelled, whole.unwalked), (90.0, 110.0));
    assert_eq!((whole.heading, whole.toward), (Vec2::ZERO, Vec2::RIGHT));
}

#[test]
fn a_walk_a_solid_shortens_slides_and_one_it_refuses_is_stopped() {
    let ground = walled();
    let from = middle(4, 5);
    let slid = walk(&ground, from, &[middle(7, 6)], 200.0);
    assert!(!slid.stopped);
    assert_eq!(slid.at, Vec2::new(from.x(), middle(7, 6).y()));
    assert_eq!((slid.travelled, slid.unwalked), (TILE, 0.0));
    assert_eq!(slid.left, [middle(7, 6)]);
    assert_eq!(slid.heading, (middle(7, 6) - from).normalized());
    // The same with less to walk than the place is away.
    let slid = walk(&ground, from, &[middle(7, 6)], 90.0);
    assert!(!slid.stopped && slid.at.x() == from.x() && slid.at.y() > from.y());
    assert_eq!(slid.unwalked, 0.0);
    let stopped = walk(&ground, from, &[middle(7, 5)], 200.0);
    assert!(stopped.stopped);
    assert_eq!((stopped.at, stopped.travelled), (from, 0.0));
    assert_eq!((stopped.unwalked, stopped.heading), (200.0, Vec2::RIGHT));
}

// -------------------------------------------------------------------------------------------------------- a way ---

fn way(ground: &Ground, from: Vec2, to: Vec2, mover: Mover, avoid: CellRect) -> Vec<Vec2> {
    let asked = PathAsk {
        from,
        to,
        mover,
        avoid,
        inner: CellRect::default(),
        near: 0.0,
    };
    Navigator.path(&ground.now(), &asked)
}

fn direct(ground: &Ground, from: Vec2, to: Vec2) -> Vec<Vec2> {
    way(ground, from, to, walker(), CellRect::default())
}

#[test]
fn a_way_is_tile_middles_in_square_steps_and_ends_at_the_place_asked() {
    let ground = Ground::yard(12, 12, &[]);
    let to = middle(5, 2) + Vec2::new(7.0, -3.0);
    let found = direct(&ground, middle(2, 2), to);
    assert_eq!(found, [middle(3, 2), middle(4, 2), to]);
    assert!(direct(&ground, middle(2, 2), middle(2, 2) + Vec2::new(4.0, 0.0)).is_empty());
}

/// Of two ways of one length the one is taken whose tiles come first looking up, right, down and left.
#[test]
fn of_two_ways_of_one_length_up_is_tried_first_then_right_down_and_left() {
    let ground = Ground::yard(12, 12, &[]);
    let at = middle(5, 5);
    assert_eq!(direct(&ground, at, middle(6, 4))[0], middle(5, 4));
    assert_eq!(direct(&ground, at, middle(6, 6))[0], middle(6, 5));
    assert_eq!(direct(&ground, at, middle(4, 6))[0], middle(5, 6));
    assert_eq!(direct(&ground, at, middle(4, 4))[0], middle(5, 4));
}

#[test]
fn a_way_goes_round_what_stands_and_what_is_avoided_and_is_empty_where_none_leads() {
    let mut ground = Ground::yard(12, 12, &[]);
    ground.body(&tiles(6, 0, 1, 11));
    let found = direct(&ground, middle(3, 5), middle(9, 5));
    assert!(found.contains(&middle(6, 11)), "round the end of it");
    assert_eq!(found.len(), 18);
    let avoid = CellRect::new(6, 11, 1, 1);
    assert!(way(&ground, middle(3, 5), middle(9, 5), walker(), avoid).is_empty());
    ground.body(&tiles(6, 11, 1, 1));
    assert!(direct(&ground, middle(3, 5), middle(9, 5)).is_empty());
}

#[test]
fn a_way_near_enough_ends_beside_the_place_asked() {
    let ground = Ground::yard(12, 12, &[]);
    let asked = PathAsk {
        from: middle(2, 5),
        to: middle(8, 5),
        mover: walker(),
        avoid: CellRect::default(),
        inner: CellRect::default(),
        near: 2.0 * TILE,
    };
    let found = Navigator.path(&ground.now(), &asked);
    assert_eq!(found.last(), Some(&middle(6, 5)));
    let avoid = CellRect::new(0, 0, 1, 1);
    let with_no_edge_row = PathAsk {
        avoid,
        inner: avoid,
        ..asked
    };
    assert_eq!(Navigator.path(&ground.now(), &with_no_edge_row), found);
}

/// A way is given up after so many tiles looked at, several times the tiles in her view.
#[test]
fn a_search_looks_no_further_than_its_limit() {
    let ground = Ground::yard(200, 25, &[]);
    assert!(!direct(&ground, middle(1, 12), middle(70, 12)).is_empty());
    assert!(direct(&ground, middle(1, 12), middle(190, 12)).is_empty());
}

/// A yard 40 by 24 with a rect in its middle that the way keeps off, from its left to its right.
const FROM: (i32, i32) = (8, 12);
const TO: (i32, i32) = (23, 12);
const PARK: CellRect = CellRect::new(10, 8, 12, 8);

fn round(ground: &Ground, avoid: CellRect, inner: CellRect) -> Vec<Vec2> {
    let asked = PathAsk {
        from: middle(FROM.0, FROM.1),
        to: middle(TO.0, TO.1),
        mover: walker(),
        avoid,
        inner,
        near: 0.0,
    };
    Navigator.path(&ground.now(), &asked)
}

/// The way outside is eight tiles longer than straight and the way along the edge row six, two apart, well within
/// the slack.
#[test]
fn the_way_outside_is_taken_while_it_is_little_longer_than_the_edge_rows() {
    let ground = Ground::yard(40, 24, &[]);
    let inner = PARK.grow(-1);
    let outside = round(&ground, PARK, CellRect::default());
    let by_the_edge = round(&ground, inner, CellRect::default());
    let extra = length_of(&outside) - length_of(&by_the_edge);
    assert!(extra > 0.0 && extra <= PathAsk::EDGE_ROW_SLACK);
    assert_eq!(round(&ground, PARK, inner), outside);
    assert_eq!(
        round(&ground, PARK, PARK),
        outside,
        "no edge row apart from the rect"
    );
}

/// The rect 4 or 5 tiles further toward one end than the other: the way outside is as much longer as the edge row's
/// by twice the depth of the ring left to it.
#[test]
fn a_way_outside_longer_by_more_than_the_slack_gives_way_to_the_edge_row() {
    let ground = Ground::yard(40, 24, &[]);
    let avoid = CellRect::new(10, 6, 12, 14);
    for (kept, takes_outside) in [(2, true), (3, false)] {
        let inner = CellRect::new(10 + kept, 6 + kept, 12 - 2 * kept, 14 - 2 * kept);
        let outside = round(&ground, avoid, CellRect::default());
        let by_the_edge = round(&ground, inner, CellRect::default());
        let extra = length_of(&outside) - length_of(&by_the_edge);
        assert_eq!(extra <= PathAsk::EDGE_ROW_SLACK, takes_outside, "{extra}");
        assert_eq!(
            round(&ground, avoid, inner),
            if takes_outside { outside } else { by_the_edge }
        );
    }
}

#[test]
fn where_no_way_goes_outside_the_edge_rows_is_given() {
    let ground = Ground::yard(40, 24, &[]);
    let across = CellRect::new(10, 0, 12, 24);
    let inner = across.grow(-1);
    assert!(round(&ground, across, CellRect::default()).is_empty());
    let by_the_edge = round(&ground, inner, CellRect::default());
    assert!(!by_the_edge.is_empty());
    assert_eq!(round(&ground, across, inner), by_the_edge);
}

/// A bound of a way's own length keeps it, though its last leg is half a tile and its points are one and a half more
/// than its tiles of length.
#[test]
fn a_search_bounded_in_steps_keeps_a_way_within_them() {
    let ground = Ground::yard(40, 24, &[]);
    let asked = PathAsk {
        from: middle(2, 2),
        to: Vec2::new(10.0 * TILE, 2.5 * TILE),
        mover: walker(),
        avoid: CellRect::default(),
        inner: CellRect::default(),
        near: 0.0,
    };
    let whole = Navigator.path(&ground.now(), &asked);
    assert_eq!(whole.len(), 8);
    let bounded =
        |deepest| Navigator::path_to(&ground.now(), &asked, asked.avoid, 0.0, Some(deepest));
    assert_eq!(bounded(8), whole);
    assert!(bounded(7).is_empty());
}

// ------------------------------------------------------------------------------------------------------ a way out ---

#[test]
fn a_way_out_ends_on_the_first_tile_far_enough_from_her() {
    let ground = Ground::yard(20, 20, &[]);
    let (from, her) = (middle(5, 5), middle(4, 5));
    let out = |beyond| {
        Navigator.way_out(
            &ground.now(),
            from,
            her,
            beyond,
            walker(),
            CellRect::default(),
        )
    };
    let end = out(3.0 * TILE).last().copied().expect("there is a way");
    assert!(end.distance_to(her) > 4.0 * TILE);
    assert_eq!(out(3.0 * TILE).len(), 4);
    let barred = Navigator.way_out(
        &ground.now(),
        from,
        her,
        3.0 * TILE,
        walker(),
        CellRect::new(0, 0, 20, 5),
    );
    assert!(barred.iter().all(|place| place.y() >= 5.0 * TILE));
}

// ------------------------------------------------------------------------------------------------- a line, a chase ---

#[test]
fn a_clear_line_asks_the_tiles_in_it_but_for_the_movers_own() {
    let mut ground = Ground::yard(12, 12, &[]);
    ground.body(&tiles(5, 5, 2, 1));
    let (from, to) = (middle(3, 5), middle(9, 5));
    let clear = |own: &[Cell]| Navigator.clear_line(&ground.now(), from, to, walker(), own);
    assert!(!clear(&[]));
    assert!(clear(&tiles(5, 5, 2, 1)));
}

#[test]
fn a_way_is_open_as_far_as_its_end_and_no_further() {
    let ground = Ground::yard(12, 12, &[CellRect::new(6, 0, 6, 12)]);
    let open = |from: Vec2, to: Vec2| Navigator.is_open_way(&ground.now(), from, to, wide(7.0));
    for gap in 0..=40 {
        let start = Vec2::new(6.0 * TILE - 0.5 * f64::from(gap + 1), middle(2, 5).y());
        for length in [0.5, 1.0, 3.0, 9.0, 33.0, 100.0] {
            for way in [Vec2::RIGHT, Vec2::LEFT] {
                let end = start + way * length;
                let walkable = end.x() < 6.0 * TILE && end.x() > 0.0;
                assert_eq!(open(start, end), walkable, "{gap} {length} {way:?}");
            }
        }
    }
    assert!(
        !open(middle(6, 5), middle(2, 5)),
        "a way that starts inside a building"
    );
    let mut ground = Ground::yard(12, 12, &[]);
    ground.body(&tiles(5, 5, 1, 1));
    let out = Navigator.is_open_way(&ground.now(), middle(5, 5), middle(9, 5), walker());
    assert!(
        !out,
        "nor one that starts in a body, though he may walk out of it"
    );
}

#[test]
fn a_chase_slides_round_a_wall_met_at_a_slant_and_not_one_met_square_on() {
    let her = middle(20, 10);
    let from = her + Vec2::new(-120.0, 200.0);
    let reaches = |ground: &Ground, from: Vec2, limit: f64, avoid: &[Cell]| {
        Navigator.reaches(&ground.now(), from, her, wide(9.0), limit, avoid)
    };
    let open = Ground::yard(40, 20, &[]);
    assert!(reaches(&open, from, 400.0, &[]));
    assert!(!reaches(&open, from, 180.0, &[]));
    assert!(reaches(&open, from, 240.0, &[]));
    assert!(
        !reaches(&open, from, 100.0, &[]),
        "not within less ground than that"
    );
    let short = Ground::yard(40, 20, &[CellRect::new(15, 13, 4, 1)]);
    assert!(
        !short
            .now()
            .clear_line(from, her, Some(walker()), &Default::default())
    );
    assert!(reaches(&short, from, 400.0, &[]));
    let long = Ground::yard(40, 20, &[CellRect::new(12, 13, 16, 1)]);
    assert!(!reaches(&long, her + Vec2::new(0.0, 200.0), 400.0, &[]));
    let under = her + Vec2::new(0.0, 200.0);
    assert!(!reaches(&open, under, 400.0, &[Cell::new(20, 13)]));
    assert!(reaches(&open, under, 400.0, &[Cell::new(21, 13)]));
}

// -------------------------------------------------------------------------------------------------------- a route ---

#[test]
fn a_route_is_cut_where_a_solid_stands() {
    let mut ground = Ground::yard(12, 12, &[]);
    ground.body(&tiles(6, 5, 1, 1));
    let cat = wide(7.0);
    let route = [middle(1, 5), middle(10, 5), middle(10, 9)];
    let cut = Navigator.trim(&ground.now(), &route, cat);
    assert_eq!(cut.len(), 2);
    assert!(
        cut[1].x() < 6.0 * TILE - 7.0 + 0.01 && cut[1].x() > 6.0 * TILE - 9.0,
        "{cut:?}"
    );
    assert!(!Navigator.keeps_whole(&ground.now(), &route, cat));
    let shut_at_once = [Vec2::new(6.0 * TILE - 7.0, route[0].y()), middle(10, 5)];
    let kept = Navigator.trim(&ground.now(), &shut_at_once, cat);
    assert_eq!(kept, shut_at_once[..1], "nothing of the leg is left");
    assert!(!Navigator.keeps_whole(&ground.now(), &shut_at_once, cat));
    let inside = [middle(6, 5), middle(10, 5)];
    assert!(Navigator.trim(&ground.now(), &inside, cat).is_empty());
    assert!(!Navigator.keeps_whole(&ground.now(), &inside, cat));
}

/// What `keeps_whole()` answers is whether `trim()` hands the whole route back, at each half px from a wall.
#[test]
fn a_route_is_kept_whole_exactly_where_trim_keeps_it_whole() {
    let ground = Ground::yard(12, 12, &[CellRect::new(6, 0, 6, 12)]);
    let cat = wide(7.0);
    let (mut whole, mut cut) = (0, 0);
    for gap in 0..=40 {
        let start = Vec2::new(6.0 * TILE - 0.5 * f64::from(gap + 1), middle(2, 5).y());
        for length in [0.5, 3.0, 9.0, 33.0, 100.0] {
            let right = start + Vec2::RIGHT * length;
            let routes = [
                vec![start, right],
                vec![
                    start + Vec2::LEFT * 50.0,
                    start,
                    start + Vec2::DOWN * length,
                ],
                vec![start + Vec2::LEFT * 50.0, right, right + Vec2::DOWN * 40.0],
                vec![start + Vec2::LEFT * 50.0, start + Vec2::LEFT * 20.0, right],
            ];
            for route in routes {
                let trimmed = Navigator.trim(&ground.now(), &route, cat);
                let by_trim = trimmed.len() == route.len()
                    && trimmed
                        .last()
                        .is_some_and(|end| end.is_equal_approx(route[route.len() - 1]));
                let kept = Navigator.keeps_whole(&ground.now(), &route, cat);
                assert_eq!(kept, by_trim, "{route:?}");
                if by_trim {
                    whole += 1;
                } else {
                    cut += 1;
                }
            }
        }
    }
    assert!(whole > 100 && cut > 100, "{whole} {cut}");
    assert!(Navigator.keeps_whole(&ground.now(), &[], cat));
    assert!(Navigator.trim(&ground.now(), &[], cat).is_empty());
    assert!(Navigator.keeps_whole(&ground.now(), &[middle(2, 5)], cat));
}

// ---------------------------------------------------------------------------------------------- with no ground ---

#[test]
fn over_open_ground_everything_is_open() {
    let open = facts::OpenGround::new(base::GroundRule::shipped());
    let (from, far) = (Vec2::ZERO, Vec2::ONE * 500.0);
    assert_eq!(Navigator::part_of_the_step(&open, from, far, walker()), far);
    assert!(Navigator.is_open_way(&open, from, far, walker()));
    assert_eq!(Navigator.trim(&open, &[from, far], walker()), [from, far]);
    assert!(Navigator.keeps_whole(&open, &[from, far], walker()));
    let asked = PathAsk {
        from,
        to: far,
        mover: walker(),
        avoid: CellRect::default(),
        inner: CellRect::default(),
        near: 0.0,
    };
    assert_eq!(Navigator.path(&open, &asked), [far]);
    assert!(
        Navigator
            .way_out(&open, from, from, 10.0, walker(), CellRect::default())
            .is_empty()
    );
}

/// What each mover is stopped by is what it names, through the navigator as through the map.
#[test]
fn a_car_keeps_to_street_ground_and_a_figure_does_not() {
    let mut draft = CityDraft::drawn(&crate::drawn_ground::lattice(), &["....,,.."; 3])
        .expect("it is well drawn");
    draft.set_tile(Cell::new(1, 1), TileType::Road);
    let map = draft.finish();
    let now = facts::CityNow {
        map: &map,
        today: &facts::Today::new(&map),
    };
    let car = Mover::vehicle(0.0);
    assert!(Navigator.passable_at(&now, middle(1, 1), car));
    assert!(!Navigator.passable_at(&now, middle(4, 1), car));
    assert!(Navigator.passable_at(&now, middle(4, 1), walker()));
}

/// Who asks for a step is told where the mover comes to, and not how far that is: the crowd puts a pushed walker there.
#[test]
fn a_step_answers_the_place_it_ends_at() {
    let lattice = base::StreetLattice::new(&base::CitySizes::of_the_game(), None);
    let open = facts::OpenGround::new(lattice.ground_rule());
    let (from, by) = (Vec2::new(500.0, 300.0), Vec2::new(-3.0, 4.0));
    assert_eq!(
        Navigator.step(&open, from, by, walker()),
        Vec2::new(497.0, 304.0)
    );
}
