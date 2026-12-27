//! How far a tile is clear for each kind of the crowd, on drawn streets with the day written on them.

use super::ClearGround;
use crate::walkers::tests::{bare_streets, streets_with};
use base::{Cell, CellRect, OrderedMap, ShutLanes, crowd_numbers};
use facts::{
    AuthoredScene, BodyOwner, CityMap, CityNow, ClosureKind, HeldFor, PrecinctSpan, RoadClosure,
    Stretch, Today, WorldMap,
};
use ports::ClearRuns;

const STREET: i64 = 3;
/// How far a look reaches in these cases.
const FAR: u32 = 9;
/// What a case's runs are when the fourth tile down ends them.
const STOPPED: u32 = 3;
const KINDS: [i64; 3] = [
    ClearGround::WALKER,
    crowd_numbers::CAR_VERTICAL,
    crowd_numbers::CAR_HORIZONTAL,
];

struct Ground {
    map: CityMap,
    today: Today,
    clear: ClearGround,
}

impl Ground {
    fn of(map: CityMap) -> Self {
        let mut ground = Self {
            today: Today::new(&map),
            map,
            clear: ClearGround::default(),
        };
        ground.refresh();
        ground
    }
    fn refresh(&mut self) {
        self.clear.refresh(CityNow {
            map: &self.map,
            today: &self.today,
        });
    }
    /// A tile of the street that runs up: so many tiles across it, in the middle of a block.
    fn tile(&self, across: i64) -> Cell {
        let lattice = self.map.lattice();
        Cell::new(
            (lattice.up().start_of(STREET) + across) as i32,
            lattice.across().block_middle(3) as i32,
        )
    }
    fn sidewalk(&self) -> Cell {
        self.tile(self.map.lattice().up().sidewalk_lanes()[0])
    }
    fn lane(&self) -> Cell {
        self.tile(self.map.lattice().up().road_lanes()[0])
    }
    /// For a walker, a car going up or down and a car going across: how many tiles of a look down that starts four tiles
    /// above `tile` are clear.
    fn runs(&self, tile: Cell) -> [u32; 3] {
        KINDS.map(|kind| {
            self.clear
                .clear_run(kind, tile + Cell::UP * 4, Cell::DOWN, FAR)
        })
    }
}

#[test]
fn an_open_street_is_clear_to_every_kind_as_far_as_is_asked() {
    let ground = Ground::of(bare_streets());
    assert_eq!(ground.runs(ground.sidewalk()), [FAR; 3]);
    assert_eq!(ground.runs(ground.lane()), [FAR; 3]);
}

#[test]
fn a_street_held_for_the_day_is_shut_to_every_kind_once_refreshed() {
    let mut ground = Ground::of(bare_streets());
    let tile = ground.sidewalk();
    let street = ground.map.street_network().segment_containing(tile);
    let key = street.expect("a street").key();
    ground.today.hold_segment(key, HeldFor::Closure);
    assert_eq!(ground.runs(tile), [FAR; 3], "until the next refresh");
    ground.refresh();
    let from = tile + Cell::UP;
    for kind in KINDS {
        assert_eq!(ground.clear.clear_run(kind, from, Cell::DOWN, FAR), 0);
    }
}

#[test]
fn a_closed_streets_ground_is_shut_to_every_kind() {
    let mut ground = Ground::of(bare_streets());
    let tile = ground.sidewalk();
    let street = *ground
        .map
        .street_network()
        .segment_containing(tile)
        .expect("a street");
    let closure = RoadClosure::of_a_street(ClosureKind::Roadworks, street);
    ground.today.close_streets(&ground.map, &[closure], &[]);
    assert!(ground.today.is_closed(tile), "the case needs it shut");
    ground.refresh();
    let from = tile + Cell::UP;
    for kind in KINDS {
        assert_eq!(ground.clear.clear_run(kind, from, Cell::DOWN, FAR), 0);
    }
}

#[test]
fn a_soft_seal_shuts_a_walker_and_no_car() {
    let mut ground = Ground::of(bare_streets());
    let tile = ground.sidewalk();
    ground.today.seal_soft_tile(tile);
    ground.refresh();
    assert_eq!(ground.runs(tile), [STOPPED, FAR, FAR]);
}

/// A walker is stopped by the ground under a body, and a car by its lane where a body shuts it.
#[test]
fn a_body_ends_the_run_of_the_kinds_it_stops() {
    let mut ground = Ground::of(bare_streets());
    let (sidewalk, lane) = (ground.sidewalk(), ground.lane());
    let owner = BodyOwner::Garbage(0);
    ground.today.obstruct_tiles(owner, &[sidewalk], false);
    ground.refresh();
    assert_eq!(
        ground.runs(sidewalk),
        [STOPPED, FAR, FAR],
        "on the sidewalk"
    );
    ground.today.release_obstruction(owner);
    ground.today.obstruct_tiles(owner, &[lane], false);
    ground.refresh();
    assert_eq!(ground.runs(lane), [STOPPED, STOPPED, FAR], "in a lane");
    assert_eq!(ground.runs(sidewalk), [FAR; 3], "what is gone is clear");
}

