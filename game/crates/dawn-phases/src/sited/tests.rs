use super::{RecipeRow, across_the_section, recipe_placement, street_ground};
use crate::hand::{Day, her_street, location, segment};
use base::{Cell, CellRect, Random, TileType, Vec2};
use facts::{EventPlan, Location, LocationKind, WorldMap};
use ports::FakePlaces;
use rows::PlacementView;
use rows::event_rules::clearance_around_her;

fn section(tiles: CellRect) -> Location {
    location(
        Some(her_street()),
        LocationKind::Section,
        PlacementView::OnTheRoute,
        tiles,
    )
}

fn stretch(along: i32) -> CellRect {
    let ground = her_street().tile_rect();
    CellRect::at(
        ground.position + Cell::new(along, 0),
        Cell::new(3, ground.size.y),
    )
}

#[test]
fn a_roadblock_across_a_section_stands_on_the_road_nearest_its_middle() {
    let day = Day::new(13);
    let place = section(stretch(4));
    let row = day.row("roadblock");
    let mut draws = Random::new(1);
    let across = |draws: &mut Random, day: &Day| {
        across_the_section(&row, &*day.builder, day.now(), &place, draws)
    };
    let found = across(&mut draws, &day).expect("a road tile takes it");
    let tile = day.now().world_to_tile(found.placed_at());
    let middle = day.now().world_to_tile(place.center());
    assert_eq!(day.now().tile_at(tile), TileType::Road);
    let asked: Vec<Cell> = day.builder.asked.borrow().iter().map(|ask| ask.1).collect();
    assert_eq!(asked, [tile]);
    assert!(
        (tile - middle).length_squared() <= 1,
        "{tile:?} against {middle:?}"
    );
}

#[test]
fn it_tries_the_next_road_tile_where_one_cannot_be_built_and_the_main_road_takes_none() {
    let mut day = Day::new(13);
    let place = section(stretch(4));
    let row = day.row("roadblock");
    let first = {
        let found = across_the_section(&row, &*day.builder, day.now(), &place, &mut Random::new(1));
        day.now().world_to_tile(found.expect("built").placed_at())
    };
    day.builder = std::rc::Rc::new(crate::hand::Builder {
        refuses: vec![first],
        ..Default::default()
    });
    let next = across_the_section(&row, &*day.builder, day.now(), &place, &mut Random::new(1));
    assert_ne!(
        day.now().world_to_tile(next.expect("another").placed_at()),
        first
    );

    let upright = segment((2, 2), false);
    let on_the_main = location(
        Some(upright),
        LocationKind::Section,
        PlacementView::OnTheRoute,
        upright.tile_rect(),
    );
    let main = Day::on(13, crate::hand::city(|draft, _| draft.lay_main_road(2)));
    let built = across_the_section(
        &row,
        &*main.builder,
        main.now(),
        &on_the_main,
        &mut Random::new(1),
    );
    assert!(built.is_none());
}

#[test]
fn a_streets_ground_is_each_tile_as_often_as_it_is_offered_and_none_on_top_of_her() {
    let mut day = Day::new(5);
    let street = her_street();
    let tiles = day.map.rect_tiles(street.tile_rect());
    let (near, far) = (tiles[0], *tiles.last().expect("tiles"));
    day.makes.fakes.street.offers = vec![(near, 2.0), (far, 3.0)];
    let row = day.row("roadblock");
    let ground = &day.makes.fakes.street;
    let at_near = day.middle_of(near);
    let away = Vec2::new(-5000.0, -5000.0);
    let all = street_ground(day.now(), ground, &street, &row, away);
    assert_eq!(all, [near, near, far, far, far]);
    let beside = street_ground(day.now(), ground, &street, &row, at_near);
    assert_eq!(beside, [far, far, far]);
    let clear = clearance_around_her(&row);
    let just_past = at_near + Vec2::new(0.0, clear + 1.0);
    assert_eq!(
        street_ground(day.now(), ground, &street, &row, just_past).len(),
        5
    );
    let just_within = at_near + Vec2::new(0.0, clear);
    assert_eq!(
        street_ground(day.now(), ground, &street, &row, just_within).len(),
        3
    );
}

/// A recipe's `busker` on the middle of `tile`, or `off` px from it, on a day with one place holding its street and
/// the ground offering `offered`; with it the run and the first draw the build was handed.
#[allow(clippy::too_many_arguments, reason = "each case changes one of them")]
fn recipe_on(
    mut day: Day,
    tile: Cell,
    off: f64,
    offered: Cell,
    room: bool,
    number: i64,
    already: &[EventPlan],
) -> (Result<EventPlan, String>, (CellRect, f64)) {
    day.offer([offered]);
    if !room {
        day.makes.no_room = vec![tile];
    }
    let place = location(
        Some(her_street()),
        LocationKind::Sidewalk,
        PlacementView::OnTheRoute,
        CellRect::at(Cell::new(40, 16), Cell::new(2, 1)),
    );
    let book = FakePlaces {
        places: vec![(place, None)],
        ..FakePlaces::default()
    };
    let row = day.row("busker");
    let ground = day.makes.ground_for_rows();
    let asked = RecipeRow {
        row: &row,
        day: number,
        at: day.middle_of(tile) + Vec2::new(off, 0.0),
        seed: 3,
        already,
        standing: &[],
        ground: &ground,
        builds: &*day.builder,
        book: &book,
    };
    let mut rules = ports::MakesTheRules::room(&day.makes, day.now(), &Default::default());
    let found = recipe_placement(&asked, day.now(), &mut *rules);
    let within = day.builder.asked.borrow().last().map(|ask| ask.2);
    let drew = day.builder.drew.borrow().last().copied();
    (
        found,
        (within.unwrap_or_default(), drew.unwrap_or_default()),
    )
}

