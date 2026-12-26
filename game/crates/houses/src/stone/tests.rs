//! What of a public building is stone, and which front each building is dealt.

use super::{LOOKS, Look, Stone, dealt, fits, window_at};
use crate::laid::Laid;
use base::{Cell, CellRect, FrontGrid, Vec2};
use rows::city_kit::{BAY, Entrance, FLOOR};

/// A front of so many bays and floors with its way in at `(bays - 2) / 2`, all bays in the open.
fn stone(look: Look, roll: i64, bays: i64, floors: i64) -> Stone {
    let open = vec![true; bays as usize];
    let size = (bays as f64 * BAY, floors);
    Stone::new(look, roll, FrontGrid::new(2, 2), size, (bays - 2) / 2, open)
}

fn name(one: &Laid) -> &str {
    one.part.picture().rsplit('/').next().unwrap_or_default()
}

/// The bay and floor a laid part stands in.
fn cell_of(one: &Laid) -> (i64, i64) {
    let at = one.at;
    (
        (at.x() / BAY).floor() as i64,
        (-at.y() / FLOOR).floor() as i64,
    )
}

#[test]
fn a_look_stands_only_where_it_fits() {
    let all = |bays, floors, even| {
        let looks = LOOKS.into_iter();
        let fitting = looks.filter(|look| fits(*look, bays, floors, even));
        fitting.collect::<Vec<Look>>()
    };
    let porticos = [Look::PorticoOx, Look::PorticoEagle, Look::PorticoLion];
    assert_eq!(all(2, 1, false), porticos);
    for entrance in [Look::Vase, Look::Framed, Look::Face] {
        assert!(!fits(entrance, 6, 1, true) && fits(entrance, 2, 2, false));
    }
    assert!(fits(Look::Eagle, 2, 1, true) && !fits(Look::Eagle, 9, 3, false));
    assert!(fits(Look::Ox, 4, 1, false) && !fits(Look::Ox, 3, 3, true));
    assert!(fits(Look::Lion, 3, 1, false) && !fits(Look::Lion, 2, 3, true));
}

/// What one looks from another by: its way in, or the relief over its portico.
fn carving(look: Look) -> usize {
    match look {
        Look::PorticoOx | Look::Ox => 0,
        Look::PorticoEagle | Look::Eagle => 1,
        Look::PorticoLion | Look::Lion => 2,
        Look::Vase => 3,
        Look::Framed => 4,
        Look::Face => 5,
    }
}

/// No two public buildings are alike while another look is left, and two that must be alike do not touch.
#[test]
fn buildings_of_a_city_are_dealt_different_fronts() {
    for seed in 0..40 {
        let apart: Vec<CellRect> = (0..6)
            .map(|line| CellRect::new(line * 20, 0, 8, 8))
            .collect();
        let choices = vec![LOOKS.to_vec(); 6];
        let mut carved: Vec<usize> = dealt(&apart, &choices, seed)
            .into_iter()
            .map(|look| carving(look.expect("there is a choice")))
            .collect();
        carved.sort_unstable();
        assert_eq!(carved, [0, 1, 2, 3, 4, 5], "seed {seed}");
        let row: Vec<CellRect> = (0..10)
            .map(|line| CellRect::new(line * 8, 0, 8, 8))
            .collect();
        let worn = dealt(&row, &vec![LOOKS.to_vec(); 10], seed);
        for pair in worn.windows(2) {
            let carved = [pair[0], pair[1]].map(|look| look.map(carving));
            assert_ne!(carved[0], carved[1], "seed {seed}: {worn:?}");
        }
    }
    assert_eq!(
        dealt(&[CellRect::new(0, 0, 8, 8)], &[Vec::new()], 1),
        [None]
    );
}

/// Each of the looks over a portico is dealt to some building, one portico alone no more often than another front.
#[test]
fn every_look_is_dealt_to_some_city() {
    let mut met = [0; 9];
    for seed in 0..600 {
        let lot = [CellRect::new(0, 0, 8, 8)];
        let look = dealt(&lot, &[LOOKS.to_vec()], seed)[0].expect("one");
        met[LOOKS.iter().position(|one| *one == look).expect("a look")] += 1;
    }
    let porticos: usize = met[..3].iter().sum();
    assert!(met.iter().all(|times| *times > 0), "{met:?}");
    assert!((50..130).contains(&porticos), "{met:?}");
}

