//! The rules of the smoke over a front, on hand-made fronts and a strip of made-up pictures.

use super::*;
use crate::vehicles_and_barriers::FireLook;
use base::Cell;
use paint::{DrawList, FakePictures, Look, PictureNow, Pictures};
use ports::EventSeen;
use rows::city_kit;

fn strip() -> FakePictures {
    let named = |frame| (picture_name(frame), Vec2::new(160.0, 128.0));
    FakePictures((0..kit_fire::FRAMES).map(named).collect())
}

/// A front with its foot at (1000, 500), one window at (60, -40) on its one floor and open wall from 0 to 200.
fn front() -> FrontParts {
    FrontParts {
        foot: Vec2::new(1000.0, 500.0),
        head: -96.0,
        windows: vec![(Cell::new(0, 0), Vec2::new(60.0, -40.0))],
        open_wall: vec![(0.0, 200.0)],
        ..FrontParts::default()
    }
}

/// A piece of smoke: its picture, where the whole of it lies and its corners.
type Piece = (String, Rect, Vec<(Vec2, f32)>);

/// Each piece of smoke of a fire `age` seconds old.
fn smoke(front: FrontParts, age: f64) -> Vec<Piece> {
    let pictures = strip();
    let mut seen: EventSeen = crate::tests::seen("burning_building");
    seen.age = age;
    seen.place = front.foot;
    seen.place_before = front.foot;
    seen.front = Some(std::rc::Rc::new(front));
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view: Rect::new(0.0, 0.0, 3000.0, 3000.0),
        ..PictureNow::default()
    });
    FireLook.draw(&seen, 1.0, &pictures, &mut list);
    list.drawn()
        .iter()
        .filter_map(|drawn| match &drawn.what {
            Shape::Faded {
                picture,
                whole,
                corners,
            } => {
                assert_eq!(drawn.feet, 501.0, "sorted just before the wall");
                Some((pictures.name(*picture).to_owned(), *whole, corners.clone()))
            }
            _ => None,
        })
        .collect()
}

#[test]
fn a_column_stands_on_the_head_of_an_opening_that_burns_and_fades_at_both_sides() {
    let heads = burning_heads(&front());
    assert!(!heads.is_empty(), "a window has a head");
    let pieces = smoke(front(), 0.0);
    let all: Vec<(Vec2, f32)> = pieces.iter().flat_map(|piece| piece.2.clone()).collect();
    let lowest = all
        .iter()
        .map(|corner| corner.0.y())
        .fold(f64::MIN, f64::max);
    let highest = all
        .iter()
        .map(|corner| corner.0.y())
        .fold(f64::MAX, f64::min);
    // The foot is at the opening's head, and the column rises the strip's height from 120 px over it.
    let head = 500.0 + heads[0].y();
    assert_eq!(highest, head - 120.0);
    assert_eq!(lowest, head + 8.0);
    // At the foot it is no wider than the opening and its stone, faded to nothing at both sides.
    let at_foot: Vec<(f64, f32)> = all
        .iter()
        .filter(|corner| corner.0.y() == lowest)
        .map(|corner| (corner.0.x() - 1000.0 - heads[0].x(), corner.1))
        .collect();
    let west = at_foot
        .iter()
        .map(|corner| corner.0)
        .fold(f64::MAX, f64::min);
    let east = at_foot
        .iter()
        .map(|corner| corner.0)
        .fold(f64::MIN, f64::max);
    // Eight px under the head the lean has moved it 8 * 0.22 to the west.
    assert!((west - (-26.0 - 8.0 * 0.22)).abs() < 1e-3, "{west}");
    assert!((east - (26.0 - 8.0 * 0.22)).abs() < 1e-3, "{east}");
    for &(x, share) in &at_foot {
        let is_edge = (x - west).abs() < 1e-3 || (x - east).abs() < 1e-3;
        assert!(!is_edge || share < 1e-5, "{x} {share}");
    }
}

