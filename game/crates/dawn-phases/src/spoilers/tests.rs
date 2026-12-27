use super::{
    MOST_IN_A_PARK, grid_over, is_nearest_to, nearest_first, nearest_of, spoil_the_used_parks,
};
use crate::hand::{Day, OTHER_PARK, PARK, THIRD_PARK, lesson_walk};
use crate::{Given, Made};
use base::{Cell, CitySizes, EventKind, Rect, StreetLattice, Vec2};
use facts::WorldMap;
use rows::event_def::SpawnMode;
use rows::{EventCatalogue, EventDef};
use std::rc::Rc;

fn rows() -> Vec<Rc<EventDef>> {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let catalogue = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    catalogue.of_kind(EventKind::Recurring, 1, 0)
}

#[test]
fn tiles_go_from_the_middle_outward_and_ties_by_row_and_then_by_column() {
    let tiles = [(2, 1), (1, 2), (1, 0), (0, 1), (1, 1), (4, 1)].map(|(x, y)| Cell::new(x, y));
    let order = nearest_first(&tiles, Cell::new(1, 1));
    let wanted = [(1, 1), (1, 0), (0, 1), (2, 1), (1, 2), (4, 1)].map(|(x, y)| Cell::new(x, y));
    assert_eq!(order, wanted);
}

#[test]
fn the_first_of_two_tiles_as_near_is_the_nearest() {
    let tiles = [Cell::new(2, 0), Cell::new(0, 0)];
    assert_eq!(nearest_of(&tiles, Cell::new(1, 0)), Some(tiles[0]));
    assert_eq!(nearest_of(&[], Cell::ZERO), None);
}

#[test]
fn a_tile_as_near_two_cells_is_both_cells_own() {
    let cells = [Vec2::new(0.0, 0.0), Vec2::new(10.0, 0.0)];
    let between = Vec2::new(5.0, 0.0);
    assert!(
        cells
            .iter()
            .all(|&cell| is_nearest_to(cell, between, &cells))
    );
    assert!(!is_nearest_to(cells[0], Vec2::new(6.0, 0.0), &cells));
}

#[test]
fn a_small_court_gets_one_thing_in_its_middle_and_the_widest_park_no_more_than_the_most() {
    let pool = rows();
    let court = Rect::at(Vec2::new(100.0, 200.0), Vec2::new(40.0, 40.0));
    assert_eq!(grid_over(court, &pool), [Vec2::new(120.0, 220.0)]);
    let wide = Rect::at(Vec2::ZERO, Vec2::new(9000.0, 9000.0));
    let points = grid_over(wide, &pool);
    assert_eq!(points.len() as i64, MOST_IN_A_PARK);
    assert_eq!(points[0], Vec2::new(1500.0, 1500.0));
    assert_eq!(points[1], Vec2::new(4500.0, 1500.0), "row by row");
}

