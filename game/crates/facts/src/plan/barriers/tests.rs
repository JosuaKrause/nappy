//! The bodies of a region's wall, on a street of the game's sizes with a lamp, a tree, a light or a door put where the wall
//! would stand, and the bodies in an alley's two mouths.

use super::*;
use crate::map::today::drawn::{game_lattice, streets};
use base::StreetSide;
use rows::event_def::Pavement as Lane;

const STREET: StreetId = StreetId {
    junction: Cell::new(3, 3),
    runs_up: false,
};
const UP_THE_SCREEN: StreetId = StreetId {
    junction: Cell::new(3, 3),
    runs_up: true,
};
/// The row a region's wall is made of.
const WALL: &str = "roadblock";

fn catalogue() -> EventCatalogue {
    let lattice = Rc::new(game_lattice());
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice)
}

fn street(key: StreetId) -> Segment {
    Segment::new(&game_lattice(), key.junction, !key.runs_up)
}

/// What stands on a street, by how many tiles along it from its first junction.
#[derive(Clone, Copy)]
enum Thing {
    Lamp(i32),
    Light(i32),
    Tree(i32),
    /// The mouth of an alley two tiles wide, in the houses on the street's far side.
    Alley(i32),
}

/// The streets with `things` on the first sidewalk of the street `key`.
fn map_with(key: StreetId, things: &[Thing]) -> CityMap {
    let lattice = game_lattice();
    let rect = street(key).tile_rect();
    let along = |n: i32| {
        if key.runs_up {
            rect.position + Cell::DOWN * n
        } else {
            rect.position + Cell::RIGHT * n
        }
    };
    let curb = lattice.streets(key.runs_up).curb_lanes()[0];
    let side = StreetSide::new(&lattice, key, curb);
    let band = lattice
        .grid()
        .rect_of(lattice.sidewalk_bands(rect, !key.runs_up)[0]);
    // The middle of the sidewalk, where the wall's body stands, `n` tiles along.
    let middle_at = |n: i32| {
        let tile = lattice.grid().middle_of(along(n));
        if key.runs_up {
            Vec2::new(band.center().x(), tile.y())
        } else {
            Vec2::new(tile.x(), band.center().y())
        }
    };
    let mut draft = streets(&lattice);
    let mut fixtures = Vec::new();
    for thing in things {
        let foot_at = |n| Rect::at(middle_at(n) - Vec2::ONE * 2.0, Vec2::ONE * 4.0);
        match *thing {
            Thing::Lamp(n) => fixtures.push(Fixture::on_a_side(
                FixtureKind::StreetLamp,
                foot_at(n),
                &side,
                side.toward_the_road(),
            )),
            Thing::Light(n) => fixtures.push(Fixture::on_a_side(
                FixtureKind::TrafficLight,
                foot_at(n),
                &side,
                side.toward_the_road(),
            )),
            Thing::Tree(n) => fixtures.push(Fixture::new(
                FixtureKind::StreetTree,
                middle_at(n),
                along(n),
                key,
                Vec2::ZERO,
            )),
            Thing::Alley(n) => {
                let mouth = CellRect::new(along(n).x, rect.end().y, 2, 3);
                draft.fill_rect(mouth, TileType::Alley);
            }
        }
    }
    draft.lay_fixtures(CityFixtures::new(&fixtures, lattice.grid()));
    draft.finish()
}

fn wall_on(
    map: &CityMap,
    key: StreetId,
    at_a: bool,
    doors: Option<&FrontPlaces>,
) -> Vec<EventPlan> {
    let today = Today::new(map);
    let now = CityNow { map, today: &today };
    place_hard_on(&catalogue(), now, &street(key), WALL, at_a, doors)
}

/// How many tiles in from the mouth at its end a wall stands.
fn tiles_in(map: &CityMap, key: StreetId, at_a: bool, wall: &[EventPlan]) -> i32 {
    let rect = street(key).tile_rect();
    let at = map.grid().tile_at(wall[0].placed_at());
    let (first, last, here) = if key.runs_up {
        (rect.position.y, rect.end().y - 1, at.y)
    } else {
        (rect.position.x, rect.end().x - 1, at.x)
    };
    if at_a { here - first } else { last - here }
}

