//! Where her walk lays a place, on a drawn street whose judge says yes to the places it is given.

use super::*;
use crate::sent_to_her::testing::{Street, Watched, at, open_ground, routes_through, sidewalk};
use base::CellRect;
use ports::DaysPlans;

const CREW: &str = "poster_crew";

fn lay(street: &mut Street, siting: &mut Siting, it: &ToLay) -> Option<PlanId> {
    let her = street.her.place;
    siting.begin_look(her, Vec2::RIGHT);
    let laid = siting.lay_ahead(it, &mut street.around());
    siting.end_look();
    laid
}

fn new(row: &Rc<EventDef>) -> ToLay {
    ToLay::New(Box::new(EventPlan::new(row, Vec2::INF, &[])))
}

/// A row of her walk that stands on the sidewalk, whatever its own ground is: the fake ground offers it the same tiles.
fn row(street: &Street) -> Rc<EventDef> {
    let row = street.row("dog_walker");
    assert!(!row.stands_at_a_front() && !row.is_a_mast());
    row
}

#[test]
fn nothing_is_laid_where_it_could_be_in_the_world_already() {
    let mut street = Street::new();
    let row = row(&street);
    let near = street.a_place_for(&row, 30, false);
    let far = street.a_place_for(&row, 50, false);
    let laid = lay(&mut street, &mut Siting::default(), &new(&row)).expect("there is room");
    assert_eq!(street.plans.plan(laid).placed_at(), at(Cell::new(50, 2)));
    let held = [near, far].map(|place| street.book.places[place.0 as usize].1);
    assert_eq!(held, [None, Some(laid)]);
}

#[test]
fn a_place_no_unit_has_drawn_goes_before_a_nearer_one_left_empty() {
    let mut street = Street::new();
    let row = row(&street);
    street.a_place_for(&row, 40, true);
    street.a_place_for(&row, 60, false);
    let laid = lay(&mut street, &mut Siting::default(), &new(&row)).expect("there is room");
    assert_eq!(street.plans.plan(laid).placed_at(), at(Cell::new(60, 2)));
}

#[test]
fn a_plan_laid_again_gives_its_old_place_back() {
    let mut street = Street::new();
    let row = row(&street);
    let first = street.a_place_for(&row, 36, false);
    let mut siting = Siting::default();
    let id = lay(&mut street, &mut siting, &new(&row)).expect("there is room");
    street.her.place = at(Cell::new(40, 2));
    let second = street.a_place_for(&row, 75, false);
    siting = Siting {
        rows: Vec::new(),
        ..siting
    };
    assert_eq!(lay(&mut street, &mut siting, &ToLay::Listed(id)), Some(id));
    let held = [first, second].map(|place| street.book.places[place.0 as usize].1);
    assert_eq!(held, [None, Some(id)]);
}

#[test]
fn a_row_the_judge_refuses_everywhere_is_laid_nowhere_and_says_why() {
    let mut street = Street::new();
    let row = row(&street);
    let place = street.a_place_for(&row, 50, false);
    let tiles = street.book.places[place.0 as usize].0.tiles();
    street.judge.offers.say((row.id(), tiles), None);
    let mut siting = Siting::default();
    assert_eq!(lay(&mut street, &mut siting, &new(&row)), None);
    let why: Vec<&str> = siting.waits().keys().copied().collect();
    assert_eq!(why, [BROKE_A_RULE]);
    assert!(street.plans.ids().is_empty());
}

#[test]
fn a_street_with_no_ground_of_the_row_lays_nothing() {
    let mut street = Street::new();
    let row = street.row(CREW);
    assert_eq!(lay(&mut street, &mut Siting::default(), &new(&row)), None);
}

// Which of the places that could be hers is taken.

/// Fronts for `row` on the tiles of her sidewalk, all of which the judge takes.
fn fronts(street: &mut Street, row: &Rc<EventDef>, tiles: &[i32]) -> Vec<LocationId> {
    let places = tiles.iter().map(|x| street.a_place_for(row, *x, false));
    let places = places.collect();
    street
        .dawn
        .posters
        .extend(tiles.iter().map(|x| Cell::new(*x, 2)));
    places
}