const PHASE: [fn(&Given<'_>, &mut Made); 1] = [spoil_the_used_parks];

/// How many things stand in each of the three parks.
fn in_each_park(day: &Day, made: &Made) -> [usize; 3] {
    [PARK, OTHER_PARK, THIRD_PARK].map(|block| {
        let plans = made.events().placements().iter();
        plans
            .filter(|plan| day.map.lot_holding(plan.placed_at()) == block)
            .count()
    })
}

fn spoiled(used: &[Cell]) -> [usize; 3] {
    let mut day = Day::new(5);
    day.used = used.to_vec();
    let made = day.after(&PHASE);
    in_each_park(&day, &made)
}

#[test]
fn a_park_she_used_has_things_in_it_and_one_she_did_not_has_none() {
    assert_eq!(spoiled(&[]), [0, 0, 0]);
    let found = spoiled(&[PARK]);
    assert!(found[0] > 1 && found[1] == 0 && found[2] == 0, "{found:?}");
    assert!(found[0] <= MOST_IN_A_PARK as usize);
}

#[test]
fn one_park_is_always_left_clean_the_one_she_used_longest_ago() {
    let found = spoiled(&[OTHER_PARK, PARK, THIRD_PARK]);
    assert!(found[0] > 0 && found[1] > 0 && found[2] == 0, "{found:?}");
}

#[test]
fn the_park_kept_clean_stays_so() {
    let mut day = Day::new(5);
    day.used = vec![PARK, OTHER_PARK, THIRD_PARK];
    let made = day.lend(|given| {
        let mut made = Made::new(given);
        made.keep_clean(PARK);
        spoil_the_used_parks(given, &mut made);
        made
    });
    let found = in_each_park(&day, &made);
    assert!(found[0] == 0 && found[1] > 0 && found[2] > 0, "{found:?}");
}

#[test]
fn what_stands_in_a_park_stays_put_shuts_nothing_and_keeps_apart() {
    for seed in 0..6 {
        let mut day = Day::new(12);
        day.seed = seed;
        day.used = vec![PARK];
        let made = day.after(&PHASE);
        let plans = made.events().placements();
        for plan in plans {
            let row = plan.row();
            assert!(!row.ends_the_day() && !row.moves(), "{}", plan.row_id());
            assert!(!row.is_handed_to_her_walk());
            assert_eq!(row.spawn_mode_on(12), SpawnMode::Map);
            assert!(
                row.obstructs_within() <= 16.0_f64.max(330.0 / 16.0),
                "{}",
                plan.row_id()
            );
            for other in plans.iter().filter(|other| !std::ptr::eq(*other, plan)) {
                let apart = plan.placed_at().distance_to(other.placed_at());
                assert!(apart >= rows::event_rules::EVENT_SPACING_ANY, "seed {seed}");
            }
        }
        assert!(
            made.notes()[0]
                .text
                .contains("in the park she used yesterday")
        );
        assert_eq!(made.notes()[0].kind, "roll");
    }
}

#[test]
fn a_tile_that_would_shut_a_route_or_that_the_parks_rule_refuses_takes_nothing() {
    let mut day = Day::new(5);
    day.used = vec![PARK];
    day.makes.no_park_ground = day.map.rect_tiles(day.map.calm_area_rect(PARK));
    assert_eq!(in_each_park(&day, &day.after(&PHASE)), [0, 0, 0]);
    day.makes.no_park_ground.clear();
    day.makes.fakes.rule.0 = day.map.rect_tiles(day.map.calm_area_rect(PARK));
    let made = day.after(&PHASE);
    assert_eq!(in_each_park(&day, &made), [0, 0, 0]);
    assert!(made.notes().is_empty());
}

/// Day 2, its walk passing the park of the day before, which is the one she used.
fn walked_again() -> Day {
    let mut day = Day::new(2);
    day.tutorial = Some(lesson_walk(&day.map, THIRD_PARK, Some(PARK)));
    day.used = vec![PARK];
    day
}

#[test]
fn the_park_of_the_day_before_is_spoiled_in_sight_of_the_way_on() {
    for seed in 0..8 {
        let mut day = walked_again();
        day.seed = seed;
        let seen = day.lend(|given| given.seen_from(PARK));
        assert!(!seen.is_empty(), "the walk passes the park");
        assert!(day.lend(|given| given.seen_from(OTHER_PARK)).is_empty());
        let made = day.after(&PHASE);
        let open = day.map.rect_tiles(day.map.calm_area_rect(PARK));
        let far = |tile: Cell| {
            let from = seen.iter().map(|from| (tile - *from).to_vec2().length());
            from.fold(f64::INFINITY, f64::min)
        };
        let edge = open.iter().map(|&tile| (far(tile), tile));
        let edge = edge
            .min_by(|one, two| one.0.total_cmp(&two.0))
            .expect("a park")
            .1;
        let nearest = made
            .events()
            .placements()
            .iter()
            .map(|plan| {
                (day.now().world_to_tile(plan.placed_at()) - edge)
                    .to_vec2()
                    .length()
            })
            .fold(f64::INFINITY, f64::min);
        assert!(nearest <= 2.0, "seed {seed}: {nearest}");
    }
}

#[test]
fn in_a_park_with_things_of_its_own_no_two_stand_on_each_other() {
    for side in 8..24 {
        let map = crate::hand::city(|draft, lattice| {
            let lot = lattice.block_rect(PARK);
            let mut layout = facts::BlockLayout::new();
            layout.carve_open_ground(base::CellRect::at(lot.position, Cell::new(side, 7)));
            draft.carve_block(PARK, layout);
        });
        let mut day = Day::on(12, map);
        day.used = vec![PARK];
        for seed in 0..12 {
            day.seed = seed;
            let made = day.after(&PHASE);
            let plans = made.events().placements();
            for (line, one) in plans.iter().enumerate() {
                for two in &plans[line + 1..] {
                    let apart = one.placed_at().distance_to(two.placed_at());
                    assert!(
                        apart >= rows::event_rules::EVENT_SPACING_ANY,
                        "side {side} seed {seed}: {apart}"
                    );
                }
            }
        }
    }
}

/// Where the park's own rule leaves two tiles side by side, every cell's thing would go there: the first takes it.
#[test]
fn where_little_ground_is_left_no_two_stand_on_each_other() {
    let mut day = Day::new(12);
    day.used = vec![PARK];
    let lot = day.map.calm_area_rect(PARK);
    let left = lot.position + Cell::new(lot.size.x / 2, lot.size.y / 2);
    let tiles = day.map.rect_tiles(lot);
    let refused = tiles
        .into_iter()
        .filter(|tile| *tile != left && *tile != left + Cell::new(1, 0));
    day.makes.no_park_ground = refused.collect();
    let made = day.after(&PHASE);
    assert_eq!(in_each_park(&day, &made), [1, 0, 0]);
}

/// What a park is spoiled with is drawn by the ground each row denies, which grows as the square of its reach.
#[test]
fn a_row_that_denies_twice_as_far_is_drawn_four_times_as_often_as_its_weight_says() {
    let day = Day::new(5);
    let pool = [day.row("busker"), day.row("homeless_yeller")];
    let area = |row: &Rc<EventDef>| {
        let reach = super::denial_radius(row);
        row.drawn_as_often() * reach * reach
    };
    let (one, other) = (area(&pool[0]), area(&pool[1]));
    assert!(super::denial_radius(&pool[0]) != super::denial_radius(&pool[1]));
    let mut draws = base::Random::new(7);
    let hits = (0..8000).filter(|_| super::pick(&pool, &mut draws).id() == "busker");
    let share = hits.count() as f64 / 8000.0;
    assert!((share - one / (one + other)).abs() < 0.02, "{share}");
}

/// Nothing that is sent while she walks is stood in a park.
#[test]
fn what_stands_in_a_park_is_placed_on_the_map() {
    for number in 1..=14 {
        let day = Day::new(number);
        let ground = day.now().tile_rect_to_world(day.map.calm_area_rect(PARK));
        let pool = day.lend(|given| super::what_a_park_can_hold(given, ground));
        for row in pool {
            let mode = row.spawn_mode_on(number);
            assert_eq!(mode, SpawnMode::Map, "day {number}: {}", row.id());
        }
    }
}

/// Where one of the grid stands near the park's edge already, she sees the park spoiled and nothing more is stood.
#[test]
fn nothing_more_is_stood_in_sight_where_one_stands_there_already() {
    let day = walked_again();
    day.lend(|given| {
        let mut made = Made::new(given);
        let open = day.map.rect_tiles(day.map.calm_area_rect(PARK));
        let seen = given.seen_from(PARK);
        let park = super::Park {
            pool: vec![day.row("busker")],
            open: open.clone(),
            cells: Vec::new(),
            rule: given.makes_rules.park_ground(given.city),
            has_furniture: false,
        };
        let mut draws = base::Random::new(1);
        let added = super::stand_one_in_sight(given, &mut made, &mut draws, &park, &seen, &[]);
        let edge = given.tile_of(added.expect("one in sight").placed_at());
        let again = super::stand_one_in_sight(given, &mut made, &mut draws, &park, &seen, &[edge]);
        assert!(again.is_none());
    });
}