/// How far in the wall at the street's first junction stands with `things` there.
fn stands_in(things: &[Thing]) -> i32 {
    let map = map_with(STREET, things);
    tiles_in(&map, STREET, true, &wall_on(&map, STREET, true, None))
}

#[test]
fn a_wall_is_a_body_on_each_sidewalk_and_one_as_long_as_the_road_between() {
    let map = map_with(STREET, &[]);
    let row = catalogue().by_id(WALL).expect("the wall's row");
    for key in [STREET, UP_THE_SCREEN] {
        for at_a in [true, false] {
            let wall = wall_on(&map, key, at_a, None);
            let segment = street(key);
            let mouth = map.grid().rect_of(segment.mouth_rect(at_a));
            let across = segment.is_horizontal();
            let places: Vec<Vec2> = wall.iter().map(EventPlan::placed_at).collect();
            let section = segment.section(map.lattice());
            assert_eq!(places, StreetSpread::by_bands(mouth, across, section));
            assert_eq!(wall.len(), 3);
            for body in &wall {
                assert_eq!(body.row_id(), WALL);
                assert_eq!(
                    body.row().sidewalk_lane(),
                    sealed_draft(&row, true).pavement_side
                );
            }
            // The two on the sidewalks are a point of one tile and keep the row's guards, the road's has none.
            assert!(!wall[0].row().body().spans_the_road());
            assert_eq!(wall[0].row().look().guard_sides(), row.look().guard_sides());
            assert!(!wall[2].row().body().spans_the_road());
            let road = &wall[StreetSpread::ROAD as usize];
            assert!(road.row().body().spans_the_road());
            assert!(road.row().look().guard_sides().is_empty());
        }
    }
    assert!(
        !row.look().guard_sides().is_empty(),
        "or the last lines say nothing"
    );
}

/// A body is a tile's reach either way, so it is over a lamp on its own tile and on the one beside it.
#[test]
fn a_wall_stands_in_from_its_mouth_until_it_is_in_the_way_of_nothing() {
    assert_eq!(stands_in(&[]), 0);
    assert_eq!(stands_in(&[Thing::Lamp(0)]), 2);
    assert_eq!(stands_in(&[Thing::Lamp(1)]), 3);
    assert_eq!(stands_in(&[Thing::Tree(0)]), 2);
    // Never deeper than three tiles, whatever stands there; where nothing helps it stays in the mouth.
    assert_eq!(stands_in(&[Thing::Lamp(0), Thing::Lamp(3)]), 0);
    assert_eq!(
        stands_in(&[Thing::Lamp(0), Thing::Lamp(2)]),
        0,
        "the fourth is free"
    );
    assert_eq!(stands_in(&[Thing::Lamp(5)]), 0);
    // From the other end the same, counted from there, and up the screen too.
    for key in [STREET, UP_THE_SCREEN] {
        let rect = street(key).tile_rect();
        let long = rect.size.x.max(rect.size.y);
        let map = map_with(key, &[Thing::Lamp(long - 1)]);
        assert_eq!(
            tiles_in(&map, key, false, &wall_on(&map, key, false, None)),
            2
        );
        assert_eq!(
            tiles_in(&map, key, true, &wall_on(&map, key, true, None)),
            0
        );
    }
}

