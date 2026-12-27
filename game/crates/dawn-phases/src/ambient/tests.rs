use super::{stand_the_ambient_rows, takes_every_bench};
use crate::hand::{
    Day, OTHER_PARK, PARK, THIRD_PARK, city, lattice, lesson_walk, location, playground,
};
use crate::{Given, Made};
use base::{Cell, CellRect, Rect, TileType, Vec2};
use facts::{BlockLayout, EventPlan, LocationKind, WorldMap};
use rows::PlacementView;
use rows::event_def::AmbientSource;

const PHASE: [fn(&Given<'_>, &mut Made); 1] = [stand_the_ambient_rows];

fn of(made: &Made, source: AmbientSource) -> Vec<&EventPlan> {
    let plans = made.events().placements().iter();
    plans
        .filter(|plan| plan.row().ambient_source() == source)
        .collect()
}

/// The block of each park with a group on it.
fn parks_with_a_group(day: &Day, made: &Made) -> Vec<Cell> {
    let groups = of(made, AmbientSource::ParkLawn);
    groups
        .iter()
        .map(|plan| day.map.lot_holding(plan.placed_at()))
        .collect()
}

#[test]
fn the_playground_is_heard_from_its_middle() {
    let day = Day::new(1);
    let made = day.after(&PHASE);
    let ground = playground();
    let middle = day.now().tile_rect_to_world(ground).center();
    let heard = of(&made, AmbientSource::Playground);
    assert_eq!(heard.len(), 1);
    assert_eq!(heard[0].placed_at(), middle);
}

#[test]
fn each_park_she_has_not_used_has_one_group_and_a_used_one_none() {
    let mut day = Day::new(5);
    let mut all = parks_with_a_group(&day, &day.after(&PHASE));
    all.sort_by_key(|block| (block.x, block.y));
    assert_eq!(all, [PARK, OTHER_PARK, THIRD_PARK]);
    day.used = vec![OTHER_PARK];
    let left = parks_with_a_group(&day, &day.after(&PHASE));
    assert!(left.len() == 2 && !left.contains(&OTHER_PARK));
}

#[test]
fn a_park_she_used_moves_no_other_parks_group() {
    // One park more, ahead of the others in the city's order: every park draws once, used or not.
    let first = Cell::new(1, 1);
    let map = city(|draft, lattice| {
        let lot = lattice.block_rect(first);
        draft.plan_block(first, facts::BlockPlan::of(base::BlockPurpose::Park));
        let mut layout = BlockLayout::new();
        layout.carve_open_ground(lot);
        draft.carve_block(first, layout);
        draft.fill_rect(lot, TileType::Park);
    });
    let mut day = Day::on(5, map);
    let places = |day: &Day| {
        let made = day.after(&PHASE);
        let groups = of(&made, AmbientSource::ParkLawn);
        groups
            .iter()
            .map(|plan| plan.placed_at())
            .collect::<Vec<_>>()
    };
    for seed in 0..8 {
        day.seed = seed;
        day.used = Vec::new();
        let all = places(&day);
        day.used = vec![first];
        let left = places(&day);
        assert_eq!(left.len(), all.len() - 1);
        assert!(
            left.iter().all(|at| all.contains(at)),
            "seed {seed}: {left:?} of {all:?}"
        );
    }
}

#[test]
fn a_group_stands_three_tiles_inside_its_park_on_open_lawn() {
    for seed in 0..12 {
        let mut day = Day::new(5);
        day.seed = seed;
        let made = day.after(&PHASE);
        for plan in of(&made, AmbientSource::ParkLawn) {
            let block = day.map.lot_holding(plan.placed_at());
            let inside = day.map.calm_area_rect(block).grow(-3);
            assert!(inside.has_cell(day.now().world_to_tile(plan.placed_at())));
            let park = day.map.park_furniture(block).expect("a park");
            let is_open = |at: Vec2| park.is_on_the_open_lawn(Rect::at(at, Vec2::ZERO));
            let is_lawn = |tile: &Cell| day.now().tile_at(*tile) == TileType::Park;
            let has_open = inside
                .cells()
                .any(|tile| is_lawn(&tile) && is_open(day.middle_of(tile)));
            assert!(!has_open || is_open(plan.placed_at()), "seed {seed}");
        }
    }
}

/// The third park's lawn five tiles square, which has one tile two deep inside it and none three.
fn with_a_thin_lawn(number: i64) -> Day {
    let map = city(|draft, lattice| {
        let lot = lattice.block_rect(THIRD_PARK);
        let mut layout = BlockLayout::new();
        layout.carve_open_ground(CellRect::at(lot.position, Cell::new(5, 5)));
        draft.carve_block(THIRD_PARK, layout);
    });
    Day::on(number, map)
}

#[test]
fn a_lawn_too_thin_holds_no_group_but_in_the_park_she_is_shown() {
    let day = with_a_thin_lawn(1);
    let made = day.after(&PHASE);
    let shown_none = parks_with_a_group(&day, &made);
    assert!(!shown_none.contains(&THIRD_PARK) && shown_none.len() == 2);

    let mut shown = with_a_thin_lawn(1);
    shown.tutorial = Some(lesson_walk(&shown.map, THIRD_PARK, None));
    let made = shown.after(&PHASE);
    let groups = of(&made, AmbientSource::ParkLawn);
    let tile = lattice().block_rect(THIRD_PARK).position + Cell::new(2, 2);
    assert!(
        groups
            .iter()
            .any(|plan| plan.placed_at() == shown.middle_of(tile)),
        "the park of the opening shot has its group two tiles inside"
    );
}

#[test]
fn nothing_ambient_stands_within_reach_of_a_door() {
    let mut day = Day::new(9);
    let ground = playground();
    day.doors = vec![day.now().tile_rect_to_world(ground).center()];
    let made = day.after(&PHASE);
    assert!(of(&made, AmbientSource::Playground).is_empty());
    let left = parks_with_a_group(&day, &made);
    assert!(
        left == [PARK, THIRD_PARK] || left == [THIRD_PARK, PARK],
        "{left:?}"
    );
}

#[test]
fn a_row_that_takes_no_ground_holds_no_place() {
    let mut day = Day::new(5);
    let ground = playground();
    let parks = [PARK, OTHER_PARK, THIRD_PARK].map(|block| lattice().block_rect(block));
    let open =
        |tiles: CellRect| location(None, LocationKind::Open, PlacementView::OffTheRoute, tiles);
    day.book([open(ground), open(parks[0]), open(parks[1]), open(parks[2])]);
    let made = day.after(&PHASE);
    let held: Vec<bool> = made
        .book()
        .all()
        .into_iter()
        .map(|place| made.book().held_by(place).is_some())
        .collect();
    assert_eq!(held, [false, false, false, false]);
}

#[test]
fn a_group_leaves_her_a_bench_to_sit_on() {
    let day = Day::new(5);
    let park = day.map.park_furniture(PARK).expect("a park");
    assert!(!park.benches().is_empty());
    let row = day.row("squirrels");
    let far = EventPlan::new(&row, Vec2::new(-4000.0, -4000.0), &[]);
    assert!(!takes_every_bench(&far, Some(park)));
    assert!(!takes_every_bench(&far, None));
    for tile in day.map.calm_area_rect(PARK).cells() {
        let on_it = EventPlan::new(&row, day.middle_of(tile), &[]);
        let kept = on_it
            .flock_ground(EventPlan::AMBIENT_ROOM)
            .grow(facts::map::park_furniture::ParkFurniture::ROOM);
        let free = park.benches().iter().any(|b| !b.drawn().intersects(kept));
        assert_eq!(takes_every_bench(&on_it, Some(park)), !free, "{tile:?}");
    }
}

#[test]
fn a_day_with_a_bag_of_its_own_has_nothing_ambient() {
    let mut day = Day::new(5);
    day.spec = rows::DaySpec::for_section(2, 200.0, "", rows::day_spec::DEFAULT_ESCAPE_BAG);
    assert!(day.after(&PHASE).events().placements().is_empty());
}

/// Over small parks of many sizes and draws: a group never takes every bench where a tile of its lawn would leave one.
#[test]
fn in_a_small_park_a_group_moves_off_the_last_bench() {
    let mut moved = 0;
    for side in 8..22 {
        let map = city(|draft, lattice| {
            let lot = lattice.block_rect(THIRD_PARK);
            let mut layout = BlockLayout::new();
            layout.carve_open_ground(CellRect::at(lot.position, Cell::new(side, side)));
            draft.carve_block(THIRD_PARK, layout);
        });
        let mut day = Day::on(5, map);
        let Some(park) = day.map.park_furniture(THIRD_PARK).cloned() else {
            continue;
        };
        if park.benches().is_empty() {
            continue;
        }
        let row = day.row("squirrels");
        let lawn: Vec<Cell> = day
            .map
            .calm_area_rect(THIRD_PARK)
            .grow(-3)
            .cells()
            .collect();
        let leaves_one = |tile: &Cell| {
            let there = EventPlan::new(&row, day.middle_of(*tile), &[]);
            !takes_every_bench(&there, Some(&park))
        };
        let is_taking = lawn.iter().any(|tile| !leaves_one(tile));
        let is_leaving = lawn.iter().any(leaves_one);
        if !is_taking || !is_leaving {
            continue;
        }
        for seed in 0..40 {
            day.seed = seed;
            let made = day.after(&PHASE);
            for plan in of(&made, AmbientSource::ParkLawn) {
                if day.map.lot_holding(plan.placed_at()) == THIRD_PARK {
                    assert!(
                        !takes_every_bench(plan, Some(&park)),
                        "side {side} seed {seed}"
                    );
                    moved += 1;
                }
            }
        }
    }
    assert!(
        moved > 0,
        "no size had a tile that takes every bench and one that does not"
    );
}

#[test]
fn a_groups_tile_is_the_days_draw() {
    let at = |seed| {
        let mut day = Day::new(5);
        day.seed = seed;
        let made = day.after(&PHASE);
        of(&made, AmbientSource::ParkLawn)[0].placed_at()
    };
    assert!((1..8).any(|seed| at(seed) != at(0)));
}

#[test]
fn the_shown_park_with_a_deep_lawn_holds_its_group_three_tiles_inside_as_any_park() {
    for seed in 0..12 {
        let mut day = Day::new(1);
        day.seed = seed;
        day.tutorial = Some(lesson_walk(&day.map, PARK, None));
        let made = day.after(&PHASE);
        let inside = day.map.calm_area_rect(PARK).grow(-3);
        let mut groups = of(&made, AmbientSource::ParkLawn).into_iter();
        let shown = groups.find(|plan| day.map.lot_holding(plan.placed_at()) == PARK);
        let tile = day
            .now()
            .world_to_tile(shown.expect("its group").placed_at());
        assert!(inside.has_cell(tile), "seed {seed}");
    }
}