fn recipe(
    tile: Cell,
    off: f64,
    offered: Cell,
    room: bool,
    number: i64,
) -> Result<EventPlan, String> {
    recipe_on(Day::new(number), tile, off, offered, room, number, &[]).0
}

#[test]
fn a_recipes_row_stands_where_it_is_named_or_says_why_not() {
    let tile = Cell::new(40, 16);
    let other = Cell::new(41, 16);
    let stood = recipe(tile, 0.0, tile, true, 5).expect("it stands");
    assert_eq!(stood.row_id(), "busker");
    let why = |found: Result<EventPlan, String>| found.expect_err("refused");
    assert!(why(recipe(tile, 4.0, tile, true, 5)).contains("not at the middle of a tile"));
    assert!(why(recipe(tile, 0.0, other, true, 5)).contains("does not take busker there"));
    assert!(why(recipe(Cell::new(50, 16), 0.0, tile, true, 5)).contains("no location holds"));
    assert!(why(recipe(tile, 0.0, tile, false, 5)).contains("rules refuse busker"));
}

#[test]
fn a_recipes_row_the_units_draw_keeps_its_route_on_its_run_and_is_built_from_the_scenes_seed() {
    let tile = Cell::new(40, 16);
    let day = Day::new(5);
    let mut draws = Random::new(3);
    let first = draws.randf();
    let (_, asked) = recipe_on(day, tile, 0.0, tile, true, 5, &[]);
    assert_eq!(asked.0, her_street().run_rect());
    assert_eq!(asked.1, first);
}

#[test]
fn a_recipes_row_takes_a_role_and_is_judged_among_what_the_scene_laid_before_it() {
    let tile = Cell::new(40, 16);
    let (stood, _) = recipe_on(Day::new(5), tile, 0.0, tile, true, 5, &[]);
    assert_ne!(stood.expect("it stands").role(), base::BlockerRole::None);
    let mut day = Day::new(5);
    day.makes.apart = 100.0;
    let beside = day.plan("busker", day.middle_of(Cell::new(41, 16)));
    let (refused, _) = recipe_on(day, tile, 0.0, tile, true, 5, &[beside]);
    assert!(refused.expect_err("too near").contains("rules refuse"));
}

#[test]
fn a_roadblock_across_a_section_never_stands_on_its_sidewalks() {
    let mut day = Day::new(13);
    let place = section(stretch(4));
    let road = |tile: &Cell| day.now().tile_at(*tile) == TileType::Road;
    let refuses = day
        .map
        .rect_tiles(place.tiles())
        .into_iter()
        .filter(road)
        .collect();
    day.builder = std::rc::Rc::new(crate::hand::Builder {
        refuses,
        ..Default::default()
    });
    let row = day.row("roadblock");
    let found = across_the_section(&row, &*day.builder, day.now(), &place, &mut Random::new(1));
    assert!(found.is_none());
}

#[test]
fn a_recipes_row_of_another_day_or_that_cannot_be_built_is_refused_by_name() {
    let tile = Cell::new(40, 16);
    let day = Day::new(5);
    let number = (1..=14)
        .find(|&number| !day.row("busker").available_on(number))
        .expect("the row is not out on every day");
    let early = recipe(tile, 0.0, tile, true, number);
    let why = early.expect_err("not today");
    assert!(
        why.contains("busker is not placed on the map on day"),
        "{why}"
    );
    let mut day = Day::new(5);
    day.builder = std::rc::Rc::new(crate::hand::Builder {
        refuses: vec![tile],
        ..Default::default()
    });
    let (unbuilt, _) = recipe_on(day, tile, 0.0, tile, true, 5, &[]);
    assert!(
        unbuilt
            .expect_err("unbuilt")
            .contains("busker cannot be built on tile")
    );
}

/// A wall is never stood on a tile a route runs along: the row's whole ground holds such a tile, the ground of the
/// wall it is that day does not.
#[test]
fn a_recipes_row_stands_on_the_ground_of_the_role_it_takes_and_no_other() {
    let tile = Cell::new(40, 16);
    let other = Cell::new(41, 16);
    let row = Day::new(5).row("charging_dog");
    let role = rows::event_rules::role_for(&row.for_day(5), 5);
    assert_eq!(role, base::BlockerRole::Wall);
    let on = |own: Cell| {
        let mut day = Day::new(5);
        day.makes.role_ground = vec![(role, vec![(own, 1.0)])];
        recipe_of("charging_dog", day, 5, tile)
    };
    let stood = on(tile).expect("the wall's ground has it");
    assert_eq!(stood.role(), base::BlockerRole::Wall);
    let refused = on(other).expect_err("the row's ground has it, the wall's does not");
    assert!(refused.contains("does not take charging_dog"), "{refused}");
}

