//! The ground's pieces on a recorded city. Carries `test_ground_tiles.gd` and the cracks of `test_city_decay.gd`.

use super::*;
use crate::fixtures::tests::recorded;
use base::CellRect;
use base::tuning::RUN_LENGTH_DAYS;
use facts::map::city_draft::{AuthoredScene, Stretch};

#[test]
fn cracks_grow_with_the_days_and_keep_off_painted_road() {
    let (map, draft) = recorded(4242, false);
    let city = CityNow {
        map: &map,
        today: draft.so_far().today,
    };
    let size = map.size_in_tiles();
    let mut before = Vec::new();
    let mut cracked = Vec::new();
    for day in [1, 6, 10, RUN_LENGTH_DAYS] {
        let now: Vec<(Cell, i64)> = (0..size.y)
            .flat_map(|y| (0..size.x).map(move |x| Cell::new(x, y)))
            .filter_map(|tile| {
                let piece = ground_of(city, tile, day);
                let whole = ground_of(city, tile, 1);
                (piece != whole).then_some((tile, piece))
            })
            .collect();
        for &(tile, _) in &now {
            if city.tile_at(tile) == TileType::Road {
                assert!(may_crack(city, tile), "painted road at {tile:?}");
            }
        }
        for tile in before {
            assert!(
                now.iter().any(|&(other, _)| other == tile),
                "{tile:?} mended"
            );
        }
        before = now.iter().map(|&(tile, _)| tile).collect();
        cracked.push(now.len());
    }
    assert!(cracked[0] == 0 && cracked[1] > 0, "{cracked:?}");
    assert!(
        cracked.is_sorted() && cracked[3] > cracked[1],
        "{cracked:?}"
    );
}

fn tiles_of_it(size: Cell) -> impl Iterator<Item = Cell> {
    CellRect::at(Cell::ZERO, size).cells()
}

/// The cracks of a scene are the ones it lists, each by its level and its pattern, whatever the day has done elsewhere.
#[test]
fn a_scene_shows_the_cracks_it_lists_and_no_other() {
    let (map, mut draft) = recorded(4242, false);
    let today = draft.so_far().today.clone();
    let size = map.size_in_tiles();
    let of_kind = |kind: TileType| {
        let city = CityNow {
            map: &map,
            today: &today,
        };
        let whole = |tile: &Cell| {
            city.tile_at(*tile) == kind && ground_of(city, *tile, RUN_LENGTH_DAYS) != -1
        };
        let plain = |tile: &Cell| {
            [tiles::ROAD, tiles::ALLEY, tiles::SIDEWALK].contains(&ground_of(city, *tile, 1))
        };
        let may = |tile: &Cell| kind != TileType::Road || may_crack(city, *tile);
        tiles_of_it(size)
            .find(|tile| whole(tile) && plain(tile) && may(tile))
            .expect("a city has one")
    };
    let road = of_kind(TileType::Road);
    let alley = of_kind(TileType::Alley);
    let sidewalk = of_kind(TileType::Sidewalk);
    draft.lay_a_scene(AuthoredScene {
        stretch: Some(Stretch {
            cracks: [
                (road, Cell::new(0, 1)),
                (alley, Cell::new(1, 0)),
                (sidewalk, Cell::new(2, 1)),
            ]
            .into_iter()
            .collect(),
            tiles: tiles_of_it(size)
                .map(|tile| (tile, map.laid_tile(tile)))
                .collect(),
            ..Stretch::default()
        }),
        ..AuthoredScene::default()
    });
    let scene = draft.finish();
    let city = CityNow {
        map: &scene,
        today: &today,
    };
    for day in [1, RUN_LENGTH_DAYS] {
        assert_eq!(ground_of(city, road, day), tiles::ROAD_CRACKED_HAIRLINE_B);
        assert_eq!(ground_of(city, alley, day), tiles::ALLEY_CRACKED_CRACKED_A);
        assert_eq!(
            ground_of(city, sidewalk, day),
            tiles::SIDEWALK_CRACKED_BROKEN_B
        );
        let changed = tiles_of_it(size)
            .filter(|&tile| ground_of(city, tile, day) != ground_of(city, tile, 1))
            .count();
        assert_eq!(changed, 0, "day {day} cracks nothing of its own");
    }
}

