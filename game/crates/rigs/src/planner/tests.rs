use super::*;
use crate::drawn::{TOWN, Town, at};
use ports::DaysPlans as _;

#[test]
fn the_search_round_a_tile_takes_the_straight_ones_first() {
    let ring = ring_nearest_first(1);
    let straight = [
        Cell::new(0, -1),
        Cell::new(-1, 0),
        Cell::new(1, 0),
        Cell::new(0, 1),
    ];
    assert_eq!(ring[..4], straight);
    assert_eq!(ring.len(), 8);
    assert_eq!(ring_nearest_first(2).len(), 16);
}

#[test]
fn a_point_on_the_edge_of_a_shut_circle_is_in_it() {
    let circles = [(Vec2::new(10.0, 0.0), 5.0)];
    assert!(is_within_any(Vec2::new(15.0, 0.0), &circles));
    assert!(!is_within_any(Vec2::new(15.1, 0.0), &circles));
    assert!(!is_within_any(Vec2::ZERO, &[]));
}

// On the drawn town: the upper sidewalk is on rows 2 and 3, the road on 4 and 5 with a crossing at columns 20 and 21, the
// lower sidewalk on 6 and 7.

/// The planner of a day in `town`, begun with her at `her`.
fn planner(town: &Town, her: Vec2) -> Planner {
    let mut planner = Planner::default();
    planner.start_day(&town.seen(her));
    planner
}

/// Every tile a plan from one tile to another goes over, its straight cuts filled in again.
fn tiles(town: &Town, from: (i32, i32), to: (i32, i32), avoid: &[Cell]) -> Vec<Cell> {
    let seen = town.seen(at(from.0, from.1));
    let mut planner = planner(town, seen.her);
    let avoid = avoid.iter().copied().collect();
    let path = planner.plan(&seen, cell(from), cell(to), &avoid);
    filled(&path)
}

fn cell((x, y): (i32, i32)) -> Cell {
    Cell::new(x, y)
}

fn filled(path: &[Cell]) -> Vec<Cell> {
    let mut all = Vec::from_iter(path.first().copied());
    for pair in path.windows(2) {
        let way = Cell::new(
            (pair[1].x - pair[0].x).signum(),
            (pair[1].y - pair[0].y).signum(),
        );
        assert!(way.x == 0 || way.y == 0, "no corner is cut: {pair:?}");
        let mut here = pair[0];
        while here != pair[1] {
            here += way;
            all.push(here);
        }
    }
    all
}

fn on_the_road(path: &[Cell]) -> usize {
    path.iter().filter(|at| at.y == 4 || at.y == 5).count()
}

#[test]
fn over_open_ground_she_goes_straight_and_along_a_curb_tile_by_tile() {
    let town = Town::new();
    let seen = town.seen(at(1, 11));
    let mut planner = planner(&town, seen.her);
    let mut plan = |from, to| planner.plan(&seen, cell(from), cell(to), &CellSet::default());
    assert_eq!(plan((1, 11), (6, 11)), [cell((1, 11)), cell((6, 11))]);
    assert_eq!(plan((1, 11), (1, 12)), [cell((1, 11)), cell((1, 12))]);
    // The road is within the room a straight run asks for to its side.
    assert_eq!(plan((2, 3), (8, 3)).len(), 7);
    // Shut ground in the way ends the run before it.
    let mut town = town;
    town.close(&[cell((4, 11))]);
    assert_eq!(tiles(&town, (1, 11), (6, 11), &[]).len(), 8);
}

#[test]
fn a_street_is_crossed_at_the_crossing_near_by_and_straight_over_where_it_is_far() {
    let town = Town::new();
    let near = tiles(&town, (17, 3), (17, 6), &[]);
    let over: Vec<i32> = near.iter().filter(|at| at.y == 4).map(|at| at.x).collect();
    assert_eq!(over, [20]);
    assert_eq!(tiles(&town, (8, 3), (8, 6), &[]).len(), 4);
}

#[test]
fn no_straight_run_is_cut_over_the_road_and_one_over_a_crossing_is() {
    let town = Town::new();
    let seen = town.seen(at(8, 2));
    let mut planner = planner(&town, seen.her);
    let mut plan = |from, to| planner.plan(&seen, cell(from), cell(to), &CellSet::default());
    assert_eq!(plan((8, 2), (8, 6)).len(), 5);
    // The road is within the room a run asks for to each side of it at the crossing's edge.
    let wide = TOWN.map(|row| row.replace("====xx====", "xxxxxxxxxx"));
    let rows: Vec<&str> = wide.iter().map(String::as_str).collect();
    let town = Town::of(&rows, |_| ());
    let seen = town.seen(at(20, 2));
    let path = Planner::default();
    let mut path = path;
    path.start_day(&seen);
    let path = path.plan(&seen, cell((20, 2)), cell((20, 6)), &CellSet::default());
    assert_eq!(path, [cell((20, 2)), cell((20, 6))]);
}