/// A door is worth more than a lamp's foot, and that more than a tree's pit: it stands where the least is lost, and of two
/// places as good in the one nearer its mouth.
#[test]
fn a_wall_gives_way_first_to_a_door_then_to_a_foot_then_to_a_pit() {
    assert_eq!(stands_in(&[Thing::Tree(0), Thing::Lamp(3)]), 0);
    assert_eq!(stands_in(&[Thing::Lamp(0), Thing::Tree(3)]), 2);
    let doors_at = |map: &CityMap, columns: &[i32]| {
        let mut doors = FrontPlaces::default();
        let rect = map.grid().rect_of(street(STREET).tile_rect());
        for n in columns {
            let x = rect.position.x() + 32.0 * f64::from(*n) + 16.0;
            doors.add(Vec2::new(x, rect.position.y()));
        }
        doors
    };
    let with_doors = |things: &[Thing], columns: &[i32]| {
        let map = map_with(STREET, things);
        let doors = doors_at(&map, columns);
        let wall = wall_on(&map, STREET, true, Some(&doors));
        tiles_in(&map, STREET, true, &wall)
    };
    assert_eq!(with_doors(&[], &[]), 0);
    assert_eq!(with_doors(&[], &[0]), 2);
    // Over a lamp's foot and in a pit before a door is shut.
    assert_eq!(with_doors(&[Thing::Lamp(3), Thing::Tree(3)], &[0]), 2);
    assert_eq!(with_doors(&[Thing::Lamp(0), Thing::Tree(0)], &[3]), 0);
    // The fronts look down on the streets across the screen; one up the screen has none.
    let map = map_with(UP_THE_SCREEN, &[]);
    let mut doors = FrontPlaces::default();
    let rect = map.grid().rect_of(street(UP_THE_SCREEN).tile_rect());
    doors.add(rect.position + Vec2::new(16.0, 0.0));
    let wall = wall_on(&map, UP_THE_SCREEN, true, Some(&doors));
    assert_eq!(tiles_in(&map, UP_THE_SCREEN, true, &wall), 0);
}

/// A door is shut from as far as the wall's body and hers reach together: 39 px along the front from the body's middle is
/// within it, so the wall goes on until the door is out of reach.
#[test]
fn a_door_is_shut_by_a_body_her_own_width_away() {
    let map = map_with(STREET, &[]);
    let rect = map.grid().rect_of(street(STREET).tile_rect());
    let mut doors = FrontPlaces::default();
    doors.add(rect.position + Vec2::new(16.0 + 39.0, 0.0));
    let wall = wall_on(&map, STREET, true, Some(&doors));
    assert_eq!(tiles_in(&map, STREET, true, &wall), 3);
}

/// Only a row that keeps off the trees' pits gives way to one.
#[test]
fn a_row_that_may_stand_in_a_pit_does_not_give_way_to_one() {
    let rows = catalogue();
    let careless = rows
        .all()
        .iter()
        .find(|row| {
            row.has_a_body()
                && !row.stands_in_ranks()
                && !row.body().keeps_off_tree_pits()
                && !row.ends_the_day()
                && !row.detains_her()
        })
        .expect("a row that keeps off no pit");
    let map = map_with(STREET, &[Thing::Tree(0)]);
    let today = Today::new(&map);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let wall = place_hard_on(&rows, now, &street(STREET), careless.id(), true, None);
    assert_eq!(tiles_in(&map, STREET, true, &wall), 0);
}

/// An opening between the wall and its junction would let her round it, so it keeps two tiles this side of the first.
#[test]
fn a_wall_never_stands_behind_the_first_alley() {
    assert_eq!(stands_in(&[Thing::Lamp(1), Thing::Alley(5)]), 3);
    assert_eq!(stands_in(&[Thing::Lamp(1), Thing::Alley(4)]), 0);
    assert_eq!(stands_in(&[Thing::Lamp(0), Thing::Alley(4)]), 2);
    assert_eq!(stands_in(&[Thing::Lamp(0), Thing::Alley(3)]), 0);
    assert_eq!(stands_in(&[Thing::Lamp(0), Thing::Alley(0)]), 0);
    // Counted from the wall's own end.
    let long = street(STREET).tile_rect().size.x;
    let map = map_with(STREET, &[Thing::Lamp(long - 1), Thing::Alley(long - 6)]);
    let wall = wall_on(&map, STREET, false, None);
    assert_eq!(tiles_in(&map, STREET, false, &wall), 2);
    let map = map_with(STREET, &[Thing::Lamp(long - 1), Thing::Alley(long - 5)]);
    let wall = wall_on(&map, STREET, false, None);
    assert_eq!(tiles_in(&map, STREET, false, &wall), 0);
}

