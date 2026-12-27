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

/// A recipe's `busker` on the middle of `tile`, or on `off` px from it, on a day with one place holding its street
/// and the ground offering `offered`.
fn recipe(
    tile: Cell,
    off: f64,
    offered: Cell,
    room: bool,
    number: i64,
) -> Result<EventPlan, String> {
    let mut day = Day::new(number);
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
    let asked = RecipeRow {
        row: &row,
        day: number,
        at: day.middle_of(tile) + Vec2::new(off, 0.0),
        seed: 3,
        already: &[],
        standing: &[],
        ground: &day.makes.fakes.street,
        builds: &*day.builder,
        book: &book,
    };
    let mut rules = ports::MakesTheRules::room(&day.makes, day.now(), &Default::default());
    recipe_placement(&asked, day.now(), &mut *rules)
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