#[test]
fn shut_ground_is_gone_round_whatever_shut_it() {
    let shut = [cell((12, 3)), cell((12, 2))];
    let shuts: [fn(&mut Town, &[Cell]); 3] = [
        |town, tiles| town.close(tiles),
        |town, tiles| {
            tiles
                .iter()
                .for_each(|&tile| town.today.seal_soft_tile(tile))
        },
        |town, tiles| {
            let owner = facts::BodyOwner::Garbage(1);
            town.today.obstruct_tiles(owner, tiles, false);
        },
    ];
    for shut_it in shuts {
        let mut town = Town::new();
        shut_it(&mut town, &shut);
        let path = tiles(&town, (10, 3), (14, 3), &[]);
        assert_eq!(path.last(), Some(&cell((14, 3))));
        assert!(path.iter().all(|tile| !shut.contains(tile)), "{path:?}");
        assert_eq!(on_the_road(&path), 3, "out, by and back: {path:?}");
        // Shut from edge to edge, there is no way.
        let whole: Vec<Cell> = (2..8).map(|y| cell((12, y))).collect();
        shut_it(&mut town, &whole);
        assert!(tiles(&town, (10, 3), (14, 3), &[]).is_empty());
    }
}

#[test]
fn a_target_on_shut_ground_is_walked_to_the_nearest_open_tile() {
    let mut town = Town::new();
    town.close(&[cell((14, 2)), cell((13, 2)), cell((15, 2))]);
    assert_eq!(
        tiles(&town, (10, 3), (14, 2), &[]).last(),
        Some(&cell((14, 3)))
    );
}

#[test]
fn the_ground_a_standing_killer_shuts_is_gone_round_and_walked_where_nothing_else_leads_on() {
    let mut town = Town::new();
    let robber = town.row("alley_robbery");
    town.stand(&robber, at(12, 3));
    // His catch of 26 px and her own 14 reach the tile beside him and the one next to it.
    let circles = hazard_circles(&town.seen(at(10, 3)));
    assert_eq!(circles, [(at(12, 3), robber.catch_shuts_within() + 14.0)]);
    let path = tiles(&town, (8, 3), (16, 3), &[]);
    assert!(
        path.iter()
            .all(|tile| (tile.x - 12).abs() > 1 || (tile.y - 3).abs() > 1),
        "{path:?}"
    );
    let mut town = Town::new();
    let robber = town.row("alley_robbery");
    town.stand(&robber, at(4, 8));
    let path = tiles(&town, (4, 7), (4, 10), &[]);
    assert_eq!(path.last(), Some(&cell((4, 10))));
    // One that is over shuts nothing.
    let id = town.events.live.ids()[0];
    town.change(id, |now| now.phase = EventPhase::Gone);
    assert!(hazard_circles(&town.seen(at(4, 7))).is_empty());
}

/// Between rows 2 and 3 at column 12: a cart there leaves no tile of the upper sidewalk clear.
fn between_the_lanes() -> Vec2 {
    at(12, 2) + Vec2::new(0.0, 16.0)
}

#[test]
fn the_room_beside_a_body_is_kept_off_and_crossed_where_there_is_no_other() {
    let mut town = Town::new();
    let cart = town.lay("food_cart", between_the_lanes(), |_| ());
    let beside = [cell((12, 2)), cell((12, 3))];
    let seen = town.seen(at(8, 3));
    let clear = planner(&town, seen.her).body_clear_tiles(&seen);
    assert_eq!(clear.iter().copied().collect::<Vec<_>>(), beside);
    let path = tiles(&town, (8, 3), (16, 3), &[]);
    assert!(path.iter().all(|tile| !beside.contains(tile)), "{path:?}");
    assert_eq!(on_the_road(&path), 3);

    // The road and the far sidewalk shut, she goes past it, and the tile stays a waypoint at its roomiest point.
    let mut shut: Vec<Cell> = (4..8).map(|y| cell((12, y))).collect();
    shut.push(cell((12, 2)));
    town.close(&shut);
    let seen = town.seen(at(8, 3));
    let mut planner = planner(&town, seen.her);
    let path = planner.plan(&seen, cell((8, 3)), cell((16, 3)), &CellSet::default());
    assert!(path.contains(&cell((12, 3))), "{path:?}");
    assert!(planner.crossed().has(&cell((12, 3))));
    let ways = planner.to_world(&seen, &path);
    let past = ways
        .iter()
        .find(|way| (way.x() - at(12, 3).x()).abs() < 15.1)
        .expect("past it");
    assert!(past.distance_to(between_the_lanes()) > 16.0, "{past:?}");
    assert_eq!((ways[0], ways[ways.len() - 1]), (at(8, 3), at(16, 3)));

    // One that is spent, and one whose event stands elsewhere, keep nothing clear here.
    town.plans.today_mut(cart).spend();
    let seen = town.seen(at(8, 3));
    assert!(planner.body_clear_tiles(&seen).is_empty());
}

