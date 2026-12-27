//! Where her walk lays a place, on a drawn street whose judge says yes to the places it is given.

use super::*;
use crate::sent_to_her::testing::{Street, Watched, at, sidewalk};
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
    let near = street.a_place_for(&row, 10, false);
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
