//! Where a walker is set down and goes on from: in at the edge of the field, on a seat, on a scene's cut-out stretch,
//! and along a precinct, whose whole width is his.

use super::super::super::tests::streets_with;
use super::on_a_street::{PACE, STEP, Street};
use base::{Cell, CellRect, OrderedMap, TileType, Vec2, tuning};
use facts::{
    AuthoredScene, BodyOwner, CityMap, CityNow, CrowdLanes, LaneRun, PrecinctSpan, Stretch,
    WorldMap,
};
use ports::{CrowdBody, CrowdField, CrowdId, LanePlaces, Seat, SetDown, WalkerId};
use std::rc::Rc;

const STREET: i64 = 4;
/// How far outside the field's edge one comes in at the most: `CrowdAgent.ENTRY_SPREAD`.
const ENTRY_SPREAD: f64 = 420.0;

fn city(street: &Street) -> CityNow<'_> {
    CityNow {
        map: &street.map,
        today: &street.today,
    }
}

fn tile_under(street: &Street, place: Vec2) -> Cell {
    street.map.lattice().grid().tile_at(place)
}

/// Somebody who comes in again walks in from behind an edge of the field, along either axis and either way about as
/// often.
#[test]
fn one_who_comes_in_again_rolls_his_way_anew_and_walks_in_from_the_edge() {
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    let mut ways = [0_u32; 4];
    for _ in 0..400 {
        street.with(|streets| body.be_given_up(streets));
        let lane = body.lane();
        ways[usize::from(lane.runs_up) * 2 + usize::from(lane.direction > 0.0)] += 1;
        let (from, to) = street.field.along_bounds(lane.runs_up);
        let behind = if lane.direction > 0.0 {
            from - lane.along()
        } else {
            lane.along() - to
        };
        assert!(
            (-0.001..=ENTRY_SPREAD + 0.001).contains(&behind),
            "{behind} px behind the edge"
        );
    }
    assert!(ways.iter().all(|way| *way > 60), "{ways:?}");
}

#[test]
fn nobody_comes_in_inside_a_body_however_many_of_his_rolls_land_in_one() {
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    // Half the streets in squares of three tiles.
    let size = city(&street).size_in_tiles();
    let shut: Vec<Cell> = CellRect::at(Cell::ZERO, size)
        .cells()
        .filter(|tile| (tile.x / 3 + tile.y / 3) % 2 == 0 && city(&street).is_street(*tile))
        .collect();
    street
        .today
        .obstruct_tiles(BodyOwner::Garbage(0), &shut, false);
    for _ in 0..200 {
        street.with(|streets| body.be_given_up(streets));
        let tile = tile_under(&street, body.lane().place);
        assert!(!city(&street).obstructed_tiles().has(&tile), "{tile:?}");
    }
}

/// The box that runs ahead of its walkers takes none of them along: one it has left waits where he is for a street it
/// comes to.
#[test]
fn a_box_that_outruns_its_walkers_leaves_one_where_he_is() {
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    let stood = body.lane().place;
    let far = city(&street).world_size() * 0.9;
    let look = |street: &mut Street, at: Vec2| {
        let city = CityNow {
            map: &street.map,
            today: &street.today,
        };
        street.field.center_on(city, at);
    };
    street.field.outrun_the_walkers(true);
    look(&mut street, far);
    street.with(|streets| body.be_given_up(streets));
    street.with(|streets| body.leave_if_unseen(streets));
    assert_eq!(body.lane().place, stood);
    street.field.outrun_the_walkers(false);
    street.with(|streets| body.leave_if_unseen(streets));
    assert!(body.lane().place.distance_to(far) < stood.distance_to(far));
}

#[test]
fn one_who_is_seen_is_not_sent_away_and_one_who_is_not_is() {
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    let stood = body.lane().place;
    street.with(|streets| body.leave_if_unseen(streets));
    assert_eq!(body.lane().place, stood);
    let city = CityNow {
        map: &street.map,
        today: &street.today,
    };
    street
        .field
        .center_on(city, stood + Vec2::new(tuning::OUT_OF_SIGHT + 1.0, 0.0));
    street.with(|streets| body.leave_if_unseen(streets));
    assert_ne!(body.lane().place, stood);
}