#[test]
fn what_is_kept_clear_follows_the_body() {
    let mut town = Town::new();
    let cart = town.lay("food_cart", between_the_lanes(), |_| ());
    let mut planner = planner(&town, at(2, 2));
    let first = |planner: &mut Planner, town: &Town| {
        planner
            .body_clear_tiles(&town.seen(at(2, 2)))
            .iter()
            .next()
            .copied()
    };
    assert_eq!(first(&mut planner, &town), Some(cell((12, 2))));
    // Laid again elsewhere, it keeps its number.
    let there = EventPlan::new(&town.row("food_cart"), at(20, 7), &[]);
    town.plans.stand_where(cart, &there);
    assert_eq!(first(&mut planner, &town), Some(cell((20, 7))));
    let event = town.put_in_the_world(cart, at(24, 7));
    assert_eq!(first(&mut planner, &town), Some(cell((24, 7))));
    town.change(event, |now| now.place = at(25, 7));
    assert_eq!(first(&mut planner, &town), Some(cell((25, 7))));
    for change in [(|now| now.solid = None) as fn(&mut EventNow), |now| {
        now.phase = EventPhase::Gone
    }] {
        let mut town = Town::new();
        let cart = town.row("food_cart");
        let event = town.stand(&cart, at(24, 7));
        town.change(event, change);
        assert!(planner.body_clear_tiles(&town.seen(at(2, 2))).is_empty());
    }
}

#[test]
fn ground_that_caught_her_is_kept_off_and_walked_where_it_is_the_only_way() {
    let mut town = Town::new();
    let caught = [cell((12, 3)), cell((12, 2))];
    let path = tiles(&town, (10, 3), (14, 3), &caught);
    assert!(path.iter().all(|tile| !caught.contains(tile)), "{path:?}");
    let rest: Vec<Cell> = (4..8).map(|y| cell((12, y))).collect();
    town.close(&rest);
    // Both lanes caught her: she takes one, since nothing else leads on.
    let path = tiles(&town, (10, 3), (14, 3), &caught);
    assert_eq!(path.last(), Some(&cell((14, 3))));
    // One lane alone is worth the step into the other.
    let path = tiles(&town, (10, 3), (14, 3), &caught[..1]);
    assert!(!path.contains(&caught[0]), "{path:?}");
}

#[test]
fn the_ground_round_what_caught_her_reaches_half_a_tile_past_her_body() {
    let mut town = Town::new();
    let cart = town.row("food_cart");
    let event = town.stand(&cart, at(12, 3));
    let seen = town.seen(at(10, 3));
    let planner = planner(&town, seen.her);
    // The cart's 14 px, her 14 and half a tile are 44: the four tiles beside it, 32 off, and not those 45 off.
    assert_eq!(planner.ground_round_body(&seen, event).len(), 5);
    assert_eq!(
        planner.ground_round_point(&seen, at(12, 3)),
        [cell((12, 3))]
    );
    let nobody = EventId {
        seat: 99,
        filling: 1,
    };
    assert!(planner.ground_round_body(&seen, nobody).is_empty());
}

#[test]
fn a_street_is_not_crossed_through_the_posts_of_a_precinct() {
    let rows = TOWN.map(|row| {
        if row.starts_with('=') {
            "|".repeat(40)
        } else {
            row.to_owned()
        }
    });
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    let posted = Town::of(&rows, |draft| {
        draft.add_precinct(facts::PrecinctSpan {
            runs_up: false,
            corridor: 0,
            from_block: 0,
            to_block: 0,
        });
        draft.index_posts();
    });
    let posts = posted.map.post_positions();
    assert!(!posts.is_empty(), "the precinct has posts");
    let mut seen = posted.seen(at(2, 3));
    // Thicker than any post, so that its own reach takes in tiles her body's alone does not.
    seen.post_radius = 40.0;
    let mut planner = Planner::default();
    planner.start_day(&seen);
    let near: Vec<Cell> = posts
        .iter()
        .flat_map(|&post| tiles_near_point(&seen, post, BODY_CLEARANCE + 40.0))
        .collect();
    assert!(!near.is_empty());
    let blocked = planner.blocked(&seen, false, &CellSet::default());
    assert!(near.iter().all(|tile| blocked.has(tile)));
}

