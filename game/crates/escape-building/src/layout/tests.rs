use super::*;

/// The stairs as the player drew them: an outside party's literal, written out apart from the plan's own rows.
const PLAYERS_DIAGRAM: [&str; 18] = [
    "..........",
    ".D........",
    ".Ft.......",
    ".Fmt......",
    ".bcmt.....",
    "...cmt....",
    "....cmt...",
    ".....cmtD.",
    "......cmF.",
    ".......cF.",
    ".......TF.",
    "......TMF.",
    ".....TMCb.",
    "....TMC...",
    "...TMC....",
    ".DTMC.....",
    ".FMC......",
    ".FC.......",
];

#[test]
fn both_stairwells_are_painted_as_the_player_drew_them() {
    let plan = Layout::laid();
    for part in [Part::StairwellLeft, Part::StairwellRight] {
        for (y, row) in (0..).zip(PLAYERS_DIAGRAM) {
            for (x, symbol) in (0..).zip(row.chars()) {
                let kind = plan.kind_at(part.origin() + Cell::new(x, y));
                let painted = match symbol {
                    '.' => kind == Kind::None,
                    'D' => kind == Kind::Door,
                    'F' => kind == Kind::StairwellFloor,
                    't' => kind == Kind::StairTopE,
                    'm' => kind == Kind::StairMiddleE,
                    'T' => kind == Kind::StairTopW,
                    'M' => kind == Kind::StairMiddleW,
                    'c' => kind == Kind::StairCornerE,
                    'C' => kind == Kind::StairCornerW,
                    'b' => kind == Kind::StairBlock,
                    _ => false,
                };
                assert!(
                    painted,
                    "{part:?} row {y} column {x}: {kind:?} for {symbol}"
                );
                let walks = "FtmTMD".contains(symbol);
                let at = part.origin() + Cell::new(x, y);
                assert_eq!(plan.is_walkable(at), walks, "{part:?} {x},{y}");
            }
        }
    }
}

#[test]
fn every_part_has_its_own_place_in_it_and_off_every_door() {
    let plan = Layout::laid();
    for part in Part::ALL {
        let tile = plan.start_of(part);
        assert_eq!(Part::at(tile), Some(part), "{}", part.name());
        assert_eq!(Part::at(part.origin()), Some(part));
        assert!(plan.is_walkable(tile) && plan.door_on(tile).is_none());
        // A wall just outside a part's floor answers as the floor beside it.
        assert_eq!(Part::at(part.origin() + Cell::new(-1, -1)), Some(part));
    }
    assert_eq!(plan.start, plan.start_of(Part::HallwaySecond));
    assert_eq!(Part::at(Cell::new(-17, 0)), None);
    assert_eq!(Part::at(Cell::new(400, 0)), None);
    for id in ["second", "first", "lobby"] {
        for side in ["left", "right"] {
            let name = format!("stairwell_{side}:landing_{id}");
            let door = plan.door(&name).expect("a door of the stairs").tile;
            assert_eq!(plan.place(&name), Some(door + Cell::DOWN), "{name}");
            assert!(plan.is_walkable(door + Cell::DOWN));
        }
    }
    assert_eq!(plan.place("nowhere"), None);
}

#[test]
fn the_doors_are_the_seven_pairs_and_each_leads_back() {
    let plan = Layout::laid();
    let pairs = [
        ("hallway_second:left", "stairwell_left:landing_second"),
        ("hallway_second:right", "stairwell_right:landing_second"),
        ("hallway_first:left", "stairwell_left:landing_first"),
        ("hallway_first:right", "stairwell_right:landing_first"),
        ("lobby:left", "stairwell_left:landing_lobby"),
        ("lobby:right", "stairwell_right:landing_lobby"),
        ("lobby:basement", "basement:entry"),
    ];
    assert_eq!(plan.doors.len(), pairs.len() * 2);
    for (a, b) in pairs {
        for (from, to) in [(a, b), (b, a)] {
            let door = plan.door(from).expect(from);
            assert_eq!(door.leads_to, to);
            // Its id names the part it is in, which the light goes by.
            let part = Part::at(door.tile).expect("in a part");
            assert_eq!(from.split(':').next(), Some(part.name()), "{from}");
            assert_eq!(plan.door_on(door.tile), Some(door));
        }
    }
}

#[test]
fn the_exit_is_a_walkable_emergency_exit_and_the_entrance_is_barred_in_the_lobbys_wall() {
    let plan = Layout::laid();
    assert_eq!(Part::at(plan.exit), Some(Part::Basement));
    assert_eq!(plan.kind_at(plan.exit), Kind::EmergencyExit);
    assert!(plan.is_walkable(plan.exit));
    assert_eq!(plan.walls.get(&plan.entrance), Some(&Kind::EntranceDoor));
}

#[test]
fn the_lobbys_wall_is_windows_but_for_the_lamps_the_lift_and_the_entrance() {
    let plan = Layout::laid();
    let origin = Part::Lobby.origin();
    let row: String = (0..HALLWAY_LENGTH)
        .map(|x| match plan.walls.get(&(origin + Cell::new(x, 0))) {
            Some(Kind::Window) => 'W',
            Some(Kind::WallLamp) => 'L',
            Some(Kind::LiftDoor) => 'I',
            Some(Kind::EntranceDoor) => 'E',
            _ => '?',
        })
        .collect();
    assert_eq!(row, "WWWWLWEWLIWWWWW");
    assert_eq!(plan.walls.len(), HALLWAY_LENGTH as usize);
}