#[test]
fn off_the_street_his_move_is_off_the_list_and_coming_in_again_he_is_on_it_once() {
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    assert_eq!(street.moves.proposed.size(), 1);
    street.with(|streets| body.go_off_the_street(streets));
    assert_eq!(street.moves.proposed.size(), 0);
    street.with(|streets| body.come_in_again(streets));
    assert_eq!(street.moves.proposed.size(), 1);
}

/// A seat on a stretch of street that the keeper asks for: nobody sees it, and no body stands on it.
#[test]
fn a_seated_walker_stands_on_its_stretch_out_of_view_and_off_the_bodies() {
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    let cross = street.map.lattice().across().clone();
    let far = Seat {
        runs_up: true,
        corridor: STREET,
        along: (cross.start_px(8), cross.end_px(9)),
        is_under_a_cut: false,
    };
    assert!(street.with(|streets| body.be_seated_on(streets, far)));
    let lane = body.lane();
    assert!(lane.runs_up && lane.corridor == STREET);
    assert!((far.along.0..=far.along.1).contains(&lane.along()));
    assert!(lane.place.distance_to(street.field.looks_at()) > tuning::OUT_OF_SIGHT);
    // A stretch in view takes nobody, but under a cut of the picture.
    let near = Seat {
        runs_up: false,
        corridor: STREET,
        along: (body_along(&street) - 64.0, body_along(&street)),
        is_under_a_cut: false,
    };
    let stood = lane.place;
    assert!(!street.with(|streets| body.be_seated_on(streets, near)));
    assert_eq!(body.lane().place, stood, "he stands where he stood");
    let cut = Seat {
        is_under_a_cut: true,
        ..near
    };
    assert!(street.with(|streets| body.be_seated_on(streets, cut)));
    // And one that is shut from end to end takes nobody.
    let first = street.map.lattice().up().start_of(STREET) as i32;
    let tiles = street.map.lattice().up().width() as i32;
    let rows = cross.coordinate_at(far.along.0)..=cross.coordinate_at(far.along.1);
    let shut: Vec<Cell> = rows
        .flat_map(|row| (0..tiles).map(move |across| Cell::new(first + across, row as i32)))
        .collect();
    street
        .today
        .obstruct_tiles(BodyOwner::Garbage(0), &shut, false);
    let stood = body.lane().place;
    assert!(!street.with(|streets| body.be_seated_on(streets, far)));
    assert_eq!(body.lane().place, stood);
}

/// Both sidewalks of every street that runs up, shut at these rows.
fn shut_the_sidewalks(street: &mut Street, rows: impl Iterator<Item = i64> + Clone) {
    let size = city(street).size_in_tiles();
    let up = street.map.lattice().up().clone();
    let shut: Vec<Cell> = rows
        .flat_map(|row| (0..size.x).map(move |across| Cell::new(across, row as i32)))
        .filter(|tile| {
            let offset = up.offset_at(i64::from(tile.x));
            offset >= 0 && !up.is_road(offset)
        })
        .collect();
    street
        .today
        .obstruct_tiles(BodyOwner::Garbage(0), &shut, false);
}

/// The free tiles before him and behind him along a street that runs up, as far as eight each way.
fn free_round(street: &Street, place: Vec2) -> usize {
    let here = tile_under(street, place);
    let free = |way: i32| {
        let tiles = (1..=8).take_while(|tiles| {
            let tile = Cell::new(here.x, here.y + way * tiles);
            !city(street).obstructed_tiles().has(&tile)
        });
        tiles.count()
    };
    free(1) + free(-1)
}

/// The sidewalks are cut into pieces of three tiles over a part of the field. A morning's roll that lands in one is rolled
/// again, and so is that of one who comes in again.
#[test]
fn nobody_is_rolled_into_a_piece_of_sidewalk_too_short_to_walk() {
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    let middle = tile_under(&street, street.field.looks_at()).y;
    let middle = i64::from(middle);
    shut_the_sidewalks(&mut street, (middle - 6..=middle + 6).step_by(4));
    for roll in 0..400 {
        if roll % 2 == 0 {
            street.with(|streets| body.be_placed_anew(streets, 0.0));
        } else {
            street.with(|streets| body.be_given_up(streets));
        }
        if !body.lane().runs_up {
            continue;
        }
        let free = free_round(&street, body.lane().place);
        assert!(free >= 4, "roll {roll}: {free} tiles free");
    }
}