/// Only the ground round a body is worked out again, and it says what working out the whole city would.
#[test]
fn a_body_put_down_or_taken_away_leaves_the_ground_as_a_whole_new_look_would() {
    let mut ground = Ground::of(bare_streets());
    let (sidewalk, lane) = (ground.sidewalk(), ground.lane());
    let far = sidewalk + Cell::DOWN * 40;
    let owners = [BodyOwner::Garbage(0), BodyOwner::Garbage(1)];
    let lattice = ground.map.lattice().clone();
    let shuts_more = |today: &mut Today, owner: BodyOwner| {
        let mut shut = ShutLanes::under(&lattice, &[sidewalk]);
        shut.shut_to_walkers(&[sidewalk + Cell::RIGHT]);
        today.obstruct_body(owner, &[sidewalk], &shut);
    };
    let steps: [&dyn Fn(&mut Today); 11] = [
        &|today| today.obstruct_tiles(owners[0], &[lane, lane + Cell::DOWN], false),
        &|today| today.obstruct_tiles(owners[1], &[sidewalk, far], false),
        &|today| today.release_obstruction(owners[0]),
        &|today| today.release_obstruction(owners[1]),
        // Where one stands another comes that shuts the tile beside it too; and one is put down again as it stood, but for that.
        &|today| today.obstruct_tiles(owners[0], &[sidewalk], false),
        &|today| shuts_more(today, owners[1]),
        &|today| today.release_obstruction(owners[1]),
        &|today| shuts_more(today, owners[0]),
        // The first again with something far off in the same step, and one gone as another comes there.
        &|today| today.obstruct_tiles(owners[0], &[sidewalk], false),
        &|today| {
            today.obstruct_tiles(BodyOwner::Garbage(2), &[far], false);
            shuts_more(today, owners[1]);
        },
        &|today| {
            today.release_obstruction(owners[0]);
            today.release_obstruction(owners[1]);
            today.obstruct_tiles(BodyOwner::Garbage(3), &[far + Cell::RIGHT], false);
        },
    ];
    for (number, step) in steps.iter().enumerate() {
        step(&mut ground.today);
        ground.refresh();
        let mut whole = ClearGround::default();
        whole.refresh(CityNow {
            map: &ground.map,
            today: &ground.today,
        });
        assert!(ground.clear.bits == whole.bits, "after step {number}");
    }
}

#[test]
fn a_precinct_is_a_street_to_a_walker_and_a_wall_to_a_car() {
    let ground = Ground::of(streets_with(|draft| {
        draft.add_precinct(PrecinctSpan {
            runs_up: true,
            corridor: STREET,
            from_block: 2,
            to_block: 4,
        });
    }));
    assert_eq!(ground.runs(ground.sidewalk()), [FAR, 0, 0]);
    assert_eq!(ground.runs(ground.lane()), [FAR, 0, 0]);
}

#[test]
fn the_void_round_a_stretch_ends_a_run() {
    let mut last = Cell::ZERO;
    let map = streets_with(|draft| {
        let lattice = draft.laid().lattice().clone();
        last = Cell::new(
            (lattice.up().start_of(STREET) + lattice.up().sidewalk_lanes()[0]) as i32,
            lattice.across().block_middle(3) as i32,
        );
        let mut tiles = OrderedMap::new();
        for tile in CellRect::at(last + Cell::UP * 8, Cell::new(1, 9)).cells() {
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
    let ground = Ground::of(map);
    let run = |kind| {
        ground
            .clear
            .clear_run(kind, last + Cell::UP * 4, Cell::DOWN, FAR)
    };
    assert_eq!(run(ClearGround::WALKER), 4);
    assert_eq!(run(crowd_numbers::CAR_VERTICAL), 4);
}

#[test]
fn the_edge_of_the_map_ends_a_run() {
    let ground = Ground::of(bare_streets());
    let across = ground.sidewalk().x;
    let run = |from: Cell, step: Cell| ground.clear.clear_run(ClearGround::WALKER, from, step, FAR);
    assert_eq!(run(Cell::new(across, 3), Cell::UP), 3);
    let size = CityNow {
        map: &ground.map,
        today: &ground.today,
    }
    .size_in_tiles();
    assert_eq!(run(Cell::new(across, size.y - 3), Cell::DOWN), 2);
}

#[test]
fn the_maps_first_column_is_clear_like_any_other() {
    let map = crate::walkers::tests::bare_streets();
    let today = facts::Today::new(&map);
    let mut clear = ClearGround::default();
    clear.refresh(facts::CityNow {
        map: &map,
        today: &today,
    });
    let from = base::Cell::new(0, 29);
    assert_eq!(
        clear.clear_run(ClearGround::WALKER, from, base::Cell::DOWN, 1),
        1
    );
}