#[test]
fn it_leans_east_as_it_rises_and_is_as_wide_as_a_bay_over_the_ledge() {
    let heads = burning_heads(&front());
    let pieces = smoke(front(), 0.0);
    let top = 500.0 + heads[0].y() - 120.0;
    let at_top: Vec<f64> = pieces
        .iter()
        .flat_map(|piece| piece.2.clone())
        .filter(|corner| corner.0.y() == top)
        .map(|corner| corner.0.x() - 1000.0 - heads[0].x())
        .collect();
    let west = at_top.iter().copied().fold(f64::MAX, f64::min);
    let east = at_top.iter().copied().fold(f64::MIN, f64::max);
    assert!((west - (-39.0 + 120.0 * 0.22)).abs() < 1e-3, "{west}");
    assert!((east - (39.0 + 120.0 * 0.22)).abs() < 1e-3, "{east}");
}

#[test]
fn no_smoke_begins_over_another_building_and_none_where_nothing_burns_or_no_wall_shows() {
    let mut narrow = front();
    let head = burning_heads(&narrow)[0];
    narrow.open_wall = vec![(head.x() - 10.0, head.x() + 20.0)];
    let at_top: Vec<f64> = smoke(narrow.clone(), 0.0)
        .iter()
        .flat_map(|piece| piece.2.clone())
        .filter(|corner| corner.0.y() == 500.0 + head.y() - 120.0)
        .map(|corner| corner.0.x() - 1000.0 - head.x())
        .collect();
    let west = at_top.iter().copied().fold(f64::MAX, f64::min);
    let east = at_top.iter().copied().fold(f64::MIN, f64::max);
    // The wall's west end less the lean over the ledge, its east end less what the lean is given.
    assert!(
        (west - (-10.0 - 0.22 * 18.0 + 120.0 * 0.22)).abs() < 1e-3,
        "{west}"
    );
    assert!((east - (20.0 - 14.0 + 120.0 * 0.22)).abs() < 1e-3, "{east}");
    narrow.open_wall = vec![(head.x() + 1.0, head.x() + 90.0)];
    assert!(
        smoke(narrow.clone(), 0.0).is_empty(),
        "the head is not in it"
    );
    narrow.open_wall = vec![(head.x() - 90.0, head.x())];
    assert!(
        smoke(narrow.clone(), 0.0).is_empty(),
        "the head is at its end"
    );
    let mut kept = front();
    kept.kept_from_fire = vec![Cell::new(0, 0)];
    assert!(smoke(kept, 0.0).is_empty());
}

#[test]
fn a_floor_under_the_wall_s_head_gives_none_and_each_column_rolls_apart_at_half_the_flames_pace() {
    let mut low = front();
    low.windows = vec![(Cell::new(0, 0), Vec2::new(60.0, -10.0))];
    assert!(smoke(low, 0.0).is_empty(), "a floor below the top one");
    let mut two = front();
    two.windows.push((Cell::new(1, 0), Vec2::new(140.0, -40.0)));
    let names = |age: f64| {
        let mut all: Vec<String> = smoke(two.clone(), age).into_iter().map(|p| p.0).collect();
        all.sort();
        all.dedup();
        all
    };
    assert_eq!(names(0.0), [picture_name(0), picture_name(3)]);
    assert_eq!(names(0.15), [picture_name(0), picture_name(3)]);
    assert_eq!(names(0.2), [picture_name(1), picture_name(4)]);
    assert_eq!(
        names(1.6),
        [picture_name(0), picture_name(3)],
        "the loop of eight"
    );
}