#[test]
fn a_seat_is_taken_off_the_short_pieces_and_in_one_where_there_is_nothing_else() {
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    let cross = street.map.lattice().across().clone();
    let far = Seat {
        runs_up: true,
        corridor: STREET,
        along: (cross.start_px(8), cross.end_px(9)),
        is_under_a_cut: false,
    };
    let (from, to) = (
        cross.coordinate_at(far.along.0),
        cross.coordinate_at(far.along.1),
    );
    // One piece of three tiles on the stretch.
    shut_the_sidewalks(&mut street, [from + 2, from + 6].into_iter());
    for ask in 0..200 {
        assert!(street.with(|streets| body.be_seated_on(streets, far)));
        let free = free_round(&street, body.lane().place);
        assert!(free >= 4, "ask {ask}: {free} tiles free");
    }
    // The whole stretch in such pieces: he is not one fewer for it.
    let mut street = Street::new();
    let mut body = street.walker(200.0, true);
    shut_the_sidewalks(&mut street, (from - 4..=to + 4).step_by(4));
    assert!(street.with(|streets| body.be_seated_on(streets, far)));
    let lane = body.lane();
    assert!(lane.runs_up && lane.corridor == STREET);
    assert!((far.along.0..=far.along.1).contains(&lane.along()));
}

/// Where the rig's field looks, along the street that runs across.
fn body_along(street: &Street) -> f64 {
    street.field.looks_at().x()
}

/// The places a lane's survey hands out are ones a walker takes, and none of them is on a body.
#[test]
fn a_walker_is_taken_at_every_place_the_survey_of_his_lane_hands_out() {
    let mut street = Street::new();
    let (up, cross) = {
        let lattice = street.map.lattice();
        (lattice.up().clone(), lattice.across().clone())
    };
    let row = cross.end_of(3) + 6;
    let body: Vec<Cell> = (0..up.road_lanes()[0] + 1)
        .map(|across| Cell::new((up.start_of(STREET) + across) as i32, row as i32))
        .collect();
    street
        .today
        .obstruct_tiles(BodyOwner::Garbage(0), &body, false);
    let grounds = Rc::clone(street.kit.curb_grounds());
    let places = crate::walkers::Places::new(move || {
        Box::new(crate::walkers::Walker::new(WalkerId(0), &grounds, 1))
    });
    let walks = up.sidewalk_lanes();
    let run = LaneRun {
        vertical: true,
        corridor: STREET,
        offset: walks[0],
        direction: 1.0,
    };
    let line = CrowdLanes::walker_lane_center(&up, STREET, walks[0], walks);
    let bounds = (cross.start_px(3), cross.end_px(5));
    let lattice = Rc::new(street.map.lattice().clone());
    for roll in 0..60 {
        let along = places.place_within(city(&street), run, bounds, f64::from(roll) / 60.0);
        let place = run.point(along.expect("somewhere is open"), line);
        let id = CrowdId::Walker(WalkerId(1));
        let kind = Box::new(crate::walkers::Walker::new(
            WalkerId(1),
            street.kit.curb_grounds(),
            1,
        ));
        let down = SetDown::Here {
            place,
            heading: run.heading(),
            speed: Some(PACE),
        };
        let taken = street.with(|streets| {
            crate::walkers::Body::new(id, kind, &lattice, 1, down, streets).map(|_| ())
        });
        assert_eq!(taken, Ok(()), "at {place:?}");
    }
    let on_it = (cross.px_of(row), cross.px_of(row + 1));
    assert!(
        places
            .stretches_within(city(&street), run, on_it)
            .is_empty()
    );
}

/// The tiles his lane comes to where it goes over the road before him, painted as a crosswalk.
fn with_a_crosswalk() -> (CityMap, Cell) {
    let mut first = Cell::ZERO;
    let map = streets_with(|draft| {
        let lattice = draft.laid().lattice().clone();
        let (up, across) = (lattice.up(), lattice.across());
        let row = across.start_of(STREET) + across.sidewalk_lanes()[0];
        for offset in up.road_lanes() {
            let tile = Cell::new((up.start_of(STREET) + offset) as i32, row as i32);
            draft.set_tile(tile, TileType::Crossing);
        }
        first = Cell::new(
            (up.start_of(STREET) + up.road_lanes()[0]) as i32,
            row as i32,
        );
    });
    (map, first)
}