/// Both rows of her own floor between her door and the right stairs lie under the ceiling: the first stairs she takes
/// are the left ones.
#[test]
fn the_fallen_ceiling_shuts_the_top_floor_off_its_right_stairs_and_nothing_below() {
    let plan = Layout::laid();
    assert_eq!(plan.rubble.size.y, 2);
    for tile in plan.rubble.cells() {
        assert!(plan.kind_at(tile) != Kind::None, "on painted floor");
        assert!(!plan.is_walkable(tile));
    }
    let reached = walking_alone(&plan, plan.start);
    let door = |id: &str| plan.door(id).expect("a door").tile;
    assert!(reached.has(&door("hallway_second:left")));
    assert!(!reached.has(&door("hallway_second:right")));
    let below = walking_alone(&plan, plan.start_of(Part::HallwayFirst));
    assert!(below.has(&door("hallway_first:left")) && below.has(&door("hallway_first:right")));
}

/// Every tile walked to from `from` with no door taken, from corner to corner too.
fn walking_alone(plan: &Layout, from: Cell) -> OrderedSet<Cell> {
    let mut seen = OrderedSet::new();
    seen.insert(from);
    let mut open = vec![from];
    while let Some(tile) = open.pop() {
        for dx in -1..=1 {
            for dy in -1..=1 {
                let next = tile + Cell::new(dx, dy);
                if plan.is_walkable(next) && seen.insert(next) {
                    open.push(next);
                }
            }
        }
    }
    seen
}

#[test]
fn no_part_is_walked_to_from_another_and_all_the_floor_is_reached_through_the_doors() {
    let plan = Layout::laid();
    for part in Part::ALL {
        for tile in walking_alone(&plan, plan.start_of(part)).iter() {
            assert_eq!(Part::at(*tile), Some(part), "{}", part.name());
        }
    }
    let mut reached = walking_alone(&plan, plan.start);
    loop {
        let before = reached.len();
        for door in &plan.doors {
            if reached.has(&door.tile) {
                let other = plan.door(door.leads_to).expect("it leads somewhere");
                for tile in walking_alone(&plan, other.tile).iter() {
                    reached.insert(*tile);
                }
            }
        }
        if reached.len() == before {
            break;
        }
    }
    let walkable = plan.floor.keys().filter(|tile| plan.is_walkable(**tile));
    assert_eq!(reached.len(), walkable.count());
}

/// The notch down to the basement is right in front of the entrance that is barred, and the lobby's own place is beside it.
#[test]
fn the_way_down_to_the_basement_lies_in_front_of_the_barred_entrance() {
    let plan = Layout::laid();
    let down = plan.door("lobby:basement").expect("the door").tile;
    assert_eq!(down, plan.entrance + Cell::DOWN);
    assert_eq!(plan.start_of(Part::Lobby), down + Cell::RIGHT);
}

/// The stair down to the basement is seen from the front: one level tile, straight on.
#[test]
fn the_way_into_the_basement_is_a_level_stair_straight_on() {
    let plan = Layout::laid();
    let entry = plan.door("basement:entry").expect("the door").tile;
    let stair = entry + Cell::UP;
    assert_eq!(plan.kind_at(stair), Kind::StairDown);
    assert_eq!(InteriorTile::flight_direction(Kind::StairDown), 0);
    assert!(plan.is_walkable(stair) && plan.is_walkable(stair + Cell::UP));
}

/// Two tiles that touch by a corner alone have the walls at that corner left out, where nothing is painted there.
#[test]
fn a_corner_two_tiles_touch_by_is_left_without_a_wall() {
    let mut plan = Layout::laid();
    assert!(
        plan.clear_corners.is_empty(),
        "no tile of the building is pinched"
    );
    let at = Cell::new(20, 20);
    for tile in [at, at + Cell::new(1, 1)] {
        plan.floor.insert(tile, Kind::BasementFloor);
    }
    let painted = at + Cell::new(10, 0);
    for tile in [painted, painted + Cell::new(1, 1)] {
        plan.floor.insert(tile, Kind::BasementFloor);
    }
    plan.floor.insert(painted + Cell::RIGHT, Kind::StairBlock);
    plan.clear_the_corners();
    let cleared: Vec<Cell> = plan.clear_corners.iter().copied().collect();
    assert_eq!(cleared.len(), 3, "{cleared:?}");
    for corner in [at + Cell::RIGHT, at + Cell::DOWN, painted + Cell::DOWN] {
        assert!(plan.clear_corners.has(&corner), "{corner:?}");
    }
}

#[test]
fn the_footprint_runs_from_the_first_painted_tile_to_the_last() {
    let plan = Layout::laid();
    let all = plan.footprint();
    let tiles: Vec<Cell> = plan.floor.keys().copied().collect();
    assert!(tiles.iter().all(|tile| all.has_cell(*tile)));
    assert!(tiles.iter().any(|tile| tile.x == all.position.x));
    assert!(tiles.iter().any(|tile| tile.x == all.end().x - 1));
    assert!(tiles.iter().any(|tile| tile.y == all.end().y - 1));
}

/// Where the old game has them in their parts: a player finds the heap, the vents and the way out in the same places.
#[test]
fn the_heap_the_narrows_and_the_exit_lie_where_they_lay() {
    let plan = Layout::laid();
    let top = Part::HallwaySecond.origin();
    let basement = Part::Basement.origin();
    assert_eq!(
        plan.rubble,
        CellRect::at(top + Cell::new(8, 0), Cell::new(2, 2))
    );
    let narrows = [(4, 9), (3, 6), (2, 3)].map(|(x, y)| basement + Cell::new(x, y));
    assert_eq!(plan.narrows, narrows);
    assert_eq!(plan.exit, basement + Cell::new(1, 0));
}