/// A front whose road is too short is offered beside the ground, the location taking it or not.
#[test]
fn a_recipes_row_may_stand_on_a_front_whose_road_is_too_short() {
    let tile = Cell::new(40, 16);
    let mut day = Day::new(5);
    day.makes.short_of_road = vec![tile];
    day.makes.role_ground = vec![(base::BlockerRole::Wall, Vec::new())];
    assert!(recipe_of("charging_dog", day, 5, tile).is_ok());
}

/// The dog of day 3 is another row from the day after: it stands on the map and notices her.
#[test]
fn a_recipes_row_is_the_row_as_it_is_on_that_day() {
    let tile = Cell::new(40, 16);
    let stood = recipe_of("charging_dog", Day::new(5), 5, tile).expect("it stands");
    let declared = Day::new(5).row("charging_dog");
    assert_ne!(
        format!("{:?}", declared.redraft()),
        format!("{:?}", declared.for_day(5).redraft())
    );
    assert_eq!(
        format!("{:?}", stood.row().redraft()),
        format!("{:?}", declared.for_day(5).redraft())
    );
}

#[test]
fn a_recipes_row_is_judged_among_what_stands_for_the_day_too() {
    let tile = Cell::new(40, 16);
    let mut day = Day::new(5);
    day.makes.apart = 100.0;
    day.standing = vec![day.plan("busker", day.middle_of(Cell::new(41, 16)))];
    let refused = recipe_of("busker", day, 5, tile).expect_err("too near what stands");
    assert!(refused.contains("rules refuse"), "{refused}");
}

/// The recipe's `id` on the middle of `tile`, which the row's whole ground holds, on a day with one place holding
/// its street.
fn recipe_of(id: &str, mut day: Day, number: i64, tile: Cell) -> Result<EventPlan, String> {
    day.offer([tile]);
    let place = location(
        Some(her_street()),
        LocationKind::Sidewalk,
        PlacementView::OnTheRoute,
        CellRect::at(Cell::new(40, 16), Cell::new(2, 1)),
    );
    let book = FakePlaces {
        places: vec![(place, None)],
        ..FakePlaces::default()
    };
    let row = day.row(id);
    let ground = day.makes.ground_for_rows();
    let asked = RecipeRow {
        row: &row,
        day: number,
        at: day.middle_of(tile),
        seed: 3,
        already: &[],
        standing: &day.standing,
        ground: &ground,
        builds: &*day.builder,
        book: &book,
    };
    let mut rules = ports::MakesTheRules::room(&day.makes, day.now(), &Default::default());
    recipe_placement(&asked, day.now(), &mut *rules)
}

/// A location takes only its own kind of ground: a section, its carriageway, however the row's ground lies.
#[test]
fn a_recipes_row_is_refused_where_the_location_does_not_take_the_ground() {
    let tile = Cell::new(40, 16);
    let mut day = Day::new(5);
    day.offer([tile]);
    let book = FakePlaces {
        places: vec![(section(CellRect::at(tile, Cell::new(1, 1))), None)],
        ..FakePlaces::default()
    };
    let row = day.row("busker");
    let ground = day.makes.ground_for_rows();
    let asked = RecipeRow {
        row: &row,
        day: 5,
        at: day.middle_of(tile),
        seed: 3,
        already: &[],
        standing: &[],
        ground: &ground,
        builds: &*day.builder,
        book: &book,
    };
    let mut rules = ports::MakesTheRules::room(&day.makes, day.now(), &Default::default());
    let found = recipe_placement(&asked, day.now(), &mut *rules);
    let why = found.expect_err("a section takes no sidewalk");
    assert!(why.contains("does not take busker there"), "{why}");
}

/// A roadblock is not laid across a tree's pit: the next road tile takes it.
#[test]
fn a_roadblock_across_a_section_keeps_off_a_trees_pit() {
    let place = section(stretch(4));
    let row = Day::new(13).row("roadblock");
    let across = |day: &Day| {
        let found = across_the_section(&row, &*day.builder, day.now(), &place, &mut Random::new(1));
        found.map(|plan| plan.placed_at())
    };
    let clean = across(&Day::new(13)).expect("a road tile takes it");
    let map = crate::hand::city(|draft, lattice| {
        let tree = rows::Fixture::new(
            rows::fixture::Kind::StreetTree,
            clean,
            lattice.grid().tile_at(clean),
            her_street().key(),
            Vec2::ZERO,
        );
        draft.lay_fixtures(facts::CityFixtures::new(&[tree], lattice.grid()));
    });
    let moved = across(&Day::on(13, map));
    assert_ne!(moved, Some(clean));
}