#[test]
fn a_mouth_is_each_run_of_alley_tiles_beside_the_street() {
    let mut draft = streets(&game_lattice());
    let rect = street(STREET).tile_rect();
    // Two in the houses below and one above, which ends with the street.
    let alleys = [
        CellRect::new(rect.position.x + 1, rect.end().y, 1, 2),
        CellRect::new(rect.position.x + 4, rect.end().y, 2, 2),
        CellRect::new(rect.end().x - 2, rect.position.y - 1, 2, 1),
    ];
    for alley in alleys {
        draft.fill_rect(alley, TileType::Alley);
    }
    let map = draft.finish();
    let today = Today::new(&map);
    let row = |x: std::ops::Range<i32>, y: i32| x.map(|x| Cell::new(x, y)).collect::<Vec<_>>();
    let left = rect.position.x;
    assert_eq!(
        mouths_onto(
            CityNow {
                map: &map,
                today: &today
            },
            &street(STREET)
        ),
        [
            row(rect.end().x - 2..rect.end().x, rect.position.y),
            row(left + 1..left + 2, rect.end().y - 1),
            row(left + 4..left + 6, rect.end().y - 1),
        ]
    );
}

#[test]
fn a_wall_takes_down_the_lights_of_its_own_street_it_stands_over() {
    // A light at each place the wall could stand, so that it stays in the mouth, over the first two.
    let map = map_with(STREET, &[0, 1, 2, 3].map(Thing::Light));
    let today = Today::new(&map);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let wall = wall_on(&map, STREET, true, None);
    let first = street(STREET).tile_rect().position;
    let standing = map.fixtures().of_kind(FixtureKind::TrafficLight);
    assert_eq!(standing[0].tile().x, first.x);
    let lights = [standing[0].place(), standing[1].place()];
    assert_eq!(lights_in_a_wall(now, &street(STREET), &wall), lights);
    // Told once though two bodies stand over it, and not for a street it is not on.
    let twice = [wall.clone(), wall.clone()].concat();
    assert_eq!(lights_in_a_wall(now, &street(STREET), &twice), lights);
    assert!(lights_in_a_wall(now, &street(UP_THE_SCREEN), &wall).is_empty());
    assert!(lights_in_a_wall(now, &street(STREET), &[]).is_empty());
}

// ------------------------------------------------------------------------------------------- in an alley's mouth ---

/// An alley up the screen and one across it, two tiles wide, each with whether it runs up.
fn alleys() -> [(CellRect, bool); 2] {
    let block = game_lattice().block_rect(Cell::new(3, 3));
    let at = block.position;
    [
        (CellRect::new(at.x + 3, at.y, 2, block.size.y), true),
        (CellRect::new(at.x, at.y + 3, block.size.x, 2), false),
    ]
}

/// A round body half as wide as an alley, as the regions' walls stand in one.
fn round_row(rows: &EventCatalogue, vertical: bool) -> Rc<EventDef> {
    let wall = rows.by_id(WALL).expect("the wall's row");
    let mut draft = sealed_draft(&wall, true);
    let reach = alley_mouth_body_reach(&game_lattice(), vertical);
    draft.body = wall.body().reshaped(GroundShape::point(reach));
    draft.build()
}

#[test]
fn a_round_wall_stands_in_the_end_row_of_an_alley() {
    let map = map_with(STREET, &[]);
    let rows = catalogue();
    assert_eq!(alley_mouth_body_reach(map.lattice(), true), 32.0);
    assert_eq!(alley_mouth_body_reach(map.lattice(), false), 32.0);
    for (alley, vertical) in alleys() {
        let row = round_row(&rows, vertical);
        let ground = map.grid().rect_of(alley);
        let along = if vertical { Vec2::DOWN } else { Vec2::RIGHT };
        for at_start in [true, false] {
            let wall = |doors: &[EventPlan]| {
                alley_mouth_wall(&map, alley, vertical, at_start, &row, doors).placed_at()
            };
            let middle = map
                .grid()
                .rect_of(alley_mouth_rect(alley, vertical, at_start))
                .center();
            assert_eq!(wall(&[]), middle);
            assert!(ground.has_point(middle));
            // A door's body beside the mouth sends it a tile deeper; one that only comes near does not.
            let out = if at_start { -along } else { along };
            let door = |away: f64| {
                let door = round_row(&rows, vertical);
                EventPlan::new(&door, middle + out * away, &[])
            };
            assert_eq!(door(0.0).obstructs_within(), 32.0);
            assert_eq!(wall(&[door(63.0)]), middle - out * 32.0);
            assert_eq!(wall(&[door(64.0)]), middle);
            assert_eq!(wall(&[door(200.0), door(63.0)]), middle - out * 32.0);
            // Somebody with no body there is in nobody's way.
            let bodiless = rows.all().iter().find(|row| !row.has_a_body());
            let bodiless = EventPlan::new(bodiless.expect("a row with no body"), middle, &[]);
            assert_eq!(bodiless.obstructs_within(), 0.0);
            assert_eq!(wall(&[bodiless]), middle);
        }
    }
}