// Doors.

/// A checkpoint's hut that lets nobody by, facing along the street.
fn hut(town: &mut Town, x: i32, y: i32) -> PlanId {
    town.lay("checkpoint_hut", at(x, y), EventPlan::stand_as_a_door)
}

#[test]
fn a_doors_reach_is_kept_off_but_for_the_line_that_goes_through_it() {
    let mut town = Town::new();
    let door = hut(&mut town, 12, 3);
    let far = town.seen(at(30, 3));
    let mut planner = planner(&town, far.her);
    let near = planner.door_tiles(&far);
    // It takes her within 80 px and she arrives within 10 of a place.
    assert!(near.has(&cell((10, 4))) && near.has(&cell((14, 2))));
    assert!(!near.has(&cell((10, 3))), "its own line");
    assert!(!near.has(&cell((15, 4))));
    assert!(near.has(&cell((12, 5))));
    let beside = town.seen(at(12, 5));
    // One that has just let her out keeps nothing off while she is in its reach, and does again after.
    planner.latch_the_doors_round_her(&beside);
    assert!(planner.door_tiles(&beside).is_empty());
    assert!(!planner.door_tiles(&far).is_empty());
    assert!(!planner.door_tiles(&beside).is_empty());
    // A spent one is no door.
    town.plans.today_mut(door).spend();
    assert!(planner.door_tiles(&town.seen(at(30, 3))).is_empty());
}

#[test]
fn a_door_in_the_world_is_where_its_event_stands_until_that_is_gone() {
    let mut town = Town::new();
    let door = hut(&mut town, 12, 3);
    town.put_in_the_world(door, at(24, 6));
    let her = at(2, 2);
    let mut planner = planner(&town, her);
    let near = planner.door_tiles(&town.seen(her));
    assert!(near.has(&cell((24, 5))) && !near.has(&cell((12, 5))));
    town.plans.today_mut(door).its_event_ended();
    assert!(planner.door_tiles(&town.seen(her)).is_empty());
}

#[test]
fn a_door_that_has_just_let_her_out_is_not_walked_into_again() {
    let mut town = Town::new();
    hut(&mut town, 12, 3);
    let seen = town.seen(at(14, 3));
    let mut planner = planner(&town, seen.her);
    let through = |planner: &mut Planner| {
        let path = planner.plan(&seen, cell((14, 3)), cell((8, 3)), &CellSet::default());
        filled(&path).contains(&cell((12, 3)))
    };
    assert!(through(&mut planner));
    planner.latch_the_doors_round_her(&seen);
    assert!(!through(&mut planner));
}

#[test]
fn no_walk_goes_through_a_boom_and_a_door_beside_it_stays_open() {
    let mut town = Town::new();
    let boom = |plan: &mut EventPlan| {
        plan.stand_as_a_door();
        plan.stand_as_the_boom_of(facts::GateId(0));
    };
    town.lay("checkpoint_gate", at(12, 4) + Vec2::new(0.0, 16.0), boom);
    let rest = [cell((12, 2)), cell((12, 3)), cell((12, 6)), cell((12, 7))];
    town.close(&rest);
    assert!(tiles(&town, (10, 3), (14, 3), &[]).is_empty());
    town.close(&rest[1..]);
    town.close(&[rest[0], rest[2], rest[3]]);
    hut(&mut town, 12, 3);
    let path = tiles(&town, (8, 3), (16, 3), &[]);
    assert!(path.contains(&cell((12, 3))), "{path:?}");
}

// Where a word is.

fn resolve(town: &Town, her: Vec2, word: &str) -> Vec2 {
    planner(town, her).resolve(&town.seen(her), word)
}

#[test]
fn each_word_names_its_place_and_an_unknown_one_none() {
    let mut town = Town::new();
    town.exits.insert(base::CityExit::Tunnel, at(1, 5));
    town.exits.insert(base::CityExit::Bridge, at(39, 5));
    let her = at(20, 3);
    let of = |word| resolve(&town, her, word);
    assert_eq!(of("home"), town.map.home_world_position());
    assert_eq!((of("tunnel"), of("bridge")), (at(1, 5), at(39, 5)));
    assert_eq!(of("spawn:square"), at(9, 2));
    assert_eq!(of("spawn:square:2"), at(9, 2));
    for word in ["spawn:nowhere", "square", "", "mark", "task"] {
        assert_eq!(of(word), Vec2::INF, "{word}");
    }
    town.exits = OrderedMap::new();
    assert_eq!(resolve(&town, her, "tunnel"), Vec2::INF);
}

