//! Carries over `tests/test_street_lattice.gd`, the parts about one street's cross-section: its tiles, its lanes as
//! strips across it, its px, and which widths it refuses. Where a walker and a car go down a lane is the crowd's.

use crate::Vec2;
use crate::test_lattices::{asked_for, seven_up_six_across, square_tiles, the_players_streets};
use crate::{StreetLattice, StreetSection};

const PX: f64 = 32.0;

fn every_section() -> Vec<StreetSection> {
    let deep = asked_for(&[
        ("block", "10x13"),
        ("streets-up", "64,96"),
        ("streets-across", "64,64"),
    ]);
    [square_tiles(), seven_up_six_across(8, 2), deep]
        .iter()
        .flat_map(|lattice: &StreetLattice| [lattice.up().clone(), lattice.across().clone()])
        .collect()
}

/// Counted tile by tile from the map's low edge: each street, then the block after it.
#[test]
fn every_coordinate_is_in_one_street_or_one_block() {
    for section in every_section() {
        let mut at = 0;
        for index in 0..3 {
            assert_eq!(section.start_of(index), at);
            assert_eq!(section.end_of(index), at + section.width());
            for offset in 0..section.width() {
                assert_eq!(section.offset_at(at), offset, "tile {at}");
                assert_eq!(section.index_at(at), index, "tile {at}");
                assert_eq!(section.street_at(at), index, "tile {at}");
                at += 1;
            }
            for _ in 0..section.block() {
                assert_eq!(section.offset_at(at), -1, "tile {at}");
                assert_eq!(section.index_at(at), index, "tile {at}");
                assert_eq!(section.street_at(at), -1, "tile {at}");
                at += 1;
            }
        }
        assert_eq!((section.index_at(-1), section.offset_at(-1)), (-1, -1));
        assert_eq!(
            section.block_middle(1),
            section.end_of(1) + section.block() / 2
        );
    }
}

#[test]
fn a_street_is_two_sidewalks_with_the_road_between() {
    for section in every_section() {
        let read: String = (0..section.width())
            .map(|offset| if section.is_road(offset) { 'r' } else { 's' })
            .collect();
        let road = "r".repeat(section.road() as usize);
        assert_eq!(read, format!("ss{road}ss"));
        assert!(!section.is_road(-1));
        let last = section.width() - 1;
        assert_eq!(section.sidewalk_middle_px(0), PX);
        assert_eq!(section.sidewalk_middle_px(last), last as f64 * PX);
    }
}

/// Two tiles are on one sidewalk where both are sidewalk tiles of one street with no road between them: asked of every
/// pair from the block before a street to the block after it.
#[test]
fn a_sidewalk_is_one_side_of_one_street() {
    for section in every_section() {
        let range = section.start_of(1) - section.block()..section.end_of(1) + section.block();
        let mut alike = 0;
        for one in range.clone() {
            for other in range.clone() {
                let expected = section.street_at(one) == 1
                    && section.street_at(other) == 1
                    && (one.min(other)..=one.max(other))
                        .all(|tile| !section.is_road(section.offset_at(tile)));
                alike += i32::from(expected);
                assert_eq!(
                    section.is_on_the_sidewalk_of(one, other),
                    expected,
                    "{one} and {other}"
                );
            }
        }
        assert!(alike > 0);
    }
}

#[test]
fn the_lanes_are_the_tiles_they_name() {
    for section in every_section() {
        let last = section.width() - 1;
        assert_eq!(section.sidewalk_lanes(), [0, 1, last - 1, last]);
        assert_eq!(section.curb_lanes(), [1, last - 1]);
        assert_eq!(section.road_lanes(), [2, last - 2]);
        assert_eq!(section.every_lane().len() as i64, section.width());
        assert_eq!(section.every_lane()[last as usize], last);
    }
}

#[test]
fn px_agree_with_tiles() {
    for section in every_section() {
        assert_eq!(section.width_px(), section.width() as f64 * PX);
        assert_eq!(section.road_px(), section.road() as f64 * PX);
        assert_eq!(section.period_px(), section.period() as f64 * PX);
        assert_eq!(section.start_px(2), section.start_of(2) as f64 * PX);
        assert_eq!(section.end_px(2), section.end_of(2) as f64 * PX);
        assert_eq!(
            section.middle_px(2),
            section.start_px(2) + section.width_px() * 0.5
        );
        assert_eq!(section.index_at_px(section.start_px(2)), 2);
        assert_eq!(section.index_at_px(section.start_px(2) - 1.0), 1);
    }
}

/// A lane as a strip across its street: its line, its band, its curb's side, and whether it is the inner lane of a
/// sidewalk. `(tile, line, low, high, curb side, inner)`.
type Strip = (i64, f64, f64, f64, f64, bool);