/// A row that fills what it stands in is made as wide as the alley, begins at the mouth's outer edge and looks out.
#[test]
fn a_filling_wall_begins_at_the_edge_of_the_mouth_and_looks_out() {
    let map = map_with(STREET, &[]);
    let rows = catalogue();
    let filling = rows
        .all()
        .iter()
        .find(|row| !row.body().fills_as().is_empty())
        .expect("a row that fills a sidewalk");
    for (alley, vertical) in alleys() {
        let ground = map.grid().rect_of(alley);
        for at_start in [true, false] {
            let wall = |doors: &[EventPlan]| {
                alley_mouth_wall(&map, alley, vertical, at_start, filling, doors)
            };
            let plan = wall(&[]);
            let shut = plan.shut_ground().bounds(0.0);
            let out = match (vertical, at_start) {
                (true, true) => Vec2::UP,
                (true, false) => Vec2::DOWN,
                (false, true) => Vec2::LEFT,
                (false, false) => Vec2::RIGHT,
            };
            assert_eq!(plan.faces(), out);
            let (edge, wide, across) = match (vertical, at_start) {
                (true, true) => (shut.position.y() - ground.position.y(), shut.size.x(), 64.0),
                (true, false) => (shut.end().y() - ground.end().y(), shut.size.x(), 64.0),
                (false, true) => (shut.position.x() - ground.position.x(), shut.size.y(), 64.0),
                (false, false) => (shut.end().x() - ground.end().x(), shut.size.y(), 64.0),
            };
            assert_eq!((edge, wide), (0.0, across), "{vertical} {at_start}");
            // And a tile deeper where a door's body is on its ground.
            let door = EventPlan::new(&round_row(&rows, vertical), plan.placed_at(), &[]);
            let deeper = wall(&[door]);
            assert_eq!(deeper.placed_at(), plan.placed_at() - out * 32.0);
            assert_eq!(deeper.faces(), out);
        }
    }
}

// ----------------------------------------------------------------------------------------- a row made to stand ---

/// Whatever stands as a barrier leaves nothing behind; at the curb stands what may stand in any lane or is parked.
#[test]
fn a_sealed_row_leaves_nothing_and_stands_at_the_curb_where_it_may() {
    let rows = catalogue();
    let (mut moved, mut left) = (0, 0);
    for row in rows.all() {
        let lane = row.sidewalk_lane();
        let at_the_curb = sealed_variant(row, true);
        let as_it_is = sealed_variant(row, false);
        for sealed in [&at_the_curb, &as_it_is] {
            assert_eq!(sealed.id(), row.id());
            assert!(sealed.leaves_behind().is_empty() && sealed.scar_id().is_empty());
            assert!(sealed.calls_in().is_empty());
        }
        left += usize::from(!row.leaves_behind().is_empty());
        assert_eq!(as_it_is.sidewalk_lane(), lane);
        let may_be_moved = [Lane::Any, Lane::Parked].contains(&lane);
        moved += usize::from(may_be_moved);
        let wanted = if may_be_moved { Lane::AtTheKerb } else { lane };
        assert_eq!(at_the_curb.sidewalk_lane(), wanted, "{}", row.id());
    }
    assert!(moved > 0 && left > 0);
    for lane in [Lane::Any, Lane::Parked, Lane::AgainstTheBuilding] {
        assert!(
            rows.all().iter().any(|row| row.sidewalk_lane() == lane),
            "{lane:?}"
        );
    }
}
