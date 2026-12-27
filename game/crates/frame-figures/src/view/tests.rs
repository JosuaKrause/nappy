use super::*;
use ports::{CarId, EventNow, FakeEvents};
use std::rc::Rc;

fn lines(list: &DrawList) -> Vec<(Vec<Vec2>, Color)> {
    list.drawn()
        .iter()
        .filter_map(|drawn| match &drawn.what {
            Shape::Line(points, _) => Some((points.clone(), drawn.tint)),
            _ => None,
        })
        .collect()
}

fn row() -> Rc<rows::EventDef> {
    let sizes = base::CitySizes::of_the_game();
    let lattice = Rc::new(base::StreetLattice::new(&sizes, None));
    let chargers = rows::EventCatalogue::shipped_charger_timing();
    Rc::clone(&rows::EventCatalogue::new(&chargers, &lattice).all()[0])
}

#[test]
fn only_a_thing_that_walks_has_its_way_drawn() {
    let mut events = FakeEvents::default();
    let mut walks = EventNow::standing(&row(), Vec2::ZERO);
    walks.ways = vec![Vec2::ZERO, Vec2::new(50.0, 0.0)];
    events.stand(walks);
    let mut stands = EventNow::standing(&row(), Vec2::ZERO);
    stands.ways = vec![Vec2::ZERO];
    events.stand(stands);
    let mut list = DrawList::default();
    event_ways(&mut list, &events);
    let way = vec![Vec2::ZERO, Vec2::new(50.0, 0.0)];
    assert_eq!(lines(&list), [(way, EVENT_WAY)]);
    assert_eq!(list.drawn().len(), 3);
}

#[test]
fn a_route_runs_from_the_door_to_the_calm_ground() {
    let cells = [Cell::new(1, 0), Cell::new(2, 0)];
    let center = |cell: Cell| Vec2::new(f64::from(cell.x), 0.0);
    let points = route_points(&cells, center, |last| {
        assert_eq!(last, Cell::new(1, 0));
        Some(Vec2::new(9.0, 9.0))
    });
    let want = [(2.0, 0.0), (1.0, 0.0), (9.0, 9.0)].map(|(x, y)| Vec2::new(x, y));
    assert_eq!(points, want);
}

#[test]
fn every_solid_is_outlined_and_a_fast_cars_front_is_red() {
    let solid = Solid {
        at: Vec2::new(10.0, 20.0),
        axis: Vec2::RIGHT,
        shape: SolidShape::Rectangle(Vec2::new(4.0, 2.0)),
        of: ports::SolidOf::City,
    };
    let car = |speed: f64| {
        let mut body = LaneBodyNow::standing(CrowdId::Car(CarId(0)), Vec2::ZERO, Vec2::RIGHT);
        body.speed = speed;
        body
    };
    let (slow, fast) = (car(19.0), car(20.0));
    let mut list = DrawList::default();
    bodies(&mut list, &[solid], Vec2::ZERO, None, &[&slow, &fast]);
    let mut drawn = lines(&list);
    let hers = drawn.remove(1);
    assert_eq!(hers.0.len(), 40);
    assert_eq!(hers.0[0], Vec2::new(tuning::PLAYER_BODY_RADIUS, 0.0));
    assert_eq!(drawn.len(), 2);
    assert_eq!(drawn[0].0[0], Vec2::new(6.0, 18.0));
    assert_eq!(drawn[0].0.len(), 5);
    assert_eq!((drawn[0].1, drawn[1].1), (BODY, palette::MARK_LETHAL));
    assert_eq!(
        drawn[1].0.iter().map(|point| point.x()).fold(0.0, f64::min),
        0.0
    );
}

#[test]
fn an_outline_is_cut_where_the_wall_starts_and_stays_whole_without_one() {
    let square = [(0.0, 0.0), (16.0, 0.0), (16.0, 16.0), (0.0, 16.0)];
    let square = square.map(|(x, y)| Vec2::new(x, y));
    assert_eq!(open_runs(&square, &|_| false), None);
    assert_eq!(open_runs(&square, &|_| true), Some(Vec::new()));
    let runs = open_runs(&square, &|point| point.x() > 11.0).expect("cut");
    assert_eq!(runs.len(), 1);
    let ends = [runs[0][0], runs[0][runs[0].len() - 1]];
    assert_eq!(ends, [Vec2::new(11.0, 16.0), Vec2::new(11.0, 0.0)]);
}