/// A scene puts people where its picture has them, a crosswalk among those places, and no roll puts anybody on one.
#[test]
fn a_scene_may_stand_somebody_on_a_crosswalk_and_no_roll_does() {
    let (map, first) = with_a_crosswalk();
    let mut street = Street::on(map);
    let on_it = city(&street).tile_to_world(first);
    let line = Street::at(&street.map, 0.0).y();
    let there = Vec2::new(on_it.x(), line);
    let mut body = street.walker_at(2, there, Vec2::RIGHT, true);
    let beside_one = Street::new().walker_if_it_takes_him(2, there, Vec2::RIGHT, true);
    assert!(beside_one.is_err(), "no road takes him but by a crosswalk");
    for _ in 0..300 {
        street.with(|streets| body.be_placed_anew(streets, 0.0));
        let tile = tile_under(&street, body.lane().place);
        assert!(
            !facts::Tile::is_road(city(&street).tile_at(tile)),
            "rolled onto {tile:?}"
        );
    }
}

/// The bare streets with the street that runs up made a precinct over two blocks, paved from wall to wall, and
/// somebody who walks down it on one of its middle lanes.
fn in_a_precinct(row: i64) -> (Street, crate::walkers::Body) {
    let map = streets_with(|draft| {
        let lattice = draft.laid().lattice().clone();
        let (up, across) = (lattice.up(), lattice.across());
        let paved = CellRect::at(
            Cell::new(up.start_of(STREET) as i32, across.end_of(2) as i32),
            Cell::new(
                up.width() as i32,
                (across.start_of(4) - across.end_of(2)) as i32,
            ),
        );
        for tile in paved.cells() {
            draft.set_tile(tile, TileType::Sidewalk);
        }
        draft.add_precinct(PrecinctSpan {
            runs_up: true,
            corridor: STREET,
            from_block: 2,
            to_block: 3,
        });
    });
    let mut street = Street::on(map);
    let lattice = street.map.lattice().clone();
    let (up, cross) = (lattice.up(), lattice.across());
    let lanes = up.every_lane();
    let line = CrowdLanes::walker_lane_center(up, STREET, lanes[2], lanes);
    let at = Vec2::new(line, cross.px_of(row) + 16.0);
    let lent = CityNow {
        map: &street.map,
        today: &street.today,
    };
    street.field.center_on(lent, at);
    let body = street.walker_at(3, at, Vec2::DOWN, true);
    (street, body)
}

fn row_of_the_precinct(street: &Street, row: i64, lanes: std::ops::Range<i64>) -> Vec<Cell> {
    let first = street.map.lattice().up().start_of(STREET);
    lanes
        .map(|lane| Cell::new((first + lane) as i32, row as i32))
        .collect()
}

/// A shut row: how far below him, and from which lane up to which.
type Shut = (i64, i64, i64);

#[test]
fn walls_across_a_precinct_turn_him_round_and_gaps_that_line_up_do_not() {
    let probe = Street::new();
    let lattice = probe.map.lattice().clone();
    let wide = lattice.up().width();
    let start = lattice.across().block_middle(2) - 4;
    let half = wide / 2;
    // Each case: the rows that are shut, by how far below him and which lanes.
    let cases: [(&str, &[Shut], bool); 5] = [
        ("a wall of one row", &[(4, 0, wide)], false),
        ("half of it shut", &[(4, 0, half)], true),
        (
            "two halves in rows side by side",
            &[(4, 0, half), (5, half, wide)],
            false,
        ),
        (
            "the two halves with an open row between",
            &[(4, 0, half), (6, half, wide)],
            true,
        ),
        (
            "half of it shut and past an open row all of it",
            &[(2, 0, half), (9, 0, wide)],
            true,
        ),
    ];
    for (what, rows, gets_by) in cases {
        let (mut street, mut body) = in_a_precinct(start);
        let shut: Vec<Cell> = rows
            .iter()
            .flat_map(|(below, from, to)| row_of_the_precinct(&street, start + below, *from..*to))
            .collect();
        street
            .today
            .obstruct_tiles(BodyOwner::Garbage(0), &shut, false);
        let mut row = start;
        for _ in 0..(10.0 * 32.0 / PACE / STEP) as u32 {
            street.goes_for(&mut body, STEP);
            let tile = tile_under(&street, body.lane().place);
            assert!(!shut.contains(&tile), "{what}: he stands in it at {tile:?}");
            row = row.max(i64::from(tile.y));
        }
        assert_eq!(row > start + 6, gets_by, "{what}: he came to row {row}");
    }
}