#[test]
fn stone_is_on_the_lowest_floors_of_a_taller_building() {
    let mut met = [0; 3];
    let mut corners = 0;
    for roll in 0..300 {
        let three = stone(Look::Vase, roll, 6, 3);
        met[three.stone_floors() as usize] += 1;
        corners += usize::from(three.has_corner_stones());
        assert!(stone(Look::Vase, roll, 6, 2).stone_floors() <= 1);
        assert!(three.stone_floors() > 0 || !three.has_corner_stones());
        assert!(!stone(Look::Vase, roll, 3, 3).has_corner_stones());
        // A portico has no stone at all.
        assert_eq!(stone(Look::PorticoOx, roll, 6, 3).stone_floors(), 0);
    }
    assert!(
        met[1] > met[0] && met[1] > met[2] && met[0] > 20 && met[2] > 20,
        "{met:?}"
    );
    assert!((60..180).contains(&corners), "{corners}");
}

/// Stone that hangs round a window never stands where the corner's stones are, and a window in stone or beside them keeps
/// to its opening. A front with a bay out of the open has no corners.
#[test]
fn every_window_beside_stone_has_its_room() {
    let mut met = 0;
    for roll in 0..300 {
        let house = stone(Look::Framed, roll, 6, 3);
        for bay in 0..6 {
            for level in 0..3 {
                let window = window_at(bay, level);
                let surround = house.surround_at(window, false).is_some();
                let beside = house.is_beside_corner_stones(window);
                assert!(!(surround && beside), "{roll} {bay} {level}");
                assert!(!(surround || beside) || house.keeps_to_its_opening(window));
                let is_at_an_end = bay == 0 || bay == 5;
                let is_wanted =
                    house.has_corner_stones() && is_at_an_end && level < house.stone_floors();
                assert_eq!(beside, is_wanted);
                met += usize::from(surround);
            }
        }
        let mut open = vec![true; 6];
        open[5] = false;
        let cut = Stone::new(
            Look::Framed,
            roll,
            FrontGrid::new(2, 2),
            (384.0, 3),
            2,
            open,
        );
        assert!(!cut.has_corner_stones());
        for level in 0..3 {
            assert!(cut.surround_at(window_at(5, level), false).is_none());
        }
    }
    assert!(met > 100);
}

#[test]
fn horns_stand_over_a_window_and_never_over_the_way_in() {
    let mut small = 0;
    let mut big = [0; 2];
    for roll in 0..600 {
        let house = stone(Look::Vase, roll, 6, 3);
        for one in house.in_the_wall(false) {
            let what = name(&one);
            let (bay, level) = cell_of(&one);
            if what.contains("horns") || what.contains("roundel") {
                assert!(bay != 2 && bay != 3 || level > 1, "{what} at {bay} {level}");
            }
            let window = window_at(bay, level);
            // The small ones stand over a window's head, the big ones fill a bay.
            if what.contains("horns") && (one.at.x() / BAY).fract() != 0.0 {
                small += 1;
                assert!(house.leaves_a_window_at(window));
                assert!(house.surround_at(window, false).is_none());
                assert!(level >= house.stone_floors(), "{roll}");
                assert!(house.keeps_to_its_opening(window + Cell::new(0, 1)));
            } else if what.contains("horns") {
                big[0] += 1;
                assert!(!house.leaves_a_window_at(window));
            } else if what.contains("roundel") && !house.leaves_a_window_at(window) {
                big[1] += 1;
            }
        }
    }
    assert!(small > 50 && big[0] > 5 && big[1] > 5, "{small} {big:?}");
}

#[test]
fn no_wall_over_a_way_in_is_bare() {
    for look in LOOKS {
        for roll in 0..60 {
            let house = stone(look, roll, 6, 3);
            let relief = house
                .in_the_wall(false)
                .iter()
                .any(|one| cell_of(one) == (2, 1));
            let window = [2, 3]
                .iter()
                .any(|bay| house.leaves_a_window_at(window_at(*bay, 1)));
            assert!(relief || window, "{look:?} {roll}");
            // Under an entrance's window nothing but the entrance stands.
            assert!(!house.leaves_a_window_at(window_at(3, 1)) || house.entrance().is_none());
            if house.entrance().is_some() {
                let over = window_at(2, 1);
                assert!(house.leaves_a_window_at(over) && house.is_in_stone(over));
                assert_ne!(house.shift_of_a_window(over), Vec2::default());
            }
            assert!(house.leaves_a_window_at(window_at(0, 0)));
        }
    }
}