/// On a road two tiles wide a car's lanes are 32 wide with their lines 16 from their curbs, on one three wide 48 and
/// 24; a sidewalk's lanes are a tile each, the inner one the one against the curb; the middle tile of a road of three
/// names no lane.
#[test]
fn a_lane_is_its_line_its_band_and_its_curb() {
    let six: [Strip; 6] = [
        (0, 16.0, 0.0, 32.0, 1.0, false),
        (1, 48.0, 32.0, 64.0, 1.0, true),
        (2, 80.0, 64.0, 96.0, -1.0, false),
        (3, 112.0, 96.0, 128.0, 1.0, false),
        (4, 144.0, 128.0, 160.0, -1.0, true),
        (5, 176.0, 160.0, 192.0, -1.0, false),
    ];
    let seven: [Strip; 6] = [
        six[0],
        six[1],
        (2, 88.0, 64.0, 112.0, -1.0, false),
        (4, 136.0, 112.0, 160.0, 1.0, false),
        (5, 176.0, 160.0, 192.0, -1.0, true),
        (6, 208.0, 192.0, 224.0, -1.0, false),
    ];
    let square = square_tiles();
    let odd = seven_up_six_across(8, 2);
    for (street, lanes) in [
        (square.up(), six),
        (square.across(), six),
        (odd.up(), seven),
        (odd.across(), six),
    ] {
        for tile in 0..street.width() {
            let expected = lanes.iter().find(|strip| strip.0 == tile);
            let lane = street.lane(tile);
            let Some((_, line, low, high, curb, inner)) = expected else {
                assert!(
                    lane.is_none(),
                    "tile {tile} of {} names no lane",
                    street.width()
                );
                continue;
            };
            let lane = lane.expect("a lane the table names");
            assert_eq!(
                (
                    lane.tile(),
                    lane.line(),
                    lane.band(),
                    lane.curb_side(),
                    lane.is_inner()
                ),
                (tile, *line, Vec2::new(*low, *high), *curb, *inner)
            );
            assert_eq!(lane.is_road(), street.road_lanes().contains(&tile));
            assert!(lane.holds(*low) && lane.holds(high - 1.0));
            assert!(!lane.holds(low - 1.0) && !lane.holds(*high));
        }
    }
}

/// A lane as `(tile, line, low, high)`.
type Band = (i64, f64, f64, f64);

/// The widths the player chose, every number worked out from them: up the screen 80, 128 and 80 px in tiles of 40 40,
/// 44 40 44 and 40 40, across it 72, 96 and 72 in tiles of 36 36, 48 48 and 36 36. A car's lane is half the road, its
/// line the middle of that half.
#[test]
fn the_players_streets_are_shared_out_in_px() {
    let lattice = the_players_streets();
    let (up, across) = (lattice.up(), lattice.across());
    let edges = |street: &StreetSection| {
        (0..=street.width())
            .map(|offset| street.px_of(offset))
            .collect::<Vec<_>>()
    };
    assert_eq!(
        edges(up),
        [0.0, 40.0, 80.0, 124.0, 164.0, 208.0, 248.0, 288.0]
    );
    assert_eq!(edges(across), [0.0, 36.0, 72.0, 120.0, 168.0, 204.0, 240.0]);
    let sizes = |street: &StreetSection| {
        [
            street.width_px(),
            street.road_px(),
            street.sidewalk_px(),
            street.far_lane_px(),
            street.frontage_tile_px(),
        ]
    };
    assert_eq!(sizes(up), [288.0, 128.0, 80.0, 40.0, 40.0]);
    assert_eq!(sizes(across), [240.0, 96.0, 72.0, 36.0, 36.0]);
    assert_eq!(
        (up.sidewalk_middle_px(1), up.sidewalk_middle_px(5)),
        (40.0, 248.0)
    );
    assert_eq!(
        (across.sidewalk_middle_px(1), across.sidewalk_middle_px(4)),
        (36.0, 204.0)
    );
    let lanes: [(&StreetSection, &[Band]); 2] = [
        (
            up,
            &[
                (0, 20.0, 0.0, 40.0),
                (1, 60.0, 40.0, 80.0),
                (2, 112.0, 80.0, 144.0),
                (4, 176.0, 144.0, 208.0),
                (5, 228.0, 208.0, 248.0),
                (6, 268.0, 248.0, 288.0),
            ],
        ),
        (
            across,
            &[
                (0, 18.0, 0.0, 36.0),
                (1, 54.0, 36.0, 72.0),
                (2, 96.0, 72.0, 120.0),
                (3, 144.0, 120.0, 168.0),
                (4, 186.0, 168.0, 204.0),
                (5, 222.0, 204.0, 240.0),
            ],
        ),
    ];
    for (street, expected) in lanes {
        for tile in 0..street.width() {
            let found = street.lane(tile).map(|lane| (lane.line(), lane.band()));
            let wanted = expected
                .iter()
                .find(|strip| strip.0 == tile)
                .map(|(_, line, low, high)| (*line, Vec2::new(*low, *high)));
            assert_eq!(found, wanted, "lane {tile} of {} px", street.width_px());
        }
    }
}

/// A band whose tiles would be under 32 px or 56 and over is refused, saying why. 56 is twice her body's 28 px, and a
/// width under zero is one of them.
#[test]
fn a_width_its_tiles_cannot_carry_is_refused_by_name() {
    for (wide, tiles) in [
        (64, 2),
        (72, 2),
        (80, 2),
        (96, 2),
        (128, 3),
        (110, 2),
        (32, 1),
        (288, 9),
    ] {
        assert_eq!(
            StreetSection::refusal_of(wide, tiles),
            "",
            "{wide} in {tiles}"
        );
    }
    for (wide, tiles, said) in [
        (62, 2, "31 px"),
        (112, 2, "56 px"),
        (128, 2, "64 px"),
        (128, 5, "28 px"),
        (56, 1, "56 px"),
        (73, 2, "73 px"),
        (-72, 2, "-72 px in 2 tiles"),
    ] {
        let why = StreetSection::refusal_of(wide, tiles);
        assert!(why.contains(said), "{wide} in {tiles}: '{why}'");
    }
}