/// Out of a precinct he goes on by one of the street's sidewalks.
#[test]
fn at_the_end_of_a_precinct_he_goes_over_to_a_sidewalk() {
    let lattice = Street::new().map.lattice().clone();
    let end = lattice.across().start_of(4);
    let (mut street, mut body) = in_a_precinct(end - 4);
    let walks = lattice.up().sidewalk_lanes().to_vec();
    assert!(!walks.contains(&body.lane().lane));
    for _ in 0..600 {
        street.goes_for(&mut body, STEP);
        if body.lane().runs_up && i64::from(tile_under(&street, body.lane().place).y) > end + 8 {
            break;
        }
    }
    let lane = body.lane();
    assert!(
        !lane.runs_up || walks.contains(&lane.lane),
        "on lane {}",
        lane.lane
    );
}

/// The bare streets with one street across cut out from the middle of a block to the middle of another, and somebody on
/// it near its right end, walking off it, with the camera so far below him.
fn on_a_stretch(number: u32, camera_below: f64) -> (Street, crate::walkers::Body, i64, i64) {
    let mut ends = (0, 0);
    let map = streets_with(|draft| {
        let lattice = draft.laid().lattice().clone();
        let (up, across) = (lattice.up(), lattice.across());
        ends = (up.block_middle(2), up.block_middle(6));
        let street = CellRect::at(
            Cell::new(ends.0 as i32, across.start_of(STREET) as i32),
            Cell::new((ends.1 - ends.0) as i32, across.width() as i32),
        );
        let mut tiles = OrderedMap::new();
        for tile in street.cells() {
            tiles.insert(tile, draft.so_far().tile_at(tile));
        }
        draft.lay_a_scene(AuthoredScene {
            stretch: Some(Stretch {
                tiles,
                ..Stretch::default()
            }),
            ..AuthoredScene::default()
        });
    });
    let mut street = Street::on(map);
    let right = street.map.lattice().up().px_of(ends.1);
    let line = Street::at(&street.map, 0.0).y();
    let at = Vec2::new(right - 100.0, line);
    let lent = CityNow {
        map: &street.map,
        today: &street.today,
    };
    street.field.center_on(lent, at + Vec2::DOWN * camera_below);
    street.field.use_stretch(lent);
    let body = street.walker_at(number, at, Vec2::RIGHT, true);
    (street, body, ends.0, ends.1)
}

/// A stretch's streets stop at its ends: whoever comes to one out of view comes in again at an end, and in view turns
/// round. Nobody goes on by a plan there, which would know of no end.
#[test]
fn at_the_end_of_a_stretch_he_comes_in_again_out_of_view_and_turns_round_in_it() {
    let (mut at_the_left, mut at_the_right) = (0, 0);
    for number in 4..24 {
        let (mut street, mut body, first, past) = on_a_stretch(number, 3000.0);
        street.is_seen = false;
        for _ in 0..90 {
            let before = body.lane().place;
            street.goes_for(&mut body, STEP);
            assert!(!body.core.plan.is_laid());
            let tile = tile_under(&street, body.lane().place);
            assert!(street.map.in_stretch(tile), "off it at {tile:?}");
            if body.lane().place.distance_to(before) > 16.0 {
                let column = i64::from(tile.x);
                at_the_left += u32::from(column == first && body.lane().direction > 0.0);
                at_the_right += u32::from(column == past - 1 && body.lane().direction < 0.0);
                assert!(column == first || column == past - 1, "came in at {column}");
            }
        }
    }
    assert!(
        at_the_left > 0 && at_the_right > 0,
        "{at_the_left}, {at_the_right}"
    );
    let (mut street, mut body, _, past) = on_a_stretch(4, 0.0);
    let right = street.map.lattice().up().px_of(past);
    for _ in 0..90 {
        street.goes_for(&mut body, STEP);
        assert!(
            right - body.lane().place.x() < 200.0,
            "he stays at this end"
        );
    }
    assert_eq!(body.lane().heading, Vec2::LEFT);
}