#[test]
fn a_strip_that_ends_within_a_column_is_begun_again_beside_itself() {
    // The second column's foot is near the strip's east end, which its lean crosses.
    let mut two = front();
    two.windows.push((Cell::new(1, 0), Vec2::new(140.0, -40.0)));
    let pieces = smoke(two, 0.0);
    let second: Vec<&Piece> = pieces.iter().filter(|p| p.0 == picture_name(3)).collect();
    let strips: std::collections::BTreeSet<i64> = second
        .iter()
        .map(|piece| piece.1.position.x() as i64)
        .collect();
    let each: Vec<i64> = strips.into_iter().collect();
    assert_eq!(each.len(), 2, "{each:?}");
    assert_eq!(each[1] - each[0], 160);
    for (_, whole, corners) in &pieces {
        for &(corner, share) in corners {
            assert!(corner.x() >= whole.position.x() - 1e-3);
            assert!(corner.x() <= whole.end().x() + 1e-3);
            assert!((0.0..=1.0).contains(&share));
        }
    }
}

#[test]
fn an_opening_right_under_the_walls_head_gives_smoke_and_none_a_floor_down() {
    let mut top = front();
    let at = top.head + city_kit::FLOOR;
    top.windows = vec![(Cell::new(0, 0), Vec2::new(60.0, at))];
    assert!(!smoke(top.clone(), 0.0).is_empty());
    top.windows = vec![(Cell::new(0, 0), Vec2::new(60.0, at + 1.0))];
    assert!(smoke(top, 0.0).is_empty());
}

/// How far from the opening's head each corner of a column at the height `y` lies, with its share of the smoke.
fn at_height(pieces: &[Piece], head: Vec2, y: f64) -> Vec<(f64, f32)> {
    pieces
        .iter()
        .flat_map(|piece| piece.2.iter())
        .filter(|corner| (corner.0.y() - y).abs() < 1e-3)
        .map(|corner| (corner.0.x() - 1000.0 - head.x(), corner.1))
        .collect()
}

#[test]
fn each_side_fades_over_the_same_width_at_the_foot_and_over_the_ledge() {
    let head = burning_heads(&front())[0];
    let pieces = smoke(front(), 0.0);
    // The lean is 0.22 px west for each px under the head, and east over it.
    for (up, half) in [(-8.0, 26.0), (18.0, 39.0), (120.0, 39.0)] {
        let all = at_height(&pieces, head, 500.0 + head.y() - up);
        let thick: Vec<f64> = all
            .iter()
            .filter(|c| c.1 >= 1.0 - 1e-5)
            .map(|c| c.0)
            .collect();
        assert!(!thick.is_empty(), "{up}: {all:?}");
        for x in thick {
            let from_the_middle = (x - 0.22 * up).abs();
            let is_a_seam = from_the_middle < half - 14.0 - 1e-3;
            assert!(
                is_a_seam || (from_the_middle - (half - 14.0)).abs() < 1e-3,
                "{up}: {x}"
            );
        }
        assert!(
            all.iter().any(
                |c| c.1 >= 1.0 - 1e-5 && ((c.0 - 0.22 * up).abs() - (half - 14.0)).abs() < 1e-3
            )
        );
    }
}

#[test]
fn a_column_is_as_tall_as_it_is_at_every_cut_of_the_strip() {
    let mut two = front();
    two.windows.push((Cell::new(1, 0), Vec2::new(140.0, -40.0)));
    let head = burning_heads(&two)[0];
    let (top, bottom) = (500.0 + head.y() - 120.0, 500.0 + head.y() + 8.0);
    for (_, _, corners) in smoke(two, 0.0) {
        for (corner, _) in corners {
            assert!(
                corner.y() >= top - 1e-3 && corner.y() <= bottom + 1e-3,
                "{corner:?}"
            );
        }
    }
}