#[test]
fn the_mark_and_the_task_are_there_while_each_is_on_offer() {
    let mut town = Town::new();
    let (her, contact) = (at(20, 3), at(30, 2));
    town.offer(3, true, contact);
    assert_eq!(resolve(&town, her, "mark"), contact);
    assert_eq!(resolve(&town, her, "task"), Vec2::INF);
    town.offer(4, false, contact);
    assert_eq!(resolve(&town, her, "mark"), Vec2::INF);
    assert_eq!(resolve(&town, her, "task"), contact);
    // On ground nobody stands on, the nearest open tile beside it.
    town.offer(4, false, at(30, 1));
    assert_eq!(resolve(&town, her, "task"), at(30, 2));
    town.today
        .obstruct_tiles(facts::BodyOwner::Garbage(1), &[cell((30, 2))], false);
    assert_eq!(resolve(&town, her, "task"), at(29, 2));
    town.offer(4, false, Vec2::INF);
    assert_eq!(resolve(&town, her, "task"), Vec2::INF);
    town.tasks = None;
    assert_eq!(resolve(&town, her, "task"), Vec2::INF);
}

#[test]
fn a_task_of_any_of_a_row_keeps_to_the_nearest_it_found_as_long_as_that_lasts() {
    let mut town = Town::new();
    let row = town.row("homeless_yeller");
    let far = town.stand(&row, at(30, 3));
    let near = town.stand(&row, at(16, 3));
    let other = town.row("busker");
    town.stand(&other, at(20, 3));
    town.offer(5, false, Vec2::INF);
    let offer = town
        .tasks
        .as_mut()
        .and_then(|tasks| tasks.offer.as_mut())
        .expect("a task");
    offer.is_one_place = false;
    offer.event = String::from("homeless_yeller");
    let mut planner = planner(&town, at(20, 3));
    assert_eq!(planner.resolve(&town.seen(at(20, 3)), "task"), at(16, 3));
    // Nearer to the other by now, she still goes to the first.
    assert_eq!(planner.resolve(&town.seen(at(29, 3)), "task"), at(16, 3));
    town.change(near, |now| now.phase = EventPhase::Gone);
    assert_eq!(planner.resolve(&town.seen(at(20, 3)), "task"), at(30, 3));
    town.events.live.take(far);
    assert_eq!(planner.resolve(&town.seen(at(20, 3)), "task"), Vec2::INF);
}

#[test]
fn calm_is_the_nearest_by_walking_or_by_the_walk_there_and_home() {
    let town = Town::new();
    // From the street the nearest of the park is its corner under the passage.
    assert_eq!(resolve(&town, at(4, 6), "calm"), at(4, 10));
    assert_eq!(resolve(&town, at(4, 6), "calm:home"), at(4, 10));
    // A second park by her door: far off from the first passage, and on the way home.
    let rows = TOWN.map(|row| row.replace("HH######", "HH..,,,,"));
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    let town = Town::of(&rows, |_| ());
    assert_eq!(resolve(&town, at(14, 6), "calm"), at(5, 10));
    assert_eq!(resolve(&town, at(14, 6), "calm:home"), at(36, 12));
    // Without a way to any, there is none.
    let mut town = Town::new();
    town.close(&[cell((4, 8)), cell((5, 8))]);
    assert_eq!(resolve(&town, at(14, 6), "calm"), Vec2::INF);
}

#[test]
fn calm_under_a_killer_is_taken_only_where_there_is_no_other() {
    let row = [",,,..........,,,,"; 3];
    let mut town = Town::of(&row, |_| ());
    let her = at(6, 1);
    assert_eq!(resolve(&town, her, "calm"), at(2, 1));
    let robber = town.row("alley_robbery");
    town.stand(&robber, at(2, 1));
    assert_eq!(resolve(&town, her, "calm"), at(13, 1));
    let cart = town.row("food_cart");
    for y in 0..3 {
        town.stand(&cart, at(10, y));
    }
    // The room beside a body is no reason to go under a killer.
    assert_eq!(resolve(&town, her, "calm"), at(13, 1));
    town.stand(&robber, at(10, 1));
    assert_eq!(resolve(&town, her, "calm"), at(2, 1));
}

