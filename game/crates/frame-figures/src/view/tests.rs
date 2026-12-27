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

#[test]
fn a_shadow_is_traced_from_the_list_or_taken_as_it_is_handed() {
    let pictures = paint::FakePictures(vec![(
        SHADOW_OVAL_PICTURE.to_owned(),
        Vec2::new(1.0, 1.0),
    )]);
    let oval = pictures.find(SHADOW_OVAL_PICTURE).expect("the oval");
    let on = Rect::new(10.0, 20.0, 30.0, 8.0);
    let other = paint::PictureId(oval.0 + 1);
    let mut list = DrawList::default();
    let cast = |what| Drawn::new(Layer::Shadows, 0.0, what);
    list.add(cast(Shape::picture(oval, on)));
    list.add(cast(Shape::picture(other, on)));
    list.add(Drawn::new(Layer::Screen, 0.0, Shape::picture(other, on)));
    let traced = list.drawn().len();
    // Outside the stretches handed: not traced.
    list.add(cast(Shape::picture(other, on)));
    let from = list.drawn().len();
    let handed = vec![Vec2::ZERO, Vec2::new(5.0, 0.0), Vec2::new(5.0, 5.0)];
    let mut her = HerNow::standing(Vec2::new(100.0, 0.0), Vec2::DOWN);
    her.body = GroundShape::point(10.0);
    her.stroller = Some(GroundShape::point(6.0));
    let pram = Vec2::new(100.0, 30.0);
    let one = [0..traced];
    shadows(&mut list, &one, &[handed], &pictures, &her, pram);
    let ours = lines(&{
        let mut only = DrawList::default();
        for thing in &list.drawn()[from..] {
            only.add(thing.clone());
        }
        only
    });
    assert!(ours.iter().all(|(_, color)| *color == SHADOW));
    let outlines: Vec<Vec<Vec2>> = ours.into_iter().map(|(points, _)| points).collect();
    let [round, boxed, given, hers, prams] = outlines.as_slice() else {
        panic!("five: {outlines:?}");
    };
    assert_eq!(round[..round.len() - 1], GroundShape::oval_outline(on));
    assert_eq!(boxed.len(), 5);
    assert_eq!((boxed[0], boxed[2]), (on.position, on.end()));
    assert_eq!(given.len(), 4);
    assert_eq!(given[3], given[0]);
    assert_eq!(hers[0], her.body.shadow_outline(her.place, Vec2::RIGHT)[0]);
    assert_eq!(prams[0], her.stroller.expect("one").shadow_outline(pram, Vec2::RIGHT)[0]);
    // Carried, the stroller casts none of its own.
    her.is_carrying = true;
    let mut carried = DrawList::default();
    shadows(&mut carried, &[], &[], &pictures, &her, pram);
    assert_eq!(carried.drawn().len(), 1);
}
