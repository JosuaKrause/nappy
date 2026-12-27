use super::{MOST, Roadblocks, count_the_route_without_one, draw};
use crate::hand::{Day, PARK, city, lattice, location, segment, tiles_of, walk_along};
use crate::{Given, Made};
use base::{Cell, CellRect, Random, TileType, Vec2};
use facts::{LocationKind, Segment, WorldMap};
use ports::LocationId;
use rows::PlacementView;

/// The whole phase, one after another.
fn stand_the_roadblocks(given: &Given<'_>, made: &mut Made) {
    if let Some(mut phase) = Roadblocks::begin(given, made) {
        while phase.go_on(given, made) {}
    }
}

const PHASE: [fn(&Given<'_>, &mut Made); 1] = [stand_the_roadblocks];

#[test]
fn a_section_twice_as_far_from_the_roadblocks_is_drawn_four_times_as_often() {
    let pool = [
        (LocationId(0), Vec2::new(100.0, 0.0)),
        (LocationId(1), Vec2::new(200.0, 0.0)),
    ];
    let mut draws = Random::new(3);
    let far = |placed: &[Vec2], draws: &mut Random| {
        let hits = (0..4000).filter(|_| draw(&pool, placed, draws) == LocationId(1));
        hits.count() as f64 / 4000.0
    };
    let with_one_standing = far(&[Vec2::ZERO], &mut draws);
    assert!(
        (with_one_standing - 0.8).abs() < 0.03,
        "{with_one_standing}"
    );
    let the_first = far(&[], &mut draws);
    assert!((the_first - 0.5).abs() < 0.03, "{the_first}");
}

/// The streets the routes of these tests run along: across the city, away from her door.
fn route() -> Vec<Segment> {
    (0..8).map(|x| segment((x, 5), true)).collect()
}

/// A stretch of the carriageway and sidewalks of a street, as long as a section.
fn stretch(street: &Segment, along: i32) -> CellRect {
    let ground = street.tile_rect();
    CellRect::at(
        ground.position + Cell::new(along, 0),
        Cell::new(3, ground.size.y),
    )
}

/// The road tile in the middle of a stretch.
fn middle_of(day: &Day, ground: CellRect) -> Cell {
    let center = day
        .now()
        .world_to_tile(day.now().tile_rect_to_world(ground).center());
    let road = |tile: &Cell| day.now().tile_at(*tile) == TileType::Road;
    assert!(road(&center), "{center:?}");
    center
}

/// Day 13 with a section beside the routes on each of `grounds`, on the street of each, and a ground that offers the
/// roadblock all of it.
fn roadblock_day(map: facts::CityMap, grounds: &[(Segment, i32)]) -> Day {
    let mut day = Day::on(13, map);
    day.walk = walk_along(
        &day.map,
        &day.today,
        &route(),
        day.map.stepping_out_position(),
    );
    let places = grounds.iter().map(|(street, along)| {
        location(
            Some(*street),
            LocationKind::Section,
            PlacementView::RouteAdjacent,
            stretch(street, *along),
        )
    });
    let places: Vec<_> = places.collect();
    let offered: Vec<Cell> = places
        .iter()
        .flat_map(|place| day.map.rect_tiles(place.tiles()))
        .collect();
    day.book(places);
    day.offer(offered);
    day
}

fn two_sections() -> [(Segment, i32); 2] {
    [(segment((1, 5), true), 4), (segment((5, 5), true), 4)]
}

fn stood(day: &Day) -> Vec<Cell> {
    tiles_of(day, &day.after(&PHASE), "roadblock")
}

#[test]
fn one_stands_in_the_middle_of_the_road_of_each_section_that_brings_one_close() {
    let day = roadblock_day(city(|_, _| {}), &two_sections());
    let mut found = stood(&day);
    found.sort_by_key(|tile| tile.x);
    let [one, two] = two_sections().map(|(street, along)| middle_of(&day, stretch(&street, along)));
    assert_eq!(found, [one, two]);
    let stood = day.after(&PHASE);
    let mut plans = stood.events().placements().iter();
    assert!(plans.all(|plan| plan.role() != base::BlockerRole::None));
    let made = day.after(&PHASE);
    assert!(
        made.book()
            .all()
            .iter()
            .all(|id| made.book().held_by(*id).is_some())
    );
    let note = &made.notes()[0];
    assert_eq!(note.kind, "plan");
    assert!(
        note.text
            .starts_with("2 roadblock placed beside the day's routes"),
        "{}",
        note.text
    );
}

#[test]
fn one_stands_at_a_time_and_the_phase_says_when_no_other_follows() {
    let day = roadblock_day(city(|_, _| {}), &two_sections());
    day.lend(|given| {
        let mut made = Made::new(given);
        let mut phase = Roadblocks::begin(given, &made).expect("the row's day");
        for (goes_on, standing, notes) in [(true, 1, 0), (true, 2, 0), (false, 2, 1)] {
            assert_eq!(phase.go_on(given, &mut made), goes_on);
            assert_eq!(made.placed().len(), standing);
            assert_eq!(made.notes().len(), notes);
        }
        // The paths round the second were walked over ground the first shuts too.
        let stood: Vec<Vec2> = made.placed().iter().map(|plan| plan.placed_at()).collect();
        assert_eq!(day.makes.heard.borrow().told.paths_with, stood);
    });
}

#[test]
fn a_day_without_the_roadblocks_row_has_none() {
    let mut day = roadblock_day(city(|_, _| {}), &two_sections());
    day.spec = rows::DaySpec::for_day(12, base::tuning::day_length(12));
    let made = day.after(&PHASE);
    assert!(made.events().placements().is_empty() && made.notes().is_empty());
}

#[test]
fn none_stands_where_it_would_bring_no_route_tile_close_to_one() {
    let far = [(segment((1, 8), true), 4)];
    let day = roadblock_day(city(|_, _| {}), &far);
    assert!(stood(&day).is_empty());
}

#[test]
fn no_more_stand_once_every_route_tile_has_one_close_by() {
    let beside = [(segment((1, 5), true), 4), (segment((1, 5), true), 6)];
    let mut day = roadblock_day(city(|_, _| {}), &beside);
    let kept = middle_of(&day, stretch(&beside[0].0, 4)) + Cell::new(1, 0);
    let shut: Vec<Cell> = route()
        .iter()
        .flat_map(|street| day.map.rect_tiles(street.tile_rect()))
        .filter(|tile| *tile != kept)
        .collect();
    assert_eq!(
        stood(&day).len(),
        2,
        "each of the two leaves tiles for the other"
    );
    day.makes.fakes.paths.shut = shut;
    assert_eq!(stood(&day).len(), 1);
}

#[test]
fn none_stands_on_the_main_road() {
    let upright = [(segment((2, 2), false), 0)];
    let along_it = |main_road| {
        let map = city(|draft, _| draft.lay_main_road(main_road));
        let mut day = Day::on(13, map);
        day.walk = walk_along(&day.map, &day.today, &[upright[0].0], Vec2::ZERO);
        let ground = upright[0].0.tile_rect();
        let tiles = CellRect::at(ground.position, Cell::new(ground.size.x, 3));
        day.book([location(
            Some(upright[0].0),
            LocationKind::Section,
            PlacementView::RouteAdjacent,
            tiles,
        )]);
        day.offer(day.map.rect_tiles(tiles));
        stood(&day).len()
    };
    assert_eq!(along_it(2), 0);
    assert_eq!(along_it(5), 1);
}

#[test]
fn none_stands_on_ground_the_day_does_not_offer_it() {
    let mut day = roadblock_day(city(|_, _| {}), &two_sections());
    day.offer([Cell::new(1, 1)]);
    assert!(stood(&day).is_empty());
}

#[test]
fn it_moves_to_the_nearest_tile_that_has_room_all_round() {
    let mut day = roadblock_day(city(|_, _| {}), &two_sections()[..1]);
    let [(street, along), _] = two_sections();
    let middle = middle_of(&day, stretch(&street, along));
    day.makes.no_room = vec![middle];
    let found = stood(&day);
    assert_eq!(found.len(), 1);
    let off = found[0] - middle;
    assert_eq!(off.x.abs() + off.y.abs(), 1);
}

#[test]
fn none_stands_within_reach_of_where_she_is_put_down() {
    let mut day = roadblock_day(city(|_, _| {}), &[]);
    let her = day.map.stepping_out_position();
    day.walk = walk_along(&day.map, &day.today, &[crate::hand::her_street()], her);
    // A section round the step out of her door: its middle is where she is put down.
    let ground = CellRect::at(
        day.now().world_to_tile(her) - Cell::new(8, 1),
        Cell::new(17, 3),
    );
    day.book([location(
        Some(crate::hand::her_street()),
        LocationKind::Section,
        PlacementView::RouteAdjacent,
        ground,
    )]);
    day.offer(day.map.rect_tiles(ground));
    let clear = rows::event_rules::clearance_around_her(&day.row("roadblock"));
    let found = stood(&day);
    assert!(!found.is_empty(), "a tile far enough takes it");
    for tile in found {
        assert!(day.middle_of(tile).distance_to(her) > clear, "{tile:?}");
    }
}

/// A roadblock takes a tile only where the rules leave all the room there is: some of it is not enough.
#[test]
fn a_tile_with_only_some_room_is_passed_over() {
    let mut day = roadblock_day(city(|_, _| {}), &two_sections()[..1]);
    let [(street, along), _] = two_sections();
    let middle = middle_of(&day, stretch(&street, along));
    day.makes.little_room = vec![middle];
    let found = stood(&day);
    assert_eq!(found.len(), 1);
    assert_ne!(found[0], middle);
}

#[test]
fn a_section_already_filled_takes_none() {
    let mut day = roadblock_day(city(|_, _| {}), &two_sections());
    day.makes.fakes.places.places[0].0.record(None);
    let [_, (street, along)] = two_sections();
    assert_eq!(stood(&day), [middle_of(&day, stretch(&street, along))]);
}

#[test]
fn two_keep_the_distance_the_rules_ask_between_them() {
    let beside = [(segment((1, 5), true), 4), (segment((1, 5), true), 7)];
    let mut day = roadblock_day(city(|_, _| {}), &beside);
    day.makes.apart = 400.0;
    assert_eq!(stood(&day).len(), 1);
    day.makes.apart = 0.0;
    assert_eq!(stood(&day).len(), 2);
}

#[test]
fn no_more_stand_than_the_most_whatever_is_left_uncovered() {
    let many: Vec<(Segment, i32)> = (0..8)
        .flat_map(|x| [0, 4, 8, 12].map(|along| (segment((x, 5), true), along)))
        .collect();
    let day = roadblock_day(city(|_, _| {}), &many);
    assert_eq!(stood(&day).len(), MOST);
    assert!(many.len() > MOST);
}

#[test]
fn the_route_left_without_one_is_counted_for_the_run_log_alone() {
    let mut day = roadblock_day(city(|_, _| {}), &two_sections());
    let phases = [
        stand_the_roadblocks as fn(&Given<'_>, &mut Made),
        count_the_route_without_one,
    ];
    assert_eq!(day.after(&phases).notes().len(), 1);
    day.is_traced = true;
    let made = day.after(&phases);
    let counted = &made.notes()[1].text;
    let of_the_route = day.after(&PHASE);
    let left = of_the_route.notes()[0]
        .text
        .split("; ")
        .nth(1)
        .expect("the count");
    let left: usize = left.split(' ').next().unwrap().parse().unwrap();
    assert!(
        counted.starts_with(&format!("{left} of ")),
        "{counted} against {left}"
    );
    assert!(counted.contains("have no roadblock within"), "{counted}");
}

#[test]
fn a_door_or_a_wall_of_the_row_counts_as_no_roadblock_on_the_route() {
    let mut day = roadblock_day(city(|_, _| {}), &[]);
    day.is_traced = true;
    let [(street, along), _] = two_sections();
    let mut wall = day.plan(
        "roadblock",
        day.middle_of(middle_of(&day, stretch(&street, along))),
    );
    let counted = |day: &Day| {
        let made = day.after(&[count_the_route_without_one]);
        made.notes()[0]
            .text
            .split(' ')
            .next()
            .unwrap()
            .parse::<usize>()
            .unwrap()
    };
    day.standing = vec![wall.clone()];
    let with_one = counted(&day);
    wall.stand_in_the_wall();
    day.standing = vec![wall];
    assert!(counted(&day) > with_one);
}

/// The roadblock is asked for the ground of the role it takes that day, and its room for that role: a wall's, once
/// the run's heat has its guard hunt.
#[test]
fn a_roadblock_stands_on_the_ground_of_its_own_role() {
    let mut day = roadblock_day(city(|_, _| {}), &two_sections());
    day.heat = 8;
    let role = rows::event_rules::role_for(&day.row("roadblock"), 13);
    assert_eq!(role, base::BlockerRole::Wall);
    let offers = day.makes.fakes.street.offers.clone();
    day.makes.role_ground = vec![(role, offers)];
    assert_eq!(stood(&day).len(), 2);
    let heard = day.makes.heard.borrow();
    assert!(heard.told.rooms.iter().all(|(asked, _)| *asked == role));
}

/// What stands for the day, the seals and the region wall, takes room from a roadblock as what was placed does, and
/// shuts ground as the first paths are made.
#[test]
fn a_roadblock_keeps_its_room_from_what_stands_and_the_paths_are_made_with_it() {
    let mut day = roadblock_day(city(|_, _| {}), &two_sections());
    let [(street, along), _] = two_sections();
    let middle = middle_of(&day, stretch(&street, along));
    day.standing = vec![day.plan("busker", day.middle_of(middle))];
    day.makes.apart = 200.0;
    assert_eq!(stood(&day).len(), 1);
    assert_eq!(day.makes.heard.borrow().told.paths_of.first(), Some(&1));
}

/// A section asked again stands on another tile, and what it then covers is asked anew: the first answer says nothing
/// of it.
#[test]
fn what_a_section_covers_is_forgotten_with_its_offer() {
    let beside = [(segment((1, 5), true), 4), (segment((1, 5), true), 7)];
    let mut day = roadblock_day(city(|_, _| {}), &beside);
    day.makes.apart = 100.0;
    let [one, two] = beside.map(|(street, along)| middle_of(&day, stretch(&street, along)));
    let body = |tile: Cell| day.plan("roadblock", day.middle_of(tile)).body_at();
    // Round the first section's middle one tile of a route, and round the second's that one and another: once the
    // second stands, what the first covered at its middle brings nothing, and what it covers beside it does.
    day.makes.paths_round = vec![(body(one), vec![one]), (body(two), vec![one, two])];
    for seed in 0..8 {
        day.seed = seed;
        assert_eq!(stood(&day).len(), 2, "seed {seed}");
    }
}

/// A roadblock is close by within the widest circle a mark's task is looked for in.
#[test]
fn a_roadblock_is_close_by_within_the_widest_circle_of_a_mark() {
    let day = roadblock_day(city(|_, _| {}), &two_sections());
    stood(&day);
    let widest = *facts::plan::placing::mark_rings(day.map.lattice())
        .last()
        .expect("a mark has rings");
    let heard = day.makes.heard.borrow();
    assert!(!heard.told.paths_over.is_empty());
    assert!(heard.told.paths_over.iter().all(|asked| asked.2 == widest));
}

/// Her paths are asked from every tile within a tile and a half of the roadblock's disc, row by row and then column
/// by column, and from no tile off the map.
#[test]
fn a_roadblocks_body_is_touched_from_every_tile_within_a_tile_and_a_half_of_it() {
    let touched_at = |tile: Cell| {
        let mut day = roadblock_day(city(|_, _| {}), &[]);
        let ground = CellRect::at(tile, Cell::new(1, 1));
        day.book([location(
            Some(segment((0, 1), true)),
            LocationKind::Section,
            PlacementView::RouteAdjacent,
            ground,
        )]);
        day.offer([tile]);
        stood(&day);
        let heard = day.makes.heard.borrow();
        let (from, _, _) = heard.told.paths_over.first().expect("asked").clone();
        from
    };
    let day = Day::new(13);
    let middle = lattice().block_rect(PARK).position + Cell::new(5, 5);
    let from = touched_at(middle);
    let has = |x, y| from.contains(&(middle + Cell::new(x, y)));
    // A disc of 104px and a tile and a half more: 152px, between tile centres 143px and 160px from it.
    assert_eq!(day.row("roadblock").obstructs_within(), 104.0);
    assert!(has(4, 0) && has(4, 2) && has(2, 4), "{from:?}");
    assert!(!has(5, 0) && !has(4, 3), "{from:?}");
    assert!(
        from.windows(2)
            .all(|two| (two[0].y, two[0].x) < (two[1].y, two[1].x))
    );
    let corner = touched_at(Cell::new(1, 1));
    assert!(corner.contains(&Cell::ZERO));
    assert!(corner.iter().all(|tile| tile.x >= 0 && tile.y >= 0));
}

/// Past the two fields lies the longer period of the streets, 624px on the game's lattice, so no section a rule could
/// ask about is left out on either axis.
#[test]
fn the_sections_are_offered_again_two_fields_and_the_longer_period_out() {
    let day = roadblock_day(city(|_, _| {}), &two_sections());
    let row = day.row("roadblock");
    let within = day.lend(|given| {
        let made = Made::new(given);
        super::Ground::new(given, &made, &row).reoffer_within(given)
    });
    let spacing = rows::event_rules::EVENT_SPACING_ANY;
    let fields = 2.0 * row.field_reach().max(spacing);
    assert!((within - fields - 624.0).abs() < 1e-9, "{within}");
}