#[test]
fn a_park_that_is_being_taken_is_no_calm_ground() {
    let lot = |town: &Town| town.map.lattice().block_of(cell((7, 11)));
    let town = Town::new();
    let block = lot(&town);
    let taken = Town::of(&TOWN, |draft| {
        draft.plan_block(block, facts::BlockPlan::of(base::BlockPurpose::Park))
    });
    let going: Vec<Cell> = taken
        .map
        .rect_tiles(taken.map.lot_rect(block))
        .into_iter()
        .filter(|&tile| Tile::is_calm(taken.seen(at(0, 2)).city.tile_at(tile)))
        .collect();
    assert!(!going.is_empty());
    let left = calm_tiles_left(&taken.seen(at(0, 2)));
    assert!(going.iter().all(|tile| !left.contains(tile)));
    assert_eq!(left.len(), 24 - going.len());
    assert_eq!(calm_tiles_left(&town.seen(at(0, 2))).len(), 24);
}

// Where she stands, and how she comes free.

#[test]
fn a_plan_starts_from_her_tile_or_the_open_one_nearest_her() {
    let town = Town::new();
    let stands = |town: &Town, her: Vec2| planner(town, her).standing_tile(&town.seen(her));
    assert_eq!(stands(&town, at(10, 3)), cell((10, 3)));
    // Pressed a little into the wall above.
    assert_eq!(
        stands(&town, at(10, 1) + Vec2::new(-10.0, 14.0)),
        cell((10, 2))
    );
    // Of two open ones the nearer in a door's reach is left for the other.
    let mut town = Town::new();
    town.close(&[cell((10, 3))]);
    let her = at(10, 3) + Vec2::new(0.0, 4.0);
    assert_eq!(stands(&town, her), cell((10, 4)));
    town.lay("checkpoint_hut", at(10, 6), |plan| plan.face(Vec2::RIGHT));
    assert_eq!(stands(&town, her), cell((9, 3)));
    // Within a wall there is none.
    assert_eq!(stands(&town, at(20, 10)), cell((20, 10)));
}

#[test]
fn she_tries_the_way_off_what_caught_her_first_and_into_a_door_last() {
    let mut town = Town::new();
    let her = at(12, 3);
    let order = |town: &Town, away| planner(town, her).unstick_order(&town.seen(her), away, 48.0);
    assert_eq!(
        order(&town, Vec2::ZERO)[..4],
        [Vec2::UP, Vec2::DOWN, Vec2::LEFT, Vec2::RIGHT]
    );
    let off = order(&town, Vec2::RIGHT);
    assert_eq!((off[0], off[7]), (Vec2::RIGHT, Vec2::LEFT));
    hut(&mut town, 15, 3);
    let off = order(&town, Vec2::RIGHT);
    assert_eq!(off.len(), 8);
    // 48 px to the right, straight or slanting, are within the 80 of the hut at 96.
    assert_eq!(off[0], Vec2::UP);
    assert_eq!(off[5], Vec2::RIGHT);
    assert!(off[5..].iter().all(|way| way.x() > 0.0), "{off:?}");
}

#[test]
fn where_all_of_it_caught_her_she_takes_the_least_of_it() {
    let town = Town::new();
    let mut caught: Vec<Cell> = (2..8).map(|y| cell((12, y))).collect();
    caught.extend([cell((13, 3)), cell((14, 3))]);
    let path = tiles(&town, (10, 3), (16, 3), &caught);
    assert_eq!(
        path.iter().filter(|tile| caught.contains(tile)).count(),
        1,
        "{path:?}"
    );
}

#[test]
fn a_task_beside_a_body_is_walked_to_where_it_is() {
    let mut town = Town::new();
    let cart = town.row("food_cart");
    town.stand(&cart, at(30, 2) + Vec2::new(8.0, 0.0));
    town.offer(4, false, at(30, 2));
    assert_eq!(resolve(&town, at(20, 3), "task"), at(30, 2));
    let owner = facts::BodyOwner::Garbage(1);
    town.today.obstruct_tiles(owner, &[cell((30, 2))], false);
    assert_ne!(resolve(&town, at(20, 3), "task"), at(30, 2));
}

#[test]
fn a_clearance_that_caught_her_stays_as_dear_as_a_clearance() {
    let mut town = Town::new();
    town.lay("food_cart", between_the_lanes(), |_| ());
    let caught: Vec<Cell> = (2..8).map(|y| cell((12, y))).collect();
    let path = tiles(&town, (10, 3), (14, 3), &caught);
    assert_eq!(on_the_road(&path), 3, "{path:?}");
}

#[test]
fn a_target_under_a_killers_reach_is_still_come_to_round_the_others() {
    let mut town = Town::new();
    let robber = town.row("alley_robbery");
    // In the wall above the target, his 40 px reach its tile alone.
    town.stand(&robber, at(14, 2) + Vec2::new(0.0, -54.0));
    town.stand(&robber, at(9, 3));
    let path = tiles(&town, (5, 3), (14, 2), &[]);
    assert_eq!(path.last(), Some(&cell((14, 2))));
    assert!(
        !path.contains(&cell((9, 3))) && !path.contains(&cell((9, 2))),
        "{path:?}"
    );
}