fn laid_at(street: &Street, laid: Option<PlanId>) -> Option<i32> {
    let place = street.plans.plan(laid?).placed_at();
    Some((place.x() / 32.0) as i32)
}

fn lay_new(street: &mut Street, row: &Rc<EventDef>) -> Option<i32> {
    let laid = lay(street, &mut Siting::default(), &new(row));
    laid_at(street, laid)
}

#[test]
fn a_place_that_is_held_or_shut_or_stood_on_is_left_for_the_next() {
    let shut = |street: &mut Street, place: LocationId| {
        let (tiles, middle) = (sidewalk(40).tiles(), sidewalk(40).center());
        let (view, kind) = (rows::PlacementView::OnTheRoute, sidewalk(40).kind());
        street.book.places[place.0 as usize].0 =
            Location::new(None, 0, tiles, middle, view, false, kind, tiles);
    };
    let held = |street: &mut Street, place: LocationId| {
        street.book.places[place.0 as usize].0.take(PlanId(9));
    };
    let stood_on = |street: &mut Street, _: LocationId| {
        let owner = facts::BodyOwner::Plan(PlanId(9));
        street
            .ground
            .today
            .obstruct_tiles(owner, &[Cell::new(40, 2)], false);
    };
    type Change<'a> = &'a dyn Fn(&mut Street, LocationId);
    let changes: [(Change<'_>, i32); 4] =
        [(&|_, _| (), 40), (&shut, 50), (&held, 50), (&stood_on, 50)];
    // With no other place there is none: a place that is only put behind the others would do for the first of these.
    let both = [false, true].into_iter();
    for (only_one, (change, expected)) in both.flat_map(|one| changes.map(|it| (one, it))) {
        let mut street = Street::new();
        let crew = street.row(CREW);
        let tiles: &[i32] = if only_one { &[40] } else { &[40, 50] };
        let places = fronts(&mut street, &crew, tiles);
        change(&mut street, places[0]);
        let expected = Some(expected).filter(|tile| !only_one || *tile == 40);
        assert_eq!(lay_new(&mut street, &crew), expected);
    }
}

/// A row a mark put on her way stands where her view does not reach yet, however near it is offered ground.
#[test]
fn what_is_laid_just_ahead_is_never_in_her_picture() {
    let mut street = Street::new();
    street.her.place = at(Cell::new(20, 2));
    street.draw_the_walker_as_a_figure();
    let row = row(&street);
    street.a_place_for(&row, 26, false);
    let just_ahead = |street: &mut Street| {
        let mut siting = Siting::default();
        siting.begin_look(street.her.place, Vec2::RIGHT);
        let laid = siting.lay_just_ahead(&new(&row), &mut street.around());
        laid_at(street, laid)
    };
    assert_eq!(just_ahead(&mut street), None);
    street.a_place_for(&row, 36, false);
    assert_eq!(just_ahead(&mut street), Some(36));
}

#[test]
fn a_mast_stands_on_her_way_only_where_one_may() {
    for may in [false, true] {
        let mut street = Street::new();
        street.dawn.holds_masts = may;
        let mast = street.rows.mast().expect("a mast row");
        street.a_place_for(&mast, 50, false);
        assert_eq!(lay_new(&mut street, &mast).is_some(), may);
    }
}

fn a_front_short_of_road(street: &mut Street, row: &Rc<EventDef>, tile: i32) {
    street.a_place_for(row, tile, false);
    street.dawn.offers.pop();
    street.dawn.short_of_road.push(Cell::new(tile, 2));
}

/// The house that burns has a road its engine can come by, but not a whole block farther on.
#[test]
fn a_fire_takes_a_front_with_a_good_road_before_a_nearer_one_without() {
    for (good, expected) in [(50, 50), (75, 40)] {
        let mut street = Street::new();
        let fire = street.row("burning_building");
        street.a_place_for(&fire, good, false);
        a_front_short_of_road(&mut street, &fire, 40);
        street.dawn.stops.push(ports::FrontStop(Vec::new()));
        assert_eq!(lay_new(&mut street, &fire), Some(expected));
    }
}

/// A house burns on a street kept open for its engine rather than on a nearer one that is not.
#[test]
fn a_fire_keeps_to_the_streets_kept_open_for_its_engine() {
    let mut street = Street::new();
    let fire = street.row("burning_building");
    let (near, kept) = (42, 60);
    for tile in [near, kept] {
        street.a_place_for(&fire, tile, false);
    }
    assert_eq!(lay_new(&mut street, &fire), Some(near));
    let network = street.ground.map.street_network();
    let its_street = network.segment_containing(Cell::new(kept, 2));
    let key = its_street.expect("between two junctions").key();
    for streets in [&mut street.fires.may_burn, &mut street.fires.kept_open] {
        streets.insert(key);
    }
    assert_eq!(lay_new(&mut street, &fire), Some(kept));
}

#[test]
fn a_front_no_engine_comes_near_holds_no_fire() {
    let mut street = Street::new();
    let fire = street.row("burning_building");
    a_front_short_of_road(&mut street, &fire, 40);
    assert_eq!(lay_new(&mut street, &fire), None);
}

/// The fire she never met is lit where she cannot see it from her door, and off the ways of the day where it can be.
#[test]
fn the_fire_at_dusk_is_far_from_her_and_off_the_days_ways() {
    let lit = |tiles: &[Cell], last: bool| {
        let mut street = Street::new();
        let fire = street.row("burning_building");
        for tile in tiles {
            let place = street.a_place_for(&fire, tile.x, false);
            let ground = base::CellRect::new(tile.x, tile.y, 4, 1);
            let (view, kind) = (rows::PlacementView::OnTheRoute, sidewalk(0).kind());
            street.book.places[place.0 as usize].0 =
                Location::new(None, 0, ground, at(*tile), view, true, kind, ground);
            let stands = EventPlan::new(&fire, at(*tile), &[]);
            street.judge.offers.say((fire.id(), ground), Some(stands));
            street.dawn.posters.push(*tile);
            street.dawn.offers.push((*tile, 1.0));
        }
        let id = street.plans.add(EventPlan::new(&fire, Vec2::INF, &[]));
        let her = street.her.place;
        let draw = &mut |low, high| if last { high } else { low };
        let is_lit = Siting::default().lay_off_her_path(id, her, draw, &mut street.around());
        is_lit.then(|| street.plans.plan(id).placed_at())
    };
    let (near, on_her_way, off_it) = (Cell::new(14, 2), Cell::new(60, 2), Cell::new(50, 4));
    for last in [false, true] {
        assert_eq!(lit(&[near], last), None);
        assert_eq!(lit(&[near, on_her_way, off_it], last), Some(at(off_it)));
        assert_eq!(lit(&[on_her_way], last), Some(at(on_her_way)));
    }
}

/// What stands of the day when a place is judged: not the plan itself where it is laid anew, and not what the same look
/// has laid, since every row of one look is offered the ground as it was.
#[test]
fn a_place_is_judged_among_what_the_day_had_laid_before_the_look() {
    let mut street = Street::new();
    let crew = street.row(CREW);
    fronts(&mut street, &crew, &[40, 50, 60]);
    let mut watched = Watched {
        judge: street.judge.clone(),
        ..Watched::default()
    };
    let mut siting = Siting::default();
    let her = street.her.place;
    let mut around = street.around();
    around.judge = &mut watched;
    siting.begin_look(her, Vec2::RIGHT);
    let first = siting.lay_ahead(&new(&crew), &mut around).expect("room");
    siting.lay_ahead(&new(&crew), &mut around).expect("room");
    siting.end_look();
    siting.begin_look(her, Vec2::RIGHT);
    siting
        .lay_ahead(&ToLay::Listed(first), &mut around)
        .expect("room");
    siting.end_look();
    let among: Vec<Vec<Vec2>> = watched.asked.into_iter().map(|asked| asked.2).collect();
    // The other crew, which the book of fakes gave the same place.
    assert_eq!(among, [vec![], vec![], vec![at(Cell::new(40, 2))]]);
    assert_eq!(street.plans.plan(first).faces(), Vec2::UP, "at the wall");
}

// Carried from `tests/test_walk_siting.gd`.

/// The tiles of a row of the open ground from `first` up to `last`, the far end of the route first.
fn row_of_tiles(y: i32, first: i32, last: i32) -> Vec<Cell> {
    (first..=last).rev().map(|x| Cell::new(x, y)).collect()
}

/// Says to the judge that nothing of `row` may stand on the place.
fn refuse(street: &mut Street, row: &Rc<EventDef>, place: LocationId) {
    let tiles = street.book.places[place.0 as usize].0.tiles();
    street.judge.offers.say((row.id(), tiles), None);
}

/// The judge that writes down what it is asked, answering as the street's own does.
fn watched(street: &Street) -> Watched {
    Watched {
        judge: street.judge.clone(),
        ..Watched::default()
    }
}

/// A place the judge refuses passes the row to the next one, and a plan that stands somewhere keeps its place while it
/// is refused everywhere.
#[test]
fn a_refused_place_passes_to_the_next_and_a_plan_refused_everywhere_keeps_its_own() {
    let mut street = Street::new();
    let row = row(&street);
    let places = [40, 50, 60].map(|x| street.a_place_for(&row, x, false));
    refuse(&mut street, &row, places[0]);
    let mut siting = Siting::default();
    let id = lay(&mut street, &mut siting, &new(&row)).expect("the second takes it");
    assert_eq!(street.plans.plan(id).placed_at(), at(Cell::new(50, 2)));
    for place in [places[1], places[2]] {
        refuse(&mut street, &row, place);
    }
    assert_eq!(lay(&mut street, &mut siting, &ToLay::Listed(id)), None);
    assert_eq!(street.plans.plan(id).placed_at(), at(Cell::new(50, 2)));
    let held: Vec<Option<PlanId>> = street.book.places.iter().map(|it| it.1).collect();
    assert_eq!(held, [None, Some(id), None]);
}

/// The front with a good road that the judge refuses leaves the fire to one short of road, and the fire at dusk, which
/// she never met, is never lit on such a front.
#[test]
fn a_front_short_of_road_is_a_second_choice_and_never_one_at_dusk() {
    let mut street = Street::new();
    let fire = street.row("burning_building");
    let good = street.a_place_for(&fire, 50, false);
    a_front_short_of_road(&mut street, &fire, 40);
    street.dawn.stops.push(ports::FrontStop(Vec::new()));
    refuse(&mut street, &fire, good);
    assert_eq!(lay_new(&mut street, &fire), Some(40));

    let mut street = Street::new();
    let fire = street.row("burning_building");
    a_front_short_of_road(&mut street, &fire, 60);
    street.dawn.stops.push(ports::FrontStop(Vec::new()));
    let id = street.plans.add(EventPlan::new(&fire, Vec2::INF, &[]));
    let her = street.her.place;
    let draw = &mut |low, _| low;
    assert!(!Siting::default().lay_off_her_path(id, her, draw, &mut street.around()));
}

/// The day is over when a fire is lit at dusk: no place is taken for it.
#[test]
fn the_fire_at_dusk_takes_no_place() {
    let mut street = Street::new();
    let fire = street.row("burning_building");
    street.a_place_for(&fire, 60, false);
    street.dawn.posters.push(Cell::new(60, 2));
    let id = street.plans.add(EventPlan::new(&fire, Vec2::INF, &[]));
    let her = street.her.place;
    let draw = &mut |low, _| low;
    assert!(Siting::default().lay_off_her_path(id, her, draw, &mut street.around()));
    assert_eq!(street.book.writes, 0);
    assert_eq!(street.book.places[0].1, None);
}

/// An offer to the judge is the dear part of a look, so one row is offered so many places and no more: those of units
/// not drawn yet and those left empty together.
#[test]
fn one_look_offers_a_row_a_bounded_number_of_places() {
    for drawn_from in [10, 5] {
        let mut street = Street::new();
        let row = row(&street);
        for nth in 0..10 {
            let place = street.a_place_for(&row, 36 + 4 * nth, nth >= drawn_from);
            refuse(&mut street, &row, place);
        }
        let mut judge = watched(&street);
        let her = street.her.place;
        let mut around = street.around();
        around.judge = &mut judge;
        let mut siting = Siting::default();
        siting.begin_look(her, Vec2::RIGHT);
        assert_eq!(siting.lay_ahead(&new(&row), &mut around), None);
        siting.end_look();
        assert_eq!(judge.asked.len(), LOCATIONS_A_LOOK);
    }
}

/// Nothing took the row, so another copy of it is not judged in the same look: it is once something was laid, and in the
/// next look.
#[test]
fn a_row_nothing_took_is_not_judged_again_until_something_is_laid_or_the_look_ends() {
    let mut street = Street::new();
    let (row, other) = (row(&street), street.row("homeless_yeller"));
    let places = [40, 50].map(|x| street.a_place_for(&row, x, false));
    for place in places {
        refuse(&mut street, &row, place);
    }
    let tiles = street.book.places[0].0.tiles();
    let stands = EventPlan::new(&other, at(Cell::new(40, 2)), &[]);
    street.judge.offers.say((other.id(), tiles), Some(stands));
    let tiles = street.book.places[1].0.tiles();
    street.judge.offers.say((other.id(), tiles), None);
    let mut judge = watched(&street);
    let her = street.her.place;
    let mut around = street.around();
    around.judge = &mut judge;
    let mut siting = Siting::default();
    siting.begin_look(her, Vec2::RIGHT);
    assert_eq!(siting.lay_ahead(&new(&row), &mut around), None);
    assert_eq!(siting.lay_ahead(&new(&row), &mut around), None);
    assert!(siting.lay_ahead(&new(&other), &mut around).is_some());
    assert_eq!(siting.lay_ahead(&new(&row), &mut around), None);
    siting.end_look();
    siting.begin_look(her, Vec2::RIGHT);
    assert_eq!(siting.lay_ahead(&new(&row), &mut around), None);
    siting.end_look();
    let asked: Vec<&str> = judge.asked.iter().map(|ask| ask.0).collect();
    // Both places once, not again for the next copy; after the other row was laid both again, and again in the next
    // look (the fake's book marks no place taken).
    let (it, taker) = (row.id(), other.id());
    assert_eq!(asked, [it, it, taker, it, it, it, it]);
}

#[test]
fn off_the_days_routes_a_row_waits_and_says_so() {
    let mut street = open_ground();
    let row = row(&street);
    street.routes = routes_through(&street.ground.map, &[row_of_tiles(30, 0, 79)]);
    a_spot(&mut street, &row, Cell::new(50, 30));
    street.her.place = middle(&street, Cell::new(10, 40));
    let mut siting = Siting::default();
    assert_eq!(lay(&mut street, &mut siting, &new(&row)), None);
    let why: Vec<&str> = siting.waits().keys().copied().collect();
    assert_eq!(why, [OFF_THE_ROUTES]);
}

// A row a mark put on her way, on open ground.

/// The middle of a tile of the street's own map, whose tiles are not all 32 px.
fn middle(street: &Street, tile: Cell) -> Vec2 {
    street.ground.map.grid().middle_of(tile)
}

/// A free place of one tile, which the judge gives `row`.
fn a_spot(street: &mut Street, row: &Rc<EventDef>, tile: Cell) {
    let ground = CellRect::new(tile.x, tile.y, 1, 1);
    let (view, kind) = (rows::PlacementView::OnTheRoute, sidewalk(0).kind());
    let here = middle(street, tile);
    let place = Location::new(None, 0, ground, here, view, true, kind, ground);
    let stands = EventPlan::new(row, here, &[]);
    street.judge.offers.say((row.id(), ground), Some(stands));
    street.dawn.offers.push((tile, 1.0));
    street.book.places.push((place, None));
}

/// Lays `row` just ahead of her as she walks `heading`, and says on which tile.
fn lay_ahead_of(street: &mut Street, row: &Rc<EventDef>, heading: Vec2) -> (Option<Cell>, u32) {
    let her = street.her.place;
    let mut siting = Siting::default();
    siting.begin_look(her, heading);
    let laid = siting.lay_just_ahead(&new(row), &mut street.around());
    siting.end_look();
    let place = laid.map(|id| {
        let place = street.plans.plan(id).placed_at();
        street.ground.map.grid().tile_at(place)
    });
    let no_ground = siting.waits().get(&NO_GROUND_JUST_AHEAD).copied();
    (place, no_ground.unwrap_or(0))
}

/// Her path reaches from the outer lane of her street to the outer lane across it, 248 px on the game's streets, and no
/// further, though her view is wider.
#[test]
fn her_path_ends_at_the_far_sidewalk_of_her_street() {
    for (aside, is_hers) in [(248.0, true), (252.0, false)] {
        let mut street = open_ground();
        let row = row(&street);
        street.draw_the_walker_as_a_figure();
        let tile = Cell::new(18, 44);
        a_spot(&mut street, &row, tile);
        let her = Vec2::new(
            middle(&street, tile).x() - aside,
            middle(&street, Cell::new(10, 30)).y(),
        );
        street.her.place = her;
        let column = street.ground.map.grid().tile_at(her).x;
        street.routes = routes_through(&street.ground.map, &[column_of_tiles(column, 10, 59)]);
        let (laid, waited) = lay_ahead_of(&mut street, &row, Vec2::DOWN);
        assert_eq!(laid, is_hers.then_some(tile), "{aside} px aside");
        assert_eq!(waited, u32::from(!is_hers), "{aside} px aside");
    }
}

fn column_of_tiles(x: i32, first: i32, last: i32) -> Vec<Cell> {
    (first..=last).rev().map(|y| Cell::new(x, y)).collect()
}

/// A place her picture never reaches as she walks past it is not on her way: below her, a place in her path that is out
/// of her view the whole way is passed over for one further on that she walks up to.
#[test]
fn a_place_she_would_walk_past_unseen_is_passed_over() {
    let mut street = open_ground();
    let row = row(&street);
    street.draw_the_walker_as_a_figure();
    street.routes = routes_through(&street.ground.map, &[row_of_tiles(30, 10, 79)]);
    // Below her line by more than the 180 px her view ends at, and within her path.
    let (below, ahead) = (Cell::new(26, 37), Cell::new(30, 30));
    let aside = middle(&street, below).y() - middle(&street, Cell::new(10, 30)).y();
    assert!(
        aside > tuning::VIEW_HALF_EXTENT.y() && aside < 248.0,
        "{aside}"
    );
    street.her.place = middle(&street, Cell::new(10, 30));
    a_spot(&mut street, &row, below);
    assert_eq!(lay_ahead_of(&mut street, &row, Vec2::RIGHT), (None, 1));
    a_spot(&mut street, &row, ahead);
    assert_eq!(lay_ahead_of(&mut street, &row, Vec2::RIGHT).0, Some(ahead));
}

/// Nothing is laid for a mark beyond the reach of her walk ahead, or behind her.
#[test]
fn what_is_laid_just_ahead_is_ahead_of_her_and_within_reach() {
    for (ahead, is_hers) in [
        (JUST_AHEAD - 160.0, true),
        (JUST_AHEAD + 96.0, false),
        (-224.0, false),
    ] {
        let mut street = open_ground();
        let row = row(&street);
        street.draw_the_walker_as_a_figure();
        // Her route runs both ways from her.
        street.routes = routes_through(&street.ground.map, &[row_of_tiles(30, 0, 79)]);
        street.her.place = middle(&street, Cell::new(20, 30));
        let there = street.her.place + Vec2::new(ahead, 0.0);
        let tile = street.ground.map.grid().tile_at(there);
        a_spot(&mut street, &row, tile);
        let laid = lay_ahead_of(&mut street, &row, Vec2::RIGHT).0;
        assert_eq!(laid, is_hers.then_some(tile), "{ahead} px ahead");
    }
}

/// Ahead along the route is not ahead of her where the route bends back: the man is not laid behind her, though his place
/// is down her way, within her path and out of her view, and the look says it found no ground.
#[test]
fn a_route_that_bends_back_lays_nothing_behind_her() {
    let mut street = open_ground();
    let row = row(&street);
    street.draw_the_walker_as_a_figure();
    // Far end first: on to the right of her, down, and back to the left below her.
    let below = (2..=22).map(|x| Cell::new(x, 34));
    let down = (31..=33).rev().map(|y| Cell::new(22, y));
    let to_her = (20..=22).rev().map(|x| Cell::new(x, 30));
    let route: Vec<Cell> = below.chain(down).chain(to_her).collect();
    street.routes = routes_through(&street.ground.map, &[route]);
    street.her.place = middle(&street, Cell::new(20, 30));
    a_spot(&mut street, &row, Cell::new(4, 34));
    assert_eq!(lay_ahead_of(&mut street, &row, Vec2::RIGHT), (None, 1));
}
