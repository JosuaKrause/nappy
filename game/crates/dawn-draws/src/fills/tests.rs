//! Rules of what a bag holds and which bag a unit draws from.

use super::*;
use crate::places::tests_support::{OFF, ON, book_of};
use crate::tests::{ToldBags, lattice, row, rows};
use crate::units::Units;
use base::{Cell, StreetSide, TileType, Vec2};
use facts::CityNow;
use ports::{FrontStop, GroundWeights, PlaceBook as _, UnitId};

const BESIDE: PlacementView = PlacementView::RouteAdjacent;
const VIEWS: [PlacementView; 3] = [ON, BESIDE, OFF];
const KINDS: [Kind; 4] = [Kind::Street, Kind::Junction, Kind::Alley, Kind::Open];

/// Ground whose four weights a test can tell apart; of the rows named here the cost makes a wall.
struct Weighed(Vec<&'static str>);

impl GroundForRows for Weighed {
    fn offers_for(&self, _: &Rc<EventDef>, _: Option<StreetSide>) -> &[(Cell, f64)] {
        unreachable!("a fill asks for no tile")
    }
    fn offers_for_role(&self, _: &Rc<EventDef>, _: BlockerRole) -> &[(Cell, f64)] {
        unreachable!("a fill asks for no tile")
    }
    fn weight_on_the_routes(&self) -> i64 {
        3
    }
    fn fronts_short_of_road(&self, _: &Rc<EventDef>) -> &[Cell] {
        unreachable!("a fill asks for no tile")
    }
    fn stops_for(&self, _: CityNow<'_>, _: Vec2, _: f64, _: Vec2) -> Vec<FrontStop> {
        unreachable!("a fill asks for no tile")
    }
    fn mast_sites(&self) -> &[(String, Vec2)] {
        unreachable!("a fill asks for no tile")
    }
    fn may_hold_a_mast(&self, _: CityNow<'_>, _: Vec2) -> bool {
        unreachable!("a fill asks for no tile")
    }
    fn posters_go_up_at(&self) -> &[Cell] {
        unreachable!("a fill asks for no tile")
    }
    fn is_a_wall_by_cost(&self, row: &Rc<EventDef>) -> bool {
        self.0.contains(&row.id())
    }
    fn weights(&self) -> GroundWeights {
        GroundWeights {
            precinct: 11,
            rim: 5,
            gap: 13,
            deep: 7,
        }
    }
}

fn fills(rows: &[Rc<EventDef>], by_cost: &[&'static str], day: i64, wall_share: f64) -> Fills {
    Fills::new(
        rows,
        day,
        wall_share,
        Rc::new(Weighed(by_cost.to_vec())),
        Rc::new(ToldBags::default()),
    )
}

/// The row with a weight of 1 and nothing but `ground` to stand on.
fn alike(row: &Rc<EventDef>, ground: TileType) -> Rc<EventDef> {
    let mut draft = row.redraft();
    draft.weight = 1.0;
    draft.ground_weights = OrderedMap::new();
    draft.placement = vec![ground];
    draft.build()
}

fn count_of(fill: &Fill, id: &str) -> f64 {
    let held = fill.iter().find(|(row, _)| *row == Some(id));
    held.map_or(0.0, |(_, count)| f64::from(*count))
}

/// The first row of the catalogue that is this to the routes on day 1, made alike.
fn one_that(is: impl Fn(&Rc<EventDef>) -> bool) -> Rc<EventDef> {
    let rows = rows();
    let row = rows
        .all()
        .iter()
        .map(|row| alike(row, TileType::Sidewalk))
        .find(|row| is(row) && !row.stands_off_the_route());
    row.expect("the catalogue has one")
}

#[test]
fn a_view_weighs_a_row_by_what_it_is_to_the_routes() {
    let scenery = one_that(|row| row.is_scenery());
    let friction = one_that(|row| role_for(row, 1) == BlockerRole::Friction);
    let wall = |row: &Rc<EventDef>| role_for(row, 1) == BlockerRole::Wall && !row.ends_the_day();
    let by_fit = one_that(wall);
    let by_cost = one_that(|row| wall(row) && row.id() != by_fit.id());
    let ends_it = one_that(|row| role_for(row, 1) == BlockerRole::Wall && row.ends_the_day());
    let all = [&scenery, &friction, &by_fit, &by_cost, &ends_it].map(Rc::clone);
    let fills = fills(&all, &[by_cost.id(), ends_it.id()], 1, 1.0);
    for (view, times) in [
        (ON, [3.0, 3.0, 5.0, 1.0]),
        (BESIDE, [1.0, 1.0, 5.0, 1.0]),
        (OFF, [1.0, 1.0, 1.0, 7.0]),
    ] {
        let fill = fills.work_out(view, Kind::Street);
        let one = count_of(&fill, scenery.id());
        assert!(one > 0.0);
        for (row, times) in all[1..].iter().zip(times) {
            let count = count_of(&fill, row.id());
            assert!(
                (count - times * one).abs() <= times + 1.0,
                "{} in {view:?}",
                row.id()
            );
        }
    }
    // A row of the alleys alone has no place on the route.
    let alley = alike(&scenery, TileType::Alley);
    let fills = fills_of_one(&alley);
    assert_eq!(count_of(&fills.work_out(ON, Kind::Alley), alley.id()), 0.0);
    assert!(count_of(&fills.work_out(BESIDE, Kind::Alley), alley.id()) > 0.0);
}

fn fills_of_one(row: &Rc<EventDef>) -> Fills {
    fills(&[Rc::clone(row)], &[], 1, 1.0)
}

/// For every view, ground and act: the cell's events in a hundred marbles, and the rest empty, in a hundred thousand.
#[test]
fn a_fill_holds_its_cells_events_in_a_hundred_and_empty_for_the_rest() {
    let mut cells = 0;
    for day in [1, 4, 8, 12] {
        let of_the_day: Vec<Rc<EventDef>> = rows()
            .all()
            .iter()
            .filter(|row| row.is_drawn_by_units(day, ""))
            .map(|row| row.for_day(day))
            .collect();
        let fills = fills(&of_the_day, &[], day, 1.0);
        for (view, kind) in VIEWS
            .iter()
            .flat_map(|view| KINDS.map(|kind| (*view, kind)))
        {
            let fill = fills.work_out(view, kind);
            let (empty, held) = fill.split_last().expect("one marble at least");
            assert_eq!(empty.0, None, "the empty marble comes last");
            if held.is_empty() {
                assert_eq!(*empty, (None, 1));
                continue;
            }
            cells += 1;
            let rows: f64 = held.iter().map(|(_, count)| f64::from(*count)).sum();
            assert_eq!(rows + f64::from(empty.1), MARBLES as f64);
            let wanted = events_per_hundred(&view, kind, day) / 100.0 * MARBLES as f64;
            assert!(
                (rows - wanted).abs() <= held.len() as f64,
                "{view:?} {kind:?} {day}"
            );
        }
    }
    assert!(cells >= 30, "{cells} cells hold rows");
}

#[test]
fn a_share_of_the_walls_gives_their_place_to_empty_and_not_to_the_others() {
    let wall = one_that(|row| role_for(row, 4) == BlockerRole::Wall);
    let friction = one_that(|row| role_for(row, 4) == BlockerRole::Friction);
    let both = [Rc::clone(&wall), Rc::clone(&friction)];
    let [whole, half] = [1.0, 0.5].map(|share| {
        let fills = fills(&both, &[], 4, share);
        fills.work_out(OFF, Kind::Street)
    });
    let of = |fill: &Fill, row: &Rc<EventDef>| count_of(fill, row.id());
    assert!((of(&whole, &wall) - 2.0 * of(&half, &wall)).abs() <= 1.0);
    assert_eq!(of(&whole, &friction), of(&half, &friction));
    // A walk that draws no walls has no marble of one.
    let none = fills(&both, &[], 4, 0.0).work_out(OFF, Kind::Street);
    assert!(none.iter().all(|(row, _)| *row != Some(wall.id())));
}

#[test]
fn a_row_weighs_as_the_ground_and_the_places_it_takes() {
    let friction = |row: &Rc<EventDef>| role_for(row, 1) == BlockerRole::Friction;
    let plain = one_that(friction);
    let other = one_that(|row| friction(row) && row.id() != plain.id());
    let mut half = other.redraft();
    half.weighed_on(Kind::Street, 0.5);
    let half = half.build();
    let pair = fills(&[Rc::clone(&plain), Rc::clone(&half)], &[], 1, 1.0);
    let [street, corner] = [Kind::Street, Kind::Junction].map(|kind| pair.work_out(OFF, kind));
    let of = |fill: &Fill, row: &Rc<EventDef>| count_of(fill, row.id());
    assert!((of(&street, &plain) - 2.0 * of(&street, &half)).abs() <= 1.0);
    assert_eq!(of(&corner, &plain), of(&corner, &half));
    // A row across the street speaks for its two sidewalks, and for one place where there are none.
    let across = alike(&other, TileType::Road);
    assert_eq!(across.takes_of_a_street(), StreetShare::ASection);
    let pair = fills(&[Rc::clone(&plain), Rc::clone(&across)], &[], 1, 1.0);
    let [street, corner] = [Kind::Street, Kind::Junction].map(|kind| pair.work_out(OFF, kind));
    assert!((of(&street, &across) - 2.0 * of(&street, &plain)).abs() <= 2.0);
    assert_eq!(of(&corner, &plain), of(&corner, &across));
    // Ground nobody stands on is the empty marble alone, and a row twice as heavy holds twice as many.
    assert_eq!(pair.work_out(OFF, Kind::Alley), [(None, 1)]);
    let mut heavy = other.redraft();
    heavy.weight = 2.0;
    let pair = fills(&[Rc::clone(&plain), heavy.build()], &[], 1, 1.0);
    let street = pair.work_out(OFF, Kind::Street);
    assert!((of(&street, &other) - 2.0 * of(&street, &plain)).abs() <= 2.0);
    // The lightest row still has a marble.
    let mut light = other.redraft();
    light.weight = 1e-9;
    let pair = fills(&[plain, light.build()], &[], 1, 1.0);
    assert_eq!(count_of(&pair.work_out(OFF, Kind::Street), other.id()), 1.0);
}

#[test]
fn each_draw_of_a_unit_takes_a_fresh_bag_on_the_units_own_stream() {
    let book = book_of(2, false);
    let places: Vec<_> = book
        .all()
        .into_iter()
        .map(|id| (id, book.place(id)))
        .collect();
    let units = Units::of(&lattice(), &places, 4242);
    let made = ToldBags::default();
    let maker = Rc::new(made.clone());
    let ground = Rc::new(Weighed(Vec::new()));
    let mut bags = Bags::Fills(Box::new(Fills::new(
        &[row("busker")],
        1,
        1.0,
        ground,
        maker,
    )));
    let first = bags.bag_for(units.unit(UnitId(0)));
    let again = bags.bag_for(units.unit(UnitId(0)));
    bags.bag_for(units.unit(UnitId(1)));
    assert!(!Rc::ptr_eq(&first, &again));
    let seeds = made.made.borrow().clone();
    assert_eq!(seeds[0], seeds[1]);
    assert_ne!(seeds[0], seeds[2]);
}

#[test]
fn a_walk_with_one_bag_draws_every_unit_from_it() {
    let book = book_of(2, false);
    let places: Vec<_> = book
        .all()
        .into_iter()
        .map(|id| (id, book.place(id)))
        .collect();
    let units = Units::of(&lattice(), &places, 4242);
    let made = ToldBags::default();
    let spec = rows::DaySpec::for_section(2, 100.0, "", "A");
    let rows: Vec<Rc<EventDef>> = Vec::new();
    let asked = ports::DrawAsk {
        spec: &spec,
        seed: 9,
        rows: &rows,
        placed: &[],
        corridor: None,
    };
    let ground: Rc<dyn GroundForRows> = Rc::new(Weighed(Vec::new()));
    let mut bags = crate::bags_of(&asked, Rc::clone(&ground), &made);
    let first = bags.bag_for(units.unit(UnitId(0)));
    assert!(Rc::ptr_eq(&first, &bags.bag_for(units.unit(UnitId(1)))));
    let other = ports::DrawAsk { seed: 10, ..asked };
    crate::bags_of(&other, ground, &made);
    let seeds = made.made.borrow().clone();
    assert_eq!(seeds.len(), 2, "one bag a walk");
    assert_ne!(seeds[0], seeds[1], "of the walk's own seed");
    let fill = &made.fills.borrow()[0];
    let whole: i64 = spec.walk_bag().iter().map(|(_, count)| *count).sum();
    assert_eq!(
        fill.iter().map(|(_, count)| i64::from(*count)).sum::<i64>(),
        whole
    );
    assert_eq!(fill.iter().filter(|(row, _)| row.is_none()).count(), 1);
}

#[test]
fn a_row_of_the_middle_of_the_street_has_no_marble_on_the_route() {
    let rows = rows();
    let mid = rows
        .all()
        .iter()
        .find(|row| row.stands_mid_street())
        .expect("the catalogue has one");
    let mid = alike(mid, TileType::Road);
    assert!(mid.stands_mid_street());
    let friction = one_that(|row| role_for(row, 1) == BlockerRole::Friction);
    let fills = fills(&[Rc::clone(&friction), Rc::clone(&mid)], &[], 1, 1.0);
    for (view, has_it) in [(ON, false), (BESIDE, true), (OFF, true)] {
        let fill = fills.work_out(view, Kind::Street);
        assert!(count_of(&fill, friction.id()) > 0.0, "{view:?}");
        assert_eq!(count_of(&fill, mid.id()) > 0.0, has_it, "{view:?}");
    }
}

/// The first street is on the route and the second off it.
#[test]
fn a_units_bag_holds_the_fill_of_its_own_view_on_the_days_own_stream() {
    let book = book_of(2, false);
    let places: Vec<_> = book
        .all()
        .into_iter()
        .map(|id| (id, book.place(id)))
        .collect();
    let rows = [row("busker"), row("chatting_mother")];
    let asked = |day_seed: i64| {
        let units = Units::of(&lattice(), &places, day_seed);
        let made = ToldBags::default();
        let mut bags = Bags::Fills(Box::new(Fills::new(
            &rows,
            1,
            1.0,
            Rc::new(Weighed(Vec::new())),
            Rc::new(made.clone()),
        )));
        for unit in 0..2 {
            bags.bag_for(units.unit(UnitId(unit)));
        }
        (made.fills.borrow().clone(), made.made.borrow().clone())
    };
    let (held, seeds) = asked(4242);
    let of = |view| fills(&rows, &[], 1, 1.0).work_out(view, Kind::Street);
    assert_ne!(of(ON), of(OFF));
    assert_eq!(held, [of(ON), of(OFF)]);
    let (again, other) = (asked(4242).1, asked(4243).1);
    assert_eq!(seeds, again);
    assert_ne!(seeds[0], other[0], "another day draws otherwise");
    assert_ne!(seeds[1], other[1]);
}

/// The day the region wall stands draws a share of its wall rows.
#[test]
fn the_days_share_of_walls_is_what_its_bags_hold() {
    let spec = (1..=14)
        .map(|day| rows::DaySpec::for_day(day, 100.0))
        .find(|spec| spec.share_of_walls_drawn() < 1.0)
        .expect("a day with fewer walls");
    let (day, share) = (spec.day_number(), spec.share_of_walls_drawn());
    let wall = one_that(|row| role_for(row, day) == BlockerRole::Wall);
    let friction = one_that(|row| role_for(row, day) == BlockerRole::Friction);
    let both = [Rc::clone(&wall), Rc::clone(&friction)];
    let book = book_of(2, false);
    let places: Vec<_> = book
        .all()
        .into_iter()
        .map(|id| (id, book.place(id)))
        .collect();
    let units = Units::of(&lattice(), &places, 4242);
    let made = ToldBags::default();
    let asked = ports::DrawAsk {
        spec: &spec,
        seed: 9,
        rows: &both,
        placed: &[],
        corridor: None,
    };
    let mut bags = crate::bags_of(&asked, Rc::new(Weighed(Vec::new())), &made);
    bags.bag_for(units.unit(UnitId(1)));
    let held = made.fills.borrow()[0].clone();
    let whole = fills(&both, &[], day, 1.0).work_out(OFF, Kind::Street);
    let of = |fill: &Fill, row: &Rc<EventDef>| count_of(fill, row.id());
    assert!((of(&held, &wall) - share * of(&whole, &wall)).abs() <= 1.0);
    assert!(of(&held, &wall) < of(&whole, &wall));
    assert_eq!(of(&held, &friction), of(&whole, &friction));
}