#[test]
fn where_the_sides_of_a_narrow_column_cross_both_halves_of_its_middle_meet_at_the_crossing() {
    let mut narrow = front();
    let head = burning_heads(&narrow)[0];
    narrow.open_wall = vec![(head.x() - 10.0, head.x() + 20.0)];
    // Its two inner sides start 24 px apart at the foot, the western one 12 px west of the head, and at the ledge,
    // 26 px higher, they have changed places.
    let (foot_west, foot_east) = (-12.0, 12.0);
    let ledge_west = -10.0 - 0.22 * 18.0 + 14.0;
    let ledge_east = 20.0 - 14.0 - 14.0;
    assert!(ledge_west > ledge_east);
    let up = (foot_east - foot_west) / ((foot_east - foot_west) - (ledge_east - ledge_west));
    let y = 500.0 + head.y() + 8.0 - up * 26.0;
    let x =
        1000.0 + head.x() + foot_west + (ledge_west - foot_west) * up + 0.22 * (up * 26.0 - 8.0);
    let meeting = smoke(narrow, 0.0)
        .iter()
        .filter(|(_, _, corners)| {
            corners
                .iter()
                .any(|(c, _)| (c.x() - x).abs() < 1e-2 && (c.y() - y).abs() < 1e-2)
        })
        .count();
    assert!(meeting >= 2, "nothing meets at ({x}, {y})");
}

#[test]
fn each_column_stands_on_one_of_the_two_that_are_painted_on_the_strip() {
    let mut two = front();
    two.windows.push((Cell::new(1, 0), Vec2::new(140.0, -40.0)));
    let heads = burning_heads(&two);
    // The strip is 160 px wide, and the feet of its two painted columns are 38 and 121 px along it. They are
    // taken in turn from the west.
    for (which, painted) in [(0, 38.0), (1, 121.0)] {
        let frame = picture_name(3 * which);
        let head = 1000.0
            + heads.iter().map(|head| head.x()).fold(0.0, |least, x| {
                if which == 0 && (least == 0.0 || x < least) || which == 1 && x > least {
                    x
                } else {
                    least
                }
            });
        let pieces = smoke(two.clone(), 0.0);
        let its: Vec<&Piece> = pieces.iter().filter(|piece| piece.0 == frame).collect();
        assert!(!its.is_empty());
        for piece in its {
            let along = head - piece.1.position.x();
            assert!(((along - painted) / 160.0).fract().abs() < 1e-9, "{along}");
        }
    }
}

#[test]
fn on_a_house_of_one_floor_smoke_rises_from_its_door_each_shop_and_the_porch() {
    let low = |entrance: bool, shops: usize, portico: bool| {
        let mut one = front();
        one.head = -city_kit::FLOOR;
        one.windows = Vec::new();
        one.entrance = entrance.then_some(Vec2::new(40.0, 0.0));
        one.shops = vec![Vec2::new(100.0, 0.0); shops];
        one.portico = portico.then_some(Vec2::new(90.0, 0.0));
        smoke(one, 0.0).len()
    };
    assert_eq!(low(false, 0, false), 0);
    for (entrance, shops, portico) in [(true, 0, false), (false, 1, false), (false, 0, true)] {
        assert!(
            low(entrance, shops, portico) > 0,
            "{entrance} {shops} {portico}"
        );
    }
    assert!(low(true, 1, true) > low(true, 0, true));
}

#[test]
fn a_window_two_floors_high_smokes_from_its_higher_head_and_any_stretch_of_open_wall_carries_it() {
    let highest = |one: FrontParts| {
        smoke(one, 0.0)
            .iter()
            .flat_map(|piece| piece.2.clone())
            .map(|corner| corner.0.y())
            .fold(f64::MAX, f64::min)
    };
    let mut tall = front();
    tall.tall = vec![Cell::new(0, 0)];
    assert!(highest(tall) < highest(front()));
    let mut parted = front();
    parted.open_wall = vec![(-200.0, -100.0), (0.0, 200.0)];
    assert!(!smoke(parted, 0.0).is_empty());
    // The wall's head says which floor is the top one.
    let mut lower = front();
    lower.head = -city_kit::FLOOR;
    lower.windows = vec![(Cell::new(0, 0), Vec2::new(60.0, -8.0))];
    assert!(!smoke(lower, 0.0).is_empty());
}