#[test]
fn from_ground_that_is_shut_there_is_still_a_way() {
    let mut town = Town::new();
    town.close(&[cell((10, 3))]);
    assert_eq!(tiles(&town, (10, 3), (14, 3), &[]).len(), 5);
}

#[test]
fn a_straight_run_ends_where_it_comes_by_a_body_and_goes_through_no_killers_ground() {
    let mut town = Town::new();
    let cart = town.row("food_cart");
    let run = |town: &Town| {
        let seen = town.seen(at(1, 11));
        planner(town, seen.her).plan(&seen, cell((1, 11)), cell((6, 11)), &CellSet::default())
    };
    for y in 10..13 {
        town.stand(&cart, at(4, y) + Vec2::new(8.0, 0.0));
    }
    // The carts keep columns 4 and 5 clear; each tile of that is a place of its own.
    let ways = [(1, 11), (4, 11), (5, 11), (6, 11)].map(cell);
    assert_eq!(run(&town), ways);
    let mut town = Town::new();
    let robber = town.row("alley_robbery");
    town.stand(&robber, at(4, 11));
    assert!(run(&town).contains(&cell((4, 11))));
    assert_eq!(tiles(&Town::new(), (1, 10), (6, 12), &[]).len(), 8);
}

#[test]
fn two_huts_side_by_side_leave_each_others_line_open_and_ten_px_round_their_reach() {
    let mut town = Town::new();
    hut(&mut town, 12, 3);
    hut(&mut town, 12, 2);
    let far = town.seen(at(30, 3));
    let near = planner(&town, far.her).door_tiles(&far);
    assert!(!near.has(&cell((10, 3))) && !near.has(&cell((10, 2))));
    let mut town = Town::new();
    town.lay(
        "checkpoint_hut",
        at(12, 3) + Vec2::new(8.0, 0.0),
        EventPlan::stand_as_a_door,
    );
    let far = town.seen(at(30, 3));
    // Its middle is 85 px off.
    let mut planner = planner(&town, far.her);
    assert!(planner.door_tiles(&far).has(&cell((14, 5))));
    // She stands within those ten px herself: they are left out, or she could not step off.
    let on_the_edge = town.seen(at(12, 5) + Vec2::new(8.0, 20.0));
    let near = planner.door_tiles(&on_the_edge);
    assert!(!near.has(&cell((14, 5))) && near.has(&cell((12, 5))));
}

#[test]
fn the_line_through_a_door_is_the_lanes_it_stands_on_along_the_way_it_faces() {
    let near = |at: Vec2, facing: Vec2| {
        let mut town = Town::new();
        town.lay("checkpoint_hut", at, |plan| plan.face(facing));
        let far = town.seen(crate::drawn::at(30, 3));
        planner(&town, far.her).door_tiles(&far)
    };
    // Between two lanes both are the way through.
    let both = near(between_the_lanes(), Vec2::RIGHT);
    assert!(!both.has(&cell((11, 2))) && !both.has(&cell((11, 3))) && both.has(&cell((11, 4))));
    let up = near(at(12, 3), Vec2::UP);
    assert!(!up.has(&cell((12, 2))) && !up.has(&cell((12, 4))));
    assert!(up.has(&cell((11, 3))) && up.has(&cell((13, 3))));
}

#[test]
fn a_boom_keeps_her_off_as_far_as_she_arrives_from_a_place() {
    let mut town = Town::new();
    let id = town.lay("checkpoint_gate", at(12, 4), |plan| {
        plan.stand_as_a_door();
        plan.stand_as_the_boom_of(facts::GateId(0));
    });
    // The boom is laid again where the tile's middle is five px past her body's reach from it.
    let reach = town.plans.plan(id).solid_reach() + tuning::PLAYER_BODY_RADIUS;
    let beside = |more: f64| {
        let mut town = Town::new();
        let there = at(12, 4) - Vec2::new(reach + more, 0.0);
        town.lay("checkpoint_gate", there, |plan| {
            plan.stand_as_a_door();
            plan.stand_as_the_boom_of(facts::GateId(0));
        });
        let seen = town.seen(at(30, 3));
        let blocked = planner(&town, seen.her).blocked(&seen, false, &CellSet::default());
        blocked.has(&cell((12, 4)))
    };
    assert_eq!(
        (beside(5.0), beside(9.5), beside(10.5)),
        (true, true, false)
    );
}