#[test]
fn each_entrance_has_its_own_way_in_and_a_portico_is_a_portico() {
    let ways = [
        (Look::Vase, Some(Entrance::WithAVase)),
        (Look::Framed, Some(Entrance::FramingTheWindow)),
        (Look::Face, Some(Entrance::UnderAFace)),
        (Look::Ox, None),
    ];
    for (look, entrance) in ways {
        let house = stone(look, 1, 6, 3);
        assert_eq!(house.entrance(), entrance);
        let way_in = house.way_in(false);
        assert_eq!(way_in.picture().contains("portico"), entrance.is_none());
        assert_ne!(way_in.picture(), house.way_in(true).picture());
    }
    assert_ne!(stone(Look::Ox, 1, 6, 1).way_in(false).picture(), "");
}

#[test]
fn what_stands_on_the_ledge_is_the_looks_and_the_eagles_look_outward() {
    let on_the_ledge = |look, floors| {
        let parts = stone(look, 1, 6, floors).on_the_ledge(false);
        for one in &parts {
            assert_eq!(one.at.y(), -floors as f64 * FLOOR);
        }
        let lines = parts
            .iter()
            .map(|one| (cell_of(one).0, name(one).to_owned()));
        lines.collect::<Vec<(i64, String)>>()
    };
    let eagles = on_the_ledge(Look::Eagle, 3);
    let lines: Vec<i64> = eagles.iter().map(|one| one.0).collect();
    assert_eq!(lines, [2, 4]);
    let eight = stone(Look::Eagle, 1, 8, 3).on_the_ledge(false);
    for one in &eight {
        let west = one.at.x() <= 4.0 * BAY;
        assert_eq!(name(one).contains("west"), west, "{}", name(one));
        assert_eq!(name(one).contains("east"), !west);
    }
    assert_eq!(on_the_ledge(Look::Lion, 3).len(), 5);
    let low: Vec<i64> = on_the_ledge(Look::Lion, 2)
        .iter()
        .map(|one| one.0)
        .collect();
    assert_eq!(
        low,
        [1, 2, 4, 5],
        "none over the middle of the way in below"
    );
    let heads = on_the_ledge(Look::Ox, 3);
    let lines: Vec<i64> = heads.iter().map(|one| one.0).collect();
    assert_eq!(lines, [2, 4]);
    assert_ne!(heads[0].1, heads[1].1);
    for look in [Look::PorticoLion, Look::Vase, Look::Framed, Look::Face] {
        assert!(on_the_ledge(look, 3).is_empty());
    }
}

/// The notched edge goes up both sides to its corners and along the back from corner to corner.
#[test]
fn the_notched_edge_closes_round_the_roof() {
    let house = stone(Look::Eagle, 1, 6, 3);
    assert!(house.is_notched() && !stone(Look::Ox, 1, 6, 3).is_notched());
    let (head, end) = (-192.0, -333.0);
    let edge = house.round_the_roof(head, end, false);
    let at = |which: &str| {
        let these = edge.iter().filter(|one| name(one).ends_with(which));
        these.map(|one| one.at).collect::<Vec<Vec2>>()
    };
    let sides = at("side_west");
    assert!(
        sides.len() > 1 && sides[0] == Vec2::new(0.0, head),
        "{:?}",
        edge.iter().map(name).collect::<Vec<_>>()
    );
    assert!(
        sides
            .windows(2)
            .all(|pair| pair[0].y() - pair[1].y() == 32.0)
    );
    assert_eq!(at("side_east").len(), sides.len());
    let back: Vec<f64> = at("notched_back").iter().map(|one| one.x()).collect();
    let wanted: Vec<f64> = (1..11).map(|piece| f64::from(piece) * 32.0).collect();
    assert_eq!(back, wanted);
}

/// A wall at an alley is no front: the stone ends where the alley begins, has no corner there, and nothing is carved over it.
#[test]
fn a_bay_at_an_alley_has_no_stone() {
    let mut open = vec![true; 6];
    open[2] = false;
    for look in LOOKS {
        for roll in 0..100 {
            let house = Stone::new(
                look,
                roll,
                FrontGrid::new(2, 2),
                (400.0, 3),
                3,
                open.clone(),
            );
            let stretches = house.stone_stretches();
            assert_eq!(
                stretches,
                [Vec2::new(0.0, 2.0 * BAY), Vec2::new(3.0 * BAY, 400.0)]
            );
            assert!(!house.has_corner_stones());
            for level in 0..3 {
                assert!(house.surround_at(window_at(2, level), false).is_none());
            }
            let small = house.in_the_wall(false);
            assert!(small.iter().all(|one| {
                let is_a_relief = name(one).contains("horns") || name(one).contains("roundel");
                !is_a_relief || cell_of(one).0 != 2
            }));
        }
    }
}