/// On the last day, when all may crack: every sidewalk and alley tile does, and of the road six tiles in ten; a third
/// of them each at the three levels, and half in each pattern. Half as damaged a day cracks half as many.
#[test]
fn the_days_damage_says_how_many_tiles_crack_and_how_badly() {
    let (map, draft) = recorded(4242, false);
    let city = CityNow {
        map: &map,
        today: draft.so_far().today,
    };
    let near =
        |share: f64, wanted: f64| assert!((share - wanted).abs() < 0.04, "{share} for {wanted}");
    for (kind, plain, cracks, all) in [
        (TileType::Road, tiles::ROAD, &ROAD_CRACKS, 0.6),
        (TileType::Alley, tiles::ALLEY, &ALLEY_CRACKS, 1.0),
        (TileType::Sidewalk, tiles::SIDEWALK, &SIDEWALK_CRACKS, 1.0),
    ] {
        let of_it: Vec<Cell> = tiles_of_it(map.size_in_tiles())
            .filter(|&tile| city.tile_at(tile) == kind && ground_of(city, tile, 1) == plain)
            .filter(|&tile| kind != TileType::Road || may_crack(city, tile))
            .collect();
        for (day, damage) in [(9, 0.5), (RUN_LENGTH_DAYS, 1.0)] {
            let share = |pieces: &[i64]| {
                let there = |tile: &&Cell| pieces.contains(&ground_of(city, **tile, day));
                of_it.iter().filter(there).count() as f64 / of_it.len() as f64
            };
            near(share(&cracks.concat()), damage * all);
            if kind == TileType::Sidewalk {
                for level in cracks {
                    near(share(level), damage / 3.0);
                }
                near(
                    share(&[cracks[0][0], cracks[1][0], cracks[2][0]]),
                    damage / 2.0,
                );
            }
        }
    }
}

/// The curb of a sidewalk lies on the side of its own road, darker along the main road, and a box where two streets
/// cross has none.
#[test]
fn a_curb_is_on_the_side_of_its_own_road() {
    let (map, draft) = recorded(4247, true);
    let city = CityNow {
        map: &map,
        today: draft.so_far().today,
    };
    let mut seen = std::collections::BTreeSet::new();
    for tile in tiles_of_it(map.size_in_tiles()) {
        if city.tile_at(tile) != TileType::Sidewalk {
            continue;
        }
        let piece = ground_of(city, tile, 1);
        let (to_the_road, runs_up, is_main) = match piece {
            tiles::SIDEWALK_KERB_E => (Cell::RIGHT, true, false),
            tiles::SIDEWALK_KERB_W => (Cell::LEFT, true, false),
            tiles::SIDEWALK_KERB_S => (Cell::DOWN, false, false),
            tiles::SIDEWALK_KERB_N => (Cell::UP, false, false),
            tiles::SIDEWALK_KERB_MAIN_E => (Cell::RIGHT, true, true),
            tiles::SIDEWALK_KERB_MAIN_W => (Cell::LEFT, true, true),
            _ => continue,
        };
        seen.insert(piece);
        let beside = city.tile_at(tile + to_the_road);
        assert!(
            [TileType::Road, TileType::Crossing].contains(&beside),
            "{tile:?} has its curb to {beside:?}"
        );
        assert_eq!(
            map.street_kind_at(runs_up, tile) == StreetKind::Main,
            is_main
        );
        let offsets = map.lattice().offsets_at(tile);
        assert!(offsets.x < 0 || offsets.y < 0, "{tile:?} is in a box");
    }
    assert_eq!(seen.len(), 6, "every curb a city has");
}

/// Each kind of ground has its own piece; a precinct's paving has no curb, and a junction's road may crack though no
/// middle of a street does.
#[test]
fn every_kind_of_ground_has_its_piece() {
    let (map, mut draft) = recorded(4242, false);
    let kinds = [
        (TileType::Park, tiles::GRASS),
        (TileType::Square, tiles::PLAZA),
        (TileType::Forest, tiles::FOREST),
        (TileType::QuietSquare, tiles::QUIET_SQUARE),
        (TileType::Courtyard, tiles::COURTYARD),
        (TileType::Spoiled, tiles::SPOILED),
        (TileType::Crossing, tiles::ROAD),
        (TileType::Home, tiles::STOOP),
        (TileType::Building, -1),
    ];
    let block = map.lattice().block_rect(Cell::new(5, 5)).position;
    for (at, &(kind, _)) in kinds.iter().enumerate() {
        draft.set_tile(block + Cell::new(at as i32 % 3, at as i32 / 3), kind);
    }
    let city = draft.so_far();
    for (at, &(kind, piece)) in kinds.iter().enumerate() {
        let tile = block + Cell::new(at as i32 % 3, at as i32 / 3);
        assert_eq!(ground_of(city, tile, 1), piece, "{kind:?}");
    }
    let lattice = map.lattice();
    let mut paved = 0;
    let mut in_a_box = 0;
    for tile in tiles_of_it(map.size_in_tiles()) {
        let in_the_street = lattice.offsets_at(tile);
        let walked = [(true, in_the_street.x), (false, in_the_street.y)]
            .into_iter()
            .any(|(runs_up, at)| {
                at >= 0 && map.street_kind_at(runs_up, tile) == StreetKind::Pedestrian
            });
        if walked && city.tile_at(tile) == TileType::Sidewalk {
            assert_eq!(ground_of(city, tile, 14), tiles::PRECINCT);
            paved += 1;
        }
        let in_both = in_the_street.x >= 0 && in_the_street.y >= 0;
        if in_both && city.tile_at(tile) == TileType::Road {
            in_a_box += i32::from(ground_of(city, tile, 14) != tiles::ROAD);
        }
    }
    assert!(paved > 0 && in_a_box > 0, "{paved} {in_a_box}");
}