#[test]
fn calm_is_looked_for_along_the_sidewalk_first_and_then_over_the_road() {
    // One park up the sidewalk, ten steps off, and one five steps off straight over the road.
    let mut rows: Vec<String> = TOWN.map(str::to_owned).to_vec();
    rows[1].replace_range(8..10, ",,");
    rows[8].replace_range(17..18, ",");
    let town = Town::of(&rows.iter().map(String::as_str).collect::<Vec<_>>(), |_| ());
    assert_eq!(resolve(&town, at(17, 3), "calm"), at(9, 1));
    // Without a crossing both of two lie over the road, and the nearer is behind a cart.
    let mut rows: Vec<String> = TOWN.map(|row| row.replace('x', "=")).to_vec();
    rows[8].replace_range(17..18, ",");
    rows[8].replace_range(22..23, ",");
    let mut town = Town::of(&rows.iter().map(String::as_str).collect::<Vec<_>>(), |_| ());
    assert_eq!(resolve(&town, at(17, 3), "calm"), at(17, 8));
    let cart = town.row("food_cart");
    town.stand(&cart, at(17, 7));
    assert_eq!(resolve(&town, at(17, 3), "calm"), at(22, 8));
}

#[test]
fn off_open_ground_she_starts_from_a_tile_two_off_and_in_a_doors_reach_if_need_be() {
    let shut = |open: &[Cell], round: i32| -> Vec<Cell> {
        let all = (-round..=round).flat_map(|y| (-round..=round).map(move |x| (10 + x, 3 + y)));
        all.map(cell).filter(|tile| !open.contains(tile)).collect()
    };
    let her = at(10, 3) + Vec2::new(0.0, 4.0);
    let mut town = Town::new();
    town.close(&shut(&[], 1));
    let stands = |town: &Town| planner(town, her).standing_tile(&town.seen(her));
    assert_eq!(stands(&town), cell((10, 5)));
    // Nothing else is open round her, and it lies in the reach of a door.
    town.close(&shut(&[cell((10, 5))], 2));
    town.lay("checkpoint_hut", at(12, 6), |plan| plan.face(Vec2::RIGHT));
    assert_eq!(stands(&town), cell((10, 5)));
}

#[test]
fn a_task_with_no_clear_ground_round_it_is_walked_to_beside_the_body_and_six_tiles_off() {
    let mut town = Town::of(&["#####", "#..##", "#####"], |_| ());
    let cart = town.row("food_cart");
    town.stand(&cart, at(1, 1));
    let owner = facts::BodyOwner::Garbage(1);
    town.today.obstruct_tiles(owner, &[cell((2, 1))], false);
    town.offer(4, false, at(2, 1));
    assert_eq!(resolve(&town, at(1, 1), "task"), at(1, 1));
    let mut town = Town::of(&["##########", ".#########", "##########"], |_| ());
    town.offer(4, false, at(6, 1));
    assert_eq!(resolve(&town, at(0, 1), "task"), at(0, 1));
    town.offer(4, false, at(7, 1));
    assert_eq!(resolve(&town, at(0, 1), "task"), at(7, 1));
}

#[test]
fn a_plan_that_has_no_place_yet_keeps_nothing_clear() {
    let mut town = Town::new();
    let rows: Vec<&str> = town.rows.all().iter().map(|row| row.id()).collect();
    for row in rows {
        town.lay(row, Vec2::INF, |_| ());
    }
    let seen = town.seen(at(2, 2));
    assert!(planner(&town, seen.her).body_clear_tiles(&seen).is_empty());
}

#[test]
fn between_a_live_body_and_a_wall_she_goes_where_both_leave_the_most_room() {
    let mut town = Town::new();
    let cart = town.row("food_cart");
    town.stand(&cart, between_the_lanes() - Vec2::new(0.0, 0.5));
    let mut shut: Vec<Cell> = (4..8).map(|y| cell((12, y))).collect();
    shut.push(cell((12, 2)));
    town.close(&shut);
    let her = at(12, 3) + Vec2::new(3.0, 5.0);
    let seen = town.seen(her);
    let mut planner = planner(&town, her);
    // 11 px from the wall below and 12 from the cart; a step up leaves 10 to the cart, a step down 8 to the wall.
    assert_eq!(
        roomiest_point(&seen, cell((12, 3))),
        Vec2::new(385.0, 117.0)
    );
    // Where she stands in the room beside it herself, the way begins with her own place.
    let path = planner.plan(&seen, cell((12, 3)), cell((16, 3)), &CellSet::default());
    assert_eq!(planner.to_world(&seen, &path)[0], her);
}
